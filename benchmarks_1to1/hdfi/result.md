# 1-to-1 Benchmark & Verification Report: HDFI (`sslab-gatech/hdfi`)

- **Paper:** *HDFI: Hardware-Assisted Data-Flow Isolation* (IEEE S&P 2016 — `Papers/HDFI Hardware-assisted data-flow isolation.pdf`)
- **Repository:** `repositories/hdfi/` (`https://github.com/sslab-gatech/hdfi`)
- **Baseline Compared Against in Paper:** Unmodified Rocket (RV64) @ 50 MHz on Xilinx Zynq ZC706

---

## 1. Authors' Experimental Setup & Published Claims

| Parameter / Metric | Paper Specification / Claim |
| :--- | :--- |
| **Source Implementation** | Chisel / Scala (`chip/src/main/scala/DFITaggerTop.scala`, `DFITagXactTracker.scala`, `Configs.scala`, `RocketChip.scala`) modifying Berkeley Rocket Chip (RV64, 16 KB L1I/L1D, TileLink `Acquire`/`Grant`) |
| **Target Platform** | Xilinx Zynq ZC706 FPGA @ 50 MHz |
| **Published Hardware Changes (Table II)** | 395 modified + 1,803 added = **2,198 Scala LoC** (1-bit tag per 64-bit word, `sdset1`/`ldchk0`/`ldchk1`/`mvwtag` ISA extensions, `DFITagger`, 1 KB Tag Cache, 1 KB Meta Tag Table Cache, TVBs) |
| **Published Performance Overhead (Table V)** | **`< 2%`** on SPEC CINT 2000 (`-0.11%` to `+1.87%` with `TVB+MTT`) |
| **Published Memory Overhead** | **`1.56%`** (1 tag bit per 64-bit word; 8 MB tag table + 128 KB MTT out of 512 MB RAM) |

---

## 2. 1-to-1 Measured Results Summary

| Tool / Flow | Target / Scope | Status | Key Measured Results |
| :--- | :--- | :--- | :--- |
| **Verilator** | `sslab-gatech/hdfi` | **N/A (Blocked)** | Source is Chisel/Scala; no pre-generated HDFI Verilog in repo (`Top.DefaultFPGASmallConfig.v` is stock Rocket without `DFITagger`) |
| **Synopsys VCS** | `sslab-gatech/hdfi` | **N/A (Blocked)** | Blocked by missing Chisel/Scala elaboration toolchain (`which: no sbt`, `which: no javac` on `BZU_Account`) |
| **Yosys (`0.71+211`)** | `sslab-gatech/hdfi` | **N/A (Blocked)** | Cannot elaborate `.scala` without `sbt` + JDK |
| **Synopsys Design Compiler (`O-2018.06-SP5-3`)** | `sslab-gatech/hdfi` | **N/A (Blocked)** | Documented honestly without fabrication, matching `#7 Raft` |

---

## 3. Detailed Synthesis Breakdown

- Not applicable: Chisel-to-Verilog generation requires `sbt` and `javac`, which are absent on `BZU_Account`.

---

## 4. Discrepancy & Correlation Comments

1. **Pre-Generated Verilog Inspection:**
   - Verified on `BZU_Account` that `chip/fpga-zynq/zybo/src/verilog/Top.DefaultFPGASmallConfig.v` is a stock upstream Rocket snapshot and does not contain HDFI's `DFITagger` logic.
2. **Toolchain Gap:**
   - `which sbt` and `which javac` both return not-found on `BZU_Account`; per project rules, this toolchain gap is documented without fabricating RTL results.

---

## 5. Exact Scripts Used

- Repository cloned and verified directly on `BZU_Account` (`which: no sbt`, `which: no javac`, `grep DFITagger Top.DefaultFPGASmallConfig.v` -> no match).
