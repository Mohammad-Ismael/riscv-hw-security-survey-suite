# HDFI (Hardware-Assisted Data-Flow Isolation) — 1-to-1 Hardware Benchmark & Gap Report

**Paper:** *HDFI: Hardware-Assisted Data-Flow Isolation* (IEEE S&P 2016 — `Papers/HDFI Hardware-assisted data-flow isolation.pdf`)  
**Repository:** `https://github.com/sslab-gatech/hdfi` (`repositories/hdfi/`)

---

## 1. Repository & Toolchain Verification
- **Source Language:** Chisel / Scala (`chip/src/main/scala/DFITaggerTop.scala`, `DFITagXactTracker.scala`, `Configs.scala`, `RocketChip.scala`), modifying Berkeley Rocket Chip (RV64, 16 KB L1I/L1D, TileLink `Acquire`/`Grant` channels).
- **Pre-generated Verilog Check:** `chip/fpga-zynq/zybo/src/verilog/Top.DefaultFPGASmallConfig.v` is a stock upstream Rocket FPGA snapshot (`io_mem_req_cmd_bits_tag`) and does **not** contain `DFITagger`.
- **Toolchain Gap on `BZU_Account`:** Elaborating Chisel/Scala to synthesizable Verilog requires `sbt` + JDK (`javac`), neither of which is installed (`which: no sbt`, `which: no javac`).
- **Status:** **N/A (Blocked by missing Chisel/Scala `sbt` + `javac` toolchain)** — documented without fabrication, matching the same policy as `#7 Raft`.

---

## 2. Published Paper Metrics (Baseline: Unmodified Rocket RV64 @ 50 MHz on Xilinx Zynq ZC706)
- **Hardware Changes (Table II):** 395 modified + 1,803 added = **2,198 Scala LoC** (1-bit tag per 64-bit word, `sdset1` / `ldchk0` / `ldchk1` / `mvwtag` ISA extensions, `DFITagger` + 1 KB Tag Cache + 1 KB Meta Tag Table Cache + TVBs).
- **Performance Overhead (Table V, SPEC CINT 2000, `TVB+MTT`):** **< 2%** (`-0.11%` to `+1.87%`).
- **Memory Overhead:** **1.56%** (1 tag bit per 64-bit word; 8 MB tag table + 128 KB MTT reserved out of 512 MB RAM).
