# 1-to-1 Benchmark & Verification Report: Protego (`pulp-platform/axi-io-pmp`)

- **Paper:** *Protego: A Low-Overhead Open-Source IO Physical Memory Protection Unit for RISC-V* (`Protego_Paper.pdf`)
- **Repository:** `repositories/protego-axi-iopmp` (`src/axi_io_pmp.sv`, `src/pmp/pmp.sv`, `tests/test_axi_io_pmp.py`)
- **Baseline Compared Against in Paper:** Unprotected AXI4 master-to-interconnect path (0 kGE overhead)

---

## 1. Authors' Experimental Setup & Published Claims

| Parameter / Metric | Paper Specification / Claim |
| :--- | :--- |
| **Default Evaluation Parameters (Table I)** | AXI4 `ADDR_WIDTH=64`, `DATA_WIDTH=64`, `ID_WIDTH=4`, `USER_WIDTH=1`, `MaxTxns=4`, `NR_ENTRIES=16`, `PMPGranularity=10` (4 KiB minimum region) |
| **Target Technology & Tool** | GlobalFoundries 22FDX (22 nm FDSOI), 0.8 V, 25 °C; Synopsys Design Compiler |
| **Published Total Area (Fig. 4)** | ~36 kGE @ 500 MHz (2,000 ps) up to ~42 kGE @ 2 GHz (500 ps); ~38 kGE @ 1.4 GHz (700 ps) |
| **Published Area Breakdown @ 1.4 GHz / 700 ps (Fig. 5)** | Control Register: 31.9%, Write PMP: 28.9%, Read PMP: 27.1%, AXI Demux: 7.6%, AXI Error Slave: 2.2%, Other: 2.3% |
| **Published Latency & Functional Behavior** | 0-cycle common-case latency (combinational PMP + 4 KiB boundary check + feed-through `axi_demux`); unauthorized transactions blocked from downstream `mst_req` and terminated at `i_axi_err_slv` (paper text describes `DECERR`) |

---

## 2. Authors' Simulation & Benchmark Workload

Across the primary paper (Section IV-A, Listing 1) and the upstream repository (`tests/test_axi_io_pmp.py`, `tb/dut.sv`), the authors evaluated Protego using **4 cocotb AXI4 test suites** and **1 SoC DMA attack scenario**:

| Test ID | Test Name & Origin | Provenance | Target / Parameters | Authors' Expected Result |
| :---: | :--- | :---: | :--- | :--- |
| **T1** | [`run_test_granularity`](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L304-L335) | [**Author-Provided**](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L304-L335) (ported 1-to-1 to [`tb_protego.sv`](tb_protego.sv)) | Full `axi_io_pmp`: set `PMPMode.OFF`, write all `1`s to `iopmp_addr0`, read back | Granularity `g = 2 + LSB_ZEROS = 12` (`2^12 = 4096 B = 4 KiB`) |
| **T2** | [`run_test_bounds`](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L188-L265) | [**Author-Provided**](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L188-L265) (ported 1-to-1 to [`tb_protego.sv`](tb_protego.sv)) | Full `axi_io_pmp`: 4 KiB NAPOT `[0x0000, 0x1000)` RW; test base, highest valid beat, lowest invalid addr, and boundary-crossing burst | Base & high-valid return `OKAY` + data match; out-of-bounds & crossing burst blocked (`mst_req.*_valid=0`) + `SLVERR` |
| **T3** | [`run_test_prio`](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L269-L301) | [**Author-Provided**](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L269-L301) (ported 1-to-1 to [`tb_protego.sv`](tb_protego.sv)) | Full `axi_io_pmp`: stack overlapping NAPOT rules from slot `15` (lowest) to slot `0` (highest), alternating `ACCESS_NONE` / `ACCESS_RW` | Every slot `i` overrides `i+1..15` across all `16` entries (`16/16` alternating `OKAY`/`SLVERR`) |
| **T4** | [`run_test_write_read`](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L138-L185) | [**Author-Provided**](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L138-L185) (ported 1-to-1 to [`tb_protego.sv`](tb_protego.sv)) | Full `axi_io_pmp`: AXI4 write-then-read under Allow (`RW`) and Block (`NONE`) across `size=0..3` (1B/2B/4B/8B) + multi-beat burst + feed-through check | Allow forwards in 0 extra cycles (`mst_req.aw_valid=1`, `OKAY`); Block suppresses `mst_req` (`0`) and returns `SLVERR` |
| **T5** | Paper Listing 1 — DMA Allow ([`Protego_Paper.pdf`](Protego_Paper.pdf) Sec. IV-A) | **Reconstructed 1-to-1** (from [`Protego_Paper.pdf`](Protego_Paper.pdf) Listing 1 in [`tb_protego.sv`](tb_protego.sv)) | `iopmp_addr0=0x003FFFFFFFFFFFFF`, `iopmp_cfg0=0x1F` (match-all NAPOT RWX): DMA read `0x80FFE000` (`0x2A`) $\rightarrow$ write `0x80FFD000` | Read & write both succeed (`OKAY`), `dst[0] = 0x2A` |
| **T6** | Paper Listing 1 — DMA Block ([`Protego_Paper.pdf`](Protego_Paper.pdf) Sec. IV-A) | **Reconstructed 1-to-1** (from [`Protego_Paper.pdf`](Protego_Paper.pdf) Listing 1 in [`tb_protego.sv`](tb_protego.sv)) | Lock 4 KiB `src` (`iopmp_addr0=0x00000000203FF9FF`, `iopmp_cfg0=0x18`, RWX=000): DMA read `0x80FFE000` after zeroing `dst` | Read blocked before downstream interconnect (`mst_req.ar_valid=0`, `SLVERR`), `dst[0]` remains `0x0` |

