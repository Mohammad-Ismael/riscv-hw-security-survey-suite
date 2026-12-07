# FTR-SE (IEEE iSES '21) — 1-to-1 Author-Parity & ASIC Evaluation

**Repository:** [`repositories/ftr_se/repo`](../../repositories/ftr_se/repo) (`mashahedurrahman/Security-Engine`, `PUF_final/`)
**Architecture:** UF FICS Security Engine PUF/ECC Core (`PUF_Top`: `PUF_Controller`, `PUF_Datapath`, `LFSR`, `Mux_N`, `DECODER_256`, `Decoder_ECC`) & AXI4-Lite Slave Wrapper (`PUF_wrapper`: `slv_reg0`–`slv_reg31`)

---

## 1. Authors' Experimental Setup & Published Claims

| Attribute | Authors' Setup (FTR-SE, IEEE iSES '21 — Mohammad, Rahman, & Farahmandi) |
|---|---|
| **Target Architecture** | UF FICS Security Engine (SE) Root-of-Trust HSM integrating crypto engines (AES, SHA-2, RSA, ECC), PUF/TRNG, OTPM, private APB/AHB interconnect, Secure Key Provisioning, Logic Locking, and Secure Boot |
| **Security Policies Verified** | 51 SoC security policies and properties (key confidentiality, debug/scan-chain lock, tamper zeroization, PUF challenge-response integrity, secure boot verification) |
| **Released Open-Source RTL** | `PUF_final/` containing standalone `PUF_Top` (Enroll/LFSR scrambler + ECC helper-data reconstruction) and AXI4-Lite slave wrapper `PUF_wrapper` |

---

## 2. Authors' Simulation & Benchmark Workload

The open-source `mashahedurrahman/Security-Engine` repository (`PUF_final/`) exposes `PUF_Top` and `PUF_wrapper` across two operational modes plus full-HSM security property assertions:

| Test ID | Test / Mechanism Name | Upstream Provenance | Scope & Expected Behavior |
|---|---|---|---|
| **T1** | `PUF_Top` Enroll / LFSR Scrambler (`Op_Type = 2'b00`) | [`PUF_final/Top.v`](https://github.com/mashahedurrahman/Security-Engine/blob/main/PUF_final/Top.v), [`PUF_final/LFSR.v`](https://github.com/mashahedurrahman/Security-Engine/blob/main/PUF_final/LFSR.v) | Asserting `PUF_Go` with `Challenge_Seed = 8'hA5` runs LFSR scrambler enrollment and asserts `PUF_Done = 1` with non-X 256-bit `data_out`. |
| **T2** | `PUF_Top` ECC Reconstruction (`Op_Type = 2'b01`) & `PUF_wrapper` | [`PUF_final/Decoder_ECC.v`](https://github.com/mashahedurrahman/Security-Engine/blob/main/PUF_final/Decoder_ECC.v), [`PUF_final/PUF_wrapper.v`](https://github.com/mashahedurrahman/Security-Engine/blob/main/PUF_final/PUF_wrapper.v) | Runs ECC helper-data decoding (`Op_Type = 2'b01`) until `PUF_Done = 1` while verifying quiescent AXI4-Lite slave (`S_AXI_BVALID = 0`). |
| **T3** | Full HSM 51-Policy Verification (AES/SHA/RSA/OTPM) | Paper Table I–II (closed-source HSM IP) | Remaining HSM cryptographic cores and formal security policies are described in the paper but not released in `mashahedurrahman/Security-Engine`. |

---

## 3. Our Experimental Setup

| Attribute | Our Simulation & Synthesis Setup (`BZU_Account`) |
|---|---|
| **HDL Simulators** | **Our Synopsys VCS** `T-2022.06-SP2` (`-full64 -sverilog`) and **Our Verilator** `5.055 devel` (`--binary --timing`) |
| **Testbench** | Our identical SystemVerilog testbench [`tb_ftr_se_puf.sv`](tb_ftr_se_puf.sv) instantiating `PUF_Top` and `PUF_wrapper` at `100 MHz` (`10.0 ns`) |
| **RTL Synthesis & Timing** | **Yosys** `0.71+211` (`read_verilog`) and **Synopsys Design Compiler** `O-2018.06-SP5-3` (`compile_ultra`) |
| **Target Technology / PDK** | **SAED 14 nm RVT** (`saed14rvt_base_tt0p8v25c.db`, `0.8 V`, `25 C`, `ND2_1` = `0.3108 um^2`) @ **100 MHz** (`10.0 ns`, `3.0 ns` I/O delay) |
| **Baseline Reference** | Standalone `PUF_Top` core vs. AXI4-Lite `PUF_wrapper` under identical SAED 14 nm RVT @ 100 MHz constraints |

---

## 4. Detailed Simulation Breakdown (VCS & Verilator vs. Authors)

Both **Our Synopsys VCS** and **Our Verilator** executed [`tb_ftr_se_puf.sv`](tb_ftr_se_puf.sv) (`3.045 us` VCS / `6 us` Verilator sim time):

| Test ID | Benchmark / Scenario | Expected Author Behavior | Observed Result (**Our Synopsys VCS**) | Observed Result (**Our Verilator**) | Verdict | 100% Match (Authors vs. Our VCS/Verilator)? / Issues |
|---|---|---|---|---|---|---|
| **T1** | [`PUF_Top` Enroll (`Op_Type=2'b00`, `Seed=0xA5`)](tb_ftr_se_puf.sv#L87-L107) | `PUF_Done=1`, deterministic 256-bit `data_out` | `PUF_Done=1` after `260` cycles, `data_out[63:0]=0x395720baf8ddec05` (`0.330 s` CPU, `3,045,000 ps`) | `PUF_Done=1` after `260` cycles, `data_out[63:0]=0x395720baf8ddec05` (`11.737 s` bld, `0.001 s` sim) | **PASS** | **Yes (100% match).** Bit-exact (`260` cycles, `0x395720baf8ddec05`) across both simulators. |
| **T2** | [`PUF_Top` ECC Decode (`Op_Type=2'b01`) & `PUF_wrapper`](tb_ftr_se_puf.sv#L112-L132) | `PUF_Done=1`, `S_AXI_BVALID=0` | `PUF_Done=1` after `30` cycles, `data_out[63:0]=0x3da74ba18fae7503`, `axi_bvalid=0` | `PUF_Done=1` after `286` cycles, `data_out[63:0]=0x3da74ba18fae7000`, `axi_bvalid=0` | **PASS** | **Partial (4-state vs. 2-state divergence).** Both pass (`PUF_Done=1`, `0` errors), but uninitialized internal PUF/ECC bits cause VCS (4-state, `30` cyc) and Verilator (2-state, `286` cyc) to diverge in cycle count and lower 12 bits. |
| **T3** | Full HSM 51-Policy Verification (AES/SHA/RSA/OTPM) | Full SoC HSM formal/sim policies | **N/A** (Closed-source IP) | **N/A** (Closed-source IP) | **N/A** | **No (Upstream availability gap).** Upstream `PUF_final/` releases only `PUF_Top` and `PUF_wrapper`; remaining HSM blocks are not open-sourced. |

---

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

### 5.1 Yosys Generic RTL Synthesis (`PUF_Top` vs. `PUF_wrapper`)
- **`PUF_Top`:** `191` leaf cells (`14 $dff`, `5 $adff`, `1 $dlatch`, `55 $mux`, `0.13 s`)
- **`PUF_wrapper`:** `590` hierarchical cells (`40 $dff`, `5 $adff`, `1 $dlatch`, `320 $mux`, `0.16 s`) $\rightarrow$ **`+399` cells (`+208.9%`)**

### 5.2 ASIC Physical Synthesis (`Design Compiler O-2018.06-SP5-3`, SAED 14 nm RVT @ 100 MHz / 10.0 ns)

| Module / Hierarchy | SAED 14 nm Area (um^2) | SAED 14 nm kGE (`Area / ND2_1`) | Comb / Seq Area (um^2) | Mapped Cells (Comb / Seq) | WNS (`ns`) | Total Power (`mW`) / Leakage (`pW`) |
|---|---:|---:| :---: | :---: | :---: |---|
| **`PUF_Top`** (Core Only) | `1,187.17` | **3.82 kGE** | `640.20` / `546.96` | `2,460` (`1,865` / `589`) | `+1.87 ns` (MET) | `0.1447 mW` / `3.7144e+05 pW` |
| &nbsp;&nbsp;`datapath/ECC_Decode` (`decoder_top`) | `521.17` | `1.68 kGE` | `246.64` / `274.53` | — | — | — |
| &nbsp;&nbsp;`datapath/scrambler` (`LFSR`) | `519.75` | `1.67 kGE` | `265.20` / `254.55` | — | — | — |
| &nbsp;&nbsp;`datapath/mux1` + `controller` | `145.28` | `0.47 kGE` | `127.38` / `17.89` | — | — | — |
| **`PUF_wrapper`** (AXI4-Lite Interface Only*) | `1,081.10` | **3.48 kGE** | `645.84` / `435.25` | `2,408` (`1,940` / `468`) | `+3.27 ns` (MET) | `0.6265 mW` / `3.0007e+05 pW` |
| **Combined (`PUF_Top` + `PUF_wrapper`)** | **`2,268.26`** | **`7.30 kGE`** | `1,286.05` / `982.22` | `4,868` (`3,805` / `1,057`) | — | `0.7712 mW` / `6.7151e+05 pW` |

> **Synthesis Fairness Assessment:** Both `PUF_Top` and `PUF_wrapper` are synthesized directly from upstream `PUF_final/` RTL at **100 MHz** (`10.0 ns`) on **SAED 14 nm RVT**. **The One Non-Identical Factor:** Upstream `PUF_wrapper.v:87` has a `32`-bit vs. `8`-bit `Challenge_Seed` width mismatch (`LINK-3`) that leaves `PUF_Top` unlinked inside `PUF_wrapper` in Design Compiler, so `PUF_Top` (`3.82 kGE`) and `PUF_wrapper` (`3.48 kGE`) are reported both separately and combined (`7.30 kGE`).

---

## 6. Issues We Faced

1. **Upstream `Challenge_Seed` Port-Width Defect (`LINK-3`):** `PUF_wrapper.v:87` declares `wire [0:31] Challenge_Seed` (32 bits) while `Top.v:17` declares `input wire [0:7] Challenge_Seed` (8 bits). VCS/Verilator silently truncate this, whereas Design Compiler raises `Error: Width mismatch on port 'Challenge_Seed' (LINK-3)` and leaves `PUF_Top` unlinked inside `PUF_wrapper`.
2. **4-State vs. 2-State Divergence in `Op_Type=2'b01` (`T2`):** Uninitialized internal PUF/ECC bits produce `PUF_Done=1` in `30` cycles (`0x3da74ba18fae7503`) in 4-state VCS vs. `286` cycles (`0x3da74ba18fae7000`) in 2-state Verilator.
3. **Yosys `read_verilog` vs. `read_slang`:** `LFSR.v` contains parameterized dead `case` branches (`r_LFSR[9..32]`) when `NUM_BITS=8`, requiring `read_verilog` in Yosys and triggering `[SIOB]` warnings in VCS.

---

## 7. Exact Scripts Used

- **Shared SystemVerilog Testbench:** [`tb_ftr_se_puf.sv`](tb_ftr_se_puf.sv)
- **Synopsys VCS:** [`vcs/run_vcs.sh`](vcs/run_vcs.sh) (`vcs -full64 -sverilog -top tb_ftr_se_puf`)
- **Verilator (`5.055 devel`):** [`verilator/run_verilator.sh`](verilator/run_verilator.sh) (`verilator --binary --timing --top-module tb_ftr_se_puf`)
- **Yosys:** [`yosys/run_yosys.sh`](yosys/run_yosys.sh) (`read_verilog`)
- **Design Compiler (`O-2018.06-SP5-3`):** [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh), [`design_compiler/synth_puf_top.tcl`](design_compiler/synth_puf_top.tcl), & [`design_compiler/synth_puf_wrapper.tcl`](design_compiler/synth_puf_wrapper.tcl)
