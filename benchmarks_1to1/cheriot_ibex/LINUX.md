# CHERIoT-Ibex on Linux

Run this on x86-64 Ubuntu in a terminal. The default runs five directed RTL tests and one generic synthesis. It does not invoke other simulators or mapping tools. The Linux verification used an existing OSS CAD Suite 20261206 installation. The download below is large. Skip it if that version is installed.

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

## 2. Start from a fresh survey checkout

```bash
cd "$HOME"
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite/benchmarks_1to1/cheriot_ibex
git rev-parse HEAD
bash reproduce.sh all
```

Save the survey revision and the printed run directory. Each run creates its own directory under /tmp, clones [Microsoft's RTL](https://github.com/microsoft/cheriot-ibex/tree/7263188db616b0a78ac786a775e355bcf507f3ec) at 7263188db616b0a78ac786a775e355bcf507f3ec and checks it before and after use. This is the survey revision. The publication does not establish this exact commit. The primitives are vendored. No submodule initialization is required for these inputs.

## 3. Choose a task

From the same benchmark directory, run one command at a time.

| Command | Purpose |
|---|---|
| `bash reproduce.sh setup` | Prepare sources and scripts only |
| `bash reproduce.sh verilator` | Rebuild and run the complete T1 through T5 harness |
| `bash reproduce.sh yosys` | Synthesize the three-stage RV32E wrapper with capabilities, load filter and revoker |
| `python3 verify.py archive` | Read existing area, timing and power reports and recalculate published score changes |

A nonzero exit means the command failed or an observation differs. A counter mismatch warrants examination even if the testbench prints PASS. Check the version first. For compiler errors inspect verilator/build.log under the printed output directory. If /tmp disallows execution, choose a Linux host with executable temporary storage. Copy outputs to permanent storage before rebooting.

## 4. Read the evidence

[Selected Linux run output](linux-observations.txt) records the tool versions, observed counters and synthesis checks.

- Open verilator/verilator_sim.log in the output directory. T1 and T2 should fault at 00100094 and 0010008c without the forbidden transfers. T3 should show one target read with a clear bitmap bit and zero after revocation. T4 observes eight sweep reads. T5 counts 72 fetches. The latter two do not prove complete revocation or program execution.
- Open yosys/yosys_cheriot.log and find the last cheriot_top statistics. The 40,140 generic cells include 3,225 flip-flops (3,073 + 69 + 78 + 5). The final check reports zero problems despite 422 warnings. Review the warnings. The script supplies explicit constant-one assignments for register zero and unused ready bits in a private RTL copy. This assumes reset and does not modify upstream files.
- Compare [the report](result.md) with survey Tables III, V, VI and XII. The paper's Table 2 gives 61,422 / 26,988 = 2.28 times baseline area and 2.73 / 1.437 = 1.90 times baseline power. Table 3 excludes the background revoker. One tag per 32 bits costs 3.125% and one bitmap bit per eight bytes costs 1.5625% before alignment.
- The archived mapping gives 14,145.484890 / 310.8 = 45.51 kGE, worst reported slack of -2.43 ns and grouped power of 4.9808 mW. Different technology, timing and workload assumptions prevent an equal-performance comparison. See [the original publication](https://doi.org/10.1145/3613424.3614266) and the [survey evidence](../../EVIDENCE.md).

## Other flows

For a separate environment with the tools described in the [root setup](../../README.md), run setup first. Change to the printed Outputs directory. The individual commands are `bash vcs/run_vcs.sh` and `bash design_compiler/run_dc.sh`. The latter uses the configured SAED RVT library and a 3.33 ns clock. Keep the generated reports separate. The default workflow never calls either command.

| Fresh Linux verification | Verilator | VCS | Yosys | DC |
|---|---|---|---|---|
| Revised RTL harness and generic wrapper | 5/5 | | 40,140 cells | |
