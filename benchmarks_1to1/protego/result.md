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

---

## 3. Our Experimental Setup

| Parameter / Metric | Our Experimental Configuration |
| :--- | :--- |
| **Evaluated RTL & Parameters** | Upstream `repositories/protego-axi-iopmp` (`axi_io_pmp`, Table I parameters: `ADDR_WIDTH=64`, `DATA_WIDTH=64`, `ID_WIDTH=4`, `USER_WIDTH=1`, `MaxTxns=4`, `NR_ENTRIES=16`, `PMPGranularity=10`, `PLEN=56`, `PMP_LEN=54`) |
| **Simulators & Testbench** | **Synopsys VCS `T-2022.06-SP2`** (run first) and **Verilator `5.055`** (`--binary --timing`, run second), both executing our identical SystemVerilog testbench [`tb_protego.sv`](tb_protego.sv) (`100 MHz` / `10 ns` sim clock; ported/reconstructed from upstream `tests/test_axi_io_pmp.py` and Paper Listing 1) |
| **Open-Source RTL Synthesis** | **Yosys `0.71+211` + `slang`** (`read_slang -DSYNTHESIS --top protego_top; synth -top protego_top; stat`) |
| **ASIC Technology & Synthesis Tool** | **SAED 14 nm RVT** (`saed14rvt_base_tt0p8v25c.db`, `0.8 V`, `25 C`, `SAEDRVT14_ND2_1 = 0.3108 um^2`); **Synopsys Design Compiler `O-2018.06-SP5-3`** (`compile_ultra -no_autoungroup`) |
| **Timing & I/O Constraints** | `700 ps` clock period (`1.428 GHz`) with `30%` input/output external delays (`0.21 ns` in + `0.21 ns` out, matching Protego Fig. 5) |
| **RTL Synthesis Shim** | `design_compiler/cf_math_pkg_dc.sv` (synthesis-only bit-shift replacement for `$clog2` in `cf_math_pkg::idx_width` for DC `O-2018.06` Presto compatibility) |

---

## 4. Detailed Simulation Breakdown (VCS & Verilator vs. Authors)

Both **Our Synopsys VCS (`T-2022.06-SP2`, run first)** and **Our Verilator (`5.055 --binary --timing`, run second)** compiled and executed our identical [`tb_protego.sv`](tb_protego.sv) testbench against full `axi_io_pmp` (Table I parameters).

