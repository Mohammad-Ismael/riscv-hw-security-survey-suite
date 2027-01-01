# Survey publication and repository review

This review covers the survey source, the reviewed 16-page build and the accompanying repository. It records evidence and outstanding decisions. It does not grant redistribution rights.

## Originality screen

The local comparison covered 29 distinct PDFs from the survey's Papers folder and benchmark paper copies, including related-work material. Duplicate files were counted once by file hash. We compared text extracted from the article before its bibliography and a second version extracted from LaTeX, normalizing case, ligatures, hyphenated line breaks and punctuation. We looked for matching six-token sequences and extended them while tokens agreed. The longest exact sequence had ten tokens and named the two D-RI5CY registers. Other leading matches were established technical terms. We found no extended verbatim passage in that corpus needing revision.

This is a bounded exact-text check. It cannot assess every paraphrase, unattributed idea or figure, inaccessible publication or concurrent submission. It is not an iThenticate score. No manuscript was submitted to an external screening service. The [journal](https://ieee-iotj.org/guidelines-for-authors/) conducts its own screening.

## What belongs in the article submission

Use the reviewed PDF or the two source files, bare_jrnl.tex and references.bib, as requested by the portal. The three figures are drawn in TikZ and all thirteen tables are typeset in the source. No external artwork is imported. The rendered PDF has no embedded raster illustrations. The comparison tables give literature citations and distinguish local observations. No directly reproduced publisher figure or complete publisher table was identified in the inspected article. Authors should confirm the provenance of any adapted material and clear it if needed under [IEEE policy](https://journals.ieeeauthorcenter.ieee.org/choose-a-publishing-agreement/avoid-infringement-upon-ieee-copyright/).

The repository is a research workspace, not a submission bundle. Keep the paper archive, old figures, photographs, draw.io documents, generated reports, tool logs and external code outside the article package. Confirm rights independently for anything distributed through the repository. The tracked bare_jrnl.pdf is an earlier manuscript, not the current build.

## Paper copies and credit

The repository contains 23 tracked third-party PDF paths representing 17 distinct documents. The six benchmark copies duplicate files in Papers. A publicly readable paper or a citation does not itself grant hosting rights. The following notices were visible in the inspected copies. Copies retain their internal credits. No edits to the paper files were made in this review.

| Work and attribution | Notice | Scope to check |
|---|---|---|
| [CHERIoT, Amar et al.](https://doi.org/10.1145/3613424.3614266) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | Papers and benchmark copy |
| [CHERI-Crypt, Jackson et al.](https://doi.org/10.46586/tches.v2025.i2.268-292) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | Papers |
| [SPEAR-V, Schrammel et al.](https://doi.org/10.1145/3579856.3595784) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | Papers |
| [Raft, Wang et al.](https://doi.org/10.1145/3607199.3607246) | [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) | Verify noncommercial use and share-alike conditions on adaptations |

Check excluded third-party material and retain notices when relying on these licenses.

- Explicit restricted-use notices appear in RVDFI, The Impact of Run-Time Variability, and the OpenTitan paper. The latter is also stored under the benchmark. Personal or classroom use does not establish public repository permission.
- No affirmative general redistribution grant was established for CellIFT, Cheshire, D-RI5CY, DASICS, Donky, HDFI, MEMSEC, Protego, Required Policies and Properties of the Security Engine of an SoC, or Servas! This group includes copies under four benchmark folders. Do not infer restrictions on the underlying research findings from restrictions on the PDFs.
- For the 13 works without an established redistribution grant, locate a written permission, applicable license or authorized repository version before relying on continued hosting. Otherwise host a bibliographic link instead. Preserve the original local research archive. Review repository history separately because replacing a file in a new commit does not withdraw earlier copies.

## Code and tool outputs

Five tracked VCS sim.log files under cheri-crypt, dasics, hdfi, raft and rvdfi explicitly identify proprietary information. Confirm the institution's tool agreement covers distribution of these logs and other vendor outputs before sharing. A banner is a warning, not a determination of the license terms. Keep the archived evidence intact. If clearance is unavailable, limit public material to authorized summaries and original scripts.

Local upstream checkouts contain different licenses, including Apache 2.0, Solderpad, MIT, MulanPSL, ISC and GPL notices. These licenses do not apply uniformly to all submodules or grant rights to unrelated papers, design libraries or vendor outputs. No blanket repository license was established. Check copied and adapted files individually before offering a source distribution. No new license was applied on behalf of the authors.

## Author decisions

Confirm author details, funding, coauthor approval, exclusivity, originality and any necessary permissions. Confirm approval for page charges and the publishing agreement. These are author or institutional decisions. No declaration was signed and no submission was made.
