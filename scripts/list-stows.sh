#!/usr/bin/env bash
set -euo pipefail

payload=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../payload" && pwd)
find "$payload" -mindepth 1 -maxdepth 1 -type d -exec basename {} \; | sort
