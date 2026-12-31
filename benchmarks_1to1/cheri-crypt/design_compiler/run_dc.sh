#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/local/oss-cad-suite/bin:/usr/synopsys/syn/O-2018.06-SP5-3/bin:/usr/synopsys/vcs/T-2022.06-SP2/bin:$PATH"
cd "$(dirname "$0")"
for variant in protected base; do
  mkdir -p "$variant/work"
  (cd "$variant" && export variant && dc_shell -64 -f ../synth.tcl | tee dc.log)
  if grep -q "^Error:" "$variant/dc.log"; then exit 1; fi
done
