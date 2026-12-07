# Servas! (ESORICS '21) — 1-to-1 Author-Parity & ASIC/FPGA Evaluation

**Repository:** [`repositories/servas`](../../repositories/servas) (`isec-tugraz/servas` @ `0354efc`, `hardware/cva6` patched with `patches/cva6-0001-Add-SERVAS-support.patch` + `fpga/src/memsec`)
**Architecture:** RV64IMAC (CVA6 / Ariane) + RVAS ISA CSRs (`MRange`, `SRange`, `URange`, `xSID0/1`, `LTWEAK`, `STWEAK`), `enclave_effective_tweak` unit, inline 134-bit cache-line tweak storage, and `MEMSEC` (`ASCON-128` TEC-Tree Memory Encryption Engine)

---

## 1. Authors' Experimental Setup & Published Claims

| Attribute | Authors' Setup (Servas!, ESORICS '21 — Steinegger et al.) |
|---|---|
| **Simulators / Evaluators** | Verilator / Questasim (`riscv-tests-0001-Add-SERVAS-testcases.patch`) + **Xilinx Vivado FPGA** synthesis & hardware execution |
| **Target Platform & Clock** | **Xilinx Kintex-7 KC705** (`xc7k325tffg900-2`) @ **50 MHz** (`20.0 ns` period), Linux 5.10, `256 MB` DRAM |
| **CPU / MEE Configuration** | 64-bit CVA6 (`RVAS`, `WT_DCACHE`, `DCACHE_LINE_WIDTH=512`, `DCACHE_ET_WIDTH=134`) + `MEMSEC` (`ASCON-128` TEC-Tree MEE) + stateless M-mode Security Monitor (`1,232` LoC) |
| **Published FPGA Hardware Overhead** | **+20.27% LUTs** and **+19.13% FFs** vs. unmodified CVA6; added-LUT breakdown: **61.84%** `MEMSEC`, **37.26%** extended cache, **~0.90%** RVAS ISA extension; **+25%** cache tag storage |
| **Published Performance Claims** | RVAS overhead over MEMSEC: **+16.7%** (CoreMark), **+20.0%** (LMbench), **+24.5%** (BEEBS); `eenter` (`18,866` cyc) + `eexit` (`17,393` cyc) = **3.5x** `getpid` (`10,353` cyc) |

---

## 2. Authors' Simulation & Benchmark Workload

The Servas! repository defines 21 ISA/hardware tests in `patches/riscv-tests-0001-Add-SERVAS-testcases.patch`, plus VHDL `MEMSEC` tests and FPGA OS benchmarks:

| Test ID | Test / Mechanism Name | Upstream Provenance | Scope & Expected Behavior |
|---|---|---|---|
| **T1** | `basic_csr_access` (`CSR_E_MSID_0` `0x7c2`) | [`patches/riscv-tests-0001-Add-SERVAS-testcases.patch#L656-L706`](https://github.com/isec-tugraz/servas/blob/main/patches/riscv-tests-0001-Add-SERVAS-testcases.patch#L656-L706) | Read/write access to RVAS enclave CSRs (`CSR_E_MSID_0`, `CSR_E_MRANGE_VBASE/VSIZE`, `CSR_E_STWEAK_*`, `CSR_E_LTWEAK_*`) without illegal-instruction traps. |
| **T2** | `machine_store_tweak` (`STWEAK` + `MRange` -> AXI4 `aw.user`) | [`patches/riscv-tests-0001-Add-SERVAS-testcases.patch#L1400-L1460`](https://github.com/isec-tugraz/servas/blob/main/patches/riscv-tests-0001-Add-SERVAS-testcases.patch#L1400-L1460) | Enabling `CSR_E_MRANGE` + `CSR_E_STWEAK_TWEAK_EN` drives non-zero 134-bit RVAS enclave tweak metadata onto `axi_req.aw.user` for stores within range. |
| **T3** | `elrange_access_precise_bounds` (Out-of-Bounds Store) | [`patches/riscv-tests-0001-Add-SERVAS-testcases.patch#L2955`](https://github.com/isec-tugraz/servas/blob/main/patches/riscv-tests-0001-Add-SERVAS-testcases.patch#L2955) | Stores outside active enclave ranges with `STWEAK` disabled emit zero tweak (`axi_req.aw.user == 0`), preserving unprotected normal memory accesses. |
| **T4** | `tweaked_vaddr_paddr_access` (`LTWEAK` -> AXI4 `ar.user`) | [`patches/riscv-tests-0001-Add-SERVAS-testcases.patch#L6178`](https://github.com/isec-tugraz/servas/blob/main/patches/riscv-tests-0001-Add-SERVAS-testcases.patch#L6178) | Enabling `CSR_E_LTWEAK_TWEAK_EN` + `XRANGE_MAP` drives non-zero 134-bit tweak metadata onto `axi_req.ar.user` on AXI4 reads. |
| **T5** | Linux 5.10 `eenter`/`eexit` & CoreMark/LMbench (KC705) | `patches/ariane-sdk-0001-Add-SERVAS-support.patch` | Full Linux 5.10 + Security Monitor + `MEMSEC` VHDL ASCON-128 integration on Kintex-7 KC705 FPGA. |

---

## 3. Our Experimental Setup

| Attribute | Our Simulation & Synthesis Setup (`BZU_Account`) |
|---|---|
| **HDL Simulators** | **Our Synopsys VCS** `T-2022.06-SP2` (`-full64 -sverilog`) and **Our Verilator** `5.055 devel` (`--binary --timing`, `g++ -O3`) |
| **Testbench** | Our identical bare-metal SystemVerilog testbench [`tb_servas.sv`](tb_servas.sv) with a 64-bit AXI4 memory model observing `AR`/`AW`/`W` channels and 134-bit `aw.user`/`ar.user` tweak buses |
| **RTL Synthesis & Timing** | **Yosys** `0.71+211` (`read_slang`) and **Synopsys Design Compiler** `O-2018.06-SP5-3` (`compile_ultra -no_autoungroup`) |
| **Target Technology / PDK** | **SAED 14 nm RVT** (`saed14rvt_base_tt0p8v25c.db`, `0.8 V`, `25 C`, `ND2_1` = `0.3108 um^2`) @ **50 MHz** (`20.0 ns`, matching KC705 clock) with SRAM/BRAMs black-boxed |
| **Baseline Reference** | `#3 Donky` unmodified CVA6 (`215.54 kGE` @ 50 MHz) vs. `servas_top` (`277.06 kGE`) + `memsec_tectree_ascon` (`89.07 kGE`) |

---

## 4. Detailed Simulation Breakdown (VCS & Verilator vs. Authors)

Both **Our Synopsys VCS** and **Our Verilator** executed [`tb_servas.sv`](tb_servas.sv) against the full Servas! CVA6 RTL (`+define+RVAS +define+WT_DCACHE +define+SYNTHESIS`):

| Test ID | Benchmark / Scenario | Expected Author Behavior | Observed Result (**Our Synopsys VCS**) | Observed Result (**Our Verilator**) | Verdict | 100% Match (Authors vs. Our VCS/Verilator)? / Issues |
|---|---|---|---|---|---|---|
| **T1** | [`CSR_E_MSID_0` (`0x7c2`) Read/Write](tb_servas.sv#L186-L188) | Write `0x5` to `CSR_E_MSID_0`, read back `0x5`, commit to AXI4 | `AR=8 AW=4 written_rtid=0x5` (`0` errors; `0.340 s` CPU, `3,385,000 ps` total) | `AR=8 AW=4 written_rtid=0x5` (`0` errors; `37.432 s` bld, `0.011 s` sim, `3 us`) | **PASS** | **Yes (100% match).** Bit-exact RVAS CSR commit across both simulators. |
| **T2** | [`MRange` + `STWEAK` -> AXI4 `aw.user`](tb_servas.sv#L190-L193) | Store within `MRange` (`0x00010008`) with `STWEAK` enabled emits non-zero 134-bit `aw.user` | `written_tweak_val=0x5`, `tweak_aw_user_seen=1`, `aw_user=0x8038000000000000000000000` | `written_tweak_val=0x5`, `tweak_aw_user_seen=1`, `aw_user=0x8038000000000000000000000` | **PASS** | **Yes (100% match).** Identical 134-bit tweak value emitted on `axi_req.aw.user`. |
| **T3** | [Out-of-Bounds Store (`aw.user == 0`)](tb_servas.sv#L195-L197) | Store to `0x00020000` with `STWEAK=0` emits `aw.user == 0` | `got_t3=1`, `oob_aw_user_zero=1` (`0` errors) | `got_t3=1`, `oob_aw_user_zero=1` (`0` errors) | **PASS** | **Yes (100% match).** Out-of-enclave store remains untweaked. |
| **T4** | [`LTWEAK` -> AXI4 `ar.user` Load Tweak](tb_servas.sv#L199-L202) | Load from `0x00020000` with `LTWEAK` enabled emits non-zero `ar.user` | `got_t4=1`, `tweak_ar_user_seen=1`, `ar_user=0x10038000000000000000000000`, `done_sentinel=0xaa` | `got_t4=1`, `tweak_ar_user_seen=1`, `ar_user=0x10038000000000000000000000`, `done_sentinel=0xaa` | **PASS** | **Yes (100% match).** Identical 134-bit load tweak emitted on `axi_req.ar.user`. |
| **T5** | Linux 5.10 `eenter`/`eexit` & `MEMSEC` VHDL | Full OS enclave lifecycle + ASCON-128 MEE on KC705 | **N/A** (OS/FPGA & VHDL-mixed co-sim gap) | **N/A** (OS/FPGA & Verilator SV-only) | **N/A** | **No (OS/FPGA & VHDL scope gap).** Full Linux 5.10 + `MEMSEC` VHDL testbenches (`ghdl` not installed in OSS CAD Suite) require full FPGA SoC co-simulation; `MEMSEC` is evaluated via Design Compiler ASIC synthesis below. |

---

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

### 5.1 Yosys Generic RTL Synthesis (`servas_top`, SRAMs black-boxed)
- **Total cells (`servas_top`):** `38,466` hierarchical RTL/coarse cells (`32,977` wires, `1,540,004` wire bits, `6` ports)

### 5.2 ASIC Physical Synthesis (`Design Compiler O-2018.06-SP5-3`, SAED 14 nm RVT @ 50 MHz / 20.0 ns)

| Component / Submodule | SAED 14 nm Area (um^2) | SAED 14 nm kGE (`Area / ND2_1`) | Share (%) | WNS / Power |
|---|---:|---:|---:|---|
| **`servas_top` (`ex_stage_i` incl. `enclave_effective_tweak`)** | `35,738.45` | `114.99` | `41.5%` | — |
| **`servas_top` (`issue_stage_i`)** | `18,662.74` | `60.05` | `21.7%` | — |
| **`servas_top` (`i_cache_subsystem`, 134-bit tweaks)** | `14,091.10` | `45.34` | `16.4%` | — |
| **`servas_top` (`i_frontend` + `csr_regfile_i` + ctrl)** | `17,614.54` | `56.68` | `20.4%` | `csr_regfile_i` = `6,122.80 um^2` (`7.1%`) |
| **Total `servas_top` (CVA6 + RVAS Core)** | **`86,109.09`** | **`277.06 kGE`** | **`100.0%`** | WNS **`+1.88 ns` (MET)**, `3.1573 mW`, `203,432` cells |
| **`memsec_tectree_ascon` (VHDL ASCON-128 MEE)** | **`27,681.80`** | **`89.07 kGE`** | — | WNS **`+6.94 ns` (MET)**, `0.8078 mW`, `61,368` cells |
| **Combined Servas! System (`servas_top` + `MEMSEC`)** | **`113,790.89`** | **`366.13 kGE`** | — | Total `3.9651 mW`, `264,800` cells (`33,291` seq) |

- **Core vs. MEE Overhead Split (vs. `#3 Donky` CVA6 = `215.54 kGE`):** CVA6 + RVAS core adds `+61.52 kGE` (**40.9%**) and `memsec_tectree_ascon` adds `+89.07 kGE` (**59.1%**), closely matching the authors' Section 7.2 FPGA LUT split (**38.16%** core/cache vs. **61.84%** MEE).

> **Synthesis Fairness Assessment:** Clock (`50 MHz`) and memory exclusion (L1 cache SRAMs & `xilinx_TDP_RAM` BRAMs black-boxed) match the authors' setup. **The One Non-Identical Factor:** Target implementation fabric — Xilinx Kintex-7 KC705 FPGA LUTs/FFs (authors, `+20.27%` LUTs / `+19.13%` FFs) vs. **SAED 14 nm RVT** ASIC standard cells (ours, **366.13 kGE** combined, WNS `+1.88 ns` / `+6.94 ns`).

---

## 6. Issues We Faced

1. **Upstream `wt_dcache_mem.sv` Port-Width Mismatch in Design Compiler:** `wt_dcache.sv:97` declares `logic [NumPorts-1:0][DCACHE_ET_WIDTH-1:0] rd_etweak;` (402 bits), whereas `wt_dcache_mem.sv:48` declares `input logic [DCACHE_ET_WIDTH-1:0] rd_etweak_i` (134 bits). VCS/Verilator/Vivado silently truncate this, while Design Compiler flags `LINK-3`/`LINK-25`; `synth_servas.tcl` applies a synthesis-only `/tmp/wt_dcache_mem_dc.sv` fix without modifying upstream sources.
2. **Presto VHDL `rate_converter` Warnings (`memsec_tectree_ascon`):** Pass-through `rate_converter` instances (`IN_DATA_WIDTH == OUT_DATA_WIDTH`) raised `LINK-1`/`LINK-25` port-matching warnings in Design Compiler `O-2018.06`, while `ascon_fast_core`, `ascon_mac`, `stream_ascon`, `node_cache`, and `stream_scheduler` all mapped cleanly to SAED 14 nm cells.
3. **Yosys `slang` Compatibility & VHDL Co-Sim Scope:** `yosys -m slang` required `/tmp` `for`-loop reset normalization on `scoreboard.sv:356` and `store_buffer.sv:232,247`, and Verilator cannot simulate the VHDL `memsec` subsystem natively (`ghdl` is absent in the local OSS CAD Suite), so `T5` is marked `N/A` and `MEMSEC` is evaluated via Design Compiler.

---

## 7. Exact Scripts Used

- **Shared SystemVerilog Testbench:** [`tb_servas.sv`](tb_servas.sv)
- **Synopsys VCS:** [`vcs/run_vcs.sh`](vcs/run_vcs.sh) (`vcs -full64 -sverilog +define+RVAS +define+WT_DCACHE +define+SYNTHESIS +define+VERILATOR -timescale=1ns/1ps -top tb_servas`)
- **Verilator (`5.055 devel`):** [`verilator/run_verilator.sh`](verilator/run_verilator.sh) (`verilator --binary --timing -DRVAS -DWT_DCACHE -DSYNTHESIS --top-module tb_servas`)
- **Yosys + `slang`:** [`yosys/run_yosys.sh`](yosys/run_yosys.sh)
- **Design Compiler (`O-2018.06-SP5-3`):** [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh), [`design_compiler/synth_servas.tcl`](design_compiler/synth_servas.tcl), & [`design_compiler/synth_memsec.tcl`](design_compiler/synth_memsec.tcl)
