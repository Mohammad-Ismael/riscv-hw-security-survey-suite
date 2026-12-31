# Revision Roadmap — Reviewer Comments

Title: *Hardware-Assisted Sensitive Data Protection in Open-Source RISC-V Processors: A Survey and Empirical Evaluation*

## Phase A — Scope, Positioning & Architecture Selection
- [x] **Comment 1:** Remove the term "systematic survey" throughout the manuscript and position the paper as a technical survey with empirical hardware evaluation; revise relevant sections, tables, taxonomies, figures, etc. accordingly.
- [x] **Comment 2:** Do not restrict the literature coverage to edge processors; consider IoT and embedded processors as well.
- [x] **Comment 3:** Do not require existing DV environments as a mandatory inclusion criterion if we can develop our own.
- [x] **Comment 4:** Reconsider the selected architectures based on the revised scope rather than maintaining a fixed number of 12 architectures. Retained 12 primary benchmarks and added HDFI and CHERI-Crypt as partial reproductions. MEMSEC remains a supporting framework.
- [x] **Comment 5:** Consider additional architectures addressing memory encryption, authentication, replay protection, selective data protection, memory tagging, and sensitive data propagation. Added DASICS as design #15 for selective access control and documented the inconclusive MEMSEC replay experiment separately. The survey now covers 12 primary benchmarks and three partial reproductions.
- [x] **Comment 6:** Move general control-flow integrity mechanisms to the background unless their direct contribution to sensitive data protection is demonstrated; restrict the discussion of root-of-trust architectures to mechanisms directly protecting sensitive data and cryptographic keys. Adopted five pillars, moved CFI to background, and focused the RoT discussion on key delivery, permitted uses, and device identity.
- [x] **Comment 16:** Consider compiler-assisted protection mechanisms. Added RVDFI and Raft as partial reproductions under Pillar 3. The survey covers 17 designs and distinguishes compiler instrumentation from runtime support and RTL verification. The two new tests cover hardware components only.
- [x] **Comment 10:** Consider including more recent and closely related surveys in Table I. Compared nine surveys and distinguished published costs, source inspection, and independent RTL evaluation.

## Phase B — Deep Technical & Experimental Extensions
- [ ] **Comment 7:** Explain, where applicable, how sensitive data is identified, marked, tracked, protected, shared, and eventually cleared in each architecture, and include this in the comparison tables.
- [ ] **Comment 8:** Extend the existing threat model analysis to identify the trusted components, security assumptions, and protection limitations of each architecture.
- [ ] **Comment 12:** Conduct a security assessment of each architecture, at least through descriptive attack scenarios consistent with its threat model; where feasible, complement this assessment with RTL experiments demonstrating successful protection against unauthorized operations.
- [ ] **Comment 11:** Distinguish literature-reported results from our obtained experimental results.
- [ ] **Comment 13:** Extend the existing quantitative analysis to include power and energy consumption wherever available, in addition to the already reported area, performance, memory, and metadata storage overheads.

## Phase C — Synthesis, Guidelines, Figures & Polish
- [ ] **Comment 14:** Strengthen the existing architectural trade-off analysis by discussing the implications of selective versus region-based protection, protection granularity, metadata overhead, security coverage, and hardware/software complexity.
- [ ] **Comment 15:** Derive practical design guidelines and recommendations for architects selecting sensitive data protection mechanisms for different RISC-V applications.
- [ ] **Comment 9:** Improve the existing architectural figures to illustrate sensitive data movement, metadata propagation, protection boundaries, and enforcement points wherever applicable.
- [ ] **Comment 17:** Fix small text in Tables II–VI.
- [ ] **Comment 18:** Remove repetitive content.
