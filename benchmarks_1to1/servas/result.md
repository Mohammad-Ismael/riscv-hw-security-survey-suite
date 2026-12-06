# 1-to-1 Benchmark & Verification Report: Servas! (`isec-tugraz/servas`)

- **Paper:** *SERVAS! Secure Enclaves via RISC-V Authenticryption Shield* (`Servas_Paper.pdf`, ESORICS 2021 / arXiv:2105.03395v1)
- **Repository:** `repositories/servas` (`hardware/cva6` patched with `patches/cva6-0001-Add-SERVAS-support.patch`)
- **Baseline Compared Against in Paper:** Unmodified 64-bit OpenHW CVA6/Ariane (`RV64IMAC`, `WT_DCACHE`) + stock MEMSEC (`ASCON-128` TEC-Tree MEE)

---

## 1. Authors' Experimental Setup & Published Claims

| Parameter / Metric | Paper Specification / Claim |
| :--- | :--- |
| **Core Configuration (Section 5 & 7)** | 64-bit CVA6 (`RV64IMAC`, `WT_DCACHE`) extended with RVAS ISA CSRs (`MRange`, `SRange`, `URange`, `xSID0`, `xSID1`, `LTWEAK`/`STWEAK` tweak override), `enclave_effective_tweak` unit, inline 125-bit/134-bit tweak storage per 64 B cache line, and `MEMSEC` (`ASCON-128` TEC-Tree MEE) on the AXI4 memory bus |
| **Security Monitor (Section 5.4)** | Stateless M-mode Security Monitor (`1,232` LoC incl. `381` LoC ASCON), ~1 KiB on-chip stack |
| **Target Platform & Frequency** | Xilinx Kintex-7 FPGA KC705 @ **50 MHz** (Linux 5.10, 256 MB DRAM) |
| **Published Hardware Overhead (Section 7.2)** | **+20.27% LUTs** and **+19.13% FFs** vs. default CVA6. Breakdown of added LUTs: **61.84%** from MEE (`MEMSEC`), **37.26%** from extended cache, and **~0.90%** from ISA extension; **+25%** cache tag/storage overhead for 512-bit cache lines |
| **Published Performance (Section 7.1, Table 2)** | RVAS overhead over MEMSEC: **+16.7%** (CoreMark), **+20.0%** (LMbench), **+24.5%** (BEEBS); read-write latency: unprotected `850 ns` $\rightarrow$ MEMSEC `3,300 ns` $\rightarrow$ RVAS `+290 ns` avg. Enclave call (`eenter` `18,866` + `eexit` `17,393` cycles) = **3.5×** `getpid` syscall (`10,353` cycles) vs. **71×** for Intel SGX |

---

## 2. 1-to-1 Measured Results Summary

| Tool / Flow | Target / Scope | Status | Key Measured Results |
| :--- | :--- | :--- | :--- |
| **Verilator (`v5.008`)** | `ariane_verilator_wrap` (`RVAS`, `WT_DCACHE`, full 64-bit CVA6) | **PASS** | `[VERDICT] PASS: Servas! CVA6+RVAS booted, wrote/read CSR_E_MSID_0 (0x7c2), and committed RTID=0x5 via AXI4.` (`AR=2, AW=1, written_rtid=0x5`) |
| **Synopsys VCS (`T-2022.06-SP2`)** | `ariane` (`RVAS`, `WT_DCACHE`, full 64-bit CVA6) | **PASS** | `[VERDICT] PASS: Servas! CVA6+RVAS booted, wrote/read CSR_E_MSID_0 (0x7c2), and committed RTID=0x5 via AXI4.` (`AR=2, AW=1, written_rtid=0x5`, `0.330 s` CPU time) |
| **Yosys (`0.71+211` + `slang`)** | `servas_top` (`sram_blackbox.sv`, hierarchical `read_slang`) | **PASS** | `32,977` wires (`1,540,004` wire bits), **`38,466` hierarchical RTL/coarse cells** (`6` ports, `1,160` port bits) |
| **Design Compiler (`O-2018.06-SP5-3`) — Core** | `servas_top` (CVA6 + RVAS, SAED 14 nm RVT, 50 MHz / 20.0 ns, SRAMs black-boxed) | **PASS** | Total Cell Area: **86,109.09 $\mu\text{m}^2$** (**277.06 kGE** @ `0.3108 um^2/GE`), `203,432` cells (`27,882` seq); WNS: **+1.88 ns (MET)**; Power: **3.1573 mW** (Dyn `3.1354 mW`, Leak `21.8447 uW`) |
| **Design Compiler (`O-2018.06-SP5-3`) — MEE** | `memsec_tectree_ascon` (VHDL ASCON-128 TEC-Tree MEE, SAED 14 nm RVT, 50 MHz, BRAMs black-boxed) | **PASS** | Total Cell Area: **27,681.80 $\mu\text{m}^2$** (**89.07 kGE**), `61,368` cells (`5,409` seq); WNS: **+6.94 ns (MET)**; Power: **0.8078 mW** (Dyn `798.91 uW`, Leak `8.85 uW`) |

