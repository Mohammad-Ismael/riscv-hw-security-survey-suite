# Donky on Ariane/CVA6: published FPGA results and directed RTL evaluation

[Schrammel et al., USENIX Security 2020](https://www.usenix.org/conference/usenixsecurity20/presentation/schrammel), pp. 1677-1694. [Donky source](https://github.com/IAIK/Donky) and [CVA6 revision](https://github.com/davidschrammel/cva6/tree/fa398218e7bb6cf95cbc7fc4d38680822a4550da).

[Linux setup and verification](LINUX.md) | [Selected fresh results](linux-observations.txt)

## 1. Published platform and measurements

The RISC-V prototype uses a six-stage RV64IMAC Ariane on a Xilinx Kintex-7 KC705 at 50 MHz with Linux 5.1.0. Figures 3 and 4 show a 10-bit PTE key and four 10-bit key slots in the 64-bit DKRU. Each slot has a write-disable bit. The remaining fields are the monitor bit and 19 software bits. The monitor mediates key changes in user mode.

| Published metric | Reference and scope |
| --- | --- |
| 69,321 LUTs (+1.85%), 51,395 FFs (+0.94%) | Modified CPU relative to unmodified Ariane, section 5.1. No BRAM delta established. |
| 160 cycles, 724 cycles, 2,136 cycles | Simple DonkyLib API, getpid and complete isolated function call (dcall), respectively, on RISC-V. Figure 5 and Table 2. |
| 30 cycles | Additional cost of the optimized system-call filter check, separate from dcall. |
| 96% geometric mean throughput | Protected Mbed TLS relative to the unprotected library, Figure 9 and p. 1689, 1 KiB blocks. The text summarizes the experiment across platforms without giving a separate numerical RISC-V geomean. SPECint results are x86 only. |
| Runtime memory | 64 KiB exception stack per thread plus one stack per active thread-domain pair. The paper reports 2 MiB static data for 256 domains, up to 4,096 regions each, 1,024 keys and 256 threads (p. 1687). |

## 2. Reproduction boundary

Our RV64 bare-metal program checks selected RTL behavior. It does not run DonkyLib, the monitor software, Linux, the FPGA workloads or the authors' application benchmarks. The paper's isolation argument depends on a trusted OS and correct setup, entry interfaces and system-call filters. Neither the CPU tests nor the synthesis reports establish complete process isolation.

The paper exempts page key zero (p. 1683). In the [tested MMU](https://github.com/davidschrammel/cva6/blob/fa398218e7bb6cf95cbc7fc4d38680822a4550da/src/mmu.sv#L292-L342), the key-mismatch condition applies to user accesses outside monitor mode and excludes both zero and 0x3ff. Matching write-disable bits are checked separately on stores. These are RTL observations. The directed tests use neither special page key. Ordinary page permissions still apply.

## 3. Reproduction setup

For the manual flow, use the Donky checkout at d97ca2ab2d80437af023c92542ae0ff3657bfc12 under repositories/Donky with its CVA6 submodule initialized at fa398218e7bb6cf95cbc7fc4d38680822a4550da. The launchers check that revision and tracked source changes under src and include. From this benchmark directory run **bash verilator/run_verilator.sh** with the OSS CAD Suite available. The [testbench](tb_donky.sv) uses a 10 ns clock and an AXI memory model. The 20 ns synthesis constraint is separate.

## 4. Directed test results

**Archived VCS T-2022.06-SP2 and Verilator 5.055:** Both passed the [original three cases](https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite/blob/48cbe2d/benchmarks_1to1/donky/tb_donky.sv). Observations were a DKRU readback of 5, a handler sentinel of 0xd0 and cause 14 with zero target writes for PTE key 3 versus DKRU 0. These observations cover selected signals only.

**Revised Verilator 5.055:** Five cases passed.

| Case | Check |
| --- | --- |
| T1 | Machine-mode CSR_MPK (0x046) write and readback through an AXI store. |
| T2 | Delegated user ecall. The utvec handler outputs 0xd0, ucause is 8 and uepc identifies the ecall. |
| T3a | Slot 0 matches page key 0x203. Exactly one AXI write of 0x99 with all byte lanes enabled. |
| T3b | Key 0x003 differs only in the high key bit. Cause 14 at the store, zero target writes. |
| T3c | Slot 0x603 combines the matching key with write-disable. Same denial and fault PC. |

The three store cases keep the page mapping and store fixed. They vary only the slot value. The monitor counts accepted write data for physical address 0x80000200. It checks the fault CSR and the handler's saved cause for each denial. The memory model observes transactions, not persistence in external storage.

~~~text
[TEST] 1. CSR_MPK (0x046 / DKRU) write/readback & AXI4 commit
[OBSERVED] T1: AR=2 AW=1 written_dkru=0x5
[TEST] 2. N-extension User-Mode Trap Gate (utvec=0x80000040, medeleg/sedeleg[8], ecall)
[OBSERVED] T2: utvec_sentinel=0xd0 (expected 0xd0 via U-mode trap gate)
[OBSERVED] T2: ucause=8 uepc=0000000080000030
[OBSERVED] T3: slot=203 writes=1 data=0000000000000099 strobe=ff mcause=0 mepc=0000000080000040 handler=0
[OBSERVED] T3: slot=003 writes=0 data=0000000000000000 strobe=00 mcause=14 mepc=0000000080000048 handler=14
[OBSERVED] T3: slot=603 writes=0 data=0000000000000000 strobe=00 mcause=14 mepc=0000000080000048 handler=14
[VERDICT] PASS: 5 directed Donky cases
~~~

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

### 5.1 Yosys Generic RTL Synthesis (`donky_top`, SRAMs black-boxed)
- **Total cells (`donky_top`):** `29,844` cells in the top-level statistics, including 18 SRAM placeholders (`$dff`, `$mux`, `$add`, bitwise logic)
- **Warnings:** All 14 concern SRAM port resizing. The count describes the elaborated model and does not validate memory behavior.
- **Wires:** `27,832` (`1,166,928` wire bits), **Ports:** `10` (`495` bits)

### 5.2 ASIC Logic Synthesis (`Design Compiler O-2018.06-SP5-3`, SAED 14 nm RVT @ 50 MHz / 20.0 ns)

| Metric | Value (`donky_top`) |
|---|---|
| **Library & Operating Point** | `saed14rvt_base_tt0p8v25c.db` (`0.8 V`, `25 C`, `ND2_1 = 0.3108 um^2`) |
| **Clock Period / Frequency** | `20.00 ns` (`50 MHz`, matching KC705 evaluation) |
| **Total Core Logic + FF Area** | `66,988.86 um^2` (**215.54 kGE** via `Area / ND2_1`) |
| **Combinational / Non-Combinational Split** | `43,078.52 um^2` (`64.3%`) / `23,910.33 um^2` (`35.7%`) |
| **Total Synthesized Cells** | `155,923` reported cells (including hierarchy) |
| **Worst Negative Slack (WNS)** | **`+1.31 ns` (MET)** (critical path `18.67 ns` register-to-register arrival, `6.0 ns` I/O constraints separate) |
| **Total Dynamic + Leakage Power** | **`2.4464 mW`** (`2.4295 mW` dynamic including `1.9960 mW` internal and `0.4335 mW` switching, `16.9983 uW` leakage) |
| **Donky `csr_regfile_i` Block** | `3,685.42 um^2` (**11.86 kGE**, `5.5%` of core) |
| **Donky `lsu_i/i_mmu` Block** | `5,891.08 um^2` (**18.96 kGE**, `8.8%` of core) |

Sources: [area](design_compiler/area_hier.rpt), [timing](design_compiler/timing.rpt) and [power](design_compiler/power.rpt). The area conversion is 66,988.855487 / 310.8 = 215.54 kGE. The grouped total includes 0.013616 mW of black-box switching. Grouped leakage is 16.993 uW, slightly below the separate 16.9983 uW summary. Memory macros are uncharacterized. The power report includes switching at black-box boundaries, and the archived tool log warns of unannotated outputs.

## 6. Comparison limits

These are absolute estimates for the modified core with SRAM stubs. CSR and MMU subtotals include baseline functionality. Computing an incremental ASIC overhead would require a matched unmodified core. The common 50 MHz target does not make these estimates comparable to incremental FPGA utilization. Yosys reports hierarchical RTL cells after processing and memory passes, not mapped gates. Its script normalizes aggregate assignments in temporary copies of issue_read_operands.sv and scoreboard.sv for slang.

## 7. Launchers and testbench

- **Shared SystemVerilog Testbench:** [`tb_donky.sv`](tb_donky.sv)
- **Synopsys VCS:** [`vcs/run_vcs.sh`](vcs/run_vcs.sh) (`vcs -full64 -sverilog +define+WT_DCACHE +define+SYNTHESIS +define+VERILATOR -timescale=1ns/1ps -top tb_donky`)
- **Verilator (`5.055 devel`):** [`verilator/run_verilator.sh`](verilator/run_verilator.sh) (`verilator --binary --timing --Wno-fatal ... -DWT_DCACHE -DSYNTHESIS --top-module tb_donky`)
- **Yosys + `slang`:** [`yosys/run_yosys.sh`](yosys/run_yosys.sh) (`yosys -m slang`, `hierarchy -check -top donky_top; proc; opt_expr; opt_clean; memory; opt_clean; stat -top donky_top`)
- **Design Compiler (`O-2018.06-SP5-3`):** [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh) & [`design_compiler/synth_donky.tcl`](design_compiler/synth_donky.tcl) (`create_clock -period 20.0`, `compile_ultra -no_autoungroup`, SAED 14 nm RVT)
