# Sensitive data protection evidence matrix

The [separate variant study](repositories/variants/README.md) tests five proposed RTL corrections and a bounded CellIFT refinement. The original observations below remain unchanged.

Companion to the survey. The rows follow Table II. Each record answers the same twelve questions. Deployment entries are engineering judgments, not certifications. A paper, release, or test can describe a different boundary. P denotes a publication, R source inspection, E an experiment and D a calculation. NR means no supported value here. NA means outside scope. A dash indicates no matched comparison.

Use the linked report for original sources, the exact test scope and reproduction instructions. Links to tool directories describe archived work. Revised tests are not necessarily available for both simulators. See [verification checklist](VCS_DC_CHECKLIST.md). [MEMSEC](benchmarks_1to1/memsec_replay/result.md) is a supporting experiment.

See the [eligibility decisions and reviewer checks](SUBMISSION_ROADMAP.md) for the distinction between 15 designs and two evaluation platforms.

## Index

- [Servas!](#servas)

- [SPEAR-V](#spear-v)

- [Cheshire](#cheshire)

- [DASICS](#dasics)

- [CHERIoT](#cheriot)

- [Donky](#donky)

- [Protego](#protego)

- [CHERI-Crypt](#cheri-crypt)

- [D-RI5CY](#d-ri5cy)

- [CellIFT](#cellift)

- [HDFI](#hdfi)

- [RVDFI](#rvdfi)

- [Raft](#raft)

- [JARVIS](#jarvis)

- [OpenTitan](#opentitan)

- [Caliptra](#caliptra)

- [FTR-SE](#ftr-se)

## Servas!

[Pinned implementation](https://github.com/isec-tugraz/servas/tree/0354efcfa5bf582ae329d71bdbf27f0b952693fd) and [Linux checks](benchmarks_1to1/servas/LINUX.md). Source locator - pp. 13-14, benchmark baselines and FPGA use.

| Attribute | Evidence or deployment judgment |
|---|---|
| Asset | Enclave cache line |
| Threat | Hostile OS or external memory |
| Location | CVA6 and memory shield |
| Mechanism | Bind line to context. Memory shield binds contents to access context [P] |
| Unit and marking | Range override tested, session selection in RTL [E+R] / Enclave cache line |
| Property | Confidentiality and integrity |
| Hardware path | CVA6 and memory shield / AXI user fields carry load and store tweaks [E] |
| Software action | Monitor sets ranges and colors |
| OS, compiler or trusted runtime | Monitor configures page context independently of OS |
| Cost and measurement scope | Published or repository scope, area, timing, performance and metadata where available - Xilinx KC705 FPGA / CVA6 / CVA6 (area), MEMSEC (runtime) / +20.27% LUTs, +19.13% FFs / 50 MHz / +16.7% CoreMark / +24.5% BEEBS (over MEMSEC) / 125 bits per 512-bit line (about 25%). Published power or energy - NR. Our mapping - 277.06 kGE / +1.88 ns @ 50 MHz. Our power scope / A (mW) / B (mW) / change - CVA6 with RVAS. Separate MEE provisional (0.8078 mW) / 3.1573 / - / - |
| IoT relevance | Linux gateway with protected external data. Budget metadata and verify tweak generation |
| Reproducibility and verification | [Report and source context](benchmarks_1to1/servas/result.md) / [design_compiler](benchmarks_1to1/servas/design_compiler) / [vcs](benchmarks_1to1/servas/vcs) / [verilator](benchmarks_1to1/servas/verilator) / [yosys](benchmarks_1to1/servas/yosys). AXI tweaks observed. Remapping and rejection untested. |

**Trust and limits.** Enclave code, boot monitor, CPU and RVAS / Monitor authenticated at boot. Off-chip DRAM may be hostile. / Enclave bugs remain. The model excludes malicious enclaves.

**Scenario.** A hostile OS remaps a protected page. The memory engine should reject a mismatched context.

**Sharing and clearing.** Enclaves agree on a shared segment and memory color [P] / Monitor invalidates page integrity on release. No byte wipe shown [P]

## SPEAR-V

[Upstream implementation](https://github.com/davidschrammel/cva6/tree/19eaf312051db59453a0b30df04504cfab820ba3). See pp. 5-6 for tag lookup, pp. 9-10 for configurations and counts, and p. 11 for page clearing and clock frequency. [Reproduction](benchmarks_1to1/spearv/LINUX.md). The reported 1.01% LUT increase rounds to 1.02% from the raw counts.

| Attribute | Evidence or deployment judgment |
|---|---|
| Asset | Enclave page |
| Threat | Hostile OS |
| Location | PTW and TLB |
| Mechanism | Match ownership tags. Host accesses to enclave pages trapped or timed out [E] |
| Unit and marking | Page tags record ownership. Tests read back mode, control and bases [E+P] / Enclave page |
| Property | Page isolation |
| Hardware path | PTW and TLB / Page walks locate tags for cached translation checks [R+P] |
| Software action | Monitor protects page tables |
| OS, compiler or trusted runtime | Trusted monitor mediates mapping changes |
| Cost and measurement scope | Published or repository scope, area, timing, performance and metadata where available - Xilinx FPGA (repo: Genesys 2) / CVA6 / Unmodified Ariane/CVA6 (RV64) / +1.01% LUTs, +0.72% FFs / 50 MHz (paper) / 1.1% tagging on Embench, up to 1.5% memory latency / Page tag DRAM store (24b req.). Published power or energy - NR. Our mapping - 244.31 vs. 239.77 kGE (+1.89%) @ 50 MHz. Our power scope / A (mW) / B (mW) / change - Baseline / modified CVA6 / 2.6087 / 2.6524 / +1.68% |
| IoT relevance | Linux gateway with page ownership. Resolve exception timeouts |
| Reproducibility and verification | [Report and source context](benchmarks_1to1/spearv/result.md) / [design_compiler](benchmarks_1to1/spearv/design_compiler) / [vcs](benchmarks_1to1/spearv/vcs) / [verilator](benchmarks_1to1/spearv/verilator) / [yosys](benchmarks_1to1/spearv/yosys). Six traps with ASID 1 and six timeouts with ASID 0. No target transfers in either group. |

**Trust and limits.** CPU and M-mode monitor / Correct page tags and separate same-core leakage defenses / Physical attacks excluded. Multicore isolation needs additional controls.

**Scenario.** The OS maps an enclave page into an unauthorized context. Page tags should prevent access.

**Sharing and clearing.** The host sets rights for each shared region [P] / Removed pages are zeroed before reuse [P]

## Cheshire

[Upstream implementation](https://github.com/pulp-platform/cheshire/tree/6c6dd5e834347f72c7be31cd6c41021ec293c5b9). See pp. 3-5 for implementation, crossbar area and measured Neo results. [Reproduce the separate PMP experiment](benchmarks_1to1/cheshire/LINUX.md).

| Attribute | Evidence or deployment judgment |
|---|---|
| Asset | Physical range |
| Threat | Unprivileged software |
| Location | CVA6 PMP |
| Mechanism | Check access type. PMP denied 1,872 of 3,672 probes in Verilator [E+R] |
| Unit and marking | Zero or eight PMP entries configured [E+R] / Physical range |
| Property | Access isolation |
| Hardware path | CVA6 PMP / NA Per-value tracking |
| Software action | Firmware programs entries |
| OS, compiler or trusted runtime | Firmware must install and lock rules as needed |
| Cost and measurement scope | Published or repository scope, area, timing, performance and metadata where available - TSMC 65nm (Neo) / CVA6 / 0-8 accelerator port pairs / Crossbar share 3.6-10.6% / 200 MHz (325 MHz at 1.2 V) / NR / Configurable PMP (R). Published power or energy - Neo up to 300 mW, reduced pin count DRAM interface about  250 pJ/B. Provisional mapping and power (archived SRAM widths) - 2,246.32 / 2,110.85 kGE, -0.04 / 0.00 ns at 200 MHz. Our power scope / A (mW) / B (mW) / change - Zero / eight PMP entries / 48.5943 / 48.8067 / +0.44% |
| IoT relevance | Linux-capable gateway. Retest at a feasible clock and protect DMA separately |
| Reproducibility and verification | [Report and source context](benchmarks_1to1/cheshire/result.md) / [design_compiler](benchmarks_1to1/cheshire/design_compiler) / [pmp](benchmarks_1to1/cheshire/pmp) / [vcs](benchmarks_1to1/cheshire/vcs) / [verilator](benchmarks_1to1/cheshire/verilator) / [yosys](benchmarks_1to1/cheshire/yosys). PMP decisions matched. No bus or retirement trace. |

**Trust and limits.** CVA6 PMP and privileged setup code / Enable entries and configure ranges before untrusted code runs. / CPU checks leave DMA paths and bus confidentiality open.

**Scenario.** A user store targets a read-only range. PMP should deny the store and permit a read.

**Sharing and clearing.** NR Controlled DMA handoff / NR Buffer erasure on reset

## DASICS

[Upstream implementation](https://github.com/DASICS-ICT/NutShell-DASICS/tree/edea2d355a299afc0c99fbbf86b2ad9ea72a0fec). Source locator - white paper pp. 7-8 for permission lifetime, pp. 9-11 for implementation and p. 16 for the repository. Checker costs are our estimates. [Linux](benchmarks_1to1/dasics/LINUX.md)

| Attribute | Evidence or deployment judgment |
|---|---|
| Asset | Library buffer |
| Threat | Untrusted library |
| Location | NutShell range checker |
| Mechanism | Check caller and bounds. Checker denies disallowed accesses. Pipeline effects untested [E] |
| Unit and marking | Valid bits, address bounds and read/write rights [E] / Library buffer |
| Property | Read and write isolation |
| Hardware path | NutShell range checker / Program counter and address select permissions [E+R] |
| Software action | Caller limits library rights |
| OS, compiler or trusted runtime | Trusted caller programs rights. Direct checker test bypasses runtime |
| Cost and measurement scope | Published or repository scope, area, timing, performance and metadata where available - No paired whole-core cost established here. Published power or energy - NR. Our mapping - 8.89 kGE standalone checker. Our power scope / A (mW) / B (mW) / change - Permission checker / 3.7228 / - / - |
| IoT relevance | Library sandbox on an embedded processor. Check overlap, return and revocation |
| Reproducibility and verification | [Report and source context](benchmarks_1to1/dasics/result.md) / [design_compiler](benchmarks_1to1/dasics/design_compiler) / [vcs](benchmarks_1to1/dasics/vcs) / [verilator](benchmarks_1to1/dasics/verilator) / [yosys](benchmarks_1to1/dasics/yosys). Both simulators passed 1,100 checks. Verilator passed 2,496 more. Pipeline effects untested. |

**Trust and limits.** Trusted regions, setup code and boundary checkers / Classify libraries and constrain entry points and buffer ranges. / Permitted data can be misused. Only the checker was tested.

**Scenario.** A library accesses a buffer outside its bounds. The checker should deny access.

**Sharing and clearing.** Caller grants bounded access for a call [P] / Return releases boundary registers. Buffer contents may remain [P]

## CHERIoT

[Upstream implementation](https://github.com/microsoft/cheriot-ibex). Source locator - pp. 9-10, gate and power estimates and Table 3. The published 21.28% drop differs from 22.15% calculated from 2.086 and 1.624.

| Attribute | Evidence or deployment judgment |
|---|---|
| Asset | Object capability |
| Threat | Memory-unsafe application |
| Location | Ibex pipeline and revoker |
| Mechanism | Bounds and validity. Forged store and out-of-bounds load fault in Verilator [E] |
| Unit and marking | Capability tag and object bounds [E] / Object capability |
| Property | Spatial and temporal safety |
| Hardware path | Ibex pipeline and revoker / Register tag cleared in revised Verilator test [E] |
| Software action | Allocator delays reuse |
| OS, compiler or trusted runtime | Compiler derives bounds and allocator tracks revocation |
| Cost and measurement scope | Published or repository scope, area, timing, performance and metadata where available - TSMC 28nm HPC+ / Ibex / Unmodified Ibex (RV32E) / 61.42 kGE (2.28x core) / 300 MHz (330 MHz F_{max}) / CoreMark score reductions of 13.18% and 21.28% (Ibex) and 5.73% (Flute) as published. The printed scores imply 22.15% for filtered Ibex and 6.20% for both Flute variants / 1 tag bit / 32b word (3.1% of data bits), 64b cap, 1.56% heap bitmap. Published power or energy - CoreMark at 300 MHz, 1.437 to 2.73 mW (estimated). Our mapping - 45.51 kGE / -2.43 ns @ 300 MHz. Our power scope / A (mW) / B (mW) / change - CHERIoT-Ibex / 4.9808 / - / - |
| IoT relevance | Constrained node. Budget pointer width, heap quarantine and sweep time |
| Reproducibility and verification | [Report and source context](benchmarks_1to1/cheriot_ibex/result.md) / [design_compiler](benchmarks_1to1/cheriot_ibex/design_compiler) / [vcs](benchmarks_1to1/cheriot_ibex/vcs) / [verilator](benchmarks_1to1/cheriot_ibex/verilator) / [yosys](benchmarks_1to1/cheriot_ibex/yosys). No prohibited transfer. Revised Verilator test also observed faults at both instructions. |

**Trust and limits.** Capability logic, switcher, allocator, scheduler and revoker / Delegate bounded authority and revoke stale references before reuse. / A valid capability can still be misused within its bounds.

**Scenario.** A store uses a forged capability or a load exceeds bounds. No prohibited transfer should reach memory.

**Sharing and clearing.** Local capabilities support delegation scoped to a call [P] / Tag removal tested. Paper describes heap and stack zeroing [E+P]

## Donky

[Pinned implementation](https://github.com/IAIK/Donky/tree/d97ca2ab2d80437af023c92542ae0ff3657bfc12). See pp. 1683-1684 and 1686-1689. The RTL key-mismatch comparison excludes page keys 0 and 1023. Write-disable is separate.

| Attribute | Evidence or deployment judgment |
|---|---|
| Asset | Page domain |
| Threat | Untrusted domain |
| Location | MMU and key register |
| Mechanism | Match active key. Key mismatch or write-disable faults on store [E] |
| Unit and marking | Page key and loaded key slots [E+R] / Page domain |
| Property | In-process isolation |
| Hardware path | MMU and key register / MMU compares the page key with active slots [R] |
| Software action | Monitor switches keys |
| OS, compiler or trusted runtime | Monitor and DonkyLib manage keys. Bare-metal test omits Linux |
| Cost and measurement scope | Published or repository scope, area, timing, performance and metadata where available - Xilinx KC705 FPGA / CVA6 / Unmodified Ariane/CVA6 (RV64) / +1.85% LUTs, +0.94% FFs / 50 MHz / 160 cycles per library call, 2,136 cycles dcall / 64 KiB per thread plus domain stacks and static data. Published power or energy - NR. Our mapping - 215.54 kGE / +1.31 ns @ 50 MHz. Our power scope / A (mW) / B (mW) / change - CVA6 logic, SRAM excluded / 2.4464 / - / - |
| IoT relevance | MMU gateway. Account for per-thread stacks and key slots |
| Reproducibility and verification | [Report and source context](benchmarks_1to1/donky/result.md) / [design_compiler](benchmarks_1to1/donky/design_compiler) / [vcs](benchmarks_1to1/donky/vcs) / [verilator](benchmarks_1to1/donky/verilator) / [yosys](benchmarks_1to1/donky/yosys). Verilator saw cause 14 for both denials and one write for the allowed case. |

**Trust and limits.** OS, startup code, Donky Monitor and DonkyLib / Configure keys, call interfaces and system-call filters correctly. / Confused deputies, side channels and fault injection are excluded.

**Scenario.** A store lacks write access to a page keyed 0x203. Fault before the unauthorized write.

**Sharing and clearing.** Domains can hold the same key with different rights [P] / Unmap memory or release unused keys. Payload wipe unverified [P]

## Protego

[Pinned implementation](https://github.com/pulp-platform/axi-io-pmp/tree/900c65616cbe0519d636444df3493bcfa5e74ef8) and [Linux checks](benchmarks_1to1/protego/LINUX.md). Table I gives the configuration. Figures 4 and 5 show area against period and the component shares. Tests use INCR bursts only.

| Attribute | Evidence or deployment judgment |
|---|---|
| Asset | Peripheral buffer |
| Threat | Rogue bus master |
| Location | AXI filter |
| Mechanism | Check burst and region. Filter blocks boundary violations and applies rule priority [E] |
| Unit and marking | IOPMP entries specify ranges and rights [E] / Peripheral buffer |
| Property | Peripheral access isolation |
| Hardware path | AXI filter / AXI checks cover addresses and burst limits [E] |
| Software action | Configure every master |
| OS, compiler or trusted runtime | Trusted code configures region rights. CPU page tables alone are insufficient |
| Cost and measurement scope | Published or repository scope, area, timing, performance and metadata where available - GlobalFoundries 22FDX / Standalone filter / 36-42 kGE (about 37 kGE at 700 ps) / 0.5-2 GHz (700 ps ref.) / No added cycles for all-allowed traffic on the direct path without an AXI cut / 16 entries, storage cost NR. Published power or energy - NR. Our mapping - 62.04 kGE / -0.11 ns at 700 ps. Our power scope / A (mW) / B (mW) / change - AXI I/O filter / 13.8661 / - / - |
| IoT relevance | DMA endpoint with at least 4 KiB windows. Verify all routes |
| Reproducibility and verification | [Report and source context](benchmarks_1to1/protego/result.md) / [design_compiler](benchmarks_1to1/protego/design_compiler) / [vcs](benchmarks_1to1/protego/vcs) / [verilator](benchmarks_1to1/protego/verilator) / [yosys](benchmarks_1to1/protego/yosys). SLVERR with no downstream read or write in Verilator. |

**Trust and limits.** IOPMP and configuration authority / Route all relevant master requests through configured filters. / Permitted transfers remain visible. CPU accesses need separate checks.

**Scenario.** A modeled DMA request targets a forbidden page. Return an error without forwarding.

**Sharing and clearing.** A master can access selected regions [P] / NA Target memory belongs to the buffer owner

## CHERI-Crypt

[Upstream implementation](https://github.com/cap-tee/cheri-crypt/tree/b8beb12bfcac0d1da16df26b84e8e6e7cacbab73/proteus). See Fig. 4 for exit, p. 16 for the example and Table 4 on p. 19 for FPGA results. [Linux](benchmarks_1to1/cheri-crypt/LINUX.md)

| Attribute | Evidence or deployment judgment |
|---|---|
| Asset | Enclave region |
| Threat | Unauthorized enclave data access |
| Location | Capability processor |
| Mechanism | Seal and encrypt. Encrypted run completed in Verilator and zero-initialized VCS. Default VCS timed out [E] |
| Unit and marking | Encryption permission on both capabilities [E+P] / Enclave region |
| Property | Selective confidentiality |
| Hardware path | Capability processor / Invocation supplies context to both caches [R] |
| Software action | Set bounds and permission |
| OS, compiler or trusted runtime | Software sets capability permissions and invokes sealing |
| Cost and measurement scope | Published or repository scope, area, timing, performance and metadata where available - 7,790 to 25,512 LUTs. 63 to 57 MHz. 626 additional cycles over 17 in the published example. Published power or energy - FPGA dynamic power, 143 to 257 mW. Our mapping - 142.07 to 393.97 kGE adapted builds. Our power scope / A (mW) / B (mW) / change - CHERI-Proteus / encrypted variant / 3.7051 / 9.2329 / +149.19% |
| IoT relevance | Capability platform with room for encryption logic. Resolve startup dependence |
| Reproducibility and verification | [Report and source context](benchmarks_1to1/cheri-crypt/result.md) / [design_compiler](benchmarks_1to1/cheri-crypt/design_compiler) / [vcs](benchmarks_1to1/cheri-crypt/vcs) / [verilator](benchmarks_1to1/cheri-crypt/verilator) / [yosys](benchmarks_1to1/cheri-crypt/yosys). Encrypted execution depended on initialization. Disclosure untested. |

**Trust and limits.** Capability core, encryption engine and key state / Protect keys and bind encryption permissions to capabilities. / Full replay excluded. Default VCS encrypted run timed out.

**Scenario.** An observer reads off-chip enclave data. Protected contents should remain confidential.

**Sharing and clearing.** NR Cross-enclave delegation of encrypted data / Exit flushes caches and clears the active key and registers [P]

## D-RI5CY

[Pinned implementation](https://github.com/sld-columbia/riscv-dift/tree/9c5e037716713c77beb9b4bbc3cac693bfa55c71) and [Linux checks](benchmarks_1to1/d_ri5cy/LINUX.md). The generic cell count is provisional due to a jump-target tag loop. Source locator - p. 4, FPGA and data storage overheads.

| Attribute | Evidence or deployment judgment |
|---|---|
| Asset | Register or byte |
| Threat | Untrusted input |
| Location | RI5CY tag logic |
| Mechanism | Track and check tags. Trap with target write accepted [E] |
| Unit and marking | Special stores initialize byte tags [P] / Register or byte |
| Property | Information-flow monitoring |
| Hardware path | RI5CY tag logic / Arithmetic propagates a supplied taint tag [E] |
| Software action | Set sources and policies |
| OS, compiler or trusted runtime | Privileged policy registers govern propagation and checks |
| Cost and measurement scope | Published or repository scope, area, timing, performance and metadata where available - Xilinx ZedBoard (Zynq-7000) / Unmodified RI5CY / PULPino / <= 0.82% LUT increase / NR / Parallel tag processing / +12.5% data memory (1b/byte). Published power or energy - NR. Our mapping - 34.05 vs. 33.00 kGE (+3.18%) @ 50 MHz. Our power scope / A (mW) / B (mW) / change - DIFT off / on (core) / 0.539444 / 0.566274 / +4.97% |
| IoT relevance | Small in-order processor. Verify write suppression before deployment |
| Reproducibility and verification | [Report and source context](benchmarks_1to1/d_ri5cy/result.md) / [design_compiler](benchmarks_1to1/d_ri5cy/design_compiler) / [vcs](benchmarks_1to1/d_ri5cy/vcs) / [verilator](benchmarks_1to1/d_ri5cy/verilator) / [yosys](benchmarks_1to1/d_ri5cy/yosys). 15/15 traps, 0/15 writes suppressed. |

**Trust and limits.** Tag storage, propagation and policy checks / Mark untrusted inputs and enable checks on sensitive uses. / Untagged inputs or unchecked uses can escape detection.

**Scenario.** A tainted pointer drives a forbidden store. Trap and suppress the store.

**Sharing and clearing.** NR Authorized cross-domain transfer / NR End-of-use tag and data cleanup

## CellIFT

[Upstream implementation](https://github.com/comsec-group/cellift-yosys/tree/b38af3a24cc2c57451fe353dce6af4aaa1383afd). See pp. 1-3 for speed and element counts and Section 7.4 for FPGA frequency. [Reproduce the Ibex experiment](benchmarks_1to1/cellift/LINUX.md).

| Attribute | Evidence or deployment judgment |
|---|---|
| Asset | Signal bit |
| Threat | Unintended signal dependency |
| Location | Instrumented RTL |
| Mechanism | Observe dependencies. NA Runtime access control |
| Unit and marking | RTL instrumentation adds shadow signals [R+P] / Signal bit |
| Property | Design-time flow analysis |
| Hardware path | Instrumented RTL / Tests follow carry and address dependencies [E] |
| Software action | Choose labels and stimuli |
| OS, compiler or trusted runtime | Hardware instrumentation pass, no application instrumentation required for the logic tests |
| Cost and measurement scope | Published or repository scope, area, timing, performance and metadata where available - Ibex, CVA6, Rocket, BOOM, PULPissimo / Gate-level tracking (speed) / NR for matched ASIC area / Up to +39% FPGA frequency / 21x-61x faster sim / 1-bit shadow per state bit. Published power or energy - NR. Our mapping - 54.38 vs. 17.06 kGE (3.19x) / 0.00 ns @ 100 MHz. Our power scope / A (mW) / B (mW) / change - Plain / instrumented Ibex / 61.8216 / 64.3506 / +4.09% |
| IoT relevance | Pre-silicon review of sensor paths. Check for overtaint |
| Reproducibility and verification | [Report and source context](benchmarks_1to1/cellift/result.md) / [design_compiler](benchmarks_1to1/cellift/design_compiler) / [vcs](benchmarks_1to1/cellift/vcs) / [verilator](benchmarks_1to1/cellift/verilator) / [yosys](benchmarks_1to1/cellift/yosys). 87 exact masks and 10 with extra bits. No blocking policy tested. |

**Trust and limits.** Instrumentation pass, RTL model and analysis environment / Select sources and exercise paths with representative inputs. / Observed dependencies cover exercised behavior only.

**Scenario.** A marked input influences an address. Analysis should expose the dependency.

**Sharing and clearing.** NA Granting access to a recipient / AND with zero removes an output dependency only [E]

## HDFI

[Upstream implementation](https://github.com/sslab-gatech/hdfi/tree/b917c9e245ad1121549b300d9cb548d926a9cdeb). See pp. 4-5 and 8 for storage and exceptions and Table V on p. 12 for execution times. [Linux reproduction](benchmarks_1to1/hdfi/LINUX.md).

| Attribute | Evidence or deployment judgment |
|---|---|
| Asset | Machine word |
| Threat | Unauthorized load |
| Location | Rocket load path |
| Mechanism | Compare tag. Mismatches raised alarms but still wrote results [E] |
| Unit and marking | Tagged store sets a bit per word [P] / Machine word |
| Property | Word-level data isolation goal |
| Hardware path | Rocket load path / Checked load compares expected and supplied tags [E] |
| Software action | Select checked operations |
| OS, compiler or trusted runtime | Compiler or assembly must select checked operations |
| Cost and measurement scope | Published or repository scope, area, timing, performance and metadata where available - 1.56% tag storage. Runtime change -0.11% to +1.87% on seven workloads (reduced inputs for gzip and bzip2). Published power or energy - NR. Our mapping - 45.86 kGE core. Our power scope / A (mW) / B (mW) / change - Modified Rocket core / 0.9604 / - / - |
| IoT relevance | Selective checks on a Rocket platform. Tested core allows writeback |
| Reproducibility and verification | [Report and source context](benchmarks_1to1/hdfi/result.md) / [design_compiler](benchmarks_1to1/hdfi/design_compiler) / [vcs](benchmarks_1to1/hdfi/vcs) / [verilator](benchmarks_1to1/hdfi/verilator) / [yosys](benchmarks_1to1/hdfi/yosys). Verilator extension: 186/186 flagged, all committed. |

**Trust and limits.** Processor, tags and instrumented code / Place checked loads and tagged stores on sensitive paths. / Hardware flaws excluded. Mismatched loads still wrote back in our tests.

**Scenario.** A checked load receives the wrong tag. Raise an exception and prevent writeback.

**Sharing and clearing.** NR Explicit grants between principals / Ordinary store resets the tag without guaranteeing data erasure [P]

## RVDFI

[Upstream implementation](https://github.com/flwave/RVDFI/blob/e09324d074b288428a4d150b937f7d0b73d7d08e/rocket-chip/src/main/scala/tile/LazyRoCC.scala#L211-L254). Source locator - Section 2.3 for trust, Section 5.3 and Fig. 11 for pruning, Table 2 column 9 for the full configuration and p. 12 for aligned storage. [Linux](benchmarks_1to1/rvdfi/LINUX.md)

| Attribute | Evidence or deployment judgment |
|---|---|
| Asset | Writer of a value |
| Threat | Unexpected writer |
| Location | Coprocessor and buffer |
| Mechanism | Check writer set. Coprocessor checks the writer. Test covers pruning only [P] |
| Unit and marking | Instrumentation assigns operation IDs and permitted definitions [P] / Writer of a value |
| Property | Data-flow integrity goal |
| Hardware path | Coprocessor and buffer / Buffer compares load IDs and addresses [E] |
| Software action | Compiler identifies stores |
| OS, compiler or trusted runtime | Compiler computes writer sets and instruments accesses |
| Cost and measurement scope | Published or repository scope, area, timing, performance and metadata where available - 17.8% mean performance overhead with 24 KiB dedicated caches. The minimum was 3.9% on 456.hmmer. Complete DFI storage overhead was 50% at four-byte alignment and 25% at eight-byte alignment. Published power or energy - NR. Our mapping - 34.702 kGE pruning buffer. Our power scope / A (mW) / B (mW) / change - Load pruning buffer / 1.9743 / - / - |
| IoT relevance | Evaluate cache cost and pruning correctness before use |
| Reproducibility and verification | [Report and source context](benchmarks_1to1/rvdfi/result.md) / [design_compiler](benchmarks_1to1/rvdfi/design_compiler) / [vcs](benchmarks_1to1/rvdfi/vcs) / [verilator](benchmarks_1to1/rvdfi/verilator) / [yosys](benchmarks_1to1/rvdfi/yosys). Two extended invalidation checks failed. Writer authorization untested. |

**Trust and limits.** Compiler analysis, CPU and DFI coprocessor / Assign instruction IDs and supply correct permitted definitions. / Hardware and cache attacks excluded. Only a load buffer was tested.

**Scenario.** A load consumes an unapproved definition. Reject the writer under the DFI policy.

**Sharing and clearing.** NA Delegation between principals / Reset cleared tested entries. Store invalidation retained the newest entry [E]

## Raft

[Upstream implementation](https://github.com/Compass-All/Raft/blob/41b367f6b096e98bfcdcaab19b1f4c43b23c29ff/rocket-chip/varanus/Komodo.scala#L309-L312). Source locator - Section 4 for assumptions, p. 7 for 64-bit metadata, Figure 6 and Table 6 for system results, p. 13 for implicit flows. [Linux](benchmarks_1to1/raft/LINUX.md)

| Attribute | Evidence or deployment judgment |
|---|---|
| Asset | Register or memory tag |
| Threat | Tainted value reaching sink |
| Location | Hardware monitor |
| Mechanism | Check taint at sinks. Monitor checks policy sinks. Extracted logic omits them [P] |
| Unit and marking | Custom instruction marks input in shadow state [R+P] / Register or memory tag |
| Property | Runtime flow tracking |
| Hardware path | Hardware monitor / Shadow taint bit follows copy and OR operations [E] |
| Software action | Compiler inserts events |
| OS, compiler or trusted runtime | Compiler inserts instructions for the monitor |
| Cost and measurement scope | Published or repository scope, area, timing, performance and metadata where available - 0.13% mean SPEC CINT 2006 runtime overhead. Whole FPGA LUTs +34.07%, slice registers +93.17%. Published power or energy - Whole FPGA system, 3.46 to 3.54 W. Our mapping - 0.344 kGE wrapped update logic. Our power scope / A (mW) / B (mW) / change - Register update and wrapper / 0.015343 / - / - |
| IoT relevance | Evaluate full monitor and sink policy. Extracted logic is insufficient |
| Reproducibility and verification | [Report and source context](benchmarks_1to1/raft/result.md) / [design_compiler](benchmarks_1to1/raft/design_compiler) / [vcs](benchmarks_1to1/raft/vcs) / [verilator](benchmarks_1to1/raft/verilator) / [yosys](benchmarks_1to1/raft/yosys). 256 original and 258,109 extended updates passed. Sink checks untested. |

**Trust and limits.** Compiler, instruction interface, coprocessor and shadow state / Deliver accurate events and configure sources and sinks. / Physical attacks, debug port access and side channels excluded. Only register tags tested.

**Scenario.** Tainted input reaches a restricted sink. The monitor should report the policy violation.

**Sharing and clearing.** NR Tag handoff across compartments / Reset cleared wrapper taint bits only [E]

## JARVIS

[Upstream implementation](https://github.com/hardware-fab/JARVIS/tree/76f90293958ad85afbd7c261ed45bcc99e8add7e). [Table I](https://arxiv.org/pdf/2407.17432#page=9) reports post-route counts for the RV32IM system in Section V-B. [Linux walkthrough](benchmarks_1to1/jarvis/LINUX.md). The netlist and Yosys counts refer to other stages.

| Attribute | Evidence or deployment judgment |
|---|---|
| Asset | Workload trace |
| Threat | Physical observer |
| Location | FPGA clock logic |
| Mechanism | Evaluate leakage. Clock variation and scheduled chaff target leakage. Idle checks cannot measure it [P] |
| Unit and marking | NA Data sensitivity labels / Workload trace |
| Property | Leakage evaluation |
| Hardware path | FPGA clock logic / NA Value propagation |
| Software action | Schedule workload and chaff |
| OS, compiler or trusted runtime | Workload scheduling and acquisition needed for an actual trace |
| Cost and measurement scope | Published or repository scope, area, timing, performance and metadata where available - Artix-7 (CW305) / Whole SoC / P: 10,667 LUTs, 7,563 FFs / CPU 100 MHz, other logic 50 MHz (targets) / NR / 66 RAM blocks, 4 digital signal processing blocks (P). Published power or energy - NR. Our mapping - 48.92 kGE (macros excluded) / +4.07 ns @ 50 MHz. Our power scope / A (mW) / B (mW) / change - FPGA fabric, conflicting totals / NR / - / - |
| IoT relevance | FPGA laboratory evaluation only. No field resistance inferred |
| Reproducibility and verification | [Report and source context](benchmarks_1to1/jarvis/result.md) / [design_compiler](benchmarks_1to1/jarvis/design_compiler) / [vcs](benchmarks_1to1/jarvis/vcs) / [verilator](benchmarks_1to1/jarvis/verilator) / [yosys](benchmarks_1to1/jarvis/yosys). Reset and idle only. No leakage traces. |

**Trust and limits.** FPGA platform, workload and acquisition setup / Activate countermeasures and collect representative traces. / Idle tests cannot establish resistance to key recovery.

**Scenario.** An observer correlates power traces with secret data. Evaluate leakage under countermeasures.

**Sharing and clearing.** NR Key handoff / NR Key and temporary storage wipe

## OpenTitan

[Pinned implementation](https://github.com/lowRISC/opentitan/tree/269ce1b32e36d617ccc62d9e7a71494f6f8fb52b) and [Linux checks](benchmarks_1to1/opentitan/LINUX.md). Historical ASIC revision unconfirmed. Source locator - pp. 2, 21, 25 and 27, accelerator speed, target frequency and secure element area.

| Attribute | Evidence or deployment judgment |
|---|---|
| Asset | Derived key |
| Threat | Software seeking key material |
| Location | Key manager |
| Mechanism | Select destination. Hardware-only output avoids a software key copy [R] |
| Unit and marking | Slot policy controls generation and export [R] / Derived key |
| Property | Restricted delivery |
| Hardware path | Key manager / Validity and destination signals govern delivery [E+R] |
| Software action | Request hardware delivery |
| OS, compiler or trusted runtime | Driver selects hardware destination. Initialization and lifecycle control matter |
| Cost and measurement scope | Published or repository scope, area, timing, performance and metadata where available - GlobalFoundries (GF) 22FDX / extended Earl Grey / Baseline Earl Grey datapath / 1.7 mm^2 (secure element) / 500 MHz target / L1 speedups up to 2.7x SHA-256/HMAC and 1.6x AES / Ibex read path uses 7 check bits per 32 data bits and reports errors without using the corrected data output. Published power or energy - NR. Our mapping - 84.35 vs. 20.08 kGE (4.20x) / 0.00 ns @ 500 MHz. Our power scope / A (mW) / B (mW) / change - Baseline / hardened Ibex / 310.2911 / 322.6686 / +3.99% |
| IoT relevance | Device key service. Check consumer copies |
| Reproducibility and verification | [Report and source context](benchmarks_1to1/opentitan/result.md) / [design_compiler](benchmarks_1to1/opentitan/design_compiler) / [dpe](benchmarks_1to1/opentitan/dpe) / [vcs](benchmarks_1to1/opentitan/vcs) / [verilator](benchmarks_1to1/opentitan/verilator) / [yosys](benchmarks_1to1/opentitan/yosys). Controller output validity matched all nine checkpoints. |

**Trust and limits.** Key manager, lifecycle logic, entropy source and recipient / Provision roots, select the intended engine and clear slots explicitly. / A recipient can misuse a key. Controller tests stop at the output ports.

**Scenario.** A request lacks hardware selection or targets another slot. No new key should be delivered to an unselected slot.

**Sharing and clearing.** The controller routes shares to selected slots [E+R] / Controller selective clear and wipe tested [E+R]

## Caliptra

[Upstream implementation](https://github.com/chipsalliance/caliptra-rtl/tree/39751d4d724f86aab9af0b4862348659121c920d). See [read gating](https://github.com/chipsalliance/caliptra-rtl/blob/39751d4d724f86aab9af0b4862348659121c920d/src/keyvault/rtl/kv.sv#L304-L315) and [reserved index 7](https://github.com/chipsalliance/caliptra-rtl/blob/39751d4d724f86aab9af0b4862348659121c920d/src/integration/rtl/caliptra_top.sv#L1338-L1339). The measured SHA wrapper is separate from the Key Vault.

| Attribute | Evidence or deployment judgment |
|---|---|
| Asset | Key slot |
| Threat | Unauthorized key client |
| Location | Key Vault |
| Mechanism | Check recipient mask. Use locks and destination bits gate reads [E+R] |
| Unit and marking | Entry records permitted destinations [E+R] / Key slot |
| Property | Restricted use |
| Hardware path | Key Vault / Read request selects an entry and client [E+R] |
| Software action | Set permissions and locks |
| OS, compiler or trusted runtime | Firmware controls destinations and locks |
| Cost and measurement scope | Published or repository scope, area, timing, performance and metadata where available - Caliptra RTL (R) / NA / NR / NR / NR / Key slots (R). Published power or energy - NR. Our mapping - 18.86 vs. 9.82 kGE (+92.16%) / 0.00 ns @ 200 MHz. Our power scope / A (mW) / B (mW) / change - SHA core / bus controller including core / 1.1907 / 1.4220 / +19.43% |
| IoT relevance | Embedded key service. Check lock state before clearing |
| Reproducibility and verification | [Report and source context](benchmarks_1to1/caliptra/result.md) / [design_compiler](benchmarks_1to1/caliptra/design_compiler) / [keyvault](benchmarks_1to1/caliptra/keyvault) / [vcs](benchmarks_1to1/caliptra/vcs) / [verilator](benchmarks_1to1/caliptra/verilator) / [yosys](benchmarks_1to1/caliptra/yosys). Only the selected read port returned data for each mask. |

**Trust and limits.** Key Vault, boot firmware and hardware clients / Set destinations and locks before exposing a slot. / Vault tests cover one slot and omit physical attacks.

**Scenario.** A client reads a slot outside its destination mask. Return zero and signal an error.

**Sharing and clearing.** Authorized hardware client receives the selected value [E+R] / SHA digest and slot 3 clearing tested [E+R]

## FTR-SE

[Upstream implementation](https://github.com/mashahedurrahman/Security-Engine/tree/18fe8b261c6591db9b5fd179e0d46d8594ec98ae). See the policy paper on p. 415 for the identity use case. Our response checks use the separate digital RTL.

| Attribute | Evidence or deployment judgment |
|---|---|
| Asset | Device response |
| Threat | Impersonation attempt |
| Location | Identity engine |
| Mechanism | Enroll and decode. NR Response confidentiality |
| Unit and marking | Challenge seed and operation select the response, not secrecy [R] / Device response |
| Property | Identity support only |
| Hardware path | Identity engine / Enrollment low 64 bits matched. Decode timing and low bits differed [E] |
| Software action | Manage helper data |
| OS, compiler or trusted runtime | Host provides seed and helper inputs. Digital test bypasses physical source |
| Cost and measurement scope | Published or repository scope, area, timing, performance and metadata where available - FTR-SE RTL (R) / NA / NR / NR / NR / PUF response (R). Published power or energy - NR. Our mapping - 3.82 core, 3.48 provisional wrapper kGE / separate maps @ 100 MHz. Our power scope / A (mW) / B (mW) / change - PUF core, provisional wrapper 0.6265 mW / 0.1447 / - / - |
| IoT relevance | Supporting identity component. Require physical characterization |
| Reproducibility and verification | [Report and source context](benchmarks_1to1/ftr_se/result.md) / [design_compiler](benchmarks_1to1/ftr_se/design_compiler) / [vcs](benchmarks_1to1/ftr_se/vcs) / [verilator](benchmarks_1to1/ftr_se/verilator) / [yosys](benchmarks_1to1/ftr_se/yosys). In Verilator, all 256 response-word reads succeeded across eight ARPROT settings. SoC access controls remain untested. |

**Trust and limits.** PUF, enrollment and reconstruction logic, readout controls / Protect enrollment and obtain stable device responses. / RTL cannot verify physical uniqueness, unclonability or environmental stability.

**Scenario.** An unauthorized reader requests an identity response. A deployment requiring secrecy needs a readout policy.

**Sharing and clearing.** All eight AXI read protection settings returned the response [E] / NR Response erasure on reset

## Archived measurements

The following values come from the tracked reports. Area uses 310.8 square micrometers per kGE. Power is the grouped total in each report, including conflicting and provisional reports for traceability. For D-RI5CY the paper uses the more precise sum of dynamic and leakage terms instead. Timing is the minimum printed path slack, not post-route timing. Different build boundaries prevent cross-design ranking.

### servas reports

- [area_hier.rpt](benchmarks_1to1/servas/design_compiler/area_hier.rpt) 277.0563 kGE
- [memsec_area_hier.rpt](benchmarks_1to1/servas/design_compiler/memsec_area_hier.rpt) 89.0663 kGE (provisional)
- [memsec_power.rpt](benchmarks_1to1/servas/design_compiler/memsec_power.rpt) 0.8078 mW (provisional)
- [memsec_timing.rpt](benchmarks_1to1/servas/design_compiler/memsec_timing.rpt) 6.94 ns (provisional)
- [power.rpt](benchmarks_1to1/servas/design_compiler/power.rpt) 3.1573 mW
- [timing.rpt](benchmarks_1to1/servas/design_compiler/timing.rpt) 1.88 ns

### spearv reports

- [area_hier_baseline.rpt](benchmarks_1to1/spearv/design_compiler/area_hier_baseline.rpt) 239.7733 kGE
- [area_hier_spearv.rpt](benchmarks_1to1/spearv/design_compiler/area_hier_spearv.rpt) 244.3081 kGE
- [power_baseline.rpt](benchmarks_1to1/spearv/design_compiler/power_baseline.rpt) 2.6087 mW
- [power_spearv.rpt](benchmarks_1to1/spearv/design_compiler/power_spearv.rpt) 2.6524 mW
- [timing_baseline.rpt](benchmarks_1to1/spearv/design_compiler/timing_baseline.rpt) 1.75 ns
- [timing_spearv.rpt](benchmarks_1to1/spearv/design_compiler/timing_spearv.rpt) 2.37 ns

### cheshire reports

- [area_base_hier.rpt](benchmarks_1to1/cheshire/design_compiler/area_base_hier.rpt) 2110.8473 kGE
- [area_pmp_hier.rpt](benchmarks_1to1/cheshire/design_compiler/area_pmp_hier.rpt) 2246.3207 kGE
- [power_base.rpt](benchmarks_1to1/cheshire/design_compiler/power_base.rpt) 48.5943 mW
- [power_pmp.rpt](benchmarks_1to1/cheshire/design_compiler/power_pmp.rpt) 48.8067 mW
- [timing_base.rpt](benchmarks_1to1/cheshire/design_compiler/timing_base.rpt) 0.00 ns
- [timing_pmp.rpt](benchmarks_1to1/cheshire/design_compiler/timing_pmp.rpt) -0.04 ns

### dasics reports

- [area_hier.rpt](benchmarks_1to1/dasics/design_compiler/area_hier.rpt) 8.8929 kGE
- [power.rpt](benchmarks_1to1/dasics/design_compiler/power.rpt) 3.7228 mW
- [timing.rpt](benchmarks_1to1/dasics/design_compiler/timing.rpt) 16.57 ns

### cheriot_ibex reports

- [area_hier.rpt](benchmarks_1to1/cheriot_ibex/design_compiler/area_hier.rpt) 45.5131 kGE
- [power.rpt](benchmarks_1to1/cheriot_ibex/design_compiler/power.rpt) 4.9808 mW
- [timing.rpt](benchmarks_1to1/cheriot_ibex/design_compiler/timing.rpt) -2.43 ns

### donky reports

- [area_hier.rpt](benchmarks_1to1/donky/design_compiler/area_hier.rpt) 215.5369 kGE
- [power.rpt](benchmarks_1to1/donky/design_compiler/power.rpt) 2.4464 mW
- [timing.rpt](benchmarks_1to1/donky/design_compiler/timing.rpt) 1.31 ns

### protego reports

- [area_hier.rpt](benchmarks_1to1/protego/design_compiler/area_hier.rpt) 62.0446 kGE
- [power.rpt](benchmarks_1to1/protego/design_compiler/power.rpt) 13.8661 mW
- [timing.rpt](benchmarks_1to1/protego/design_compiler/timing.rpt) -0.11 ns

### cheri-crypt reports

- [base/area_hier.rpt](benchmarks_1to1/cheri-crypt/design_compiler/base/area_hier.rpt) 142.0686 kGE
- [base/power.rpt](benchmarks_1to1/cheri-crypt/design_compiler/base/power.rpt) 3.7051 mW
- [base/timing.rpt](benchmarks_1to1/cheri-crypt/design_compiler/base/timing.rpt) 0.00 ns
- [protected/area_hier.rpt](benchmarks_1to1/cheri-crypt/design_compiler/protected/area_hier.rpt) 393.9709 kGE
- [protected/power.rpt](benchmarks_1to1/cheri-crypt/design_compiler/protected/power.rpt) 9.2329 mW
- [protected/timing.rpt](benchmarks_1to1/cheri-crypt/design_compiler/protected/timing.rpt) 0.00 ns

### d_ri5cy reports

- [area_hier.rpt](benchmarks_1to1/d_ri5cy/design_compiler/area_hier.rpt) 34.0539 kGE
- [baseline_area_hier.rpt](benchmarks_1to1/d_ri5cy/design_compiler/baseline_area_hier.rpt) 33.0044 kGE
- [baseline_power.rpt](benchmarks_1to1/d_ri5cy/design_compiler/baseline_power.rpt) 0.5394 mW
- [baseline_timing.rpt](benchmarks_1to1/d_ri5cy/design_compiler/baseline_timing.rpt) 1.17 ns
- [power.rpt](benchmarks_1to1/d_ri5cy/design_compiler/power.rpt) 0.5663 mW
- [timing.rpt](benchmarks_1to1/d_ri5cy/design_compiler/timing.rpt) 0.75 ns

### cellift reports

- [baseline_area.rpt](benchmarks_1to1/cellift/design_compiler/baseline_area.rpt) 17.0601 kGE
- [baseline_power.rpt](benchmarks_1to1/cellift/design_compiler/baseline_power.rpt) 61.8216 mW
- [baseline_timing.rpt](benchmarks_1to1/cellift/design_compiler/baseline_timing.rpt) 0.00 ns
- [cellift_area.rpt](benchmarks_1to1/cellift/design_compiler/cellift_area.rpt) 54.3846 kGE
- [cellift_power.rpt](benchmarks_1to1/cellift/design_compiler/cellift_power.rpt) 64.3506 mW
- [cellift_timing.rpt](benchmarks_1to1/cellift/design_compiler/cellift_timing.rpt) 0.00 ns

### hdfi reports

- [area_hier.rpt](benchmarks_1to1/hdfi/design_compiler/area_hier.rpt) 45.8620 kGE
- [power.rpt](benchmarks_1to1/hdfi/design_compiler/power.rpt) 0.9604 mW
- [timing.rpt](benchmarks_1to1/hdfi/design_compiler/timing.rpt) 9.14 ns

### rvdfi reports

- [area_hier.rpt](benchmarks_1to1/rvdfi/design_compiler/area_hier.rpt) 34.7021 kGE
- [power.rpt](benchmarks_1to1/rvdfi/design_compiler/power.rpt) 1.9743 mW
- [timing.rpt](benchmarks_1to1/rvdfi/design_compiler/timing.rpt) 6.19 ns

### raft reports

- [area_hier.rpt](benchmarks_1to1/raft/design_compiler/area_hier.rpt) 0.3437 kGE
- [power.rpt](benchmarks_1to1/raft/design_compiler/power.rpt) 1.5343e-02 mW
- [timing.rpt](benchmarks_1to1/raft/design_compiler/timing.rpt) 7.09 ns

### jarvis reports

- [jarvis_area.rpt](benchmarks_1to1/jarvis/design_compiler/jarvis_area.rpt) 48.9180 kGE
- [jarvis_power.rpt](benchmarks_1to1/jarvis/design_compiler/jarvis_power.rpt) 36.3759 mW (conflict with dynamic power, excluded)
- [jarvis_timing.rpt](benchmarks_1to1/jarvis/design_compiler/jarvis_timing.rpt) 4.07 ns

### opentitan reports

- [baseline_area.rpt](benchmarks_1to1/opentitan/design_compiler/baseline_area.rpt) 20.0846 kGE
- [baseline_power.rpt](benchmarks_1to1/opentitan/design_compiler/baseline_power.rpt) 310.2911 mW
- [baseline_timing.rpt](benchmarks_1to1/opentitan/design_compiler/baseline_timing.rpt) 0.00 ns
- [opentitan_area.rpt](benchmarks_1to1/opentitan/design_compiler/opentitan_area.rpt) 84.3463 kGE
- [opentitan_power.rpt](benchmarks_1to1/opentitan/design_compiler/opentitan_power.rpt) 322.6686 mW
- [opentitan_timing.rpt](benchmarks_1to1/opentitan/design_compiler/opentitan_timing.rpt) 0.00 ns

### caliptra reports

- [area_core_hier.rpt](benchmarks_1to1/caliptra/design_compiler/area_core_hier.rpt) 9.8174 kGE
- [area_ctrl_hier.rpt](benchmarks_1to1/caliptra/design_compiler/area_ctrl_hier.rpt) 18.8649 kGE
- [power_core.rpt](benchmarks_1to1/caliptra/design_compiler/power_core.rpt) 1.1907 mW
- [power_ctrl.rpt](benchmarks_1to1/caliptra/design_compiler/power_ctrl.rpt) 1.4220 mW
- [timing_core.rpt](benchmarks_1to1/caliptra/design_compiler/timing_core.rpt) 0.00 ns
- [timing_ctrl.rpt](benchmarks_1to1/caliptra/design_compiler/timing_ctrl.rpt) 0.00 ns

### ftr_se reports

- [area_puf_top_hier.rpt](benchmarks_1to1/ftr_se/design_compiler/area_puf_top_hier.rpt) 3.8197 kGE
- [area_puf_wrapper_hier.rpt](benchmarks_1to1/ftr_se/design_compiler/area_puf_wrapper_hier.rpt) 3.4784 kGE (provisional)
- [power_puf_top.rpt](benchmarks_1to1/ftr_se/design_compiler/power_puf_top.rpt) 0.1447 mW
- [power_puf_wrapper.rpt](benchmarks_1to1/ftr_se/design_compiler/power_puf_wrapper.rpt) 0.6265 mW (provisional)
- [timing_puf_top.rpt](benchmarks_1to1/ftr_se/design_compiler/timing_puf_top.rpt) 1.87 ns
- [timing_puf_wrapper.rpt](benchmarks_1to1/ftr_se/design_compiler/timing_puf_wrapper.rpt) 3.27 ns (provisional)
