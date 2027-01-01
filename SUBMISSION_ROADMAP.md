# Submission roadmap and review record

**Decision** - Ready for supervisor review. Hold journal submission until the open publication checks below are complete. No acceptance prediction or accuracy guarantee is implied.

## Question to ask again after every revision

How do hardware-assisted mechanisms protect sensitive data in RISC-V edge processors, where are these mechanisms implemented in the processor/SoC architecture, how do they operate, and what architectural and implementation trade-offs arise when balancing security against PPA?

Apply this question to IoT and embedded systems as well. Follow the [18 supervisor comments](roadmap.md) where they revise the original brief. Keep the approved technical survey title and scope. Allow custom verification, require a concrete implementation and explain what is publicly inspectable. Neither an existing testbench nor a public repository proves that a system enforces its policy.

**Current answer.** A processor can check a capability, page, region or data label. An independent bus master needs its own check. A memory engine can bind ciphertext to its context, and a key manager can limit recipients. Check the destination after a denial. In the extended HDFI experiment, 186 mismatches still led to writes. In the tested Protego path, denied transfers did not reach the downstream interface. Compare cost only within the specified builds. The earlier Cheshire mappings used resized SRAM ports. Their area, power and timing remain provisional. Only the generic counts were regenerated with the corrected widths. These results do not establish energy per operation or a universal ranking.

## Original release checklist including deferred experiments

The supervisor's revised requirements govern eligibility. The scope includes embedded and IoT processors, custom tests are allowed, and the paper makes no claim of exhaustive screening. The term "eligible" below means that a mechanism can inform this survey within its stated boundary. It does not mean the mechanism passed every test.

- [x] **1. Selection.** Recheck each row against the criteria below, including exclusions and duplicate counting.
- [x] **2. Extraction.** All 17 cases have the same 12 fields in [EVIDENCE.md](EVIDENCE.md), a tracked report and test scripts. Unknown costs remain unknown. All 17 Table II rows have citations.
- [x] **3. IoT scope.** Sections I and XII connect sensor traffic, library confinement, the OS trust decision and key delivery. Table XIII gives checks for seven application needs.
- [x] **4. Comparison.** Recompute the seven paired changes, separate power from energy and retain unresolved or provisional results. See the second review pass below.
- [x] **5. Writing.** The abstract compares observed effects on the released and modified paths. It leaves provisional mapped results out of the headline claims. The introduction connects the data lifecycle to the observation point. The conclusion identifies remaining authority-transfer and erasure gaps.
- [x] **6. Critical review.** Apply the five simulated perspectives below. These are separate readings by one assistant. No external votes or acceptance decisions were obtained.
- [x] **7. Manuscript checks.** Inspect the rendered 16-page article and the journal instructions. Author declarations, publisher screening and administrative checks are separate open items below.
- [ ] **8. Tool verification.** Follow [the saved list](VCS_DC_CHECKLIST.md) in isolated workspaces. No new Synopsys run informed this revision.

### Eligibility and exclusions by case

Apply five tests to processor and subsystem designs. Require a RISC-V context, a plausible IoT or embedded use, an identified sensitive asset, a hardware implementation and public implementation evidence sufficient for inspection or directed testing. Evaluate published scope separately from the local test. A gateway application can be an engineering judgment even when the paper did not evaluate a particular gateway. See the linked matrix for sources and measurement boundaries.

| Case | Embedded use and asset | Decision and limit |
|---|---|---|
| Servas! | Gateway enclave data on CVA6 | Include context generation. Exclude the provisional memory engine from comparative overheads. |
| SPEAR-V | CVA6 gateway page ownership | Include page tags. Do not infer a delivered exception from a timeout. |
| Cheshire | Gateway processor memory regions | Include only the selected CVA6 PMP path. Do not credit PMP with filtering DMA. |
| DASICS | NutShell library buffers | Include the range checker as partial. No full pipeline enforcement claim. |
| CHERIoT | Ibex microcontroller object references | Include bounds and revocation. No reproduction of the published application workload. |
| Donky | CVA6 gateway page domains | Include key checks. Bare-metal stores do not test the Linux runtime. |
| Protego | DMA buffers on a RISC-V SoC | Include the bus filter as a subsystem. The interface itself is ISA-independent. |
| CHERI-Crypt | Capability-protected enclave data | Include partial execution. No proof of secrecy or replay resistance. |
| D-RI5CY | RI5CY controller register and byte tags | Include propagation and violation reporting. The observed write prevents a suppression claim. |
| HDFI | Rocket word-level access checks | Include a partial core test. A mismatch flag did not prevent writeback. |
| RVDFI | Instrumented gateway writer checks | Include the pruning buffer as partial. Exclude application-level enforcement claims. |
| Raft | Instrumented RISC-V software on a gateway | Include register update logic as partial. No sink or compiler verification. |
| OpenTitan | Device key delivery | Include the key path. Keep the Ibex benchmark separate. |
| Caliptra | Key use in an embedded root of trust | Include client permissions. Controller synthesis does not measure the Key Vault. |
| FTR-SE | RISC-V subsystem identity | Include the digital response path only. No physical uniqueness claim. |
| CellIFT | Verification of RISC-V processor signals | Evaluation tool only. Instrumentation is not a deployed defense. |
| JARVIS | RISC-V FPGA leakage experiments | Evaluation platform only. The available netlist and idle checks do not demonstrate resistance. |

