# Hardware-Assisted Sensitive Data Protection in Open-Source RISC-V Processors: A Survey and Empirical Evaluation

The current manuscript consists of [LaTeX](bare_jrnl.tex), [references](references.bib) and [figures](Images/). Build from these sources with IEEEtran and BibTeX. [Read the 16-page manuscript](bare_jrnl.pdf). Use the [publication index](PUBLICATIONS.md) for external sources. See [publication and reuse notes](PUBLICATION_REVIEW.md) before redistributing any repository material.

This repository supports a technical survey of **17 cases** (15 processor or subsystem designs and two evaluation platforms) for embedded, IoT and edge systems. The [benchmark tracker](benchmarks_1to1/README.md) separates 12 primary benchmarks from five partial reproductions. Each report distinguishes published results from local observations and describes the tested hardware boundary. A passing component test alone does not establish system-level enforcement.

See the [evidence matrix and archived measurements](EVIDENCE.md) and [submission roadmap](SUBMISSION_ROADMAP.md).

The primary evaluation uses four tools. Archived VCS results cover the original tests. Later Verilator extensions have separate results and may use different harnesses.
1. **Synopsys VCS (`T-2022.06-SP2`)** — 4-state cycle-accurate RTL simulation
2. **Verilator (`5.055+`, `--binary --timing`)** — open-source C++ RTL simulation with original and extended directed tests
3. **Yosys (`0.71+` + `slang`)** — open-source SystemVerilog elaboration and generic RTL cell counting
4. **Synopsys Design Compiler (`O-2018.06-SP5-3`)** — ASIC logic synthesis targeting **SAED 14 nm RVT** (`saed14rvt_base_tt0p8v25c.db`, `0.8 V`, `25 C`, `1 GE = SAEDRVT14_ND2_1 = 0.3108 um^2`)

---

## Licensing and redistribution

See [third-party notices and the 17-case licensing inventory](THIRD_PARTY_NOTICES.md) for pinned sources, component licenses, attribution and unresolved permissions. The [upstream license copies](LICENSES/) apply to their respective components. No blanket license is granted for the survey repository. Check permissions before distributing source, generated builds, figures or archived reports.

The [remaining verification checklist](VCS_DC_CHECKLIST.md) separates the 17 pending simulator work items, including six paired comparisons, from four synthesis follow-ups. The fresh Linux audit below covers Verilator and Yosys.

## Run all 17 designs

From the repository root on x86-64 Linux, install the dependencies in the [suite guide](repositories/README.md). Then run

```bash
bash repositories/run_all_simulations.sh
```

The runner uses Verilator and Yosys. After verifying the original observations it also tests [five proposed RTL corrections and one bounded CellIFT precision extension](repositories/variants/README.md). Check the Released and Variant columns separately. Expected variant outcomes are five PASS and one REFINED. The original failures remain visible. It also reads archived reports. It writes per-design logs and a summary.tsv file under the printed suite directory. A matching archive can include a failing test. Expect exit 1 for six reproduced strict failures. Exit 2 flags an execution or evidence error. Exit 0 requires all selected tests to pass.

For a shorter run, use `bash repositories/run_all_simulations.sh raft dasics`. The [roadmap](REPRODUCTION_ROADMAP.md) links each design to its own guide.

## Fresh Linux audit

**17/17 evidence matches, 0 execution errors.** We cloned [the audited revision](https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite/commit/152de20cd879318eb0f9d23601bb177d2cee8c4b) into a new container without host mounts, preloaded development tools or build caches. The default serial runner completed the Verilator and Yosys workflows for all 17 cases. The checkout stayed clean. Only the open-source workflows ran.

### Recorded environment

| Component | Observed version or resources |
|---|---|
| Docker Engine and image | 29.9.2, Ubuntu 22.04.5 LTS, root user, image digest below |
| Kernel and resources | x86-64, 6.18.58.1-microsoft-standard-WSL2, 12 logical CPUs, 7,947,020 KiB RAM visible, 2 GiB swap |
| Build tools | GCC 11.4.0, GNU Make 4.3, Git 2.34.1, Python 3.10.12 |
| Java | OpenJDK 8u514-b01 on PATH, OpenJDK 17.0.21+2 via JDK17 |
| Hardware tools | OSS CAD Suite 2026-12-06, Verilator 5.055 devel (7d00ea0d7), Yosys 0.71+211 (bc7e35f27) with slang, Bender 0.28.1 |

