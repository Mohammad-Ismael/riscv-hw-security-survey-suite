# JARVIS on Linux

Run this on x86-64 Ubuntu in a terminal. The default runs four modeled idle windows and a netlist resource comparison. It does not invoke other simulators or mapping tools. The Linux verification used an existing OSS CAD Suite 20261206 installation. The download below is large. Skip it if that version is installed.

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

Expect Verilator 5.055 (7d00ea0d7) and Yosys 0.71+211 (bc7e35f27). If the directory already exists, extraction is skipped. Check its version before proceeding. Keep the bundle in this directory because the simulator needs its Xilinx models. Use the bundle above. The runner looks there first.

## 2. Get the survey and run both checks

```bash
cd "$HOME"
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite/benchmarks_1to1/jarvis
git rev-parse HEAD
bash reproduce.sh all
```

Record the revision and printed Run directory. The [launcher](reproduce.sh) creates a fresh directory on each run, fetches the [tested revision](https://github.com/hardware-fab/JARVIS/tree/76f90293958ad85afbd7c261ed45bcc99e8add7e) and verifies the SHA-256 of jarvisTop_synth.v. The paper's precise build revision is unconfirmed. The release supplies a synthesized FPGA netlist for this test. No board is needed.

Use `bash reproduce.sh setup` to fetch and check the input alone, `bash reproduce.sh yosys` for counts only or `bash reproduce.sh verilator` for the simulation alone. Allow several GB for build files. The simulator build uses four jobs and has a 30-minute timeout including compilation. If memory runs short, reduce `-j 4` in the generated copy of [the simulation script](verilator/run_verilator.sh) and rerun that copy. Record any changes.

## 3. Verify the full run

Replace the placeholder with the Run directory printed above. Stay in the survey's jarvis directory.

```bash
run="$HOME/jarvis.XXXXXXXX"
out="$run/benchmarks_1to1/jarvis"
cat "$out/counts.txt"
grep '^PASS' "$out/verilator/run.log"
python3 verify.py "$run"
```

The [checker](verify.py) recomputes the counts, compares the windows and reads existing reports. It exits nonzero for a discrepancy from [the recorded results](result.md). Inspect yosys/console.log, yosys/yosys.log and verilator/run.log inside the printed Outputs directory if a check fails.

- [Yosys](yosys/run_yosys.sh) strips the global simulation block in a temporary copy and processes jarvisTop with Xilinx library cells and black boxes. Expect 11,544 LUT and 7,484 FF declarations, then 11,532 LUT and 6,920 FF instances. The initial check reports 343 undriven wires, including clock-domain crossing signals. The final check reports zero after optimization. This is a structural count only. No clock constraint or ASIC mapping is applied in this step.
- [Verilator](tb_jarvis.sv) checks four reset and idle sequences at a modeled 50 MHz. The expected total is 7,568 samples over 3,784 rising edges. To repeat the bench without compiling, run `"$out/verilator/build/Vtb_jarvis"`. The simplified primitives cannot demonstrate physical clock behavior or leakage resistance.
- For separate optional runs, inspect the local paths in [VCS](vcs/run_vcs.sh) and [DC](design_compiler/run_dc.sh). From the output directory run `bash vcs/run_vcs.sh` or `bash design_compiler/run_dc.sh` individually. These use fixed temporary paths. Avoid concurrent runs. The archived power totals conflict, so the checker confirms the discrepancy and reports no aggregate value.
