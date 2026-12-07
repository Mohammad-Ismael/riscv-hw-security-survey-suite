# Donky (USENIX Security '20) — 1-to-1 Author-Parity & ASIC/FPGA Evaluation

**Repository:** [`repositories/Donky`](../../repositories/Donky/cva6) (`davidschrammel/cva6` @ `fa398218e7bb6cf95cbc7fc4d38680822a4550da`)
**Architecture:** RV64IMAC (6-stage in-order CVA6 / Ariane) + Donky User-Space Memory Protection Keys (`CSR_MPK` `0x046` / `DKRU`, `N`-extension `utvec`/`uscratch`/`medeleg`/`sedeleg` trap delegation, and `Sv39` MMU `MPKEY_MISMATCH_FAULT` cause `14`)

---

## 1. Authors' Experimental Setup & Published Claims

| Attribute | Authors' Setup (Donky, USENIX Security '20 — Schrammel et al.) |
|---|---|
| **Simulators / Evaluators** | Verilator / Questasim RTL bring-up + **Xilinx Vivado FPGA** synthesis & hardware execution |
| **Target Platform & Clock** | **Xilinx Kintex-7 KC705** (`xc7k325tffg900-2`) @ **50 MHz** (`20.0 ns` period) running Linux 5.1.0 |
| **CPU / ISA Configuration** | RV64IMAC CVA6 (`ariane`) + `WT_DCACHE` + `CSR_MPK` (`0x046`) + partial RISC-V `N`-extension + `Sv39` 4-bit PTE protection keys |
| **Published FPGA Resource Overhead** | **69,321 LUTs** (`+1.85%` over baseline Ariane), **51,395 FFs** (`+0.94%`), `0` additional BRAMs |
| **Published Security / Performance Claims** | Hardware-enforced user-space domain isolation (`DKRU` / `CSR_MPK`), non-privileged `dcall` domain switch (`160` cycles cold / `2,136` cycles secure, vs. `~40k+` OS IPC; `30`-cycle filter wrapper) |

---

## 2. Authors' Simulation & Benchmark Workload

The Donky evaluation spans hardware RTL additions inside `davidschrammel/cva6` and full-system FPGA benchmarks on KC705:

