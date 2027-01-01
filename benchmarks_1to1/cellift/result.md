# CellIFT on Ibex

## 1. Published evidence

[Solt, Gras and Razavi](https://www.usenix.org/conference/usenixsecurity22/presentation/solt) compare cell-level tracking with gate-level tracking. They report more than 5x faster instrumentation and synthesis and 21x to 61x faster simulation where comparable. Section 7.4 targets 100 MHz with Vivado and reports up to 39% higher FPGA frequency than GLIFT, with a small decrease for PULPissimo. The 72x figure counts gate-instrumented Ibex elements relative to plain Ibex. None of these figures is a matched ASIC area measurement.

## 2. Reproduction

Follow the [Linux guide](LINUX.md) and run `bash reproduce.sh all` here. Use [OpenTitan 269ce1b](https://github.com/lowRISC/opentitan/tree/269ce1b32e36d617ccc62d9e7a71494f6f8fb52b) and [CellIFT-Yosys b38af3a](https://github.com/comsec-group/cellift-yosys/tree/b38af3a24cc2c57451fe353dce6af4aaa1383afd). The launcher builds the fork from source with -O0. The earlier optimized build linked libdl (-ldl), with executable SHA-256 82b12f4503554f03f9a88c2e9522784a3a187f533dd2d2104d31bb0febcf2573.

[Generation](yosys/run_yosys.sh) uses Yosys with slang to lower ibex_top with SecureIbex, MemECC and PMP disabled. The fork adds shadow logic with -imprecise-shl-sshl and excludes clock, reset, test enable and scan reset. [Verilator](verilator/run_verilator.sh) runs the resulting instrumented RTL.

## 3. Local directed tests

The [bench](tb_cellift.sv) checks one load and four ordered full-word stores per trial. For each input, it enumerates all assignments to the marked bits, computes the possible sums and addresses, and marks each bit that can differ from the nominal result. It checks both values and complete 32-bit dependency masks for each store. The sequence distinguishes stores even when addresses coincide.

1. A clean payload at a fixed address provides a negative control.
2. Addition by one exercises carry propagation, including wraparound.
3. AND-immediate keeps only dependencies selected by the mask.
4. A masked index selects the store address while the payload remains clean.

These tests examine exercised RTL dependencies. They do not establish universal precision, data erasure, access control or a simulation speedup.

## 4. Observed results

Verilator 5.055 ran the original vector, two single-label cases per bit (zero and all-ones inputs), 16 clean trials and 16 low-nibble trials with varying masks. All 97 clean stores, 97 additions and 97 masked results matched. All pointer payloads remained clean. Address masks matched in 87/97 cases. The 10 mismatches were strict supersets, with no missing dependencies in these cases. The strict test exits nonzero after all 388 stores. The [independent checker](verify.py) compares every [trace entry](linux-observations.txt) against possible input assignments.

For trial 3 the only possible addresses are 0x1000c and 0x10048. Their XOR is 0x44. The instrumented path marked 0x7c, including three extra bits. Treating intermediate bits as independently variable can lose correlations. These observations alone do not isolate a specific instrumentation rule.

~~~text
Original vector: sum tag=000001ff address tag=0000001c
trial=3 store=3 input=ffffffff labels=00000001 expected=0001000c/0000005a/00000044/00000000 actual=0001000c/0000005a/0000007c/00000000
trial=5 store=3 input=ffffffff labels=00000002 expected=0001000c/0000005a/00000044/00000000 actual=0001000c/0000005a/0000007c/00000000
trial=7 store=3 input=ffffffff labels=00000004 expected=0001000c/0000005a/00000044/00000000 actual=0001000c/0000005a/0000007c/00000000
trial=9 store=3 input=ffffffff labels=00000008 expected=0001000c/0000005a/00000048/00000000 actual=0001000c/0000005a/00000078/00000000
trial=77 store=3 input=00000005 labels=0000000f expected=00010010/0000005a/0000001c/00000000 actual=00010010/0000005a/0000003c/00000000
trial=79 store=3 input=00000006 labels=0000000f expected=0001000c/0000005a/00000018/00000000 actual=0001000c/0000005a/00000038/00000000
trial=81 store=3 input=00000007 labels=0000000f expected=00010014/0000005a/0000001c/00000000 actual=00010014/0000005a/0000003c/00000000
trial=93 store=3 input=0000000d labels=0000000f expected=00010010/0000005a/0000001c/00000000 actual=00010010/0000005a/0000003c/00000000
trial=95 store=3 input=0000000e labels=0000000f expected=00010014/0000005a/00000018/00000000 actual=00010014/0000005a/00000038/00000000
trial=97 store=3 input=0000000f labels=0000000f expected=0001001c/0000005a/0000001c/00000000 actual=0001001c/0000005a/0000003c/00000000
Trials=97 stores=388 mismatches=10
~~~

Each tuple lists address, payload, address mask and payload mask in hexadecimal. The archived VCS and Verilator results passed four narrower checks at one input. The old pointer check required only a nonzero address mask.

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

Yosys 0.71+211 reproduced the generic counts. The [mapped reports](design_compiler/) are archived SAED 14 nm RVT results with a 10 ns target and 0.5 ns I/O delays. Power is an estimate.

| Metric | Plain Ibex | Instrumented Ibex |
| --- | ---: | ---: |
| Generic cells | 17,470 | 83,710 |
| Mapped cells | 13,204 | 48,059 |
| Sequential cells | 1,966 | 3,898 |
| Cell area (square micrometers) | 5302.292412 | 16902.724774 |
| kGE at 310.8 square micrometers per kGE | 17.06 | 54.38 |
| Worst slack (ns, reported precision) | 0.00 | 0.00 |
| Total estimated power (mW) | 61.8216 | 64.3506 |

Generic cell count increased by a factor of 4.79, mapped area by 3.19 and estimated power by 4.09%. These measure the instrumented core relative to plain Ibex. They do not measure GLIFT or deployed silicon costs.


## Additional experiment

The [variant study](../../repositories/variants/README.md) retains the original observations above. To reproduce both runs from the survey root, use `bash repositories/run_all_simulations.sh cellift`. Read the .variant log and both verdict columns. Exit 1 preserves the original strict failure.
