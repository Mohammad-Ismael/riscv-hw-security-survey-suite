# Hardware-Assisted Sensitive Data Protection in Open-Source RISC-V Processors: A Survey and Empirical Evaluation

Use the current LaTeX and bibliography to build the survey. The tracked PDF is an earlier version. Use the [publication index](Papers/README.md) for external sources. See [publication and reuse notes](PUBLICATION_REVIEW.md) before redistributing any repository material.

This repository supports a technical survey of **17 cases** (15 processor or subsystem designs and two evaluation platforms) for embedded, IoT and edge systems. The [benchmark tracker](benchmarks_1to1/README.md) separates 12 primary benchmarks from five partial reproductions. Each report distinguishes published results from local observations and describes the tested hardware boundary. A passing component test alone does not establish system-level enforcement.

See the [evidence matrix and archived measurements](EVIDENCE.md) and [submission roadmap](SUBMISSION_ROADMAP.md).

The primary evaluation uses four tools. Archived VCS results cover the original tests. Later Verilator extensions have separate results and may use different harnesses.
1. **Synopsys VCS (`T-2022.06-SP2`)** — 4-state cycle-accurate RTL simulation
2. **Verilator (`5.055+`, `--binary --timing`)** — open-source C++ RTL simulation with original and extended directed tests
3. **Yosys (`0.71+` + `slang`)** — open-source SystemVerilog elaboration and generic RTL cell counting
4. **Synopsys Design Compiler (`O-2018.06-SP5-3`)** — ASIC logic synthesis targeting **SAED 14 nm RVT** (`saed14rvt_base_tt0p8v25c.db`, `0.8 V`, `25 C`, `1 GE = SAEDRVT14_ND2_1 = 0.3108 um^2`)

---

## 1. Evaluated architectures

### Primary benchmarks (1-12)

Full per-test breakdowns, GitHub provenance links, comparison limits, synthesis fairness assessments, and exact scripts are documented in [`benchmarks_1to1/README.md`](benchmarks_1to1/README.md) and each architecture's `result.md`:

| # | Architecture | Security Mechanism / Target | Report & Scripts |
| :---: | :--- | :--- | :--- |
| **1** | **Protego** | AXI4 I/O Physical Memory Protection (`axi_io_pmp`) | [`benchmarks_1to1/protego/result.md`](benchmarks_1to1/protego/result.md) |
| **2** | **CHERIoT-Ibex** | 64-bit capabilities over a 33-bit tagged bus + `CheriPPLBC` + `CheriTBRE` on Ibex (RV32E) | [`benchmarks_1to1/cheriot_ibex/result.md`](benchmarks_1to1/cheriot_ibex/result.md) |
| **3** | **Donky** | CVA6, 10-bit Sv39 page keys, four DKRU slots with write-disable and a delegated user trap gate | [`benchmarks_1to1/donky/result.md`](benchmarks_1to1/donky/result.md) |
| **4** | **Servas!** | RVAS CSRs and AXI tweak checks. Separate MEMSEC synthesis provisional. | [`benchmarks_1to1/servas/result.md`](benchmarks_1to1/servas/result.md) |
| **5** | **D-RI5CY** | In-pipeline 1-bit DIFT (`TPR`/`TCR` CSRs) on RI5CY / PULPino | [`benchmarks_1to1/d_ri5cy/result.md`](benchmarks_1to1/d_ri5cy/result.md) |
| **6** | **OpenTitan** | Lockstep Ibex, SECDED, 16-entry PMP and DPE sideload controller | [`benchmarks_1to1/opentitan/result.md`](benchmarks_1to1/opentitan/result.md) |
| **7** | **CellIFT** | Ibex RTL dependency tracking (10 of 97 address masks include extra bits) | [`benchmarks_1to1/cellift/result.md`](benchmarks_1to1/cellift/result.md) |
| **8** | **JARVIS** | Artix-7 netlist counts and modeled reset/idle checks only | [`benchmarks_1to1/jarvis/result.md`](benchmarks_1to1/jarvis/result.md) |
| **9** | **SPEAR-V** | CVA6 tag CSRs and Sv39 access checks (six unresolved timeouts) | [`benchmarks_1to1/spearv/result.md`](benchmarks_1to1/spearv/result.md) |
| **10** | **Cheshire** | Linux-capable RV64GC CVA6 SoC (`PMP=0` vs. `PMP=8`) | [`benchmarks_1to1/cheshire/result.md`](benchmarks_1to1/cheshire/result.md) |
| **11** | **Caliptra** | AHB-Lite SHA-256 RoT subsystem (`sha256_ctrl` + `ZEROIZE`) | [`benchmarks_1to1/caliptra/result.md`](benchmarks_1to1/caliptra/result.md) |
| **12** | **FTR-SE** | Security Engine PUF/ECC core (`PUF_Top`) + AXI4-Lite `PUF_wrapper` | [`benchmarks_1to1/ftr_se/result.md`](benchmarks_1to1/ftr_se/result.md) |

### Partial reproductions (13-17)

