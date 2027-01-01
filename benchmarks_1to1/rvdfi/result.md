# RVDFI (#16) - partial reproduction

**Two extended Verilator comparisons failed.** Both concern store invalidation of the newest entry. This test measures the pruning signal only.

## Linux reproduction

Use the [Linux walkthrough](LINUX.md), [launcher](reproduce.sh), [archive checker](verify.py) and [fresh observations](linux-observations.txt). The clean build matched the RTL digest and reproduced both failures exactly at comparisons 22,624 and 22,750. The extended run exited 1. Both Yosys checks reported zero problems and the primitive counts matched, including 5,120 flip-flops for 64 pairs of 16-bit IDs and 64-bit addresses. Scala generation emitted deprecation and feature warnings. Neither Verilator build reported a warning.

## Published evaluation

[Table 2 of the paper](https://doi.org/10.1109/TC.2021.3133701) (PDF p. 11, column 9) reports 17.8% average performance overhead and a 3.9% minimum on 456.hmmer across the evaluated SPEC CPU2006 workloads. The complete configuration includes three 8 KiB dedicated caches. Page 12 reports complete DFI memory overhead of 50% for four-byte alignment and 25% for eight-byte alignment. Section 2.3 assumes trusted hardware and considers software memory corruption. We did not run these workloads or measure system overhead.

## Component scope

[Paper](https://doi.org/10.1109/TC.2021.3133701), pp. 5-8, and [source](https://github.com/flwave/RVDFI/blob/e09324d074b288428a4d150b937f7d0b73d7d08e/rocket-chip/src/main/scala/tile/LazyRoCC.scala#L211-L254). The paper uses LLVM IR and static value-flow analysis to identify allowed definitions. The release describes LLVM 6 for SVF, 7 for instrumentation and 11 for binary generation. We inspected programs/instru.py and the hardware source. We did not compile an application or reproduce the complete DFI enforcement path.

[Generation](generate.sh) extracts DFILdOptBuf, removes the unused implicit Parameters argument and supplies the Chisel import. The parent selects 64 entries. We used a 64-bit address and a 16-bit instruction ID. The buffer flags repeated ID/address pairs for pruning. This signal alone does not determine whether a load is authorized.

[Directed simulation](tb.sv) checked 64 initial misses, 192 pair and mismatch probes, and six further comparisons covering replacement, retention, invalidation and reset. The scope excludes the RoCC interface, policy tables, compiler correctness and processor response.

## Extended Verilator 5.055 verification

The [VCS summary](vcs/SUMMARY.md), [archived Verilator](verilator/sim.log) and [fresh Verilator](verilator/recheck.log) runs passed the original 262 comparisons. The original invalidation probe targets an older entry.

After generation, run [bash verilator/run_extended.sh](verilator/run_extended.sh) separately. The [extended test](tb_extended.sv) expects a matching store to invalidate all matching pairs, following Section 5.3 and Figure 11. Each comparison samples the redundancy output. The [transcript](verilator/extended.log) ends with a failing assertion because the released buffer differs from this expectation.

| Group | Comparisons | Deviations |
|---|---:|---:|
| Three successive 64-entry windows, checking retention and eviction | 18,528 | 0 |
| Invalidate each of 64 distinct addresses and recheck all entries | 4,096 | 1 |
| Shared address across 63 IDs, disjoint control and reset | 191 | 1 |
| Total | 22,815 | 2 |

Both discrepancies were hits after a matching store. In DFILdOptBuf, entry 0 retains its value on a store while entries 1 through 63 clear matching addresses. The upstream RTL remains unchanged. No extended VCS run or end-to-end authorization test was performed.

## Archived synthesis

Generated dut.v SHA-256 cab05c2268d2d236012715e3657c4bfb69ef9670347350eab61462f4b1a59b9d.

- [Yosys](yosys/yosys.log) reported 21,283 generic cells.
- [DC area](design_compiler/area_hier.rpt) 25,323 cells, 10785.425862 um^2 / 310.8 = 34.702 kGE.
- [Worst reported slack](design_compiler/timing.rpt) +6.19 ns. DC used a fanout estimate of 1000 for one high-fanout net (TIM-134).
- [Estimated power](design_compiler/power.rpt) 1.9705 mW dynamic, 3.9582 uW leakage. The report lists 1.9743 mW total.

## Historical four-tool workflow

Set JDK17 to a JDK 17 directory or use the existing local JDK under dasics/build. Run bash generate.sh then bash run.sh from this directory. The generator uses Mill 0.11.7, Scala 2.12.17 and Chisel 3.4.4 with a pinned source check. Check all four exit codes in the run output and both simulator PASS lines.

VCS T-2022.06-SP2, Verilator 5.055, Yosys 0.71+211 and Design Compiler O-2018.06-SP5-3. SAED 14 nm RVT TT 0.8 V 25 C, 10 ns clock with 1 ns input and output delays. DC reported library sequential mapping warnings (OPT-1201). Power estimates use default activity with unannotated inputs and sequential outputs (PWR-414/415). No whole-system cost, application overhead, or security guarantee can be inferred from this component test.


## Additional experiment

The [variant study](../../repositories/variants/README.md) retains the original observations above. To reproduce both runs from the survey root, use `bash repositories/run_all_simulations.sh rvdfi`. Read the .variant log and both verdict columns. Exit 1 preserves the original strict failure.
