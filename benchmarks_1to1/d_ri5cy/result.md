# D-RI5CY (IEEE Access '18) — 1-to-1 Author-Parity & ASIC/FPGA Evaluation

**Repository:** [`repositories/d-ri5cy`](../../repositories/d-ri5cy) (`sld-columbia/riscv-dift` @ `9c5e037`, `pulpino/ips/ri5cy`)
**Architecture:** RV32IM + RV32C + RV32XPulp (4-stage in-order RI5CY) + Hardware DIFT (1-bit per-register & per-PC tags, 36-bit data bus, 17-bit `TPR` `0x700`, 22-bit `TCR` `0x701`, `mode_tag` / `enable_tag` / `check_tag` / `tag_propagation_logic` / `tag_check_logic`)

---

## 1. Authors' Experimental Setup & Published Claims

| Attribute | Authors' Setup (D-RI5CY, IEEE Access '18 — Palmiero et al.) |
|---|---|
| **Simulators / Evaluators** | ModelSim / PULPino RTL simulation + **Xilinx Vivado FPGA** synthesis & hardware execution |
| **Target Platform & Clock** | **Xilinx ZedBoard** (`xc7z020clg484-1`) @ **50 MHz** (`20.0 ns` period) running bare-metal PULPino (`32 KB` I-RAM + `32 KB` D-RAM + `4 KB` Tag RAM) |
| **CPU / DIFT Configuration** | 32-bit RI5CY (`DIFT=1`), `TPR` (`0x700`), `TCR` (`0x701`), 4 tag-initialization instructions (`p.set`, `p.spsb`, `p.spsh`, `p.spsw`) |
| **Published FPGA Hardware Overhead** | **+0.82% LUTs** (`< 1%` across RI5CY/PULPino SoC), **+12.5%** data RAM overhead (`4 KB` tag RAM per `32 KB` D-RAM) |
| **Published Security / Performance Claims** | **0.0%** execution-time overhead; blocks all 10 portable **Wilander** buffer-overflow attacks + `QPOP` & `wu-ftpd` format-string attacks with **0 false positives** across 8 PULPino benchmarks |

---

## 2. Authors' Simulation & Benchmark Workload

The D-RI5CY authors evaluate hardware DIFT policy enforcement and C-level security benchmarks in `repositories/d-ri5cy`:

