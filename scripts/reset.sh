#!/usr/bin/env bash
set -euo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
mode=${1:-run}
if [[ $# -gt 1 || ($mode != run && $mode != dry) ]]; then
  echo 'Usage: task reset[:dry]' >&2
  exit 1
fi

relative_link() {
  local source=$1
  local target_dir=$2
  local common=$target_dir
  local up=
  while [[ $common != / && $source != "$common" && $source != "$common"/* ]]; do
    common=$(dirname -- "$common")
    up+="../"
  done
  if [[ $common == / ]]; then
    printf '%s%s\n' "$up" "${source#/}"
  else
    printf '%s%s\n' "$up" "${source#"$common"/}"
  fi
}

changes=0
conflicts=0
while IFS= read -r name; do
  pkg="$repo/payload/$name"
  shown=0
  while IFS= read -r -d '' src; do
    rel=${src#"$pkg"/}
    target="$HOME/$rel"
    desired=$(relative_link "$src" "$(dirname -- "$target")")
    action="link"
    if [[ -L $target && $(readlink "$target") == "$desired" ]]; then
      action="ok"
    elif [[ -L $target && ! -e $target ]]; then
      case $(readlink "$target") in
        *".dotfiles/payload/"*) action="conflict" ;;
        *".dotfiles/"*) action="replace" ;;
        *) action="conflict" ;;
      esac
    elif [[ -e $target || -L $target ]]; then
      action="conflict"
    fi

    case $action in
      ok) ;;
      replace)
        changes=1
        if [[ $mode == dry ]]; then
          [[ $shown -eq 1 ]] || { printf '%s\n' "$name"; shown=1; }
          printf '  remove ~/%s\n' "$rel"
          printf '  link ~/%s -> %s\n' "$rel" "$desired"
        else
          rm -- "$target"
        fi
        ;;
      link)
        changes=1
        if [[ $mode == dry ]]; then
          [[ $shown -eq 1 ]] || { printf '%s\n' "$name"; shown=1; }
          printf '  link ~/%s -> %s\n' "$rel" "$desired"
        fi
        ;;
      conflict)
        conflicts=1
        if [[ $mode == dry ]]; then
          [[ $shown -eq 1 ]] || { printf '%s\n' "$name"; shown=1; }
          printf '  conflict ~/%s\n' "$rel"
        fi
        ;;
    esac
  done < <(find "$pkg" -type f ! -name .DS_Store -print0)

  if [[ $mode == run ]]; then
    task --dir "$repo" stow -- "$name"
  fi
done < <("$repo/scripts/list-stows.sh")

if [[ $mode == dry && $changes -eq 0 && $conflicts -eq 0 ]]; then
  echo 'No changes.'
fi
if [[ $mode == dry && $conflicts -ne 0 ]]; then
  exit 1
fi
