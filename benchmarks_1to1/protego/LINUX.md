# Protego on Linux

Run this on x86-64 Ubuntu in a terminal. The default runs six directed AXI test groups and one generic synthesis. It does not invoke other simulators or mapping tools. The Linux verification used an existing OSS CAD Suite 20261206 installation. The download below is large. Skip it if that version is installed.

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

## 2. Reproduce the survey measurements

Use a new directory for the survey. If you already cloned it, enter benchmarks_1to1/protego and start at git rev-parse.

```bash
cd "$HOME"
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite/benchmarks_1to1/protego
git rev-parse HEAD
bash reproduce.sh all
```

Save the survey revision. Copy the **Run directory** printed near the beginning. Replace the example path below with it. Stay in the survey benchmark directory.

```bash
python3 verify.py /tmp/protego.XXXXXXXX
python3 verify.py archive
```

The first command checks the recorded observations and generic synthesis statistics. The second reads archived area, timing and power reports without starting any EDA tool. A missing record or a mismatch returns a nonzero status. Compare the [selected output](linux-observations.txt) and [detailed results](result.md).

## 3. Choose a task

| Command | Scope |
|---|---|
| `bash reproduce.sh setup` | Clone RTL and prepare the workspace |
| `bash reproduce.sh verilator` | Run all six directed groups without synthesis |
| `bash reproduce.sh yosys` | Synthesize protego_top without simulation |

Every invocation creates a separate temporary directory. Use all for the combined checker. The runner checks out [axi-io-pmp](https://github.com/pulp-platform/axi-io-pmp/tree/900c65616cbe0519d636444df3493bcfa5e74ef8) at the survey revision. Its Git tree pins axi at 9251564, common_cells at dc55564 and register_interface at 73de8e5. The console prints full hashes. The authors do not identify this exact commit as the one used for their area plot.

Inside the Run directory open benchmarks_1to1/protego. Save any logs you need before rebooting.

- **verilator/verilator_sim.log** should end the test sequence with PASS for six groups. T1 checks the 4 KiB minimum. T2 checks boundaries, including one deliberately invalid crossing. T3 checks all 16 priority slots. T4 covers 8 + 4 + 2 + 1 aligned byte placements and four incrementing burst lengths. T5 and T6 model a copy and denial with direct bus requests. They do not boot a processor or instantiate a DMA engine.
- **verilator/build.log** contains compiler errors. If memory is limited, reduce the job count in verilator/run_verilator.sh from four to one. If the clone fails, confirm HTTPS access to GitHub and rerun.
- **yosys/yosys_protego.log** contains the synthesis transcript. The SHARE optimization may spend several minutes without terminal output. Follow the log in another terminal using tail -f. Inspect intermediate warnings and the final check separately. The last protego_top statistics give generic cells, not gate equivalents.

## 4. Interpret the numbers

Survey Table III follows [the paper](https://ssh-soc-workshop.github.io/2023/assets/data/papers/SSH_SOC_IOPMP-10.pdf). Figure 4 plots period in picoseconds. The point at 700 ps is about 37 kGE. Figure 5 gives the component shares. Zero added cycles assumes a direct path and permitted traffic. The tests in Table V verify transactions, not a cycle penalty.

Table VI uses 19,283.452691 / 310.8 = 62.04 kGE for the separate archived mapping. Its 0.70 ns constraint less two 0.21 ns external delays leaves 0.28 ns for the direct path. Slack is negative. Table XII reports grouped estimated power. The technology and mapping differ from the paper, so the difference in area is not the incremental cost of protection.

| Fresh verification | Verilator | VCS | Yosys | DC |
|---|---|---|---|---|
| Standalone filter | 6/6 | | 36,006 generic cells | |

For optional tools described in the [root setup](../../README.md), run setup and change to the printed Outputs directory. Run `bash vcs/run_vcs.sh` or `bash design_compiler/run_dc.sh` there. Neither command runs automatically. Keep the generated reports separate from archived results.
