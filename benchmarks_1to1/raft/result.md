# Raft (#17) - partial reproduction

## Linux reproduction

Start with the [Linux guide](LINUX.md), [launcher](reproduce.sh), [checker](verify.py) and [fresh observations](linux-observations.txt). The clean build matched the archived RTL digest, both simulation counts and the Yosys cell mix, including 32 flip-flops. Scala emitted deprecation and feature warnings. Neither Verilator build logged a warning. Both Yosys checks reported zero problems.

## Published overheads

[Wang et al.](https://doi.org/10.1145/3607199.3607246) report below 0.1% runtime overhead on NBench and CoreMark and 0.13% mean overhead on SPEC CINT 2006 (Figure 6). We did not rerun those workloads. Table 6 compares the whole FPGA system with a Rocket core and peripherals.

| FPGA metric | Without Raft | With Raft | Increase |
|---|---:|---:|---:|
| Slice LUTs | 58,442 | 78,355 | 34.07% |
| Slice registers | 29,445 | 56,879 | 93.17% |
| Power | 3.46 W | 3.54 W | 2.31% |

The paper's prose gives 34.04% for LUTs. The raw counts yield 34.07%, matching Table 6. The authors assume trusted hardware and a single program on one core (Section 4). They exclude implicit flows (p. 13). The 64-bit shadow entries on p. 7 include a taint flag, a data/address flag and location information. Our test covers only the one-bit update in the released source. The archived ASIC estimates below cover only the extracted logic and wrapper.

## Scope

[Paper](https://compass.sustech.edu.cn/paper/raft-raid23.pdf), especially PDF pp. 6-7, and [source](https://github.com/Compass-All/Raft/blob/41b367f6b096e98bfcdcaab19b1f4c43b23c29ff/rocket-chip/varanus/Komodo.scala#L309-L312). The released LLVM patch registers RISCVInputTaint and the pass source emits custom instructions. We inspected these files but did not run the patched compiler or an instrumented program.

[Generation](generate.sh) extracts the 32 one-bit shadow registers and the active assignment in Komodo.scala lines 47 and 310. VecInit replaces the legacy Vec sequence constructor. The wrapper substitutes direct request inputs and adds test-only seeding and full-state observation. It excludes instruction matching, other register writers, heap tags, tag memory, sink checks and processor integration. The synthesis numbers include the wrapper. ShadowSlice is a local test module, not an upstream standalone unit.

[Directed simulation](tb.sv) covered all 32 destinations, four combinations of two source bits and two function values (9 copies source one, 7 selects OR). The test compares all 32 bits after each edge, including reset and idle cycles. It does not test every source register pairing.

## Extended Verilator 5.055 verification

The [VCS summary](vcs/SUMMARY.md), [Verilator archive](verilator/sim.log) and [Verilator rerun](verilator/recheck.log) show 256 original updates each. After generation, run [bash verilator/run_extended.sh](verilator/run_extended.sh) separately for the [extended test](tb_extended.sv).

[All 258,109 extended updates passed](verilator/extended.log). For each of 32 destinations and two operations, the test checks 992 ordered distinct source pairs with four tag assignments each and 32 equal-source pairs with two assignments each. This gives 258,048 updates. The reference model reads the pre-edge tags even when the destination is a source. A further 30 dependent updates propagate a set bit, then 31 copies clear the affected bits. The test compares the complete 32-bit state after every edge, including seeding, idle and reset. These counts describe wrapper operations, not retired instructions or verified sink decisions.

## Archived synthesis

Generated dut.v SHA-256 8880dc5b5005e1008274e0fcdbffda8fb396be5b1fd2d5e7cb68dcf752dae553.

- [Yosys](yosys/yosys.log) reported 303 generic cells.
- [DC area](design_compiler/area_hier.rpt) 323 cells, 106.826399 um^2 / 310.8 = 0.344 kGE.
- [Worst reported slack](design_compiler/timing.rpt) +7.09 ns.
- [Estimated power](design_compiler/power.rpt) 15.3089 uW dynamic, 34.1034 nW leakage, 0.015343 mW total.

## Historical four-tool workflow

Set JDK17 to a JDK 17 directory or use the existing local JDK under dasics/build. Run bash generate.sh then bash run.sh from this directory. The generator uses Mill 0.11.7, Scala 2.12.17 and Chisel 3.4.4 with a pinned source check. Check all four exit codes in the run output and both simulator PASS lines.

VCS T-2022.06-SP2, Verilator 5.055, Yosys 0.71+211 and Design Compiler O-2018.06-SP5-3. SAED 14 nm RVT TT 0.8 V 25 C, 10 ns clock with 1 ns input and output delays. DC reported library sequential mapping warnings (OPT-1201). Power estimates use default activity with unannotated inputs and sequential outputs (PWR-414/415). No whole-system cost, application overhead, or security guarantee can be inferred from this component test.
