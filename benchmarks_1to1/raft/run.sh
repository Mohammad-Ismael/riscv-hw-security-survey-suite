#!/usr/bin/env bash
set -u
cd "$(dirname "$0")"
for script in vcs/run_vcs.sh verilator/run_verilator.sh yosys/run_yosys.sh design_compiler/run_dc.sh; do
  bash "$script" > "${script%/*}/run.log" 2>&1
  echo "$script rc=$?"
done
