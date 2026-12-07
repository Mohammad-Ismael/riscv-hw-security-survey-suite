# JARVIS (RISC-V SCA SoC + Dual-MMCM DFS + TRNG) — 1-to-1 Hardware Benchmark Results

**Paper:** *JARVIS: An FPGA-Based Open-Source Hardware-Software Framework for Side-Channel Security Research* (IEEE TC 2025, `10.1109/TC.2025.3551936`)  
**Repository:** `https://github.com/hardware-fab/JARVIS` (`repositories/JARVIS/hardware_flow/hdl_src/netlist/jarvisTop_synth.v`)

---

## 1. 1-to-1 Evaluation Methodology
The upstream JARVIS repository distributes the post-Vivado Artix-7 (`xc7a100tftg256-1`) gate-level netlist `jarvisTop_synth.v` rather than pre-synthesis SystemVerilog RTL. To evaluate it 1-to-1 at the testbench's **50 MHz (`WORKING_FREQ = 50`, `20.0 ns` period)** clock:
- **VCS & Verilator:** Simulated `jarvisTop` with Xilinx `cells_sim.v` + `vcs/xil_extra_prims.sv` (clock-passthrough `MMCME2_ADV` + `BUFGCTRL_JARVIS` + `FIFO18E1`; `1 ns` delay on `nlfiroTRNG_impl` ring-oscillator LUTs for event-driven convergence in VCS).
- **Yosys & Design Compiler:** Lowered Xilinx `LUT1..6`, `CARRY4`, `MUXF7/8`, `SRL16E`, and `FD*` primitives via Yosys (`read_verilog -sv +/xilinx/cells_sim.v`), black-boxing FPGA hard macros (`65 RAMB36E1`, `1 RAMB18E1`, `1 FIFO18E1`, `4 DSP48E1`, `1 BUFGCTRL`, `4 RAM32M`, `50 RAM32X1D`), and synthesized the full logic fabric in **SAED 14 nm RVT** (`compile_ultra`).

---

## 2. Functional Verification (Verilator v5.055 & Synopsys VCS T-2022.06-SP2)
- **Testbench:** `vcs/tb_jarvis.sv` (drives 50 MHz `CLK_PIN`, releases active-low `NRST_PIN`, holds `sysUartRx=1`, verifies `sysUartTx` idle and `TRIGGER_PIN_0` quiescent).

| Simulator | Command | Observed Output | Verdict |
|---|---|---|---|
| **Synopsys VCS** (`T-2022.06-SP2`) | `bash vcs/run_vcs.sh` | `sysUartTx = 1, TRIGGER_PIN_0 = 0` | **PASS** |
| **Verilator** (`5.055 --binary --timing`) | `bash verilator/run_verilator.sh` | `sysUartTx = 1, TRIGGER_PIN_0 = 0` | **PASS** |

---

## 3. Yosys (`0.71+211`) Netlist Breakdown
- **Script:** `yosys/run_yosys.sh`
- **Artix-7 Resource Footprint:** `11,532` LUTs (`2,414` LUT1, `966` LUT2, `910` LUT3, `2,296` LUT4, `1,127` LUT5, `3,819` LUT6), `7,484` FFs (`6,181+` FDRE, `652` FDCE, `57` FDPE, `30` FDSE + XPM CDC), `387` `CARRY4`, `342` `MUXF7`, `4` `MUXF8`, `96` `SRL16E`, `3` `MMCME2_ADV`, `1` `BUFGCTRL`, `65` `RAMB36E1`, `1` `RAMB18E1`, `1` `FIFO18E1`, `4` `DSP48E1`.

---

## 4. Synopsys Design Compiler (`O-2018.06-SP5-3`, SAED 14 nm RVT @ 50 MHz / 20.0 ns)

| Metric (Logic Fabric, Hard Macros Black-Boxed) | Measured Value |
|---|---|
| **Total Cell Area (`um^2`)** | `15,203.71 um^2` (`8,241.22` comb + `6,962.50` seq) |
| **Gate Equivalents (`kGE`, `0.3108 um^2/GE`)** | **`48.92 kGE`** |
| **Cells (Comb / Seq / Total)** | `26,611` / `7,541` / `34,231` |
| **Worst Negative Slack (WNS @ 50 MHz)** | **`+4.07 ns`** (`MET`) |
| **Dynamic / Leakage Power** | `37.79 mW` / `4.27 uW` |

> **Key Takeaway:** JARVIS's RV32 SoC, debug unit, Dual-MMCM DFS controller, and 64-instance TRNG logic fabric synthesize cleanly to **48.92 kGE** (`7,541` FFs) in SAED 14 nm RVT with `+4.07 ns` slack at 50 MHz (excluding the 66 FPGA BRAMs, 4 DSPs, and MMCMs).
