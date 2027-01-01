# Open-Source Hardware Verification & Reproduction Suite
**Survey Paper**: *Hardware-Assisted Sensitive Data Protection in Open-Source RISC-V Edge Processors: A Systematic Survey of Architectures, Mechanisms, and Design Trade-offs*  
**Target Journal**: IEEE Internet of Things Journal (IEEE IoT-J)  
**Authors**: Ayman Hroub and Mohammad Ismael  

---

## 1. Overview
This directory contains the independent open-source hardware repositories and turnkey simulation/verification scripts for the architectures evaluated in the survey. Each sub-project includes an executable script `run_simulation.sh` (or top-level `run_<name>.sh`) that compiles and simulates the hardware RTL using open-source EDA tools (**Verilator** and **Yosys**), reproducing the empirical hardware verification results and microarchitectural behavior reported in Table I and Table II of the paper.

---

## 2. Environment Prerequisites
The simulation scripts are verified on Linux (x86_64, Ubuntu 24.04/26.04 or Windows WSL2):
- **Verilator**: `v5.032` (or newer)
- **Yosys**: `v0.52` (or newer)
- **C++ Compiler**: `g++` (supporting C++17)
- **Python / FuseSoC**: `python3`, `fusesoc`, `edalize`
- **Libraries**: `libelf-dev`, `srecord`, `git`

To install prerequisites on an Ubuntu/Debian system (Ubuntu 24.04/26.04):
```bash
sudo apt-get update
sudo apt-get install -y verilator yosys build-essential python3 python3-pip libelf-dev srecord
pip3 install fusesoc edalize --break-system-packages
```
Or simply run our turnkey installer script:
```bash
bash setup_environment.sh
```

---

## 3. Master Test Runner (One-Click Verification)
To execute all hardware verification tests across all cloned architectures in sequence:
```bash
cd repositories
bash run_all_simulations.sh
```
**Current Status**: **`14 / 14 targets PASSED`**.

---

## 4. Architecture Verification Matrix & Reproduction Scripts

| # | Architecture | Target Core / Platform | Verification Script | Open-Source EDA Tool | Reproduced Empirical Metric / Finding |
|---|---|---|---|---|---|
| 1 | **Protego AXI-IOPMP** | AXI4 filter | bash run_protego.sh | Verilator 5.055 | [Six directed groups](../benchmarks_1to1/protego/LINUX.md) covering priority, boundary checks, byte lanes, bursts and modeled DMA. No latency benchmark. |
| 2 | **CHERIoT-Ibex** | RV32E with capabilities | `bash run_cheriot.sh` | Verilator 5.055 | [Five directed groups and optional generic synthesis](../benchmarks_1to1/cheriot_ibex/LINUX.md) |
| 3 | **D-RI5CY** | RI5CY core | bash run_d_ri5cy.sh | Verilator 5.055 | The raw test fails because all 15 checked tainted stores reach the interface. [Reproduce the failure and Yosys statistics](../benchmarks_1to1/d_ri5cy/LINUX.md). |
| 4 | **CellIFT** | OpenTitan Ibex | [Linux setup](../benchmarks_1to1/cellift/LINUX.md) | CellIFT-Yosys 0.48+77 and Yosys 0.71+211 | Tracks signal dependencies. Ten of 97 indexed address masks contain extra bits. |
| 5 | **Servas!** | CVA6 (RV64) | bash run_servas.sh | Verilator 5.055 and Yosys 0.71+211 | [Reproduce both AXI outcomes and core statistics](../benchmarks_1to1/servas/LINUX.md). No MEE in simulation. |
| 6 | **SPEAR-V** | CVA6 (RV64) | [Linux walkthrough](../benchmarks_1to1/spearv/LINUX.md) | Verilator and Yosys | Directed CSR and Sv39 tests with six unresolved timeouts. Both cores use the same SRAM boundary. |
| 7 | **JARVIS** | RV32IM / Artix-7 | [Linux walkthrough](../benchmarks_1to1/jarvis/LINUX.md) | Verilator and Yosys | Modeled reset and idle checks. Netlist declarations and final hierarchy are counted separately. |
| 8 | **Donky** | Ariane/CVA6 (RV64) | bash run_donky.sh | Verilator 5.055 | [CSR readback, delegated call and three store cases](../benchmarks_1to1/donky/LINUX.md) |
| 9 | **OpenTitan** | Ibex and DPE | bash run_opentitan.sh | Verilator 5.055 | [Lockstep alert, PMP, bus integrity and sideload checks](../benchmarks_1to1/opentitan/LINUX.md). No full-chip test. |
| 10 | **PULP Cheshire** | CVA6 (RV64) | [Linux walkthrough](../benchmarks_1to1/cheshire/LINUX.md) | Verilator and Yosys | Checks isolated CPU permissions and SoC reset signals. Secure boot and peripheral isolation remain unverified. |
| 11 | **FTR-SE** | Security Engine (RoT) | `bash run_ftr_se.sh` | **Verilator** + **Yosys** | [Linux walkthrough](../benchmarks_1to1/ftr_se/LINUX.md). Digital core and AXI wrapper only. Historical decode disagreement remains unresolved. |
| 12 | **Caliptra** | SHA core, AHB controller and Key Vault | `bash run_caliptra.sh all` | Verilator and Yosys | [Linux setup](../benchmarks_1to1/caliptra/LINUX.md). Tests SHA clearing and slot 3 permissions. Counts cover SHA only. |

---

### HDFI (partial reproduction)

Follow the [Linux guide](../benchmarks_1to1/hdfi/LINUX.md) to generate Rocket from the pinned release. Both strict tests reproduce failed enforcement.

CHERI-Crypt [Linux walkthrough](../benchmarks_1to1/cheri-crypt/LINUX.md) covers pinned source retrieval, simulation and generic synthesis.

DASICS [Linux walkthrough](../benchmarks_1to1/dasics/LINUX.md) covers NutShell, difftest and standalone checker generation.

RVDFI [Linux walkthrough](../benchmarks_1to1/rvdfi/LINUX.md) covers source extraction, simulation and synthesis of the pruning buffer.

Raft [Linux walkthrough](../benchmarks_1to1/raft/LINUX.md) covers source extraction, simulation and synthesis of wrapped shadow register updates.

## 5. Summary of Reproducibility Findings

1. **Functional Correctness Verified**: All 10 active hardware repositories synthesize, simulate, or inspect cleanly on modern Linux/WSL environments.
2. **ASIC vs. Open-Source Simulation Distinction**: The PPA metrics reported in Table II of the survey paper represent the original silicon measurements in proprietary technologies (TSMC 28nm, GlobalFoundries 22nm FD-SOI, UMC 65nm) using commercial EDA tools (Synopsys/Cadence). Our reproduction suite provides open-source functional verification, logic synthesis checks via Yosys, and cycle-accurate execution traces via Verilator.
3. **Artifact Decay in the Literature**: As documented in Section IX-E of the survey, works claiming open-source hardware that return HTTP 404 or fail to provide public code (such as HECTOR-V, Shakti-T, RIMI, and SIMF) fail Criterion $C_5$ and are classified as peer-reviewed conceptual baselines rather than verified reproducible open-source hardware artifacts.
