# 1-to-1 Hardware Benchmark & Comparison Tracker

**Environment:** `BZU_Account` (`synopsys.stbzu.edu`) — Synopsys VCS `T-2022.06-SP2`, Design Compiler `O-2018.06-SP5-3`, Fusion Compiler `V-2023.12`, Verilator `v5.008` / `v5.032`, Yosys `0.52` (local WSL), SAED 14nm (`saed14slvt_ff0p7v25c.db`).

Each architecture folder (`benchmarks_1to1/<arch>/`) contains:
- `verilator/` — cycle-accurate simulation script & testbench
- `vcs/` — Synopsys VCS simulation script & testbench
- `yosys/` — Yosys gate-level synthesis script
- `design_compiler/` (or `fusion_compiler/`) — Synopsys ASIC synthesis script (SAED 14nm)
- `result.md` — full scripts, measured PPA & simulation outputs, and 1-to-1 comparison against the unmodified baseline and published paper claims.

---

## Primary Open-Source Architectures (16 Total)

| Done | # | Architecture | Baseline Compared Against | Verilator | VCS | Yosys | DC / FC (14nm) | Key Findings / 1-to-1 Summary |
| :---: | :---: | :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| [ ] | 1 | **Protego** | Unprotected AXI4 crossbar | [ ] | [ ] | [ ] | [ ] | *Pending 1-to-1 run* |
| [ ] | 2 | **CHERIoT-Ibex** | Unmodified Ibex (RV32E) | [ ] | [ ] | [ ] | [ ] | *Pending 1-to-1 run* |
| [ ] | 3 | **Donky** | Unmodified Ariane/CVA6 (RV64) | [ ] | [ ] | [ ] | [ ] | *Pending 1-to-1 run* |
| [ ] | 4 | **Timber-V** | Unmodified Spike / baseline run | [ ] | N/A | N/A | N/A | *Spike ISA simulator model (C++), non-RTL* |
| [ ] | 5 | **Servas!** | Unmodified CVA6 SoC (RV64) | [ ] | [ ] | [ ] | [ ] | *Pending 1-to-1 run* |
| [ ] | 6 | **D-RI5CY** | Unmodified RI5CY / PULPino | [ ] | [ ] | [ ] | [ ] | *Pending 1-to-1 run* |
| [ ] | 7 | **Raft** | Unmodified Rocket (RV64) | [ ] | [ ] | [ ] | [ ] | *Pending 1-to-1 run* |
| [ ] | 8 | **OpenTitan** | Standalone RoT (Dual-Ibex) | [ ] | [ ] | [ ] | [ ] | *Pending 1-to-1 run* |
| [ ] | 9 | **HDFI** | Unmodified Rocket (RV64) | [ ] | [ ] | [ ] | [ ] | *Pending 1-to-1 run* |
| [ ] | 10 | **CellIFT** | CVA6 / Ibex RTL | [ ] | [ ] | [ ] | [ ] | *Pending 1-to-1 run* |
| [ ] | 11 | **CHERI-Flute** | Unmodified Flute (RV64) | [ ] | [ ] | [ ] | [ ] | *Bluespec BSV source (requires `bsc`)* |
| [ ] | 12 | **JARVIS** | Unprotected CVA6 SoC | [ ] | [ ] | [ ] | [ ] | *Pending 1-to-1 run* |
| [ ] | 13 | **SPEAR-V** | Unmodified CVA6 (RV64) | [ ] | [ ] | [ ] | [ ] | *Pending 1-to-1 run* |
| [ ] | 14 | **Cheshire** | Unprotected CVA6 SoC | [ ] | [ ] | [ ] | [ ] | *Pending 1-to-1 run* |
| [ ] | 15 | **Caliptra** | Standalone RoT Subsystem | [ ] | [ ] | [ ] | [ ] | *Pending 1-to-1 run* |
| [ ] | 16 | **FTR-SE** | Standalone RoT (`PUF_Top` / Ariane) | [ ] | [ ] | [ ] | [ ] | *Pending 1-to-1 run* |