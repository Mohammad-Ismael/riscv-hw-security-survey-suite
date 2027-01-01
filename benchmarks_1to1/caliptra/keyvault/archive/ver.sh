set -e
verilator --binary --timing -j 3 --top-module tb -Wno-fatal --timescale 1ns/1ps -f inputs.f tb.sv > verbuild.log 2>&1
./obj_dir/Vtb > ver.log 2>&1
echo DONE