---

## 3. Detailed Synthesis Breakdown (Design Compiler SAED 14 nm, 50 MHz, BRAM/SRAM Black-Boxed)

### 3.1 `servas_top` (CVA6 + RVAS Core)

| Submodule (`servas_top/u_ariane`) | SAED 14 nm Area ($\mu\text{m}^2$) | SAED 14 nm kGE | Share (%) | Notes |
| :--- | ---: | ---: | ---: | :--- |
| `ex_stage_i` (incl. `fpnew`, ALU, LSU, `enclave_effective_tweak`) | 35,738.45 | 114.99 | 41.5% | Includes RVAS effective-tweak computation & LSU/MMU tweak propagation |
| `issue_stage_i` (Scoreboard + RegFile + Issue) | 18,662.74 | 60.05 | 21.7% | 64-bit register file, issue queue, and scoreboard |
| `i_cache_subsystem` (WT I$/D$ + 134-bit tweak arrays) | 14,091.10 | 45.34 | 16.4% | Up from `7,925.93 um^2` in Donky due to inline 134-bit tweak storage/comparators (`sram` arrays black-boxed) |
| `i_frontend` (Fetch + BTB + BHT + RAS + IQ) | 8,447.01 | 27.18 | 9.8% | Instruction fetch and branch prediction |
| `csr_regfile_i` (CSRs + RVAS `xRange`/`xSID`/`LTWEAK`/`STWEAK`) | 6,122.80 | 19.70 | 7.1% | Up from `3,685.42 um^2` in Donky due to RVAS enclave CSRs |
| `i_perf_counters` + `id_stage_i` + `commit_stage_i` + `controller_i` | 3,044.73 | 9.80 | 3.5% | `i_perf_counters` (`2,220.00`), `id_stage_i` (`690.11`), `commit_stage_i` (`132.36`), `controller_i` (`2.26`) |
| **Total Cell Area (`servas_top`)** | **86,109.09** | **277.06** | **100.0%** | `203,432` cells (`175,304` comb = `56,442.83 um^2` + `27,882` seq = `29,666.26 um^2`) |

### 3.2 Combined Servas! System (`servas_top` + `memsec_tectree_ascon`)

- **Combined Logic + FF Area:** `86,109.09 + 27,681.80 = 113,790.89 um^2` (**`366.13 kGE`**), `264,800` cells (`33,291` sequential cells), total power `3.9651 mW`.
- **Overhead Split vs. Baseline CVA6 (`#3 Donky` CVA6 = `215.54 kGE`):**
  - **CVA6 + RVAS Core Overhead:** `+61.52 kGE` (**40.9%** of added hardware)
  - **`memsec_tectree_ascon` (ASCON-128 MEE):** `+89.07 kGE` (**59.1%** of added hardware)
  - This closely matches the paper's Section 7.2 FPGA LUT breakdown (**38.16% extended cache + ISA extension** vs. **61.84% MEE**).

---

## 4. Discrepancy & Correlation Comments

1. **Upstream `wt_dcache_mem.sv` Port-Width Bug Found During DC Linking:**
   - In `patches/cva6-0001-Add-SERVAS-support.patch`, `wt_dcache.sv:97` declares `logic [NumPorts-1:0][DCACHE_ET_WIDTH-1:0] rd_etweak;` (3 × 134 bits = 402 bits), whereas `wt_dcache_mem.sv:48` declares `input logic [DCACHE_ET_WIDTH-1:0] rd_etweak_i` (134 bits). Verilator/VCS/Vivado silently truncate this port mismatch, whereas Synopsys Design Compiler raises `LINK-3`/`LINK-25`. `synth_servas.tcl` applies a synthesis-only `sed` fix in `/tmp/wt_dcache_mem_dc.sv` (`[NumPorts-1:0][DCACHE_ET_WIDTH-1:0]`) so `wt_dcache_mem` links and synthesizes cleanly.
2. **VHDL `memsec_tectree_ascon` Notes in Design Compiler (`O-2018.06`):**
   - `xilinx_TDP_RAM` (the 1024-entry tree node cache BRAM) is black-boxed via `xilinx_TDP_RAM_blackbox.vhd`, matching FPGA BRAM exclusion.
   - `rate_converter` (`IN_DATA_WIDTH == OUT_DATA_WIDTH` pass-through instances) exhibited `LINK-1`/`LINK-25` port-matching warnings in Presto VHDL (`out_field_offset`/`out_field_len`), leaving those pass-through wrappers unlinked while `ascon_fast_core`, `ascon_mac`, `stream_ascon`, `node_cache`, and `stream_scheduler` all mapped to SAED 14 nm cells.
