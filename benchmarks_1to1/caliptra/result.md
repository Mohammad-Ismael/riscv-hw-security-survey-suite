# 1-to-1 Benchmark & Verification Report: Caliptra (`chipsalliance/caliptra-rtl`)

- **Paper / Spec:** CHIPS Alliance Caliptra Hardware Root of Trust (RoT) Specification (`sha256_ctrl` AHB-Lite Cryptographic Accelerator Subsystem)
- **Repository:** `https://github.com/chipsalliance/caliptra-rtl.git` (evaluated under `src/sha256/`)
- **Baseline Compared Against:** Standalone SecWorks SHA-256/224 cryptographic engine (`sha256_core`) vs. full Caliptra AHB-Lite RoT subsystem (`sha256_ctrl`, integrating `sha256_core`, `sha256_w_mem`, `sha256_k_constants`, `sha256_reg` PeakRDL register file, `ahb_slv_sif` AHB-Lite slave, hardware `ZEROIZE` scrub, and error/notification interrupts)

---

## 1. Authors' Experimental Setup & Published Claims

| Metric / Parameter | Authors' Reported Setup & Claims |
|---|---|
| **Target Design** | Caliptra Root-of-Trust (`caliptra-rtl`) AHB-Lite SHA-256 accelerator (`sha256_ctrl`) built around the SecWorks `sha256_core` |
| **Bus & Security Features** | 32-bit AMBA AHB-Lite slave interface (`ahb_slv_sif`), PeakRDL CSR bank (`sha256_reg`: `NAME`, `VERSION`, `CTRL`, `STATUS`, `BLOCK[0..15]`, `DIGEST[0..7]`), hardware `ZEROIZE` scrub on `CTRL[3]` / `debugUnlock_or_scan_mode_switch`, and `error_intr` / `notif_intr` aggregation |
| **Functional Behavior** | 64-round SHA-256/224 compression (`66` cycles per 512-bit block) with software-visible `READY`/`VALID` status polling |
| **1-to-1 Parity Scope** | Both `sha256_core` (raw engine) and `sha256_ctrl` (full AHB-Lite RoT subsystem) compiled from upstream `sha256_ctrl.vf` (`caliptra_prim_generic` primitives) and evaluated at 200 MHz (`5.0 ns`) |

---

## 2. 1-to-1 Measured Results Summary

| Tool | Target / Flow | Key Measured Result |
|---|---|---|
| **Synopsys VCS** (`T-2022.06-SP2`) | `tb_caliptra_sha256.sv` (NIST FIPS 180-4 `"abc"` + `ZEROIZE`) | **PASS** — `sha256_core` produces `0xba7816bf...f20015ad` in `66` cycles; `zeroize` clears digest to `0`; `sha256_ctrl` AHB-Lite reads `SHA256_NAME0=0x61327368`, computes matching digest (`23` status polls), and `ZEROIZE` (`CTRL=0x8`) clears `DIGEST0=0x0` (`0` errors, `0.320 s` sim). |
| **Verilator** (`5.055 --binary --timing`) | `tb_caliptra_sha256.sv` (`120` modules) | **PASS** — Bit-exact match with VCS (`66` cycles, `23` AHB polls, `0` errors; `11.082 s` build, `0.001 s` sim). |
| **Yosys** (`0.71+211` + `slang`) | `sha256_core` vs. `sha256_ctrl` | `sha256_core`: `1,224` RTL cells (`36 $aldff`, `1,102 $mux`, `20 $add`, `11 $xor`, `0.27 s`, `38.57 MB`).<br>`sha256_ctrl`: `2,317` RTL cells (`128 $aldff`, `1,548 $mux`, `31 $add`, `11 $xor`, `0.49 s`, `57.06 MB`) = **`+1,093` cells (`+89.30%`)**. |
| **Synopsys Design Compiler** (`O-2018.06-SP5-3`, SAED 14 nm RVT, 200 MHz / `5.0 ns`) | `sha256_core` vs. `sha256_ctrl` (`slang`-elaborated Verilog) | `sha256_core`: **9.82 kGE** (`3,051.26 um^2`, `1,039` seq, WNS `0.00 ns` MET, `1.1907 mW`).<br>`sha256_ctrl`: **18.86 kGE** (`5,863.20 um^2`, `2,541` seq, WNS `+0.01 ns` MET, `1.4220 mW`).<br>**Overhead:** **`+9.05 kGE` (`+92.16%`)**, `+1,502` seq cells (`+144.56%`), `+0.2313 mW` (`+19.43%`). |

