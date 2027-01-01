# Donky on Linux

Run this on x86-64 Ubuntu in a terminal. The default runs five directed RTL tests and one Yosys RTL synthesis. It does not invoke other simulators or mapping tools. The Linux verification used an existing OSS CAD Suite 20261206 installation. The download below is large. Skip it if that version is installed.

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

## 2. Run both checks

Start with a new clone. If you already have the survey, enter its benchmarks_1to1/donky directory and start with git rev-parse.

```bash
cd "$HOME"
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite/benchmarks_1to1/donky
git rev-parse HEAD
bash reproduce.sh all
```

Keep the survey revision and the **Run directory** printed near the start. Replace the example path below with that exact directory. Use the same terminal and stay in the survey benchmark directory.

```bash
python3 verify.py /tmp/donky.XXXXXXXX
python3 verify.py archive
```

The first command checks the five cases and the Yosys statistics against [the report](result.md). The second reads existing mapping reports. Both stop on a mismatch. Compare [selected output](linux-observations.txt) with your own logs.

## 3. Run individual flows

| Command | Scope |
|---|---|
| `bash reproduce.sh setup` | Fetch pinned source and prepare scripts |
| `bash reproduce.sh verilator` | Build and run the five-case harness |
| `bash reproduce.sh yosys` | Run the survey's processing, optimization and memory passes on donky_top |

Each command creates a new directory under /tmp. The combined checker needs both outputs from the same all run. Save results before rebooting. The script uses public HTTPS for the CVA6 dependency. It pins [Donky](https://github.com/IAIK/Donky/tree/d97ca2ab2d80437af023c92542ae0ff3657bfc12) and verifies its [CVA6 gitlink](https://github.com/davidschrammel/cva6/tree/fa398218e7bb6cf95cbc7fc4d38680822a4550da). The six required CVA6 submodules and nested FPU dependencies follow their recorded revisions. These identify the survey inputs. The paper does not establish an identical bitstream revision.

Read the following paths under **Outputs** at the end of the run. If the command fails earlier, use benchmarks_1to1/donky under the Run directory.

- **verilator/build.log** contains compiler messages. If compilation runs out of memory, reduce the job count from four to one in verilator/run_verilator.sh and restart. A failed clone requires network access to GitHub. No SSH key is needed.
- **verilator/verilator_sim.log** should show DKRU 5 and a delegated call with cause 8. For the three stores expect one write then two denials with cause 14. The tests cover page key 0x203.
- **yosys/yosys_donky.log** should show 29,844 cells including 18 SRAM placeholders. Check all 14 port resizing warnings before interpreting these results. These are RTL statistics. They do not give a gate-equivalent area or an FPGA overhead.

## 4. Compare with the survey

Tables III and V distinguish published FPGA and application data from the bare-metal checks. Tables VI and XII use the archived core-only mapping. Read the [source and scope notes](result.md) before comparing configurations. The target is 50 MHz. The published FPGA percentages need a matched baseline and cannot be derived from our single core.

| Fresh verification | Verilator | VCS | Yosys | DC |
|---|---|---|---|---|
| Directed tests and RTL statistics | 5/5 | | 29,844 cells | |

For the optional tools described in [the root guide](../../README.md), run setup and change to the printed Outputs directory. The separate commands are `bash vcs/run_vcs.sh` and `bash design_compiler/run_dc.sh`. Save any new reports separately. Neither command runs in the default workflow.
