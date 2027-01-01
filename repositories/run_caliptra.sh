#!/usr/bin/env bash
# Fresh pinned build. See benchmarks_1to1/caliptra/LINUX.md.
set -euo pipefail
exec bash "$(dirname "$0")/../benchmarks_1to1/caliptra/reproduce.sh" "$@"
