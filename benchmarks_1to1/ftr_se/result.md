# 1-to-1 Benchmark & Verification Report: FTR-SE (`mashahedurrahman/Security-Engine`)

- **Paper:** *Required Policies and Properties of the Security Engine of an SoC* (Mohammad, Rahman, & Farahmandi, UF FICS, IEEE iSES 2021 — `Papers/Required_Policies_and_Properties_of_the_Security_Engine_of_an_SoC.pdf`)
- **Repository:** `repositories/ftr_se/repo` (`https://github.com/mashahedurrahman/Security-Engine`, `PUF_final/`)
- **Baseline Compared Against:** Standalone `PUF_Top` core (`PUF_final/Top.v`: `PUF_Controller`, `PUF_Data_Path`, `LFSR`, `Mux_N`, `decoder_top`, `decoder_ECC`) vs. full AXI4-Lite SoC-integrated `PUF_wrapper` (`PUF_final/PUF_wrapper.v`)

---

## 1. Authors' Experimental Setup & Published Claims

| Parameter / Metric | Paper Specification / Claim |
| :--- | :--- |
| **Target Architecture (Section II–IV)** | UF FICS Security Engine (SE) Root-of-Trust HSM integrating crypto engines (AES, SHA-2, RSA, ECC), PUF/TRNG, OTPM, private APB/AHB interconnect, Secure Key Provisioning (SKP), Logic Locking (`FSM splitter`), Watermarking, and Secure Boot |
| **Security Policies Verified (Table I–II)** | 51 SoC security policies and properties (key confidentiality, debug/scan-chain lock, tamper zeroization, PUF challenge-response integrity, secure boot verification) |
| **Released Open-Source RTL (`PUF_final/`)** | Standalone `PUF_Top` (Enroll / LFSR scrambler + ECC helper-data reconstruction) and memory-mapped AXI4-Lite slave wrapper `PUF_wrapper` (`slv_reg0`–`slv_reg31`) |
| **1-to-1 Evaluation Clock & Library** | 100 MHz (`10.0 ns` period, `3.0 ns` I/O delays) on SAED 14 nm RVT (`saed14rvt_base_tt0p8v25c.db`), comparing `PUF_Top` vs. `PUF_wrapper` |

---

## 2. 1-to-1 Measured Results Summary

| Tool / Flow | Target / Scope | Status | Key Measured Results |
| :--- | :--- | :---: | :--- |
| **Verilator (`5.055`, `--binary --timing`)** | `tb_ftr_se_puf.sv` (`PUF_Top` + `PUF_wrapper`) | **PASS** | Enroll (`Op_Type=2'b00`): `PUF_Done=1` after `260` cycles (`data_out[63:0]=0x395720baf8ddec05`); ECC Decode (`Op_Type=2'b01`): `PUF_Done=1` after `286` cycles (`0x3da74ba18fae7000`), `axi_bvalid=0`, `0` errors (`10.978 s` build, `0.001 s` sim) |
| **Synopsys VCS (`T-2022.06-SP2`)** | `tb_ftr_se_puf.sv` (`PUF_Top` + `PUF_wrapper`) | **PASS** | Enroll (`Op_Type=2'b00`): `PUF_Done=1` after `260` cycles (`data_out[63:0]=0x395720baf8ddec05`); ECC Decode (`Op_Type=2'b01`): `PUF_Done=1` after `30` cycles (`0x3da74ba18fae7503`), `axi_bvalid=0`, `0` errors (`0.310 s` CPU) |
| **Yosys (`0.71+211`)** | `PUF_Top` vs. `PUF_wrapper` (`read_verilog`) | **PASS** | `PUF_Top`: `191` leaf cells (`14 $dff`, `5 $adff`, `1 $dlatch`, `55 $mux`, `0.13 s`, `14.01 MB`).<br>`PUF_wrapper`: `590` hierarchical cells (`40 $dff`, `5 $adff`, `1 $dlatch`, `320 $mux`, `0.16 s`, `15.82 MB`) = **`+399` cells (`+208.9%`)** |
| **Synopsys Design Compiler (`O-2018.06-SP5-3`)** | `PUF_Top` vs. `PUF_wrapper` (SAED 14 nm RVT, 100 MHz / `10.0 ns`) | **PASS** | `PUF_Top`: **1,187.17 $\mu\text{m}^2$** (**3.82 kGE**), `2,460` cells (`589` seq), WNS **`+1.87 ns`** (MET), `0.1447 mW`.<br>`PUF_wrapper` (AXI4-Lite logic*): **1,081.10 $\mu\text{m}^2$** (**3.48 kGE**), `2,408` cells (`468` seq), WNS **`+3.27 ns`** (MET), `0.6265 mW`.<br>**Combined:** **2,268.26 $\mu\text{m}^2$** (**7.30 kGE**) |

