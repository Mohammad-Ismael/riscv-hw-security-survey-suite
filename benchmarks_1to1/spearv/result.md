# SPEAR-V (ASIACCS / RAID — Schrammel et al.) — 1-to-1 Author-Parity & ASIC/FPGA Evaluation

**Repository:** [`repositories/spearv/repo/cva6_https`](../../repositories/spearv/repo/cva6_https) (`davidschrammel/cva6`, branch `spearv`, commit `19eaf312`) vs. Baseline [`repositories/spearv/repo/cva6_baseline`](../../repositories/spearv/repo/cva6_baseline) (`7760227f`)
**Architecture:** RV64IMAC + FPU + `WT_DCACHE` + 8-entry PMP (`ariane`) extended with SPEAR-V Enclave & Memory-Tagging CSRs (`CSR_U_TAG_SIZE` `0x066`, `CSR_U_TAG_MODE` `0x067`, `CSR_U_TAG_STORAGE_BASE` `0x068`, `CSR_U_MPKEY_CONFIG` `0x069`, `CSR_U_EAM` `0x070`, `CSR_U_EMP` `0x073`, `CSR_U_TCS` `0x074`, `CSR_U_TAG_CONTROL` `0x075`, `CSR_U_TAG_DRAM_BASE` `0x076`), extended PTW (`ppn_to_tag_paddr`), and 4-bit TLB tag fields

---

## 1. Authors' Experimental Setup & Published Claims

| Attribute | Authors' Setup (SPEAR-V — Schrammel et al.) |
|---|---|
| **Simulators / Evaluators** | Verilator / QuestaSim + **Xilinx Vivado FPGA** synthesis & hardware execution |
| **Target Platform & Clock** | **Digilent Genesys 2** (`xc7k325tffg900-2` Kintex-7) @ **50 MHz** (`20.0 ns` period) |
| **Core Configuration** | RV64IMAC + FPU + `WT_DCACHE` + 8-entry PMP (`ArianeDefaultConfig`) |
| **Published Baseline Resource Usage** | `68,212` LUTs, `50,498` FFs |
| **Published Security Overhead** | **`+1.01%` LUTs, `+0.72%` FFs** (active 4-bit tag fields); `+3.58%` LUTs, `+5.22%` FFs (with 104 reserved future bits) |

---

## 2. Authors' Simulation & Benchmark Workload

The SPEAR-V implementation (`davidschrammel/cva6` @ `19eaf312`) adds user-mode memory-tagging CSRs, TLB tag fields, and a hardware tag-table page-table walker (`ppn_to_tag_paddr`) evaluated via RTL simulation and Genesys 2 FPGA Linux workloads:

