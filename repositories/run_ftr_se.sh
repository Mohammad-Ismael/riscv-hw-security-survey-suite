#!/usr/bin/env bash
# Fresh pinned build. See benchmarks_1to1/ftr_se/LINUX.md.
set -euo pipefail
exec bash "$(dirname "$0")/../benchmarks_1to1/ftr_se/reproduce.sh" "$@"
