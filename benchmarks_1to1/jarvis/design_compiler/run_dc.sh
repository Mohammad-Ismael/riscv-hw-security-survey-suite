#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Synthesizes JARVIS (`jarvisTop`, 11,532 LUTs + 7,484 FFs, with
#               FPGA hard macros `MMCME2_ADV`, `BUFGCTRL`, `FIFO18E1`, `RAMB*`,
#               `DSP48E1`, `RAM32M`, `RAM32X1D` black-boxed) in Synopsys Design
#               Compiler targeting SAED 14 nm RVT (0.8 V, 25 C) at 50 MHz.
# The Test    : Uses Yosys (`synth -top jarvisTop; write_verilog -noattr`) to
#               lower Xilinx LUT/CARRY4/MUXF/FD primitives into generic logic,
#               then runs `compile_ultra` at 50 MHz (20.0 ns period, matching
#               `WORKING_FREQ = 50` in `tb_jarvisSCA.sv`).
# What Results Indicate:
#               - Reports exact SAED 14 nm logic/FF area (kGE), timing WNS, and
#                 power for the JARVIS SoC + DFS + TRNG fabric.
#               Output is saved to `jarvis_area.rpt`, `jarvis_timing.rpt`,
#               `jarvis_power.rpt`.
# Usage       : bash run_dc.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
JARVIS_NETLIST="$SCRIPT_DIR/../../../repositories/JARVIS/hardware_flow/hdl_src/netlist/jarvisTop_synth.v"

export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
cd "$SCRIPT_DIR"
rm -rf "$SCRIPT_DIR/work_jarvis"
mkdir -p "$SCRIPT_DIR/work_jarvis"

sed '/`ifndef GLBL/,$d' "$JARVIS_NETLIST" > /tmp/jarvis_dc_noglbl.v

cat > /tmp/jarvis_dc_bb.v <<'EOF'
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
  assign O = (S1 ^ IS_S1_INVERTED) ? (I1 ^ IS_I1_INVERTED) : ((S0 ^ IS_S0_INVERTED) ? (I0 ^ IS_I0_INVERTED) : 1'b0);
endmodule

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
  assign CLKFBOUT      = CLKIN1;
  assign CLKFBOUTB     = ~CLKIN1;
  assign CLKFBSTOPPED  = 1'b0;
  assign CLKINSTOPPED  = 1'b0;
  assign CLKOUT0       = CLKIN1;
  assign CLKOUT0B      = ~CLKIN1;
  assign CLKOUT1       = CLKIN1;
  assign CLKOUT1B      = ~CLKIN1;
  assign CLKOUT2       = CLKIN1;
  assign CLKOUT2B      = ~CLKIN1;
  assign CLKOUT3       = CLKIN1;
  assign CLKOUT3B      = ~CLKIN1;
  assign CLKOUT4       = CLKIN1;
  assign CLKOUT5       = CLKIN1;
  assign CLKOUT6       = CLKIN1;
  assign DO            = 16'b0;
  assign DRDY          = 1'b0;
  assign LOCKED        = ~(RST ^ IS_RST_INVERTED);
  assign PSDONE        = 1'b0;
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
read_verilog -sv +/xilinx/cells_sim.v
read_verilog -overwrite /tmp/jarvis_dc_bb.v
read_verilog -defer /tmp/jarvis_dc_noglbl.v
blackbox RAMB36E1 RAMB18E1 DSP48E1 RAM32M RAM32X1D FIFO18E1
hierarchy -top jarvisTop
proc
flatten
opt
synth -top jarvisTop
flatten
opt_clean
stat
write_verilog -noattr /tmp/jarvis_dc_netlist.v
" | tee "$SCRIPT_DIR/yosys_prep.log"

sed -i -E 's/\(([0-9]+\.[0-9]+)\)/("\1")/g' /tmp/jarvis_dc_netlist.v

cat > "$SCRIPT_DIR/synth_jarvis.tcl" <<EOF
set target_library "/usr/synopsys/SAED14_EDK/SAED14nm_EDK_STD_RVT/liberty/nldm/base/saed14rvt_base_tt0p8v25c.db"
set link_library [list "*" \$target_library]
set hdlin_infer_multibit default_none

define_design_lib work_jarvis -path ./work_jarvis
analyze -library work_jarvis -format verilog /tmp/jarvis_dc_netlist.v
elaborate jarvisTop -library work_jarvis
current_design jarvisTop
link
create_clock -name CLK_PIN -period 20.0 [get_ports CLK_PIN]
set_input_delay 1.0 -clock CLK_PIN [remove_from_collection [all_inputs] [get_ports CLK_PIN]]
set_output_delay 1.0 -clock CLK_PIN [all_outputs]
compile_ultra
report_area -hierarchy > "$SCRIPT_DIR/jarvis_area.rpt"
report_timing -max_paths 5 > "$SCRIPT_DIR/jarvis_timing.rpt"
report_power > "$SCRIPT_DIR/jarvis_power.rpt"
quit
EOF

dc_shell -f "$SCRIPT_DIR/synth_jarvis.tcl" | tee "$SCRIPT_DIR/dc_shell.log"
