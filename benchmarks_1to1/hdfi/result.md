# Candidate 13 â€” HDFI

**Partial reproduction.** The released Rocket core detects tag mismatches but does not prevent writeback in these tests. The original four cases and the expanded Verilator run are reported separately. Do not count this run as full parity or as a verified security guarantee.

## Source and scope

- Song et al., [HDFI, IEEE S&P 2016](https://doi.org/10.1109/SP.2016.9), PDF pp. 5, 8â€“9. The paper specifies a memory exception on mismatch.
- [Upstream revision](https://github.com/sslab-gatech/hdfi/tree/b917c9e245ad1121549b300d9cb548d926a9cdeb). The [Rocket source](https://github.com/sslab-gatech/hdfi/blob/b917c9e245ad1121549b300d9cb548d926a9cdeb/chip/rocket/src/main/scala/rocket.scala#L345-L450) computes the mismatch flag at line 425. The DFI exception and cause assignments at lines 353, 362â€“363, 379 and 383 are commented out. The flag also drives simulation diagnostics.
- The test instantiates Rocket from DefaultTaggerCPPConfig and supplies instruction and data responses directly. It covers the core's LDCHK instructions. It excludes the cache, DFITaggerTop, operating system, compiler and application workloads. It cannot establish system-level protection or incremental area. The default untagged configuration still shares the modified core, so no unmodified Rocket delta is claimed.

## Published overheads

Song et al. report 1.56% memory overhead for one tag bit per 64-bit word (PDF p. 4). The abstract reports less than 2% hardware performance overhead. Table V (PDF p. 12) gives changes from -0.11% (mcf) to +1.87% (gzip) for TVB+MTT relative to the FPGA baseline on seven SPEC CINT 2000 workloads. This range applies to that optimized configuration. The authors used reduced reference inputs for gzip and bzip2 and attributed the small mcf improvement to fluctuations. The tag cost is 100/64 percent before rounding. We did not reproduce these workloads or measure incremental hardware overhead.

## Original simulation

The [testbench](tb.sv) supplies a valid tagged response at writeback, checks the instruction tag, observes the registered alarm and writeback exception for seven cycles, and checks writes to x1 and its stored value. Both [VCS summary](vcs/SUMMARY.md) and [Verilator](verilator/sim.log) returned the same observations.

| Instruction | Returned tag | Alarm | Exception | x1 writes | Paper behavior |
|---|---:|---:|---:|---:|---|
| LDCHK0 | 0 | 0 | 0 | 1 | PASS |
| LDCHK1 | 1 | 0 | 0 | 1 | PASS |
| LDCHK0 | 1 | 1 | 0 | 1 | FAIL |
| LDCHK1 | 0 | 1 | 0 | 1 | FAIL |

Detection 4/4. Mismatch enforcement 0/2. Both scripts intentionally return failure on the final enforcement assertion. The two matches are positive controls. The test follows the tagged-load cases in the upstream rv64ui tests using a custom memory model.

## Extended Verilator 5.055 test

Run [bash verilator/run_extended.sh](verilator/run_extended.sh) after generation. The runner checks the generated RTL hash and uses a separate port include to vary both response data inputs. The [extended harness](tb_extended.sv) leaves the original test intact.

For each of x1 through x31, each expected tag and three 64-bit payloads (zero, all ones and a register/tag-specific pattern), a matching load writes the complement before a mismatched load supplies the payload. Each load has a seven-cycle observation window. The harness checks instruction alignment, alarms, exceptions, write address, data and register storage using the complemented destination index.

| Case | Loads | Alarms | Writeback exceptions | Committed |
|---|---:|---:|---:|---:|
| Matching | 186 | 0 | 0 | 186 |
| Mismatched | 186 | 186 | 0 | 186 |

Here a committed write means that the harness observed register writeback and checked the resulting storage. It did not trace full-system retirement.

[Transcript](verilator/extended.log). All 372 tag decisions agreed with the supplied tags. Enforcement failed in 186/186 mismatches. The final assertion intentionally returns a nonzero status on that failure. No VCS extension was run.

## Synthesis

| Quantity | Observation |
|---|---:|
| [Yosys 0.71+211](yosys/yosys.log), hierarchy total | 32,381 generic cells |
| DC O-2018.06-SP5-3, reported cells | 33,281 |
| [Total cell area](design_compiler/area_hier.rpt) | 14,253.909522 ÂµmÂ² |
| Area divided by 310.8 | 45.862 kGE |
| [Worst reported path slack](design_compiler/timing.rpt) at 20 ns | +9.14 ns |
| [Dynamic / leakage power](design_compiler/power.rpt) | 954.7609 / 5.6579 ÂµW |
| Power group total | 0.9604 mW |

SAED 14 nm RVT TT 0.8 V 25 Â°C, 50 MHz exploratory constraint, zero external delays. Power is a vectorless estimate. Simulation-only diagnostics may be optimized away. These figures describe the released core and exclude the full memory system.

## Reproduction on Linux

Start with the [Linux guide](LINUX.md) and `bash reproduce.sh all` in this directory. The [fresh evidence](linux-observations.txt) records the tested scripts and [verification](verify.py). The result remains partial.

For manual generation, with the pinned clone at ../../repositories/hdfi/repo, run bash generate.sh under Java 8. It compiles bundled Chisel with Scala 2.11.6 and changes only two reserved identifiers in generated Verilog (union and interconnect). Run each script independently with bash, including after the expected negative tests.

- vcs/run_vcs.sh (VCS T-2022.06-SP2)
- verilator/run_verilator.sh (Verilator 5.055)
- yosys/run_yosys.sh
- design_compiler/run_dc.sh

The generated RTL used for the reported run had SHA-256 194f07dff0c2f85555e3a77c4c7f4224af855c1ce7d14060fd9eb975eb7c80b3. The probe of T837[30] is specific to this elaboration. Verify the register array mapping if the generator changes.


## Additional experiment

The [variant study](../../repositories/variants/README.md) retains the original observations above. To reproduce both runs from the survey root, use `bash repositories/run_all_simulations.sh hdfi`. Read the .variant log and both verdict columns. Exit 1 preserves the original strict failure.
