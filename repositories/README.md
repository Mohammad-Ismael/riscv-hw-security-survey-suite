# Linux reproduction suite

Hardware-Assisted Sensitive Data Protection in Open-Source RISC-V Processors: A Survey and Empirical Evaluation

The [17 case guides](../REPRODUCTION_ROADMAP.md) describe the precise tests and synthesis boundaries. Tables V and VI cover primary simulation and synthesis, Table VII covers the five partial reproductions and Table XII separates published power from estimates. See [evidence](../EVIDENCE.md) for limitations.

## Prepare an x86-64 Linux host

Use a fresh Git checkout. Choose a home directory without spaces. Allow tens of GB for tools, upstream repositories and run directories. The default runs one design at a time. Parallel compilations can require substantially more memory. Six launchers use TMPDIR or /tmp. If space is limited, create a scratch directory and export TMPDIR to its absolute path before launch. Use paths without spaces. Keep the generated directories until you have reviewed the results.

1. Install [base prerequisites](../README.md#21-operating-system--build-dependencies) and the [CellIFT build dependencies](../benchmarks_1to1/cellift/LINUX.md). Use Python 3.9 or newer, GNU Make, GCC/G++ 11 or newer, Git, curl, tar, gzip, xz, binutils, flex and bison.
2. Install OSS CAD Suite 2026-12-06 under $HOME/local as shown in the [Raft guide](../benchmarks_1to1/raft/LINUX.md). Verify Verilator 5.055 and Yosys 0.71+211. Install [Bender 0.28.1](../benchmarks_1to1/cheshire/LINUX.md) on PATH.
3. Install Java 8 for [HDFI](../benchmarks_1to1/hdfi/LINUX.md) and [CHERI-Crypt](../benchmarks_1to1/cheri-crypt/LINUX.md). The reference run uses Temurin 8u302. Select Java 8 on PATH. Install JDK 17 separately for RVDFI and Raft. [DASICS](../benchmarks_1to1/dasics/LINUX.md) downloads its own tools.
4. Check connectivity to GitHub, Maven Central and Debian. The suite does not install system packages. Example paths on Ubuntu follow. Adapt these to your installation.

```bash
export JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64
export JDK17=/usr/lib/jvm/java-17-openjdk-amd64
export PATH="$JAVA_HOME/bin:$HOME/local/oss-cad-suite/bin:$PATH"
java -version
"$JDK17/bin/java" -version
verilator --version
yosys -V
bender --version
```

## Run from the survey root

```bash
bash repositories/run_all_simulations.sh
```

Use `--jobs 2` for two concurrent builds. For selected cases append folder names, for example `bash repositories/run_all_simulations.sh cheriot_ibex rvdfi`. Each invocation creates a fresh suite directory under your home folder. Read summary.tsv, the design's .log and .check files and the generated directory listed in that row. To retry a network failure, rerun just that design. Older run_NAME.sh helpers can require existing checkouts or newer Git versions. The suite uses the documented per-design launchers directly.

| Exit | Meaning |
|---|---|
| 0 | All selected evidence checks and scoped tests passed. |
| 1 | Evidence matched but strict tests failed. |
| 2 | A launcher, prerequisite, evidence check or variant failed. Inspect ERROR rows. |

The [variant driver](variants/README.md) runs after each of the six relevant evidence checks. Its .variant log records the new build directory, simulation and synthesis. A variant error takes precedence over exit 1. Expect five PASS and one REFINED in the Variant column. The dash marks designs without a variant.

A complete run should show 17 evidence matches with 11 scoped passes and six strict failures. Servas! fails on the released variant, D-RI5CY forwards denied writes, CellIFT reports extra bits, SPEAR-V times out in six checks, HDFI commits mismatches and RVDFI retains two stale matches. The RVDFI launcher itself exits 1 after synthesis. Each classification requires the corresponding checker to confirm the observations. Earlier VCS and mapped reports remain separate evidence. No result here establishes full-system security.

Use [individual guides](../REPRODUCTION_ROADMAP.md) for single tests, tool versions and optional flows. [MEMSEC](../benchmarks_1to1/memsec_replay/result.md) is a separate supporting experiment with an inconclusive replay result.
