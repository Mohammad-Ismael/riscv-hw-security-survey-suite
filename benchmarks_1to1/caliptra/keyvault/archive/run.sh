set -e

vcs -full64 -sverilog -timescale=1ns/1ps -top tb -f inputs.f tb.sv -o simv > build.log 2>&1
./simv > result.log 2>&1
echo DONE
