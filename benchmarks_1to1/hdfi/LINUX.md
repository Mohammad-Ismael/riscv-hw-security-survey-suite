# HDFI on Linux

Run this on x86-64 Ubuntu in a terminal. The default runs two strict checked-load benches and one Rocket synthesis. It does not invoke other simulators or mapping tools. The Linux verification used an existing OSS CAD Suite 20261206 installation. The download below is large. Skip it if that version is installed.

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

Expect Verilator 5.055 (7d00ea0d7) and Yosys 0.71+211 (bc7e35f27). If the directory already exists, extraction is skipped. Check its version before proceeding. Use a Java 8 JDK (tested with OpenJDK 1.8.0_302). If your distribution does not package it, install a [Temurin 8 JDK](https://adoptium.net/temurin/releases/?version=8) and set JAVA_HOME to its installation directory before exporting PATH.

## 2. Build and run

```bash
cd "$HOME"
git clone https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite.git
cd riscv-hw-security-survey-suite/benchmarks_1to1/hdfi
git rev-parse HEAD
bash reproduce.sh all
```

Record the survey revision and printed Run directory. Each invocation fetches [HDFI b917c9e](https://github.com/sslab-gatech/hdfi/tree/b917c9e245ad1121549b300d9cb548d926a9cdeb) in a new directory. This is the tested release. The paper's exact build revision is unconfirmed. The [generator](generate.sh) uses bundled Chisel and Scala 2.11.6 from Maven Central. Allow several GB of disk and at least 5 GB for the Java heap plus system memory. If generation fails, check Java, network access and generate.log in the generated benchmark directory. Stop on a digest mismatch because the register probe depends on the elaboration.

Choose `bash reproduce.sh setup` for sources and generated RTL, `original` or `extended` instead of `setup` for a single bench, `verilator` for both or `yosys` for synthesis. All modes generate RTL first.

## 3. Verify a full run

Replace the placeholder below with the printed Run directory. Stay in the survey's hdfi directory.

```bash
run="$HOME/hdfi.XXXXXXXX"
out="$run/benchmarks_1to1/hdfi"
python3 verify.py "$run"
tail -6 "$out/verilator/extended.log"
grep ' cells$' "$out/yosys/yosys.log" | tail -1
```

Both strict tests **fail enforcement**. The [runner](reproduce.sh) expects nonzero exits and checks the failure summaries. [Verification](verify.py) compares the tool inputs and every original and extended case with the reference logs and independently reconstructs the expected trace. It also checks the archived mapping reports without invoking mapping tools.

- Matching controls must write the value. Mismatches should trap and suppress the write. All 186 extended mismatches instead raised the alarm and wrote the value. The bench observes seven cycles per load. The raw commands `bash "$out/verilator/run_verilator.sh"` and `bash "$out/verilator/run_extended.sh"` return nonzero. Check compile.log and extended_compile.log under verilator for compilation failures. The harness drives selected inputs and leaves outputs unconnected. Review pin and width warnings before changing the configuration.
- Yosys uses the Rocket top and SYNTHESIS define with generic synthesis, no technology library or target frequency. Expect 32,381 cells and zero final structural problems. The frontend reports three memory-to-register conversions. This is a core count, not a full system or overhead estimate.
- Separate optional commands from the generated output directory are `bash vcs/run_vcs.sh` and `bash design_compiler/run_dc.sh`. Inspect [simulation](vcs/run_vcs.sh) and [mapping](design_compiler/synth.tcl) paths first. Only the original four cases have archived VCS observations.

See the [comparison](result.md) and [fresh evidence](linux-observations.txt).
