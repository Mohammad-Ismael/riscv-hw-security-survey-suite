# OpenTitan (`ibex_top` Dual-Core Lockstep + MemECC + PMP) — 1-to-1 Hardware Benchmark Results

**Paper:** *Unleashing OpenTitan’s Potential: A Silicon-Ready Embedded Secure Element for Root of Trust and Cryptographic Offloading* (`Papers/Unleashing OpenTitan’s Potential a Silicon-Ready Embedded Secure Element for Root of Trust and Cryptographic Offloading.pdf`)
**Repository:** `https://github.com/lowRISC/opentitan` (`hw/vendor/lowrisc_ibex/rtl/ibex_top.sv` + `hw/ip/prim/rtl/`)

---

## 1. 1-to-1 Evaluation Methodology
To match the paper's silicon evaluation (OpenTitan Earl Grey RoT operating at **500 MHz** / **2.0 ns** clock period in GF 22nm FD-SOI), we evaluate OpenTitan's security-hardened **`ibex_top`** (`SecureIbex=1, MemECC=1, PMPEnable=1, PMPNumRegions=16, RegFile=RegFileFF`) against an unprotected baseline **`ibex_top`** (`SecureIbex=0, MemECC=0, PMPEnable=0`) under identical constraints in **SAED 14 nm RVT** (`saed14rvt_base_tt0p8v25c.db`, `SAEDRVT14_ND2_1 = 0.3108 um^2`).

---

## 2. Functional Verification (Verilator v5.055 & Synopsys VCS T-2022.06-SP2)
- **Testbench:** `vcs/tb_opentitan.sv`
  1. **[TEST 1]** Boots `ibex_top` (`SecureIbex=1, MemECC=1, PMPEnable=1, PMPNumRegions=16`) with 39-bit SECDED-encoded instructions/data (`prim_secded_inv_39_32_enc`) and executes `sw 0x5A` to `0x00010000` while verifying `alert_major_internal_o == 0` (lockstep in sync).
  2. **[TEST 2]** Injects a 1-bit SECDED ECC fault on `lw 0x00010004` and verifies `alert_major_bus_o == 1`.

| Simulator | Command | Observed Output | Verdict |
|---|---|---|---|
| **Synopsys VCS** (`T-2022.06-SP2`) | `bash vcs/run_vcs.sh` | `Stored Value = 0x5a, Lockstep Clean = 1, Bus Integrity Alert = 1` | **PASS** |
| **Verilator** (`5.055 --binary --timing`) | `bash verilator/run_verilator.sh` | `Stored Value = 0x5a, Lockstep Clean = 1, Bus Integrity Alert = 1` | **PASS** |

---

## 3. Yosys (`0.71+211` + `slang`) Gate-Level Statistics
- **Script:** `yosys/run_yosys.sh` (`read_slang --ignore-assertions -G SecureIbex=1 -G MemECC=1 -G PMPEnable=1 -G PMPNumRegions=16`, `synth -top ibex_top`)
- **Total Cells:** `91,199` (`5,744` flip-flops, `1` latch, `4,938` MUXes, `0` check problems).

---

## 4. Synopsys Design Compiler (`O-2018.06-SP5-3`, SAED 14 nm RVT @ 500 MHz / 2.0 ns)

| Configuration | Total Cell Area (`um^2`) | Gate Equiv (`kGE`) | Seq Cells | Total Cells | WNS (`ns`) | Dynamic / Leakage Power |
|---|---|---|---|---|---|---|
| **Baseline Single-Ibex** (`SecureIbex=0, MemECC=0, PMPEnable=0`) | `6,242.28` | `20.08 kGE` | `1,966` | `14,939` | `0.00` (MET) | `310.29 mW` / `2.08 uW` |
| **OpenTitan Lockstep Ibex** (`SecureIbex=1, MemECC=1, PMPEnable=1, PMPNumRegions=16`) | `26,214.83` | `84.35 kGE` | `5,760` | `63,995` | `0.00` (MET) | `322.66 mW` / `9.88 uW` |
| **1-to-1 Security Overhead** | **`+19,972.54 um^2`** | **`+64.26 kGE` (`4.20x`)** | **`+3,794`** | **`+49,056`** | `0.00` | `+12.37 mW` / `+7.80 uW` |

> **Key Takeaway:** Dual-core lockstep duplication (`ibex_lockstep`), 39/32 SECDED bus/regfile ECC, dummy-instruction injection, and 16-region PMP close timing cleanly at **500 MHz** in SAED 14 nm RVT at **84.35 kGE** (`4.20x` single-core Ibex).
