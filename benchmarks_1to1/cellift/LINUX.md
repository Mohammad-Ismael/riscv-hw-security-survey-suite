# CellIFT on Linux

Run this on x86-64 Ubuntu in a terminal. The default runs two generic syntheses and 97 RTL trials. It does not invoke other simulators or mapping tools. The Linux verification used an existing OSS CAD Suite 20261206 installation. The download below is large. Skip it if that version is installed.

## 1. Install tools once

```bash
sudo apt update
sudo apt install -y build-essential bison flex gawk pkg-config zlib1g-dev python3 git curl ca-certificates tar gzip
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

## 2. Run from a new checkout

```bash
cd "$HOME"
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite/benchmarks_1to1/cellift
git rev-parse HEAD
bash reproduce.sh all
```

Save the revision and the printed Run directory. Each invocation builds in a new directory under your home folder. Allow several GB of free space. If the compiler runs out of memory, try `JOBS=1 bash reproduce.sh all` (controls fork build only). Check build.log in the run directory if compilation fails.

[The launcher](reproduce.sh) fetches the two [survey revisions](result.md) into empty repositories. These are our test inputs. We cannot establish that they were the authors' exact revisions. The fork uses its pinned cxxopts submodule, GCC (tested with 13.1.0), libdl and a built-in CellIFT pass. Optional plugins, ABC, Tcl and readline are disabled in this fork only. The separate OSS CAD Suite Yosys provides slang and generic synthesis.

Choose `bash reproduce.sh setup` for sources and the fork alone, `bash reproduce.sh yosys` for setup plus synthesis, or `bash reproduce.sh verilator` for the complete flow including generation and simulation. The single bench runs all vectors in order. For a direct rerun after a full build use the commands below, substituting the printed directory.

```bash
run="$HOME/cellift.XXXXXXXX"
out="$run/benchmarks_1to1/cellift"
python3 verify.py "$run"
python3 verify.py archive
(ulimit -c 0 && bash "$out/verilator/run_verilator.sh")
```

The last command deliberately exposes the strict test's **nonzero exit**. The wrapper accepts only a failed simulation with the expected summary and dependency error. The independent checker additionally reads all 388 stores in `$out/verilator/run.log`, enumerates the possible marked inputs and checks values and masks. Each trial allows 80 cycles after reset. Expect 97 trials, 87 exact indexed address masks and 10 with extra bits. A reproduced discrepancy remains a precision failure. See [observations](linux-observations.txt) and [test scope](result.md).

## 3. Compare costs

[Generation](yosys/run_yosys.sh) checks the pinned revisions and tracked hardware and pass files. It rewrites the unused_scramble_inputs initializer as a continuous assignment in a temporary copy only. Both variants use the same top with SecureIbex, MemECC and PMP disabled. The fork instruments the lowered plain design with approximate left-shift tracking. The experiment observes dependencies without enforcing a blocking policy.

Inspect `$out/yosys/yosys.log` for the final ibex_top statistics in each section. Expect 17,470 plain and 83,710 tracked generic cells (4.79x), with zero final structural problems. Review the clock-gate latch and legacy parallel_case warnings in the flow logs. Generic synthesis has no target clock or technology library. The archive check reads the six existing area, timing and power reports in the checkout and recomputes the [mapped comparison](result.md) without invoking EDA tools.

For separate optional flows after generation, inspect [VCS](vcs/run_vcs.sh) and [DC](design_compiler/run_dc.sh) for local tool and library paths. From the generated output directory use `bash vcs/run_vcs.sh` or `bash design_compiler/run_dc.sh`. Keep these results separate from the earlier four checks and archived mapping.