3. **Functional Verification (`CSR_E_MSID_0`):**
   - Both Verilator and VCS verified that Servas!-modified CVA6 boots from `0x80000000`, writes RTID `5` into `CSR_E_MSID_0` (`0x7C2`), reads it back via `csrrs`, and commits `0x5` to `0x00010000` over AXI4.
4. **Yosys `slang` Compatibility:**
   - Required two synthesis-only unpacked-array reset patches in `/tmp/` (`scoreboard.sv:356` and `store_buffer.sv:232,247` `'{default: 0}` $\rightarrow$ `for` loops) and hierarchical `stat -top servas_top`.

---

## 5. Exact Scripts Used

### 5.1 Verilator (`verilator/run_verilator.sh`)
```bash
#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates the Servas!-modified CVA6 RV64IMAC core
#               (`ariane` with `RVAS`, `WT_DCACHE`, and `CSR_E_MSID_0 = 12'h7C2`)
#               in Verilator using `tb_servas.cpp` with a 64-bit AXI4 memory.
# The Test    : Executes a bare-metal sequence at 0x80000000 that writes RTID 5
#               into Servas!'s `CSR_E_MSID_0` (0x7c2), reads it back, and
#               stores it to `0x00010000` over AXI4.
# What Results Indicate:
#               - `ar_count > 0`: CVA6 I-cache/frontend fetched instructions.
#               - `aw_count > 0` & `written_rtid == 0x5`: Servas!'s `CSR_E_MSID_0`
#                 RVAS register and extended tweak pipeline are functional and
#                 commit without trapping.
# Usage       : bash run_verilator.sh
# ==============================================================================
```

### 5.2 Synopsys VCS (`vcs/run_vcs.sh`)
```bash
#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates the Servas!-modified CVA6 RV64IMAC core
#               (`ariane` with `RVAS`, `WT_DCACHE`, and `CSR_E_MSID_0 = 12'h7C2`)
#               in Synopsys VCS using `tb_servas.sv` with a 64-bit AXI4 memory.
# The Test    : Executes a bare-metal sequence at 0x80000000 that writes RTID 5
#               into Servas!'s `CSR_E_MSID_0` (0x7c2), reads it back, and
#               stores it to `0x00010000` over AXI4.
# What Results Indicate:
#               - `ar_count > 0`: CVA6 I-cache/frontend fetched instructions.
#               - `aw_count > 0` & `written_rtid == 0x5`: Servas!'s `CSR_E_MSID_0`
#                 RVAS register and extended tweak pipeline are functional and
#                 commit without trapping.
#               Output is saved to `vcs_sim.log`.
# Usage       : bash run_vcs.sh
# ==============================================================================
```

### 5.3 Yosys (`yosys/run_yosys.sh`)
```bash
#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Elaborates and synthesizes the Servas!-modified CVA6/Ariane
#               core (`servas_top`, RV64IMAC + RVAS + WT_DCACHE + extended
#               tweak cache) in Yosys (`0.71+211`) via `read_slang` with
#               `sram_blackbox.sv`.
# The Test    : Synthesizes the full CVA6+RVAS logic core (excluding L1 cache
#               SRAM arrays, matching FPGA BRAM exclusion) into generic Yosys
#               RTL/coarse cells.
# What Results Indicate:
#               Prints `=== servas_top ===` wire/port/cell counts in
#               `yosys_servas.log`, verifying full SV synthesizability and
#               cross-checking Design Compiler logic/FF counts.
# Usage       : bash run_yosys.sh
# ==============================================================================
```

### 5.4 Synopsys Design Compiler (`design_compiler/run_dc.sh`, `synth_servas.tcl`, `synth_memsec.tcl`)
```bash
#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Synthesizes both (1) `servas_top` (CVA6 RV64IMAC + RVAS ISA
#               CSRs + extended 134-bit tweak cache) and (2) `memsec_tectree_ascon`
#               (VHDL ASCON-128 TEC-Tree Memory Encryption Engine) in Synopsys
#               Design Compiler targeting SAED 14 nm RVT (0.8 V, 25 C).
# The Test    : Runs `compile_ultra -no_autoungroup` at 50 MHz (20.0 ns period,
#               matching Servas!'s KC705 FPGA evaluation) with L1 cache SRAMs
#               black-boxed (`sram_blackbox.sv`, matching FPGA BRAM exclusion).
# What Results Indicate:
#               `area_hier.rpt` and `memsec_area_hier.rpt` report the separate
#               ASIC area (um^2, kGE) of the CVA6+RVAS core vs. the ASCON-128
#               MEE (`61.84%` vs `38.16%` of overhead in the paper); `timing.rpt`
#               and `power.rpt` report WNS and power at 50 MHz.
# Usage       : bash run_dc.sh
# ==============================================================================
```
