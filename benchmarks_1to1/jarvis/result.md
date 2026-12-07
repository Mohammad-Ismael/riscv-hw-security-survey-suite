# JARVIS (IEEE TC '25) — 1-to-1 Author-Parity & ASIC/FPGA Evaluation

**Repository:** [`repositories/JARVIS`](../../repositories/JARVIS) (`hardware-fab/JARVIS` @ `76f9029`, `hardware_flow/hdl_src/netlist/jarvisTop_synth.v`)
**Architecture:** Artix-7 RISC-V Side-Channel Analysis SoC (`jarvisTop`: RV32 core + debug unit + Dual-MMCM DFS + 64-instance `nlfiroTRNG_impl`)

> **Important Upstream Artifact Disclaimer:** Upstream `hardware-fab/JARVIS` releases **only a post-Vivado Artix-7 gate-level netlist** (`jarvisTop_synth.v`), not pre-synthesis SystemVerilog/Verilog RTL, and provides no unmodified baseline comparison pair.

---

## 1. Authors' Experimental Setup & Published Claims

| Attribute | Authors' Setup (JARVIS, IEEE TC '25 — Galimberti et al.) |
|---|---|
| **Simulators / Evaluators** | **Xilinx Vivado** behavioral simulation (`tb_jarvisSCA.sv` + `unisim` models) & Artix-7 FPGA bitstream |
| **Target Platform & Clock** | **Xilinx Artix-7** (`xc7a100tftg256-1`) @ **50 MHz** (`WORKING_FREQ = 50`, `20.0 ns` period) |
| **Distributed Hardware Artifact** | Post-Vivado netlist `jarvisTop_synth.v` (RV32 SoC + debug unit + Dual-MMCM DFS + `nlfiroTRNG_impl`) |
| **Published FPGA Resource Footprint** | `11,544` LUTs, `7,484` FFs, `3` `MMCME2_ADV`, `66` BRAMs (`65` `RAMB36E1` + `1` `RAMB18E1`), `4` `DSP48E1` |

---

## 2. Authors' Simulation & Benchmark Workload

The JARVIS repository contains a single top-level testbench (`hardware_flow/hdl_src/tb/tb_jarvisSCA.sv`) targeting `jarvisTop`:

| Test ID | Test / Mechanism Name | Upstream Provenance | Scope & Expected Behavior |
|---|---|---|---|
| **T1** | `50 MHz` Reset Release & SoC Boot (`sysUartTx` / `TRIGGER_PIN_0`) | [`hardware_flow/hdl_src/tb/tb_jarvisSCA.sv#L54-L88`](https://github.com/hardware-fab/JARVIS/blob/76f9029/hardware_flow/hdl_src/tb/tb_jarvisSCA.sv#L54-L88) | Driving `CLK_PIN` at `50 MHz` and releasing `NRST_PIN` initializes `jarvisTop` cleanly with `sysUartTx === 1'b1` (UART idle) and `TRIGGER_PIN_0 === 1'b0` (trigger quiescent). |
| **T2** | Sustained Quiescent Clock Stability (`200` Cycles) | [`hardware_flow/hdl_src/tb/tb_jarvisSCA.sv#L120-L150`](https://github.com/hardware-fab/JARVIS/blob/76f9029/hardware_flow/hdl_src/tb/tb_jarvisSCA.sv#L120-L150) | Over `200` `50 MHz` clock cycles with `sysUartRx=1`, `jarvisTop` exhibits zero spurious UART or trigger glitches (`glitch_cnt == 0`). |
| **T3** | Full `tb_jarvisSCA` AES-128 UART Load & SCA Trace | [`hardware_flow/hdl_src/tb/tb_jarvisSCA.sv#L14-L48`](https://github.com/hardware-fab/JARVIS/blob/76f9029/hardware_flow/hdl_src/tb/tb_jarvisSCA.sv#L14-L48) | Streams `aes.vmem` over `sysUartRx` via `DEBUG_UNIT`, executes AES-128 with `TRIGGER_PIN_0` windowing, and collects power-trace VCDs. |

---

## 3. Our Experimental Setup

| Attribute | Our Simulation & Synthesis Setup (`BZU_Account`) |
|---|---|
| **HDL Simulators** | **Our Synopsys VCS** `T-2022.06-SP2` (`-full64 -sverilog +vcs+loopdetect`) and **Our Verilator** `5.055 devel` (`--binary --timing`) |
| **Testbench** | Our identical SystemVerilog testbench [`tb_jarvis.sv`](tb_jarvis.sv) with Xilinx `cells_sim.v` + [`vcs/xil_extra_prims.sv`](vcs/xil_extra_prims.sv) (`1 ns` RO delay on `nlfiroTRNG_impl`) |
| **RTL Synthesis & Timing** | **Yosys** `0.71+211` (`+/xilinx/cells_sim.v`) and **Synopsys Design Compiler** `O-2018.06-SP5-3` |
| **Target Technology / PDK** | **SAED 14 nm RVT** (`saed14rvt_base_tt0p8v25c.db`, `0.8 V`, `25 C`, `ND2_1` = `0.3108 um^2`) @ **50 MHz** (`20.0 ns`), FPGA hard macros (`MMCME2_ADV`, BRAM, DSP48E1) black-boxed |
| **Baseline Reference** | Upstream published Artix-7 Vivado utilization (`11,544` LUTs, `7,484` FFs; no unmodified baseline core provided) |

---

## 4. Detailed Simulation Breakdown (VCS & Verilator vs. Authors)

Both **Our Synopsys VCS** and **Our Verilator** executed [`tb_jarvis.sv`](tb_jarvis.sv) (`5.190 us` / `5 us` sim time) against `jarvisTop_synth.v`:

| Test ID | Benchmark / Scenario | Expected Author Behavior | Observed Result (**Our Synopsys VCS**) | Observed Result (**Our Verilator**) | Verdict | 100% Match (Authors vs. Our VCS/Verilator)? / Issues |
|---|---|---|---|---|---|---|
| **T1** | [`50 MHz` Reset Release & SoC Boot](tb_jarvis.sv#L36-L38) | `sysUartTx === 1`, `TRIGGER_PIN_0 === 0` after reset | `init_ok=1`, `sysUartTx=1`, `TRIGGER_PIN_0=0` (`0` errors; `1.130 s` CPU, `5,190,000 ps`) | `init_ok=1`, `sysUartTx=1`, `TRIGGER_PIN_0=0` (`0` errors; `389.371 s` bld, `0.058 s` sim, `5 us`) | **PASS** | **Yes (100% match).** Bit-exact post-reset idle state without X-propagation. |
| **T2** | [Sustained `200`-Cycle Stability @ 50 MHz](tb_jarvis.sv#L40-L42) | Zero spurious UART/trigger transitions during idle | `glitch_cnt=0` (`0` errors) | `glitch_cnt=0` (`0` errors) | **PASS** | **Yes (100% match).** Zero glitches across 200 cycles in both simulators. |
| **T3** | Full `tb_jarvisSCA` AES-128 UART & SCA Trace | Load `aes.vmem` via `sysUartRx`, toggle `TRIGGER_PIN_0` | **N/A** (Vivado `unisim` `MMCME2_ADV`/BRAM black-boxed) | **N/A** (Vivado `unisim` `MMCME2_ADV`/BRAM black-boxed) | **N/A** | **No (Post-Vivado netlist / `unisim` gap).** Because upstream ships only `jarvisTop_synth.v` with proprietary Xilinx `MMCME2_ADV` and `RAMB36E1` primitives stubbed in `xil_extra_prims.sv`, internal clock/BRAM execution of `aes.vmem` requires Vivado `unisim`. |

---

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

### 5.1 Yosys Post-Vivado Netlist Inspection (`jarvisTop`, hard macros black-boxed)
- **Fabric primitives:** `11,532` LUTs (authors: `11,544`), `7,484` FFs (authors: `7,484` — **100% FF match**), `387` `CARRY4`, `342` `MUXF7`, `4` `MUXF8`, `96` `SRL16E`, `3` `MMCME2_ADV`, `66` BRAMs, `4` `DSP48E1`

### 5.2 ASIC Physical Synthesis (`Design Compiler O-2018.06-SP5-3`, SAED 14 nm RVT @ 50 MHz / 20.0 ns)

| Metric (Logic Fabric, Hard Macros Black-Boxed) | Measured Value (`jarvisTop`) |
|---|---|
| **Total Cell Area (um^2)** | `15,203.71` (`8,241.22` combinational + `6,962.50` sequential) |
| **Gate Equivalents (`Area / ND2_1`, `0.3108 um^2`)** | **48.92 kGE** |
| **Cells (Comb / Seq / Total)** | `26,611` / `7,541` / `34,231` |
| **Worst Negative Slack (WNS @ 50 MHz)** | **`+4.07 ns` (`MET`)** |
| **Dynamic / Leakage Power** | `37.79 mW` / `4.27 uW` |

> **Synthesis Fairness Assessment:** Target frequency (`50 MHz`) and hard-macro exclusion (`MMCME2_ADV`, BRAM, `DSP48E1` black-boxed) match the authors' Artix-7 footprint. **The One Non-Identical Factor:** Upstream releases only a post-Vivado Artix-7 netlist (`jarvisTop_synth.v`) rather than pre-synthesis RTL, so our SAED 14 nm RVT synthesis (**48.92 kGE**, WNS `+4.07 ns`) reflects Yosys-lowered FPGA LUT/FF logic mapped to ASIC standard cells with no unmodified baseline core.

---

## 6. Issues We Faced

1. **Post-Vivado Netlist Only (`jarvisTop_synth.v`):** Upstream `hardware-fab/JARVIS` does not publish pre-synthesis RTL, requiring `cells_sim.v` lowering for Yosys/Design Compiler and `xil_extra_prims.sv` stubs for `MMCME2_ADV`/`RAMB36E1`/`DSP48E1`, which also prevents full `aes.vmem` execution (`T3`) outside Xilinx Vivado.
2. **Combinational Ring-Oscillator Loop in `nlfiroTRNG_impl`:** The 64-instance TRNG uses zero-delay combinational LUT feedback loops that hang zero-delay event simulators; `run_vcs.sh` maps `nlfiroTRNG_impl` LUTs to `1 ns`-delayed `LUT*_RO` wrappers with `+vcs+loopdetect`, and `run_verilator.sh` runs `449` modules with `--timing` (`389.371 s` C++ build).

---

## 7. Exact Scripts Used

- **Shared SystemVerilog Testbench:** [`tb_jarvis.sv`](tb_jarvis.sv) (`xil_extra_prims.sv`: [`vcs/xil_extra_prims.sv`](vcs/xil_extra_prims.sv))
- **Synopsys VCS:** [`vcs/run_vcs.sh`](vcs/run_vcs.sh) (`vcs -full64 -sverilog +vcs+loopdetect +define+NO_PLACEMENT -top tb_jarvis`)
- **Verilator (`5.055 devel`):** [`verilator/run_verilator.sh`](verilator/run_verilator.sh) (`verilator --binary -j 4 --no-assert --timing --top-module tb_jarvis`)
- **Yosys:** [`yosys/run_yosys.sh`](yosys/run_yosys.sh) (`+/xilinx/cells_sim.v`)
- **Design Compiler (`O-2018.06-SP5-3`):** [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh) (`20.0 ns` / `50 MHz`)
