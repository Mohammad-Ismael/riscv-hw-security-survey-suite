# JARVIS FPGA netlist verification

## 1. Published system and released design

Zoni, Galimberti and Galli, [IEEE Transactions on Computers, 2025](https://doi.org/10.1109/TC.2025.3551936), evaluate an RV32IM SoC with 256 kB of main memory on a CW305 Artix-7 (xc7a100tftg256-1). [Table I and the experimental setup](https://arxiv.org/pdf/2407.17432#page=9) report resource utilization after placement and routing. The CPU target is 100 MHz and the rest of the SoC targets 50 MHz. The frequency actuator uses two MMCMs. The released netlist contains three across the whole design.

| Evidence | LUTs | Flip-flops | DSPs | Memory |
| --- | ---: | ---: | ---: | --- |
| Paper, Table I (whole SoC) | 10,667 | 7,563 | 4 | 66 BRAMs |
| [Supplied netlist](https://github.com/hardware-fab/JARVIS/blob/76f90293958ad85afbd7c261ed45bcc99e8add7e/hardware_flow/hdl_src/netlist/jarvisTop_synth.v), textual declarations | 11,544 | 7,484 | 4 | 65 RAMB36E1 and 1 RAMB18E1 |
| Yosys 0.71+211, final hierarchy | 11,532 | 6,920 | 4 | 65 RAMB36E1 and 1 RAMB18E1 |

The [counter](count_resources.py) counts each matching declaration in the file once. Yosys counts instances in the elaborated design after optimization. The source tally includes 1,133 LUT5, 3,825 LUT6 and 6,745 FDRE declarations. Yosys lists 1,127, 3,819 and 6,181 respectively. The other counted LUT and FF types agree. RAMB counts exclude FIFO18E1 and distributed RAM. Yosys reported 343 undriven wires before optimization and zero problems at the final check. Optimization can remove unused logic. The final count does not establish functional equivalence. These measures do not provide an unprotected baseline or a percentage cost for countermeasures.

## 2. Reproduction

Follow the [Linux walkthrough](LINUX.md) and run `bash reproduce.sh all` here. Use [verify.py](verify.py) to check the results. The older `bash repositories/run_jarvis.sh` command from the survey root writes directly into the checkout. The runner pins upstream revision 76f90293958ad85afbd7c261ed45bcc99e8add7e, verifies the netlist SHA-256, runs [Yosys](yosys/run_yosys.sh), compares counts and invokes [Verilator](verilator/run_verilator.sh). The netlist digest is f2d15fabc63892aa869ef1ddd6f9b6173b37bb7ef509acf4220ba04fa2f69969.

## 3. Simulation scope

The [bench](tb_jarvis.sv) drives a 50 MHz input. It checks reset and RX at the input buffers, allows 50 settling cycles after each reset release and counts rising edges on the modeled internal clock. It samples TX high and trigger low on both phases, and separately watches for simulated transitions during the observation windows. Short RX pulses exercise the input path without sending a valid UART frame.

The [primitive models](vcs/xil_extra_prims.sv) forward the input clock through the MMCM and simplify lock and FIFO behavior. The model cannot validate physical clock changes, startup timing or entropy. These pin checks establish neither CPU boot nor program execution. No key-dependent workload, power traces or countermeasure efficacy was tested.

## 4. Simulation evidence

Archived VCS and Verilator runs passed the earlier two checks (one post-reset sample and 200 rising-edge idle samples).

Verilator 5.055 observed 3,784 modeled clock edges over four idle windows. No output transition was detected during those windows.

~~~text
PASS reset=10 idle=200 RX_low=0 clock_edges=200
PASS reset=100 idle=512 RX_low=1 clock_edges=512
PASS reset=4 idle=1024 RX_low=2 clock_edges=1024
PASS reset=16 idle=2048 RX_low=4 clock_edges=2048
PASS JARVIS: 7568 idle samples
~~~

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

See [Linux observations](linux-observations.txt) for the new run and checks against archived values. The archived [area report](design_compiler/jarvis_area.rpt) lists 34,231 cells and 15,203.714252 square micrometers, or 48.92 kGE using 310.8 square micrometers per kGE. [Worst slack](design_compiler/jarvis_timing.rpt) was +4.07 ns at a 20 ns input constraint. Macro area is zero. These are partial fabric estimates after lowering an FPGA netlist, with memory, DSP and clocking macros excluded.

The [power report](design_compiler/jarvis_power.rpt) prints 37.7888 mW dynamic and 4.2737 microwatts leakage, implying approximately 37.7931 mW. Its grouped total is 36.3759 mW. Switching power differs between the two sections (37.5245 versus 36.1072 mW), as does leakage (4.2737 versus 4.2732 microwatts). We leave aggregate power unresolved. This estimate cannot substitute for a board measurement or a leakage trace.
