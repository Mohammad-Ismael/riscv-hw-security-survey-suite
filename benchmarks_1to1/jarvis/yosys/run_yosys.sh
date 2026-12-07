#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Elaborates and synthesizes JARVIS's post-Vivado Artix-7 netlist
#               (`jarvisTop_synth.v`, 11,544 LUTs, 7,484 FFs, 3 MMCME2_ADV,
#               66 BRAMs, 4 DSPs) in Yosys (`0.71+211`) using Xilinx `cells_sim.v`
#               with hard macros (`MMCME2_ADV`, `RAMB*`, `DSP48E1`) black-boxed.
# The Test    : Reads `+/xilinx/cells_sim.v` as a cell library, reads
#               `jarvisTop_synth.v`, black-boxes FPGA hard macros, runs
#               `synth -top jarvisTop` and `stat`.
# What Results Indicate:
#               - Reports technology-independent generic gate & flip-flop counts
#                 for the entire JARVIS RISC-V SCA SoC + DFS/TRNG fabric.
#               Output is saved to `yosys.log`.
# Usage       : bash run_yosys.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
JARVIS_NETLIST="$SCRIPT_DIR/../../../repositories/JARVIS/hardware_flow/hdl_src/netlist/jarvisTop_synth.v"

export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
cd "$SCRIPT_DIR"

sed '/`ifndef GLBL/,$d' "$JARVIS_NETLIST" > /tmp/jarvisTop_synth_noglbl.v

cat > /tmp/jarvis_xil_bb.v <<'EOF'
(* blackbox *)
module BUFGCTRL #(
  parameter integer INIT_OUT = 0,
  parameter PRESELECT_I0 = "FALSE",
  parameter PRESELECT_I1 = "FALSE",
  parameter SIM_DEVICE = "7SERIES",
  parameter [0:0] IS_CE0_INVERTED = 1'b0,
  parameter [0:0] IS_CE1_INVERTED = 1'b0,
  parameter [0:0] IS_I0_INVERTED = 1'b0,
  parameter [0:0] IS_I1_INVERTED = 1'b0,
  parameter [0:0] IS_IGNORE0_INVERTED = 1'b0,
  parameter [0:0] IS_IGNORE1_INVERTED = 1'b0,
  parameter [0:0] IS_S0_INVERTED = 1'b0,
  parameter [0:0] IS_S1_INVERTED = 1'b0
) (
  output O,
  input CE0, input CE1, input I0, input I1, input IGNORE0, input IGNORE1, input S0, input S1
);
endmodule

