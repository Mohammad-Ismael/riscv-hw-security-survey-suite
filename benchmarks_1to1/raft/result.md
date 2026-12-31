# Raft (#17) - extracted logic test

[Paper](https://compass.sustech.edu.cn/paper/raft-raid23.pdf), especially p. 6, and [source](https://github.com/Compass-All/Raft/blob/41b367f6b096e98bfcdcaab19b1f4c43b23c29ff/rocket-chip/varanus/Komodo.scala#L309-L312). The released LLVM patch registers RISCVInputTaint and the pass source emits custom instructions. We inspected these files but did not run the patched compiler or an instrumented program.

[Generation](generate.sh) extracts the 32 one-bit shadow registers and the active assignment in Komodo.scala lines 47 and 310. VecInit replaces the legacy Vec sequence constructor. The wrapper substitutes direct request inputs and adds test-only seeding and full-state observation. It excludes instruction matching, other register writers, heap tags, tag memory, sink checks and processor integration. The synthesis numbers include the wrapper. ShadowSlice is a local test module, not an upstream standalone unit.

[Directed simulation](tb.sv) covered all 32 destinations, four combinations of two source bits and two function values (9 copies source one, 7 selects OR). The test compares all 32 bits after each edge, including reset and idle cycles. It does not test every source register pairing.

Generated dut.v SHA-256 8880dc5b5005e1008274e0fcdbffda8fb396be5b1fd2d5e7cb68dcf752dae553.

- VCS and Verilator each passed the same 256 updates.
- Yosys reported 303 generic cells.
- [DC area](design_compiler/area_hier.rpt) 323 cells, 106.826399 um^2 / 310.8 = 0.344 kGE.
- [Worst reported slack](design_compiler/timing.rpt) +7.09 ns.
- [Estimated power](design_compiler/power.rpt) 15.3089 uW dynamic, 34.1034 nW leakage.

## Reproduction on BZU

Set JDK17 to a JDK 17 directory or use the existing local JDK under dasics/build. Run bash generate.sh then bash run.sh from this directory. The generator uses Mill 0.11.7, Scala 2.12.17 and Chisel 3.4.4 with a pinned source check. Check all four exit codes in the run output and both simulator PASS lines.

VCS T-2022.06-SP2, Verilator 5.055, Yosys 0.71+211 and Design Compiler O-2018.06-SP5-3. SAED 14 nm RVT TT 0.8 V 25 C, 10 ns clock with 1 ns input and output delays. DC reported library sequential mapping warnings (OPT-1201). Power estimates use default activity with unannotated inputs and sequential outputs (PWR-414/415). No whole-system cost, application overhead, or security guarantee can be inferred from this component test.
