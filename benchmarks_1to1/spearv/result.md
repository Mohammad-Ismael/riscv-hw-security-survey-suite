# SPEAR-V on CVA6

## 1. Paper results

[Schrammel et al., ASIA CCS 2023](https://doi.org/10.1145/3579856.3595784) report a 50 MHz FPGA implementation. The design needs 24 bits of tag information per page. The optimized configuration adds four bits per TLB entry. The paper describes tag lookup on pp. 5-6 and reports the hardware costs on p. 10. The 104 additional bits in the 128-bit format are reserved for future use.

| Published FPGA configuration | LUTs | Flip-flops |
| --- | ---: | ---: |
| Baseline | 68,212 | 50,498 |
| Optimized | 68,907 (+695) | 50,864 (+366) |
| Optimized increase as printed | 1.01% | 0.72% |
| With additional fields cached | 3.58% | 5.22% |

The LUT counts give 1.019% (1.02% rounded). We retain the authors' 1.01% as a reported value. Embench overhead was 1.1% for tagging alone and 1.2% for nested enclaves. LMbench latency increased 1.2% and 1.5% with 64- and 128-bit tags. A separate mprotect experiment on a neighboring page sharing an immutable page table took 21.7% longer on average. None of these benchmarks was rerun here.

## 2. Reproduction and scope

Use the [Linux guide](LINUX.md) to run `bash reproduce.sh all` here and check both cores with [verify.py](verify.py). The older `bash repositories/run_spearv.sh` from the survey root runs only the strict simulation. The [Verilator launcher](verilator/run_verilator.sh) uses [modified CVA6](https://github.com/davidschrammel/cva6/tree/19eaf312051db59453a0b30df04504cfab820ba3) and WT_DCACHE. The [testbench](tb_spearv.sv) supplies 64 KiB of modeled AXI memory at 0x80000000. Machine-mode code sets MPRV with MPP=S for the target load or store. The host has no active enclave ID. Three Sv39 levels map virtual 0x4000 to physical 0x80008000 with PTE read/write permissions, A and D set and permissive PMP. A separate tag store begins at 0x8000A000. Each trial resets the core and memory.

## 3. What the checks establish

The program reads back mode, size, control, tag storage base and DRAM base. It checks a load result or stored payload, trap count, cause, AXI activity and a completion marker. The expected causes are 26 for enclave access or an immutable write and 28 for a mutable intermediate table on an enclave mapping. These are directed core tests. They exclude Linux, enclave entry, a running security monitor and the full sharing lifecycle.

The earlier VCS and Verilator programs completed in 303 and 302 cycles, respectively. Both observed size 128, mode 3, base 0x10010000 and marker 0x5a. Neither read back control. Writing 1 sets disable_tag_compare_checks in [riscv_pkg.sv](https://github.com/davidschrammel/cva6/blob/19eaf312051db59453a0b30df04504cfab820ba3/include/riscv_pkg.sv). The earlier run provides no translated-access enforcement evidence.

## 4. Revised Verilator results

[Linux run and all 63 cases](linux-observations.txt). Verilator reported latch warnings in the PMP logic. We have not established a connection to the timeouts.

**57/63 passed.** The strict test exits nonzero for six missing traps. Tag modes 0 through 3 correspond to 0, 32, 64 and 128 bits. The enclave page carries EID 1. All tagged trials use even physical page numbers. Odd 32-bit tag positions are outside this sweep.

| ASID | Cases | Observed |
| --- | ---: | --- |
| 1 | 24 | Both operations on normal, enclave and immutable pages in all four modes matched expectations. With tags enabled, enclave loads and stores and immutable stores raised cause 26 without a target transaction. |
| 1 | 15 | Ordinary loads with control values 1 through 15 passed, complementing the control-zero tests. This checks readback, not every policy combination. |
| 1 | 6 | Mutable intermediate page table with enclave leaf, both operations in all three active modes, cause 28 and no target transaction. |
| 1 | 6 | With control bit 0 set, the comparison-off controls completed the enclave loads and stores. |
| 0 | 6 | Ordinary loads and stores completed for each active mode. |
| 0 | 6 | The same accesses to the enclave page timed out without an observed exception or target AXI read or write. |

The program waits up to 10,000 cycles for the marker and observes 20 additional cycles. The [TLB](https://github.com/davidschrammel/cva6/blob/19eaf312051db59453a0b30df04504cfab820ba3/src/tlb.sv) stores the enclave ID in the ASID field for enclave translations. The test varies the numerical ASID match while keeping the requester outside the enclave. The timeout does not establish a root cause or successful unauthorized access.

~~~text
ASID1 cases=51 errors=0
ASID0 mode=1 store=0 enclave=1 completed=0 faults=0 reads=0 writes=0
ASID0 mode=1 store=1 enclave=1 completed=0 faults=0 reads=0 writes=0
ASID0 mode=2 store=0 enclave=1 completed=0 faults=0 reads=0 writes=0
ASID0 mode=2 store=1 enclave=1 completed=0 faults=0 reads=0 writes=0
ASID0 mode=3 store=0 enclave=1 completed=0 faults=0 reads=0 writes=0
ASID0 mode=3 store=1 enclave=1 completed=0 faults=0 reads=0 writes=0
ASID0 mode=1 store=0 enclave=0 completed=1 faults=0 reads=1 writes=0
ASID0 mode=1 store=1 enclave=0 completed=1 faults=0 reads=0 writes=1
ASID0 mode=2 store=0 enclave=0 completed=1 faults=0 reads=1 writes=0
ASID0 mode=2 store=1 enclave=0 completed=1 faults=0 reads=0 writes=1
ASID0 mode=3 store=0 enclave=0 completed=1 faults=0 reads=1 writes=0
ASID0 mode=3 store=1 enclave=0 completed=1 faults=0 reads=0 writes=1
cases=63 errors=6 timeouts=6
~~~

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

[Archived reports](design_compiler/) compare modified CVA6 with [baseline 7760227f](https://github.com/davidschrammel/cva6/tree/7760227f887c59a2ae1b89e70fb20582a2d5c5b3). Both omit SRAM macro area. The 20 ns constraint matches the reported frequency. FPGA utilization and mapped ASIC area have different scopes and units.

| Metric | Baseline | SPEAR-V |
| --- | ---: | ---: |
| Yosys cells before mapping, including 36 SRAM placeholders | 36,221 | 38,481 |
| Cell area in square micrometers | 74,521.537495 | 75,930.971090 |
| kGE at 310.8 square micrometers per kGE | 239.77 | 244.31 |
| Sequential cells | 23,602 | 24,006 |
| Worst slack (ns) | +1.75 | +2.37 |
| Grouped estimated power (mW) | 2.6087 | 2.6524 |

The two revisions have matching src submodule commits but differ across multiple core files. These are whole-core differences. They cannot isolate the cost of one tag check. The changes are +6.24% in Yosys cell count, +1.89% in mapped area, +1.71% in sequential cells and +1.68% in estimated power.


## Additional experiment

The [variant study](../../repositories/variants/README.md) retains the original observations above. To reproduce both runs from the survey root, use `bash repositories/run_all_simulations.sh spearv`. Read the .variant log and both verdict columns. Exit 1 preserves the original strict failure.
