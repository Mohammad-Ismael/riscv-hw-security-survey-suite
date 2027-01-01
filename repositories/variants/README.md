# Controlled comparisons with released hardware

These are survey experiments, not upstream releases. Run the original workflow first through the [suite](../README.md). From the root, after installing its prerequisites, run

```bash
bash repositories/run_all_simulations.sh servas d_ri5cy spearv hdfi rvdfi cellift
```

Omit the names to run all 17 or give one name to test a single change. Each original archive check must succeed before the variant is built. The suite keeps the original FAIL verdict and exits 1 when the comparisons reproduce. Exit 2 indicates an error. Inspect summary.tsv, the .check log and the separate .variant log. The first line of the variant log points to its generated files. To repeat just the variant using an existing baseline directory from the last column, run for example `python3 repositories/variants/build.py spearv "$run"` with the same tool environment.

The [driver](build.py) copies the test files into a new sibling directory. It does not edit the upstream checkout or the original observations. The corrections are experimental. Validation used Verilator 5.055 and Yosys 0.71+211. Counts are checked at the same synthesis stage within each pair. They do not measure mapped area, timing or power.

| Design | Released observation | Separate experiment | Yosys cells, original to variant |
|---|---|---|---|
| [Servas!](../../benchmarks_1to1/servas/result.md) | 0/6 tweak checks | 6/6 passed | 38,466 to 38,466 |
| [D-RI5CY](../../benchmarks_1to1/d_ri5cy/result.md) | 15 writes despite traps | 15 suppressed, 17 controls passed | 41,561 to 41,519 |
| [SPEAR-V](../../benchmarks_1to1/spearv/result.md) | 57/63, six timeouts | 63/63, no timeouts | 38,481 to 38,449 |
| [HDFI](../../benchmarks_1to1/hdfi/result.md) | 186 mismatches committed | 186 trapped without writeback, 186 matching loads committed | 32,381 to 32,484 |
| [RVDFI](../../benchmarks_1to1/rvdfi/result.md) | Two stale hits | 262 original and 22,815 extended comparisons passed | 21,283 to 21,366 |
| [CellIFT](../../benchmarks_1to1/cellift/result.md) | 87/97 exact address masks | 97/97 after bounded replay | 83,710 instrumented cells unchanged. A separate 32-bit monitor has 257 cells per instance. |

## Changes and limits

- Servas! groups the masked address before comparison. For this Sv39 build a 33-bit offset identifies a 64-byte protection block. Using the 16-byte instruction line directly would require 35 bits. The variant uses the shared block index on the state path to avoid an out-of-range selection. The data-side tests do not validate fetch behavior or the memory engine.
- D-RI5CY blocks a store with a tag exception at the input to the load/store unit. The handler and clean controls remain active. The existing synthesis loop limits interpretation. Other memory timings remain untested.
- SPEAR-V retains the translation ASID and enclave ID separately. The ASID or global mapping determines a translation hit. The existing permission logic receives the enclave ID for enclave pages. The tests cover host accesses and do not establish correct sharing across enclave switches or global mappings.
- HDFI routes aligned checked-load mismatches to the existing exception path and prevents retirement in that cycle. The adjusted test locates the generated register array by its dimensions because the Chisel temporary name changes. The check still inspects the stored register value. Delayed replays, concurrency and the external tagger are outside scope.
- RVDFI applies matching-store invalidation to entry zero as well as older entries. The test observes pruning, without proving end-to-end writer authorization.
- CellIFT provides a conservative single-execution mask. The [monitor](TraceDependency.sv) and [driver](measure.svh) add a separate relational analysis. They compare actual data and addresses at each of four ordered stores across reset-equivalent executions. Eight monitors cover the address and payload words. The driver flips subsets of up to eight marked input bits, independent of the original arithmetic oracle. It rejects missing raw dependencies, altered payload masks and changes to the trace length. The original expectations and all 388 store comparisons remain in force. The 559 extra executions are expensive and are suitable only for these bounded traces. The underlying instrumentation still has ten conservative masks. REFINED is not a native precision pass.
