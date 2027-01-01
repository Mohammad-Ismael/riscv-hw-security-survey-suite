# Caliptra (CHIPS Alliance Hardware RoT) — SHA comparison and Key Vault tests

**Repository:** [Caliptra RTL at revision `39751d4`](https://github.com/chipsalliance/caliptra-rtl/tree/39751d4d724f86aab9af0b4862348659121c920d) (`chipsalliance/caliptra-rtl`, `src/sha256/`)
**Architecture:** Caliptra AHB-Lite Cryptographic Accelerator Subsystem (`sha256_ctrl`: `sha256_core` + `sha256_w_mem` + `sha256_k_constants` + PeakRDL `sha256_reg` + `ahb_slv_sif` + hardware `ZEROIZE` scrub + `error_intr`/`notif_intr`) vs. Standalone `sha256_core`

---

[Linux instructions](LINUX.md) / [New observations](linux-observations.txt) / [Checker](verify.py)

The source is the [hardware specification](https://github.com/chipsalliance/caliptra-rtl/blob/39751d4d724f86aab9af0b4862348659121c920d/docs/CaliptraHardwareSpecification.md) and pinned RTL. The measured counts and timings are survey results. The SHA bench now declares a 1 ns time unit and verifies a 5 ns clock. Earlier cycle counts alone did not establish this period.

## 1. Upstream RTL scope

| Attribute | Caliptra hardware specification and RTL |
|---|---|
| **Target Design** | Caliptra `sha256_ctrl` AHB-Lite RoT accelerator built around SecWorks `sha256_core` |
| **Bus & Security Features** | 32-bit AMBA AHB-Lite slave (`ahb_slv_sif`), PeakRDL CSR bank (`NAME`, `VERSION`, `CTRL`, `STATUS`, `BLOCK[0..15]`, `DIGEST[0..7]`), hardware `ZEROIZE` scrub (`CTRL[3]` / `debugUnlock_or_scan_mode_switch`), `error_intr` / `notif_intr` |
| **Functional Behavior** | 64-round SHA-256/224 compression with `READY`/`VALID` status polling |
| **Published Verification** | Directed SystemVerilog tests in `src/sha256/tb/` (`NIST FIPS 180-4` vectors + `ZEROIZE` clearing) |

---

## 2. Our directed SHA workload

Our testbench targets both the raw `sha256_core` engine and the full AHB-Lite `sha256_ctrl` RoT wrapper:

| Test ID | Test / Mechanism Name | Upstream Provenance | Scope & Expected Behavior |
|---|---|---|---|
| **T1** | `sha256_core` NIST FIPS 180-4 `"abc"` Vector | [`chipsalliance/caliptra-rtl/src/sha256/rtl/sha256_core.v`](https://github.com/chipsalliance/caliptra-rtl/blob/39751d4d724f86aab9af0b4862348659121c920d/src/sha256/rtl/sha256_core.v) | Compressing padded `"abc"` block (`0x61626380...0018`) produces `0xba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad` in `66` cycles. |
| **T2** | `sha256_core` Hardware `zeroize` Scrub | [`chipsalliance/caliptra-rtl/src/sha256/rtl/sha256_core.v`](https://github.com/chipsalliance/caliptra-rtl/blob/39751d4d724f86aab9af0b4862348659121c920d/src/sha256/rtl/sha256_core.v) | Asserting `zeroize` clears the 256-bit `digest` register to `0x0` and returns `ready = 1`. |
| **T3** | `sha256_ctrl` AHB-Lite `NAME0` + NIST `"abc"` + `ZEROIZE` | [`chipsalliance/caliptra-rtl/src/sha256/rtl/sha256_ctrl.sv`](https://github.com/chipsalliance/caliptra-rtl/blob/39751d4d724f86aab9af0b4862348659121c920d/src/sha256/rtl/sha256_ctrl.sv) | AHB-Lite reads `SHA256_NAME0 = 0x61327368`, writes `BLOCK[0..15]`, triggers `CTRL = 0x5`, polls `STATUS` (`23` polls) for matching NIST digest, and clears the digest (original check sampled only DIGEST0) via `CTRL = 0x8` (`ZEROIZE`). |

---

## 3. Our Experimental Setup

| Attribute | Our Simulation & Synthesis Setup (`BZU_Account`) |
|---|---|
| **HDL Simulators** | **Our Synopsys VCS** `T-2022.06-SP2` (`-full64 -sverilog`) and **Our Verilator** `5.055 devel` (`--binary --timing`) |
| **Testbench** | Shared SystemVerilog testbench [`tb_caliptra_sha256.sv`](tb_caliptra_sha256.sv) compiled from upstream `sha256_ctrl.vf` (`caliptra_prim_generic`) |
| **RTL Synthesis & Timing** | **Yosys** `0.71+211` (`read_slang`) and **Synopsys Design Compiler** `O-2018.06-SP5-3` (`compile_ultra`) |
| **Target Technology / PDK** | **SAED 14 nm RVT** (`saed14rvt_base_tt0p8v25c.db`, `0.8 V`, `25 C`, `ND2_1` = `0.3108 um^2`) @ **200 MHz** (`5.0 ns` period, `1.5 ns` I/O delay) |
| **Baseline Reference** | Standalone SecWorks `sha256_core` synthesized under identical SAED 14 nm RVT @ 200 MHz constraints vs. full `sha256_ctrl` |

---

## 4. Archived SHA checks (VCS and Verilator)

Both archived simulators ran an earlier version of [`tb_caliptra_sha256.sv`](tb_caliptra_sha256.sv) (`1.1525 us` VCS sim time, `120` modules in Verilator):

| Test ID | Benchmark / Scenario | Test expectation | Observed Result (**Our Synopsys VCS**) | Observed Result (**Our Verilator**) | Verdict | Simulator agreement |
|---|---|---|---|---|---|---|
| **T1** | [`sha256_core` NIST `"abc"` Vector](tb_caliptra_sha256.sv) | Digest `0xba7816bf...f20015ad` after `66` cycles | `digest_valid=1` after `66` cycles, exact digest (`0` errors; `0.340 s` CPU, `1,152,500 ps`) | `digest_valid=1` after `66` cycles, exact digest (`0` errors; `11.220 s` bld, `0.001 s` sim) | **PASS** | **Yes (100% match).** Cycle-exact (`66` cycles) NIST FIPS 180-4 digest across both simulators. |
| **T2** | [`sha256_core` Hardware `zeroize`](tb_caliptra_sha256.sv) | `digest = 0x0`, `ready = 1` | `Post-zeroize digest=0x0`, `ready=1` (`0` errors) | `Post-zeroize digest=0x0`, `ready=1` (`0` errors) | **PASS** | **Yes (100% match).** Digest zero at the sampled output. |
| **T3** | [`sha256_ctrl` AHB-Lite + `ZEROIZE`](tb_caliptra_sha256.sv) | `NAME0=0x61327368`, matching digest (`23` polls), post-`ZEROIZE` `DIGEST0=0` | `SHA256_NAME0=0x61327368`, exact digest (`polls=23`), `DIGEST0=0x0` | `SHA256_NAME0=0x61327368`, exact digest (`polls=23`), `DIGEST0=0x0` | **PASS** | **Yes (100% match).** Poll-exact (`23` polls) AHB-Lite CSR + `ZEROIZE` parity. |

---

### Extended verification (Verilator 5.055 only)

Use Caliptra RTL revision `39751d4d724f86aab9af0b4862348659121c920d` in `repositories/caliptra/repo`. Run these commands from this benchmark directory with Verilator on PATH. The archived simulator comparison above predates these additions.

- `bash verilator/run_verilator.sh` checks 66 cycles and 23 polls for this harness, AHB responses, cleared core digest with ready high and valid low, and all eight controller words after ZEROIZE. [SHA transcript](sha.txt)
- `bash keyvault/run_verilator.sh` checks slot 3 under nine one-hot masks across nine read indices and 16 words (144 allowed and 1,152 denied responses). Direct RTL inspection confirms that an unlocked clear resets data and destinations. After refill the update window temporarily denies reads. The use lock blocks reads, writes and clearing. Only this slot was tested. The [top level](https://github.com/chipsalliance/caliptra-rtl/blob/39751d4d724f86aab9af0b4862348659121c920d/src/integration/rtl/caliptra_top.sv#L1338-L1339) ties off reserved index 7. The bench drives it directly at the module boundary. The counts include this index. [Vault transcript](vault.txt)
- [Original Key Vault evidence](keyvault/archive/) includes the historical scripts, file list and matching simulator observations extracted from result.log and ver.log. The extended runner remaps the original checkout path.

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

### 5.1 Yosys Generic RTL Synthesis (`sha256_core` vs. `sha256_ctrl`)
- **`sha256_core`:** `1,224` RTL cells (`36 $aldff`, `1,102 $mux`, `20 $add`, `11 $xor`, `0.27 s`)
- **`sha256_ctrl`:** `2,317` RTL cells (`128 $aldff`, `1,548 $mux`, `31 $add`, `11 $xor`, `0.49 s`) $\rightarrow$ **`+1,093` cells (`+89.30%`)**

### 5.2 ASIC synthesis (`Design Compiler O-2018.06-SP5-3`, SAED 14 nm RVT @ 200 MHz / 5.0 ns)

| Metric | `sha256_core` (Baseline) | `sha256_ctrl` (RoT Subsystem) | Absolute Delta | Relative Overhead |
|---|---:|---:|---:|---:|
| **Total Cell Area (um^2)** | `3,051.26` | `5,863.20` | `+2,811.94` | **`+92.16%`** |
| **Gate Equivalents (`Area / ND2_1`, `0.3108 um^2`)** | **`9.82 kGE`** | **`18.86 kGE`** | **`+9.05 kGE`** | **`+92.16%`** |
| **Combinational / Sequential Area (um^2)** | `1,944.10` / `1,107.16` | `3,152.44` / `2,710.75` | `+1,208.35` / `+1,603.59` | `+62.15%` / `+144.84%` |
| **Total / Sequential Leaf Cells** | `6,967` / `1,039` | `12,815` / `2,541` | `+5,848` / `+1,502` | `+83.94%` / **`+144.56%`** |
| **Worst Negative Slack (WNS @ 200 MHz)** | `0.00 ns` (MET) | `0.00 ns` (MET) | `0.00 ns` | Timing met at `200 MHz` |
| **Total Power (`mW`)** | `1.1907 mW` | `1.4220 mW` | `+0.2313 mW` | `+19.43%` |

The controller includes the SHA core. The area and power differences measure the additional wrapper logic under a common constraint. Neither quantifies Key Vault cost. The [controller timing report](design_compiler/timing_ctrl.rpt) gives a minimum slack of 0.00 ns across five paths. Power is a synthesis estimate.

---

## 6. Issues We Faced

1. **Presto `O-2018.06` Frontend Adaptation:** `caliptra_prim_util_pkg.sv` contains SV-2012 non-constant `$clog2` expressions unsupported by Design Compiler `O-2018.06-SP5-3` Presto (`VER-720`). `run_dc.sh` lowers both `sha256_core` and `sha256_ctrl` via `yosys -m slang` to clean Verilog before `compile_ultra`. Equivalence was not independently verified.

---

## 7. Exact Scripts Used

- **Shared SystemVerilog Testbench:** [`tb_caliptra_sha256.sv`](tb_caliptra_sha256.sv)
- **Synopsys VCS:** [`vcs/run_vcs.sh`](vcs/run_vcs.sh) (`vcs -full64 -sverilog -top tb_caliptra_sha256`)
- **Verilator (`5.055 devel`):** [`verilator/run_verilator.sh`](verilator/run_verilator.sh) (`verilator --binary --timing --top-module tb_caliptra_sha256`)
- **Yosys + `slang`:** [`yosys/run_yosys.sh`](yosys/run_yosys.sh)
- **Design Compiler (`O-2018.06-SP5-3`):** [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh), [`design_compiler/synth_core.tcl`](design_compiler/synth_core.tcl), & [`design_compiler/synth_ctrl.tcl`](design_compiler/synth_ctrl.tcl)
