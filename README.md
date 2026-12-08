# Hardware-Assisted Sensitive Data Protection in Open-Source RISC-V Edge Processors — 1-to-1 RTL Parity & ASIC Evaluation

This repository hosts the LaTeX survey manuscript ([`bare_jrnl.tex`](bare_jrnl.tex)) and a **strict 1-to-1 hardware verification & ASIC synthesis suite** ([`benchmarks_1to1/`](benchmarks_1to1/README.md)) evaluating **12 open-source RISC-V security architectures** that distribute synthesizable SystemVerilog, Verilog, or VHDL RTL.

Every evaluated architecture is tested across a unified 4-tool flow:
1. **Synopsys VCS (`T-2022.06-SP2`)** — 4-state cycle-accurate RTL simulation
2. **Verilator (`5.055+`, `--binary --timing`)** — open-source C++ RTL simulation sharing the identical SystemVerilog testbench
3. **Yosys (`0.71+` + `slang`)** — open-source SystemVerilog elaboration and generic RTL cell counting
4. **Synopsys Design Compiler (`O-2018.06-SP5-3`)** — physical ASIC synthesis targeting **SAED 14 nm RVT** (`saed14rvt_base_tt0p8v25c.db`, `0.8 V`, `25 C`, `1 GE = SAEDRVT14_ND2_1 = 0.3108 um^2`)

---

## 1. Evaluated Architectures (12 Open-Source RTL Benchmarks)

Full per-test breakdowns, GitHub provenance links, author-parity matrices, synthesis fairness assessments, and exact scripts are documented in [`benchmarks_1to1/README.md`](benchmarks_1to1/README.md) and each architecture's `result.md`:

| # | Architecture | Security Mechanism / Target | Report & Scripts |
| :---: | :--- | :--- | :--- |
| **1** | **Protego** | AXI4 I/O Physical Memory Protection (`axi_io_pmp`) | [`benchmarks_1to1/protego/result.md`](benchmarks_1to1/protego/result.md) |
| **2** | **CHERIoT-Ibex** | 33-bit CHERI capabilities + `CheriPPLBC` + `CheriTBRE` on Ibex (RV32E) | [`benchmarks_1to1/cheriot_ibex/result.md`](benchmarks_1to1/cheriot_ibex/result.md) |
| **3** | **Donky** | User-space MPK (`CSR_MPK`), `N`-ext trap gate, `Sv39` PTE keys on CVA6 | [`benchmarks_1to1/donky/result.md`](benchmarks_1to1/donky/result.md) |
| **4** | **Servas!** | RVAS enclave CSRs, 134-bit AXI tweaks, `ASCON-128` TEC-Tree MEE (`MEMSEC`) | [`benchmarks_1to1/servas/result.md`](benchmarks_1to1/servas/result.md) |
| **5** | **D-RI5CY** | In-pipeline 1-bit DIFT (`TPR`/`TCR` CSRs) on RI5CY / PULPino | [`benchmarks_1to1/d_ri5cy/result.md`](benchmarks_1to1/d_ri5cy/result.md) |
| **6** | **OpenTitan** | Dual-core lockstep Ibex + 39/32 SECDED ECC + 16-region PMP | [`benchmarks_1to1/opentitan/result.md`](benchmarks_1to1/opentitan/result.md) |
| **7** | **CellIFT** | Macrocell RTL Dynamic Information-Flow Tracking on Ibex | [`benchmarks_1to1/cellift/result.md`](benchmarks_1to1/cellift/result.md) |
| **8** | **JARVIS** | Artix-7 SCA SoC (`jarvisTop` post-Vivado netlist + Dual-MMCM DFS + TRNG) | [`benchmarks_1to1/jarvis/result.md`](benchmarks_1to1/jarvis/result.md) |
| **9** | **SPEAR-V** | Page-granular memory tagging (`MTAG128` CSRs + extended PTW/TLB) on CVA6 | [`benchmarks_1to1/spearv/result.md`](benchmarks_1to1/spearv/result.md) |
| **10** | **Cheshire** | Linux-capable RV64GC CVA6 SoC (`PMP=0` vs. `PMP=8`) | [`benchmarks_1to1/cheshire/result.md`](benchmarks_1to1/cheshire/result.md) |
| **11** | **Caliptra** | AHB-Lite SHA-256 RoT subsystem (`sha256_ctrl` + `ZEROIZE`) | [`benchmarks_1to1/caliptra/result.md`](benchmarks_1to1/caliptra/result.md) |
| **12** | **FTR-SE** | Security Engine PUF/ECC core (`PUF_Top`) + AXI4-Lite `PUF_wrapper` | [`benchmarks_1to1/ftr_se/result.md`](benchmarks_1to1/ftr_se/result.md) |

