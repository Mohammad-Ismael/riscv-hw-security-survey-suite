# Simulation and synthesis tracker

The [separate variant study](../repositories/variants/README.md) tests five proposed RTL corrections and a bounded CellIFT refinement. The original observations below remain unchanged.

Run `bash repositories/run_all_simulations.sh` from the repository root. See the [Linux setup and verdict guide](../repositories/README.md) and [individual walkthroughs](../REPRODUCTION_ROADMAP.md). The scripts use Bash and do not require executable file permissions.

The tool columns record the reviewed configurations. An unchecked item may represent missing evidence, a failed check or a provisional result. Read the finding and individual report for the exact scope. A check mark for an older harness does not imply later extensions passed in both simulators. The open-source suite does not invoke VCS or Design Compiler.

Reference tools were Verilator 5.055 and Yosys 0.71+211. Counts include RTL cells, generic gates or netlist primitives as specified for each case. Archived mappings use SAED 14 nm RVT with 0.3108 square micrometres per GE. Only matched configurations support overhead comparisons.

## Primary benchmarks

| Done | # | Architecture | Baseline Compared Against | Verilator | VCS | Yosys | DC / FC (14nm) | Key Findings / 1-to-1 Summary |
| :---: | :---: | :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| [ ] | 1 | **Protego** | Standalone AXI filter | [x] | [ ] | [x] | [x] | Verilator 6/6 directed groups, 15 lane pairs and four burst lengths. Yosys 36,006 cells (1,198 FFs), archived DC 62.04 kGE, -0.11 ns at 700 ps, 13.87 mW. [Report](protego/result.md) |
| [x] | 2 | **CHERIoT-Ibex** | Unmodified Ibex (RV32E) | [x] | [x] | [x] | [x] | Original VCS and Verilator 5/5 counter checks. Original load-filter stimulus invalid. Revised Verilator 5/5 including paired tag and fault checks. CoreMark and RTOS not run. Yosys `40,140` cells (`3,225` FFs); DC SAED14 RVT (300 MHz target missed): **45.51 kGE** (`14,145.48 um^2`), WNS `-2.43 ns`, `4.9808 mW`. See [`cheriot_ibex/result.md`](cheriot_ibex/result.md) |
| [x] | 3 | **Donky** | Unmodified Ariane/CVA6 (RV64) | [x] | [x] | [x] | [x] | Archived VCS and Verilator 3/3. Revised Verilator 5/5 including matching, mismatched and write-disabled stores. No Linux workload. Yosys 29,844 RTL cells including 18 SRAM placeholders. SAED14 RVT core logic excluding SRAM at 50 MHz target, **215.54 kGE** (66,988.86 um^2), WNS +1.31 ns, 2.4464 mW. [Report](donky/result.md) |
| [ ] | 4 | **Servas!** | Default CVA6 (published FPGA only) | [x] | [ ] | [x] | [ ] | Archived 4/4 in both simulators. Revised Verilator 0/6 released, 6/6 adjusted. Yosys 38,466 cells. Core 277.06 kGE, +1.88 ns at 50 MHz, 3.1573 mW. Separate MEE **provisional** due to link errors. [Report](servas/result.md) |
| [ ] | 5 | **D-RI5CY** | RI5CY core with DIFT disabled | [ ] | [ ] | [x] | [x] | Verilator 32/32 propagation, 17/17 controls, 15/15 traps, 0/15 writes suppressed. Yosys 41,561 cells, provisional due to one logic loop. DC 34.05 vs. 33.00 kGE (+3.18%), estimated power +4.97%. [Report](d_ri5cy/result.md) |
| [ ] | 6 | **OpenTitan** | Baseline Ibex | [x] | [ ] | [x] | [x] | Verilator passed lockstep alert and recovery, 128 PMP accesses, 780 ECC alert cases and 9 DPE checkpoints. Yosys reproduced 91,199 cells. Archived ASIC revision unconfirmed. DC 84.35 vs. 20.08 kGE (4.20x, Ibex only). [Report](opentitan/result.md) |
| [ ] | 7 | **CellIFT** | Plain Ibex | [ ] | [ ] | [x] | [x] | Verilator 97/97 additions and masks, 87/97 exact address masks, 10 with extra bits. Yosys 83,710 vs. 17,470 cells. Archived area 54.38 vs. 17.06 kGE. [Linux](cellift/LINUX.md) / [Report](cellift/result.md) |
| [ ] | 8 | **JARVIS** | Artix-7 SoC, no unprotected baseline | [x] | [ ] | [x] | [x] | LUTs / FFs from the paper 10,667 / 7,563, netlist 11,544 / 7,484, Yosys 11,532 / 6,920. Verilator 4/4 idle windows. Archived fabric 48.92 kGE, +4.07 ns at 50 MHz. Power unresolved. [Linux](jarvis/LINUX.md) / [Report](jarvis/result.md) |
| [ ] | 9 | **SPEAR-V** | Baseline CVA6 | [ ] | [ ] | [x] | [x] | Verilator 57/63 passed. Six ASID 0 enclave accesses timed out without a target transfer or trap. Reproduced Yosys 38,481 vs. 36,221 cells, mapped area 244.31 vs. 239.77 kGE (+1.89%). [Linux](spearv/LINUX.md) / [Report](spearv/result.md) |
| [x] | 10 | **Cheshire** | Default zero vs. eight CVA6 PMP entries | [x] | [x] | [x] | [x] | Archived reset checks and 16 isolated PMP probes in both simulators. All 3,672 expanded decisions matched in Verilator. Yosys 176,335 vs. 180,822. Provisional archived area 2,110.85 vs. 2,246.32 kGE (+6.42%), worst slack 0.00 vs. -0.04 ns at 200 MHz. [Linux](cheshire/LINUX.md) / [Report](cheshire/result.md) |
| [x] | 11 | **Caliptra** | SHA core vs. controller including core | [x] | [x] | [x] | [x] | Three archived SHA checks. Verilator confirmed 66 cycles, 23 polls and eight cleared words. Slot 3 sweep yielded 144 allowed and 1,152 denied responses. Yosys 1,224 vs. 2,317 cells. Archived area 9.82 vs. 18.86 kGE. [Linux](caliptra/LINUX.md) / [Report](caliptra/result.md) |
| [x] | 12 | **FTR-SE** | Standalone RoT (`PUF_Top` vs `PUF_wrapper`) | [x] | [x] | [x] | [x] | Both modes completed. Enrollment matched for 260 cycles and the logged low 64 bits. Decode differed (30 cycles VCS, 286 Verilator). Verilator extension passed 256 AXI response reads. Yosys 191 vs 590 cells. DC at 100 MHz measured 3.82 kGE core and provisional 3.48 kGE wrapper (LINK-3). [Linux](ftr_se/LINUX.md) / [results](ftr_se/result.md) |

