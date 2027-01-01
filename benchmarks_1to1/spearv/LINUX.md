# SPEAR-V on Linux

Run this on x86-64 Ubuntu in a terminal. The default runs 63 directed trials and a pair of pre-mapping Yosys comparisons. It does not invoke other simulators or mapping tools. The Linux verification used an existing OSS CAD Suite 20261206 installation. The download below is large. Skip it if that version is installed.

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

## 2. Run the two pinned designs

```bash
cd "$HOME"
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite/benchmarks_1to1/spearv
git rev-parse HEAD
bash reproduce.sh all
```

Record the survey revision and printed Run directory. Each invocation uses a new directory. Reserve several GB for compilation. The [launcher](reproduce.sh) fetches [modified CVA6](https://github.com/davidschrammel/cva6/tree/19eaf312051db59453a0b30df04504cfab820ba3) and [baseline](https://github.com/davidschrammel/cva6/tree/7760227f887c59a2ae1b89e70fb20582a2d5c5b3) over HTTPS. It verifies both revisions and initializes pinned dependencies under src. These revisions define our comparison. The exact revisions used for the authors' FPGA build are unconfirmed.

For sources only run `bash reproduce.sh setup`. Use `bash reproduce.sh yosys` for the two counts or `bash reproduce.sh verilator` for the modified core's simulation. Each command includes setup. A submodule download failure requires network access to GitHub. If compilation exhausts memory, reduce the four jobs in the generated Verilator launcher and record the change.

## 3. Check a full run

Substitute the printed Run directory below. Stay in the survey's spearv directory.

```bash
run="$HOME/spearv.XXXXXXXX"
out="$run/benchmarks_1to1/spearv"
python3 verify.py "$run"
grep '^ASID' "$out/verilator/run.log"
grep ' cells$' "$out"/yosys/yosys_*.log
```

[The checker](verify.py) reads the two fresh counts, compares completed trials and ASID summaries and recalculates archived report values. Success means the observations match, including **six unresolved timeouts**. To rerun just the compiled test, use `(ulimit -c 0 && "$out/verilator/work/obj_dir/sim_verilator")`. Its nonzero exit is intentional when the six cases fail. The wrapper requires the expected failure summary. See [result.md](result.md) for the control settings, trap causes and earlier test scope.

- [Verilator](verilator/run_verilator.sh) uses [one bench](tb_spearv.sv) for all 63 cases. Check verilator/run.log for build errors and the final summary. ASID 1 has 51 successful checks. With ASID 0, six ordinary accesses complete and six enclave accesses time out. No target transfer or trap was observed in the latter cases. A timeout proves neither correct denial nor unauthorized access.
- [Yosys](yosys/run_yosys.sh) uses ariane, WT_DCACHE and black-box SyncSpRamBeNx64 SRAMs for both designs. The baseline scoreboard resets an enum-containing structure with integer zero. Both reads enable --relax-enum-conversions to handle that syntax without modifying RTL. Both report an unsized concatenation in csr_regfile.sv. Inspect yosys/console.log and the individual logs. Counts after process and memory lowering have no technology library or frequency target.
- Optional separate launchers from the generated output directory are `bash vcs/run_vcs.sh` and `bash design_compiler/run_dc.sh`. Inspect their [simulation](vcs/run_vcs.sh) and [mapping](design_compiler/run_dc.sh) paths first. The archived 20 ns SAED 14 nm RVT results exclude SRAM area. The checker reads those files in the survey checkout without rerunning either tool.