| # | Design | Tested scope and result | Report |
|---|---|---|---|
| 13 | HDFI | Rocket checked loads. All 186 extended mismatches raised alarms and still committed. | [HDFI](benchmarks_1to1/hdfi/result.md) |
| 14 | CHERI-Crypt | Encrypted invocation timed out under default VCS initialization. The 12 extended Verilator cases passed. | [CHERI-Crypt](benchmarks_1to1/cheri-crypt/result.md) |
| 15 | DASICS | Standalone permission checker. Both simulators passed 1,100 checks. Verilator passed 2,496 more. | [DASICS](benchmarks_1to1/dasics/result.md) |
| 16 | RVDFI | Load pruning buffer. Two of 22,815 extended comparisons failed after invalidation. | [RVDFI](benchmarks_1to1/rvdfi/result.md) |
| 17 | Raft | Extracted register taint logic. All 258,109 extended updates passed. Sink enforcement remains untested. | [Raft](benchmarks_1to1/raft/result.md) |

### Pending licensed verification

- **VCS:** Rerun revised and extended tests for designs 1-17 where only Verilator results are available. Use the matching harness and inputs, including separate component tests. Check the verdict and failure messages as well as the exit status. Investigate the default CHERI-Crypt timeout separately from initialized runs.
- **Design Compiler:** Recheck the provisional Servas! memory encryption engine and FTR-SE wrapper after resolving their link errors. Reconcile the conflicting JARVIS power totals before reporting a single estimate. Keep the archived reports and record any changed RTL, constraints and results separately.
- The original launchers remain available. Some extensions require adapting the VCS invocation to select the extended testbench. Run in separate working copies to preserve the archived evidence.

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

- **Note for `#7 CellIFT`:** Instrumentation requires [`cellift-yosys`](https://github.com/comsec-group/cellift-yosys) (`Yosys 0.48+77` with the `cellift` pass) in addition to `yosys -m slang`. The [strict CellIFT runner](repositories/run_cellift.sh) exits nonzero on the documented address-mask discrepancies.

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
├── Papers/                       # Reference PDFs
├── repositories/                 # Upstream RTL submodules & dependency setup scripts
│   ├── setup_environment.sh
│   └── clone_extra_repos.sh
└── benchmarks_1to1/              # 1-to-1 evaluation suite (one folder per architecture)
    ├── README.md                 # 17-design simulation and synthesis tracker
    └── <arch>/
        ├── tb_<arch>.sv          # Example testbench name (varies by design)
        ├── vcs/run_vcs.sh        # Synopsys VCS compile & run script
        ├── verilator/run_verilator.sh  # Verilator --binary --timing build & run script
        ├── yosys/run_yosys.sh    # Yosys + slang RTL synthesis script
        ├── design_compiler/      # Synopsys DC scripts (run_dc.sh + synth_*.tcl)
        └── result.md             # Scope, evidence and VCS/Verilator/DC results
```

---

## 4. Step-by-Step Reproduction Guide (Real-Life Example: `#1 Protego`)

Below is a complete walkthrough to clone the repository, fetch upstream RTL sources, and reproduce **Protego** ([`pulp-platform/axi-io-pmp`](https://github.com/pulp-platform/axi-io-pmp)) end-to-end.

### Step 1 — Clone the Repository & Initialize Upstream RTL Sources
```bash
git clone --recursive https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite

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

### Step 3 - Run the directed Verilator tests

~~~bash
cd benchmarks_1to1/protego
bash verilator/run_verilator.sh
~~~

Expected verdict is **PASS: 6 directed Protego groups**. The [report](benchmarks_1to1/protego/result.md) details the 15 aligned lane cases, four burst lengths and modeled DMA checks.

### Step 4 - Optional licensed VCS simulation

~~~bash
bash vcs/run_vcs.sh
~~~

The archived VCS pass applies to the earlier testbench. Verification of the strengthened tests under VCS is pending.

### Step 5 — Run Yosys Generic Synthesis & Synopsys Design Compiler (SAED 14 nm)
```bash
# Open-source Yosys + slang RTL cell count:
bash yosys/run_yosys.sh

# Commercial Synopsys Design Compiler SAED 14 nm RVT @ 700 ps (1.4 GHz):
bash design_compiler/run_dc.sh
```
`run_dc.sh` runs [`synth_protego.tcl`](benchmarks_1to1/protego/design_compiler/synth_protego.tcl) (`compile_ultra -no_autoungroup`) and prints the SAED 14 nm hierarchical area summary (`62.04 kGE`, `19,283.45 um^2`) along with `timing.rpt` and `power.rpt`. Compare all measured numbers directly against [`benchmarks_1to1/protego/result.md`](benchmarks_1to1/protego/result.md).

### Step 6 — Run Any Other Architecture
Read the individual `result.md` for generation steps, dependencies and expected outcomes. The four standard entry points under `benchmarks_1to1/<arch>/` are (`vcs/run_vcs.sh`, `verilator/run_verilator.sh`, `yosys/run_yosys.sh`, `design_compiler/run_dc.sh`).
