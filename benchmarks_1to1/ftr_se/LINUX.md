# FTR-SE on Linux

Run this on x86-64 Ubuntu in a terminal. The default runs completion and AXI tests, paired RTL counts and a seed-width comparison. It does not invoke other simulators or mapping tools. The Linux verification used an existing OSS CAD Suite 20261206 installation. The download below is large. Skip it if that version is installed.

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
```

Expect Verilator 5.055 (7d00ea0d7) and Yosys 0.71+211 (bc7e35f27). If the directory already exists, extraction is skipped. Check its version before proceeding. The runner looks there first.

## 2. Fetch and run

```bash
cd "$HOME"
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite
git rev-parse HEAD
bash repositories/run_ftr_se.sh all
```

Record the printed revision and Run directory. The [launcher](reproduce.sh) fetches [Security-Engine](https://github.com/mashahedurrahman/Security-Engine/tree/18fe8b261c6591db9b5fd179e0d46d8594ec98ae) in a new directory per invocation. It verifies the revision and tracked PUF_final sources. This is the survey revision. The policy paper does not establish the exact RTL revision. Allow several GB of RAM and disk. Our complete run used about 2 GB of disk. Keep paths free of spaces.

Replace `all` with `setup` for sources only, `original` for completion checks, `extended` for the AXI bench, `verilator` for both benches or `yosys` for cell counts. Only `all` also creates a separate slice directory and repeats the extended bench and counts with the low seed byte explicitly connected. The upstream checkout stays unchanged.

## 3. Check the full run

Substitute your Run directory and stay in the survey root.

```bash
run="$HOME/ftr_se.XXXXXXXX"
out="$run/benchmarks_1to1/ftr_se"
python3 benchmarks_1to1/ftr_se/verify.py "$run"
cat "$out/verilator/verilator_sim.log"
grep '^PASS' "$out/verilator/extended.log"
grep ' cells$' "$out"/yosys/yosys_puf_*.log
```

[The checker](verify.py) compares fresh logs to [archived observations](result.md), checks both sets of Yosys counts and recalculates areas from existing reports. It exits nonzero on mismatch. Inspect verilator/run.log, verilator/extended_build.log or yosys/console.log under the failed configuration. If compilation runs out of memory, lower the job count in the generated Verilator scripts and record the change.

- The [original bench](tb_ftr_se_puf.sv) observes 260 and 286 cycles at a modeled 100 MHz. The [extended bench](tb_extended.sv) has a 200 microsecond watchdog. It checks full responses, one-hot register writes and four sweeps of eight ARPROT settings by eight words. Repeat it directly with `"$out/verilator/obj_extended/sim_ftr_se"`.
- [Yosys](yosys/run_yosys.sh) uses read_verilog and counts RTL cells after process and memory lowering with no library or clock constraint. Read the final hierarchy for totals. Expect 191 for PUF_Top and 590 for PUF_wrapper including the core.
- Optional original-design launchers from the output directory are `bash vcs/run_vcs.sh` and `bash design_compiler/run_dc.sh`. Review [simulation](vcs/run_vcs.sh) and [mapping](design_compiler/run_dc.sh) paths first. The old wrapper map has an unresolved core. No integrated mapped cost is established.