*(Note: `repositories/tb_pmp.cpp` also unit-tests the standalone combinational `pmp` submodule with `6/6` OFF/TOR/NAPOT checks; here both VCS and Verilator execute the full `axi_io_pmp` SoC-facing wrapper in [tb_protego.sv](tb_protego.sv).)*

---

## 3. Detailed Simulation Breakdown (VCS & Verilator vs. Authors)

Both **Synopsys VCS (`T-2022.06-SP2`, run first)** and **Verilator (`5.055 --binary --timing`, run second)** compiled and executed the identical [tb_protego.sv](tb_protego.sv) testbench against full `axi_io_pmp` (Table I parameters: `ADDR=64, DATA=64, ID=4, USER=1, MaxTxns=4, NR_ENTRIES=16, PMPGranularity=10`).

| Test ID | Test Description | Provenance | Authors' Expected Result | Synopsys VCS (`T-2022.06-SP2`, `0.350 s` CPU) | Verilator (`5.055`, `0.003 s` sim) | Verdict |
| :---: | :--- | :---: | :--- | :--- | :--- | :---: |
| **T1** | `run_test_granularity`: OFF-mode `PMP_ADDR_0` all-`1`s probe | [Author-Provided](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L304-L335) | `g = 12` (`4096 B`) | `PMP_ADDR_0=0x003ffffffffffc00`, `trailing_zeros=10`, `granularity=2^12 (4096 B)` | `PMP_ADDR_0=0x003ffffffffffc00`, `trailing_zeros=10`, `granularity=2^12 (4096 B)` | **PASS** |
| **T2a** | `run_test_bounds`: lowest valid addr (`0x0000`) | [Author-Provided](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L216-L220) | `OKAY`, data match | `bresp=00 rresp=00 data=0xcafebabe00000001 ft_aw=1` | `bresp=00 rresp=00 data=0xcafebabe00000001 ft_aw=1` | **PASS** |
| **T2b** | `run_test_bounds`: highest valid beat (`0x0FF8`) | [Author-Provided](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L225-L234) | `OKAY`, data match | `bresp=00 rresp=00 data=0xdeadbeef00000ff8` | `bresp=00 rresp=00 data=0xdeadbeef00000ff8` | **PASS** |
| **T2c** | `run_test_bounds`: lowest invalid addr (`0x1000`) | [Author-Provided](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L239-L249) | Blocked, `SLVERR` | `bresp=10 rresp=10 ft_aw=0 ft_ar=0` | `bresp=10 rresp=10 ft_aw=0 ft_ar=0` | **PASS** |
| **T2d** | `run_test_bounds`: 4 KiB crossing burst (`0x0FF8+16B`) | [Author-Provided](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L254-L265) | Blocked, `SLVERR` | `bresp=10 rresp=10 ft_aw=0 ft_ar=0` | `bresp=10 rresp=10 ft_aw=0 ft_ar=0` | **PASS** |
| **T3** | `run_test_prio`: 16-slot priority (`slot 15` $\rightarrow$ `0`) | [Author-Provided](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L269-L301) | `16/16` alternating pass/block | `16/16` priority checks passed | `16/16` priority checks passed | **PASS** |
| **T4** | `run_test_write_read`: 1B/2B/4B/8B + 4-beat burst (Allow/Block) | [Author-Provided](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L138-L185) | 0-cycle `OKAY` / blocked `SLVERR` | `9/9` allow/block size & burst checks passed | `9/9` allow/block size & burst checks passed | **PASS** |
| **T5** | Listing 1 DMA Allow (`0x80FFE000` $\rightarrow$ `0x80FFD000`) | [Reconstructed 1-to-1](Protego_Paper.pdf) | `OKAY`, `dst[0]=0x2A` | `rresp=00 bresp=00 dst[0]=0x2a ft_ar=1 ft_aw=1` | `rresp=00 bresp=00 dst[0]=0x2a ft_ar=1 ft_aw=1` | **PASS** |
| **T6** | Listing 1 DMA Block (`0x80FFE000` locked `RWX=000`) | [Reconstructed 1-to-1](Protego_Paper.pdf) | Blocked, `dst[0]=0x0` | `rresp=10 mst_req.ar_valid=0 dst[0]=0x0` | `rresp=10 mst_req.ar_valid=0 dst[0]=0x0` | **PASS** |

