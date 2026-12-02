#!/usr/bin/env bash
set -euo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
sandbox=$(mktemp -d)
trap 'rm -rf -- "$sandbox"' EXIT

# Keep both checkout and HOME paths spaced; never touch live configuration.
checkout="$sandbox/dotfiles checkout"
target="$sandbox/empty home"
mkdir -p "$checkout" "$target"
cp -R "$repo/Taskfile.yml" "$repo/scripts" "$repo/payload" "$checkout/"

run_task() {
  if ! env HOME="$target" task --silent --dir "$checkout" "$@" >"$sandbox/task.log" 2>&1; then
    printf '%s\n' "$(<"$sandbox/task.log")" >&2
    return 1
  fi
}

reject_task() {
  if env HOME="$target" task --silent --dir "$checkout" "$@" >"$sandbox/task.log" 2>&1; then
    printf 'Expected failure: task %s\n' "$*" >&2
    return 1
  fi
}

# Listing and usage do not install anything.
expected=$("$checkout/scripts/list-stows.sh")
run_task stow
test "$(<"$sandbox/task.log")" = "$expected"
run_task stow:dry
test "$(<"$sandbox/task.log")" = 'task stow:dry -- <name>'
test -z "$(ls -A "$target")"

# A new package needs no Taskfile edits, and mirrors HOME including executables.
package="$checkout/payload/fixture"
mkdir -p "$package/.config/fixture" "$package/.local/bin"
printf 'managed\n' >"$package/.config/fixture/config"
printf 'spaced\n' >"$package/.config/fixture/file with spaces"
printf '#!/bin/sh\nexit 0\n' >"$package/.local/bin/fixture"
chmod +x "$package/.local/bin/fixture"
printf 'ignored\n' >"$package/.config/fixture/.DS_Store"
run_task stow
grep -qxF fixture "$sandbox/task.log"
run_task stow:dry -- fixture
test -z "$(ls -A "$target")"
run_task stow -- fixture
test -L "$target/.config/fixture/config"
test -L "$target/.config/fixture/file with spaces"
test -L "$target/.local/bin/fixture"
test -x "$target/.local/bin/fixture"
cmp "$package/.config/fixture/config" "$target/.config/fixture/config"
test ! -L "$target/.config/fixture"
test ! -e "$target/.config/fixture/.DS_Store"
test ! -e "$target/.config/nvim"

# No directory folding: files applications create stay outside the repository.
printf 'local\n' >"$target/.config/fixture/local-state"
test ! -e "$package/.config/fixture/local-state"
run_task stow:dry -- fixture
run_task stow -- fixture
test "$(<"$target/.config/fixture/local-state")" = local

# Stow previews report conflicts without changing the existing file.
rm "$target/.config/fixture/config"
printf 'keep my config\n' >"$target/.config/fixture/config"
reject_task stow:dry -- fixture
test "$(<"$target/.config/fixture/config")" = 'keep my config'
reject_task stow -- fixture
test "$(<"$target/.config/fixture/config")" = 'keep my config'

# Even identical regular files must be imported deliberately, never overwritten.
cp "$package/.config/fixture/config" "$target/.config/fixture/config"
reject_task stow -- fixture
test ! -L "$target/.config/fixture/config"

# Neither broken links nor blocked parent paths may be replaced.
rm "$target/.config/fixture/config"
ln -s missing "$target/.config/fixture/config"
reject_task stow -- fixture
test "$(readlink "$target/.config/fixture/config")" = missing
target="$sandbox/blocked home"
mkdir -p "$target"
printf 'blocked\n' >"$target/.config"
reject_task stow -- fixture
test "$(<"$target/.config")" = blocked
rm "$target/.config"
ln -s missing "$target/.config"
reject_task stow -- fixture
test "$(readlink "$target/.config")" = missing

# Unsupported flags, traversal and multiple names fail without installing files.
target="$sandbox/invalid arguments home"
mkdir -p "$target"
for mode in stow stow:dry; do
  for name in missing ../payload/fixture /tmp --linux --mac '-fixture' 'fixture/'; do
    reject_task "$mode" -- "$name"
    test -z "$(ls -A "$target")"
  done
  reject_task "$mode" -- fixture nvim
  test -z "$(ls -A "$target")"
done

echo 'PASS: payload discovery, previews, installs, repeat installs, conflicts and arguments'
