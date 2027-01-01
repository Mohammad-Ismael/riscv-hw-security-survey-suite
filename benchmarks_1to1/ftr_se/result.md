# FTR-SE digital PUF path and AXI4-Lite readout

## 1. Published scope

Mohammad, Rahman and Farahmandi, [Required Policies and Properties of the Security Engine of an SoC](https://doi.org/10.1109/iSES52644.2021.00100), iSES 2021, discuss a PUF as a possible source of device identity (p. 415). Table I lists 51 policies. Our two digital modes do not reproduce that policy evaluation. All timing, responses and synthesis results below come from our experiments.

## 2. Implementation

We used [Security-Engine revision 18fe8b2](https://github.com/mashahedurrahman/Security-Engine/tree/18fe8b261c6591db9b5fd179e0d46d8594ec98ae/PUF_final). Mode 00 selects the LFSR scrambler (enrollment label in our harness). Mode 01 selects the ECC decoder. Fixed digital inputs cannot measure physical uniqueness, stability or unclonability.

## 3. Our Experimental Setup

| Attribute | Our Simulation & Synthesis Setup (`BZU_Account`) |
|---|---|
| **HDL Simulators** | **Our Synopsys VCS** `T-2022.06-SP2` (`-full64 -sverilog`) and **Our Verilator** `5.055 devel` (`--binary --timing`) |
| **Testbench** | Original completion bench [`tb_ftr_se_puf.sv`](tb_ftr_se_puf.sv) instantiating `PUF_Top` and `PUF_wrapper` at `100 MHz` (`10.0 ns`) |
| **RTL Synthesis & Timing** | **Yosys** `0.71+211` (`read_verilog`) and **Synopsys Design Compiler** `O-2018.06-SP5-3` (`compile_ultra`) |
| **Target Technology / PDK** | **SAED 14 nm RVT** (`saed14rvt_base_tt0p8v25c.db`, `0.8 V`, `25 C`, `ND2_1` = `0.3108 um^2`) @ **100 MHz** (`10.0 ns`, `3.0 ns` I/O delay) |
| **Baseline Reference** | Standalone `PUF_Top` core vs. AXI4-Lite `PUF_wrapper` under identical SAED 14 nm RVT @ 100 MHz constraints |

---

## 4. Archived completion checks and extended Verilator tests

[Linux instructions](LINUX.md) / [Run evidence](linux-observations.txt) / [Checker](verify.py)

The original harness supplied seed A5, eight copies of CAFEBABE and zero helper data. It checked completion and unknown bits, logged only the low 64 bits and left AXI idle. Its historical PASS message overstates coverage.

| Mode | [Archived VCS](evidence/vcs.txt) cycles / low 64 bits | [Archived Verilator](evidence/verilator.txt) cycles / low 64 bits | Finding |
|---|---|---|---|
| Enrollment | 260 / 395720baf8ddec05 | 260 / 395720baf8ddec05 | Logged portion agrees |
| Decode | 30 / 3da74ba18fae7503 | 286 / 3da74ba18fae7000 | Timing and data disagree. Cause unresolved |

### Extended Verilator 5.055 run

From this directory run `bash verilator/run_extended.sh` with the checkout under `repositories/ftr_se/repo`. See the [testbench](tb_extended.sv) and [transcript](evidence/extended.txt).

- Both modes repeated across all 256 bits for identical inputs. The test checks the archived Verilator low words and 260/286 busy cycles from first low to next high on PUF_Done. Sampling from Go deassertion adds one cycle. Changing the seed to 5A changed enrollment. Changing helper data with a fixed second input changed decode.
- The AXI harness checked seed byte strobes, distinct input and helper register ordering, busy/done transitions and bus responses. All four runs (two inputs per mode) returned the standalone output for all eight ARPROT settings and eight words per setting, giving 256 matching response reads. The wrapper exposed the data under every setting tested. System-level recipient authorization remains untested.
- The standalone and wrapped paths share RTL. Agreement checks integration and repeatability only. No independent ECC reference or new VCS run resolves the historical discrepancy.

### Seed-width comparison

The [upstream wrapper](https://github.com/mashahedurrahman/Security-Engine/blob/18fe8b261c6591db9b5fd179e0d46d8594ec98ae/PUF_final/PUF_wrapper.v#L637-L659) connects a 32-bit ascending vector to an eight-bit input. Each of 32 one-hot register writes produced the expected low byte at the core port. A second build explicitly connected `Challenge_Seed[24:31]` in an isolated copy. The extended responses, cycle counts and all 256 AXI response reads matched between builds. These tests do not explain the older standalone decode discrepancy.

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

[Yosys statistics](evidence/yosys.txt) show 191 core cells and 590 hierarchical cells including the core, a difference of 399. Both builds reproduced these RTL counts. The explicit slice removed the seed resize warning. Yosys also reported an inferred decoder latch and an out-of-range select in the LFSR 32-bit case. The datapath selects an eight-bit LFSR. No technology library or timing target applies to these counts. The archived [Design Compiler reports](design_compiler/) use separate maps.

| Module | Area (um^2) | kGE | Comb / Seq area (um^2) | Cells (Comb / Seq) | Worst slack | Estimated total / leakage |
|---|---:|---:|---:|---:|---:|---:|
| **`PUF_Top`** (Core Only) | `1,187.17` | **3.82 kGE** | `640.20` / `546.96` | `2,460` (`1,865` / `589`) | `+1.87 ns` (MET) | `0.1447 mW` / `3.7144e+05 pW` |
| **`PUF_wrapper`** (AXI4-Lite interface, provisional) | `1,081.10` | **3.48 kGE** | `645.84` / `435.25` | `2,408` (`1,940` / `468`) | `+3.27 ns` (MET) | `0.6265 mW` / `3.0007e+05 pW` |

## 6. Limitations

The [LINK-3 error](evidence/link.txt) concerns the 32-bit Challenge_Seed in PUF_wrapper.v and the 8-bit input in Top.v. The wrapper map has an unresolved core instance. Its area, slack and power are provisional. Neither the sum of the areas nor the separate timing paths establish integrated cost or timing closure. The new Yosys runs do not resolve the archived mapping failure.

## 7. Exact Scripts Used

- **Shared SystemVerilog Testbench:** [`tb_ftr_se_puf.sv`](tb_ftr_se_puf.sv)
- **Synopsys VCS:** [`vcs/run_vcs.sh`](vcs/run_vcs.sh) (`vcs -full64 -sverilog -top tb_ftr_se_puf`)
- **Verilator (`5.055 devel`):** [`verilator/run_verilator.sh`](verilator/run_verilator.sh) (`verilator --binary --timing --top-module tb_ftr_se_puf`)
- **Yosys:** [`yosys/run_yosys.sh`](yosys/run_yosys.sh) (`read_verilog`)
- **Design Compiler (`O-2018.06-SP5-3`):** [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh), [`design_compiler/synth_puf_top.tcl`](design_compiler/synth_puf_top.tcl), & [`design_compiler/synth_puf_wrapper.tcl`](design_compiler/synth_puf_wrapper.tcl)
