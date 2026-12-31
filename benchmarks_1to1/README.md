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
| [x] | 1 | **Protego** | Unprotected AXI4 crossbar | [x] | [x] | [x] | [x] | VCS & Verilator 6/6 author-parity PASS (`granularity=4096 B`, `bounds`, `16/16 prio`, `9/9 RW/burst`, Listing 1 DMA allow/block `SLVERR`, `0` errors); Yosys `36,006` cells (`1,198` FFs); DC SAED14 RVT (700 ps): **62.04 kGE** (`19,283.45 um^2`), WNS `-0.11 ns`, `13.87 mW`. See [`protego/result.md`](protego/result.md) |
| [x] | 2 | **CHERIoT-Ibex** | Unmodified Ibex (RV32E) | [x] | [x] | [x] | [x] | VCS & Verilator 5/5 author-parity PASS (`auipc+lw`/untagged `sw` trap, `CSetBounds` 4B trap, `CheriPPLBC` load filter, `CheriTBRE` revoker sweep, `instr_stream_example.vhx`; CoreMark/RTOS `N/A` without `cheriot-llvm`); Yosys `40,140` cells (`3,225` FFs); DC SAED14 RVT (300 MHz): **45.51 kGE** (`14,145.48 um^2`), WNS `-2.43 ns`, `4.98 mW`. See [`cheriot_ibex/result.md`](cheriot_ibex/result.md) |
| [x] | 3 | **Donky** | Unmodified Ariane/CVA6 (RV64) | [x] | [x] | [x] | [x] | **3/3 HW parity PASS** (`CSR_MPK` `0x046`=`0x5`, `N`-ext `utvec` trap `0xd0`, `Sv39` `MPKEY_MISMATCH_FAULT` cause `14`, `0` errors) in **Our VCS** (`0.480 s` CPU, `33.305 us`) & **Our Verilator** (`26.720 s` bld, `0.084 s` sim); Yosys `29,844` cells; DC SAED14 RVT (`50 MHz`, SRAM BB): **215.54 kGE** (`66,988.86 um^2`), WNS `+1.31 ns` (MET), `2.45 mW`. See [`donky/result.md`](donky/result.md) |
| [x] | 4 | **Servas!** | Unmodified CVA6 SoC (RV64) | [x] | [x] | [x] | [x] | **4/4 HW parity PASS** (`CSR_E_MSID_0` `0x7c2`=`0x5`, `MRange`+`STWEAK` `aw.user`, OOB `aw.user==0`, `LTWEAK` `ar.user`, `0` errors) in **Our VCS** (`0.340 s` CPU, `3.385 us`) & **Our Verilator** (`37.432 s` bld, `0.011 s` sim); Yosys `38,466` cells; DC SAED14 RVT (`50 MHz`, SRAM/BRAM BB): `servas_top` **277.06 kGE** (WNS `+1.88 ns`, `3.16 mW`) + `memsec_tectree_ascon` **89.07 kGE** (WNS `+6.94 ns`, `0.81 mW`). See [`servas/result.md`](servas/result.md) |
| [x] | 5 | **D-RI5CY** | Unmodified RI5CY / PULPino | [x] | [x] | [x] | [x] | **4/4 HW parity PASS** (`TPR` `0x700`=`0xa8a2`, ALU tag prop `0x41->0x42`, `TCR` `0x701`=`0x100000` clean store, tainted-pointer trap `0xee` bypass `0`, `0` errors) in **Our VCS** (`0.320 s` CPU, `465 ns`) & **Our Verilator** (`11.331 s` bld, `0.001 s` sim); Yosys `41,561` cells; DC SAED14 RVT (`50 MHz`): **34.05 kGE** vs. **33.00 kGE** = **+3.18% core-only**. See [`d_ri5cy/result.md`](d_ri5cy/result.md) |
| [x] | 6 | **OpenTitan** | Unprotected Single-Ibex | [x] | [x] | [x] | [x] | **3/3 HW parity PASS** (Lockstep clean `0x5a`, 16-region PMP `mcause=7` trap `pmp_bypass=0`, 1-bit SECDED `alert_major_bus_o=1`, `0` errors) in **Our VCS** (`0.320 s` CPU, `475 ns`) & **Our Verilator** (`13.416 s` bld, `0.001 s` sim); Yosys `91,199` cells; DC SAED14 RVT (`500 MHz`): **84.35 kGE** vs. **20.08 kGE** = **4.20x**. See [`opentitan/result.md`](opentitan/result.md) |
| [x] | 7 | **CellIFT** | Baseline Ibex (RV32) | [x] | [x] | [x] | [x] | **4/4 precision parity PASS** (clean `0x5a` `t0=0`, carry `0x1235` `t0=0x1ff`, `andi 0` sanitize `t0=0`, tainted ptr `addr_t0=0x1c`/`wdata_t0=0`, `0` errors) in **Our VCS** (`0.300 s` CPU, `225 ns`) & **Our Verilator** (`36.247 s` bld, `0.001 s` sim); Yosys `83,710` vs. `17,470` cells; DC SAED14 RVT (`100 MHz`): **54.38 kGE** vs. **17.06 kGE** = **3.19x**. See [`cellift/result.md`](cellift/result.md) |
| [x] | 8 | **JARVIS** | Artix-7 SoC (`jarvisTop`, *post-Vivado netlist*) | [x] | [x] | [x] | [x] | *Disclaimer: Upstream releases only post-Vivado Artix-7 netlist (`jarvisTop_synth.v`), not pre-synthesis RTL, and provides no unmodified baseline delta.* **2/2 netlist parity PASS** (`sysUartTx=1`, `TRIGGER_PIN_0=0`, `glitch_cnt=0` @ `50 MHz`, `0` errors) in **Our VCS** (`1.130 s` CPU, `5.190 us`) & **Our Verilator** (`389.371 s` bld, `0.058 s` sim); Yosys `11,532` LUTs / `7,484` FFs; DC SAED14 RVT (`50 MHz`, macros BB): **48.92 kGE** (`15,203.71 um^2`, WNS `+4.07 ns`, `37.79 mW`). See [`jarvis/result.md`](jarvis/result.md) |
| [x] | 9 | **SPEAR-V** | Unmodified CVA6 (RV64) | [x] | [x] | [x] | [x] | **3/3 HW parity PASS** (`CSR_U_TAG_SIZE=128`, `CSR_U_TAG_MODE=3`, `CSR_U_TAG_STORAGE_BASE=0x10010000`, AXI `0x5a`, `0` errors) in **Our VCS** (`0.350 s` CPU, `6.270 us`) & **Our Verilator** (`28.705 s` bld, `0.007 s` sim); Yosys `38,481` vs. `36,221` cells (`+6.24%`); DC SAED14 RVT (`50 MHz`, SRAM BB): **244.31 kGE** vs. **239.77 kGE** = **`+1.89%`** (`+1.71%` FFs). See [`spearv/result.md`](spearv/result.md) |
| [x] | 10 | **Cheshire** | Unprotected CVA6 SoC | [x] | [x] | [x] | [x] | **2/2 SoC parity PASS** (`200` cyc `PMP=0` vs `PMP=8`, `dbg=0`, `uart=1`, `0` errors) in **Our VCS** (`3.510 s` CPU, `1.048 us`) & **Our Verilator** (`459.836 s` bld, `0.075 s` sim); Yosys `176,334` vs `180,821` cells (`+2.54%`); DC SAED14 RVT (`200 MHz`, Base): **2,110.85 kGE** (`WNS 0.00 ns`). See [`cheshire/result.md`](cheshire/result.md) |
| [x] | 11 | **Caliptra** | Standalone RoT Subsystem (`sha256_core` vs `sha256_ctrl`) | [x] | [x] | [x] | [x] | **3/3 NIST/RoT parity PASS** (`sha256_core` `"abc"` `66` cyc + `zeroize`, `sha256_ctrl` AHB `23` polls + `ZEROIZE`, `0` errors) in **Our VCS** (`0.340 s` CPU, `1.153 us`) & **Our Verilator** (`11.220 s` bld, `0.001 s` sim); Yosys `1,224` vs `2,317` cells; DC SAED14 RVT (`200 MHz`): **9.82 kGE** vs **18.86 kGE** (**+92.16%**, WNS `+0.01 ns`). See [`caliptra/result.md`](caliptra/result.md) |
| [x] | 12 | **FTR-SE** | Standalone RoT (`PUF_Top` vs `PUF_wrapper`) | [x] | [x] | [x] | [x] | **2/2 PUF parity PASS** (`Enroll` `260` cyc `0x395720baf8ddec05` exact; `ECC Decode` `30` cyc VCS / `286` cyc Verilator, `0` errors) in **Our VCS** (`0.330 s` CPU, `3.045 us`) & **Our Verilator** (`11.737 s` bld, `0.001 s` sim); Yosys `191` vs `590` cells; DC SAED14 RVT (`100 MHz`): `PUF_Top` **3.82 kGE** + `PUF_wrapper` **3.48 kGE** (`LINK-3` documented). See [`ftr_se/result.md`](ftr_se/result.md) |