| Test ID | Test / Mechanism Name | Upstream Provenance | Scope & Expected Behavior |
|---|---|---|---|
| **T1** | `CSR_MPK` (`0x046` / `DKRU`) Read/Write | [`src/csr_regfile.sv#L232`](https://github.com/davidschrammel/cva6/blob/fa398218e7bb6cf95cbc7fc4d38680822a4550da/src/csr_regfile.sv#L232) | User-accessible `CSR_MPK` (`12'h046`, alias `DKRU`) holds 4-bit per-key permissions; `csrrw`/`csrr` commits key state without privileged trap. |
| **T2** | `N`-Extension User Trap Gate (`utvec`) | [`src/csr_regfile.sv#L232`](https://github.com/davidschrammel/cva6/blob/fa398218e7bb6cf95cbc7fc4d38680822a4550da/src/csr_regfile.sv#L232) | Configuring `medeleg[8]=1`, `sedeleg[8]=1`, `mideleg`/`sideleg`, and `utvec` (`0x005`) delegates U-mode `ecall` directly to the user-mode trap vector (`utvec`) as the fast `dcall` gate. |
| **T3** | `Sv39` PTE `MPKEY_MISMATCH_FAULT` (Cause `14`) | [`src/mmu.sv#L292-L343`](https://github.com/davidschrammel/cva6/blob/fa398218e7bb6cf95cbc7fc4d38680822a4550da/src/mmu.sv#L292-L343), [`include/riscv_pkg.sv#L292`](https://github.com/davidschrammel/cva6/blob/fa398218e7bb6cf95cbc7fc4d38680822a4550da/include/riscv_pkg.sv#L292) | `Sv39` data translation extracts the 4-bit protection key (`pte.mpkey`) from upper PTE bits and raises `MPKEY_MISMATCH_FAULT` (`cause = 14`, `0xe`) when `DKRU` denies access, blocking unauthorized stores. |
| **T4** | Linux 5.1.0 `dcall` / `getpid` / Memcached (KC705) | `dcall` microbenchmarks & Linux SDK (external FPGA image) | Full Linux 5.1.0 OS boot on Kintex-7 KC705 measuring `dcall` (`160`/`2,136` cycles) and application-level IPC/network benchmarks. |

---

## 3. Our Experimental Setup

| Attribute | Our Simulation & Synthesis Setup (`BZU_Account`) |
|---|---|
| **HDL Simulators** | **Our Synopsys VCS** `T-2022.06-SP2` (`-full64 -sverilog`) and **Our Verilator** `5.055 devel` (`--binary --timing`, `g++ -O3`) |
| **Testbench** | Our identical bare-metal SystemVerilog testbench [`tb_donky.sv`](tb_donky.sv) with a 64-bit AXI4 memory model (no external C++ harness or cosimulation binary required for VCS vs. Verilator parity) |
| **RTL Synthesis & Timing** | **Yosys** `0.71+211` (`read_slang` frontend, hierarchical logic/FF cell check) and **Synopsys Design Compiler** `O-2018.06-SP5-3` (`compile_ultra -no_autoungroup`) |
| **Target Technology / PDK** | **SAED 14 nm RVT** (`saed14rvt_base_tt0p8v25c.db`, `0.8 V`, `25 C`, `ND2_1` = `0.3108 um^2`) @ **50 MHz** (`20.0 ns`, matching KC705 clock) with L1 cache SRAMs black-boxed (`sram_blackbox.sv`, matching FPGA BRAM exclusion) |
| **Baseline Reference** | Authors' published KC705 Vivado FPGA utilization (`+1.85%` LUTs, `+0.94%` FFs) vs. our pure standard-cell ASIC breakdown (`donky_top`) |

---

## 4. Detailed Simulation Breakdown (VCS & Verilator vs. Authors)

Both **Our Synopsys VCS** and **Our Verilator** executed the exact same [`tb_donky.sv`](tb_donky.sv) bare-metal sequence (`33.305 us` / `33 us` sim time) against the unmodified Donky `ariane` RTL (`+define+WT_DCACHE +define+SYNTHESIS`):

| Test ID | Benchmark / Scenario | Expected Author Behavior | Observed Result (**Our Synopsys VCS**) | Observed Result (**Our Verilator**) | Verdict | 100% Match (Authors vs. Our VCS/Verilator)? / Issues |
|---|---|---|---|---|---|---|
| **T1** | [`CSR_MPK` (`0x046`) Read/Write](tb_donky.sv#L131-L140) | Write `0x5` to `CSR_MPK` (`0x046`), read back `0x5`, commit to AXI4 memory | `AR=2 AW=1 written_dkru=0x5` (`0` errors; `0.480 s` CPU, `33,305,000 ps` total) | `AR=2 AW=1 written_dkru=0x5` (`0` errors; `26.720 s` bld, `0.084 s` sim, `33 us`) | **PASS** | **Yes (100% match).** Bit-exact `CSR_MPK` commit across both simulators. |
| **T2** | [`N`-Ext User Trap Gate (`utvec`)](tb_donky.sv#L145-L170) | U-mode `ecall` delegates via `medeleg[8]`/`sedeleg[8]` to `utvec` (`0x80000040`) and writes sentinel `0xd0` | `utvec_sentinel=0xd0` (`0` errors) | `utvec_sentinel=0xd0` (`0` errors) | **PASS** | **Yes (100% match).** Identical user-mode trap delegation behavior without M-mode/S-mode software intervention. |
| **T3** | [`Sv39` PTE `MPKEY=3` Fault (`14`)](tb_donky.sv#L175-L214) | Page-table lookup with `pte.mpkey=3` and `DKRU=0` raises `MPKEY_MISMATCH_FAULT` (`cause = 14`), `bypass_writes=0` | `mcause=0xe` (`14`), `bypass_writes=0` (`0` errors) | `mcause=0xe` (`14`), `bypass_writes=0` (`0` errors) | **PASS** | **Yes (100% match).** Hardware PTE protection-key violation blocks store and traps with cause `14` in both simulators. |
| **T4** | Linux 5.1.0 `dcall` / `getpid` / Memcached | End-to-end Linux 5.1.0 multi-domain IPC on KC705 | **N/A** (Bare-metal RTL testbench) | **N/A** (Bare-metal RTL testbench) | **N/A** | **No (OS/FPGA scope gap).** Full Linux 5.1.0 boot + KC705 FPGA hardware harness (`~40k` cycle OS comparisons) is outside bare-metal RTL unit parity. |

---

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

### 5.1 Yosys Generic RTL Synthesis (`donky_top`, SRAMs black-boxed)
- **Total cells (`donky_top`):** `29,844` hierarchical cells (`$dff`, `$mux`, `$add`, bitwise logic)
- **Wires:** `21,375` (`115,321` wire bits), **Ports:** `12` (`545` bits)

### 5.2 ASIC Physical Synthesis (`Design Compiler O-2018.06-SP5-3`, SAED 14 nm RVT @ 50 MHz / 20.0 ns)

| Metric | Value (`donky_top`) |
|---|---|
| **Library & Operating Point** | `saed14rvt_base_tt0p8v25c.db` (`0.8 V`, `25 C`, `ND2_1 = 0.3108 um^2`) |
| **Clock Period / Frequency** | `20.00 ns` (`50 MHz`, matching KC705 evaluation) |
| **Total Core Logic + FF Area** | `66,988.86 um^2` (**215.54 kGE** via `Area / ND2_1`) |
| **Combinational / Non-Combinational Split** | `34,095.88 um^2` (`50.9%`) / `32,892.98 um^2` (`49.1%`) |
| **Total Synthesized Cells** | `155,923` standard cells |
| **Worst Negative Slack (WNS)** | **`+1.31 ns` (MET)** (critical path `12.69 ns`, `clk` + `6.0 ns` I/O delay) |
| **Total Dynamic + Leakage Power** | **`2.4464 mW`** (`0.2212 mW` internal, `0.0680 mW` switching, `2.1572 mW` leakage) |
| **Donky `csr_regfile_i` Block** | `3,685.42 um^2` (**11.86 kGE**, `5.5%` of core) |
| **Donky `lsu_i/i_mmu` Block** | `5,891.08 um^2` (**18.96 kGE**, `8.8%` of core) |

> **Synthesis Fairness Assessment:** Clock frequency (`50 MHz`) and memory exclusion (L1 cache SRAMs black-boxed via `sram_blackbox.sv` vs. KC705 FPGA BRAM exclusion) match the authors' setup. **The One Non-Identical Factor:** Target implementation fabric — Xilinx Kintex-7 KC705 FPGA LUTs/FFs (authors, `+1.85%` LUTs / `+0.94%` FFs) vs. **SAED 14 nm RVT** ASIC standard cells (ours, **215.54 kGE**, WNS `+1.31 ns`), as the authors did not publish an ASIC synthesis run.

---

## 6. Issues We Faced

1. **SystemVerilog Aggregate-Literal Compatibility in Yosys + `slang`:** Upstream CVA6 uses `'{default: 0}` on packed/enum structs in `src/issue_read_operands.sv:421` and `src/scoreboard.sv:341`. While VCS and Design Compiler accept this with `[ENUMASSIGN]` warnings, `yosys -m slang` required local `/tmp` `sed` normalization (`'0` / explicit loop) to elaborate cleanly without touching upstream repository sources.
2. **Unified Bare-Metal Testbench for VCS & Verilator:** Our earlier Verilator run wrapped CVA6 in a custom C++ driver (`verilator/tb_donky.cpp` + `ariane_verilator_wrap.sv`), whereas VCS used a separate `vcs/tb_donky.sv`. We consolidated both simulators onto the single [`tb_donky.sv`](tb_donky.sv) using Verilator `--binary --timing` so both VCS and Verilator execute identical stimulus and cycle-level assertions.
3. **OS-Level Microbenchmark Scope (`T4`):** Donky's `160`-cycle `dcall` vs. `40k`-cycle OS IPC comparison requires booting Linux 5.1.0 on KC705; bare-metal RTL simulation covers all hardware primitives (`T1`–`T3`) directly.

---

## 7. Exact Scripts Used

- **Shared SystemVerilog Testbench:** [`tb_donky.sv`](tb_donky.sv)
- **Synopsys VCS:** [`vcs/run_vcs.sh`](vcs/run_vcs.sh) (`vcs -full64 -sverilog +define+WT_DCACHE +define+SYNTHESIS +define+VERILATOR -timescale=1ns/1ps -top tb_donky`)
- **Verilator (`5.055 devel`):** [`verilator/run_verilator.sh`](verilator/run_verilator.sh) (`verilator --binary --timing --Wno-fatal ... -DWT_DCACHE -DSYNTHESIS --top-module tb_donky`)
- **Yosys + `slang`:** [`yosys/run_yosys.sh`](yosys/run_yosys.sh) (`yosys -m slang`, `hierarchy -check -top donky_top; proc; opt_expr; opt_clean; memory; opt_clean; stat -top donky_top`)
- **Design Compiler (`O-2018.06-SP5-3`):** [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh) & [`design_compiler/synth_donky.tcl`](design_compiler/synth_donky.tcl) (`create_clock -period 20.0`, `compile_ultra -no_autoungroup`, SAED 14 nm RVT)
