# Candidate 14 — CHERI-Crypt

**Partial reproduction.** The unencrypted control completes in both simulators. Encrypted seal and invoke completes under Verilator and zero-initialized VCS, but times out under default VCS. Do not claim unconditional parity.

## Experimental scope

- [TCHES 2025 paper](../../Papers/CHERI-Crypt%20Transparent%20Memory%20Encryption%20on%20Capability%20Architectures.pdf), pp. 268–292, DOI 10.46586/tches.v2025.i2.268-292. See sections 5.2 and 5.2.4.
- [Source revision](https://github.com/cap-tee/cheri-crypt/tree/b8beb12bfcac0d1da16df26b84e8e6e7cacbab73/proteus). Both SpinalHDL designs expose external AXI memory over 128 KiB. Base uses cheri.SoC.static, protected uses cheriEncrypt.SoC.static. Both top modules are named Core. The protected configuration uses 32-byte batches, four cache lines, FIFO depth eight and three table entries. The on-chip RAM of the paper is excluded from synthesis.
- [program.py](program.py) directly encodes two RV32 programs following the setup of the authors' 32_sealAndInvoke and 32_sealAndInvoke_withoutEncrypt examples. It uses the released opcode definitions. The code capability covers one batch and the data capability covers two, with extra metadata space when encrypted. A marker is set inside the enclave and written to the test peripheral after returning. The control clears encryption permission on both capabilities. Both run on the protected core.
- [tb.sv](tb.sv) supplies a single-outstanding AXI memory model. It checks the returned marker, memory access to the code region, writes to both regions, and the first code word. It does not establish cryptographic correctness or authentication under tampering. The custom programs, memory timing and cycle window differ from the authors' benchmark. Do not compare the raw cycle difference to the paper's 626 additional cycles.

## Simulation

| Tool / initialization | Control | Encrypted | Code / data writes during encrypted run |
|---|---|---|---|
| [VCS T-2022.06-SP2 default](vcs/sim.log) | PASS, 91 cycles | FAIL, timeout after 20,000 cycles | 16 / 32 |
| [Verilator 5.055](verilator/sim.log) | PASS, 91 cycles | PASS, 557 cycles | 16 / 32 |
| [VCS init 0](vcs/initialization.log) | PASS, 91 cycles | PASS, 557 cycles | 16 / 32 |
| VCS init 1, 42, 123, each | PASS, 91 cycles | FAIL, timeout | 16 / 32 |

Both passing encrypted runs returned 0x5a and stored 0xb625dc8b at the first code word. The control left 0x05a00e13 unchanged and made no writes to these regions. The initialization sweep suggests sensitivity to initial state. The specific RTL cause is unresolved. A VCS process status of zero also accompanied fatal assertions. Interpret the PASS and timeout lines.

## Synthesis

| Yosys 0.71+211 hierarchy total | CHERI-Proteus | CHERI-Crypt | Change |
|---|---:|---:|---:|
| Generic cells | 87,497 | 240,302 | +174.64% |

[prepare.py](prepare.py) includes the upstream sim/gfm128_16.v multiplier in both protected tool flows. Simulation and Yosys use the generated memory initializers. For DC, the script converts read-only lookup tables to case functions, drops writable memory initialization and groups writes to each array into one clocked process in source order. Concurrent writes to the same address may have different priority. This is an ASIC estimate with unspecified writable memory power-up state. No netlist equivalence is claimed. The DC input RTL also passed both zero-initialized VCS programs. With all ones it timed out before any encrypted writes, unlike the initialized-memory simulation RTL.

## Reproduction

Use a clean Linux build directory. Place the pinned clone at ../../repositories/cheri-crypt/repo and run bash generate.sh with Java 8, Python 3 and curl. Ivy resolves Scala 2.11.12 and SpinalHDL 1.7.3 from Maven Central. The elaboration helper verifies and uses a local Temurin 11 runtime. Run the following scripts independently using bash.

- vcs/run_vcs.sh for default four-state simulation (expected failure on encrypted timeout)
- vcs/check_init.sh for diagnostic runs of generated and DC input RTL
- verilator/run_verilator.sh for two-state simulation
- yosys/run_yosys.sh for both hierarchy statistics
- design_compiler/run_dc.sh for SAED 14 nm RVT at 100 MHz, zero external delays, vectorless power

The initialized VCS runs are diagnostic only. Default four-state results remain part of the verdict.
