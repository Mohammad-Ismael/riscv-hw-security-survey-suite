# D-RI5CY on Linux

Run this on x86-64 Ubuntu in a terminal. The default runs 32 directed RTL trials and one generic synthesis. It does not invoke other simulators or mapping tools. The Linux verification used an existing OSS CAD Suite 20261206 installation. The download below is large. Skip it if that version is installed.

## 1. Install tools once

```bash
sudo apt update
sudo apt install -y build-essential python3 git curl ca-certificates tar gzip
mkdir -p "$HOME/local"
cd "$HOME/local"
curl -fL --retry 3 -o oss-20261206.tgz https://github.com/YosysHQ/oss-cad-suite-build/releases/download/2026-12-06/oss-cad-suite-linux-x64-20261206.tgz
test ! -e oss-cad-suite && tar -xzf oss-20261206.tgz
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
verilator --version
yosys -V
yosys -m slang -p 'help read_slang'
```

Expect Verilator 5.055 (7d00ea0d7) and Yosys 0.71+211 (bc7e35f27). If the directory already exists, extraction is skipped. Check its version before proceeding. A missing slang plugin means the Yosys executable is unsuitable. Use the bundle above. The runner looks there first.

## 2. Repeat the experiment

Use a new directory. If the survey is already cloned, enter benchmarks_1to1/d_ri5cy and start with git rev-parse.

```bash
cd "$HOME"
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite/benchmarks_1to1/d_ri5cy
git rev-parse HEAD
bash reproduce.sh all
```

Keep the survey revision and the printed **Run directory**. Stay in the same terminal. Substitute the actual Run directory below.

```bash
python3 verify.py /tmp/dri5cy.XXXXXXXX
python3 verify.py archive
```

**Expect a failed denial assertion.** The wrapper continues to synthesis only if the simulator returns a failure with the documented summary and target-write diagnostic. The checker compares all 32 observations, the synthesis counts and the unresolved loop. A successful comparison means the observations match, including the failure. The archive command reads the existing paired reports. Neither command reruns the application experiments.

## 3. Choose a task

| Command | Purpose |
|---|---|
| `bash reproduce.sh setup` | Fetch and prepare sources |
| `bash reproduce.sh verilator` | Run the 32 trials only |
| `bash reproduce.sh yosys` | Synthesize the tagged core only |

Each invocation creates a private directory under /tmp. Use all for the combined checker. The script pins [riscv-dift](https://github.com/sld-columbia/riscv-dift/tree/9c5e037716713c77beb9b4bbc3cac693bfa55c71). The required core and clock gating files are in that tree. This is the survey revision. The publication does not identify an identical revision. No application compiler or FPGA is required.

Look in benchmarks_1to1/d_ri5cy inside the Run directory. Save logs before rebooting.

- **verilator/run.log** contains the build and trial records. Each mask from 0 to f appears twice. A nonzero mask should produce tag 1. With checking enabled, the 15 nonzero masks reach the handler and skip the continuation. Each still records one write at address 0x44. The memory model grants requests immediately. The observed handshake does not establish the final memory contents of a complete system.
- **yosys/yosys_dri5cy.log** contains the synthesis transcript. Find the final riscv_core block. The 41,561 cells include 2,664 flip-flops. The final structural check still reports a loop on the jump target tag. The [report](result.md) explains the temporary load/store unit edit. Do not treat the count as a clean implementation.
- If the summary is absent, inspect the first build error. Confirm the versions above. On smaller machines reduce the Verilator job count from four to one. If synthesis fails, check that the slang plugin loads and inspect the end of its log.

## 4. Compare with the survey

[The paper](https://sld.cs.columbia.edu/pubs/palmiero_hpec18.pdf) reports an FPGA LUT increase of at most 0.82% and 4 KB of tags per 32 KB of data (12.5%). Tables III and VI distinguish this system measurement from our core-only ASIC estimates. Tables V and XI distinguish exception delivery from write suppression. Table XII uses dynamic plus leakage power before rounding.

For each archived build, divide cell area by 310.8 to get kGE. Add dynamic and leakage power in microwatts and divide by 1,000 to get mW. For each overhead use 100 times (enabled / disabled minus one). The results are +3.18% for area and +4.97% for power. External memories are excluded.

| Fresh verification | Verilator | VCS | Yosys | DC |
|---|---|---|---|---|
| Tagged RI5CY | 32/32 propagation, 0/15 denied writes suppressed | | 41,561 cells, one loop | |

For optional tools in the [root setup](../../README.md), use setup and change to the printed Outputs directory. The separate commands are `bash vcs/run_vcs.sh` and `bash design_compiler/run_dc.sh`. Use a fresh directory for each. Avoid concurrent DC runs because the archived Tcl scripts use fixed temporary paths. Neither tool runs by default. [Selected output](linux-observations.txt) records the open-source run.
