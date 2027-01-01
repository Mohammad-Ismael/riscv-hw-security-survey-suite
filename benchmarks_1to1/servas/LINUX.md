# Servas! on Linux

Run this on x86-64 Ubuntu in a terminal. The default runs six AXI tests on two RTL variants and a Yosys analysis of the released variant. It does not invoke other simulators or mapping tools. The Linux verification used an existing OSS CAD Suite 20261206 installation. The download below is large. Skip it if that version is installed.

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

## 2. Reproduce from a clean checkout

```bash
cd "$HOME"
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite/benchmarks_1to1/servas
git rev-parse HEAD
bash reproduce.sh all
```

Record the survey revision. The runner prints a **Run directory** near the start. Substitute it below. Stay in the same survey directory.

```bash
python3 verify.py /tmp/servas.XXXXXXXX
python3 verify.py archive
```

The first command compares all 12 case records and the released core's Yosys counts with [the report](result.md). The second checks the arithmetic in existing area, timing and power files without launching synthesis. A mismatch stops the checker. Compare [selected Linux output](linux-observations.txt) with your observations.

**Expect a failure in the first simulation.** The reference requires one tweak offset per 64-byte data line. The released build passes 0/6 cases and ends with a deliberate testbench error. The runner recognizes that summary and failure verdict and continues. Success of the reproduction command means the documented outcome was observed. It does not certify the design. The adjusted build passes 6/6. It groups the masked address comparison and uses bytes to calculate the shift. The original source stays intact. Neither run includes a memory encryption engine (MEE).

## 3. Choose a narrower run

| Command | What it does |
|---|---|
| `bash reproduce.sh setup` | Prepare source and scripts only |
| `bash reproduce.sh upstream` | Reproduce the released behavior |
| `bash reproduce.sh adjusted` | Simulate the test-only adjustment |
| `bash reproduce.sh yosys` | Collect coarse RTL statistics on the released configuration |

Each command makes a new temporary directory. Use all for the combined checker. The script clones [Servas!](https://github.com/isec-tugraz/servas/tree/0354efcfa5bf582ae329d71bdbf27f0b952693fd), initializes [CVA6](https://github.com/openhwgroup/cva6/tree/a7ad3ec195bdf2930504a70e11448b6bc36d731d), applies the authors' hardware patch and checks Git tree bef80dc75739a75c611b392d7348a59f82db5f62. A temporary local commit records this tree. Its timestamp can change the commit ID. Required RTL dependencies follow pinned submodules. This identifies the survey inputs without assuming they generated the published FPGA bitstream.

Under the Run directory, open benchmarks_1to1/servas. Save logs elsewhere before rebooting.

- **verilator/upstream.log** and **verilator/adjusted.log** contain the case fields. For forced loads with byte deltas 0, 64 and 512, the released offsets are 256, 256 and 257. The reference gives 2048, 2049 and 2056. These values are decimal. The logs encode the complete AXI fields in hexadecimal.
- **yosys/yosys_servas.log** contains the final servas_top statistics. Expect 38,466 RTL cells with SRAM placeholders. This is neither an FPGA resource count nor an estimate of incremental area. The two temporary SystemVerilog reset rewrites are separate from the Verilator adjustment.
- If compilation fails before the summary, check the first error in that variant's log. Use the tool versions above. Reduce the Verilator job count from four to one if memory is limited. A failed tree check requires a fresh setup with the specified patch. Do not disable the check.

## 4. Compare the measurements

Survey Table III uses default CVA6 for FPGA utilization and MEMSEC for runtime. The paper's context overhead is 125 / 512 = 24.41%. Entry and exit together cost (18,866 + 17,393) / 10,353 = 3.50 times getpid. This ratio describes call latency. It does not measure sharing bandwidth. Tables V, VI and XII separately describe simulation, synthesis and power.

| Fresh verification | Verilator | VCS | Yosys | DC |
|---|---|---|---|---|
| Released core | 0/6 | | 38,466 cells | |
| Test-only adjustment | 6/6 | | | |

For the optional tools in the [root setup](../../README.md), use setup and change to the printed Outputs directory. The separate commands are `bash vcs/run_vcs.sh` and `bash design_compiler/run_dc.sh`. Neither runs automatically. Keep reports separate. The archived MEMSEC engine results are provisional because the archived synthesis log contains link errors. Do not add them to the core results.