---

## 2. Prerequisites & Required Tools / Libraries

### 2.1 Operating System & Build Dependencies
- **OS:** Linux (Ubuntu 22.04+ / Debian / RHEL) or Windows 11 with **WSL2**
- **Core Packages:** `build-essential`, `gcc`/`g++` (`>= 11`, C++20/coroutines for Verilator `--timing`), `make`, `python3`, `git`, `cmake`, `flex`, `bison`, `libelf-dev`, `zlib1g-dev`
- You can install baseline Linux packages with the helper script [`repositories/setup_environment.sh`](repositories/setup_environment.sh):
  ```bash
  bash repositories/setup_environment.sh
  ```

### 2.2 Open-Source EDA Toolchain (Verilator & Yosys + `slang`)
All open-source simulations (`verilator/run_verilator.sh`) and RTL elaborations (`yosys/run_yosys.sh`) use **OSS CAD Suite** (which bundles modern **Verilator `>= 5.055`** with `--binary --timing` support and **Yosys `>= 0.71`** with the **`yosys-slang`** SystemVerilog frontend):

```bash
# Install OSS CAD Suite under $HOME/local/oss-cad-suite
mkdir -p "$HOME/local" && cd "$HOME/local"
# Download and extract the latest linux-x64 release from https://github.com/YosysHQ/oss-cad-suite-build/releases
tar -xf oss-cad-suite-linux-x64-*.tgz
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
```

