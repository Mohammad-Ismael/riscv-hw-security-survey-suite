#!/usr/bin/env bash
# Run the 17 open-source workflows. Never install packages or call commercial tools.
set -euo pipefail
cd "$(dirname "$0")/.."
export PYTHONDONTWRITEBYTECODE=1
exec python3 repositories/run_suite.py "$@"
