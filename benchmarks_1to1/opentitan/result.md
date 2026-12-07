# 1-to-1 Benchmark & Verification Report: OpenTitan (`lowRISC/opentitan` Ibex Lockstep)

- **Paper:** *Unleashing OpenTitan's Potential: A Silicon-Ready Embedded Secure Element for Root of Trust and Cryptographic Offloading* (`Papers/Unleashing OpenTitan’s Potential a Silicon-Ready Embedded Secure Element for Root of Trust and Cryptographic Offloading.pdf`)
- **Repository:** `repositories/opentitan` (`hw/vendor/lowrisc_ibex/rtl/ibex_top.sv`, `hw/ip/prim/rtl/`)
- **Baseline Compared Against in Paper:** Unprotected Single-Core Ibex (`SecureIbex=0, MemECC=0, PMPEnable=0`)

---

## 1. Authors' Experimental Setup & Published Claims

| Parameter / Metric | Paper Specification / Claim |
| :--- | :--- |
| **Default Evaluation Parameters** | `ibex_top` with `SecureIbex=1`, `MemECC=1`, `PMPEnable=1`, `PMPNumRegions=16`, `RegFile=RegFileFF` (39/32 SECDED ECC, dual-core lockstep, dummy-instruction injection) |
| **Target Technology & Clock** | GlobalFoundries 22nm FD-SOI (OpenTitan Earl Grey RoT) @ **500 MHz** (`2.0 ns`) |
| **Published Security Scope** | Fault-injection protection via redundant lockstep core + delayed shadow execution, SECDED ECC on instruction/data buses and register file, and 16-region PMP |

---

## 2. 1-to-1 Measured Results Summary

| Tool / Flow | Target / Scope | Status | Key Measured Results |
| :--- | :--- | :--- | :--- |
| **Verilator (`5.055`)** | `ibex_top` (`SecureIbex=1, MemECC=1, PMPEnable=1, PMPNumRegions=16`) | **PASS** | `Stored Value = 0x5a, Lockstep Clean = 1, Bus Integrity Alert = 1` (`tb_opentitan.sv`) |
| **Synopsys VCS (`T-2022.06-SP2`)** | `ibex_top` (`SecureIbex=1, MemECC=1, PMPEnable=1, PMPNumRegions=16`) | **PASS** | `Stored Value = 0x5a, Lockstep Clean = 1, Bus Integrity Alert = 1` (`vcs_sim.log`) |
| **Yosys (`0.71+211` + `slang`)** | `ibex_top` (`SecureIbex=1, MemECC=1, PMPEnable=1, PMPNumRegions=16`) | **PASS** | `91,199` cells (`5,744` FFs, `1` latch, `4,938` MUXes, `0` check problems) |
| **Synopsys Design Compiler (`O-2018.06-SP5-3`)** | `ibex_top` (SAED 14 nm RVT `saed14rvt_base_tt0p8v25c.db`, 0.8 V, 25 °C, 500 MHz / `2.0 ns`) | **PASS** | **Lockstep:** **26,214.83 $\mu\text{m}^2$** (**84.35 kGE**), WNS `0.00 ns`, `322.66 mW` dyn / `9.88 uW` leak vs. **Baseline:** **6,242.28 $\mu\text{m}^2$** (**20.08 kGE**), WNS `0.00 ns`, `310.29 mW` / `2.08 uW` = **`4.20x`** |

---

## 3. Detailed Synthesis Breakdown (Design Compiler SAED 14 nm @ 500 MHz)

| Configuration | SAED 14 nm Area ($\mu\text{m}^2$) | SAED 14 nm kGE | Seq Cells | Total Cells | WNS (`ns`) | Dynamic / Leakage Power |
| :--- | ---: | ---: | ---: | ---: | ---: | :--- |
| **Baseline Single-Ibex** (`SecureIbex=0, MemECC=0, PMPEnable=0`) | 6,242.28 | 20.08 | 1,966 | 14,939 | 0.00 | `310.29 mW` / `2.08 uW` |
| **OpenTitan Lockstep Ibex** (`SecureIbex=1, MemECC=1, PMPEnable=1, PMPNumRegions=16`) | 26,214.83 | 84.35 | 5,760 | 63,995 | 0.00 | `322.66 mW` / `9.88 uW` |
| **1-to-1 Security Overhead** | **+19,972.54** | **+64.26 (`4.20x`)** | **+3,794** | **+49,056** | 0.00 | `+12.37 mW` / `+7.80 uW` |

---

## 4. Discrepancy & Correlation Comments

1. **4.20x Area Factor Explained:**
   - Enabling `SecureIbex=1, MemECC=1, PMPEnable=1, PMPNumRegions=16` adds full dual-core lockstep duplication (`ibex_lockstep` with delayed shadow core), 39/32 SECDED encoders/decoders on instruction/data buses and register file, dummy-instruction injection, and 16 PMP comparators, closing timing cleanly at **500 MHz** (`0.00 ns` WNS) in SAED 14 nm RVT at **84.35 kGE**.
2. **Tool Compatibility (SV-2012 Lowering):**
   - `dc_shell` (`O-2018.06`) does not parse all SV-2012 constructs in upstream OpenTitan `prim_*` packages directly, so `run_dc.sh` lowers both configurations cleanly via `yosys -m slang` (`read_slang` -> `hierarchy -top ibex_top; proc; opt_clean; write_verilog -noattr`) before `compile_ultra`.

---

## 5. Exact Scripts Used

### 5.1 Verilator (`verilator/run_verilator.sh`)
See [`verilator/run_verilator.sh`](verilator/run_verilator.sh) (`verilator --binary -j 4 --no-assert --timing ... --top-module tb_opentitan`).

### 5.2 Synopsys VCS (`vcs/run_vcs.sh`)
See [`vcs/run_vcs.sh`](vcs/run_vcs.sh) (`vcs -full64 -sverilog +define+SYNTHESIS +define+VERILATOR ... -top tb_opentitan`).

### 5.3 Yosys (`yosys/run_yosys.sh`)
See [`yosys/run_yosys.sh`](yosys/run_yosys.sh) (`yosys -m slang` with `-G SecureIbex=1 -G MemECC=1 -G PMPEnable=1 -G PMPNumRegions=16`, `synth -top ibex_top`, `stat`).

### 5.4 Synopsys Design Compiler (`design_compiler/run_dc.sh`)
See [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh) (constraints `clk_i` at `2.0 ns` / `500 MHz`, `compile_ultra` on both `opentitan_lockstep_dc.v` and `opentitan_baseline_dc.v`).
