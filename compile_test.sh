#!/bin/bash
set -e
docker exec -i sharelatex mkdir -p /tmp/survey_compile/Images
docker cp /mnt/c/Users/mismael/Desktop/IEEE-Internet-of-Things-Journal---SEREPA-Survey/Images/ sharelatex:/tmp/survey_compile/
docker cp /mnt/c/Users/mismael/Desktop/IEEE-Internet-of-Things-Journal---SEREPA-Survey/bare_jrnl.tex sharelatex:/tmp/survey_compile/
docker cp /mnt/c/Users/mismael/Desktop/IEEE-Internet-of-Things-Journal---SEREPA-Survey/references.bib sharelatex:/tmp/survey_compile/
docker exec -i sharelatex bash -c 'export PATH=/usr/local/texlive/2026/bin/x86_64-linux:$PATH
cd /tmp/survey_compile
pdflatex -interaction=nonstopmode bare_jrnl.tex > compile.log 2>&1 || true
bibtex bare_jrnl >> compile.log 2>&1 || true
pdflatex -interaction=nonstopmode bare_jrnl.tex >> compile.log 2>&1 || true
pdflatex -interaction=nonstopmode bare_jrnl.tex >> compile.log 2>&1 || true
grep "Output written" compile.log || tail -n 25 compile.log
'
docker cp sharelatex:/tmp/survey_compile/bare_jrnl.pdf /mnt/c/Users/mismael/Desktop/IEEE-Internet-of-Things-Journal---SEREPA-Survey/bare_jrnl.pdf
