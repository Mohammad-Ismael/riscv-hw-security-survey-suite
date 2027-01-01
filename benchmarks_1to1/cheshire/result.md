# Cheshire verification

## 1. Published scope

[Ottaviano et al.](https://doi.org/10.1109/TCSII.2023.3289186) studied accelerator integration in TSMC 65 nm. The crossbar share grew from 3.6% to 10.6% with zero to eight accelerator port pairs. The 200 MHz design target and measured Neo operation up to 325 MHz at 1.2 V are separate results. Neo stayed within 300 mW in the reported experiments. Approximately 250 pJ/B applies to the RPC DRAM interface. None of these figures measures PMP overhead.

## 2. SoC configuration and historical checks

[Cheshire 6c6dd5e](https://github.com/pulp-platform/cheshire/tree/6c6dd5e834347f72c7be31cd6c41021ec293c5b9) defaults to zero CVA6 PMP entries. Our second build sets Cva6NrPMPEntries to eight while retaining the port configuration. This sets capacity only. The [Verilator harness](tb_cheshire.sv) uses SystemVerilog and the [VCS harness](vcs/tb_cheshire_vcs.sv) uses lowered wrappers and behavioral SRAM.

Both archived runs sampled 200 post-reset cycles with zero reported errors. Both builds ended with debug inactive and UART TX high. The checks sample debug and test for unknown LLC address-valid and UART signals. Two-state Verilator cannot establish four-state X behavior. Neither bench requires instruction retirement, a BootROM fetch, a completed AXI transfer or a configured protection policy.

The initial Linux replay inherited a 1 ps unit and finished in about 1 ns. Its cycle count alone did not demonstrate a 200 MHz stimulus. The revised RTL bench declares a 1 ns unit and 1 ps precision and checks for 5 ns between consecutive rising edges. The RTL reset run is independent of the black-boxed Yosys netlists.

## 3. Reproducing the isolated permission checks

Follow the [Linux guide](LINUX.md) for a clean checkout, both simulations and the paired counts. The older `bash repositories/run_cheshire.sh` command covers only the isolated PMP suites. With the prepared checkout, `bash benchmarks_1to1/cheshire/pmp/run_verilator.sh` runs both suites. The [runner](pmp/run_verilator.sh) checks the Cheshire, CVA6 and common_cells revisions and resolves the [input list](pmp/inputs.f). It uses the CV64A6 IMAFDC Sv39 configuration with a 56-bit physical address and two instances of [CVA6 PMP](https://github.com/openhwgroup/cva6/blob/4c02b24fe7c04690f626776a92274da24f80d1da/core/pmp/src/pmp.sv). No boot software is involved.

The [original test](pmp/original.sv) sets a read-only TOR range [0x1000, 0x2000). [Archived observations](pmp/archived.txt) agree in both simulators. The historical VCS run used this [port-width substitution](pmp/vcs_width.patch). Verilator uses unmodified PMP sources.

## 4. Verilator 5.055 observations

| [Test output](pmp/observed.txt) | Cases | Eight entries | Zero entries |
| --- | ---: | --- | --- |
| Original TOR replay | 16 | 7 allowed, 9 denied | 16 allowed |
| [Expanded sweep](pmp/expanded.sv) | 3,672 | 1,800 allowed, 1,872 denied | 3,672 allowed |

All decisions matched the expected output. The original replay is separate from the expanded total.

- 2,160 interval checks cover a 4 KiB TOR range and 8-byte, 64-byte and 4 KiB NAPOT ranges, including a high physical address. Each tests five byte addresses, six permission masks excluding reserved write-without-read combinations, both lock states, three privilege levels and read, write and execute requests.
- 1,512 overlap checks exercise all 28 ordered-by-index slot pairs, reversing allow and deny permissions. Both entries are locked. The lower-index 64-byte range takes priority over the 4 KiB range at both endpoints. The following byte uses the broader rule.

These are single-address permission decisions. They do not test multi-byte crossing behavior, CSR lock programming, downstream transfers, retirement or DMA.

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

The corrected [Yosys flow](yosys/run_yosys.sh) uses `hierarchy -keep_portwidths`. The [width checker](check_widths.py) compares six buses per instance against the SRAM parameters. The [Linux observations](linux-observations.txt) separate the corrected counts from the original 176,334 and 180,821. Each original build had 107 port resize warnings affecting 33 of 41 SRAMs. For example, Yosys resized a valid/dirty SRAM data port from 136 to 36 bits. The corrected runs retain four shift-count warnings each. The counts are structural. The archived mapping remains provisional pending new runs with the corrected netlists. The mapping, timing and power reports are archived. The mapped builds use SAED 14 nm RVT, a 5 ns constraint and black-boxed SRAMs. The [preparation script](design_compiler/prep_dc_verilog.py) documents lowering. Area in kGE is cell area divided by 310.8 square micrometers.

| Metric | Zero PMP entries | Eight PMP entries |
| --- | ---: | ---: |
| Yosys RTL cells | 176,335 | 180,822 |
| Cell area in square micrometers | [656,051.342159](design_compiler/area_base_hier.rpt) | [698,156.481741](design_compiler/area_pmp_hier.rpt) |
| kGE | 2,110.85 | 2,246.32 |
| Worst slack in ns | [0.00 met](design_compiler/timing_base.rpt) | [-0.04 violated](design_compiler/timing_pmp.rpt) |
| Grouped power in mW | [48.5943](design_compiler/power_base.rpt) | [48.8067](design_compiler/power_pmp.rpt) |
| Dynamic plus leakage in mW | 48.3150 + 0.2850482 = 48.6000482 | 48.4989 + 0.3134436 = 48.8123436 |
| Cell references | [Base](design_compiler/reference_base.rpt) | [PMP](design_compiler/reference_pmp.rpt) |

The comparison gives +2.54% RTL cells, +6.42% mapped area and +0.44% grouped power. Separately printed components exceed grouped totals by about 0.006 mW in each report. We use the grouped totals consistently. The eight-entry timing miss precludes a claim of equal demonstrated throughput or energy efficiency.
