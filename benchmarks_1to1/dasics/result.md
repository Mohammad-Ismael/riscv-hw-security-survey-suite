# DASICS (#15) - partial reproduction

The [NutShell-DASICS source](https://github.com/DASICS-ICT/NutShell-DASICS/tree/edea2d355a299afc0c99fbbf86b2ad9ea72a0fec) and [white paper](https://arxiv.org/abs/2310.06435) (v1.1.0.1, pp. 9-11) establish the implementation context. Only the white paper was reviewed in full. The checker implements selective load/store permissions.

Start with the [Linux guide](LINUX.md), [launcher](reproduce.sh), [checker](verify.py) and [fresh observations](linux-observations.txt). The white paper describes revocation on return on pp. 7-8 and lists NutShell on p. 16. The pinned [checker source](https://github.com/DASICS-ICT/NutShell-DASICS/blob/edea2d355a299afc0c99fbbf86b2ad9ea72a0fec/src/main/scala/nutcore/backend/fu/Dasics.scala#L75-L133) uses inclusive lower and exclusive upper bounds. Each operation can be granted by any matching valid entry. Trusted code or a disabled policy bypasses the library restriction.

The Linux rerun matched the RTL digest, both simulation totals and the complete Yosys primitive counts. Yosys reported zero problems in both checks. Each Verilator build flagged seven unconnected CSR interface pins. The tests check denial and four load/store faults, without testing jump checks or CSR reporting.

For manual generation, run bash generate.sh with the pinned checkout in ../../repositories/dasics/repo and its difftest submodule initialized. The BZU script uses JDK 17, Mill 0.11.7 and firtool 1.62.0 to generate the in-order RV64 Pynq design. It extracts DasicsChecker verbatim from Top.v. Measured dut.v SHA-256 was 34179baab60e1d29cf1aba7081e46db7d26e1c5333a9e0ef97b878ba0212a1f8.

| Command | Observed result |
| --- | --- |
| bash vcs/run_vcs.sh | VCS T-2022.06-SP2 PASS 1100 checker vectors |
| bash verilator/run_verilator.sh | Verilator 5.055 PASS 1100 checker vectors |
| bash yosys/run_yosys.sh | Yosys 0.71+211, 19,130 generic cells |
| bash design_compiler/run_dc.sh | DC O-2018.06-SP5-3, 8,415 cells |

Both simulators ran the same [testbench](tb.sv). Each privilege mode (U and S) had 550 checks across 16 slots, read/write permissions, address boundaries, invalid slots and six control cases. The fixture directly connects combinational permission signals. Pipeline, operating system and FPGA behavior remain outside the test.

The [VCS summary](vcs/SUMMARY.md) and [Verilator log](verilator/sim.log) both show 1,100 passes. The [Verilator rerun](verilator/recheck.log) reproduced that count. See also the [Yosys statistics](yosys/yosys.log).

## Additional checks in Verilator 5.055

Run [bash verilator/run_extended.sh](verilator/run_extended.sh) after generation in a scratch copy. The [separate testbench](tb_extended.sv) uses the same generated checker. [All 2,496 additional vectors passed](verilator/extended.log), giving 3,596 checks in Verilator. VCS coverage remains 1,100.

| Scenario | Checks | Expected behavior observed |
|---|---:|---|
| Overlap and boundaries | 2,048 | Two half-open ranges share addresses 0x4080 through 0x40ff. Across 64 validity and permission combinations, either valid entry could grant an operation. Invalid entries contributed no permissions. |
| Independent privilege controls | 128 | With distinct user and supervisor PC ranges, both modes followed their own enable bit and range across all four enable masks. |
| Configuration changes | 320 | Each of 16 slots in each mode went through read/write, read-only, write-only, invalid and restored states. Loads and stores followed each change. |

Each probe checks denial and all four privilege-specific load/store fault outputs. Direct configuration changes do not exercise automatic release on return, CSR writes or pipeline suppression.

## Standalone checker estimates

SAED 14 nm RVT, TT 0.8 V, 25 C

- [Area](design_compiler/area_hier.rpt) 2763.900036 um^2 / 310.8 = 8.893 kGE.
- [Timing](design_compiler/timing.rpt) 3.43 ns from io_isu_addr[1] to io_isu_PermitLibLoad. Slack +16.57 ns against a 20 ns input-to-output constraint. The module has no clock.
- [Power](design_compiler/power.rpt) vectorless estimate of 3.7221 mW dynamic and 809.2978 nW leakage. The report lists 3.7228 mW on its total row, which we use directly rather than summing rounded components.

These are standalone checker costs. No matched whole-core baseline was established.
