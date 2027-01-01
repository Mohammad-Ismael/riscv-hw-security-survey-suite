# Survey publication and repository review

This review covers the survey source, the reviewed 16-page build and the accompanying repository. It records evidence and outstanding decisions. It does not grant redistribution rights.

## Originality screen

The local comparison covered 29 distinct PDFs from the survey's Papers folder and benchmark paper copies, including related-work material. Duplicate files were counted once by file hash. We compared text extracted from the article before its bibliography and a second version extracted from LaTeX, normalizing case, ligatures, hyphenated line breaks and punctuation. We looked for matching six-token sequences and extended them while tokens agreed. The longest exact sequence had ten tokens and named the two D-RI5CY registers. Other leading matches were established technical terms. We found no extended verbatim passage in that corpus needing revision.

This is a bounded exact-text check. It cannot assess every paraphrase, unattributed idea or figure, inaccessible publication or concurrent submission. It is not an iThenticate score. No manuscript was submitted to an external screening service. The [journal](https://ieee-iotj.org/guidelines-for-authors/) conducts its own screening.

## What belongs in the article submission

Use the reviewed PDF or the two source files, bare_jrnl.tex and references.bib, as requested by the portal. The three figures are drawn in TikZ and all thirteen tables are typeset in the source. No external artwork is imported. The rendered PDF has no embedded raster illustrations. The comparison tables give literature citations and distinguish local observations. No directly reproduced publisher figure or complete publisher table was identified in the inspected article. Authors should confirm the provenance of any adapted material and clear it if needed under [IEEE policy](https://journals.ieeeauthorcenter.ieee.org/choose-a-publishing-agreement/avoid-infringement-upon-ieee-copyright/).

The repository is a research workspace, not a submission bundle. Keep the paper archive, old figures, photographs, draw.io documents, generated reports, tool logs and external code outside the article package. Confirm rights independently for anything distributed through the repository. The [manuscript PDF](bare_jrnl.pdf) is built from the current LaTeX, bibliography and images.

## Paper copies and credit

The [publication index](PUBLICATIONS.md) links to external sources. The following notices were visible in locally archived copies.

| Work and attribution | Notice | Scope to check |
|---|---|---|
| [CHERIoT, Amar et al.](https://doi.org/10.1145/3613424.3614266) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | Papers and benchmark copy |
| [CHERI-Crypt, Jackson et al.](https://doi.org/10.46586/tches.v2025.i2.268-292) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | Papers |
| [SPEAR-V, Schrammel et al.](https://doi.org/10.1145/3579856.3595784) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | Papers |
| [Raft, Wang et al.](https://doi.org/10.1145/3607199.3607246) | [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) | Verify noncommercial use and share-alike conditions on adaptations |

Check excluded third-party material and retain notices when relying on these licenses.

## Code and tool outputs

Five VCS transcripts carrying proprietary notices were replaced with verified summaries in the current tree. Each summary identifies the original Git blob by SHA-256 of its content and distinguishes extended results from the archived test.

- [CHERI-Crypt](benchmarks_1to1/cheri-crypt/vcs/SUMMARY.md)
- [DASICS](benchmarks_1to1/dasics/vcs/SUMMARY.md)
- [HDFI](benchmarks_1to1/hdfi/vcs/SUMMARY.md)
- [Raft](benchmarks_1to1/raft/vcs/SUMMARY.md)
- [RVDFI](benchmarks_1to1/rvdfi/vcs/SUMMARY.md)

History cleanup cannot recall prior clones or cached copies. Check applicable terms before sharing any additional vendor outputs.

Local upstream checkouts contain different licenses, including Apache 2.0, Solderpad, MIT, MulanPSL, ISC and GPL notices. These licenses do not apply uniformly to all submodules or grant rights to unrelated papers, design libraries or vendor outputs. No blanket repository license was established. Check copied and adapted files individually before offering a source distribution. No new license was applied on behalf of the authors.

## Repository release review

See the [17-case inventory and attribution notices](THIRD_PARTY_NOTICES.md) for the audited revisions and the 97 archived reports. The upstream evidence does not resolve ownership of survey-authored work or grant blanket permission for public distribution. Keep the release on hold pending the approvals listed there.

## Author decisions

Confirm author details, funding, coauthor approval, exclusivity, originality and any necessary permissions. Confirm approval for page charges and the publishing agreement. These are author or institutional decisions. No declaration was signed and no submission was made.