### Repeat the audit

These are the observed resources, not minimum requirements. Allow tens of GB of disk space and internet access. The commands below pin the image and survey revision for replay and combine the installation steps into one sequence. Ubuntu package repositories can change. Compare the installed versions with the table above.

Run on the Docker host with an unused container name.

```bash
docker run -d --name survey-audit ubuntu:22.04@sha256:f8094bc50f643efc04935a4bc01e4050c7e117cfaefc6653c8215aa876f7762f sleep infinity
docker exec -it survey-audit bash
```

Run inside the container.

```bash
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update >/tmp/update.log 2>&1
apt-get install -y git ca-certificates curl sudo >/tmp/base.log 2>&1
cd /root
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite
git checkout --detach 152de20cd879318eb0f9d23601bb177d2cee8c4b
git rev-parse HEAD

apt-get install -y build-essential gawk pkg-config zlib1g-dev python3 git curl ca-certificates tar gzip binutils xz-utils openjdk-8-jdk-headless openjdk-17-jdk-headless cmake flex bison libelf-dev >/tmp/deps.log 2>&1 || { tail /tmp/deps.log;exit 1; }
tail -2 /tmp/deps.log

mkdir -p "$HOME/local"; cd "$HOME/local"
curl -fsSL --retry 3 -o oss.tgz https://github.com/YosysHQ/oss-cad-suite-build/releases/download/2026-12-06/oss-cad-suite-linux-x64-20261206.tgz
tar xzf oss.tgz
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
verilator --version;yosys -V;yosys -m slang -p 'help read_slang'|tail -4

mkdir -p "$HOME/local/bender-0.28.1";cd "$HOME/local/bender-0.28.1"
curl -fsSL --retry 3 -o bender.tgz https://github.com/pulp-platform/bender/releases/download/v0.28.1/bender-0.28.1-x86_64-linux-gnu-ubuntu22.04.tar.gz
tar -xzf bender.tgz
export PATH="$(dirname "$(find "$PWD" -type f -name bender -print -quit)"):$PATH"
bender --version

cd /root/riscv-hw-security-survey-suite
export JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64
export JDK17=/usr/lib/jvm/java-17-openjdk-amd64
export PATH="$JAVA_HOME/bin:$HOME/local/oss-cad-suite/bin:$(dirname "$(find "$HOME/local/bender-0.28.1" -type f -name bender -print -quit)"):$PATH"
java -version; "$JDK17/bin/java" -version;verilator --version;yosys -V;bender --version
rc=0
bash repositories/run_all_simulations.sh >/tmp/full.log 2>&1 || rc=$?
tail -4 /tmp/full.log; echo "Exit $rc";git status --porcelain
head -1 /tmp/full.log
```

The first log line gives the run directory. Ours was `/root/survey-hh920s1u`. Open that run's `summary.tsv` and the per-design `.log`, `.check` and, where applicable, `.variant` files. See the [suite guide](repositories/README.md) for individual retries.

### Recorded results

The launcher exit is the per-design script status. MATCH means the observed evidence agreed with the expected results, including known failures. The released column reports the original test verdict. A dash means no separate experiment ran.

