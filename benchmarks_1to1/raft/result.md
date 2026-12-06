# 1-to-1 Benchmark & Verification Report: Raft (`Compass-All/Raft`)

- **Paper:** *Raft: Hardware-assisted Dynamic Information Flow Tracking for Runtime Protection on RISC-V* (`Raft_Paper.pdf`, RAID '23)
- **Repository:** `repositories/Raft` (`rocket-chip/varanus/*.scala`, `rocket-chip/rocket-chip.patch`, `bitstreams/`)
- **Baseline Compared Against in Paper:** Unmodified RISC-V Rocket Core (`RV64`) + peripherals on Xilinx KC705

---

## 1. Authors' Experimental Setup & Published Claims

| Parameter / Metric | Paper Specification / Claim |
| :--- | :--- |
| **Core Configuration (Section 5 & 7.1)** | 64-bit RISC-V Rocket Core (16 KiB 4-way L1 I$/D$, 32-entry ITLB/DTLB) + **Raft** RoCC DIFT coprocessor (built on PHMon/Varanus: Trace Unit, Filter Unit, Control Unit, Interrupt Manager, 9 Match Units, 32×64-bit SRF, `1 KiB` TSF Base-FP, `9 KiB` TSF Base-GP, `1024`-entry Instruction Queue) |
| **Target Platform & Frequency** | Xilinx Kintex-7 FPGA KC705 @ **60 MHz** (Linux v5.4, Vivado 2018.3) |
| **Published Hardware Overhead (Section 7.5, Table 6)** | Whole System: Without Raft `58,442` Slice LUTs, `29,445` Slice Registers, `3.46 W` $\rightarrow$ With Raft `78,355` Slice LUTs (**+34.07%**), `56,879` Slice Registers (**+93.17%**), `3.54 W` (**+2.31%**) |
| **Published Performance (Section 7.2–7.4)** | Filter Unit reduces tracked instructions by `10.13%–31.27%`; `< 0.1%` overhead on NBench/CoreMark (`1,713.60` vs. `1,398.38` for shadow memory); **`0.13%`** avg overhead on SPEC CINT 2006 |

---

## 2. 1-to-1 Tool & Toolchain Status (Blocked — No Pre-Generated RTL)

| Tool / Flow | Status | Findings / Gap |
| :--- | :---: | :--- |
| **Verilator / VCS / Yosys / Design Compiler** | **N/A (Chisel/Scala)** | `Compass-All/Raft` does **not** ship generated Verilog/SystemVerilog (`.v`/`.sv`). It contains only 9 Chisel Scala files (`rocket-chip/varanus/*.scala`: `Varanus.scala`, `Komodo.scala`, `KomodoMatchUnit.scala`, `ConfigUnit.scala`, `ControlUnit.scala`, `ALU.scala`, `BitALU.scala`, `Configs.scala`, `GTimer.scala`) and `rocket-chip/rocket-chip.patch` targeting `ucb-bar/rocket-chip@1bd43fe1f`. On `BZU_Account`, `which sbt` and `which javac` are absent (only Verdi's OpenJDK 1.8 JRE is present), so Chisel $\rightarrow$ Verilog elaboration cannot run without installing a full JDK + `sbt` + `rocket-chip@1bd43fe1f`. |

---

## 3. Summary

- **Repository Verified:** Cloned `Compass-All/Raft` and verified the presence of the 9 Varanus/PHMon-based Chisel coprocessor sources (`rocket-chip/varanus/*.scala`) and `rocket-chip/rocket-chip.patch`.
- **Gap Documented:** No `.v`/`.sv` RTL is provided and neither `sbt` nor `javac` is installed on `BZU_Account` to elaborate `rocket-chip` Chisel sources into Verilog for Verilator/VCS/Yosys/Design Compiler.