*(1 GE in SAED 14 nm RVT = `SAEDRVT14_ND2_1` = `0.3108 um^2`.)*

---

## 3. Detailed Synthesis Breakdown (Design Compiler SAED 14 nm RVT, `5.0 ns`)

| Metric | `sha256_core` (Baseline) | `sha256_ctrl` (RoT Subsystem) | Absolute Delta | Relative Overhead |
|---|---|---|---|---|
| **Total Cell Area (`um^2`)** | `3,051.256805` | `5,863.197655` | `+2,811.940850` | **`+92.16%`** |
| **Gate Equivalents (`kGE`)** | `9.82` | `18.86` | `+9.05` | **`+92.16%`** |
| **Combinational Area (`um^2`)** | `1,944.098366` | `3,152.444361` | `+1,208.345995` | `+62.15%` |
| **Sequential Area (`um^2`)** | `1,107.158439` | `2,710.753294` | `+1,603.594855` | `+144.84%` |
| **Total Leaf Cells** | `6,967` | `12,815` | `+5,848` | `+83.94%` |
| **Combinational Cells** | `5,928` | `10,274` | `+4,346` | `+73.31%` |
| **Sequential Cells (FFs)** | `1,039` | `2,541` | `+1,502` | **`+144.56%`** |
| **Worst Negative Slack (`ns`)** | `0.00` (MET) | `+0.01` (MET) | `+0.01` | Timing met at `200 MHz` |
| **Total Power (`mW`)** | `1.1907` | `1.4220` | `+0.2313` | `+19.43%` |
| **Leakage Power (`pW`)** | `8.4875e+05` | `1.4696e+06` | `+6.2085e+05` | `+73.15%` |

---

## 4. Discrepancy & Correlation Comments

1. **Direct Core vs. RoT Subsystem Cost:** Wrapping the bare `sha256_core` (`9.82 kGE`, `1,039` FFs) in Caliptra's AHB-Lite RoT controller (`sha256_ctrl`: `18.86 kGE`, `2,541` FFs) nearly doubles area (`+92.16%`) and increases flip-flop count by `+144.56%`. This overhead comes directly from the PeakRDL CSR bank (`16 x 32`-bit `BLOCK` + `8 x 32`-bit `DIGEST` + interrupt/counter registers), AHB-Lite slave adapter (`ahb_slv_sif`), and hardware `ZEROIZE` / scan-mode scrubbing muxes.
2. **Presto `O-2018.06` Frontend Adaptation:** `caliptra_prim_util_pkg.sv` uses SV2012 non-constant `$clog2` expressions unsupported by Design Compiler `O-2018.06-SP5-3` Presto (`VER-720`). Elaborating `sha256_core` and `sha256_ctrl` via `yosys -m slang` to clean Verilog before `dc_shell` preserves the exact RTL behavior while targeting `saed14rvt_base_tt0p8v25c.db`.
3. **Timing Parity:** Both `sha256_core` (`0.00 ns` slack) and `sha256_ctrl` (`+0.01 ns` slack) close timing cleanly at `200 MHz` (`5.0 ns`) with `1.5 ns` I/O delays on SAED 14 nm RVT.

---

## 5. Exact Scripts Used

All scripts use relative paths from `SCRIPT_DIR` (`benchmarks_1to1/caliptra/`):
- Testbench: `benchmarks_1to1/caliptra/tb_caliptra_sha256.sv`
- Synopsys VCS: `benchmarks_1to1/caliptra/vcs/run_vcs.sh`
- Verilator: `benchmarks_1to1/caliptra/verilator/run_verilator.sh`
- Yosys + slang: `benchmarks_1to1/caliptra/yosys/run_yosys.sh`
- Synopsys Design Compiler: `benchmarks_1to1/caliptra/design_compiler/run_dc.sh`, `synth_core.tcl`, `synth_ctrl.tcl`
