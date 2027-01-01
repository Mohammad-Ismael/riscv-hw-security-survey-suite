# Servas! on CVA6

[Steinegger et al., ESORICS 2021](https://doi.org/10.1007/978-3-030-88428-4_19) | [Servas! repository](https://github.com/isec-tugraz/servas/tree/0354efcfa5bf582ae329d71bdbf27f0b952693fd)

[Linux setup and rerun](LINUX.md) | [Selected Linux observations](linux-observations.txt)

## 1. Published design

RVAS uses authenticated memory encryption. The prototype uses ASCON-128 with MEMSEC. AES was proposed for future study. The general 192-bit tweak includes a 58-bit freshness counter managed by the memory encryption engine (MEE) and 134 context bits. The Sv39 implementation uses 125 context bits per 512-bit cache line, roughly 25% storage overhead (section 7.2). The released RTL declares a 134-bit AXI user field. Its packed context contains 33 offset, 3 range, 2 privilege, 7 page attribute and 80 session bits. An agreed segment and secret memory color allow sharing without a copy. This is distinct from distributing the MEE key.

## 2. Published evaluation

- Kintex-7 KC705 at 50 MHz, Linux 5.10 and 256 MB accessible DRAM. Relative to default CVA6, LUTs increased 20.27% and FFs 19.13%. The MEE contributed 61.84% of the extra LUTs and the cache 37.26%. The remaining 0.90% is derived.
- Relative to MEMSEC, runtime increased 16.7% for CoreMark, 20.0% for LMbench and 24.5% for BEEBS.
- Table 2 reports median cycles of 18,866 for entry, 17,393 for exit and 10,353 for getpid. The paper reports about 3.5 times getpid latency for an enclave call returning a constant. This is not a measurement of shared-memory throughput.

## 3. Reproduction setup

The benchmark expects the Servas! CVA6 patch applied under repositories/servas/hardware/cva6. The archived checkout was 02ee98ddb313578bb6d03e32c62922dca257994a. Launchers verify the Git tree because applying the same patch can produce a different commit ID.

Run each command separately from this directory. The first is expected to exit unsuccessfully on this revision. The second builds a separate test-only source copy. Neither changes the CVA6 checkout.

~~~bash
bash verilator/run_verilator.sh upstream
bash verilator/run_verilator.sh adjusted
~~~

The machine-mode program checks CSR_E_MSID_0 (0x7c2), store data, AXI address metadata, the returned load value and a completion sentinel. The test memory returns a fixed payload, not ciphertext. There is no MEE, security monitor or Linux workload in the simulation.

## 4. Directed observations

Archived VCS and Verilator each passed [four original checks](https://github.com/Mohammad-Ismael/riscv-hw-security-survey-suite/blob/9c0b8f2/benchmarks_1to1/servas/tb_servas.sv). Those checks used CSR readback and zero/nonzero fields. A forced U-range bit could produce a nonzero result even if the automatic M-range check failed.

Verilator 5.055 ran six reset-separated cases against the same 64-byte-line reference. The three case bits select U-range overrides for the first store at 0x10008, the outside store at 0x20000 and the load at 0x20000 plus delta. The first store is inside the programmed M-range. With no override it should carry the M-range flag. The other accesses should have zero metadata unless overridden. The checks compare all 134 bits. The final two cases move the load by 64 and 512 bytes.

- **Released RTL, 0/6 cases passed.** CSR and returned data were correct throughout. The automatic in-range store emitted zero. Forced load offsets at deltas 0, 64 and 512 were 256, 256 and 257. Each case had at least one field mismatch. The six failures share checks and are not six independent defects.
- **Adjusted RTL, 6/6 passed.** The launcher groups the masked address before equality comparison and converts cache-line widths from bits to bytes before taking the base-2 logarithm in enclave_effective_tweak.sv. For a 512-bit data line, the shift changes from 9 to 6. The three forced offsets became 2048, 2049 and 2056. The checks exercise the data path only. They do not establish encryption, rejection of remapped pages, replay protection or correct operation for other configurations.

Selected simulator output follows. Offsets and AXI fields in the logs are hexadecimal.

### upstream

~~~text
case=000 delta=000 CSR=0000000000000005 first=0000000000000000000000000000000000 store=0000000000000000000000000000000000 load=0000000000000000000000000000000000 data=cafebabe12345678 done=00000000000000aa flags=11111
case result=FAIL
case=100 delta=000 CSR=0000000000000005 first=0000000008038000000000000000000000 store=0000000000000000000000000000000000 load=0000000000000000000000000000000000 data=cafebabe12345678 done=00000000000000aa flags=11111
case result=FAIL
case=110 delta=000 CSR=0000000000000005 first=0000000008038000000000000000000000 store=0000000010038000000000000000000000 load=0000000000000000000000000000000000 data=cafebabe12345678 done=00000000000000aa flags=11111
case result=FAIL
case=101 delta=000 CSR=0000000000000005 first=0000000008038000000000000000000000 store=0000000000000000000000000000000000 load=0000000010038000000000000000000000 data=cafebabe12345678 done=00000000000000aa flags=11111
case result=FAIL
case=101 delta=040 CSR=0000000000000005 first=0000000008038000000000000000000000 store=0000000000000000000000000000000000 load=0000000010038000000000000000000000 data=cafebabe12345678 done=00000000000000aa flags=11111
case result=FAIL
case=101 delta=200 CSR=0000000000000005 first=0000000008038000000000000000000000 store=0000000000000000000000000000000000 load=0000000010138000000000000000000000 data=cafebabe12345678 done=00000000000000aa flags=11111
case result=FAIL
[SUMMARY] 0/6 cases passed
~~~

### adjusted

~~~text
case=000 delta=000 CSR=0000000000000005 first=0000000000098000000000000000000000 store=0000000000000000000000000000000000 load=0000000000000000000000000000000000 data=cafebabe12345678 done=00000000000000aa flags=11111
case result=PASS
case=100 delta=000 CSR=0000000000000005 first=0000000040038000000000000000000000 store=0000000000000000000000000000000000 load=0000000000000000000000000000000000 data=cafebabe12345678 done=00000000000000aa flags=11111
case result=PASS
case=110 delta=000 CSR=0000000000000005 first=0000000040038000000000000000000000 store=0000000080038000000000000000000000 load=0000000000000000000000000000000000 data=cafebabe12345678 done=00000000000000aa flags=11111
case result=PASS
case=101 delta=000 CSR=0000000000000005 first=0000000040038000000000000000000000 store=0000000000000000000000000000000000 load=0000000080038000000000000000000000 data=cafebabe12345678 done=00000000000000aa flags=11111
case result=PASS
case=101 delta=040 CSR=0000000000000005 first=0000000040038000000000000000000000 store=0000000000000000000000000000000000 load=0000000080138000000000000000000000 data=cafebabe12345678 done=00000000000000aa flags=11111
case result=PASS
case=101 delta=200 CSR=0000000000000005 first=0000000040038000000000000000000000 store=0000000000000000000000000000000000 load=0000000080838000000000000000000000 data=cafebabe12345678 done=00000000000000aa flags=11111
case result=PASS
[SUMMARY] 6/6 cases passed
~~~

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

The new Linux run reproduced the released RTL statistics. The adjusted RTL has not been synthesized. Yosys 0.71+211 with slang counted 38,466 hierarchical cells, 32,977 wires, 1,540,004 wire bits and six ports. This coarse RTL count includes 32 SRAM stubs. Of 81 warnings, 80 concern SRAM port resizing and one concerns an unsized concatenation in src/csr_regfile.sv:1133. Verilator also flagged an out-of-range selection at src/pmp/src/pmp.sv:41. These runs do not verify PMP or SRAM behavior.

The archived SAED 14 nm RVT mappings use a 20 ns clock constraint, 6 ns I/O delays and 0.3108 square micrometers per GE. Divide cell area by 310.8 for kGE.

| Block | Area (square micrometers) | kGE | Slack (ns) | Power (mW) | Cells |
| --- | ---: | ---: | ---: | ---: | ---: |
| CVA6 with RVAS, SRAM excluded | 86,109.09 | 277.06 | +1.88 | 3.1573 | 203,432 |
| **Separate MEMSEC engine, provisional** | 27,681.80 | 89.07 | +6.94 | 0.8078 | 61,368 |

[Core area](design_compiler/area_hier.rpt), [timing](design_compiler/timing.rpt), [power](design_compiler/power.rpt). The execution stage occupies 35,738.45 square micrometers, issue 18,662.74 and cache subsystem 14,091.10. The remaining logic accounts for 17,616.81, including 6,122.80 for the CSR register file.

[Provisional engine area](design_compiler/memsec_area_hier.rpt), [timing](design_compiler/memsec_timing.rpt), [power](design_compiler/memsec_power.rpt). The archived dc_memsec.log contains 205 error messages, including 102 LINK-1 and 102 LINK-25 messages about rate_converter ports and one UID-109 design lookup error. These are repeated messages, not a count of unique defects. The generated reports do not confirm a complete mapping or timing closure.

## 6. Interpretation limits

The archived core script adapted the read-tweak port width in a temporary cache source. Yosys normalized aggregate resets for slang. The simulation-only adjustments above are separate. There is no matched unmodified CVA6 ASIC run. Donky is a modified design, so subtraction cannot establish RVAS overhead. The separately mapped blocks are not an integrated system and their results are not summed.

The revised DC launcher isolates new output and rejects logged errors. The engine script checks the parameterized top and link result. Resolve the VHDL port mismatches and verify the intended memories and hierarchy before relying on any engine figure.

## 7. Launchers and sources

- **Shared SystemVerilog Testbench:** [`tb_servas.sv`](tb_servas.sv)
- **Synopsys VCS:** [`vcs/run_vcs.sh`](vcs/run_vcs.sh) (`vcs -full64 -sverilog +define+RVAS +define+WT_DCACHE +define+SYNTHESIS +define+VERILATOR -timescale=1ns/1ps -top tb_servas`)
- **Verilator (`5.055 devel`):** [`verilator/run_verilator.sh`](verilator/run_verilator.sh) (`verilator --binary --timing -DRVAS -DWT_DCACHE -DSYNTHESIS --top-module tb_servas`)
- **Yosys + `slang`:** [`yosys/run_yosys.sh`](yosys/run_yosys.sh)
- **Design Compiler (`O-2018.06-SP5-3`):** [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh), [`design_compiler/synth_servas.tcl`](design_compiler/synth_servas.tcl), & [`design_compiler/synth_memsec.tcl`](design_compiler/synth_memsec.tcl)


## Additional experiment

The [variant study](../../repositories/variants/README.md) retains the original observations above. To reproduce both runs from the survey root, use `bash repositories/run_all_simulations.sh servas`. Read the .variant log and both verdict columns. Exit 1 preserves the original strict failure.
