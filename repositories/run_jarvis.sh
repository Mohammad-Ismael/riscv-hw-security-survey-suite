#!/usr/bin/env bash
# Count the supplied netlist and exercise its modeled pins.
set -euo pipefail
cd "$(dirname "$0")"
rev=76f90293958ad85afbd7c261ed45bcc99e8add7e
if [ ! -d JARVIS ]; then
  git clone --no-checkout https://github.com/hardware-fab/JARVIS.git JARVIS
  (cd JARVIS && git checkout --detach "$rev")
fi
if [ "$(cd JARVIS && git rev-parse HEAD)" != "$rev" ]; then
  echo "Expected JARVIS revision $rev. Existing checkout left unchanged." >&2
  exit 1
fi
cd ../benchmarks_1to1/jarvis
bash yosys/run_yosys.sh
python3 count_resources.py
bash verilator/run_verilator.sh