| Test ID | Test Description (Our Repo Link) | Provenance | Authors' Expected Result | Our Synopsys VCS (`T-2022.06-SP2`, `0.350 s` CPU) | Our Verilator (`5.055`, `0.003 s` sim) | Verdict | 100% Match (Authors vs. Our VCS/Verilator)? / Issues |
| :---: | :--- | :---: | :--- | :--- | :--- | :---: | :--- |
| **T1** | [`run_test_granularity`](tb_protego.sv#L292-L301): OFF-mode `PMP_ADDR_0` all-`1`s probe | [Author-Provided](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L304-L335) | `g = 12` (`4096 B`) | `PMP_ADDR_0=0x003ffffffffffc00`, `trailing_zeros=10`, `granularity=2^12 (4096 B)` | `PMP_ADDR_0=0x003ffffffffffc00`, `trailing_zeros=10`, `granularity=2^12 (4096 B)` | **PASS** | **Yes — 100% Match** (our VCS & Verilator match authors' register sequence & `g=12`) |
| **T2a** | [`run_test_bounds` base (`0x0000`)](tb_protego.sv#L310-L313) | [Author-Provided](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L216-L220) | `OKAY`, data match | `bresp=00 rresp=00 data=0xcafebabe00000001 ft_aw=1` | `bresp=00 rresp=00 data=0xcafebabe00000001 ft_aw=1` | **PASS** | **No — Partial Scope** (our VCS & Verilator match for `4 KiB` NAPOT; upstream cocotb also sweeps `2^12..2^54`) |
| **T2b** | [`run_test_bounds` high valid (`0x0FF8`)](tb_protego.sv#L315-L318) | [Author-Provided](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L225-L234) | `OKAY`, data match | `bresp=00 rresp=00 data=0xdeadbeef00000ff8` | `bresp=00 rresp=00 data=0xdeadbeef00000ff8` | **PASS** | **No — Partial Scope** (our VCS & Verilator match for `4 KiB`; upstream cocotb also sweeps `2^12..2^54`) |
| **T2c** | [`run_test_bounds` low invalid (`0x1000`)](tb_protego.sv#L320-L323) | [Author-Provided](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L239-L249) | Blocked, `SLVERR` | `bresp=10 rresp=10 ft_aw=0 ft_ar=0` | `bresp=10 rresp=10 ft_aw=0 ft_ar=0` | **PASS** | **Yes — 100% Match** (our VCS & Verilator match authors' `SLVERR` + suppressed downstream valid) |
| **T2d** | [`run_test_bounds` crossing burst (`0x0FF8+16B`)](tb_protego.sv#L325-L328) | [Author-Provided](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L254-L265) | Blocked, `SLVERR` | `bresp=10 rresp=10 ft_aw=0 ft_ar=0` | `bresp=10 rresp=10 ft_aw=0 ft_ar=0` | **PASS** | **Yes — 100% Match** (our VCS & Verilator match authors' `4 KiB` crossing-burst block) |
| **T3** | [`run_test_prio`](tb_protego.sv#L333-L347): 16-slot priority (`slot 15` $\rightarrow$ `0`) | [Author-Provided](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L269-L301) | `16/16` alternating pass/block | `16/16` priority checks passed | `16/16` priority checks passed | **PASS** | **Yes — 100% Match** (our VCS & Verilator test all `16` priority layers identically) |
| **T4** | [`run_test_write_read`](tb_protego.sv#L352-L371): 1B/2B/4B/8B + 4-beat burst (Allow/Block) | [Author-Provided](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py#L138-L185) | 0-cycle `OKAY` / blocked `SLVERR` | `9/9` allow/block size & burst checks passed | `9/9` allow/block size & burst checks passed | **PASS** | **No — Partial Scope** (our VCS & Verilator test deterministic `1B..8B` + 4-beat burst; upstream cocotb uses random lengths) |
| **T5** | [`Listing 1 DMA Allow`](tb_protego.sv#L376-L383) (`0x80FFE000` $\rightarrow$ `0x80FFD000`) | [Reconstructed 1-to-1](Protego_Paper.pdf) | `OKAY`, `dst[0]=0x2A` | `rresp=00 bresp=00 dst[0]=0x2a ft_ar=1 ft_aw=1` | `rresp=00 bresp=00 dst[0]=0x2a ft_ar=1 ft_aw=1` | **PASS** | **No — Reconstructed** (our VCS & Verilator drive `axi_io_pmp` directly without instantiating external `CVA6+iDMA`) |
| **T6** | [`Listing 1 DMA Block`](tb_protego.sv#L385-L392) (`0x80FFE000` locked `RWX=000`) | [Reconstructed 1-to-1](Protego_Paper.pdf) | Blocked, `dst[0]=0x0` | `rresp=10 mst_req.ar_valid=0 dst[0]=0x0` | `rresp=10 mst_req.ar_valid=0 dst[0]=0x0` | **PASS** | **No — Reconstructed** (without `CVA6+iDMA`, and our VCS & Verilator observe `SLVERR` vs. `DECERR` in paper prose) |

- **Simulation Totals:** `5,365,000 ps` (`5 us`), **`0` errors**, **bit-exact parity** between Synopsys VCS (`1.124 s` compile + `0.350 s` CPU sim) and Verilator (`11.811 s` build + `0.003 s` sim).

---

## 5. Detailed Synthesis Breakdown (Yosys & Design Compiler SAED 14 nm)

### 5.1 Open-Source RTL Synthesis (`Yosys 0.71+211` + `slang`)
- **Target:** `protego_top` (`axi_io_pmp`, Table I params, `read_slang` + `synth -top protego_top`)
- **Measured Cells:** `33,826` wires (`100,263` bits), **`36,006` generic cells** (`1,198` FFs + `34,808` combinational gates), `0` check problems (`113.79 s`, `241.79 MB` peak RAM).

### 5.2 ASIC Physical Synthesis (`Design Compiler O-2018.06-SP5-3`, SAED 14 nm RVT @ 700 ps / 1.4 GHz)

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
- **Synthesis Fairness Assessment:** The RTL, Table I parameterization, `700 ps` period, `30%` I/O delay budget, `-no_autoungroup` hierarchy preservation, and `kGE` normalization (`Area / ND2_1`) are **100% 1-to-1 matched** with Protego Fig. 5. **The One Non-Identical Factor:** Different standard-cell PDKs — commercial **GF 22FDX** (authors, `~38 kGE`) vs. educational **SAED 14 nm RVT** (ours, `62.04 kGE`, WNS `-0.11 ns`), where `compile_ultra` heavily upsized the `0.28 ns` combinational PMP path with `7,736` buffers/inverters.

---

## 6. Issues We Faced

1. **`cocotb` Harness Porting vs. Direct SV Simulation:**
   - The authors' `tests/test_axi_io_pmp.py` uses Python `cocotb` + `cocotbext-axi` + `tb/dut.sv` (AXI-Lite/AXI4 connector wrappers). To ensure identical execution across both **Synopsys VCS** and **Verilator** without external Python `cocotb` runtime dependencies on `BZU_Account`, we ported all 4 `test_axi_io_pmp.py` test suites (`T1`–`T4`) plus Listing 1 (`T5`–`T6`) directly into SystemVerilog (`tb_protego.sv`).
   - *Scope note:* `T2` and `T4` test deterministic `4 KiB` boundaries and `1B/2B/4B/8B` + 4-beat bursts rather than sweeping `2^12..2^54` and random lengths, and `T5`–`T6` drive `axi_io_pmp` directly without instantiating external `CVA6 + iDMA` SoC repos.
2. **Error Response Type Discrepancy (`SLVERR` vs. `DECERR`):**
   - `Protego_Paper.pdf` text describes returning `DECERR` (`2'b11`) on unauthorized transactions, whereas `src/axi_io_pmp.sv:340` configures `i_axi_err_slv` with `axi_pkg::RESP_SLVERR` (`2'b10`). Both `tests/test_axi_io_pmp.py` and our VCS/Verilator runs directly observed `SLVERR` (`2'b10`).
3. **Design Compiler `O-2018.06` `$clog2` Elaboration Error (`VER-720`):**
   - `src/common_cells/src/cf_math_pkg.sv` uses `$clog2(num_idx)` inside `idx_width()`, which Synopsys Design Compiler `O-2018.06-SP5-3` Presto rejects (`VER-720`). Creating a synthesis-only shim (`design_compiler/cf_math_pkg_dc.sv`) with an equivalent bit-shift loop resolved DC elaboration without modifying `repositories/protego-axi-iopmp/`.
4. **SAED 14 nm vs. GF 22FDX Area & Timing Upsizing at `700 ps`:**
   - Because `0.21 ns` input + `0.21 ns` output delays consume `60%` of the `700 ps` cycle, only `0.28 ns` remained for the purely combinational feed-through path (`slv_aw_*` $\rightarrow$ `i_write_pmp` $\rightarrow$ `axi_demux` $\rightarrow$ `axi_err_slv` $\rightarrow$ `slv_w_ready_o`). `compile_ultra` heavily upsized `i_write_pmp` (`46.1%`) and `i_read_pmp` (`33.3%`) with `7,736` buffers/inverters (`17.8%` of total cell area), yielding `62.04 kGE` (vs. `~38 kGE` in GF 22FDX) with `-0.11 ns` WNS.

---

## 7. Exact Scripts Used

- **Shared 1-to-1 Testbench:** [`tb_protego.sv`](tb_protego.sv)
- **Synopsys VCS (`vcs/run_vcs.sh`):** [`vcs/run_vcs.sh`](vcs/run_vcs.sh) (`vcs -full64 -sverilog +define+SYNTHESIS -timescale=1ns/1ps -top tb_protego ...`)
- **Verilator (`verilator/run_verilator.sh`):** [`verilator/run_verilator.sh`](verilator/run_verilator.sh) (`verilator --binary --timing -j 4 -DSYNTHESIS ... --top-module tb_protego`)
- **Yosys (`yosys/run_yosys.sh`):** [`yosys/run_yosys.sh`](yosys/run_yosys.sh) (`yosys -m slang`, `read_slang -DSYNTHESIS --top protego_top ...; synth -top protego_top; stat`)
- **Synopsys Design Compiler (`design_compiler/run_dc.sh`, `synth_protego.tcl`):** [`design_compiler/run_dc.sh`](design_compiler/run_dc.sh) (`700 ps` / `1.4 GHz`, `saed14rvt_base_tt0p8v25c.db`, `compile_ultra -no_autoungroup`)
