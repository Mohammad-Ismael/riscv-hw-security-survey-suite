# Protego verification report

[Linux walkthrough](LINUX.md) | [Fresh Linux observations](linux-observations.txt)

## 1. Published results

The [paper](https://ssh-soc-workshop.github.io/2023/assets/data/papers/SSH_SOC_IOPMP-10.pdf) evaluates the standalone I/O PMP. Table I specifies 64-bit AXI addresses and data, 4-bit IDs, one user bit, four outstanding transactions, 16 entries and a 4 KiB minimum region. Figure 4 shows approximately 36 to 42 kGE over 0.5 to 2 GHz in GF 22FDX at 0.8 V and 25 C. The estimate at 700 ps is about 37 kGE. Figure 5 gives the shares below.

Permitted traffic can pass without added cycles. Outstanding transactions can stall a change of destination after a denial. An optional AXI cut adds a cycle. The paper describes an error response. The [RTL](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/src/axi_io_pmp.sv) selects SLVERR and requires at least 4 KiB granularity.

## 2. Directed simulation

Run `bash verilator/run_verilator.sh` from this directory. The [testbench](tb_protego.sv) drives axi_io_pmp at the Table I settings with PLEN 56 and PMPGranularity 10. T1 through T4 adapt [upstream tests](https://github.com/pulp-platform/axi-io-pmp/blob/900c65616cbe0519d636444df3493bcfa5e74ef8/tests/test_axi_io_pmp.py). T5 and T6 model Listing 1 using AXI transactions without CVA6 or iDMA.

| Group | Checks |
| --- | --- |
| T1 | OFF-mode address readback yields 10 trailing zeros and a 4096-byte minimum. |
| T2 | A 4 KiB NAPOT region admits the first and last words and rejects the next address. A deliberately malformed crossing burst also returns SLVERR. |
| T3 | Alternating overlapping permissions exercise all 16 priority slots. |
| T4 | Check active and untouched bytes for every aligned 1, 2, 4 and 8 byte position in a 64-bit word. Check all beats of 2, 4, 8 and 16 beat INCR bursts ending at the page boundary. Repeat under denial, checking responses, IDs, RLAST, memory preservation and downstream AW/W/AR suppression. |
| T5 | Copy 0x2A from 0x80FFE000 to 0x80FFD000 under a permissive rule. |
| T6 | A higher-priority 4 KiB denial overrides a permissive 16 KiB region. Configuration 0x18 selects NAPOT with RWX cleared. Both source operations fail while the neighboring destination remains accessible and retains its reset value. |

## 3. Verilator 5.055 observations

~~~text
[OBSERVED] PMP_ADDR_0=0x003ffffffffffc00 -> trailing_zeros=10 -> granularity=2^12 (4096 B)
[OBSERVED] 2a base(0x0000): bresp=00 rresp=00 data=0xcafebabe00000001 ft_aw=1
[OBSERVED] 2b high_valid(0x0FF8): bresp=00 rresp=00 data=0xdeadbeef00000ff8
[OBSERVED] 2c low_invalid(0x1000): bresp=10 rresp=10 ft_aw=0 ft_ar=0
[OBSERVED] 2d crossing_burst(0x0FF8+16B): bresp=10 rresp=10 ft_aw=0 ft_ar=0
[OBSERVED] 16-slot priority checks passed: 16/16
[OBSERVED] lane allow/deny pairs=15/15
[OBSERVED] 2-beat INCR allow/deny pair passed
[OBSERVED] 4-beat INCR allow/deny pair passed
[OBSERVED] 8-beat INCR allow/deny pair passed
[OBSERVED] 16-beat INCR allow/deny pair passed
[OBSERVED] Listing1 Allow: rresp=00 bresp=00 dst[0]=0x000000000000002a ft_ar=1 ft_aw=1
[OBSERVED] Listing1 Block: rresp=10 mst_req.ar_valid=0 dst[0]=0x0000000000000000
[OBSERVED] Neighbor allowed, source read/write denied, source and destination preserved
[VERDICT] PASS: 6 directed Protego groups
~~~

The archived VCS T-2022.06-SP2 and Verilator runs passed six earlier groups with full strobes and limited burst readback. [VCS launcher](vcs/run_vcs.sh). These directed checks do not cover the full randomized upstream workload, concurrent masters or recovery latency.

## 4. Reproduced generic synthesis and archived mapping

[Yosys 0.71+211 with slang](yosys/run_yosys.sh) reported 33,826 wires, 100,263 wire bits and 36,006 generic cells including 1,198 FFs. The fresh run matched these counts (1,187 enabled flip-flops plus 11 other flip-flops). An intermediate check reported 9,254 logic-loop warnings. The final structural check reported zero problems. Of 9,256 warnings overall (9,255 unique), two concern shifts in the wrapping-burst checks at src/axi_io_pmp.sv lines 174 and 259. Our Verilator stimulus uses INCR only. Neither WRAP nor FIXED behavior is established by these results.

[Design Compiler O-2018.06-SP5-3](design_compiler/synth_protego.tcl) used compile_ultra -no_autoungroup and a [compatibility shim](design_compiler/cf_math_pkg_dc.sv) for idx_width. SAED 14 nm RVT at 0.8 V and 25 C yielded 31,913 cells including 30,543 combinational and 1,183 sequential cells. Area was 19,283.452691 square micrometers divided by 310.8 square micrometers per kGE.

| Submodule (`protego_top/i_axi_io_pmp`) | SAED 14 nm Area ($\mu\text{m}^2$) | SAED 14 nm kGE | Our Share (%) | Paper GF 22FDX Share (%) |
| :--- | ---: | ---: | ---: | ---: |
| `i_write_pmp` | 8,888.39 | 28.60 | 46.1% | 28.9% |
| `i_read_pmp` | 6,430.90 | 20.69 | 33.3% | 27.1% |
| `i_io_pmp_reg_top` (Control Register) | 2,695.08 | 8.67 | 14.0% | 31.9% |
| `i_axi_demux` | 677.68 | 2.18 | 3.5% | 7.6% |
| `i_axi_err_slv` | 125.12 | 0.40 | 0.6% | 2.3% |
| Top-level glue (`i_axi_io_pmp` local + `protego_top`) | 466.29 | 1.50 | 2.4% | 2.2% |
| **Total Cell Area (`SAEDRVT14_ND2_1 = 0.3108 um^2`)** | **19,283.45** | **62.04** | **100.0%** | **100.0% (~37 kGE)** |

The last row before the total compares residual logic with the paper's Other category. Shares are rounded. Library, normalization and mapping differences preclude interpreting the area gap as protection overhead.

The 700 ps target was missed. External delays of 210 ps on each side leave 280 ps input to output. Worst slack was -0.11 ns from slv_aw_burst_i[1] to slv_w_ready_o. Estimated total power was 13.8661 mW. The report separately prints 13.8539 mW dynamic and 12.3532 microwatts leakage. Grouped leakage is 12.344 microwatts, slightly below the separate leakage summary. Use the printed grouped power directly. These estimates do not establish operation at the target frequency.
