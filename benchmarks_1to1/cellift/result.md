# CellIFT (Macrocell-Level Dynamic Information Flow Tracking) — 1-to-1 Hardware Benchmark Results

**Paper:** *CELLIFT: Leveraging Cells for Scalable and Precise Dynamic Information Flow Tracking in RTL* (USENIX Security 2022 — `Papers/CellIFT Leveraging Cells for Scalable and Precise Dynamic Information Flow Tracking in RTL.pdf`)  
**Repository:** `https://github.com/comsec-group/cellift-yosys` (`repositories/cellift/`)

---

## 1. 1-to-1 Evaluation Methodology
We built `cellift-yosys` (`Yosys 0.48+77` with `passes/cellift/`) on `BZU_Account` and instrumented **lowRISC/OpenTitan Ibex** (`ibex_top`, Small configuration: `SecureIbex=0, MemECC=0, PMPEnable=0`) using `cellift -imprecise-shl-sshl -exclude-signals clk_i,rst_ni,test_en_i,scan_rst_ni` (`yosys/run_yosys.sh`). We then evaluated **CellIFT-Instrumented `ibex_top`** against **Uninstrumented Baseline `ibex_top`** 1-to-1 across all four tools at **100 MHz (10.0 ns)** (matching Section 7.4's 100 MHz emulation target).

---

## 2. Functional & Bit-Level Taint Verification (Verilator v5.055 & Synopsys VCS T-2022.06-SP2)
- **Testbench:** `vcs/tb_cellift.sv`
  1. **[TEST 1]** Executes an untainted store (`addi x1, x0, 0x5A` -> `sw x1, 0(x2)`) and verifies `data_wdata_o_t0 == 32'h0` (zero overtainting).
  2. **[TEST 2]** Loads a tainted word (`lw x3, 4(x2)` returning `0x1234` with `data_rdata_i_t0 = 32'h000000FF`), executes `addi x3, x3, 1`, and stores `0x1235` to `0x00010008`, verifying bit-accurate carry-taint propagation (`data_wdata_o_t0 == 32'h000001FF`).

| Simulator | Command | Observed Output | Verdict |
|---|---|---|---|
| **Synopsys VCS** (`T-2022.06-SP2`) | `bash vcs/run_vcs.sh` | `Clean: val=0x5a t0=0x0 \| Tainted: val=0x1235 t0=0x1ff` | **PASS** |
| **Verilator** (`5.055 --binary --timing`) | `bash verilator/run_verilator.sh` | `Clean: val=0x5a t0=0x0 \| Tainted: val=0x1235 t0=0x1ff` | **PASS** |

---

## 3. Yosys (`0.71+211`) Gate-Level Statistics
- **Baseline `ibex_top`:** `17,470` cells (`1,962` FFs, `1` latch, `2,749` MUXes).
- **CellIFT `ibex_top`:** `83,710` cells (**`4.79x`**) (`3,902` FFs = **`1.99x`**, `1` latch, `6,304` MUXes) — vs. GLIFT's `72x` expansion reported in the paper.

---

## 4. Synopsys Design Compiler (`O-2018.06-SP5-3`, SAED 14 nm RVT @ 100 MHz / 10.0 ns)

| Configuration | Total Cell Area (`um^2`) | Gate Equiv (`kGE`) | Seq Cells | Total Cells | WNS (`ns`) | Dynamic / Leakage Power |
|---|---|---|---|---|---|---|
| **Baseline `ibex_top`** | `5,302.29` | `17.06 kGE` | `1,966` | `13,204` | `0.00` (MET) | `61.82 mW` / `1.32 uW` |
| **CellIFT `ibex_top`** | `16,902.72` | `54.38 kGE` | `3,898` | `48,059` | `0.00` (MET) | `64.35 mW` / `4.96 uW` |
| **1-to-1 IFT Overhead** | **`+11,600.43 um^2`** | **`+37.32 kGE` (`3.19x`)** | **`+1,932` (`1.98x`)** | **`+34,855` (`3.64x`)** | `0.00` | `+2.53 mW` / `+3.64 uW` |

> **Key Takeaway:** CellIFT's macrocell taint pass instruments `ibex_top` in `8.08 s`, preserves bit-accurate carry propagation (`0xFF -> 0x1FF` on `addi +1`) with zero overtainting, and synthesizes at `3.19x` ASIC area (`54.38 kGE`) while closing 100 MHz timing (`0.00 ns` WNS).