| Design folder | Launcher exit | Evidence | Released | Variant | Observation |
|---|---:|---|---|---|---|
| jarvis | 0 | MATCH | PASS | - | tested scope only |
| cheri-crypt | 0 | MATCH | PASS | - | tested scope only |
| cellift | 0 | MATCH | FAIL | REFINED | 10 imprecise masks |
| cheshire | 0 | MATCH | PASS | - | tested scope only |
| rvdfi | 1 | MATCH | FAIL | PASS | 2 invalidation mismatches |
| dasics | 0 | MATCH | PASS | - | tested scope only |
| hdfi | 0 | MATCH | FAIL | PASS | mismatches committed |
| caliptra | 0 | MATCH | PASS | - | tested scope only |
| ftr_se | 0 | MATCH | PASS | - | tested scope only |
| opentitan | 0 | MATCH | PASS | - | tested scope only |
| spearv | 0 | MATCH | FAIL | PASS | 6 timeouts |
| cheriot_ibex | 0 | MATCH | PASS | - | tested scope only |
| protego | 0 | MATCH | PASS | - | tested scope only |
| donky | 0 | MATCH | PASS | - | tested scope only |
| servas | 0 | MATCH | FAIL | PASS | upstream 0/6, adjusted 6/6 |
| d_ri5cy | 0 | MATCH | FAIL | PASS | 15 denied writes reached target |
| raft | 0 | MATCH | PASS | - | tested scope only |

```text
Variant passes: 5 bounded refinements: 1
17/17 evidence matches, 11 passed, 6 strict failures, 0 errors
```

The expected overall exit is **1** because the suite preserves the six original failures. Exit **2** signals an execution, evidence or variant error. The [five modified RTL builds](repositories/variants/README.md) passed their directed checks. CellIFT reached 97/97 exact masks only after 559 extra executions. Its native result remains 87/97. These checks apply to the tested components and configurations.

## 1. Evaluated architectures

### Primary benchmarks (1-12)

Full per-test breakdowns, GitHub provenance links, comparison limits, synthesis fairness assessments, and exact scripts are documented in [`benchmarks_1to1/README.md`](benchmarks_1to1/README.md) and each architecture's `result.md`:

| # | Architecture | Security Mechanism / Target | Report & Scripts |
| :---: | :--- | :--- | :--- |
| **1** | **Protego** | AXI4 I/O Physical Memory Protection (`axi_io_pmp`) | [Linux walkthrough](benchmarks_1to1/protego/LINUX.md) and [results](benchmarks_1to1/protego/result.md) |
| **2** | **CHERIoT-Ibex** | 64-bit capabilities over a 33-bit tagged bus + `CheriPPLBC` + `CheriTBRE` on Ibex (RV32E) | [Linux walkthrough](benchmarks_1to1/cheriot_ibex/LINUX.md) and [results](benchmarks_1to1/cheriot_ibex/result.md) |
| **3** | **Donky** | CVA6, 10-bit Sv39 page keys, four DKRU slots with write-disable and a delegated user trap gate | [Linux walkthrough](benchmarks_1to1/donky/LINUX.md) and [results](benchmarks_1to1/donky/result.md) |
| **4** | **Servas!** | RVAS CSRs and AXI tweak checks. Separate MEMSEC synthesis provisional. | [Linux walkthrough](benchmarks_1to1/servas/LINUX.md) and [results](benchmarks_1to1/servas/result.md) |
| **5** | **D-RI5CY** | In-pipeline 1-bit DIFT (`TPR`/`TCR` CSRs) on RI5CY / PULPino | [Linux walkthrough](benchmarks_1to1/d_ri5cy/LINUX.md) and [results](benchmarks_1to1/d_ri5cy/result.md) |
| **6** | **OpenTitan** | Lockstep Ibex, SECDED, 16-entry PMP and DPE sideload controller | [Linux walkthrough](benchmarks_1to1/opentitan/LINUX.md) and [results](benchmarks_1to1/opentitan/result.md) |
| **7** | [**CellIFT**](benchmarks_1to1/cellift/LINUX.md) | Ibex RTL dependency tracking (10 of 97 address masks include extra bits) | [`benchmarks_1to1/cellift/result.md`](benchmarks_1to1/cellift/result.md) |
| **8** | [**JARVIS**](benchmarks_1to1/jarvis/LINUX.md) | Artix-7 netlist counts and modeled reset/idle checks only | [`benchmarks_1to1/jarvis/result.md`](benchmarks_1to1/jarvis/result.md) |
| **9** | [**SPEAR-V**](benchmarks_1to1/spearv/LINUX.md) | CVA6 tag CSRs and Sv39 access checks (six unresolved timeouts) | [`benchmarks_1to1/spearv/result.md`](benchmarks_1to1/spearv/result.md) |
| **10** | [**Cheshire**](benchmarks_1to1/cheshire/LINUX.md) | Linux-capable RV64GC CVA6 SoC (`PMP=0` vs. `PMP=8`) | [`benchmarks_1to1/cheshire/result.md`](benchmarks_1to1/cheshire/result.md) |
| **11** | [**Caliptra**](benchmarks_1to1/caliptra/LINUX.md) | Key Vault slot 3 and AHB-Lite SHA-256 blocks (`sha256_ctrl` + `ZEROIZE`) | [`benchmarks_1to1/caliptra/result.md`](benchmarks_1to1/caliptra/result.md) |
| **12** | [**FTR-SE**](benchmarks_1to1/ftr_se/LINUX.md) | Security Engine PUF/ECC core (`PUF_Top`) + AXI4-Lite `PUF_wrapper` | [`benchmarks_1to1/ftr_se/result.md`](benchmarks_1to1/ftr_se/result.md) |

