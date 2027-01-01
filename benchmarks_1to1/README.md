# 1-to-1 Hardware Benchmark & Comparison Tracker

**Environment:** `BZU_Account` (`synopsys.stbzu.edu`) — Synopsys VCS `T-2022.06-SP2`, Design Compiler `O-2018.06-SP5-3`, Verilator `5.055`, Yosys `0.71+211` (`slang` frontend), SAED 14 nm RVT (`saed14rvt_base_tt0p8v25c.db`, `1 GE = 0.3108 um^2`).

Each architecture folder (`benchmarks_1to1/<arch>/`) contains:
- `verilator/` — executable `.sh` script (`run_verilator.sh`) + testbench
- `vcs/` — executable `.sh` script (`run_vcs.sh`) + testbench
- `yosys/` — executable `.sh` script (`run_yosys.sh`) for gate-level synthesis
- `design_compiler/` (or `fusion_compiler/`) — executable `.sh` script (`run_dc.sh` / `run_fc.sh`) + TCL script targeting SAED 14nm
- `result.md` — authors' published setup & numbers, our 1-to-1 simulation/synthesis results, discrepancy comments, and exact scripts.

---

## General Rules (Definition of Done for Every Paper)

1. **Read the Primary Paper:** Extract the authors' exact baseline, configuration, security claims, and published PPA values (area, $F_{\max}$, latency/cycles, power, memory).
2. **Run Independent Simulation & Synthesis via `.sh` Scripts:**
   - **Simulation:** Run both `verilator/run_verilator.sh` and `vcs/run_vcs.sh` (verifying functional & security behavior, cycle counts, and traps).
   - **Synthesis:** Run both `yosys/run_yosys.sh` (open-source generic cells) and `design_compiler/run_dc.sh` (Synopsys ASIC synthesis on SAED 14nm, comparing **unmodified baseline vs. security-extended design** 1-to-1).
3. **Document Everything in `result.md`:** Record the authors' values vs. our measured values, comment on why they match or differ (e.g., 14nm SAED vs. 22nm FD-SOI, submodule vs. full SoC), and include the exact scripts used.
4. **Mark `[x]` Only When Complete:** Update the tracker table below with `[x]` and a concise 1-to-1 finding only after all scripts run and `result.md` is verified.

---

## Primary Open-Source Architectures (12 (System)Verilog / VHDL RTL + Netlist)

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
| [x] | 11 | **Caliptra** | Standalone RoT Subsystem (`sha256_core` vs `sha256_ctrl`) | [x] | [x] | [x] | [x] | **3/3 archived SHA checks PASS** (`sha256_core` `"abc"` `66` cyc + `zeroize`, `sha256_ctrl` AHB `23` polls + `ZEROIZE`, `0` errors) in **Our VCS** (`0.340 s` CPU, `1.153 us`) & **Our Verilator** (`11.220 s` bld, `0.001 s` sim); Yosys `1,224` vs `2,317` cells; DC SAED14 RVT (`200 MHz`): **9.82 kGE** vs **18.86 kGE** (**+92.16%**, WNS `0.00 ns`). Verilator extension PASS (8 digest words, slot 3 permissions and clear). See [`caliptra/result.md`](caliptra/result.md) |
| [x] | 12 | **FTR-SE** | Standalone RoT (`PUF_Top` vs `PUF_wrapper`) | [x] | [x] | [x] | [x] | Both modes completed. Enrollment matched for 260 cycles and the logged low 64 bits. Decode differed (30 cycles VCS, 286 Verilator). Verilator extension passed 256 AXI response reads. Yosys 191 vs 590 cells. DC at 100 MHz measured 3.82 kGE core and provisional 3.48 kGE wrapper (LINK-3). See [results](ftr_se/result.md) |

## Partial reproductions

These five experiments are separate from the 12 primary benchmarks. A completed build or a zero simulator exit code alone does not establish functional parity. Run each candidate's `generate.sh` before its tool scripts.

| # | Design and report | VCS | Verilator | Yosys generic cells | DC SAED 14 nm |
|---|---|---|---|---|---|
| 13 | [HDFI](hdfi/result.md) | 4/4 tag comparisons correct, 0/2 mismatches trapped | Same original results. Extension: 186 controls passed, 186 mismatches flagged, 0 trapped, 186 committed (partial reproduction) | 32,381 | Rocket core only, 45.86 kGE, +9.14 ns at 50 MHz |
| 14 | [CHERI-Crypt](cheri-crypt/result.md) | Control 91 cycles. Encrypted timeout by default, 557 cycles with zero initialization | Control 91 cycles, encrypted 557 cycles. Extension 12/12 including stalls | 240,302 vs. 87,497 for CHERI-Proteus | Archived estimates at 100 MHz: 142.07 vs. 393.97 kGE (+177.31%), both 0.00 ns slack. Adapted RTL, external RAM excluded. |
| 15 | [DASICS](dasics/result.md) | 1,100/1,100 checker vectors passed | 1,100 original and 2,496 extended checks passed | 19,130 | Standalone checker, 8,415 mapped cells, 8.89 kGE, 3.43 ns delay under a 20 ns constraint, 3.7228 mW estimated total |
| 16 | [RVDFI](rvdfi/result.md) | 262/262 original buffer comparisons passed | 262/262 original, 22,813/22,815 extended. Two invalidation discrepancies | 21,283 | Load pruning buffer, 34.702 kGE, +6.19 ns at 100 MHz |
| 17 | [Raft](raft/result.md) | 256/256 original taint updates passed | 256 original and 258,109 extended updates passed | 303 | Taint logic and test wrapper, 0.344 kGE, +7.09 ns at 100 MHz |

RVDFI and Raft use directed inputs to extracted hardware. Compiler instrumentation was inspected in source only. The tests do not establish application coverage or complete policy enforcement.

## Supporting framework

[MEMSEC](memsec_replay/result.md) supports the Servas! evaluation and adds no separate RISC-V design. The GHDL replay experiment was **inconclusive**. All eight AXI responses indicated OKAY despite an internal error on the last beat. Startup errors and an unverified expectation of SLVERR on every beat limit interpretation.
