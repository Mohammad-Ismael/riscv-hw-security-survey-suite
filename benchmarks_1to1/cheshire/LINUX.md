# Cheshire on Linux

Run this on x86-64 Ubuntu in a terminal. The default runs two PMP suites, two Yosys elaborations and a paired SoC reset test. It does not invoke other simulators or mapping tools. The Linux verification used an existing OSS CAD Suite 20261206 installation. The download below is large. Skip it if that version is installed.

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

Install Bender 0.28.1 if missing. These commands use the Ubuntu 22.04 x86-64 release. For other distributions choose the matching [release asset](https://github.com/pulp-platform/bender/releases/tag/v0.28.1).

```bash
mkdir -p "$HOME/local/bender-0.28.1"
cd "$HOME/local/bender-0.28.1"
curl -fL --retry 3 -o bender.tgz https://github.com/pulp-platform/bender/releases/download/v0.28.1/bender-0.28.1-x86_64-linux-gnu-ubuntu22.04.tar.gz
tar -xzf bender.tgz
export PATH="$(dirname "$(find "$PWD" -type f -name bender -print -quit)"):$PATH"
bender --version
```

## 2. Run from a clean checkout

```bash
cd "$HOME"
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite/benchmarks_1to1/cheshire
git rev-parse HEAD
bash reproduce.sh all
```

Save the revision and the printed Run directory. Use a home path without spaces. Allow several GB of free disk and RAM. The [launcher](reproduce.sh) fetches [Cheshire](https://github.com/pulp-platform/cheshire/tree/6c6dd5e834347f72c7be31cd6c41021ec293c5b9) in a fresh directory, checks its revision, installs dependencies from Bender.lock and generates flist_rtl.f. This is the survey revision. The authors' exact silicon build inputs are unconfirmed.

Choose `bash reproduce.sh setup` for sources only, `bash reproduce.sh pmp` for isolated checks, `bash reproduce.sh verilator` for both simulation stages or `bash reproduce.sh yosys` for paired RTL counts. Each includes setup. If the full SoC compile runs out of memory, reduce the four jobs in the generated copy of [the Verilator script](verilator/run_verilator.sh) and record the change.

## 3. Check a complete run

Replace the placeholder with the printed Run directory. Stay in the survey's cheshire directory.

```bash
run="$HOME/cheshire.XXXXXXXX"
out="$run/benchmarks_1to1/cheshire"
grep '^PASS' "$out/pmp/run.log"
cat "$out/verilator/verilator_sim.log"
python3 verify.py "$run"
```

The [checker](verify.py) compares fresh simulation and synthesis logs with [the report](result.md). It also recalculates the archived area, timing and power values from files in the survey checkout. To repeat one stage in the same directory run, for example, `bash "$out/pmp/run_verilator.sh"`. This prints results to the terminal. The complete launcher saves logs automatically.

- **PMP**. The [two suites](pmp/run_verilator.sh) compare zero and eight entries. Expect 16 original cases and 3,672 expanded decisions. The eight-entry configuration permits 1,800 and denies 1,872 in the expanded sweep. The zero-entry control allows all.
- **SoC**. The [reset test](tb_cheshire.sv) samples both configurations for 200 cycles at 200 MHz. Check verilator/run.log for compiler messages, including the implicit idma_busy signal and multiple-driver warnings. This test does not program access rules, verify boot or exercise DMA isolation.
- **Yosys**. Inspect yosys/console.log and yosys/yosys_{base,pmp}.log. The [flow](yosys/run_yosys.sh) lowers processes and memories before counting cells in cheshire_top_base and cheshire_top_pmp. It does not map to gates or impose a clock constraint. The corrected counts are 176,335 and 180,822. Both builds retain shift-width warnings. Run `python3 check_widths.py "$run"` to check the 41 SRAMs per netlist. For diagnosis only, `CHESHIRE_LEGACY_WIDTHS=1 bash reproduce.sh yosys` recreates the previous resize behavior. The width check should fail on those old netlists. Use the counts only for this structural comparison. The generated netlists have not been verified for functional equivalence.
- **Optional flows**. From the generated output directory, inspect [VCS](vcs/run_vcs.sh) and [DC](design_compiler/run_dc.sh) paths before using `bash vcs/run_vcs.sh` or `bash design_compiler/run_dc.sh`. These consume lowered netlists. The archived mapping uses a 5 ns constraint and excludes SRAM area.
