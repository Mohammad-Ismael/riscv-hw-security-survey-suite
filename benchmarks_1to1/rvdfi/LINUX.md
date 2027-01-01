# RVDFI on x86-64 Linux

Use a fresh Ubuntu terminal. Allow at least 10 GB of free disk for the checkout, tools and caches, and memory beyond a 3 GB Java heap. Use a home directory without spaces. No FPGA is required.

## Install once

```bash
sudo apt update
sudo apt install -y openjdk-17-jdk-headless git curl ca-certificates build-essential binutils xz-utils tar gzip python3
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
cd riscv-hw-security-survey-suite/benchmarks_1to1/rvdfi
git rev-parse HEAD
export JDK17=/usr/lib/jvm/java-17-openjdk-amd64
bash reproduce.sh all
```

Keep the printed revision and Run directory. **Expect a failed extended test.** The [launcher](reproduce.sh) records the failure, runs Yosys and returns the extended exit code (1 on the test host). Run the next commands separately, even after this failure. A timeout (124), build failure or different trace is a different outcome.

The launcher clones [RVDFI](https://github.com/flwave/RVDFI/tree/e09324d074b288428a4d150b937f7d0b73d7d08e) at the tested revision e09324d074b288428a4d150b937f7d0b73d7d08e. The exact authors' build revision is unknown. No submodule or LLVM setup is needed to extract the buffer. The test host used an existing Temurin 17.0.21.1+2 JDK. Set JDK17 to your JDK root if different.

[Generation](generate.sh) checks the SHA-256 of LazyRoCC.scala, extracts lines 211-254, removes the unused implicit parameter and adds the Chisel import and emitter. Mill 0.11.7 downloads Scala 2.12.17 and Chisel 3.4.4 from Maven Central. If generation fails, check generate.log, JDK17, network access and available disk. Keep the expected hashes intact.

## Verify the full run

Replace the placeholder with the actual Run directory. Stay in the survey checkout.

```bash
run="$HOME/rvdfi.XXXXXXXX"
out="$run/benchmarks_1to1/rvdfi"
python3 verify.py "$run"
cat "$out/extended.status"
grep -E 'MISMATCH|checks=' "$out/verilator/extended.log"
tail -23 "$out/yosys/yosys.log"
```

The [checker](verify.py) verifies **agreement with the archive**, including two failed comparisons. The original test expects 262 passes. The extension expects the redundancy signal io_red to clear after matching stores. It stays high at comparisons 22,624 and 22,750. The final assertion fails after all 22,815 comparisons. See the [report](result.md) and [Linux observations](linux-observations.txt) for scope and evidence.

Replace `all` with `original` or `extended` for a single bench, `verilator` for both, `yosys` for synthesis or `setup` to generate only. Each invocation creates a new directory. Each simulation build and run or synthesis has a 600-second timeout. Inspect verilator/compile.log and verilator/extended_compile.log for build errors. Rerun just the original binary with `(cd "$out/verilator" && ./obj_dir/Vtb)`.

Yosys synthesizes DFILdOptBuf with SYNTHESIS defined and no technology, clock target or baseline. Expect 21,283 generic cells. Separate optional commands from the generated output directory are `bash vcs/run_vcs.sh` and `bash design_compiler/run_dc.sh`. Review local tool and library paths first. Neither runs in this walkthrough. Avoid run.sh for an open-source-only run.
