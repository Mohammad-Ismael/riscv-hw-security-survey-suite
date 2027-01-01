# Remaining VCS and Design Compiler checks

Baseline [322836a](https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite/tree/322836a) · 17 designs · 17 VCS work items · 3 DC follow-ups. Numbers follow the [benchmark tracker](benchmarks_1to1/README.md). Each design links to its evidence and setup.

## Before running

- [ ] Confirm VCS T-2022.06-SP2, DC O-2018.06-SP5-3 and SAED 14 nm RVT TT 0.8 V 25 °C. Use the pinned RTL, configuration and constraints from each report.
- [ ] Work in isolated copies. Preserve archived logs, reports, scripts and source revisions. Some launchers overwrite outputs. Use each design's `vcs/run_vcs.sh` as the starting point. For separate extensions, adapt a copy using the sources, top, defines and arguments in its Verilator runner. Running only the original harness does not cover extensions.

## VCS — revised or extended coverage

Counts below are prior observations for comparison. Check a box after recording the actual verdict, including failures or timeouts. Keep unresolved discrepancies open in the report. A reproduced failure is not a protection pass.

- [ ] 01 [Protego](benchmarks_1to1/protego/result.md) — Six groups, 15 aligned byte-lane cases, 2/4/8/16-beat bursts, priority and denied transfers.
- [ ] 02 [CHERIoT-Ibex](benchmarks_1to1/cheriot_ibex/result.md) — Five revised groups. Check corrected bounds and in-heap load-filter controls, tag clearing, fault and absence of a denied read.
- [ ] 03 [Donky](benchmarks_1to1/donky/result.md) — Five revised cases including matching, mismatched and write-disabled Sv39 stores. Compare trap and memory effects.
- [ ] 04 [Servas!](benchmarks_1to1/servas/result.md) — Run released and adjusted builds separately using the Verilator runner's source selection. Compare full AXI fields and returned data. Verilator recorded 0/6 and 6/6 respectively.
- [ ] 05 [D-RI5CY](benchmarks_1to1/d_ri5cy/result.md) — 32 propagation, 17 permitted and 15 denied cases. Count traps separately from accepted writes. Verilator observed 15 traps but no write suppression.
- [ ] 06 [OpenTitan](benchmarks_1to1/opentitan/result.md) — Revised Ibex lockstep alert/recovery, 128 PMP accesses and 780 ECC alert cases. The separate nine DPE checkpoints already have VCS evidence.
- [ ] 07 [CellIFT](benchmarks_1to1/cellift/result.md) — Compare carry propagation, masking and address dependencies over 97 trials. Recheck the 10 address masks with extra bits.
- [ ] 08 [JARVIS](benchmarks_1to1/jarvis/result.md) — Four reset/idle windows using the documented primitive models and 50 MHz stimulus. Record pin behavior only.
- [ ] 09 [SPEAR-V](benchmarks_1to1/spearv/result.md) — All 63 tag-mode, CSR and page-access cases. Trace the six ASID 0 timeouts for target transfers and traps.
- [ ] 10 [Cheshire](benchmarks_1to1/cheshire/result.md) — Use `pmp/expanded.sv` and `pmp/inputs.f` for zero and eight entries. Check 2,160 boundary/permission decisions and 1,512 priority decisions per configuration. Document any VCS width patch. Original SoC reset and 16 PMP probes already ran.
- [ ] 11 [Caliptra](benchmarks_1to1/caliptra/result.md) — Revised SHA core and AHB tests including all eight cleared words, 66 cycles and 23 polls. Also run `keyvault/tb.sv` with remapped file list for slot 3, nine read indices (including reserved index 7), 16 words, clear/refill, update window and locks.
- [ ] 12 [FTR-SE](benchmarks_1to1/ftr_se/result.md) — Use `tb_extended.sv`. Check full 256-bit repeatability, seed/helper variation, byte strobes, status and 256 AXI reads. Capture both decode responses and timing. Investigate the archived 30 vs 286 cycles without forcing agreement.
- [ ] 13 [HDFI](benchmarks_1to1/hdfi/result.md) — Mirror the extended runner's payload port mapping. Check 186 controls and 186 mismatches across 31 registers. Record alarms, traps and committed writes. Verilator flagged all mismatches but committed all 186.
- [ ] 14 [CHERI-Crypt](benchmarks_1to1/cheri-crypt/result.md) — Recheck default VCS and `vcs/check_init.sh` for generated and DC-input RTL (0, 1, 42, 123). Investigate the 20,000-cycle timeout. Separately run all 12 `tb_extended.sv` mode/variant/stall cases. Check markers and write coverage. Inspect fatal messages even if exit status is zero.
- [ ] 15 [DASICS](benchmarks_1to1/dasics/result.md) — Run `tb_extended.sv` for 2,496 checks covering overlap, independent privilege controls and permission changes. Original 1,100 already ran.
- [ ] 16 [RVDFI](benchmarks_1to1/rvdfi/result.md) — Run `tb_extended.sv` for 22,815 comparisons. Review both newest-entry invalidation discrepancies and the final assertion. Original 262 already ran.
- [ ] 17 [Raft](benchmarks_1to1/raft/result.md) — Run `tb_extended.sv` for 258,048 operand/tag combinations plus 61 dependent updates. Check full state, idle and reset. Original 256 already ran.

## DC — three unresolved items

Use the design's `design_compiler/run_dc.sh` in an isolated copy. Check linking, intended hierarchy, black boxes and warnings before accepting area, timing or power.

- [ ] 04 Servas! — Resolve MEMSEC rate-converter port and parameterized top lookup errors (LINK-1, LINK-25, UID-109). Verify revised launcher checks, memories and engine hierarchy. Keep CVA6 and engine reports separate. Engine figures remain provisional.
- [ ] 08 JARVIS — Repeat the 50 MHz fabric-only power report under matching activity and macro assumptions. Reconcile 37.7931 mW implied by dynamic plus leakage with 36.3759 mW grouped total. Retain unresolved status if they still disagree.
- [ ] 10 Cheshire — Regenerate both netlists with preserved SRAM port widths. Run check_widths.py and confirm all 41 instances per build before mapping. Rerun the lowered reset test and both 5 ns mappings. Verify no port truncation, then compare area, slack and grouped power with the archived provisional values.
- [ ] 12 FTR-SE — Resolve the 32-to-8-bit Challenge_Seed connection (LINK-3) in a documented build copy. Verilator verified the low byte in both variants. Confirm this in VCS, then map the linked wrapper and core at 100 MHz. Check inclusion of the core before comparing area or power. Do not sum the old separate reports.

No other DC rerun is currently identified for 01–03, 05–07, 09, 11 or 13–17. Preserve reported timing misses for Protego, CHERIoT-Ibex and Cheshire. A missed constraint is a measured result. MEMSEC replay is a separate supporting GHDL experiment.

## Closeout

- [ ] Save tool versions, source hashes, commands, isolated output paths and logs. Compare each VCS outcome with the matching Verilator test. For DC, record area in µm², kGE (area / 310.8), worst slack, power and unresolved warnings.
- [ ] Reconcile results with each report, tracker and manuscript before publication. Keep the five partial reproductions explicitly scoped. Record any remaining blockers below.

| Design / tool | Run date and evidence path | Verdict or remaining blocker |
|---|---|---|
| | | |