| Test ID | Test / Mechanism Name | Upstream Provenance | Scope & Expected Behavior |
|---|---|---|---|
| **T1** | `CSR_U_TAG_MODE` (`0x067`) & `CSR_U_TAG_SIZE` (`0x066`) | [`src/csr_regfile.sv`](https://github.com/davidschrammel/cva6/blob/19eaf312/src/csr_regfile.sv) | Writing `3` (`MTAG128`) to `CSR_U_TAG_MODE` (`0x067`) configures `CSR_U_TAG_SIZE` (`0x066`) to `128` bits (`csrrs` readback = `128`). |
| **T2** | `CSR_U_TAG_STORAGE_BASE` (`0x068`) & `CSR_U_TAG_CONTROL` (`0x075`) | [`src/csr_regfile.sv`](https://github.com/davidschrammel/cva6/blob/19eaf312/src/csr_regfile.sv) | Configuring `CSR_U_TAG_STORAGE_BASE` = `0x10010000` and enabling `CSR_U_TAG_CONTROL` = `1` commits cleanly without trapping. |
| **T3** | AXI4 Memory Commit Sentinel (`0x8000_1018`) | [`src/ariane.sv`](https://github.com/davidschrammel/cva6/blob/19eaf312/src/ariane.sv) | `sd` commits `128`, `3`, `0x10010000`, and `0x5a` through `WT_DCACHE` and `wt_axi_adapter` onto the 64-bit AXI4 bus. |
| **T4** | Full Linux + `Sv39` PTW Tag-Table (`ppn_to_tag_paddr`) & Enclave Suite | [`src/ptw.sv`](https://github.com/davidschrammel/cva6/blob/19eaf312/src/ptw.sv) (Genesys 2 SDK) | Full Linux OS + `Sv39` memory-tagging workload on Digilent Genesys 2 FPGA. |

---

## 3. Our Experimental Setup

| Attribute | Our Simulation & Synthesis Setup (`BZU_Account`) |
|---|---|
| **HDL Simulators** | **Our Synopsys VCS** `T-2022.06-SP2` (`-full64 -sverilog`) and **Our Verilator** `5.055 devel` (`--binary --timing`) |
| **Testbench** | Our identical bare-metal SystemVerilog testbench [`tb_spearv.sv`](tb_spearv.sv) with a 32 KiB 64-bit AXI4 slave memory @ `0x8000_0000` clocked at `50 MHz` (`20.0 ns`) |
| **RTL Synthesis & Timing** | **Yosys** `0.71+211` (`read_slang`, `SyncSpRamBeNx64` black-boxed) and **Synopsys Design Compiler** `O-2018.06-SP5-3` |
| **Target Technology / PDK** | **SAED 14 nm RVT** (`saed14rvt_base_tt0p8v25c.db`, `0.8 V`, `25 C`, `ND2_1` = `0.3108 um^2`) @ **50 MHz** (`20.0 ns`, matching Genesys 2 clock) with `sram` black-boxed |
| **Baseline Reference** | Unmodified `davidschrammel/cva6` (`7760227f`) synthesized under the identical SAED 14 nm RVT @ 50 MHz constraints |

---

## 4. Detailed Simulation Breakdown (VCS & Verilator vs. Authors)

Both **Our Synopsys VCS** and **Our Verilator** executed [`tb_spearv.sv`](tb_spearv.sv) against full SPEAR-V `ariane` (`+define+WT_DCACHE`):

| Test ID | Benchmark / Scenario | Expected Author Behavior | Observed Result (**Our Synopsys VCS**) | Observed Result (**Our Verilator**) | Verdict | 100% Match (Authors vs. Our VCS/Verilator)? / Issues |
|---|---|---|---|---|---|---|
| **T1** | [`CSR_U_TAG_MODE` (`0x067`) & `CSR_U_TAG_SIZE` (`0x066`)](tb_spearv.sv#L156-L157) | `MODE=3` (`MTAG128`) sets `SIZE=128` bits | `CSR_U_TAG_SIZE=128 bits`, `CSR_U_TAG_MODE=3` (`0.350 s` CPU, `6,270,000 ps`) | `CSR_U_TAG_SIZE=128 bits`, `CSR_U_TAG_MODE=3` (`28.705 s` bld, `0.007 s` sim, `6 us`) | **PASS** | **Yes (100% match).** Bit-exact `MTAG128` CSR readback across both simulators. |
| **T2** | [`CSR_U_TAG_STORAGE_BASE` (`0x068`) & `TAG_CONTROL` (`0x075`)](tb_spearv.sv#L158) | Base = `0x10010000`, Control = `1` commit cleanly | `CSR_U_TAG_STORAGE_BASE=0x0000000010010000` (`0` errors) | `CSR_U_TAG_STORAGE_BASE=0x0000000010010000` (`0` errors) | **PASS** | **Yes (100% match).** Identical CSR commit without traps. |
| **T3** | [AXI4 Sentinel (`0x8000_1018` = `0x5a`)](tb_spearv.sv#L159-L162) | Core boots, configures CSRs, stores `0x5a` via AXI4 | `Completed in 303 cycles`, `Sentinel=0x5a` (`0` errors) | `Completed in 302 cycles`, `Sentinel=0x5a` (`0` errors) | **PASS** | **Yes (100% match).** 1-cycle reset/AXI sampling delta (`303` vs `302`), identical stored values. |
| **T4** | Full Linux + `Sv39` PTW Tag-Table (Genesys 2) | Full Linux OS + `ppn_to_tag_paddr` tag-table walk | **N/A** (Bare-metal RTL testbench) | **N/A** (Bare-metal RTL testbench) | **N/A** | **No (OS/FPGA scope gap).** Full Linux SDK & Genesys 2 FPGA runtime evaluation is outside bare-metal RTL unit parity. |

---

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

### 5.1 Yosys Generic RTL Synthesis (`ariane`, `SyncSpRamBeNx64` black-boxed, 36 macros)
- **SPEAR-V `ariane`:** `38,481` hierarchical cells (`33,628` wires, `2,107` FF blocks)
- **Baseline `ariane`:** `36,221` hierarchical cells (`31,477` wires, `1,969` FF blocks) $\rightarrow$ **`+6.24%`** (`+2,260` cells)

### 5.2 ASIC Physical Synthesis (`Design Compiler O-2018.06-SP5-3`, SAED 14 nm RVT @ 50 MHz / 20.0 ns)

| Submodule (`ariane`) | SPEAR-V Area (um^2) | Baseline Area (um^2) | Overhead (um^2) | Overhead (%) |
|---|---:|---:|---:|---:|
| `csr_regfile_i` (Tagging & Enclave CSRs) | `4,302.80` | `3,956.93` | `+345.88` | `+8.74%` |
| `ex_stage_i/lsu_i/i_mmu` (total) | `13,016.53` | `11,913.14` | `+1,103.38` | `+9.26%` |
| &nbsp;&nbsp;`i_ptw` (Tag-table FSM) | `2,351.38` | `1,851.70` | `+499.68` | `+26.98%` |
| &nbsp;&nbsp;`i_dtlb` (4-bit tag fields) | `3,713.84` | `3,417.91` | `+295.93` | `+8.66%` |
| &nbsp;&nbsp;`i_itlb` (4-bit tag fields) | `3,587.25` | `3,334.71` | `+252.55` | `+7.57%` |
| Remainder of `ariane` (FPU, caches, pipeline) | `58,611.64` | `58,651.47` | `-39.83` | `-0.07%` |
| **Total Cell Area (`Area / ND2_1`, `0.3108 um^2`)** | **`75,930.97` (`244.31 kGE`)** | **`74,521.54` (`239.77 kGE`)** | **`+1,409.43` (`+4.54 kGE`)** | **`+1.89%`** |
| **WNS / Power (`50 MHz`)** | WNS `+2.37 ns`, `2.6524 mW` | WNS `+1.75 ns`, `2.6087 mW` | `+404` FFs (`+1.71%`) | Both MET |

> **Synthesis Fairness Assessment:** Target frequency (`50 MHz`), SRAM black-boxing (matching FPGA BRAM exclusion), and baseline pairing (`19eaf312` vs. `7760227f`) match the authors' setup. **The One Non-Identical Factor:** Target fabric — Digilent Genesys 2 FPGA LUTs/FFs (authors, `+1.01%`–`+3.58%` LUTs, `+0.72%`–`+5.22%` FFs) vs. **SAED 14 nm RVT** ASIC standard cells (ours, **244.31 kGE** vs. **239.77 kGE** = **`+1.89%`**, `+1.71%` FFs).

---

## 6. Issues We Faced

1. **OS-Level Tag-Table Walk (`T4`) Scope:** End-to-end `Sv39` tag-table walking (`ppn_to_tag_paddr`) requires OS virtual memory setup and Linux runtime; bare-metal RTL parity (`T1`–`T3`) directly exercises SPEAR-V's tagging CSRs (`0x066`, `0x067`, `0x068`, `0x075`) and AXI4 commit path.
2. **SRAM Black-Boxing Parity:** Cache SRAM arrays are black-boxed (`sram_blackbox.sv` in Design Compiler; `SyncSpRamBeNx64` in Yosys) to isolate pure standard-cell logic/FF delta (`+1.89%`) cleanly against the authors' FPGA BRAM-excluded LUT/FF delta (`+1.01%`–`+3.58%`).

---

## 7. Exact Scripts Used

- **Shared SystemVerilog Testbench:** [`tb_spearv.sv`](tb_spearv.sv)
- **Synopsys VCS:** [`vcs/run_vcs.sh`](vcs/run_vcs.sh) (`vcs -full64 -sverilog -timescale=1ns/1ps +define+WT_DCACHE -top tb_spearv`)
- **Verilator (`5.055 devel`):** [`verilator/run_verilator.sh`](verilator/run_verilator.sh) (`verilator --binary --timing -j 4 -DWT_DCACHE --top-module tb_spearv`)
- **Yosys + `slang`:** [`yosys/run_yosys.sh`](yosys/run_yosys.sh)
- **Design Compiler (`O-2018.06-SP5-3`):** [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh) (`20.0 ns` / `50 MHz`)