- **Simulation Totals:** `5,365,000 ps` (`5 us`), **`0` errors**, **bit-exact parity** between Synopsys VCS (`1.124 s` compile + `0.350 s` CPU sim) and Verilator (`11.811 s` build + `0.003 s` sim).

---

## 4. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

### 4.1 Open-Source RTL Synthesis (`Yosys 0.71+211` + `slang`)
- **Target:** `protego_top` (`axi_io_pmp`, Table I params, `read_slang` + `synth -top protego_top`)
- **Measured Cells:** `33,826` wires (`100,263` bits), **`36,006` generic cells** (`1,198` FFs + `34,808` combinational gates), `0` check problems (`113.79 s`, `241.79 MB` peak RAM).

### 4.2 ASIC Physical Synthesis (`Design Compiler O-2018.06-SP5-3`, SAED 14 nm RVT @ 700 ps / 1.4 GHz)

| Submodule (`protego_top/i_axi_io_pmp`) | SAED 14 nm Area ($\mu\text{m}^2$) | SAED 14 nm kGE | Our Share (%) | Paper GF 22FDX Share (%) |
| :--- | ---: | ---: | ---: | ---: |
| `i_write_pmp` | 8,888.39 | 28.60 | 46.1% | 28.9% |
| `i_read_pmp` | 6,430.90 | 20.69 | 33.3% | 27.1% |
| `i_io_pmp_reg_top` (Control Register) | 2,695.08 | 8.67 | 14.0% | 31.9% |
| `i_axi_demux` | 677.68 | 2.18 | 3.5% | 7.6% |
| `i_axi_err_slv` | 125.12 | 0.40 | 0.6% | 2.2% |
| Top-level glue (`i_axi_io_pmp` local + `protego_top`) | 466.29 | 1.50 | 2.4% | 2.3% |
| **Total Cell Area (`SAEDRVT14_ND2_1 = 0.3108 um^2`)** | **19,283.45** | **62.04** | **100.0%** | **100.0% (~38 kGE)** |

