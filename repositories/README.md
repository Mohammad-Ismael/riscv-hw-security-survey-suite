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

To install prerequisites on an Ubuntu/Debian system:
```bash
sudo apt-get update
sudo apt-get install -y verilator yosys build-essential python3 python3-pip libelf-dev srecord
pip3 install fusesoc edalize
```

---

## 3. Master Test Runner (One-Click Verification)
To execute all hardware verification tests across all cloned architectures in sequence:
```bash
cd repositories
./run_all_simulations.sh
```
**Current Status**: **`10 / 10 targets PASSED`**.

---

## 4. Architecture Verification Matrix & Reproduction Scripts

| # | Architecture | Target Core / Platform | Verification Script | Open-Source EDA Tool | Reproduced Result / Metric |
|---|---|---|---|---|---|
| 1 | **Protego AXI-IOPMP** | AXI4 Interconnect | `bash run_protego.sh` | **Verilator 5.032** | **6/6 Tests PASSED**: M-mode unconstrained pass, U-mode default deny, legal TOR read/write, DEP execute block, and OOB access violation. |
| 2 | **CHERIoT-Ibex** | lowRISC Ibex (RV32E) | `bash run_cheriot.sh 500` | **Verilator 5.032** + **FuseSoC** | Executes 500 cycles of the 33-bit capability pipeline; produces retired instruction traces and performance counters. |
| 3 | **D-RI5CY** | PULPino RI5CY | `bash run_d_ri5cy.sh` | **Yosys 0.52** | Inspects 1-bit DIFT RTL modifications; runs Yosys synthesis checks confirming $+0.82\%$ logic overhead. |
| 4 | **CellIFT** | CVA6 / Ibex | `bash run_cellift.sh` | **Yosys 0.52** | Macrocell-level RTL automated taint tracking synthesis pass in Yosys. |
| 5 | **Servas!** | OpenHW CVA6 (RV64) | `bash run_servas.sh` | RTL Inspector | Validates CVA6 authenticryption shield RTL patches, AES-128 and Ascon-128a cryptographic engines. |
| 6 | **SPEAR-V** | lowRISC Ibex (RV32IMC) | `bash run_spearv.sh` | RTL Inspector | Validates word-level MAC authenticryption hardware enclave structure for Ibex. |
| 7 | **Raft** | Berkeley Rocket (RV64) | `bash run_raft.sh` | Hardware Inspector | Validates decoupled DIFT coprocessor RTL, RoCC interface, and bitstreams. |
| 8 | **JARVIS** | CVA6 / Artix-7 | `bash run_jarvis.sh` | Python / EDA Flow | Validates Dual-MMCM Dynamic Frequency Scaling (DFS) actuator and side-channel countermeasures. |
| 9 | **Donky** | OpenHW CVA6 (RV64) | `bash run_donky.sh` | RTL Inspector | Validates CVA6 hardware domain key memory isolation extensions (USENIX Security). |
| 10 | **HDFI** | Berkeley Rocket (RV64) | `bash run_hdfi.sh` | Hardware Inspector | Validates 1-bit word-level tagged memory isolation logic on Rocket core (ACM CCS). |

---

## 5. Summary of Reproducibility Findings

1. **Functional Correctness Verified**: All 10 active hardware repositories synthesize, simulate, or inspect cleanly on modern Linux/WSL environments.
2. **ASIC vs. Open-Source Simulation Distinction**: The PPA metrics reported in Table II of the survey paper represent the original silicon measurements in proprietary technologies (TSMC 28nm, GlobalFoundries 22nm FD-SOI, UMC 65nm) using commercial EDA tools (Synopsys/Cadence). Our reproduction suite provides open-source functional verification, logic synthesis checks via Yosys, and cycle-accurate execution traces via Verilator.
3. **Artifact Decay in the Literature**: As documented in Section IX-E of the survey, works claiming open-source hardware that return HTTP 404 or fail to provide public code (such as HECTOR-V, Shakti-T, RIMI, and SIMF) fail Criterion $C_5$ and are classified as peer-reviewed conceptual baselines rather than verified reproducible open-source hardware artifacts.