## Partial reproductions

These five experiments are separate from the 12 primary benchmarks. A completed build or a zero simulator exit code alone does not establish functional parity. Run each candidate's `generate.sh` before its tool scripts.

| # | Design and report | VCS | Verilator | Yosys generic cells | DC SAED 14 nm |
|---|---|---|---|---|---|
| 13 | [HDFI](hdfi/result.md) | 4/4 tag comparisons correct, 0/2 mismatches trapped | Same as VCS | 32,381 | Rocket core only, 45.86 kGE, +9.14 ns at 50 MHz |
| 14 | [CHERI-Crypt](cheri-crypt/result.md) | Control 91 cycles. Encrypted timeout by default, 557 cycles with zero initialization | Control 91 cycles, encrypted 557 cycles | 240,302 vs. 87,497 for CHERI-Proteus | Pending verification |
| 15 | [DASICS](dasics/result.md) | 1,100/1,100 checker vectors passed | Same as VCS | 19,130 | Standalone checker, 8.89 kGE, 3.43 ns input-to-output delay under a 20 ns constraint |
| 16 | [RVDFI](rvdfi/result.md) | 262/262 buffer comparisons passed | Same as VCS | 21,283 | Load pruning buffer, 34.702 kGE, +6.19 ns at 100 MHz |
| 17 | [Raft](raft/result.md) | 256/256 taint updates passed | Same as VCS | 303 | Taint logic and test wrapper, 0.344 kGE, +7.09 ns at 100 MHz |

RVDFI and Raft use directed inputs to extracted hardware. Compiler instrumentation was inspected in source only. The tests do not establish application coverage or complete policy enforcement.

## Supporting framework

[MEMSEC](memsec_replay/result.md) supports the Servas! evaluation and adds no separate RISC-V design. The GHDL replay experiment was **inconclusive**. All eight AXI responses indicated OKAY despite an internal error on the last beat. Startup errors and an unverified expectation of SLVERR on every beat limit interpretation.