- **Note for `#7 CellIFT`:** Instrumentation requires [`cellift-yosys`](https://github.com/comsec-group/cellift-yosys) (`Yosys 0.48+77` with the `cellift` pass) in addition to `yosys -m slang`.

### 2.3 Commercial Synopsys Toolchain (Optional — For VCS & SAED 14 nm ASIC Flow)
To run `vcs/run_vcs.sh` and `design_compiler/run_dc.sh`:
- **Synopsys VCS** (`T-2022.06-SP2` or compatible)
- **Synopsys Design Compiler** (`O-2018.06-SP5-3` or compatible)
- **SAED 14 nm RVT Standard-Cell Library:** `/usr/synopsys/SAED14_EDK/SAED14nm_EDK_STD_RVT/liberty/nldm/base/saed14rvt_base_tt0p8v25c.db` (`0.8 V`, `25 C`, `ND2_1 = 0.3108 um^2`)
- **Environment variables:**
  ```bash
  export VCS_HOME=/usr/synopsys/vcs/T-2022.06-SP2
  export DC_HOME=/usr/synopsys/syn/O-2018.06-SP5-3
  export PATH="$HOME/local/oss-cad-suite/bin:$VCS_HOME/bin:$DC_HOME/bin:$PATH"
  export LM_LICENSE_FILE="27020@localhost"   # Adjust to your Synopsys license server
  ```

---

## 3. Repository Layout

```text
.
├── bare_jrnl.tex                 # IEEE IoT Journal survey manuscript
├── references.bib                # BibTeX bibliography
├── Papers/                       # Reference PDFs
├── repositories/                 # Upstream RTL submodules & dependency setup scripts
│   ├── setup_environment.sh
│   └── clone_extra_repos.sh
└── benchmarks_1to1/              # 1-to-1 evaluation suite (one folder per architecture)
    ├── README.md                 # Master 12-architecture parity & synthesis tracker
    └── <arch>/
        ├── tb_<arch>.sv          # Shared SystemVerilog testbench (VCS & Verilator)
        ├── vcs/run_vcs.sh        # Synopsys VCS compile & run script
        ├── verilator/run_verilator.sh  # Verilator --binary --timing build & run script
        ├── yosys/run_yosys.sh    # Yosys + slang RTL synthesis script
        ├── design_compiler/      # Synopsys DC scripts (run_dc.sh + synth_*.tcl)
        └── result.md             # 7-section 1-to-1 report (Authors vs. Our VCS/Verilator/DC)
```

---

## 4. Step-by-Step Reproduction Guide (Real-Life Example: `#1 Protego`)

Below is a complete walkthrough to clone the repository, fetch upstream RTL sources, and reproduce **Protego** ([`pulp-platform/axi-io-pmp`](https://github.com/pulp-platform/axi-io-pmp)) end-to-end.

### Step 1 — Clone the Repository & Initialize Upstream RTL Sources
```bash
git clone --recursive https://github.com/Mohammad-Ismael/IEEE-Internet-of-Things-Journal---SEREPA-Survey.git
cd IEEE-Internet-of-Things-Journal---SEREPA-Survey

# If any upstream RTL directory under repositories/ is empty, populate it via:
bash repositories/clone_extra_repos.sh
```

### Step 2 — Configure Your Shell Environment
```bash
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
# If Synopsys tools are installed on your server:
# export PATH="$VCS_HOME/bin:$DC_HOME/bin:$PATH"
# export LM_LICENSE_FILE="27020@localhost"
```

### Step 3 — Run Verilator 1-to-1 Author-Parity Simulation (Open-Source)
```bash
cd benchmarks_1to1/protego
bash verilator/run_verilator.sh
```
This compiles [`repositories/protego-axi-iopmp`](repositories/protego-axi-iopmp) with [`benchmarks_1to1/protego/tb_protego.sv`](benchmarks_1to1/protego/tb_protego.sv) using `verilator --binary --timing` and executes all **6 author-parity tests** (`T1` granularity, `T2` NAPOT bounds, `T3` 16/16 priority arbitration, `T4` 9/9 RW sizes & bursts, `T5` Listing 1 DMA Allow, `T6` Listing 1 DMA Block). Expected tail output:
```text
[PASS] T1: Granularity (4 KiB=1, 8 KiB=1, misaligned=0)
[PASS] T2: Bounds (inside=1, outside=0, crossing=0)
[PASS] T3: Priority (16/16 slot winners matched)
[PASS] T4: Write/Read sizes & bursts (9/9 transactions matched)
[PASS] T5: Listing 1 DMA Allow (BRESP=OKAY, mem=0xCAFEBABE, 0-cycle stall)
[PASS] T6: Listing 1 DMA Block (BRESP=SLVERR, mem preserved, RRESP=SLVERR)
[VERDICT] PASS: All 6 Protego author-parity suites passed with 0 errors.
```

### Step 4 — Run Synopsys VCS 1-to-1 Simulation (Commercial)
```bash
bash vcs/run_vcs.sh
```
Uses the exact same [`tb_protego.sv`](benchmarks_1to1/protego/tb_protego.sv) in 4-state `vcs -full64 -sverilog` and writes [`vcs_sim.log`](benchmarks_1to1/protego/vcs/run_vcs.sh) with bit-exact `0`-error parity across all 6 tests.

### Step 5 — Run Yosys Generic Synthesis & Synopsys Design Compiler (SAED 14 nm)
```bash
# Open-source Yosys + slang RTL cell count:
bash yosys/run_yosys.sh

# Commercial Synopsys Design Compiler SAED 14 nm RVT @ 700 ps (1.4 GHz):
bash design_compiler/run_dc.sh
```
`run_dc.sh` runs [`synth_protego.tcl`](benchmarks_1to1/protego/design_compiler/synth_protego.tcl) (`compile_ultra -no_autoungroup`) and prints the SAED 14 nm hierarchical area summary (`62.04 kGE`, `19,283.45 um^2`) along with `timing.rpt` and `power.rpt`. Compare all measured numbers directly against [`benchmarks_1to1/protego/result.md`](benchmarks_1to1/protego/result.md).

### Step 6 — Run Any Other Architecture
Every architecture under `benchmarks_1to1/<arch>/` follows the exact same 4-script convention (`vcs/run_vcs.sh`, `verilator/run_verilator.sh`, `yosys/run_yosys.sh`, `design_compiler/run_dc.sh`).
