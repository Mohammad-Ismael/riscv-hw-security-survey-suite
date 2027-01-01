# Candidate 14 — CHERI-Crypt

**Partial reproduction.** The unencrypted control completes in both simulators. Encrypted seal and invoke completes under Verilator and zero-initialized VCS, but times out under default VCS. Do not claim unconditional parity.

## Published comparison

Jackson et al., Section 5.2 (PDF p. 16), report **626 additional cycles** relative to 17 unencrypted cycles for their seal-and-invoke example with 32-byte batches. Table 4 (PDF p. 19) gives these FPGA results including 128 KiB of memory.

| FPGA metric | CHERI-Proteus | CHERI-Crypt-Proteus |
|---|---:|---:|
| LUTs | 7,790 | 25,512 |
| Flip-flops | 3,905 | 15,831 |
| BRAMs | 32 | 32 |
| Maximum frequency | 63 MHz | 57 MHz |
| Estimated dynamic power | 143 mW | 257 mW |

The FPGA resources and dynamic power are separate from our RAM-excluded ASIC estimates. The simulation control disables the permission on the protected core. Synthesis instead compares two elaborated designs.

## Experimental scope

- [TCHES 2025 paper](https://doi.org/10.46586/tches.v2025.i2.268-292), pp. 268–292, DOI 10.46586/tches.v2025.i2.268-292. See sections 5.2 and 5.2.4.
- [Source revision](https://github.com/cap-tee/cheri-crypt/tree/b8beb12bfcac0d1da16df26b84e8e6e7cacbab73/proteus). Both SpinalHDL designs expose external AXI memory over 128 KiB. Base uses cheri.SoC.static, protected uses cheriEncrypt.SoC.static. Both top modules are named Core. The protected configuration uses 32-byte batches, four cache lines, FIFO depth eight and three table entries. The on-chip RAM of the paper is excluded from synthesis.
- [program.py](program.py) directly encodes two RV32 programs following the setup of the authors' 32_sealAndInvoke and 32_sealAndInvoke_withoutEncrypt examples. It uses the released opcode definitions. The code capability covers one batch and the data capability covers two, with extra metadata space when encrypted. A marker is set inside the enclave and written to the test peripheral after returning. The control clears encryption permission on both capabilities. Both run on the protected core.
- [tb.sv](tb.sv) supplies a single-outstanding AXI memory model. It checks the returned marker, memory access to the code region, writes to both regions, and the first code word. It does not establish cryptographic correctness or authentication under tampering. The custom programs, memory timing and cycle window differ from the authors' benchmark. Do not compare the raw cycle difference to the paper's 626 additional cycles.

## Simulation

| Tool / initialization | Control | Encrypted | Code / data writes during encrypted run |
|---|---|---|---|
| [VCS T-2022.06-SP2 default summary](vcs/SUMMARY.md) | PASS, 91 cycles | FAIL, timeout after 20,000 cycles | 16 / 32 |
| [Verilator 5.055](verilator/sim.log) | PASS, 91 cycles | PASS, 557 cycles | 16 / 32 |
| [VCS init 0](vcs/initialization.log) | PASS, 91 cycles | PASS, 557 cycles | 16 / 32 |
| VCS init 1, 42, 123, each | PASS, 91 cycles | FAIL, timeout | 16 / 32 |

Both passing encrypted runs returned 0x5a and stored 0xb625dc8b at the first code word. The control left 0x05a00e13 unchanged and made no writes to these regions. The initialization sweep suggests sensitivity to initial state. The specific RTL cause is unresolved. A VCS process status of zero also accompanied fatal assertions. Interpret the PASS and timeout lines.

### Extended Verilator 5.055 checks

After generation, run [bash verilator/run_extended.sh](verilator/run_extended.sh). The [extended harness](tb_extended.sv) uses the protected core in both modes and the same single-outstanding model. [All 12 cases passed](verilator/extended.log): three marker/data variants, two modes and two address-channel schedules. Markers were 0x5a, 0x155 and 0x3ff. In the latter two variants the input data words also vary by address.

| AXI address acceptance | Control cycles | Encrypted cycles |
|---|---:|---:|
| Original | 91 | 557 |
| Blocked every third cycle | 130 | 712 |

Each run returned its requested marker and read the code base. Controls issued no external writes. Each encrypted run wrote every word of the allocated code and data regions (16 and 32 words including metadata) exactly once with full strobes, changed the first instruction in external memory and issued no writes outside these regions. These checks cover execution and write coverage only. They do not test confidentiality, authentication or the cause of the archived VCS timeout.

## Synthesis

| Yosys 0.71+211 hierarchy total | CHERI-Proteus | CHERI-Crypt | Change |
|---|---:|---:|---:|
| Generic cells (ordered generator) | 87,493 | 240,304 | +174.66% |
| Generic cells (archive) | 87,497 | 240,302 | +174.64% |
| Generic cells (Linux rerun) | 87,487 | 240,302 | +174.67% |

Archived [base](design_compiler/base/) and [protected](design_compiler/protected/) reports, SAED 14 nm RVT, 100 MHz, zero external delays:

| Quantity | Base | Protected | Change |
|---|---:|---:|---:|
| Cell area (um^2) | 44,154.912522 | 122,446.143448 | +177.31% |
| kGE (area / 310.8) | 142.07 | 393.97 | +177.31% |
| Worst reported slack (ns) | 0.00 | 0.00 | 0.00 |
| Estimated total power (mW) | 3.7051 | 9.2329 | +149.19% |

[Base](yosys/base.log.gz) and [protected](yosys/protected.log.gz) Yosys logs are gzip compressed. [Checksums](yosys/hashes.txt) refer to the original uncompressed files and archived reports. Earlier clean builds also produced 87,489/240,316 and 87,491/239,746. Repeating Yosys on identical files reproduced the first pair. Different elaborations changed generated RTL order. The current flow sorts Scala inputs and fixes the pinned elaboration JVM identity hash mode and processor count. The checker pins the generated RTL, initialization images and exact hierarchy totals. The archived ASIC estimates refer to the earlier adapted inputs. No equivalence between builds has been established. The rerun reported 64 baseline and 142 protected undriven signals before optimization and zero problems in both final checks. Their connection to the timeout has not been established.

[prepare.py](prepare.py) includes the upstream sim/gfm128_16.v multiplier in both protected tool flows. Simulation and Yosys use the generated memory initializers. For DC, the script converts read-only lookup tables to case functions, drops writable memory initialization and groups writes to each array into one clocked process in source order. Concurrent writes to the same address may have different priority. This is an ASIC estimate with unspecified writable memory power-up state. No netlist equivalence is claimed. The DC input RTL also passed both zero-initialized VCS programs. With all ones it timed out before any encrypted writes, unlike the initialized-memory simulation RTL.

## Reproduction

Follow the [Linux guide](LINUX.md) and run the [checker](verify.py). Compare with the [pre-stabilization observations](linux-observations.txt).

Use a clean Linux build directory. Place the pinned clone at ../../repositories/cheri-crypt/repo and run bash generate.sh with Java 8, Python 3 and curl. Ivy resolves Scala 2.11.12 and SpinalHDL 1.7.3 from Maven Central. The elaboration helper verifies and uses a local Temurin 11 runtime. Run the following scripts independently using bash.

- vcs/run_vcs.sh for default four-state simulation (expected failure on encrypted timeout)
- vcs/check_init.sh for diagnostic runs of generated and DC input RTL
- verilator/run_verilator.sh for two-state simulation
- yosys/run_yosys.sh for both hierarchy statistics
- design_compiler/run_dc.sh for SAED 14 nm RVT at 100 MHz, zero external delays, vectorless power

The initialized VCS runs are diagnostic only. Default four-state results remain part of the verdict.