## Partial reproductions

These five experiments are separate from the 12 primary benchmarks. A completed build or a zero simulator exit code alone does not establish functional parity. Each candidate's `bash reproduce.sh all` handles generation.

| # | Design and report | VCS | Verilator | Yosys generic cells | DC SAED 14 nm |
|---|---|---|---|---|---|
| 13 | [HDFI](hdfi/result.md) / [Linux](hdfi/LINUX.md) | 4/4 tag comparisons correct, 0/2 mismatches trapped | Same original results. Extension: 186 controls passed, 186 mismatches flagged, 0 trapped, 186 committed (partial reproduction) | 32,381 | Rocket core only, 45.86 kGE, +9.14 ns at 50 MHz |
| 14 | [CHERI-Crypt](cheri-crypt/result.md) / [Linux](cheri-crypt/LINUX.md) | Control 91 cycles. Encrypted timeout by default, 557 cycles with zero initialization | Control 91 cycles, encrypted 557 cycles. Extension 12/12 including stalls | 240,304 vs. 87,493 with ordered generation. Earlier counts in report | Archived estimates at 100 MHz: 142.07 vs. 393.97 kGE (+177.31%), both 0.00 ns slack. Adapted RTL, external RAM excluded. |
| 15 | [DASICS](dasics/result.md) / [Linux](dasics/LINUX.md) | 1,100/1,100 checker vectors passed | 1,100 original and 2,496 extended checks passed | 19,130 | Standalone checker, 8,415 mapped cells, 8.89 kGE, 3.43 ns delay under a 20 ns constraint, 3.7228 mW estimated total |
| 16 | [RVDFI](rvdfi/result.md) / [Linux](rvdfi/LINUX.md) | 262/262 original buffer comparisons passed | 262/262 original, 22,813/22,815 extended. Two invalidation discrepancies | 21,283 | Load pruning buffer, 34.702 kGE, +6.19 ns at 100 MHz |
| 17 | [Raft](raft/result.md) / [Linux](raft/LINUX.md) | 256/256 original taint updates passed | 256 original and 258,109 extended updates passed | 303 | Taint logic and test wrapper, 0.344 kGE, +7.09 ns at 100 MHz |

RVDFI and Raft use directed inputs to extracted hardware. Compiler instrumentation was inspected in source only. The tests do not establish application coverage or complete policy enforcement.

## Supporting framework

[MEMSEC](memsec_replay/result.md) supports the Servas! evaluation and adds no separate RISC-V design. The GHDL replay experiment was **inconclusive**. All eight AXI responses indicated OKAY despite an internal error on the last beat. Startup errors and an unverified expectation of SLVERR on every beat limit interpretation.
