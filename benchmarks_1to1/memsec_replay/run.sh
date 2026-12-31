#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
cd "$(dirname "$0")"
mkdir -p build
cd build
p=../../../repositories/memsec/repo
test "$(cd "$p" && git rev-parse HEAD)" = 7a12ca4bbe3e108ad2cf3dfe82984cc72686d22c
python3 ../prepare.py
opts=(--std=08 -fsynopsys -frelaxed)
ghdl -i "${opts[@]}" $(find src -name '*.vhd*') ram.vhd test.vhd
# The BZU runtime references C23 strtol from the FST tracing library.
# This experiment uses decimal command arguments and does not enable FST.
printf '%s\n' '#include <stdlib.h>' 'long __isoc23_strtol(const char *s, char **end, int base) { return strtol(s,end,base); }' | gcc -x c -c -o compat.o -
ghdl -m "${opts[@]}" -Wl,compat.o replay_tb
rc=0
./replay_tb -gTREE_ROOTS=1 -gTREE_ARITY=8 -gDATA_BLOCK_SIZE=64 --stop-time=500us --assert-level=failure > sim.log 2>&1 || rc=$?
grep -E "assertion error|assertion failure|INTERNAL AUTH|CONTROL RESTORED|READ expected|REPLAY beat|STORE |STALE DIFFERENT|REPLAY TEST" sim.log > ../observations.txt
if (( rc != 0 )); then exit "$rc"; fi
grep -E "STORE |READ expected|REPLAY TEST|STALE DIFFERENT" sim.log
grep -q "STALE DIFFERENT" sim.log
if grep 'assertion error' sim.log | grep -v 'stream_data_block_filter.vhd:138:5:@0ms:'; then exit 1; fi
grep -q "REPLAY TEST PASS" sim.log
