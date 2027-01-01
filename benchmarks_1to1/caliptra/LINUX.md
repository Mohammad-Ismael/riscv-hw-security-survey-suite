# Caliptra on Linux

Run this on x86-64 Ubuntu in a terminal. The default runs SHA and Key Vault tests plus two RTL cell counts. It does not invoke other simulators or mapping tools. The Linux verification used an existing OSS CAD Suite 20261206 installation. The download below is large. Skip it if that version is installed.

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

## 2. Fetch and run

```bash
cd "$HOME"
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite
git rev-parse HEAD
bash repositories/run_caliptra.sh all
```

Record the survey revision and printed Run directory. The [launcher](reproduce.sh) fetches [Caliptra RTL](https://github.com/chipsalliance/caliptra-rtl/tree/39751d4d724f86aab9af0b4862348659121c920d) into a fresh directory each time and verifies the revision and tracked source files. The selected blocks use files in that checkout. No firmware or board is needed. Keep paths free of spaces and allow several GB of disk and memory.

Replace `all` with `setup` for sources only, `sha` or `vault` for one bench, `verilator` for both benches, or `yosys` for both counts. Each includes setup. If compilation exhausts memory, reduce the job count in the generated script and record the change.

## 3. Check a full run

Substitute the printed Run directory. Start in the survey root.

```bash
run="$HOME/caliptra.XXXXXXXX"
out="$run/benchmarks_1to1/caliptra"
python3 benchmarks_1to1/caliptra/verify.py "$run"
cat "$out/verilator/verilator_sim.log"
grep '^PASS' "$out/keyvault/run.log"
grep ' cells$' "$out"/yosys/yosys_*.log
```

The [checker](verify.py) compares fresh observations with an independent SHA-256 digest, expected vault responses and RTL statistics. It reads the archived reports in the survey checkout to check mapped values. See [results](result.md) and [observations](linux-observations.txt).

- [SHA test](verilator/run_verilator.sh). Expect a 5 ns period, 66 cycles, 23 polls and eight zeroed digest words. Inspect verilator/run.log for build messages.
- [Key Vault test](keyvault/run_verilator.sh). The initial slot 3 sweep expects 144 allowed and 1,152 denied responses. It drives all nine read indices including reserved index 7. This is an isolated module test. Width warnings are visible in keyvault/run.log.
- [Yosys](yosys/run_yosys.sh). The controller file list selects generic primitives. Both tops use SYNTHESIS with assertions ignored. Counts after process and memory lowering are 1,224 and 2,317. These are pre-mapping RTL cells without a target clock or library. Inspect yosys/console.log if the slang frontend fails.
- For separate optional SHA runs, inspect [VCS](vcs/run_vcs.sh) and [DC](design_compiler/run_dc.sh) paths, then run `bash vcs/run_vcs.sh` or `bash design_compiler/run_dc.sh` from the generated output directory. Archived 5 ns estimates cover the SHA blocks alone.
