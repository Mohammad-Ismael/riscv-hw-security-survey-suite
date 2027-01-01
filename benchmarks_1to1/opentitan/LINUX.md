# OpenTitan on Linux

Run this on x86-64 Ubuntu in a terminal. The default runs the Ibex and key manager simulations and generic synthesis of hardened Ibex. It does not invoke other simulators or mapping tools. The Linux verification used an existing OSS CAD Suite 20261206 installation. The download below is large. Skip it if that version is installed.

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

## 2. Run from a clean checkout

Use an empty parent directory. If you already have the survey, enter benchmarks_1to1/opentitan and start at git rev-parse.

```bash
cd "$HOME"
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite/benchmarks_1to1/opentitan
git rev-parse HEAD
bash reproduce.sh all
```

Save the survey revision. Replace the path below with the **Run directory** printed near the start. Run these commands from the survey's opentitan benchmark directory.

```bash
python3 verify.py /tmp/opentitan.XXXXXXXX
python3 verify.py archive
```

The first command compares the three Ibex verdicts and ten sideload records with [the report](result.md), then checks generic synthesis statistics and the final structural check. The second reads both archived sets of area, timing and power reports. A mismatch stops the checker. The [observations](linux-observations.txt) summarize the Linux run.

## 3. Choose an individual flow

| Command | Scope |
|---|---|
| `bash reproduce.sh setup` | Fetch source and prepare launchers only |
| `bash reproduce.sh ibex` | Check lockstep, region permissions and bus integrity |
| `bash reproduce.sh dpe` | Check key routing, selective clear, wipe and restart |
| `bash reproduce.sh verilator` | Run both simulations |
| `bash reproduce.sh yosys` | Synthesize hardened ibex_top only |

Every invocation creates a new directory under /tmp. The combined checker requires the all run. The runner fetches [OpenTitan 269ce1b](https://github.com/lowRISC/opentitan/tree/269ce1b32e36d617ccc62d9e7a71494f6f8fb52b) over HTTPS. The required Ibex and primitive sources are in the same tree. No separate submodule checkout is required. The pinned revision identifies the fresh experiments. The historical ASIC revision is unknown.

Open benchmarks_1to1/opentitan inside the Run directory. Save logs before rebooting.

- **verilator/run.log** should report 64 denied and 64 allowed accesses. Each of 16 entries is tested with loads and stores at two inside and two neighboring addresses. The integrity test flips 39 individual bits and 39 × 38 / 2 = 741 pairs in one encoded response. The lockstep test forces the shadow comparison vector for one sample. It checks alert assertion and recovery.
- **dpe/run.log** should contain nine matching valid-bit vectors and a PASS line. The test uses fixed entropy and checks AES and HMAC payloads. It does not test the recipients or a full key derivation.
- **yosys/yosys.log** should show 91,199 cells in the last ibex_top statistics block, with 5,744 flip-flops and one latch. The final check reports zero problems. Inspect yosys/console.log for build diagnostics.
- If no verdict appears, inspect the first error in the corresponding log. Confirm tool versions and the slang plugin. If memory is limited, lower the job counts in the two Verilator launchers to one. A failed download requires HTTPS access to GitHub.

## 4. Compare only like measurements

Table III describes the extended Earl Grey system in [Ciani et al.](https://doi.org/10.1145/3690823). Its area and speedups cannot be reproduced with this Ibex-only synthesis. Tables V and XI cover separate simulation boundaries. For Tables VI and XII, divide archived cell area by 310.8 for kGE. The area ratio is 26,214.825680 / 6,242.284851 = 4.20. Grouped power increases by 100 × (322.6686 / 310.2911 − 1) = 3.99%. These estimates combine three features and exclude the sideload controller.

| Fresh verification | Verilator | VCS | Yosys | DC |
|---|---|---|---|---|
| Hardened Ibex | 3 groups passed | | 91,199 cells | |
| Sideload controller | 9 checkpoints passed | | | |

For the optional Ibex tools described in the [root setup](../../README.md), run setup and change to the printed Outputs directory. The separate commands are `bash vcs/run_vcs.sh` and `bash design_compiler/run_dc.sh`. Neither runs by default. Avoid concurrent DC runs because its script uses fixed temporary files. Preserve the archived reports.
