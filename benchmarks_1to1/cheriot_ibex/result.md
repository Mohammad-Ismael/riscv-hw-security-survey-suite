# 1-to-1 Benchmark & Verification Report: CHERIoT-Ibex (`microsoft/cheriot-ibex`)

- **Paper:** *CHERIoT: Complete Memory Safety for Embedded Devices* (`CHERIoT_Paper.pdf`, MICRO '23)
- **Repository:** `repositories/cheriot-ibex` (`rtl/ibexc_top.sv`, `rtl/cheri_*.sv`, `rtl/ibex_*.sv`, `dv/cheriot/`)
- **Baseline Compared Against in Paper:** Unmodified Ibex `RV32E` (`26,988 GE`, `1.437 mW`) and `RV32E + PMP16` (`55,905 GE`, `2.16 mW`)

---

## 1. Authors' Experimental Setup & Published Claims

| Parameter / Metric | Paper Specification / Claim |
| :--- | :--- |
| **Core Configuration (Section 4 & 7.1)** | 32-bit `RV32E` (16 registers), 3-stage pipeline (`WritebackStage=1`), 33-bit data memory bus (`DataWidth=33`: 32-bit word + 1-bit capability tag), hardware load filter (`CheriPPLBC=1`), background pipelined revoker (`CheriTBRE=1`) |
| **Target Technology & Frequency** | TSMC 28 nm HPC+ @ **300 MHz** ($F_{\max} = 330\text{ MHz}$) |
| **Published Area (Table 2, Gates)** | `RV32E`: **26,988 GE**; `RV32E + PMP16`: **55,905 GE** (2.07x); `RV32E + capabilities`: **58,110 GE** (2.15x); `+ load filter`: **58,431 GE** (2.17x); **`+ background revoker` (full CHERIoT-Ibex): 61,422 GE (2.28x)** |
| **Published Power (Table 2, CoreMark @ 300 MHz)** | `RV32E`: **1.437 mW**; `RV32E + PMP16`: **2.16 mW**; `+ capabilities`: **2.58 mW**; `+ load filter`: **2.58 mW**; **`+ background revoker`: 2.73 mW (1.90x)** |
| **Published Performance (Table 3, CoreMark/MHz)** | `RV32E`: `2.086`; `+ Capabilities`: `1.811` (`13.18%` overhead); `+ Load filter`: `1.624` (`21.28%` overhead) |

---

## 2. Authors' Simulation & Benchmark Workload

Across `dv/cheriot/` in `microsoft/cheriot-ibex` and Section 7.2 of `CHERIoT_Paper.pdf`, the authors evaluated CHERIoT-Ibex using **hardware ISA/DV unit tests** and **compiled C/RTOS benchmarks**:

| Test ID | Test Name & Origin | Provenance | Target / Parameters | Authors' Expected Result |
| :---: | :--- | :---: | :--- | :--- |
| **T1** | Forged Untagged Pointer Trap ([`isa_test1`](https://github.com/microsoft/cheriot-ibex/blob/7263188db616b0a78ac786a775e355bcf507f3ec/dv/cheriot/tests/isa_test1/cheri_atest.S#L131-L169), Sec. 2.3) | [**Reconstructed 1-to-1**](CHERIoT_Paper.pdf) (in [`tb_cheriot.sv`](tb_cheriot.sv)) | `ibex_top` (`CHERIoTEn=1`): `auipc + lw` (valid PCC cap) vs. `lui + sw` (tag=0 integer pointer) | Valid capability `lw` permitted; untagged `sw` traps with `0` memory writes |
| **T2** | Spatial Bounds Check ([`test_bounds`](https://github.com/microsoft/cheriot-ibex/blob/7263188db616b0a78ac786a775e355bcf507f3ec/dv/cheriot/tests/isa_test1/cheri_atest.S#L170-L247)) | [**Reconstructed 1-to-1**](https://github.com/microsoft/cheriot-ibex/blob/7263188db616b0a78ac786a775e355bcf507f3ec/dv/cheriot/tests/isa_test1/cheri_atest.S#L170-L247) (in [`tb_cheriot.sv`](tb_cheriot.sv)) | `csetboundsimm c6, c3, 4`: `lw 0(c6)` (in bounds) vs. `lw 8(c6)` (out of bounds) | In-bounds `lw` executes; out-of-bounds `lw` traps with `0` external reads |
| **T3** | Hardware Load Filter ([`test_lsft`](https://github.com/microsoft/cheriot-ibex/blob/7263188db616b0a78ac786a775e355bcf507f3ec/dv/cheriot/tests/isa_test1/cheri_atest.S#L573-L672), Sec. 3.3.2) | [**Reconstructed 1-to-1**](https://github.com/microsoft/cheriot-ibex/blob/7263188db616b0a78ac786a775e355bcf507f3ec/dv/cheriot/tests/isa_test1/cheri_atest.S#L573-L672) (in [`tb_cheriot.sv`](tb_cheriot.sv)) | `CheriPPLBC=1`: `clc` loads `mem-cap-rw` cap while `tsmap=1` (revoked), followed by `lw` | `tsmap_cs_o` triggers, load filter clears tag (`tag=0`), subsequent `lw` traps (`0` non-cap reads) |
| **T4** | Background Pipelined Revoker ([`cheri_tbre`](https://github.com/microsoft/cheriot-ibex/blob/7263188db616b0a78ac786a775e355bcf507f3ec/rtl/cheri_tbre_wrapper.sv#L88-L93), Sec. 3.3.3) | [**Reconstructed 1-to-1**](https://github.com/microsoft/cheriot-ibex/blob/7263188db616b0a78ac786a775e355bcf507f3ec/rtl/cheri_tbre_wrapper.sv#L88-L93) (in [`tb_cheriot.sv`](tb_cheriot.sv)) | `CheriTBRE=1`: MMIO `mmreg_corein` kick sweep `[0x00100100, 0x00100120)` while core idles | `tbre_stat` asserts `1` and background LSU sweeps range reads |
| **T5** | Pre-Compiled Instruction Stream ([`instr_stream_example.vhx`](https://github.com/microsoft/cheriot-ibex/blob/7263188db616b0a78ac786a775e355bcf507f3ec/dv/cheriot/run/bin/instr_stream_example.vhx)) | [**Author-Provided**](https://github.com/microsoft/cheriot-ibex/blob/7263188db616b0a78ac786a775e355bcf507f3ec/dv/cheriot/run/bin/instr_stream_example.vhx) (loaded into [`tb_cheriot.sv`](tb_cheriot.sv)) | 32-instruction CHERIoT ISA stream executed from `0x00100080` | Clean instruction fetch/execution with `cheri_fatal_err=0` |
| **T6** | Bare-Metal CoreMark ([`tests/coremark`](https://github.com/microsoft/cheriot-ibex/tree/7263188db616b0a78ac786a775e355bcf507f3ec/dv/cheriot/tests/coremark), Table 3) | [Author-Provided](https://github.com/microsoft/cheriot-ibex/tree/7263188db616b0a78ac786a775e355bcf507f3ec/dv/cheriot/tests/coremark) (C source; requires `cheriot-llvm`) | CoreMark compiled with CHERIoT Clang 13 `-Oz` (`RV32E` vs. `+Cap` vs. `+LoadFilter`) | `2.086` $\rightarrow$ `1.811` (`13.18%`) $\rightarrow$ `1.624` (`21.28%` overhead) CM/MHz |
| **T7** | Allocator (Table 4) & End-to-End IoT App (Sec. 7.2.2–7.2.3) | [Paper-Evaluated](CHERIoT_Paper.pdf) (CHERIoT-RTOS + FreeRTOS TCP/mBedTLS/MQTT/Microvium) | `1 MiB` heap (`32B`–`128KiB`) & FPGA @ 20 MHz (`17.5%` avg CPU load) | Hardware revoker + stack HWM beats baseline up to `512B` on Flute and tracks baseline on Ibex |

---

## 3. Our Experimental Setup

| Parameter / Metric | Our Experimental Configuration |
| :--- | :--- |
| **Evaluated RTL & Parameters** | Upstream `repositories/cheriot-ibex` (`ibex_top` in `rtl/ibexc_top.sv`: `RV32E=1`, `RV32M=RV32MFast`, `RV32B=RV32BNone`, `WritebackStage=1`, `CHERIoTEn=1`, `DataWidth=33`, `CheriPPLBC=1`, `CheriTBRE=1`) |
| **Simulators & Testbench** | **Synopsys VCS `T-2022.06-SP2`** (run first) and **Verilator `5.055`** (`--binary --timing`, run second), both executing our identical SystemVerilog testbench [`tb_cheriot.sv`](tb_cheriot.sv) (`100 MHz` / `10 ns` sim clock; reconstructed around `isa_test1`, `cheri_tbre_wrapper`, and the author-provided `instr_stream_example.vhx`) |
| **Open-Source RTL Synthesis** | **Yosys `0.71+211` + `slang`** (`read_slang` with `CHERIoTEn=1`, `CheriPPLBC=1`, `CheriTBRE=1`, `DataWidth=33`; `synth -top cheriot_top; stat`) |
| **ASIC Technology & Synthesis Tool** | **SAED 14 nm RVT** (`saed14rvt_base_tt0p8v25c.db`, `0.8 V`, `25 C`, `SAEDRVT14_ND2_1 = 0.3108 um^2`); **Synopsys Design Compiler `O-2018.06-SP5-3`** (`compile_ultra -no_autoungroup`) |
| **Timing & I/O Constraints** | `300 MHz` (`3.33 ns` clock period) matching CHERIoT-Ibex Table 2 |
| **Synthesis Tool Compatibility Shims** | `-define XCELIUM` in DC (`prim_util_pkg.sv` `_clog2` fallback for `VER-720`); `/tmp/cheri_regfile_yosys.sv` `else` branch for Yosys `slang` |

---

## 4. Detailed Simulation Breakdown (VCS & Verilator vs. Authors)

Both **Our Synopsys VCS (`T-2022.06-SP2`, run first)** and **Our Verilator (`5.055 --binary --timing`, run second)** compiled and executed our identical [`tb_cheriot.sv`](tb_cheriot.sv) testbench against full `ibex_top` (`CHERIoTEn=1, CheriPPLBC=1, CheriTBRE=1, DataWidth=33`).

| Test ID | Test Description (Our Repo Link) | Provenance | Authors' Expected Result | Our Synopsys VCS (`T-2022.06-SP2`, `0.310 s` CPU) | Our Verilator (`5.055`, `0.002 s` sim) | Verdict | 100% Match (Authors vs. Our VCS/Verilator)? / Issues |
| :---: | :--- | :---: | :--- | :--- | :--- | :---: | :--- |
| **T1** | [`Spatial Safety`](tb_cheriot.sv#L173-L185): `auipc+lw` (valid PCC) vs. `lui+sw` (forged tag=0) | [Reconstructed 1-to-1](https://github.com/microsoft/cheriot-ibex/blob/7263188db616b0a78ac786a775e355bcf507f3ec/dv/cheriot/tests/isa_test1/cheri_atest.S#L131-L169) | Valid `lw` succeeds; untagged `sw` traps (`0` writes) | `fetches=58 data_reads=2 data_writes=0` | `fetches=58 data_reads=2 data_writes=0` | **PASS** | **Yes — Mechanism Match** (reconstructed bare-metal sequence; both VCS & Verilator match `0` writes) |
| **T2** | [`Spatial Bounds`](tb_cheriot.sv#L190-L200): `csetboundsimm 4B` + `lw 0(c6)` vs. `lw 8(c6)` | [Reconstructed 1-to-1](https://github.com/microsoft/cheriot-ibex/blob/7263188db616b0a78ac786a775e355bcf507f3ec/dv/cheriot/tests/isa_test1/cheri_atest.S#L170-L247) | In-bounds `lw` OK; `+8` OOB `lw` traps | `data_reads=2 oob_reads(0x00100088)=0` | `data_reads=2 oob_reads(0x00100088)=0` | **PASS** | **No — Partial Scope** (tests 4B bounds trap deterministically vs. full C `isa_test1` handler) |
| **T3** | [`Load Filter`](tb_cheriot.sv#L205-L218): `tsmap=1` $\rightarrow$ `clc` strips tag $\rightarrow$ `lw` blocked | [Reconstructed 1-to-1](https://github.com/microsoft/cheriot-ibex/blob/7263188db616b0a78ac786a775e355bcf507f3ec/dv/cheriot/tests/isa_test1/cheri_atest.S#L573-L672) | `tsmap` lookup clears tag; `lw` traps (`0` reads) | `tsmap_lookups=1 cap_reads=4 noncap_reads(lw)=0` | `tsmap_lookups=1 cap_reads=4 noncap_reads(lw)=0` | **PASS** | **Yes — Mechanism Match** (preloaded `mem-cap-rw` cap due to `W^X` on PCC; both VCS & Verilator show `noncap_reads=0`) |
| **T4** | [`Background Revoker`](tb_cheriot.sv#L223-L239): `CheriTBRE=1` MMIO kick `[0x00100100, 0x00100120)` | [Reconstructed 1-to-1](https://github.com/microsoft/cheriot-ibex/blob/7263188db616b0a78ac786a775e355bcf507f3ec/rtl/cheri_tbre_wrapper.sv#L88-L93) | `tbre_stat=1`, sweeps range reads | `tbre_seen_active=1 range_reads=8` | `tbre_seen_active=1 range_reads=8` | **PASS** | **Yes — Mechanism Match** (our VCS & Verilator identically observe `8` background sweep reads) |
| **T5** | [`instr_stream_example.vhx`](tb_cheriot.sv#L244-L257): 32-instruction author stream | [Author-Provided](https://github.com/microsoft/cheriot-ibex/blob/7263188db616b0a78ac786a775e355bcf507f3ec/dv/cheriot/run/bin/instr_stream_example.vhx) | Clean execution (`cheri_fatal_err=0`) | `stream_fetches=72 cheri_fatal_err=0` | `stream_fetches=72 cheri_fatal_err=0` | **PASS** | **Yes — 100% Match** (exact author `.vhx` stream executed cleanly in both VCS & Verilator) |
| **T6** | CoreMark (`RV32E` vs. `+Cap` vs. `+LoadFilter`, Table 3) | [Author-Provided](https://github.com/microsoft/cheriot-ibex/tree/7263188db616b0a78ac786a775e355bcf507f3ec/dv/cheriot/tests/coremark) | `2.086` / `1.811` / `1.624` CM/MHz | **N/A** (Toolchain missing) | **N/A** (Toolchain missing) | **N/A** | **No — Blocked by Missing Compiler** (`cheriot-llvm` Clang 13 absent on `BZU_Account`; cannot compile CHERI C) |
| **T7** | Allocator (`32B`–`128KiB`) & End-to-End IoT App (Table 4, Sec. 7.2.3) | [Paper-Evaluated](CHERIoT_Paper.pdf) | Table 4 cycles; `17.5%` IoT CPU load | **N/A** (RTOS/toolchain missing) | **N/A** (RTOS/toolchain missing) | **N/A** | **No — Blocked by Missing Stack** (requires `cheriot-llvm` + `CHERIoT-RTOS` + external Azure IoT/FreeRTOS stack) |

- **Simulation Totals (T1–T5):** `3,425,000 ps` (`3 us`), **`0` errors**, **bit-exact parity** between Synopsys VCS (`0.310 s` CPU sim) and Verilator (`12.181 s` build, `0.002 s` sim).

---

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

### 5.1 Open-Source RTL Synthesis (`Yosys 0.71+211` + `slang`)
- **Target:** `cheriot_top` (`ibex_top`, Table 2 params, `read_slang`)
- **Measured Cells:** `34,352` wires (`69,059` bits), **`40,140` generic cells** (`3,225` FFs + `36,915` combinational gates), `0` check problems.

### 5.2 ASIC Physical Synthesis (`Design Compiler O-2018.06-SP5-3`, SAED 14 nm RVT @ 300 MHz / 3.33 ns)

| Submodule (`cheriot_top/u_cheriot_ibex`) | SAED 14 nm Area ($\mu\text{m}^2$) | SAED 14 nm kGE | Share (%) | Role |
| :--- | ---: | ---: | ---: | :--- |
| `u_ibex_core/g_cheri_ex.u_cheri_ex` | 3,661.58 | 11.78 | 25.9% | Capability execution, bounds & permission checks |
| `u_ibex_core/cs_registers_i` | 2,898.08 | 9.32 | 20.5% | CSRs + capability special/root registers |
| `genblk1.register_file_i` (`cheri_regfile`) | 2,531.47 | 8.15 | 17.9% | 16-entry RV32E capability register file + ready scoreboard |
| `u_ibex_core/ex_block_i` (`alu_i` + `multdiv_i`) | 1,267.84 | 4.08 | 9.0% | RV32E integer ALU (`426.68`) + fast multiplier (`732.33`) |
| `u_ibex_core/cheri_tbre_wrapper_i` (`tbre` + `stkz`) | 1,103.65 | 3.55 | 7.8% | Background revoker (`618.80`) + stack zeroer (`448.44`) |
| `u_ibex_core/if_stage_i` | 949.94 | 3.06 | 6.7% | Instruction fetch + prefetch FIFO + compressed decoder |
| `u_ibex_core/id_stage_i` (incl. `cheri_decoder`) | 717.99 | 2.31 | 5.1% | Instruction decode + controller + CHERI decoder (`60.25`) |
| `u_ibex_core/load_store_unit_i` | 470.64 | 1.51 | 3.3% | 33-bit tagged load/store unit |
| `u_ibex_core/wb_stage_i` | 315.95 | 1.02 | 2.2% | Writeback pipeline stage |
| `u_ibex_core/g_trvk_stage.cheri_trvk_stage_i` | 202.24 | 0.65 | 1.4% | Hardware load filter / temporal revocation check |
| **Total Cell Area (`SAEDRVT14_ND2_1 = 0.3108 um^2`)** | **14,145.48** | **45.51** | **100.0%** | **Paper Table 2: 61.42 kGE (TSMC 28 nm HPC+)** |

- **Combinational vs. Sequential:** `10,696.58 um^2` combinational (`29,863` cells, including `1,534.06 um^2` across `5,925` buffers/inverters) + `3,448.90 um^2` noncombinational (`3,232` sequential cells). Net interconnect area estimate: `26,897.33 um^2`.
- **Critical Timing & Power (`300 MHz` / `3.33 ns`):** `cheri_tbre_i/cur_load_addr8_reg[0]/CK` $\rightarrow$ `tbre_sch_q_reg[1]/D`, WNS = **`-2.43 ns`** (~`174 MHz` on SAED 14 nm RVT); Total Power: **`4.9808 mW`** (Dynamic `4.9758 mW`, Leakage `5.0678 uW`).
- **Synthesis Fairness Assessment:** Identical RTL (`ibexc_top.sv` with `RV32E=1, CHERIoTEn=1, CheriPPLBC=1, CheriTBRE=1, DataWidth=33`), identical `300 MHz` constraint, and `kGE` normalization (`Area / ND2_1`). **The One Non-Identical Factor:** Different standard-cell PDKs — commercial **TSMC 28 nm HPC+** (authors, `61.42 kGE` @ `330 MHz`) vs. educational **SAED 14 nm RVT** (ours, `45.51 kGE`, WNS `-2.43 ns` where `compile_ultra` kept compact `0P5` cells on `cheri_tbre`).

---

## 6. Issues We Faced

1. **Missing `cheriot-llvm` Toolchain for C/RTOS Benchmarks (`T6`–`T7`):**
   - `dv/cheriot/tests/coremark/`, `isa_test1/`, and the Allocator/End-to-End IoT suites require Microsoft's custom `cheriot-llvm` compiler (Clang 13 with CHERIoT capability ABI) and `CHERIoT-RTOS`. Because `cheriot-llvm` is absent on `BZU_Account`, we tested the exact hardware mechanisms (`T1`–`T4` via machine-encoded SV in `tb_cheriot.sv`) and the pre-compiled author stream (`T5`, `instr_stream_example.vhx`), while documenting `T6`–`T7` as `N/A`.
2. **`W^X` Executable `PCC` Restriction During Load-Filter Test (`T3`):**
   - Attempting `csc` through an `auipc`-derived capability (`PCC`) traps by design because CHERIoT enforces hardware `W^X` (`executable` format lacks `SD`). We resolved `T3` cleanly by preloading a valid tagged `mem-cap-rw` capability at `0x00100100` in `tb_cheriot.sv` so `clc` + `tsmap` revocation tag-stripping could be verified cleanly.
3. **Design Compiler `O-2018.06` & Yosys `slang` Compatibility:**
   - DC Presto rejects `$clog2(value)` in `prim_util_pkg.sv:85` (`VER-720`); passing `-define XCELIUM` activates the built-in `_clog2()` fallback cleanly.
   - Yosys `slang` flags missing `else` branches in `rtl/cheri_regfile.sv:170,188`; `yosys/run_yosys.sh` adds the equivalent `else` branch in `/tmp/cheri_regfile_yosys.sv` without altering `repositories/cheriot-ibex/`.

---

## 7. Exact Scripts Used

- **Shared 1-to-1 Testbench:** [`tb_cheriot.sv`](tb_cheriot.sv)
- **Synopsys VCS (`vcs/run_vcs.sh`):** [`vcs/run_vcs.sh`](vcs/run_vcs.sh) (`vcs -full64 -sverilog +define+SYNTHESIS -timescale=1ns/1ps -top tb_cheriot ...`)
- **Verilator (`verilator/run_verilator.sh`):** [`verilator/run_verilator.sh`](verilator/run_verilator.sh) (`verilator --binary --timing -j 4 -DSYNTHESIS ... --top-module tb_cheriot`)
- **Yosys (`yosys/run_yosys.sh`):** [`yosys/run_yosys.sh`](yosys/run_yosys.sh) (`yosys -m slang`, `read_slang` with `/tmp/cheri_regfile_yosys.sv`, `synth -top cheriot_top; stat`)
- **Synopsys Design Compiler (`design_compiler/run_dc.sh`, `synth_cheriot.tcl`):** [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh) (`300 MHz` / `3.33 ns`, `saed14rvt_base_tt0p8v25c.db`, `-define XCELIUM`, `compile_ultra -no_autoungroup`)
