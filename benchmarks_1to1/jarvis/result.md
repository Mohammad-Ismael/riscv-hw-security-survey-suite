# 1-to-1 Benchmark & Verification Report: JARVIS (`hardware-fab/JARVIS`)

- **Paper:** *JARVIS: An FPGA-Based Open-Source Hardware-Software Framework for Side-Channel Security Research* (IEEE TC 2025, `10.1109/TC.2025.3551936`)
- **Repository:** `repositories/JARVIS` (`hardware_flow/hdl_src/netlist/jarvisTop_synth.v`)
- **Baseline Compared Against in Paper:** Artix-7 (`xc7a100tftg256-1`) RISC-V SCA SoC (`jarvisTop`)
- **Disclaimer:** Upstream `hardware-fab/JARVIS` releases only a post-Vivado Artix-7 gate-level netlist (`jarvisTop_synth.v`), not pre-synthesis SystemVerilog/Verilog RTL, and provides no unmodified baseline comparison pair.

---

## 1. Authors' Experimental Setup & Published Claims

| Parameter / Metric | Paper Specification / Claim |
| :--- | :--- |
| **Distributed Hardware Artifact** | Post-Vivado Artix-7 (`xc7a100tftg256-1`) gate-level netlist `jarvisTop_synth.v` (RV32 SoC + debug unit + Dual-MMCM DFS + 64-instance `nlfiroTRNG_impl`) |
| **Target Frequency** | **50 MHz** (`WORKING_FREQ = 50`, `20.0 ns` period in `tb_jarvisSCA.sv`) |
| **FPGA Resource Footprint** | `11,544` LUTs, `7,484` FFs, `3` `MMCME2_ADV`, `66` BRAMs (`65` `RAMB36E1` + `1` `RAMB18E1`), `4` `DSP48E1` |

---

## 2. 1-to-1 Measured Results Summary

| Tool / Flow | Target / Scope | Status | Key Measured Results |
| :--- | :--- | :--- | :--- |
| **Verilator (`5.055`)** | `jarvisTop` (`tb_jarvis.sv`, `--binary --timing`) | **PASS** | `sysUartTx = 1, TRIGGER_PIN_0 = 0` @ 50 MHz |
| **Synopsys VCS (`T-2022.06-SP2`)** | `jarvisTop` (`tb_jarvis.sv`, `xil_extra_prims.sv`) | **PASS** | `sysUartTx = 1, TRIGGER_PIN_0 = 0` @ 50 MHz (1 ns delay on `nlfiroTRNG_impl` ring-oscillator LUTs) |
| **Yosys (`0.71+211`)** | `jarvisTop` (`cells_sim.v`, hard macros black-boxed) | **PASS** | `11,532` LUTs, `7,484` FFs, `387` `CARRY4`, `342` `MUXF7`, `4` `MUXF8`, `96` `SRL16E`, `3` `MMCME2_ADV`, `66` BRAMs, `4` `DSP48E1` |
| **Synopsys Design Compiler (`O-2018.06-SP5-3`)** | `jarvisTop` (SAED 14 nm RVT `saed14rvt_base_tt0p8v25c.db`, 0.8 V, 25 °C, 50 MHz / `20.0 ns`, hard macros black-boxed) | **PASS** | **15,203.71 $\mu\text{m}^2$** (**48.92 kGE**), `34,231` cells (`7,541` seq), WNS **`+4.07 ns`** (MET), `37.79 mW` dyn / `4.27 uW` leak |

---

## 3. Detailed Synthesis Breakdown (Design Compiler SAED 14 nm @ 50 MHz)

| Metric (Logic Fabric, Hard Macros Black-Boxed) | Measured Value |
| :--- | :--- |
| **Total Cell Area ($\mu\text{m}^2$)** | `15,203.71` (`8,241.22` combinational + `6,962.50` sequential) |
| **Gate Equivalents (kGE, `0.3108 um^2/GE`)** | **48.92 kGE** |
| **Cells (Comb / Seq / Total)** | `26,611` / `7,541` / `34,231` |
| **Worst Negative Slack (WNS @ 50 MHz)** | **`+4.07 ns`** (`MET`) |
| **Dynamic / Leakage Power** | `37.79 mW` / `4.27 uW` |

---

## 4. Discrepancy & Correlation Comments

1. **Upstream Post-Vivado Netlist (`jarvisTop_synth.v`):**
   - Because upstream JARVIS ships `jarvisTop_synth.v` (Artix-7 primitives) rather than pre-synthesis SystemVerilog RTL, `run_dc.sh` lowers `LUT1..6`, `CARRY4`, `MUXF7/8`, `SRL16E`, and `FD*` via Yosys (`+/xilinx/cells_sim.v`) while black-boxing FPGA hard macros (`65 RAMB36E1`, `1 RAMB18E1`, `1 FIFO18E1`, `4 DSP48E1`, `1 BUFGCTRL`, `4 RAM32M`, `50 RAM32X1D`).
2. **Close Register Count Correlation:**
   - Yosys reports `7,484` FPGA flip-flops and Synopsys Design Compiler synthesizes `7,541` sequential cells (`48.92 kGE`) with `+4.07 ns` positive slack at 50 MHz.

---

## 5. Exact Scripts Used

### 5.1 Verilator (`verilator/run_verilator.sh`)
See [`verilator/run_verilator.sh`](verilator/run_verilator.sh).

### 5.2 Synopsys VCS (`vcs/run_vcs.sh`)
See [`vcs/run_vcs.sh`](vcs/run_vcs.sh).

### 5.3 Yosys (`yosys/run_yosys.sh`)
See [`yosys/run_yosys.sh`](yosys/run_yosys.sh).

### 5.4 Synopsys Design Compiler (`design_compiler/run_dc.sh`)
See [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh).