### Partial reproductions (13-17)

| # | Design | Tested scope and result | Report |
|---|---|---|---|
| 13 | [HDFI](benchmarks_1to1/hdfi/LINUX.md) | Rocket checked loads. All 186 extended mismatches raised alarms and still committed. | [HDFI](benchmarks_1to1/hdfi/result.md) |
| 14 | CHERI-Crypt [Linux](benchmarks_1to1/cheri-crypt/LINUX.md) | Encrypted invocation timed out under default VCS initialization. The 12 extended Verilator cases passed. | [CHERI-Crypt](benchmarks_1to1/cheri-crypt/result.md) |
| 15 | DASICS [Linux](benchmarks_1to1/dasics/LINUX.md) | Standalone permission checker. Both simulators passed 1,100 checks. Verilator passed 2,496 more. | [DASICS](benchmarks_1to1/dasics/result.md) |
| 16 | RVDFI [Linux](benchmarks_1to1/rvdfi/LINUX.md) | Load pruning buffer. Two of 22,815 extended comparisons failed after invalidation. | [RVDFI](benchmarks_1to1/rvdfi/result.md) |
| 17 | Raft [Linux](benchmarks_1to1/raft/LINUX.md) | Extracted register taint logic. All 258,109 extended updates passed. Sink enforcement remains untested. | [Raft](benchmarks_1to1/raft/result.md) |

### Reader workflow

Follow the [one-design-at-a-time reproduction roadmap](REPRODUCTION_ROADMAP.md). Blank tool results indicate no verified value for that exact test. Archived runs apply only to their original harness.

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
# Download the pinned 2026-12-06 linux-x64 release from https://github.com/YosysHQ/oss-cad-suite-build/releases
tar -xf oss-cad-suite-linux-x64-*.tgz
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
```

- **CellIFT**. The [Linux guide](benchmarks_1to1/cellift/LINUX.md) builds the instrumentation fork from source. The [strict runner for existing installations](repositories/run_cellift.sh) exits nonzero on the ten address-mask discrepancies.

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
  ```

---

## 3. Repository Layout

```text
.
├── PUBLICATIONS.md               # Original sources
├── repositories/                 # Suite launcher and dependency setup scripts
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

Install the [Linux prerequisites](benchmarks_1to1/protego/LINUX.md) first. From a new directory run

~~~bash
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite/benchmarks_1to1/protego
bash reproduce.sh all
~~~

Copy the printed Run directory into the first command below.

~~~bash
python3 verify.py /tmp/protego.XXXXXXXX
python3 verify.py archive
~~~

The runner clones the pinned RTL and three dependencies. Expect six Verilator groups and 36,006 generic Yosys cells. The archived mapping missed its 700 ps constraint. See [individual commands and optional flows](benchmarks_1to1/protego/LINUX.md) and [results](benchmarks_1to1/protego/result.md).

### Run Any Other Architecture
Read the individual `result.md` for generation steps, dependencies and expected outcomes. The four standard entry points under `benchmarks_1to1/<arch>/` are (`vcs/run_vcs.sh`, `verilator/run_verilator.sh`, `yosys/run_yosys.sh`, `design_compiler/run_dc.sh`).