Each design counts once. Multiple tests, hardware revisions, a specification and an associated paper do not create separate entries. Exclude MEMSEC as a standalone RISC-V case, while retaining the supporting replay experiment. Exclude unrelated pure software, attack-only, conceptual and server-only work from the hardware cohort. Retain background citations separately. The complete historical candidate pool is unknown.

### Retrospective selection audit

This is a check of the retained literature and public artifacts, not a database search log. Start with the named cases in Table II, match each to its [evidence record](EVIDENCE.md) and linked benchmark, then apply the five criteria above. Use the source description to identify the intended policy and the harness to identify the actual observable. Preserve a case when a test fails. Mark unsupported lifecycle claims NR. Use NA only where the question does not apply.

| Candidate or evidence | Decision in this revision | Reason |
|---|---|---|
| [Keystone security monitor](https://docs.keystone-enclave.org/en/latest/Security-Monitor/) | Relevant alternative outside this sample | The monitor programs PMP regions for enclaves. The suite tests the PMP interface in Cheshire but does not run Keystone's monitor or its transitions. This is a coverage gap. No Keystone result can be inferred. |
| [MEMSEC](benchmarks_1to1/memsec_replay/result.md) | Supporting framework | The isolated replay harness does not supply an independent RISC-V processor case. The observation remains inconclusive. |
| [OpenTitan](benchmarks_1to1/opentitan/result.md) | One case with separate scopes | The Ibex configuration comparison does not price the key delivery controller. |
| [FTR-SE](benchmarks_1to1/ftr_se/result.md) | One subsystem | The digital identity implementation does not constitute a second independently evaluated system. |
| [CellIFT](benchmarks_1to1/cellift/result.md) and [JARVIS](benchmarks_1to1/jarvis/result.md) | Two evaluation cases outside the 15 protection designs | Dependency analysis and idle netlist checks cannot establish deployed prevention. |
| Ten reviews in Table I | Context only | Secondary sources compare prior coverage. They do not add hardware cases. |

The sample favors inspectable interfaces. It can underrepresent monitor software, closed hardware, full applications and physical leakage testing. Original database hit counts, rejected titles and search dates cannot be recovered from this record. The Keystone comparison is a retrospective scope check, not a claim about the original selection process.

### Stage 2 literature decisions

These five additions inform the comparison without changing the 17 tested cases, five pillars or experimental results. The literature check was targeted. An unverified repository is not evidence that no implementation exists.

| Work | Role in the paper | Decision |
|---|---|---|
| [Cetin and Bozkir](https://doi.org/10.1109/ICHORA69329.2026.11537069) | Tenth survey in Table I | The review compares isolation architectures, trusted components and benchmark overhead. Our tests separately observe whether a denial prevents an effect. |
| [Tain et al.](https://doi.org/10.1007/s10836-025-06169-3) | Verification methodology | The focus is processor verification methods rather than selection of a protection mechanism. |
| [Mishra et al., PACE](https://www.mdpi.com/2674-0729/5/3/25) | Memory encryption and cache placement | The data availability statement offers code on request. No public build was verified. |
| [Cunha et al.](https://arxiv.org/abs/2602.05002) | Worst-case delay in industrial controllers | The paper announces an artifact release. We did not verify a corresponding build of the compared checkers. |
| [Noori and Shepherd](https://arxiv.org/abs/2611.08380v2) | Sensor authenticity and freshness | The NEORV32 base processor is public. We did not verify a public build of the SensorGuard-RV extensions. |

Table IV credits design capabilities separately from tested behavior. The new data-flow column includes conditional tag, writer and sink policies and CellIFT analysis. The five rows below the divider are partial reproductions. HDFI depends on checked loads, CHERI-Crypt protects bounded enclave regions and external traffic, and DASICS checks library ranges. RVDFI and Raft require compiler support. See Tables VII and XI for the limits of each test.

### Latest eight-item revision

- [x] 1. Clarify case selection, exclusions and retrospective limits in Section II and this record.
- [x] 2. Remove provisional Cheshire numbers from the abstract and avoid inferring the cost of PMP from earlier mappings.
- [x] 3. Add the six baseline comparisons to Table VII, panel B. Preserve the observed CellIFT imprecision.
- [x] 4. Separate feature comparisons, configuration comparisons, instrumentation and subsystem boundaries. Recalculate seven power changes.
- [x] 5. Specify buffer and energy checks for battery nodes, interrupt and denial timing for industrial controllers, and peripheral and key ownership checks for gateways.
- [x] 6. Revisit comments 6, 11, 13, 17 and 18. Remove the two general control-flow columns, label experimental changes, specify the energy denominator, enlarge Tables II?VI and consolidate repeated outcomes.
- [x] 7. Review English, abbreviations, reference resolution and page layout. Check the 199-word abstract, 50 cited sources, 13 tables, three figures and 16 pages including references.
- [x] 8. Review all 18 comments again. The revised claims support a scoped technical survey. The article cannot establish exhaustive coverage, native CellIFT precision, full-system enforcement or energy per workload. Retain author checks and deferred experiments separately.

### Five simulated reviewer perspectives

| Perspective | Strongest objection | Resolution and remaining judgment |
|---|---|---|
| Survey methodology | An evaluation platform is not interchangeable with a processor defense. | The abstract separates 15 designs from two evaluation platforms. The inclusion record distinguishes subsystem tests. Adequate for a technical survey, insufficient for a systematic review. |
| Security | An alert or successful completion can hide an unauthorized effect. | Figure 3 and Tables V, VII and XI distinguish a signal from a committed effect. More work would be needed to claim complete system security. |
| Quantitative evaluation | Common synthesis tools do not create equivalent workloads. | Table III labels score reductions. Table XII and Section XI describe baselines, constraints and missing activity. No meaningful cross-design power ranking is supported. |
| IoT architecture | A deployment label alone does not establish fitness. | Section XII works through peripheral access, a decoder and an untrusted OS. The choices require workload-specific deadlines and energy checks. |
| Reproducibility and presentation | Prior tests differed in scope and Table II lacked provenance. | The table cites all 17 rows, the reports distinguish earlier and revised tests, and the rendered pages were inspected. Further checks and author sign-off remain outstanding. |

### Rendered page inspection

An isolated LaTeX build produced 16 pages including references. The repository tracks both the PDF and its source. All fonts were embedded. No unresolved references or overfull boxes remained.

| Pages | Visual review |
|---|---|
| 1-3 | Title, author footnote, single-paragraph abstract, Table I and method |
| 4-5 | All three architectural figures, arrow endpoints, color contrast, metadata paths and corrected HDFI extended-test label |
| 5-7 | All Table II citations link to references on pages 15-16. Table III distinguishes score drops from overhead. Checked architectural descriptions and the NA and NR legend. |
| 8-9 | Tables IV-VII, 17-case matrix, legend, equation, simulator columns, timing signs and both panels of Table VII |
| 10-13 | Tables VIII-XI, evidence codes, row boundaries, scenarios, and application analysis |
| 14 | Tables XII and XIII together on one page before the conclusion |
| 15-16 | Open questions, conclusion, tool disclosure, bibliography order, wrapping and final-column balance |

## Pass 1 - Scope, contribution and selection

- [x] Revisit comments 1-6, 10 and 16. Compare ten surveys in Table I. Explain scope, exclusions and custom tests in Section II. Keep general control flow in the background and analyze key handling within roots of trust.
- [x] Separate 15 processor or subsystem cases from two evaluation platforms. Identify the FTR-SE host subsystem separately from the digital block tested. Keep MEMSEC outside the 17 cases.
- [x] Treat the 12 primary benchmarks and five partial reproductions as a separate grouping by experiment. Use the same [12 attributes](EVIDENCE.md) for all 17 cases, including software, deployment constraints, source links and reproducibility limits.
- [x] Retain five pillars and explain their relationship to architecture and the data path in Figures 1-3 (comment 9).
- [x] State the missing screening history. Do not reconstruct dates, hit counts or completeness from the final references.

**Reviewer finding.** The paper can support a mechanism comparison. It cannot support claims about the prevalence of a defense or an exhaustive search. The strongest contribution is the connection between policy, observation point and actual effect.

## Pass 2 - Experimental evidence and numerical comparisons

- [x] Revisit comments 7, 8, 11 and 12. Tables VIII-XI cover 102 lifecycle entries, 51 trust assessments and 17 scenarios. The lifecycle split is 41 with experiments, 42 supported only by publications or inspection, 12 unresolved and seven outside scope.
- [x] Keep publication, implementation and experimental evidence distinct. Check selected published values and record source locators. Preserve the CHERIoT and SPEAR-V reported percentages alongside arithmetic discrepancies.
- [x] Inspect 26 area, 26 timing and 26 power reports. Link them in the evidence matrix. Use minimum printed slack and 310.8 square micrometers per kGE. Recalculate all seven paired power changes. Do not average dissimilar boundaries.
- [x] Address comments 13-15 in Sections X-XII. Explain why a common clock constraint is insufficient for matched throughput. Preserve interface energy per byte separately from estimated power. Include an IoT buffer example and selection checks.
- [x] Flag unexplained results, including the JARVIS power conflict, Servas! tweak mismatch, FTR-SE decode discrepancy, SPEAR-V timeouts, RVDFI invalidation discrepancy, CHERI-Crypt initialization dependence and inconclusive replay test. Keep provisional mappings separate.
- [ ] Follow [VCS and DC checks](VCS_DC_CHECKLIST.md). Do not claim extended cross-simulator agreement or validated provisional mappings until supported. These follow-ups affect the strength of claims, not the journal's formatting requirements.

**Reviewer finding.** Directed tests establish local outcomes. They cannot demonstrate whole-system security, full compiler correctness, erasure of every copy or measured energy per workload. The comparisons remain useful within the stated limits.

## Pass 3 - Writing, layout and publication checks

- [x] Revisit comments 17 and 18. Keep Tables II-VI unscaled, consolidate overlapping tables, remove repeated procedures and link detailed records. Preserve the original benchmark artifacts.
- [x] Check the [journal instructions](https://ieee-iotj.org/guidelines-for-authors/) and [IEEE disclosure policy](https://journals.ieeeauthorcenter.ieee.org/become-an-ieee-journal-author/publishing-%20ethics/guidelines-and-policies/submission-and-peer-review-policies/). Use IEEE double columns, one 150-250 word abstract without citations or displayed math, IEEE bibliography style and a tool-specific acknowledgment.
- [x] Remove placeholder submission dates. Use the [department listing](https://www.birzeit.edu/en/faculty-staff/ayman-hroub) and public institutional record for affiliation context.
- [x] Check draft-mode pagination including references, table order, three figures, citation resolution, local paths and overflow warnings. Current build uses 16 pages. This is the authors' ceiling, not the journal's free allowance.
- [x] Inspect all 16 rendered pages, including 13 tables and three figures. Recheck affected pages after layout changes.
- [ ] Authors confirm current affiliation, membership grades, corresponding author and contact, author order, funding, disclosure completeness and approval of claims. Verify identifiers and declarations in the submission portal.
- [x] Complete the [local overlap and publication rights review](PUBLICATION_REVIEW.md) for the manuscript and inventory repository material separately.
- [ ] Authors confirm originality and exclusive submission. Current files use [publication links](PUBLICATIONS.md) and [verified summaries](PUBLICATION_REVIEW.md). Review historical distribution and any additional tool outputs with the institution.
- [ ] Confirm budget for mandatory overlength charges. The posted rate is USD 175 per published page beyond eight, or USD 1,400 if the published version has 16 pages. Recheck the rate and final typeset count.

**Reviewer finding.** The source meets the tested length and structure checks. Author declarations and publisher proofs remain open. These three passes are self-reviews, not independent external peer reviews.

## Repository release gates

- [x] Record the [17-case licensing inventory](THIRD_PARTY_NOTICES.md), attribution notices and component license copies. Preserve the existing evidence.
- [x] Reconcile the [experiment checklist](VCS_DC_CHECKLIST.md) with the six variant comparisons and four DC follow-ups. These are pending experiments.
- [ ] Authors and institution resolve the inventory's ownership, third-party and report permissions before a public release archive.
- [ ] Repository owner confirms credential rotation and authenticated access before publishing. Never include credentials in the remote URL, scripts or release files.

## Repeat before release

Read the question again. For each changed claim identify the asset, actor, check, observable effect, baseline and evidence. If any of these are missing, qualify the claim or withhold it. Recheck the linked records, all 18 comments, references, page count and journal instructions. Compare the shared files against the published Git commit and Overleaf after each sync. Keep this roadmap and benchmark data on GitHub only.
