#!/usr/bin/env bash
set -euo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
mode=${1:-}
shift || true

if [[ $# -eq 0 ]]; then
  case $mode in
    stow) exec "$repo/scripts/list-stows.sh" ;;
    dry)
      echo 'task stow:dry -- <name>'
      exit 0
      ;;
    *)
      echo 'Usage: task stow[:dry] -- <name>' >&2
      exit 1
      ;;
  esac
fi

if [[ $# -ne 1 || $1 == -* ]]; then
  echo 'Usage: task stow[:dry] -- <name>' >&2
  exit 1
fi

package=$1
if [[ ! $package =~ ^[[:alnum:]][[:alnum:]_.-]*$ || ! -d "$repo/payload/$package" ]]; then
  echo "Unknown stow package: $package" >&2
  exit 1
fi

args=(--no-folding --ignore='(^|/)\.DS_Store$' -t "$HOME" -d "$repo/payload" -R "$package")
if [[ $mode == dry ]]; then
  args=(-n -v "${args[@]}")
fi
exec stow "${args[@]}"
