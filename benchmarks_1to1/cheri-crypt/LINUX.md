# CHERI-Crypt on Linux

Run this on x86-64 Ubuntu in a terminal. The default runs two original and twelve extended simulation cases plus two generic syntheses. It does not invoke other simulators or mapping tools. The Linux verification used an existing OSS CAD Suite 20261206 installation. The download below is large. Skip it if that version is installed.

## 1. Install tools once

```bash
sudo apt update
sudo apt install -y build-essential openjdk-8-jdk-headless python3 git curl ca-certificates tar gzip
mkdir -p "$HOME/local"
cd "$HOME/local"
curl -fL --retry 3 -o oss-20261206.tgz https://github.com/YosysHQ/oss-cad-suite-build/releases/download/2026-12-06/oss-cad-suite-linux-x64-20261206.tgz
test ! -e oss-cad-suite && tar -xzf oss-20261206.tgz
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
verilator --version
yosys -V
export JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64
export PATH="$JAVA_HOME/bin:$PATH"
java -version
```

Expect Verilator 5.055 (7d00ea0d7) and Yosys 0.71+211 (bc7e35f27). If the directory already exists, extraction is skipped. Check its version before proceeding. Select Java 8 (reference Temurin 8u302). The generator sorts Scala paths and fixes identity hashing and processor count for its pinned Java 11 elaboration process. If a hash differs, retain the failing directory and report the JDK versions. Do not relax the checks. If the package is unavailable, install a [Temurin 8 JDK](https://adoptium.net/temurin/releases/?version=8) and point JAVA_HOME to it. The [elaboration script](elaborate.sh) separately downloads a checksum-verified Java 11 runtime.

## 2. Run the pinned build

```bash
cd "$HOME"
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite/benchmarks_1to1/cheri-crypt
git rev-parse HEAD
bash reproduce.sh all
```

Save the survey revision and printed Run directory. Each invocation uses a fresh directory under your home folder. Use paths without spaces, several GB of disk and enough memory for a 4 GB Java heap plus system overhead. No FPGA is needed. The [launcher](reproduce.sh) fetches the [tested Proteus revision](https://github.com/cap-tee/cheri-crypt/tree/b8beb12bfcac0d1da16df26b84e8e6e7cacbab73/proteus), verifies the tracked sources and builds both designs. We cannot confirm the exact paper revision. Ivy retrieves Scala 2.11.12 and SpinalHDL 1.7.3 from Maven Central. No Git submodules are needed for these sources.

Replace `all` with `setup` for RTL generation alone, `original` for two cases, `extended` for twelve cases, `verilator` for both benches or `yosys` for both synthesis counts. All include generation. If generation fails, inspect generate.log in the generated benchmark directory and check access to Maven Central and GitHub.

## 3. Check a full run

Replace the placeholder with the printed directory. Stay in the survey benchmark folder.

```bash
run="$HOME/chericrypt.XXXXXXXX"
out="$run/benchmarks_1to1/cheri-crypt"
python3 verify.py "$run"
grep '^mode=' "$out/verilator/sim.log"
grep '^PASS' "$out/verilator/extended.log"
```

The [checker](verify.py) compares the fresh traces, cycle counts, write counts and generic cells to [the report](result.md). It decompresses archived Yosys logs in memory for checksum verification and checks archived area, slack and power without invoking mapping tools. The historical vcs/sim.log digest cannot be checked because only a [summary](vcs/SUMMARY.md) is distributed. A matching run remains a partial reproduction.

To rerun one extended case after building, use the following command. MODE selects control (0) or encrypted (1), VARIANT selects 0, 1 or 2 and STALL selects the original (0) or delayed (1) address schedule.

```bash
(cd "$out/build/protected" && "$out/verilator/obj_extended/Vtb" +MODE=1 +VARIANT=0 +STALL=1)
```

- Both simulation modes run on the protected core. Expect 91/557 cycles without added stalls and 130/712 with stalls. The test checks markers and external writes. It does not validate cryptographic correctness or establish confidentiality. Review verilator/compile.log and extended_compile.log for unconnected output and width warnings.
- [Yosys](yosys/run_yosys.sh) synthesizes two separate Core designs with external AXI RAM excluded, SYNTHESIS defined and no technology or clock target. Read the last hierarchy count in yosys/base.log and yosys/protected.log. Both designs have undriven signals before optimization. Expect 87,493 baseline and 240,304 protected cells. The checker requires exact hashes for both full.v files and the memory images before checking counts. See [historical results](result.md) for earlier builds.
- Optional separate flows from the generated output directory are `bash vcs/run_vcs.sh`, `bash vcs/check_init.sh` and `bash design_compiler/run_dc.sh`. Inspect tool paths before use. The default four-state encrypted run historically timed out. Examine the logs even if a process exits successfully. The archived 10 ns mappings use adapted memories without equivalence verification.
