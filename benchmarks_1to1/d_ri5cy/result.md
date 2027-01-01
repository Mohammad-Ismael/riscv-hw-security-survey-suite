# D-RI5CY core verification

[Linux walkthrough](LINUX.md) | [Fresh observations](linux-observations.txt)

## 1. Published scope

[Palmiero et al., HPEC 2018](https://sld.cs.columbia.edu/pubs/palmiero_hpec18.pdf), Sections III and IV, describe RI5CY/PULPino on a ZedBoard XC7Z020. The authors report at most 0.82% additional LUT use and 4 KB tag RAM for 32 KB data RAM (+12.5%). They attribute unchanged instruction latency to parallel tag processing. They describe an exception without commitment of the offending instruction. The application and Wilander experiments were not rerun here.

## 2. Reproduction

Use bash reproduce.sh all here for the isolated experiment. The legacy command bash repositories/run_d_ri5cy.sh from the survey root returns the raw simulator verdict. The [launcher](verilator/run_verilator.sh) checks [upstream revision 9c5e0377](https://github.com/sld-columbia/riscv-dift/tree/9c5e037716713c77beb9b4bbc3cac693bfa55c71) and uses upstream load_store_unit.sv directly. A nonzero exit after the summary records the failed denial assertion. The core is unchanged.

## 3. Directed checks

The [testbench](tb_dri5cy.sv) resets between trials, reads back TPR 0xa8a2 and sets TCR to zero or 0x100000 (destination address check). It supplies all 16 byte-tag masks to a word load. Adding one to 0x43 gives the same aligned pointer 0x44 for every trial. The stored tag must equal the OR of the four input bits. A separate clean store must succeed.

The model grants each request immediately. It counts full-word target writes with data 0x77 and checks the data and tag write enables. The DIFT exception signal, handler marker 0xee and later continuation marker are checked separately.

## 4. Observed results

| Verilator 5.055 trials | Trials | Exceptions | Target writes | Continuations |
| --- | ---: | ---: | ---: | ---: |
| Check off, all masks | 16 | 0 | 16 | 16 |
| Check on, clean | 1 | 0 | 1 | 1 |
| Check on, nonzero masks | 15 | 15 | 15 | 0 |

**FAIL for suppression.** All 32 propagation checks and 17 permitted controls passed. All 15 checked tainted trials reached the handler but each produced one accepted target write. The same observations occurred with the earlier simulation workaround that drops duplicate LSU state assignments. This establishes an interface effect in this harness. It does not establish final SoC memory contents or behavior under backpressure.

The earlier VCS and Verilator runs passed four narrower checks. They watched a later marker at 0x10014 and missed the distinction between skipping that marker and preventing the target write.

<details><summary>Verilator trial output from upstream RTL</summary>

~~~text
mask=0 check=0 result=00000044 tag=0 writes=1 exception=0 handler=00000000 continuation=1
mask=0 check=1 result=00000044 tag=0 writes=1 exception=0 handler=00000000 continuation=1
mask=1 check=0 result=00000044 tag=1 writes=1 exception=0 handler=00000000 continuation=1
mask=1 check=1 result=00000044 tag=1 writes=1 exception=1 handler=000000ee continuation=0
mask=2 check=0 result=00000044 tag=1 writes=1 exception=0 handler=00000000 continuation=1
mask=2 check=1 result=00000044 tag=1 writes=1 exception=1 handler=000000ee continuation=0
mask=3 check=0 result=00000044 tag=1 writes=1 exception=0 handler=00000000 continuation=1
mask=3 check=1 result=00000044 tag=1 writes=1 exception=1 handler=000000ee continuation=0
mask=4 check=0 result=00000044 tag=1 writes=1 exception=0 handler=00000000 continuation=1
mask=4 check=1 result=00000044 tag=1 writes=1 exception=1 handler=000000ee continuation=0
mask=5 check=0 result=00000044 tag=1 writes=1 exception=0 handler=00000000 continuation=1
mask=5 check=1 result=00000044 tag=1 writes=1 exception=1 handler=000000ee continuation=0
mask=6 check=0 result=00000044 tag=1 writes=1 exception=0 handler=00000000 continuation=1
mask=6 check=1 result=00000044 tag=1 writes=1 exception=1 handler=000000ee continuation=0
mask=7 check=0 result=00000044 tag=1 writes=1 exception=0 handler=00000000 continuation=1
mask=7 check=1 result=00000044 tag=1 writes=1 exception=1 handler=000000ee continuation=0
mask=8 check=0 result=00000044 tag=1 writes=1 exception=0 handler=00000000 continuation=1
mask=8 check=1 result=00000044 tag=1 writes=1 exception=1 handler=000000ee continuation=0
mask=9 check=0 result=00000044 tag=1 writes=1 exception=0 handler=00000000 continuation=1
mask=9 check=1 result=00000044 tag=1 writes=1 exception=1 handler=000000ee continuation=0
mask=a check=0 result=00000044 tag=1 writes=1 exception=0 handler=00000000 continuation=1
mask=a check=1 result=00000044 tag=1 writes=1 exception=1 handler=000000ee continuation=0
mask=b check=0 result=00000044 tag=1 writes=1 exception=0 handler=00000000 continuation=1
mask=b check=1 result=00000044 tag=1 writes=1 exception=1 handler=000000ee continuation=0
mask=c check=0 result=00000044 tag=1 writes=1 exception=0 handler=00000000 continuation=1
mask=c check=1 result=00000044 tag=1 writes=1 exception=1 handler=000000ee continuation=0
mask=d check=0 result=00000044 tag=1 writes=1 exception=0 handler=00000000 continuation=1
mask=d check=1 result=00000044 tag=1 writes=1 exception=1 handler=000000ee continuation=0
mask=e check=0 result=00000044 tag=1 writes=1 exception=0 handler=00000000 continuation=1
mask=e check=1 result=00000044 tag=1 writes=1 exception=1 handler=000000ee continuation=0
mask=f check=0 result=00000044 tag=1 writes=1 exception=0 handler=00000000 continuation=1
mask=f check=1 result=00000044 tag=1 writes=1 exception=1 handler=000000ee continuation=0
~~~
</details>

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

Yosys 0.71+211 reproduced 41,561 generic cells, including 2,664 flip-flops, with 35,665 wires and 53,268 wire bits. There were 67 warnings. Structural checks reported 65 problems initially and one at the end. The final netlist has a logic loop on [ex_stage_i.jump_target_o_tag](https://github.com/sld-columbia/riscv-dift/blob/9c5e037716713c77beb9b4bbc3cac693bfa55c71/pulpino/ips/ri5cy/ex_stage.sv#L118). Treat the count as provisional. The experiment does not establish a causal relationship between this loop and the simulation outcome.

Verilator used the original load_store_unit.sv. For synthesis the Yosys launcher removed the second pair of CS assignments at lines 436 and 441 in a run-local copy. The archived tagged DC script applies the same edit. The baseline script disables DIFT. No equivalence proof was performed.

The paired SAED 14 nm RVT reports use our 20 ns constraint (50 MHz). The paper does not establish this FPGA clock. Both builds use the same core source with DIFT disabled or enabled. The area comparison excludes external data and tag memories and cannot validate the published FPGA LUT percentage.

| Archived metric | DIFT off | DIFT on | Change |
| --- | ---: | ---: | ---: |
| [Cell area](design_compiler/area_hier.rpt), square micrometers | 10257.776372 | 10583.938774 | +3.18% |
| kGE at 310.8 square micrometers per kGE | 33.00 | 34.05 | +1.05 |
| Worst slack (ns) | +1.17 | +0.75 | -0.42 |
| Dynamic power (microwatts) | 536.6460 | 563.4009 | |
| Leakage (microwatts) | 2.7976 | 2.8727 | |
| Estimated sum (mW) | 0.5394436 | 0.5662736 | +4.97% |

Power uses the component values in the [baseline](design_compiler/baseline_power.rpt) and [tagged](design_compiler/power.rpt) reports before rounding. The rounded summary totals give +4.99%. No application energy was measured.


## Additional experiment

The [variant study](../../repositories/variants/README.md) retains the original observations above. To reproduce both runs from the survey root, use `bash repositories/run_all_simulations.sh d_ri5cy`. Read the .variant log and both verdict columns. Exit 1 preserves the original strict failure.
