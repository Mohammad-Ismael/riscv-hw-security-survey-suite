# 1-to-1 Benchmark & Verification Report: TIMBER-V (`IAIK/timber-v`)

- **Paper:** *TIMBER-V: Tag-Isolated Memory Bringing Fine-grained Enclaves to RISC-V* (NDSS 2019 — `Papers/Timber-v Tag-isolated memory bringing fine-grained enclaves to risc-v.pdf`)
- **Repository:** `https://github.com/IAIK/timber-v`
- **Baseline Compared Against in Paper:** Unmodified RV32IMAFD Spike ISA simulator model (1-cycle reg/load/store, 3-cycle branch stall)

---

## 1. Authors' Experimental Setup & Published Claims

| Parameter / Metric | Paper Specification / Claim |
| :--- | :--- |
| **Implementation Artifact** | **C++ ISA simulator extension on RISC-V Spike** (`RV32IMAFD` + 2-bit per-word memory tags `N/TC/TU/TS` + `lbct`/`lwct`/`sbct`/`swct`/`ltt` checked instructions + shared MPU + `TagRoot` trust manager) |
| **Published Memory Overhead** | **6.25%** hardware memory overhead (2 tag bits per 32-bit word) |
| **Published Runtime Overhead (BEEBS + CoreMark)** | **25.2%** geomean (Model A, uncached tag checks) reduced to **2.6%** geomean (Model B, parallel tag cache); stack interleaving **+11.7%** (Model A) / **+5.9%** (Model B); heap interleaving **+13.8%** / **+13.1%** |
| **Trust Manager (`TagRoot`) TCB** | `369` lines assembly + `1,686` lines C (incl. `313` lines HMAC/SHA-256) |

---

## 2. 1-to-1 Measured Results Summary

| Tool / Flow | Target / Scope | Status | Key Measured Results |
| :--- | :--- | :--- | :--- |
| **Verilator** | `IAIK/timber-v` | **N/A (Non-RTL)** | Implemented as a **C++ RISC-V Spike ISA simulator model** (`RV32IMAFD`), not synthesizable Verilog/SystemVerilog RTL |
| **Synopsys VCS** | `IAIK/timber-v` | **N/A (Non-RTL)** | No RTL hardware description in upstream `IAIK/timber-v` |
| **Yosys** | `IAIK/timber-v` | **N/A (Non-RTL)** | Cannot synthesize C++ ISA simulator model |
| **Synopsys Design Compiler** | `IAIK/timber-v` | **N/A (Non-RTL)** | Cannot synthesize C++ ISA simulator model (no ASIC area/power published in paper) |

---

## 3. Detailed Synthesis Breakdown

- Not applicable: TIMBER-V is a C++ Spike ISA simulator prototype (`RV32IMAFD`) rather than an RTL processor core.

---

## 4. Discrepancy & Correlation Comments

1. **Non-RTL Scope:**
   - The authors explicitly evaluate TIMBER-V in the RISC-V Spike C++ simulator using analytical CPU cycle models (Model A without tag cache; Model B with tag cache) to decouple architectural tag isolation costs from a specific RTL pipeline. Consequently, RTL simulation (VCS/Verilator) and ASIC synthesis (Yosys/Design Compiler) are not applicable.

---

## 5. Exact Scripts Used

- Evaluated via primary paper (`Papers/Timber-v Tag-isolated memory bringing fine-grained enclaves to risc-v.pdf`) and upstream `IAIK/timber-v` repository inspection (Spike C++ simulator model, non-RTL).
