# Reproducing the survey, one design at a time

The [separate variant study](repositories/variants/README.md) tests five proposed RTL corrections and a bounded CellIFT refinement. The original observations below remain unchanged.

This checklist tracks fresh Linux reproduction. Existing [results](EVIDENCE.md) remain evidence for the stated configurations. An unchecked row means this new independent walkthrough is open. A partial experiment can close only for its stated scope. A blank VCS or DC result means no verified value for that configuration. Keep measured failures and timeouts visible.

## Start on Ubuntu

```bash
sudo apt update
sudo apt install git build-essential python3 curl ca-certificates
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite
git rev-parse HEAD
```

Record the printed revision. See the [tool setup](README.md) for the simulation and synthesis packages. Use a fresh workspace for each run so earlier reports cannot be mistaken for new output.

## Acceptance checks for each row

1. **Read the source.** Use the [publication index](PUBLICATIONS.md). Record the precise paper section, table or figure, protected asset, trust assumptions, enforcement point, limits, baseline and configuration. Label a specification or companion paper explicitly.
2. **Pin and prepare.** Provide a Bash entry point that clones the actual upstream repository at a full verified commit, initializes pinned dependencies and checks for local changes. List required versions, install commands, input files, patches and disk or memory constraints. If the authors' exact revision is unknown, label the tested revision separately.
3. **Simulate.** Document a single test and the full applicable suite. Check tool versions, commands, logs, exit codes, positive controls, forbidden operations and timeouts. Record the exact signal or output that determines success. Distinguish the original harness from extensions.
4. **Synthesize.** Document the top, parameters, clocks, libraries and baseline. Provide launchers for applicable flows. Keep generic Yosys counts separate from mapped area. Record warnings, unmapped blocks and timing constraints. Never infer security or silicon performance from synthesis alone.
5. **Trace every number.** For each survey cell record source location, raw value, unit, formula, rounding, and report path. For the survey's SAED comparison use kGE = area in square micrometres / 310.8. Compute percentage changes only against a compatible, nonzero baseline. Keep published measurements, estimates and reproduced results separate.
6. **Test as a reader.** Run from a clean checkout on Linux using only the documented instructions. Show expected output, where fresh logs are saved, troubleshooting and how to rerun safely. Record actual differences even when a script exits successfully.
7. **Reconcile and close.** Compare the authors' evidence, GitHub scripts and reports, and the survey row by row. Resolve discrepancies or narrow the claim and identify any unavailable inputs. Verify shared Overleaf files against the pushed commit. Record the evidence and close one row before starting another.

| Survey claim and location | Author source and value | Tested commit and command | Verilator | VCS | Yosys | DC | Recalculation and decision |
|---|---|---|---|---|---|---|---|
| | | | | | | | |

## Review queue

The order below is the reading order. Use directory names when comparing against the benchmark tracker.

- [x] 1. [Protego](benchmarks_1to1/protego/result.md) - [Linux checks](benchmarks_1to1/protego/LINUX.md). Six directed groups and generic synthesis reproduced. Archived mapping arithmetic checked. WRAP and FIXED bursts remain outside the tested scope.
- [x] 2. [CHERIoT-Ibex](benchmarks_1to1/cheriot_ibex/result.md) - [Linux reproduction](benchmarks_1to1/cheriot_ibex/LINUX.md). Verified T1-T5, generic synthesis and archived mapping arithmetic. Published application workloads remain literature evidence.
- [x] 3. [Donky](benchmarks_1to1/donky/result.md) - [Linux verification](benchmarks_1to1/donky/LINUX.md). Five directed cases, Yosys statistics and archived mapping arithmetic verified. FPGA and application measurements remain published results.
- [x] 4. [Servas!](benchmarks_1to1/servas/result.md) - [Linux verification](benchmarks_1to1/servas/LINUX.md). Reproduced 0/6 released and 6/6 adjusted cases and released RTL statistics. The separate MEE mapping remains provisional.
- [x] 5. [D-RI5CY](benchmarks_1to1/d_ri5cy/result.md) - [Linux checks](benchmarks_1to1/d_ri5cy/LINUX.md). Reproduced 32 tag trials, including 15 failed denials. Generic cell count provisional due to one logic loop. Archived paired estimates checked.
- [x] 6. [OpenTitan](benchmarks_1to1/opentitan/result.md) - [Linux checks](benchmarks_1to1/opentitan/LINUX.md). Reproduced Ibex, sideload and generic synthesis records. Archived arithmetic verified. Historical ASIC revision unknown.
- [x] 7. [CellIFT](benchmarks_1to1/cellift/result.md) / [Linux](benchmarks_1to1/cellift/LINUX.md). Reproduced 87 exact address masks and 10 with extra bits. Strict precision failed.
- [x] 8. [JARVIS](benchmarks_1to1/jarvis/result.md) / [Linux](benchmarks_1to1/jarvis/LINUX.md). Four modeled idle windows and structural counts only. Archived power unresolved.
- [x] 9. [SPEAR-V](benchmarks_1to1/spearv/result.md) / [Linux](benchmarks_1to1/spearv/LINUX.md). Reproduced both counts and 57/63 passes. Six ASID 0 timeouts remain unresolved.
- [x] 10. [Cheshire](benchmarks_1to1/cheshire/result.md) / [Linux](benchmarks_1to1/cheshire/LINUX.md). Permission and reset tests reproduced. Corrected SRAM port widths in Yosys. Historical mapping remains provisional.
- [x] 11. [Caliptra](benchmarks_1to1/caliptra/result.md) / [Linux](benchmarks_1to1/caliptra/LINUX.md). SHA tests, slot 3 permissions and both RTL counts reproduced. Read index 7 is reserved in the integrated system.
- [x] 12. [FTR-SE](benchmarks_1to1/ftr_se/result.md) / [Linux](benchmarks_1to1/ftr_se/LINUX.md). Reproduced digital checks and seed mapping. Historical decode discrepancy and wrapper mapping remain open.
- [x] 13. [HDFI](benchmarks_1to1/hdfi/result.md) / [Linux](benchmarks_1to1/hdfi/LINUX.md). Partial reproduction. All 186 mismatches raised alarms but still wrote back.
- [x] 14. [CHERI-Crypt](benchmarks_1to1/cheri-crypt/result.md) [Linux](benchmarks_1to1/cheri-crypt/LINUX.md) Partial. 12/12 extended cases passed. Ordered generation pins both RTL hashes and cell totals. Earlier counts remain in the report. Default VCS timeout remains unresolved.
- [x] 15. [DASICS](benchmarks_1to1/dasics/result.md) [Linux](benchmarks_1to1/dasics/LINUX.md) Partial. Standalone checker only, 3,596 Verilator checks and 19,130 generic cells.
- [x] 16. [RVDFI](benchmarks_1to1/rvdfi/result.md) [Linux](benchmarks_1to1/rvdfi/LINUX.md) Partial. 262 original comparisons passed, two of 22,815 extended comparisons failed as archived. Yosys matched 21,283 cells.
- [x] 17. [Raft](benchmarks_1to1/raft/result.md) [Linux](benchmarks_1to1/raft/LINUX.md) Partial. All 256 original and 258,109 extended updates passed. Yosys matched 303 cells including the wrapper.

Check [MEMSEC replay](benchmarks_1to1/memsec_replay/result.md) separately as supporting evidence. Preserve its inconclusive status unless a reproducible test resolves it. Finish by checking cross-design comparisons and publication links from a new clone.