- **Combinational vs. Sequential:** `17,907.23 um^2` combinational (`30,543` cells, including `3,429.99 um^2` across `7,736` buffers/inverters) + `1,376.22 um^2` noncombinational (`1,183` sequential cells). Net interconnect area estimate: `16,924.06 um^2`.
- **Critical Timing & Power (`700 ps` / 1.4 GHz):** `slv_aw_burst_i[1]` $\rightarrow$ `i_write_pmp` $\rightarrow$ `i_axi_demux` $\rightarrow$ `i_axi_err_slv` $\rightarrow$ `slv_w_ready_o`, WNS = **`-0.11 ns`** (`0.21 ns` input + `0.21 ns` output delay); Total Power: **`13.8661 mW`** (Dynamic `13.8539 mW`, Leakage `12.3532 uW`).

---

## 5. Discrepancy & Correlation Comments

1. **1-to-1 Simulation Parity (`tests/test_axi_io_pmp.py` + Paper Listing 1):**
   - Because `cocotb` is not required when driving `axi_io_pmp` directly in SystemVerilog, [tb_protego.sv](tb_protego.sv) ports all 4 upstream `tests/test_axi_io_pmp.py` test functions (`run_test_granularity`, `run_test_bounds`, `run_test_prio`, `run_test_write_read`) and reconstructs Paper Listing 1 (`0x80FFE000` $\rightarrow$ `0x80FFD000` DMA allow/lock) 1-to-1 on the exact same `axi_io_pmp` RTL, achieving bit-exact agreement between VCS and Verilator (`0` errors).
2. **Error Response Type (`SLVERR` vs. `DECERR`):**
   - The paper text states unauthorized accesses receive `DECERR` (`2'b11`), whereas `src/axi_io_pmp.sv:340` instantiates `i_axi_err_slv` with `.Resp(axi_pkg::RESP_SLVERR)` (`2'b10`), which both `tests/test_axi_io_pmp.py` and our VCS/Verilator runs directly observed (`rresp=10`, `bresp=10`).
3. **Area & Hierarchy Shift (62.04 kGE on SAED 14 nm vs. ~38 kGE on GF 22FDX):**
   - With `0.21 ns` input and `0.21 ns` output external delays (`60%` of the `0.70 ns` clock period), only `0.28 ns` remained for the purely combinational feed-through path (`slv_aw_*` $\rightarrow$ PMP $\rightarrow$ `axi_demux` $\rightarrow$ `axi_err_slv` $\rightarrow$ `slv_w_ready_o`). `compile_ultra` heavily upsized `i_write_pmp` (`46.1%`) and `i_read_pmp` (`33.3%`) with high-drive buffers/inverters (`17.8%` of total cell area), inflating total kGE above the GF 22FDX nominal ~38 kGE curve.
4. **Tool Compatibility Notes:**
   - **Yosys `0.71+211` (`read_slang`)** reports `36,006` generic cells (`1,198` FFs), closely tracking Design Compiler's `31,913` SAED14 cells (`1,183` sequential cells).
   - **Design Compiler `O-2018.06-SP5-3`:** Rejects `$clog2(num_idx)` inside `cf_math_pkg::idx_width` (`VER-720`). A synthesis-only shim (`design_compiler/cf_math_pkg_dc.sv`) resolves elaboration without modifying `repositories/protego-axi-iopmp/`.

---

## 6. Exact Scripts Used

- **Shared 1-to-1 Testbench:** [`tb_protego.sv`](tb_protego.sv)
- **Synopsys VCS (`vcs/run_vcs.sh`):** [`vcs/run_vcs.sh`](vcs/run_vcs.sh) (`vcs -full64 -sverilog +define+SYNTHESIS -timescale=1ns/1ps -top tb_protego ...`)
- **Verilator (`verilator/run_verilator.sh`):** [`verilator/run_verilator.sh`](verilator/run_verilator.sh) (`verilator --binary --timing -j 4 -DSYNTHESIS ... --top-module tb_protego`)
- **Yosys (`yosys/run_yosys.sh`):** [`yosys/run_yosys.sh`](yosys/run_yosys.sh) (`yosys -m slang`, `read_slang -DSYNTHESIS --top protego_top ...; synth -top protego_top; stat`)
- **Synopsys Design Compiler (`design_compiler/run_dc.sh`, `synth_protego.tcl`):** [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh) (`700 ps` / `1.4 GHz`, `saed14rvt_base_tt0p8v25c.db`, `compile_ultra -no_autoungroup`)
