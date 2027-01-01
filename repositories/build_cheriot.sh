#!/usr/bin/env bash
# Legacy entry point. The survey runs a fixed suite, never a cycle-count proxy.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
mode=${1:-verilator}
if [[ $mode =~ ^[0-9]+$ ]]; then
  echo "The cycle-count argument is obsolete. Running five directed groups." >&2
  mode=verilator
fi
exec bash "$here/../benchmarks_1to1/cheriot_ibex/reproduce.sh" "$mode"
