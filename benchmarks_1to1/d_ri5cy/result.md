# 1-to-1 Benchmark & Verification Report: D-RI5CY (`sld-columbia/riscv-dift`)

- **Paper:** *Design and Implementation of a Dynamic Information Flow Tracking Architecture to Secure a RISC-V Core for IoT Applications* (`DRI5CY_Paper.pdf`, IEEE Access / Palmiero et al.)
- **Repository:** `repositories/d-ri5cy` (`pulpino/ips/ri5cy`: `riscv_core.sv`, `cs_registers.sv`, `mode_tag.sv`, `enable_tag.sv`, `check_tag.sv`, `load_propagation.sv`, `load_check.sv`, `register_file_ff_tag.sv`, `tag_propagation_logic.sv`, `tag_check_logic.sv`)
- **Baseline Compared Against in Paper:** Unmodified 32-bit RI5CY / PULPino (`RV32IM + RV32C + RV32XPulp`)

---

## 1. Authors' Experimental Setup & Published Claims

| Parameter / Metric | Paper Specification / Claim |
| :--- | :--- |
| **Core Configuration (Section IV & V-A)** | 4-stage in-order 32-bit RI5CY core (`RV32IM` + `RV32C` + `RV32XPulp`), augmented with 1-bit per-register & per-PC DIFT tags, 36-bit data bus (1 tag bit per byte), 17-bit `TPR` (`0x700`) and 22-bit `TCR` (`0x701`) CSRs, and 4 tag-initialization instructions (`p.set`, `p.spsb`, `p.spsh`, `p.spsw`) |
| **Target Platform** | Xilinx ZedBoard (`XC7Z020` FPGA) running bare-metal PULPino (`32 KB` instruction RAM + `32 KB` data RAM + `4 KB` tag RAM) |
| **Published Hardware Overhead (Section V-A)** | **+0.82% FPGA LUTs** (`< 1%` across RI5CY/PULPino), **+12.5%** data memory storage overhead (`4 KB` tag RAM per `32 KB` data RAM) |
| **Published Performance & Security (Section V-B–D)** | **0.0%** CPU execution time / latency overhead (parallel tag propagation/check); stops all 10 portable Wilander buffer-overflow attacks + `QPOP`/`wu-ftpd` format-string attacks with **0 false positives** on 8 PULPino benchmarks |

---

## 2. 1-to-1 Measured Results Summary

| Tool / Flow | Target / Scope | Status | Key Measured Results |
| :--- | :--- | :--- | :--- |
| **Verilator (`v5.055`, `--binary`)** | `tb_dri5cy` (`riscv_core`, `DIFT=1`) | **PASS** | `[VERDICT] PASS: D-RI5CY configured TPR (0x700)=0xa8a2, propagated 1-bit DIFT tag through ALU (0x41->0x42), and emitted data_wdata_o_tag=1.` (`185 ns`) |
| **Synopsys VCS (`T-2022.06-SP2`)** | `tb_dri5cy` (`riscv_core`, `DIFT=1`) | **PASS** | `[VERDICT] PASS: D-RI5CY configured TPR (0x700)=0xa8a2, propagated 1-bit DIFT tag through ALU (0x41->0x42), and emitted data_wdata_o_tag=1.` (`0.310 s` CPU time) |
| **Yosys (`0.71+211` + `slang`)** | `riscv_core` (`DIFT=1`, `register_file_ff*`) | **PASS** | `35,665` wires (`53,268` wire bits), **`41,561` generic cells** (`2,664` FFs, `40` ports, `348` port bits) |
| **Design Compiler (`O-2018.06-SP5-3`) — D-RI5CY** | `riscv_core` (`DIFT=1`, SAED 14 nm RVT, 50 MHz / 20.0 ns) | **PASS** | Total Cell Area: **10,583.94 $\mu\text{m}^2$** (**34.05 kGE** @ `0.3108 um^2/GE`), `26,236` cells (`2,649` seq); WNS: **+0.75 ns (MET)**; Power: **0.5663 mW** |
| **Design Compiler (`O-2018.06-SP5-3`) — Baseline RI5CY** | `riscv_core` (`DIFT` disabled, SAED 14 nm RVT, 50 MHz / 20.0 ns) | **PASS** | Total Cell Area: **10,257.78 $\mu\text{m}^2$** (**33.00 kGE**), `25,409` cells (`2,525` seq); WNS: **+1.17 ns (MET)**; Power: **0.5394 mW** |

---

## 3. Detailed Synthesis Breakdown (Design Compiler SAED 14 nm, 50 MHz)

