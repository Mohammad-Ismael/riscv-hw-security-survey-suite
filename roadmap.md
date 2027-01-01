# Supervisor revision checklist

*Hardware-Assisted Sensitive Data Protection in Open-Source RISC-V Processors: A Survey and Empirical Evaluation*

**18 of 18 complete** | **Ready for supervisor review**

See the [submission roadmap](SUBMISSION_ROADMAP.md) for the three review passes and remaining publication checks. After each approved revision, check the manuscript and run draft-mode TeX and BibTeX checks without generating PDFs. Record the change and verification, update the count and mark the comment complete. Record the commit once published. Keep partial work unchecked.

## The 18 supervisor comments

- [x] **1.** Remove the term "systematic survey" throughout the manuscript and position the paper as a technical survey with empirical hardware evaluation. Revise relevant sections, tables, taxonomies, figures, etc. accordingly. `712d98a`
- [x] **2.** Do not restrict the literature coverage to edge processors. Consider IoT and embedded processors as well. `db6dbb5`
- [x] **3.** Do not require existing DV environments as a mandatory inclusion criterion if we can develop our own. `635c996`
- [x] **4.** Reconsider the selected architectures based on the revised scope rather than maintaining a fixed number of 12 architectures. Retained 12 primary benchmarks and added HDFI and CHERI-Crypt as partial reproductions. MEMSEC remains a supporting framework. `934d887`
- [x] **5.** Consider additional architectures addressing memory encryption, authentication, replay protection, selective data protection, memory tagging, and sensitive data propagation. Added DASICS as design #15 for selective access control and documented the inconclusive MEMSEC replay experiment separately. `8d397a7`
- [x] **6.** Move general control-flow integrity mechanisms to the background unless their direct contribution to sensitive data protection is demonstrated. Restrict the discussion of root-of-trust architectures to mechanisms directly protecting sensitive data and cryptographic keys. Adopted five pillars, moved CFI to background, and focused the RoT discussion on key delivery, permitted uses, and device identity. `2c2dca1`
- [x] **7.** Explain, where applicable, how sensitive data is identified, marked, tracked, protected, shared, and eventually cleared in each architecture, and include this in the comparison tables.
  - **Verified.** Integrated all 102 assessments across 17 designs into Tables VIII and IX. Compiled the 17-page manuscript and checked both tables.
- [x] **8.** Extend the existing threat model analysis to identify the trusted components, security assumptions, and protection limitations of each architecture.
  - **Verified locally.** Table X covers 51 assessments across 17 designs. Revised Tables II and IV and qualified the OpenTitan clearing entry in Table IX. Draft-mode TeX and BibTeX checks passed without PDF generation.
- [x] **9.** Improve the existing architectural figures to illustrate sensitive data movement, metadata propagation, protection boundaries, and enforcement points wherever applicable.
  - **Verified locally.** Redrew Figures 1–3 in TikZ, separating CPU, DMA and key paths, mapping the five pillars to assets and controls, and distinguishing tag checks from writeback suppression. Inspected standalone figure previews and checked numbering, references and draft-mode TeX/BibTeX without PDF output.
- [x] **10.** Consider including more recent and closely related surveys in Table I. Compared ten surveys after the Stage 2 update. Distinguished published costs, source inspection and independent RTL evaluation.
- [x] **11.** Distinguish literature-reported results from our obtained experimental results.
  - **Verified locally.** Separated published, repository, experimental and derived results. Revised Tables II, III and V–VII, documented conflicting measurements and removed an unsupported citation. Draft-mode TeX and BibTeX checks passed without PDF output.
- [x] **12.** Conduct a security assessment of each architecture, at least through descriptive attack scenarios consistent with its threat model. Where feasible, complement this assessment with RTL experiments demonstrating successful protection against unauthorized operations.
  - **Verified locally.** Table XI compares 17 scenarios with observed responses. Matched VCS and Verilator traces for the Cheshire PMP, Caliptra Key Vault and OpenTitan DPE sideload controller. Updated lifecycle evidence counts and checked TeX and BibTeX in draft mode without PDF output.
- [x] **13.** Extend the existing quantitative analysis to include power and energy consumption wherever available, in addition to the already reported area, performance, memory, and metadata storage overheads.
  - **Verified locally.** Table XII separates published evidence from archived synthesis estimates for 17 designs. Checked seven paired changes, documented conflicting JARVIS totals and limited energy reporting to supported evidence. Draft-mode TeX and BibTeX passed without PDF generation.
- [x] **14.** Strengthen the existing architectural trade-off analysis by discussing the implications of selective versus region-based protection, protection granularity, metadata overhead, security coverage, and hardware/software complexity.
  - **Verified locally.** Rewrote the analysis around six dimensions with examples from all 17 designs, including paired area and power estimates and timing limitations. Draft-mode TeX and BibTeX passed without PDF output.
- [x] **15.** Derive practical design guidelines and recommendations for architects selecting sensitive data protection mechanisms for different RISC-V applications.
  - **Verified locally.** Table XIII maps seven application needs to candidate mechanisms and deployment checks. Added guidance on trust boundaries, target feasibility and enforcement outcomes. `87484a4` Draft-mode TeX and BibTeX passed without PDF generation.
- [x] **16.** Consider compiler-assisted protection mechanisms. Added RVDFI and Raft as partial reproductions under Pillar 3. The survey covers 17 designs and distinguishes compiler instrumentation from runtime support and RTL verification. The two new tests cover hardware components only. `00fa4f4`
- [x] **17.** Fix small text in Tables II–VI.
  - **Verified locally.** Tables II through VI use unscaled footnote-size type. Table II continues in a second panel with repeated design names. Cell contents, citations, links and numbering match the published version. Draft-mode TeX and BibTeX passed without PDF generation. `abced73`
- [x] **18.** Remove repetitive content.
  - **Verified locally.** Condensed the research question, selection criteria, section guide, table introductions, test explanations and conclusion. Preserved citations, links, figures, tables and standalone legends.

## Supervisor review readiness

Reviewed the Comment 18 revision against all 18 requests using published revision `abced73` as the baseline.

- **1 through 6 and 16.** Checked the title, technical survey scope, custom verification option, selection of 12 primary designs and five partial reproductions, supporting MEMSEC experiment, five pillars, compiler assistance and limits on CFI and root-of-trust coverage.
- **7 through 12.** Checked lifecycle, trust and scenario coverage for all 17 designs, three architectural figures, ten related surveys, evidence attribution and the three additional RTL observations.
- **13 through 15.** Checked power and energy coverage, six trade-off dimensions and guidance for seven application needs.
- **17 and 18.** Tables II through VI retain unscaled type. Draft-mode TeX and BibTeX passed with all 13 tables numbered, no unresolved references and no overfull boxes. No PDF was generated.

Published Comment 18 in `8f7e2c2`. All nine Overleaf files matched the GitHub manuscript at verification.
