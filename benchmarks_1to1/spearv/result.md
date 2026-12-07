# SPEAR-V — 1-to-1 Hardware Benchmark & Verification Results

**Primary Paper:** David Schrammel et al., *"SPEAR-V: Secure and Practical Enclave Architecture for RISC-V"* (`Papers/SPEAR-V Secure and Practical Enclave Architecture for RISC-V.pdf`)  
**Repositories:** `https://github.com/IAIK/spearv.git` (submodule `cva6` -> `https://github.com/davidschrammel/cva6.git`, branch `spearv`, commit `19eaf312`) vs. Baseline CVA6 (`https://github.com/davidschrammel/cva6.git`, branch `master`, commit `7760227f`)  
**Top Module:** `ariane` (RV64IMAC + FPU + `WT_DCACHE` + 8-entry PMP)  
**Target Clock & Macro Policy:** **50 MHz (`20.0 ns`)**, L1 cache SRAMs black-boxed (`sram_blackbox.sv` / `SyncSpRamBeNx64`), matching the SPEAR-V Digilent Genesys 2 FPGA evaluation and our `#3 Donky` CVA6 methodology.

---

## 1. Authors' Published Setup & Numbers vs. Our 1-to-1 ASIC/RTL Results

| Metric | SPEAR-V Paper (Genesys 2 Kintex-7 FPGA @ 50 MHz) | Our 1-to-1 SAED 14nm RVT (50 MHz, SRAMs Black-Boxed) |
| :--- | :--- | :--- |
| **Baseline** | Unmodified Ariane / CVA6 (RV64) (`68,212` LUTs, `50,498` FFs) | Unmodified `davidschrammel/cva6` (`master`, `239.77 kGE`, `23,602` FFs) |
| **Security-Extended** | SPEAR-V CVA6 (4-bit memory tags, extended PTW & TLBs, enclave/tag CSRs) | SPEAR-V `davidschrammel/cva6` (`spearv`, `244.31 kGE`, `24,006` FFs) |
| **Area / Logic Overhead** | **`+1.01%` LUTs**, **`+0.72%` FFs** (current tag bits); `+3.58%` LUTs, `+5.22%` FFs (with 104 reserved future bits) | **`+1.89%` total cell area** (`+4.54 kGE` / `+1,409.43 um^2`), **`+1.71%` FFs** (`+404` seq cells) |
| **Yosys Hierarchical Cells** | — | **`38,481`** (SPEAR-V) vs. **`36,221`** (Baseline) = **`+6.24%`** (`+2,260` hierarchical cells) |
| **Timing ($F_{\max}$ / Slack)** | 50 MHz met on Kintex-7 FPGA | **WNS `+2.37 ns` (MET)** @ 50 MHz (`20.0 ns`); Baseline WNS `+1.75 ns` (MET) |
| **Power (SAED 14nm TT 0.8V 25C)** | — | **2.6524 mW** total (`2.6331 mW` dyn, `19.26 uW` leak) vs. **2.6087 mW** (`+1.68%`) |

### Comments on Agreement & Discrepancies
- **Close quantitative match:** Our 1-to-1 SAED 14nm ASIC synthesis shows **`+1.89%` core area** and **`+1.71%` flip-flop overhead**, sitting squarely between the paper's current-implementation FPGA overhead (`+1.01%` LUTs / `+0.72%` FFs) and reserved-bits configuration (`+3.58%` LUTs / `+5.22%` FFs).
- **Where the overhead lives (exact submodule breakdown):**
  - `csr_regfile_i`: **`4,302.80 um^2`** (`5.7%`) vs. `3,956.93 um^2` (`5.3%`) = **`+345.88 um^2` (`+8.74%`)** for SPEAR-V's memory-tagging and enclave CSRs (`CSR_U_TAG_SIZE` `0x066`, `CSR_U_TAG_MODE` `0x067`, `CSR_U_TAG_STORAGE_BASE` `0x068`, `CSR_U_MPKEY_CONFIG` `0x069`, `CSR_U_EAM` `0x070`, `CSR_U_EMP` `0x073`, `CSR_U_TCS` `0x074`, `CSR_U_TAG_CONTROL` `0x075`, `CSR_U_TAG_DRAM_BASE` `0x076`).
  - `ex_stage_i/lsu_i/i_mmu`: **`13,016.53 um^2`** (`17.1%`) vs. `11,913.14 um^2` (`16.0%`) = **`+1,103.38 um^2` (`+9.26%`)**, driven by:
    - `i_ptw`: `2,351.38 um^2` vs. `1,851.70 um^2` (**`+499.68 um^2` / `+26.98%`**) for the tag-table lookup state machine (`ppn_to_tag_paddr`, `MTAG32/64/128`).
    - `i_dtlb`: `3,713.84 um^2` vs. `3,417.91 um^2` (**`+295.93 um^2` / `+8.66%`**) for 4-bit TLB tag fields.
    - `i_itlb`: `3,587.25 um^2` vs. `3,334.71 um^2` (**`+252.55 um^2` / `+7.57%`**).