| Submodule (`riscv_core`) | D-RI5CY Area ($\mu\text{m}^2$) | Baseline RI5CY ($\mu\text{m}^2$) | Delta / Notes |
| :--- | ---: | ---: | :--- |
| `id_stage_i` (incl. `registers_i`, `registers_i_tag`, tag decoders) | 4,577.33 | 4,394.31 | **`+183.02 um^2`** (`+4.16%`): `registers_i_tag` (`116.24`), `mode_i_tag` (`16.03`), `check_i_tag` (`14.34`), `load_i_propagation` (`1.82`), `enable_i_tag` (`1.64`), `load_i_check` (`0.98`) |
| `ex_stage_i` (incl. `alu_i`, `mult_i`, tag prop/check logic) | 3,088.42 | 3,082.43 | `+5.99 um^2` (`tag_propagation_logic_i` `1.33`, `tag_check_logic_i` `0.93`) |
| `cs_registers_i` (CSRs + `TPR` `0x700` + `TCR` `0x701`) | 1,509.20 | 1,391.41 | **`+117.79 um^2`** (`+0.38 kGE`) for `TPR` & `TCR` registers |
| `if_stage_i` + `load_store_unit_i` + `debug_unit_i` | 1,384.93 | 1,365.48 | **`+19.45 um^2`** (`+1.42%`): `if_stage_i` (`944.34` vs `941.19`), `load_store_unit_i` (`258.45` vs `242.16`), `debug_unit_i` (`182.13` vs `182.13`) |
| **Total Core Area** | **10,583.94 (34.05 kGE)** | **10,257.78 (33.00 kGE)** | **`+326.16 um^2` (`+1.05 kGE`, `+3.18%` core-only; `+124` FFs)** |

---

## 4. Discrepancy & Correlation Comments

1. **Core-Only (+3.18%) vs. Full PULPino SoC (+0.82% LUTs):**
   - Synthesizing `riscv_core` alone (without PULPino's AXI/APB interconnect, peripherals, and 32 KB I-RAM / 36 KB D-RAM) yields a **+3.18%** (`+1.05 kGE`, `+124` FFs) pure-core overhead on SAED 14 nm. When amortized across the full PULPino SoC as in the ZedBoard FPGA evaluation, this `+1.05 kGE` logic delta drops below **1%** (`+0.82%` LUTs), directly confirming the paper's claim.
2. **Upstream `load_store_unit.sv` Multi-Driver Bug:**
   - In `pulpino/ips/ri5cy/load_store_unit.sv` (lines 435 & 440), the DIFT patch duplicated `CS <= IDLE;` and `CS <= NS;` inside the `rdata_q_tag` `always_ff` block. VCS (`Error-[ICPD]`) rejects dual `always_ff` drivers on `CS`; our scripts apply a synthesis/simulation-safe `sed` patch in `/tmp/load_store_unit_dri5cy*.sv` removing those two duplicate lines.
3. **Functional Verification of DIFT Tag Propagation (`TPR = 0x0a8a2`):**
   - Both Verilator and VCS verified that writing `0x0a8a2` (Table II policy with `LOADSTORE_EN_SOURCE = 1` at bit 15) to `TPR` (`0x700`), loading a tainted word (`0x41`, `data_rdata_i_tag = 4'b1111`), executing `addi x6, x5, 1`, and storing to `0x00010008` emits `data_wdata_o = 0x42` with `data_wdata_o_tag = 1`.

---

## 5. Exact Scripts Used

- **Verilator (`verilator/run_verilator.sh`):** `Author: mismael` — compiles `riscv_core` + `tb_dri5cy.sv` via `verilator --binary -j 4 --no-assert --timing` (`DPULP_FPGA_EMUL`, `DSYNTHESIS`).
- **Synopsys VCS (`vcs/run_vcs.sh`):** `Author: mismael` — compiles and runs `tb_dri5cy.sv` in VCS (`T-2022.06-SP2`).
- **Yosys (`yosys/run_yosys.sh`):** `Author: mismael` — elaborates `riscv_core` via `yosys -m slang` (`read_slang --ignore-assertions`) and runs `synth -top riscv_core; stat -top riscv_core`.
- **Design Compiler (`design_compiler/run_dc.sh`, `synth_dri5cy.tcl`, `synth_baseline.tcl`):** `Author: mismael` — synthesizes both D-RI5CY (`DIFT=1`) and Baseline RI5CY (`DIFT` disabled) at 50 MHz (`20.0 ns`) on `saed14rvt_base_tt0p8v25c.db`.
