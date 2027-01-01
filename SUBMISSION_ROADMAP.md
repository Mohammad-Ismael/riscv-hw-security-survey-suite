# Submission roadmap and review record

**Decision** - Ready for supervisor review. Hold journal submission until the open publication checks below are complete. No acceptance prediction or accuracy guarantee is implied.

## Question to ask again after every revision

How do hardware-assisted mechanisms protect sensitive data in RISC-V edge processors, where are these mechanisms implemented in the processor/SoC architecture, how do they operate, and what architectural and implementation trade-offs arise when balancing security against PPA?

Apply this question to IoT and embedded systems as well. Follow the [18 supervisor comments](roadmap.md) where they revise the original brief. Keep the approved technical survey title and scope. Allow custom verification, require a concrete implementation and explain what is publicly inspectable. Neither an existing testbench nor a public repository proves that a system enforces its policy.

**Current answer.** A processor can check a capability, page, region or data label. An independent bus master needs its own check. A memory engine can bind ciphertext to its context, and a key manager can limit recipients. Check the destination after a denial. In the extended HDFI experiment, 186 mismatches still led to writes. In the tested Protego path, denied transfers did not reach the downstream interface. Compare cost only within the specified builds. The eight-entry Cheshire configuration cost 6.42% more mapped logic area and 0.44% more estimated power but missed the 200 MHz target. These results do not establish energy per operation or a universal ranking.

## Pass 1 - Scope, contribution and selection

- [x] Revisit comments 1-6, 10 and 16. Compare nine surveys in Table I. Explain scope, exclusions and custom tests in Section II. Keep general control flow in the background and analyze key handling within roots of trust.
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
- [ ] When licensed, follow [VCS and DC checks](VCS_DC_CHECKLIST.md). Do not claim extended cross-simulator agreement or validated provisional mappings until supported. These follow-ups affect the strength of claims, not the journal's formatting requirements.

**Reviewer finding.** Directed tests establish local outcomes. They cannot demonstrate whole-system security, full compiler correctness, erasure of every copy or measured energy per workload. The comparisons remain useful within the stated limits.

## Pass 3 - Writing, layout and publication checks

- [x] Revisit comments 17 and 18. Keep Tables II-VI unscaled, consolidate overlapping tables, remove repeated procedures and link detailed records. Preserve the original benchmark artifacts.
- [x] Check the [journal instructions](https://ieee-iotj.org/guidelines-for-authors/) and [IEEE disclosure policy](https://journals.ieeeauthorcenter.ieee.org/become-an-ieee-journal-author/publishing-%20ethics/guidelines-and-policies/submission-and-peer-review-policies/). Use IEEE double columns, one 150-250 word abstract without citations or displayed math, IEEE bibliography style and a tool-specific acknowledgment.
- [x] Remove placeholder submission dates. Use the [department listing](https://www.birzeit.edu/en/faculty-staff/ayman-hroub) and public institutional record for affiliation context.
- [x] Check draft-mode pagination including references, table order, three figures, citation resolution, local paths and overflow warnings. Current build uses 16 pages. This is the authors' ceiling, not the journal's free allowance.
- [ ] Inspect the final rendered submission at actual size, especially figure arrows, table wraps, whitespace, link contrast and final bibliography. Draft-mode layout checks do not substitute for this inspection.
- [ ] Authors confirm current affiliation, membership grades, corresponding author and contact, author order, funding, disclosure completeness and approval of claims. Verify identifiers and declarations in the submission portal.
- [ ] Check originality, overlap with the authors' previous publications and thesis, third-party rights (including repository copies), and absence of simultaneous submission. No independent similarity report was obtained.
- [ ] Confirm budget for mandatory overlength charges. The posted rate is USD 175 per published page beyond eight, or USD 1,400 if the published version has 16 pages. Recheck the rate and final typeset count.

**Reviewer finding.** The source meets the tested length and structure checks. Author declarations and final visual quality remain open. These three passes are self-reviews, not independent external peer reviews.

## Repeat before release

Read the question again. For each changed claim identify the asset, actor, check, observable effect, baseline and evidence. If any of these are missing, qualify the claim or withhold it. Recheck the linked records, all 18 comments, references, page count and journal instructions. Compare the shared files against the published Git commit and Overleaf after each sync. Keep this roadmap and benchmark data on GitHub only.