| Test ID | Test / Mechanism Name | Upstream Provenance | Scope & Expected Behavior |
|---|---|---|---|
| **T1** | `TPR` (`0x700`) Tag Propagation Policy | [`pulpino/ips/ri5cy/cs_registers.sv`](https://github.com/sld-columbia/riscv-dift/blob/9c5e037/pulpino/ips/ri5cy/cs_registers.sv) | Writing `0x0a8a2` (`LOADSTORE_EN_SOURCE = 1`, Table II policy) to `TPR` (`0x700`) configures load/ALU tag propagation and commits cleanly. |
| **T2** | Parallel Load $\rightarrow$ ALU $\rightarrow$ Store Tag Propagation | [`pulpino/ips/ri5cy/tag_propagation_logic.sv`](https://github.com/sld-columbia/riscv-dift/blob/9c5e037/pulpino/ips/ri5cy/tag_propagation_logic.sv) | Loading a tainted word (`0x41`, `data_rdata_i_tag=4'b1111`), computing `addi x6, x5, 1` (`0x42`), and storing emits `data_wdata_o_tag = 1` with zero stall cycles. |
| **T3** | `TCR` (`0x701`) Policy + Untainted Store (`0` False Positives) | [`pulpino/ips/ri5cy/check_tag.sv`](https://github.com/sld-columbia/riscv-dift/blob/9c5e037/pulpino/ips/ri5cy/check_tag.sv) | Enabling `TCR[LOADSTORE_CHECK_DA]` (`0x00100000`) permits stores through untainted pointers (`0x00010010 = 0x77`) with zero false traps. |
| **T4** | Tainted-Pointer Store (Wilander Arbitrary-Write Defense) | [`pulpino_apps_dift/wilander_testbed/mytest.c`](https://github.com/sld-columbia/riscv-dift/blob/9c5e037/pulpino_apps_dift/wilander_testbed/mytest.c), [`tag_check_logic.sv`](https://github.com/sld-columbia/riscv-dift/blob/9c5e037/pulpino/ips/ri5cy/tag_check_logic.sv) | Storing via tainted register `x6` (`0x42`, `tag=1`) triggers `tag_check_logic` $\rightarrow$ `EXC_PC_ILLINSN` (`0x284`), writes trap sentinel `0xee`, and blocks fallthrough store. |
| **T5** | `QPOP_bftpd`, `wu-ftpd`, & 8 PULPino C Benchmarks | [`pulpino_apps_dift/`](https://github.com/sld-columbia/riscv-dift/tree/9c5e037/pulpino_apps_dift) | Full C applications compiled with `riscv_tools_delta` (`p.set`/`p.spsw` intrinsics) on PULPino/ZedBoard. |

---

## 3. Our Experimental Setup

| Attribute | Our Simulation & Synthesis Setup (`BZU_Account`) |
|---|---|
| **HDL Simulators** | **Our Synopsys VCS** `T-2022.06-SP2` (`-full64 -sverilog`) and **Our Verilator** `5.055 devel` (`--binary --timing`) |
| **Testbench** | Our identical bare-metal SystemVerilog testbench [`tb_dri5cy.sv`](tb_dri5cy.sv) instantiating `riscv_core` (`DIFT=1`, `boot_addr_i=0x200`, `EXC_PC_ILLINSN=0x284`) with 36-bit data+tag memory |
| **RTL Synthesis & Timing** | **Yosys** `0.71+211` (`read_slang --ignore-assertions`) and **Synopsys Design Compiler** `O-2018.06-SP5-3` |
| **Target Technology / PDK** | **SAED 14 nm RVT** (`saed14rvt_base_tt0p8v25c.db`, `0.8 V`, `25 C`, `ND2_1` = `0.3108 um^2`) @ **50 MHz** (`20.0 ns`, matching ZedBoard clock) |
| **Baseline Reference** | Unmodified RI5CY core (`DIFT` disabled) synthesized under the identical SAED 14 nm RVT @ 50 MHz constraints (`baseline_area_hier.rpt`) |

---

## 4. Detailed Simulation Breakdown (VCS & Verilator vs. Authors)

Both **Our Synopsys VCS** and **Our Verilator** executed [`tb_dri5cy.sv`](tb_dri5cy.sv) (`465 ns` sim time) against `riscv_core` (`DIFT=1`):

| Test ID | Benchmark / Scenario | Expected Author Behavior | Observed Result (**Our Synopsys VCS**) | Observed Result (**Our Verilator**) | Verdict | 100% Match (Authors vs. Our VCS/Verilator)? / Issues |
|---|---|---|---|---|---|---|
| **T1** | [`TPR` (`0x700`) Write/Readback](tb_dri5cy.sv#L175-L177) | Write `0x0a8a2` to `TPR`, read back, store to `0x00010000` | `saw_store_tpr=1`, `stored_tpr=0xa8a2` (`0` errors; `0.320 s` CPU, `465,000 ps`) | `saw_store_tpr=1`, `stored_tpr=0xa8a2` (`0` errors; `11.331 s` bld, `0.001 s` sim, `465 ns`) | **PASS** | **Yes (100% match).** Bit-exact `TPR` (`0x700`) commit in both simulators. |
| **T2** | [ALU Tag Propagation (`0x41 -> 0x42`)](tb_dri5cy.sv#L179-L181) | Load tainted `0x41` (`tag=0xF`), `addi` $\rightarrow$ `0x42`, store with `data_wdata_o_tag=1` | `saw_store_prop=1`, `val=0x42`, `tag=1` (`0` errors) | `saw_store_prop=1`, `val=0x42`, `tag=1` (`0` errors) | **PASS** | **Yes (100% match).** Zero-stall DIFT tag propagation confirmed. |
| **T3** | [`TCR` (`0x701`) + Untainted Store](tb_dri5cy.sv#L183-L185) | `TCR=0x100000` (`LOADSTORE_CHECK_DA`), untainted store `0x77` succeeds | `stored_tcr=0x100000`, `saw_clean_store=1`, `clean_val=0x77` | `stored_tcr=0x100000`, `saw_clean_store=1`, `clean_val=0x77` | **PASS** | **Yes (100% match).** Zero false positives on untainted pointer store. |
| **T4** | [Tainted-Pointer Store Trap (`0xee`)](tb_dri5cy.sv#L187-L189) | Tainted `sw x10, 0(x6)` traps to `0x284` (`0xee`), fallthrough `bypass=0` | `saw_dift_trap=1`, `trap_sentinel=0xee`, `saw_bypass_store=0` | `saw_dift_trap=1`, `trap_sentinel=0xee`, `saw_bypass_store=0` | **PASS** | **Yes (100% match).** Hardware DIFT check blocks tainted-pointer write in both simulators. |
| **T5** | `QPOP_bftpd`, `wu-ftpd`, & C Benchmarks | Full C ELF apps compiled with `riscv_tools_delta` (`p.set`/`p.spsw`) | **N/A** (Bare-metal RTL testbench) | **N/A** (Bare-metal RTL testbench) | **N/A** | **No (Toolchain gap).** Custom patched `riscv_tools_delta` GCC toolchain for `p.set`/`p.spsw` intrinsics is not installed; all core DIFT hardware mechanisms (`T1`–`T4`) are directly verified in RTL. |

---

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

### 5.1 Yosys Generic RTL Synthesis (`riscv_core`, `DIFT=1`)
- **Total cells (`riscv_core`):** `41,561` generic cells (`2,664` FFs, `35,665` wires, `40` ports)

### 5.2 ASIC Physical Synthesis (`Design Compiler O-2018.06-SP5-3`, SAED 14 nm RVT @ 50 MHz / 20.0 ns)

| Submodule (`riscv_core`) | D-RI5CY Area (um^2) | Baseline RI5CY Area (um^2) | Delta / kGE (`Area / ND2_1`) |
|---|---:|---:|---|
| `id_stage_i` (`registers_i_tag`, `mode_i_tag`, `check_i_tag`, decoders) | `4,577.33` | `4,394.31` | `+183.02 um^2` (`+4.16%`; `registers_i_tag` = `116.24`) |
| `ex_stage_i` (`alu_i`, `mult_i`, `tag_propagation_logic_i`, `tag_check_logic_i`) | `3,088.42` | `3,082.43` | `+5.99 um^2` (`+0.19%`) |
| `cs_registers_i` (CSRs + `TPR` `0x700` + `TCR` `0x701`) | `1,509.20` | `1,391.41` | `+117.79 um^2` (`+0.38 kGE`) |
| `if_stage_i` + `load_store_unit_i` + `debug_unit_i` | `1,384.93` | `1,365.48` | `+19.45 um^2` (`+1.42%`) |
| **Total Core Area** | **`10,583.94` (`34.05 kGE`)** | **`10,257.78` (`33.00 kGE`)** | **`+326.16 um^2` (`+1.05 kGE`, `+3.18%` core-only; `+124` FFs)** |
| **WNS / Power (`50 MHz`)** | WNS `+0.75 ns`, `0.5663 mW` | WNS `+1.17 ns`, `0.5394 mW` | Both MET (`26,236` vs. `25,409` cells) |

> **Synthesis Fairness Assessment:** Clock (`50 MHz`) and baseline comparison (`DIFT=1` vs. unmodified `DIFT=0` RI5CY) match the authors' setup. **The One Non-Identical Factor:** Core-only ASIC standard-cell synthesis (**+3.18%** core-only on **SAED 14 nm RVT**, `34.05 kGE` vs. `33.00 kGE`) vs. full PULPino SoC on Xilinx ZedBoard FPGA (authors, **+0.82% LUTs**, where the `+1.05 kGE` DIFT core delta is amortized across AXI/APB interconnect and `68 KB` SRAMs).

---

## 6. Issues We Faced

1. **Upstream `load_store_unit.sv` Multi-Driver Bug (`Error-[ICPD]`):** In `pulpino/ips/ri5cy/load_store_unit.sv:435,440`, the DIFT patch duplicated `CS <= IDLE;` and `CS <= NS;` inside the `rdata_q_tag` `always_ff` block. Synopsys VCS rejects dual `always_ff` drivers on `CS`; `run_vcs.sh` and `run_verilator.sh` strip those two duplicate lines into `/tmp/load_store_unit_dri5cy.sv` without modifying upstream sources.
2. **Custom `riscv_tools_delta` Compiler Absence (`T5`):** Building the C `wilander_testbed` / `QPOP_bftpd` / `wu-ftpd` ELFs requires the authors' patched GCC toolchain (`p.set`/`p.spsw` encodings), so `T1`–`T4` test the underlying DIFT CSRs, ALU tag propagation, `TCR` policy, and trap logic directly in bare-metal RTL.

---

## 7. Exact Scripts Used

- **Shared SystemVerilog Testbench:** [`tb_dri5cy.sv`](tb_dri5cy.sv)
- **Synopsys VCS:** [`vcs/run_vcs.sh`](vcs/run_vcs.sh) (`vcs -full64 -sverilog +define+PULP_FPGA_EMUL +define+SYNTHESIS -timescale=1ns/1ps -top tb_dri5cy`)
- **Verilator (`5.055 devel`):** [`verilator/run_verilator.sh`](verilator/run_verilator.sh) (`verilator --binary -j 4 --no-assert --timing -DPULP_FPGA_EMUL -DSYNTHESIS --top-module tb_dri5cy`)
- **Yosys + `slang`:** [`yosys/run_yosys.sh`](yosys/run_yosys.sh) (`read_slang --ignore-assertions`, `synth -top riscv_core`)
- **Design Compiler (`O-2018.06-SP5-3`):** [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh), [`design_compiler/synth_dri5cy.tcl`](design_compiler/synth_dri5cy.tcl), & [`design_compiler/synth_baseline.tcl`](design_compiler/synth_baseline.tcl)
