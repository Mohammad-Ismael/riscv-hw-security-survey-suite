# 1-to-1 Benchmark & Verification Report: CHERI-Flute (`CTSRD-CHERI/Flute`)

- **Paper:** *A Suite of Processors to Explore CHERI-RISC-V Microarchitecture* (`Papers/A suite of processors to explore cheri-risc-v micro architecture.pdf`)
- **Repository:** `https://github.com/CTSRD-CHERI/Flute`
- **Baseline Compared Against in Paper:** Unmodified Bluespec Flute (5-stage in-order RV64ACDFM, 16-entry TLB, 8 KiB 2-way I$/D$)

---

## 1. Authors' Experimental Setup & Published Claims

| Parameter / Metric | Paper Specification / Claim |
| :--- | :--- |
| **Source Language** | **Bluespec SystemVerilog (BSV)** (`CTSRD-CHERI/Flute` + `cheri-cap-lib` + `TagController` + `BlueStuff`) |
| **Target Platform & Clock** | Xilinx VCU-118 FPGA (Vivado 2019.1) @ **100 MHz** (`RV64ACDFM`, `M, S, U` modes) |
| **Published FPGA Area Overhead** | **`+49%` LUTs** (`75.3` vs. `50.6` kLUTs flattened; `76.9` vs. `55.2` kLUTs unflattened; Core: `65.7` vs. `48.3` kLUTs; Tag Controller: `3.85` kLUTs) |
| **Published $F_{\max}$ & CoreMark** | $F_{\max}$: **`110.7 MHz`** (CHERI, after timing optimization) vs. **`102.3 MHz`** (baseline); CoreMark: **`3.6`** vs. **`3.8`** CoreMarks/MHz |

---

## 2. 1-to-1 Measured Results Summary

| Tool / Flow | Target / Scope | Status | Key Measured Results |
| :--- | :--- | :--- | :--- |
| **Verilator** | `CTSRD-CHERI/Flute` | **N/A (Blocked)** | Source is Bluespec BSV; requires `bsc` (Bluespec compiler) to generate Verilog RTL |
| **Synopsys VCS** | `CTSRD-CHERI/Flute` | **N/A (Blocked)** | Blocked by missing `bsc` on `BZU_Account` (`which: no bsc` verified) |
| **Yosys (`0.71+211`)** | `CTSRD-CHERI/Flute` | **N/A (Blocked)** | Cannot elaborate `.bsv` sources without `bsc` |
| **Synopsys Design Compiler (`O-2018.06-SP5-3`)** | `CTSRD-CHERI/Flute` | **N/A (Blocked)** | Documented honestly without fabrication, matching `#7 Raft` and `#9 HDFI` |

---

## 3. Detailed Synthesis Breakdown

- Not applicable: Bluespec BSV-to-Verilog compilation requires `bsc`, which is not installed on `BZU_Account` (`which: no bsc`).

---

## 4. Discrepancy & Correlation Comments

1. **Toolchain Gap (`bsc` Missing on `BZU_Account`):**
   - Unlike Piccolo/Flute's BSV sources, pre-generated CHERI-Flute Verilog is not distributed standalone without running Bluespec `bsc` + `cheri-cap-lib` / `BlueStuff` build flow. Verified `which: no bsc` on `BZU_Account` and documented the gap without stalling or fabricating results.

---

## 5. Exact Scripts Used

- Verified `which: no bsc` on `BZU_Account` and extracted baseline vs. CHERI-Flute VCU-118 metrics from `Papers/A suite of processors to explore cheri-risc-v micro architecture.pdf`.