---

## 3. Detailed Synthesis Breakdown (Design Compiler SAED 14 nm @ 100 MHz)

| Module / Hierarchy | SAED 14 nm Area ($\mu\text{m}^2$) | SAED 14 nm kGE (`0.3108 um^2/GE`) | Comb / Seq Area ($\mu\text{m}^2$) | Mapped Cells (Comb / Seq) | WNS (`ns`) | Total Power (`mW`) / Leakage (`pW`) |
| :--- | ---: | ---: | :---: | :---: | :---: | :--- |
| **`PUF_Top`** (Core Only) | `1,187.1672` | **3.82** | `640.2036` / `546.9636` | `2,460` (`1,865` / `589`) | `+1.87` (MET) | `0.1447 mW` / `3.7144e+05 pW` |
| &nbsp;&nbsp;`├─ datapath/ECC_Decode` (`decoder_top` + `base`) | `521.1672` | `1.68` | `246.6420` / `274.5252` | — | — | — |
| &nbsp;&nbsp;`├─ datapath/scrambler` (`LFSR`) | `519.7464` | `1.67` | `265.2012` / `254.5452` | — | — | — |
| &nbsp;&nbsp;`├─ datapath/mux1` (`Mux_N_WIDTH256`) | `115.8396` | `0.37` | `115.8396` / `0.0000` | — | — | — |
| &nbsp;&nbsp;`└─ controller` (`PUF_Controller`) | `29.4372` | `0.09` | `11.5440` / `17.8932` | — | — | — |
| **`PUF_wrapper`** (AXI4-Lite Interface Only*) | `1,081.0956` | **3.48** | `645.8424` / `435.2532` | `2,408` (`1,940` / `468`) | `+3.27` (MET) | `0.6265 mW` / `3.0007e+05 pW` |
| **Combined (`PUF_Top` + `PUF_wrapper`)** | **`2,268.2628`** | **`7.30`** | `1,286.0460` / `982.2168` | `4,868` (`3,805` / `1,057`) | — | `0.7712 mW` / `6.7151e+05 pW` |

---

## 4. Discrepancy & Correlation Comments

1. **Upstream `Challenge_Seed` Port-Width Defect (`LINK-3`):**
   - `PUF_wrapper.v:87` declares `wire [0:31] Challenge_Seed` (32 bits) while `Top.v:17` declares `input wire [0:7] Challenge_Seed` (8 bits). Simulators (`VCS`, `Verilator`) silently truncate this mismatch, whereas Synopsys Design Compiler raises `Error: Width mismatch on port 'Challenge_Seed' (LINK-3)` and leaves `PUF_Top` unlinked inside `PUF_wrapper`. Consequently, the `PUF_wrapper` DC run measures the AXI4-Lite slave interface (`3.48 kGE`) cleanly in isolation while standalone `PUF_Top` measures the PUF core (`3.82 kGE`), giving **`7.30 kGE`** combined.
2. **AXI4-Lite Bus Wrapper Overhead:**
   - Wrapping `PUF_Top` (`3.82 kGE`) in the 32-bit `PUF_wrapper` AXI4-Lite slave (`3.48 kGE`) nearly doubles total silicon area (`+91.1%`) and adds `+399` Yosys RTL cells (`320` muxes vs. `55`), demonstrating that bus-interface register files dominate compact RoT primitives.
3. **Simulation Divergence on ECC Decode (`30` vs. `286` Cycles) & Yosys Frontend:**
   - Uninitialized internal PUF/ECC bits in `PUF_Top` differ between 4-state VCS (`30` cycles) and 2-state Verilator (`286` cycles) during `Op_Type=2'b01`, while both assert `PUF_Done=1` with `0` errors. Yosys uses native `read_verilog` instead of `read_slang` because `LFSR.v` contains parameterized dead `case` branches (`r_LFSR[9..32]`) when `NUM_BITS=8`.

---

## 5. Exact Scripts Used

All scripts use relative paths from `SCRIPT_DIR` (`benchmarks_1to1/ftr_se/`):
- Testbench: [`tb_ftr_se_puf.sv`](tb_ftr_se_puf.sv)
- Verilator: [`verilator/run_verilator.sh`](verilator/run_verilator.sh)
- Synopsys VCS: [`vcs/run_vcs.sh`](vcs/run_vcs.sh)
- Yosys: [`yosys/run_yosys.sh`](yosys/run_yosys.sh)
- Synopsys Design Compiler: [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh), [`design_compiler/synth_puf_top.tcl`](design_compiler/synth_puf_top.tcl), [`design_compiler/synth_puf_wrapper.tcl`](design_compiler/synth_puf_wrapper.tcl)
