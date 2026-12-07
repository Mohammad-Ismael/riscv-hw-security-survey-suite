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

## 2. 1-to-1 Measured Results Summary

| Tool / Flow | Target / Scope | Status | Key Measured Results |
| :--- | :--- | :---: | :--- |
| **Verilator** | `Compass-All/Raft` | **N/A (Blocked)** | Source is Chisel/Scala (`rocket-chip/varanus/*.scala` + `rocket-chip.patch`); no pre-generated `.v`/`.sv` RTL in repo |
| **Synopsys VCS** | `Compass-All/Raft` | **N/A (Blocked)** | Blocked by missing Chisel/Scala elaboration toolchain (`which: no sbt`, `which: no javac` on `BZU_Account`) |
| **Yosys (`0.71+211`)** | `Compass-All/Raft` | **N/A (Blocked)** | Cannot elaborate `.scala` without `sbt` + JDK (`rocket-chip@1bd43fe1f`) |
| **Synopsys Design Compiler (`O-2018.06-SP5-3`)** | `Compass-All/Raft` | **N/A (Blocked)** | Documented honestly without fabrication; excluded from the 4-tool SV/V/VHDL parity table |

---

## 3. Detailed Synthesis Breakdown

- Not applicable: `Compass-All/Raft` ships only 9 Chisel Scala source files (`Varanus.scala`, `Komodo.scala`, `KomodoMatchUnit.scala`, `ConfigUnit.scala`, `ControlUnit.scala`, `ALU.scala`, `BitALU.scala`, `Configs.scala`, `GTimer.scala`) plus `rocket-chip.patch` and prebuilt `.bit` bitstreams, without pre-generated Verilog RTL. Elaborating `rocket-chip@1bd43fe1f` requires `sbt` and `javac`, which are absent on `BZU_Account`.

---

## 4. Discrepancy & Correlation Comments

1. **Non-(System)Verilog/VHDL Source Format:**
   - Unlike the primary RTL architectures, `Compass-All/Raft` requires a full Scala/`sbt`/JDK8 Chisel build environment (`ucb-bar/rocket-chip@1bd43fe1f`) to emit Verilog before Verilator, VCS, Yosys, or Design Compiler can ingest it.
2. **Toolchain Verification on `BZU_Account`:**
   - Verified `which sbt` and `which javac` return not-found on `BZU_Account` (only Verdi's bundled JRE is present); per project rules, no RTL results are fabricated.

---

## 5. Exact Scripts Used

- Repository cloned and verified on `BZU_Account` (`ls rocket-chip/varanus/*.scala`, `which: no sbt`, `which: no javac`), and published FPGA/SPEC06 metrics extracted directly from `Papers/Raft_Paper.pdf`.
