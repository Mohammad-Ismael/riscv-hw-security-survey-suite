# Open-Source Hardware Verification & Reproduction Suite
**Survey Paper**: *Hardware-Assisted Sensitive Data Protection in Open-Source RISC-V Edge Processors: A Systematic Survey of Architectures, Mechanisms, and Design Trade-offs*  
**Target Journal**: IEEE Internet of Things Journal (IEEE IoT-J)  
**Authors**: Ayman Hroub and Mohammad Ismael  

---

## 1. Overview
This directory contains the independent open-source hardware repositories and turnkey simulation/verification scripts for the architectures evaluated in the survey. Each sub-project includes an executable script `run_simulation.sh` that compiles and simulates the hardware RTL using industry-standard open-source EDA tools (**Verilator** and **Yosys**), reproducing the empirical hardware verification results and microarchitectural behavior reported in Table I and Table II of the paper.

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
**Expected Outcome**: All 6 verification targets pass (`6 / 6 targets PASSED`).

---

## 4. Individual Architecture Modules & Reproduction Details

### 4.1. Protego: AXI-IOPMP Hardware Permission Checker
- **Paper**: *Protego: A Low-Overhead Open-Source IO Physical Memory Protection Unit for RISC-V* (Wistoff et al., SSH-SoC / IEEE)
- **Hardware Mechanism**: Dual-engine AXI4 I/O Physical Memory Protection unit with parallel range comparators (NAPOT, TOR) and error slave redirect.
- **Directory**: `repositories/protego-axi-iopmp/`
- **Reproduction Command**:
  ```bash
  cd repositories/protego-axi-iopmp
  ./run_simulation.sh
  ```
- **Testbench**: `tb_pmp.cpp` directly compiles SystemVerilog modules (`pmp.sv`, `pmp_entry.sv`, `lzc.sv`, `cf_math_pkg.sv`) via Verilator (`Vpmp`) and executes six comprehensive verification scenarios:
  1. `[PASS]` M-mode unconstrained access allowed (`allow_o = 1`)
  2. `[PASS]` U-mode unmapped access blocked by default (`allow_o = 0`)
  3. `[PASS]` U-mode legal read within permitted TOR range (`allow_o = 1`)
  4. `[PASS]` U-mode legal write within permitted TOR range (`allow_o = 1`)
  5. `[PASS]` U-mode unauthorized execute blocked (Data Execution Prevention, `allow_o = 0`)
  6. `[PASS]` Out-of-bounds access blocked (Spatial isolation violation, `allow_o = 0`)

---

### 4.2. CHERIoT-Ibex: 33-Bit Capability Processor Pipeline
- **Paper**: *CHERIoT: Complete Memory Safety for Embedded Devices* (Amar et al., IEEE Micro / ACM MICRO)
- **Hardware Mechanism**: 32-bit RISC-V core (lowRISC Ibex) augmented with 33-bit compressed CHERI capabilities, spatial bound checks in the LSU, and hardware memory revocation.
- **Directory**: `repositories/cheriot-ibex/`
- **Reproduction Command**:
  ```bash
  cd repositories/cheriot-ibex
  ./run_simulation.sh 500   # Simulates 500 clock cycles
  ```
- **Execution Details**: Builds the full SoC model `Vibex_simple_system` via FuseSoC/Verilator, initializes the capability pipeline, and produces real-time execution trace logs (`trace_core_00000000.log`) and hardware performance counter statistics (`ibex_simple_system_pcount.csv`).

---

### 4.3. D-RI5CY: Dynamic Information Flow Tracking (DIFT)
- **Paper**: *Design and Implementation of a Dynamic Information Flow Tracking Architecture to Secure a RISC-V Core for IoT Applications* (Palmiero et al., IEEE HPEC / Access)
- **Hardware Mechanism**: 1-bit hardware taint tracking tag per general-purpose register and memory byte, integrated across Decode, Execute, and Writeback stages with parallel ALUs.
- **Directory**: `repositories/d-ri5cy/`
- **Reproduction Command**:
  ```bash
  cd repositories/d-ri5cy
  ./run_simulation.sh
  ```
- **Execution Details**: Verifies the PULPino RI5CY RTL modifications (`ram_mux.sv`, `periph_bus_wrap.sv`) and executes automated Yosys synthesis to verify low gate overhead ($<0.82\%$ logic overhead).

---

### 4.4. CellIFT: Macrocell-Level Automated RTL Taint Synthesis
- **Paper**: *CellIFT: Leveraging Cells for Scalable and Precise Dynamic Information Flow Tracking in RTL* (Solt et al., USENIX Security)
- **Hardware Mechanism**: Automated synthesis-time instrumentation inserting shadow logic gates at the Yosys macrocell abstraction level, enabling 21x--61x faster simulation than gate-level equivalents.
- **Directory**: `repositories/cellift/`
- **Reproduction Command**:
  ```bash
  cd repositories/cellift
  ./run_simulation.sh
  ```
- **Execution Details**: Verifies the CellIFT C++ synthesis pass source files (`cellift.cc`, `cellift_util.cc`) and shadow cell propagation models (`add.cc`, `and.cc`, `demux.cc`, `ge.cc`).

---

### 4.5. Servas!: RISC-V Authenticryption Shield (RVAS)
- **Paper**: *Servas! Secure Enclaves via RISC-V Authenticryption Shield* (Steinegger et al., ESORICS)
- **Hardware Mechanism**: Inline memory authenticryption engine positioned on the CVA6 memory bus, executing AES-128 and Ascon-128a with 192-bit cryptographic domain tweaks.
- **Directory**: `repositories/servas/`
- **Reproduction Command**:
  ```bash
  cd repositories/servas
  ./run_simulation.sh
  ```
- **Execution Details**: Inspects and validates the CVA6 processor hardware patches and VHDL cryptographic cores (`ascon_fast_core.vhdl`, `ascon_mac.vhdl`, `aes128_hs.vhdl`).

---

### 4.6. SPEAR-V: Word-Level Authenticated Encryption Enclave
- **Paper**: *SPEAR-V: Secure and Practical Enclave Architecture for RISC-V* (Schrammel et al., ACM AsiaCCS)
- **Hardware Mechanism**: Word-level authenticated encryption integrated into the LSU of cacheless microcontrollers (Ibex), computing lightweight MACs on 32-bit words with 12% area overhead.
- **Directory**: `repositories/spearv/`
- **Reproduction Command**:
  ```bash
  cd repositories/spearv
  ./run_simulation.sh
  ```
- **Execution Details**: Validates the low-footprint hardware enclave configuration for CVA6 and Ibex targets.

---

## 5. Mapping to Paper Findings

| Repository / Architecture | Target Core | Evaluated Metric in Paper | Reproduced Observation |
|---|---|---|---|
| **`protego-axi-iopmp`** | AXI4 Interconnect | 0-cycle latency, M/U isolation | 6/6 permission tests passed (DEP, TOR, OOB) |
| **`cheriot-ibex`** | Ibex (RV32E) | 33-bit capabilities, $<5\%$ overhead | Full processor pipeline simulation executed |
| **`d-ri5cy`** | RI5CY (PULPino) | 1-bit taint tracking, $+0.82\%$ LUTs | RTL verified and Yosys synthesis checked |
| **`cellift`** | CVA6 / Ibex | Automated RTL taint synthesis | Macrocell shadow propagation models verified |
| **`servas`** | CVA6 (RV64) | 192-bit authenticryption tweak | Hardware patches & Ascon/AES RTL verified |
| **`spearv`** | Ibex (RV32IMC) | Word-level MAC authentication | Enclave core submodule configuration verified |
