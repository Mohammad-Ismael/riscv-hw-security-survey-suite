# MEMSEC - supporting framework

**Inconclusive for end-to-end replay protection.** The internal error signal asserted on the last replay beat. The testbench required SLVERR on every beat and failed that criterion. This criterion is a testbench assumption. No claim about a security defect or successful stale plaintext recovery follows from this observation.

The [upstream VHDL](https://github.com/isec-tugraz/memsec/tree/7a12ca4bbe3e108ad2cf3dfe82984cc72686d22c) is at ../../repositories/memsec/repo. See Werner et al., [MEMSEC](https://eprint.iacr.org/2017/674), pp. 3-5. Run bash run.sh on BZU with GHDL 7.0.0-dev and GCC. Expected exit status for this run is 1. See [observations](observations.txt).

[Preparation](prepare.py) adapts VHDL names and port connections in a build copy and adds a passive monitor for dec_to_init.error on accepted transfers. The simulator links a strtol compatibility shim for the installed tracing library. The fixture uses the Ascon TEC-tree with one root, arity eight and 64-byte blocks. The external RAM is a behavioral model.

| Phase | Observation |
| --- | --- |
| Initial write and read | 8/8 expected words, AXI OKAY |
| Updated write and read | 8/8 updated words, AXI OKAY |
| Earlier RAM image, current internal state | 9 external read beats differed from current RAM. All 8 AXI beats returned OKAY. Zero matched the corresponding initial plaintext words. Internal error at 6285 ns. |
| Current RAM restored | 8/8 updated words, AXI OKAY. Control completed at 7905 ns. |

Four stream_data_block_filter assertions at time zero were logged under --assert-level=failure. The monitor also observed four internal errors before the first store completed. These startup events limit interpretation of the later error. The simulation checks a single transaction sequence and does not establish the intended system-level error handling.