(* blackbox *)
module MMCME2_ADV #(
  parameter BANDWIDTH = "OPTIMIZED",
  parameter real CLKFBOUT_MULT_F = 5.0,
  parameter real CLKFBOUT_PHASE = 0.0,
  parameter CLKFBOUT_USE_FINE_PS = "FALSE",
  parameter real CLKIN1_PERIOD = 0.0,
  parameter real CLKIN2_PERIOD = 0.0,
  parameter real CLKOUT0_DIVIDE_F = 1.0,
  parameter real CLKOUT0_DUTY_CYCLE = 0.5,
  parameter real CLKOUT0_PHASE = 0.0,
  parameter CLKOUT0_USE_FINE_PS = "FALSE",
  parameter integer CLKOUT1_DIVIDE = 1,
  parameter real CLKOUT1_DUTY_CYCLE = 0.5,
  parameter real CLKOUT1_PHASE = 0.0,
  parameter CLKOUT1_USE_FINE_PS = "FALSE",
  parameter integer CLKOUT2_DIVIDE = 1,
  parameter real CLKOUT2_DUTY_CYCLE = 0.5,
  parameter real CLKOUT2_PHASE = 0.0,
  parameter CLKOUT2_USE_FINE_PS = "FALSE",
  parameter integer CLKOUT3_DIVIDE = 1,
  parameter real CLKOUT3_DUTY_CYCLE = 0.5,
  parameter real CLKOUT3_PHASE = 0.0,
  parameter CLKOUT3_USE_FINE_PS = "FALSE",
  parameter CLKOUT4_CASCADE = "FALSE",
  parameter integer CLKOUT4_DIVIDE = 1,
  parameter real CLKOUT4_DUTY_CYCLE = 0.5,
  parameter real CLKOUT4_PHASE = 0.0,
  parameter CLKOUT4_USE_FINE_PS = "FALSE",
  parameter integer CLKOUT5_DIVIDE = 1,
  parameter real CLKOUT5_DUTY_CYCLE = 0.5,
  parameter real CLKOUT5_PHASE = 0.0,
  parameter CLKOUT5_USE_FINE_PS = "FALSE",
  parameter integer CLKOUT6_DIVIDE = 1,
  parameter real CLKOUT6_DUTY_CYCLE = 0.5,
  parameter real CLKOUT6_PHASE = 0.0,
  parameter CLKOUT6_USE_FINE_PS = "FALSE",
  parameter COMPENSATION = "ZHOLD",
  parameter integer DIVCLK_DIVIDE = 1,
  parameter [0:0] IS_CLKINSEL_INVERTED = 1'b0,
  parameter [0:0] IS_PSEN_INVERTED = 1'b0,
  parameter [0:0] IS_PSINCDEC_INVERTED = 1'b0,
  parameter [0:0] IS_PWRDWN_INVERTED = 1'b0,
  parameter [0:0] IS_RST_INVERTED = 1'b0,
  parameter real REF_JITTER1 = 0.01,
  parameter real REF_JITTER2 = 0.01,
  parameter SS_EN = "FALSE",
  parameter SS_MODE = "CENTER_HIGH",
  parameter integer SS_MOD_PERIOD = 10000,
  parameter STARTUP_WAIT = "FALSE"
) (
  output CLKFBOUT, output CLKFBOUTB, output CLKFBSTOPPED, output CLKINSTOPPED,
  output CLKOUT0, output CLKOUT0B, output CLKOUT1, output CLKOUT1B,
  output CLKOUT2, output CLKOUT2B, output CLKOUT3, output CLKOUT3B,
  output CLKOUT4, output CLKOUT5, output CLKOUT6,
  output [15:0] DO, output DRDY, output LOCKED, output PSDONE,
  input CLKFBIN, input CLKIN1, input CLKIN2, input CLKINSEL,
  input [6:0] DADDR, input DCLK, input DEN, input [15:0] DI, input DWE,
  input PSCLK, input PSEN, input PSINCDEC, input PWRDWN, input RST
);
endmodule

(* blackbox *)
module FIFO18E1 #(
  parameter ALMOST_EMPTY_OFFSET = 13'h0080,
  parameter ALMOST_FULL_OFFSET = 13'h0080,
  parameter integer DATA_WIDTH = 4,
  parameter integer DO_REG = 1,
  parameter EN_SYN = "FALSE",
  parameter FIFO_MODE = "FIFO18",
  parameter FIRST_WORD_FALL_THROUGH = "FALSE",
  parameter [35:0] INIT = 36'h0,
  parameter [0:0] IS_RDCLK_INVERTED = 1'b0,
  parameter [0:0] IS_RDEN_INVERTED = 1'b0,
  parameter [0:0] IS_RSTREG_INVERTED = 1'b0,
  parameter [0:0] IS_RST_INVERTED = 1'b0,
  parameter [0:0] IS_WRCLK_INVERTED = 1'b0,
  parameter [0:0] IS_WREN_INVERTED = 1'b0,
  parameter SIM_DEVICE = "7SERIES",
  parameter [35:0] SRVAL = 36'h0
) (
  output ALMOSTEMPTY, output ALMOSTFULL,
  output [31:0] DO, output [3:0] DOP,
  output EMPTY, output FULL,
  output [11:0] RDCOUNT, output RDERR,
  output [11:0] WRCOUNT, output WRERR,
  input [31:0] DI, input [3:0] DIP,
  input RDCLK, input RDEN, input REGCE, input RST, input RSTREG,
  input WRCLK, input WREN
);
endmodule
EOF

yosys -p "
read_verilog -lib +/xilinx/cells_sim.v
read_verilog -overwrite -lib /tmp/jarvis_xil_bb.v
read_verilog -defer /tmp/jarvisTop_synth_noglbl.v
blackbox MMCME2_ADV RAMB36E1 RAMB18E1 DSP48E1 xil_internal_svlib_BRAM_SINGLE_MACRO xil_internal_svlib_BRAM_SINGLE_MACRO__parameterized0
hierarchy -top jarvisTop
proc
flatten
synth -top jarvisTop
stat
" | tee "$SCRIPT_DIR/yosys.log"
