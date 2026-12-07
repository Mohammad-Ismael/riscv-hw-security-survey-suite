# CellIFT (USENIX Security '22) — 1-to-1 Author-Parity & ASIC Evaluation

**Repository:** [`repositories/cellift`](../../repositories/cellift) (`comsec-group/cellift-yosys`, `cellift` Yosys pass applied to `lowRISC/opentitan` Small `ibex_top`)
**Architecture:** RV32IM + Zca/Zcb/Zcmp (`ibex_top` with `SecureIbex=0`, `MemECC=0`, `PMPEnable=0`) instrumented at RTL macrocell granularity (`cellift -imprecise-shl-sshl`) with 1-bit shadow taint signals (`*_t0`)

---

## 1. Authors' Experimental Setup & Published Claims

| Attribute | Authors' Setup (CellIFT, USENIX Security '22 — Solt et al.) |
|---|---|
| **Simulators / Evaluators** | Verilator / Synopsys VCS + `cellift-yosys` macrocell instrumentation pass |
| **Target Technology & Clock** | **100 MHz** (`10.0 ns` period, Section 7.4 FPGA/ASIC emulation target) |
| **Evaluated Cores** | lowRISC Ibex (`ibex_top`), Rocket, Ariane/CVA6 |
| **Published Scaling Claims** | **`~3x–5x`** hardware expansion vs. GLIFT's **`~72x`** gate expansion |
| **Published Precision Claims** | Bit-accurate carry taint propagation (`+1`), zero overtainting on untainted data/masked constants, and independent address vs. data taint tracking |

---

## 2. Authors' Simulation & Benchmark Workload

The CellIFT evaluation tests macrocell taint precision (no overtainting, carry propagation, constant masking, and tainted-pointer addressing) on instrumented RISC-V cores:

| Test ID | Test / Mechanism Name | Upstream Provenance | Scope & Expected Behavior |
|---|---|---|---|
| **T1** | Zero False Taint (Untainted Store) | [`comsec-group/cellift-yosys`](https://github.com/comsec-group/cellift-yosys) (`cellift` pass) | Untainted constant `sw x1=0x5A` to `0x00010000` produces `data_wdata_o = 0x5a` and `data_wdata_o_t0 = 0x0` (zero spurious taint). |
| **T2** | Bit-Accurate Carry Taint (`addi +1`) | [`comsec-group/cellift-yosys`](https://github.com/comsec-group/cellift-yosys) (`cellift_add.cc`) | Loading tainted `0x1234` (`data_rdata_i_t0 = 0xff`) and executing `addi x3, x3, 1` (`0x1235`) propagates carry taint into bit 8 (`data_wdata_o_t0 = 0x1ff`). |
| **T3** | Bit-Level Masking Sanitization (`andi x4, x3, 0`) | [`comsec-group/cellift-yosys`](https://github.com/comsec-group/cellift-yosys) (`cellift_and.cc`) | Masking tainted `x3` with untainted constant `0` sanitizes all 32 taint bits (`val = 0x0`, `data_wdata_o_t0 = 0x0`). |
| **T4** | Data-Dependent Tainted Pointer (`addr_t0` vs `wdata_t0`) | [`comsec-group/cellift-yosys`](https://github.com/comsec-group/cellift-yosys) (`cellift` RF/LSU) | Computing `x5 = x2 + (x3 & 0xc)` and storing untainted `x1=0x5A` to `12(x5)` (`0x00010010`) taints the address bus (`data_addr_o_t0 = 0x1c`) while keeping `data_wdata_o_t0 = 0x0`. |
| **T5** | Full SoC Information-Flow Benchmarks (Ibex/CVA6) | `cellift-meta` / Cascade / Fuzzing harnesses | Multi-core SoC IFT fuzzing and full C-ELF benchmarks (outside core-only `ibex_top` parity). |

---

## 3. Our Experimental Setup

| Attribute | Our Simulation & Synthesis Setup (`BZU_Account`) |
|---|---|
| **HDL Simulators** | **Our Synopsys VCS** `T-2022.06-SP2` (`-full64 -sverilog`) and **Our Verilator** `5.055 devel` (`--binary --timing`) |
| **Testbench** | Our identical bare-metal SystemVerilog testbench [`tb_cellift.sv`](tb_cellift.sv) driving `ibex_cellift.v` (`data_rdata_i_t0` taint injection, `data_wdata_o_t0` & `data_addr_o_t0` monitors) |
| **RTL Synthesis & Timing** | **CellIFT-Yosys** `0.48+77` (`cellift -imprecise-shl-sshl`, `8.08 s`), **Yosys** `0.71+211`, and **Synopsys Design Compiler** `O-2018.06-SP5-3` |
| **Target Technology / PDK** | **SAED 14 nm RVT** (`saed14rvt_base_tt0p8v25c.db`, `0.8 V`, `25 C`, `ND2_1` = `0.3108 um^2`) @ **100 MHz** (`10.0 ns`, matching Section 7.4 clock) |
| **Baseline Reference** | Uninstrumented `ibex_plain.v` (`ibex_top`) synthesized under the identical SAED 14 nm RVT @ 100 MHz constraints |

---

## 4. Detailed Simulation Breakdown (VCS & Verilator vs. Authors)

Both **Our Synopsys VCS** and **Our Verilator** executed [`tb_cellift.sv`](tb_cellift.sv) (`225 ns` sim time) against `ibex_cellift.v`:

| Test ID | Benchmark / Scenario | Expected Author Behavior | Observed Result (**Our Synopsys VCS**) | Observed Result (**Our Verilator**) | Verdict | 100% Match (Authors vs. Our VCS/Verilator)? / Issues |
|---|---|---|---|---|---|---|
| **T1** | [Zero False Taint (`sw 0x5A`)](tb_cellift.sv#L283-L285) | Untainted `sw 0x5A` writes `0x0000005a` with `wdata_t0 = 0x0` | `saw=1`, `val=0x0000005a`, `wdata_t0=0x00000000` (`0` errors; `0.300 s` CPU, `225,000 ps`) | `saw=1`, `val=0x0000005a`, `wdata_t0=0x00000000` (`0` errors; `36.247 s` bld, `0.001 s` sim, `225 ns`) | **PASS** | **Yes (100% match).** Zero false taint on untainted store in both simulators. |
| **T2** | [Carry Taint (`0x1234` + `1`, `t0=0xFF`)](tb_cellift.sv#L287-L289) | `addi +1` propagates carry into bit 8 (`val=0x1235`, `wdata_t0=0x1ff`) | `saw=1`, `val=0x00001235`, `wdata_t0=0x000001ff` (`0` errors) | `saw=1`, `val=0x00001235`, `wdata_t0=0x000001ff` (`0` errors) | **PASS** | **Yes (100% match).** Bit-accurate carry taint propagation confirmed. |
| **T3** | [Constant Sanitization (`andi x4,x3,0`)](tb_cellift.sv#L291-L293) | Bitwise `AND` with `0` clears all taint (`val=0`, `wdata_t0=0`) | `saw=1`, `val=0x00000000`, `wdata_t0=0x00000000` (`0` errors) | `saw=1`, `val=0x00000000`, `wdata_t0=0x00000000` (`0` errors) | **PASS** | **Yes (100% match).** Zero overtainting on constant-zero bitmasking. |
| **T4** | [Tainted Pointer Store (`addr_t0` vs `wdata_t0`)](tb_cellift.sv#L295-L297) | Tainted address `0x00010010` yields `addr_t0 != 0` and `wdata_t0 = 0` | `saw=1`, `val=0x0000005a`, `wdata_t0=0x0`, `addr_t0=0x0000001c` | `saw=1`, `val=0x0000005a`, `wdata_t0=0x0`, `addr_t0=0x0000001c` | **PASS** | **Yes (100% match).** Independent address taint (`0x1c`) vs. clean data (`0x0`) confirmed. |
| **T5** | Full SoC IFT Fuzzing (`cellift-meta`) | End-to-end SoC fuzzing & C ELF benchmarks | **N/A** (Core-level `ibex_top` parity) | **N/A** (Core-level `ibex_top` parity) | **N/A** | **No (SoC scope gap).** Full SoC fuzzing harness (`cellift-meta`) is outside core-level `ibex_top` parity. |

---

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

### 5.1 Yosys Generic RTL Synthesis (`ibex_cellift.v` vs. `ibex_plain.v`)
- **CellIFT `ibex_top`:** `83,710` cells (`3,902` FFs, `6,304` MUXes) — `8.08 s` instrumentation pass
- **Baseline `ibex_top`:** `17,470` cells (`1,962` FFs, `2,749` MUXes) $\rightarrow$ **`4.79x`** Yosys cells / **`1.99x`** FFs

### 5.2 ASIC Physical Synthesis (`Design Compiler O-2018.06-SP5-3`, SAED 14 nm RVT @ 100 MHz / 10.0 ns)

| Configuration | SAED 14 nm Area (um^2) | SAED 14 nm kGE (`Area / ND2_1`) | Seq Cells | Total Cells | WNS (`ns`) | Dynamic / Leakage Power |
|---|---:|---:|---:|---:|---:|---|
| **Baseline `ibex_top`** | `5,302.29` | `17.06 kGE` | `1,966` | `13,204` | `0.00 ns` | `61.82 mW` / `1.32 uW` |
| **CellIFT `ibex_top`** | `16,902.72` | `54.38 kGE` | `3,898` | `48,059` | `0.00 ns` | `64.35 mW` / `4.96 uW` |
| **1-to-1 IFT Overhead** | **`+11,600.43`** | **`+37.32 kGE` (`3.19x`)** | **`+1,932` (`1.98x`)** | **`+34,855` (`3.64x`)** | `0.00 ns` | `+2.53 mW` / `+3.64 uW` |

> **Synthesis Fairness Assessment:** Target frequency (**100 MHz** / `10.0 ns`) and baseline comparison (`ibex_cellift.v` vs. `ibex_plain.v`) match the authors' setup. **The One Non-Identical Factor:** ASIC standard-cell library — **SAED 14 nm RVT** (ours, **3.19x** area overhead at **54.38 kGE**, `0.00 ns` WNS) vs. the authors' reported `~3x–5x` FPGA/ASIC scaling range (vs. GLIFT's `72x`).

---

## 6. Issues We Faced

1. **Two-Step Yosys Lowering + Instrumentation:** Upstream Ibex uses SV-2012 packages not natively supported by `cellift-yosys` (`0.48+77`); `yosys/run_yosys.sh` first lowers `ibex_top` via `yosys -m slang` into `ibex_plain.v` before running the `cellift` instrumentation pass to emit `ibex_cellift.v` for VCS, Verilator, and Design Compiler.
2. **Large Combinational Netlist Build Time in Verilator:** Because `ibex_cellift.v` expands to `83,710` Yosys cells (`8.85 MB` Verilog), Verilator C++ compilation (`g++ -O3`) takes `36.247 s` (vs. `5.995 s` VCS compile), though runtime execution is `0.001 s`.

---

## 7. Exact Scripts Used

- **Shared SystemVerilog Testbench:** [`tb_cellift.sv`](tb_cellift.sv)
- **Synopsys VCS:** [`vcs/run_vcs.sh`](vcs/run_vcs.sh) (`vcs -full64 -sverilog -timescale=1ns/1ps -top tb_cellift`)
- **Verilator (`5.055 devel`):** [`verilator/run_verilator.sh`](verilator/run_verilator.sh) (`verilator --binary -j 4 --no-assert --timing --top-module tb_cellift`)
- **Yosys + `cellift-yosys`:** [`yosys/run_yosys.sh`](yosys/run_yosys.sh)
- **Design Compiler (`O-2018.06-SP5-3`):** [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh) (`10.0 ns` / `100 MHz`, `compile_ultra`)
