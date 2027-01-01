#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
exec bash "$here/../benchmarks_1to1/protego/reproduce.sh" "${1:-verilator}"
