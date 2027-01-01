# OpenTitan verification

[Linux setup and commands](LINUX.md) | [Verified Linux observations](linux-observations.txt)

## 1. Published evaluation

[Ciani et al.](https://doi.org/10.1145/3690823) integrated an extended Earl Grey secure element in a larger SoC. The [paper](https://doi.org/10.1145/3690823) reports 1.7 square millimeters for the secure element in GF 22 nm FD-SOI, a 500 MHz target for its clock domain and up to 2.7x SHA-256/HMAC and 1.6x AES acceleration over the baseline datapath for L1-resident payloads (pp. 24-25 of the archived paper). These are system results. Our experiments do not reproduce accelerator throughput, silicon area or end-to-end key delivery.

## 2. Reproduction

Run `bash repositories/run_opentitan.sh` from the survey root with Verilator available. The runner uses [OpenTitan 269ce1b](https://github.com/lowRISC/opentitan/tree/269ce1b32e36d617ccc62d9e7a71494f6f8fb52b). Both launchers check the revision and tracked hardware changes. The earlier report linked 7019da5. The historical synthesis revision could not be independently established.

## 3. Directed simulation

- [Ibex](tb_opentitan.sv) uses SecureIbex, MemECC and 16 PMP entries. It monitors major alerts during clean operation, forces the registered shadow output vector high for one comparison, checks the mismatch and internal alert, then checks recovery. This is comparator stimulation, not physical fault injection.
- Reset isolates each locked 4 KiB NAPOT entry. Machine-mode loads and stores at the first and last words must trap (causes 5 and 7) without any accepted target request. Both adjacent words must permit one request each. The bus grants immediately. The sweep covers individual entries, not overlap priority.
- For one encoded data read, every single bit and unordered pair of bits is inverted separately. A bus alert must follow the read. The [load/store unit](https://github.com/lowRISC/opentitan/blob/269ce1b32e36d617ccc62d9e7a71494f6f8fb52b/hw/vendor/lowrisc_ibex/rtl/ibex_load_store_unit.sv#L378-L397) combines the two error flags and leaves the corrected data output of the decoder unconnected. These trials verify alerts only.
- [DPE testbench](dpe/tb.sv), [file list](dpe/inputs.f) and [runner](dpe/run_verilator.sh) reproduce nine checks with deterministic entropy. Valid bits are OTBN, HMAC, KMAC, AES in descending order. The checks cover initialization, inactive selection, AES, HMAC, selective AES clear, reload, wipe, blocked reuse and restart. Payload checks cover AES and HMAC. Recipient copies, entropy quality and full-chip alerts remain outside scope.

## 4. Verilator 5.055 output

~~~text
PASS PMP: 16 entries, 64 denied and 64 allowed accesses
PASS ECC: 39 single-bit and 741 double-bit alerts
PASS lockstep: clean, injected discrepancy and recovery
case=1 valid=0000 expected=0000
case=2 valid=0000 expected=0000
case=3 valid=0001 expected=0001
case=4 valid=0101 expected=0101
case=5 valid=0100 expected=0100
case=6 valid=0101 expected=0101
case=7 valid=0000 expected=0000
case=8 valid=0000 expected=0000
case=9 valid=0001 expected=0001
PASS DPE routing, selective clear, wipe, valid lockout, restart
~~~

The fresh run matched all 13 records above. Verilator warned about the testbench force/release on the shadow register and a duplicate VERILATOR definition. The [sideload controller](https://github.com/lowRISC/opentitan/blob/269ce1b32e36d617ccc62d9e7a71494f6f8fb52b/hw/ip/keymgr_dpe/rtl/keymgr_dpe_sideload_key_ctrl.sv) produced 20 width-truncation warnings. These tests cover the selected destinations and sequences only. Archived VCS and Verilator passed the earlier clean store, single TOR denial and single integrity-bit alert checks. Both archived DPE runs passed nine checkpoints.

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

Yosys 0.71+211 reproduced 91,199 generic cells for hardened Ibex, including 5,744 flip-flops and one latch. The final structural check reported zero problems. The launcher rewrites the unused scramble-input initializer as a continuous assignment in a private copy of ibex_top.sv. The DPE controller is outside this build. The following paired SAED 14 nm RVT estimates use a 2 ns constraint. The hardened build jointly enables SecureIbex, MemECC and PMP. The comparison excludes the DPE controller and other SoC blocks.

| Metric | Baseline | Hardened |
| --- | ---: | ---: |
| Cell area (square micrometers) | 6242.284851 | 26214.825680 |
| kGE at 310.8 square micrometers per kGE | 20.08 | 84.35 |
| Sequential cells | 1,966 | 5,760 |
| Total cells | 14,939 | 63,995 |
| Worst slack (ns, reported precision) | 0.00 | 0.00 |
| Total estimated power (mW) | 310.2911 | 322.6686 |

[Archived reports](design_compiler/) give 4.20x area and +3.99% estimated power. Net switching dominates the grouped totals. No workload energy or individual hardening cost is established.
