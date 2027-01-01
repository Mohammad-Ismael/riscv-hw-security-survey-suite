# Directed RTL and Synthesis Report: CHERIoT-Ibex (`microsoft/cheriot-ibex`)

[Start here for Linux setup, fresh tests and automated comparisons](LINUX.md)

- **Paper:** *CHERIoT: Complete Memory Safety for Embedded Devices* ([paper](https://doi.org/10.1145/3613424.3614266), MICRO '23)
- **Repository:** `repositories/cheriot-ibex` (`rtl/ibexc_top.sv`, `rtl/cheri_*.sv`, `rtl/ibex_*.sv`, `dv/cheriot/`)
- **Baseline Compared Against in Paper:** Unmodified Ibex `RV32E` (`26,988 GE`, `1.437 mW`) and `RV32E + PMP16` (`55,905 GE`, `2.16 mW`)

---

## 1. Authors' Experimental Setup & Published Claims

| Parameter / Metric | Paper Specification / Claim |
| :--- | :--- |
| **Published Ibex options (Sections 4 and 7.1)** | RV32E baseline, configurable two- or three-stage pipeline, 33-bit data bus. Table 2 varies capabilities, load filtering and background revocation. It does not specify every RTL parameter. |
| **Target Technology & Frequency** | TSMC 28 nm HPC+ @ **300 MHz** ($F_{\max} = 330\text{ MHz}$) |
| **Published Area (Table 2, Gates)** | `RV32E`: **26,988 GE**; `RV32E + PMP16`: **55,905 GE** (2.07x); `RV32E + capabilities`: **58,110 GE** (2.15x); `+ load filter`: **58,431 GE** (2.17x); **`+ background revoker` (full CHERIoT-Ibex): 61,422 GE (2.28x)** |
| **Published Power (Table 2, CoreMark @ 300 MHz)** | `RV32E`: **1.437 mW**; `RV32E + PMP16`: **2.16 mW**; `+ capabilities`: **2.58 mW**; `+ load filter`: **2.58 mW**; **`+ background revoker`: 2.73 mW (1.90x)** |
| **Published Performance (Table 3, CoreMark/MHz)** | `RV32E`: `2.086`; `+ Capabilities`: `1.811` (`13.18%` reported reduction); `+ Load filter`: `1.624` (`21.28%` reported reduction) |

---

## 2. Published workloads and scope

[Amar et al., MICRO 2023](https://doi.org/10.1145/3613424.3614266), Tables 2 and 3, use different configuration sets. The 61,422 GE and preliminary 2.73 mW estimates include the background revoker. The performance table stops at the load filter. The reported Ibex score reduction of 21.28% conflicts with the printed scores, which give 100 x (2.086 - 1.624) / 2.086 = 22.15%. The other Ibex reduction is 13.18%. For both Flute options, Table 3 reports 5.73%, but 100 x (2.017 - 1.892) / 2.017 gives 6.20%. These percentages describe scores, not elapsed-time increases.

We did not run the authors' bare-metal CoreMark (CHERIoT Clang 13, -Oz), allocator or RTOS workloads. The paper measures allocations totaling 1 MiB in sizes from 32 B to 128 KiB. With hardware revocation and stack high-water tracking, it reports better than baseline performance through 512 B on Flute and near-baseline performance for small allocations on Ibex. The end-to-end workload averaged 17.5% CPU load at 20 MHz. These are published results only.

## 3. Our Experimental Setup

| Parameter / Metric | Our Experimental Configuration |
| :--- | :--- |
| **Evaluated RTL & Parameters** | Upstream `repositories/cheriot-ibex` (`ibex_top` in `rtl/ibexc_top.sv`: `RV32E=1`, `RV32M=RV32MFast`, `RV32B=RV32BNone`, `WritebackStage=1`, `CHERIoTEn=1`, `DataWidth=33`, `CheriPPLBC=1`, `CheriTBRE=1`) |
| **Simulators & Testbench** | **Synopsys VCS `T-2022.06-SP2`** (run first) and **Verilator `5.055`** (`--binary --timing`, run second), originally ran the archived harness linked below. Current SystemVerilog testbench [`tb_cheriot.sv`](tb_cheriot.sv) (`100 MHz` / `10 ns` sim clock; reconstructed around `isa_test1`, `cheri_tbre_wrapper`, and the author-provided `instr_stream_example.vhx`) |
| **Open-Source RTL Synthesis** | **Yosys `0.71+211` + `slang`** (`read_slang` with `CHERIoTEn=1`, `CheriPPLBC=1`, `CheriTBRE=1`, `DataWidth=33`; `synth -top cheriot_top; stat`) |
| **ASIC Technology & Synthesis Tool** | **SAED 14 nm RVT** (`saed14rvt_base_tt0p8v25c.db`, `0.8 V`, `25 C`, `SAEDRVT14_ND2_1 = 0.3108 um^2`); **Synopsys Design Compiler `O-2018.06-SP5-3`** (`compile_ultra -no_autoungroup`) |
| **Timing & I/O Constraints** | `300 MHz` (`3.33 ns` clock period) nominal target from Table 2, 1 ns input and output delays |
| **Synthesis Tool Compatibility Shims** | `-define XCELIUM` in DC (`prim_util_pkg.sv` `_clog2` fallback for `VER-720`); `yosys/cheri_regfile_yosys.sv` `else` branch for Yosys `slang` |

---

## 4. Directed simulation evidence

The four launchers require [upstream revision 7263188](https://github.com/microsoft/cheriot-ibex/tree/7263188db616b0a78ac786a775e355bcf507f3ec). For a separate checkout, create a fresh workspace with the benchmark directory and clone microsoft/cheriot-ibex under repositories/cheriot-ibex there. Check out 7263188db616b0a78ac786a775e355bcf507f3ec in that clone. The guard rejects revision drift and tracked RTL or vendor changes. It does not change the checkout.

### Archived results

Both VCS and Verilator passed five groups with the [original harness](https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite/blob/e5e887390d4b5303c8a7a9c23fca8443596b29a7/benchmarks_1to1/cheriot_ibex/tb_cheriot.sv). Both logged zero forged writes, zero reads at the out-of-bounds address, one map lookup with zero ordinary T3 reads, eight sweep reads and 72 stream fetches. These counters do not establish simulator equivalence or full ISA coverage.

The old T3 pointed below the default heap base (0x20010000) and swapped the compressed base and top fields. A lookup alone does not guarantee an in-range tag clear. Even with the heap relocated, the old encoding blocked the control load. Discard the old T3 as evidence of revocation.

### Revised Verilator 5.055 run

Run bash verilator/run_verilator.sh from this directory. The revised [testbench](tb_cheriot.sv) parks execution outside the test program after a trap. The simulation-only heap base is 0x00100100. T3 encodes top 0x180 in bits 17:9 and base 0x100 in bits 8:0. Both cases load the same capability. Only map bit zero changes. The synthesis wrapper is unchanged.

| Group | Observed result | Scope |
| --- | --- | --- |
| T1 | One read, zero writes, CHERI fault at 0x00100094 | Forged store |
| T2 | One read, zero reads at 0x00100088, CHERI fault at 0x0010008c | Four-byte bounds |
| T3 | Control retained c6 validity and read once. Revocation cleared the tag, suppressed the ordinary read and faulted at 0x00100088. | Paired register and bus checks |
| T4 | Revoker active, eight range reads | Activity only, no proof of stale-reference removal |
| T5 | 72 fetches, no sampled fatal error | Padded example stream, no retirement or final-state check |

**5/5 revised groups passed in Verilator.** The original VCS result cannot establish parity with these stronger checks.

Selected simulator output follows.

~~~text
[TEST] 1. Spatial Safety: auipc+lw (valid cap) vs lui+sw (forged tag=0)
[OBSERVED] T1: fetches=58 data_reads=1 data_writes=0
CHERI faults=1 mepc=00100094
[TEST] 2. Spatial Bounds: csetboundsimm 4B -> lw 0(c6) allowed, lw 8(c6) blocked
[OBSERVED] T2: data_reads=1 oob_reads(0x00100088)=0
CHERI faults=1 mepc=0010008c
[TEST] 3. Load Filter (CheriPPLBC=1): compare clear and set revocation bit
[OBSERVED] T3 revoked=0 lookups=1 clears=0 c6_valid=1 target_reads=1 faults=0 mepc=00000000
[OBSERVED] T3 revoked=1 lookups=1 clears=1 c6_valid=0 target_reads=0 faults=1 mepc=00100088
[TEST] 4. Background Revoker (CheriTBRE=1): kick sweep [0x00100100, 0x00100120)
[OBSERVED] T4: tbre_seen_active=1 range_reads=8 tsmap_lookups=0
[TEST] 5. Fetch smoke test with padded author stream: instr_stream_example.vhx (32 instructions)
[OBSERVED] T5: stream_fetches=72 fatal_seen=0
[VERDICT] PASS: 5 directed groups including paired T3 controls
~~~

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

### 5.1 Open-Source RTL Synthesis (`Yosys 0.71+211` + `slang`)
- **Target:** `cheriot_top` (`ibex_top`, our three-stage RV32E configuration, `read_slang`)
- **Measured Cells:** `34,352` wires (`69,059` bits), **`40,140` generic cells** (`3,225` FFs + `36,915` combinational gates), `0` final check problems. The archived log also records 422 warnings, including undriven signals and a shift-count warning.

### 5.2 ASIC Logic Synthesis (`Design Compiler O-2018.06-SP5-3`, SAED 14 nm RVT @ 300 MHz / 3.33 ns)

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
- **Critical Timing & Power (`300 MHz` / `3.33 ns`):** `cheri_tbre_i/cur_load_addr8_reg[0]/CK` $\rightarrow$ `tbre_sch_q_reg[1]/D`, WNS = **`-2.43 ns`** (target missed); Grouped total power (power.rpt): **`4.9808 mW`** (Dynamic `4.9758 mW`, Leakage `5.0678 uW`).
- **Comparison limits.** Our generic Yosys count is not a gate-equivalent area. The SAED mapping missed its target. The authors used TSMC 28 nm HPC+ and report 330 MHz maximum frequency. The paper does not establish identical RTL, constraints or mapping settings. No equal-throughput area saving follows from comparing 45.51 and 61.42 kGE. Our power estimate has no matched CoreMark activity trace. Use the grouped total directly. The separate leakage summary (5.0678 uW) differs slightly from the grouped leakage (5.0668 uW).

## 6. Reproduction limitations

The archived environment lacked the CHERIoT compiler and RTOS stack needed for the application workloads. The load-filter test preloads a tagged capability directly into the test memory. It does not exercise the allocator, stack clearing or a complete free-and-reuse sequence.

**Design Compiler `O-2018.06` & Yosys `slang` Compatibility:**
   - DC Presto rejects `$clog2(value)` in `prim_util_pkg.sv:85` (`VER-720`); passing `-define XCELIUM` activates the built-in `_clog2()` fallback cleanly.
   - Yosys `slang` flags missing `else` branches in `rtl/cheri_regfile.sv:170,188`; `yosys/run_yosys.sh` adds a post-reset constant-one `else` branch in `yosys/cheri_regfile_yosys.sv` without altering `repositories/cheriot-ibex/`.

---

## 7. Reproduction scripts

- **Shared 1-to-1 Testbench:** [`tb_cheriot.sv`](tb_cheriot.sv)
- **Synopsys VCS (`vcs/run_vcs.sh`):** [`vcs/run_vcs.sh`](vcs/run_vcs.sh) (`vcs -full64 -sverilog +define+SYNTHESIS -timescale=1ns/1ps -top tb_cheriot ...`)
- **Verilator (`verilator/run_verilator.sh`):** [`verilator/run_verilator.sh`](verilator/run_verilator.sh) (`verilator --binary --timing -j 4 -DSYNTHESIS ... --top-module tb_cheriot`)
- **Yosys (`yosys/run_yosys.sh`):** [`yosys/run_yosys.sh`](yosys/run_yosys.sh) (`yosys -m slang`, `read_slang` with `yosys/cheri_regfile_yosys.sv`, `synth -top cheriot_top; stat`)
- **Synopsys Design Compiler (`design_compiler/run_dc.sh`, `synth_cheriot.tcl`):** [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh) (`300 MHz` / `3.33 ns`, `saed14rvt_base_tt0p8v25c.db`, `-define XCELIUM`, `compile_ultra -no_autoungroup`)
