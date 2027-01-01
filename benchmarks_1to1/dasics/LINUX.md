# DASICS on x86-64 Linux

Use a fresh Ubuntu terminal. Allow several GB of free disk and memory beyond a 4 GB Java heap. Use a home directory without spaces. No FPGA is required.

## Install once

```bash
sudo apt update
sudo apt install -y git curl ca-certificates build-essential binutils xz-utils tar gzip python3
mkdir -p "$HOME/local"
cd "$HOME/local"
if [ ! -e oss-cad-suite ]; then
  curl -fL --retry 3 -o oss.tgz https://github.com/YosysHQ/oss-cad-suite-build/releases/download/2026-12-06/oss-cad-suite-linux-x64-20261206.tgz && tar xzf oss.tgz
fi
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
verilator --version
yosys -V
```

Check for Verilator 5.055 (7d00ea0d7) and Yosys 0.71+211 (bc7e35f27). The test host already had the suite installed. A different version can change cell counts.

## Run

```bash
cd "$HOME"
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite/benchmarks_1to1/dasics
git rev-parse HEAD
bash reproduce.sh all
```

Keep the printed revision and Run directory. The [launcher](reproduce.sh) clones NutShell-DASICS at edea2d355a299afc0c99fbbf86b2ad9ea72a0fec and initializes difftest at b00463331366d4f13e21daebbeded44b192706e5. These are the tested revisions. The authors' exact build revision is unknown.

[Generation](generate.sh) uses JDK 17, Mill 0.11.7 and firtool 1.62.0. It downloads a private runtime into the scratch directory and can reuse cached dependencies. It extracts DasicsChecker from the generated RV64 in-order Pynq Top.v without RTL edits. If generation fails, read generate.log and check GitHub, Debian and Maven Central connectivity. The launcher aligns Java user.home with HOME so the downloader and wrapper use the same cache. Check the firtool cache under ~/.cache/llvm-firtool/1.62.0/bin. Never replace a failed hash with a new expected value.

For a single testbench replace `all` with `original` or `extended`. Use `verilator` for both, `yosys` for synthesis alone or `setup` for generation alone. Every invocation starts in a new directory. Each simulation build and run or synthesis has a 600-second limit. Exit 124 indicates a timeout.

## Verify a full run

Replace the placeholder with the actual directory printed above. Stay in the survey checkout.

```bash
run="$HOME/dasics.XXXXXXXX"
out="$run/benchmarks_1to1/dasics"
python3 verify.py "$run"
grep '^PASS' "$out"/verilator/{sim,extended}.log
tail -23 "$out/yosys/yosys.log"
```

Expect 1,100 original and 2,496 additional checks. A mismatch in denial or any of the four fault outputs stops the bench. Inspect compile.log and extended_compile.log in the output verilator folder for warnings. Rerun just the original binary with `(cd "$out/verilator" && ./obj_dir/Vtb)`.

Yosys targets the combinational checker alone with SYNTHESIS defined, no clock, library or baseline. Expect 19,130 generic cells. The [checker](verify.py) also reads existing reports for mapped costs. See [results](result.md) and [Linux observations](linux-observations.txt). Separate optional commands from the output folder are `bash vcs/run_vcs.sh` and `bash design_compiler/run_dc.sh`. Review their local tool and library paths first. Neither runs in the walkthrough.