---

## 2. Independent Verification Results (All 4 Tools on `BZU_Account`)

### 2.1 Functional Simulation (`tb_spearv.sv`)
- **Test (`tb_spearv.sv`):** Boots `ariane` at `0x8000_0000` over an AXI4 slave memory, configures `CSR_U_TAG_MODE` (`0x067`) = `3` (`MTAG128`), `CSR_U_TAG_STORAGE_BASE` (`0x068`) = `0x1001_0000`, `CSR_U_TAG_CONTROL` (`0x075`) = `1`, reads back `CSR_U_TAG_SIZE` (`0x066`, expects `128`), `CSR_U_TAG_MODE` (`3`), and `CSR_U_TAG_STORAGE_BASE` (`0x1001_0000`), and stores results + completion sentinel (`0x5a`) to `0x8000_1000`–`0x8000_1018`.
- **Synopsys VCS (`T-2022.06-SP2`):** **PASS** (`Completed in 303 cycles`, `CSR_U_TAG_SIZE = 128 bits`, `CSR_U_TAG_MODE = 3`, `CSR_U_TAG_STORAGE_BASE = 0x0000000010010000`, `Sentinel = 0x000000000000005a`).
- **Verilator (`5.055 --binary --timing`):** **PASS** (`Completed in 302 cycles`, identical CSR readback and AXI store results).

### 2.2 Open-Source Synthesis — Yosys (`0.71+211` + `slang`)
- **Settings:** `read_slang --top ariane --ignore-assertions -DWT_DCACHE`, `SyncSpRamBeNx64` black-boxed (`36` macro instances), `hierarchy -check -top ariane; proc; opt_expr; opt_clean; memory; opt_clean; stat -top ariane`.
- **SPEAR-V CVA6:** `38,481` hierarchical cells (`33,628` wires, `2,101` `$aldff`, `6` `$dff`, `15,448` `$mux`, `6,170` `$eq`, `418` `$pmux`, `36` `SyncSpRamBeNx64`).
- **Baseline CVA6:** `36,221` hierarchical cells (`31,477` wires, `1,963` `$aldff`, `6` `$dff`, `13,935` `$mux`, `5,754` `$eq`, `406` `$pmux`, `36` `SyncSpRamBeNx64`).

### 2.3 ASIC Synthesis — Synopsys Design Compiler (`O-2018.06-SP5-3`, SAED 14nm RVT)
- **Settings:** `saed14rvt_base_tt0p8v25c.db` (`SAEDRVT14_ND2_1 = 0.3108 um^2`), `compile_ultra -no_autoungroup`, `20.0 ns` period (`50 MHz`), `6.0 ns` I/O delays, `sram` black-boxed (`sram_blackbox.sv`).
- **SPEAR-V CVA6:** `75,930.97 um^2` (**`244.31 kGE`**), `180,558` cells (`156,308` comb, `24,006` seq), WNS `+2.37 ns` (MET), `2.6331 mW` dyn / `19.26 uW` leak.
- **Baseline CVA6:** `74,521.54 um^2` (**`239.77 kGE`**), `177,407` cells (`153,561` comb, `23,602` seq), WNS `+1.75 ns` (MET), `2.5897 mW` dyn / `18.89 uW` leak.

---

## 3. Reproducibility & Scripts
- Testbench & SRAM stub: [tb_spearv.sv](tb_spearv.sv), [sram_blackbox.sv](sram_blackbox.sv)
- Synopsys VCS: [vcs/run_vcs.sh](vcs/run_vcs.sh)
- Verilator: [verilator/run_verilator.sh](verilator/run_verilator.sh)
- Yosys + slang: [yosys/run_yosys.sh](yosys/run_yosys.sh)
- Synopsys Design Compiler: [design_compiler/run_dc.sh](design_compiler/run_dc.sh), [design_compiler/synth_spearv.tcl](design_compiler/synth_spearv.tcl), [design_compiler/synth_baseline.tcl](design_compiler/synth_baseline.tcl)
- Reports: [area_hier_spearv.rpt](design_compiler/area_hier_spearv.rpt), [area_hier_baseline.rpt](design_compiler/area_hier_baseline.rpt), [timing_spearv.rpt](design_compiler/timing_spearv.rpt), [timing_baseline.rpt](design_compiler/timing_baseline.rpt), [power_spearv.rpt](design_compiler/power_spearv.rpt), [power_baseline.rpt](design_compiler/power_baseline.rpt)
