#!/bin/bash
set -e

PROJECT_ID="6b029c827355dda39a7f869c"

# Copy files to container
docker cp /mnt/c/Users/mismael/Desktop/IEEE-Internet-of-Things-Journal---SEREPA-Survey/bare_jrnl.tex sharelatex:/tmp/bare_jrnl.tex
docker cp /mnt/c/Users/mismael/Desktop/IEEE-Internet-of-Things-Journal---SEREPA-Survey/references.bib sharelatex:/tmp/references.bib

# Get bare_jrnl doc ID
BARE_DOC_ID=$(docker exec -i mongo mongosh --quiet sharelatex --eval '
const p = db.projects.findOne({ _id: ObjectId("'$PROJECT_ID'") });
let docId = null;
function find(f) {
  if (f.docs) {
    for (const d of f.docs) {
      if (d.name === "bare_jrnl.tex") docId = d._id.toHexString();
    }
  }
  if (f.folders) f.folders.forEach(find);
}
find(p.rootFolder[0]);
print(docId);
')

REFS_DOC_ID=$(docker exec -i mongo mongosh --quiet sharelatex --eval '
const p = db.projects.findOne({ _id: ObjectId("'$PROJECT_ID'") });
let docId = null;
function find(f) {
  if (f.docs) {
    for (const d of f.docs) {
      if (d.name === "references.bib") docId = d._id.toHexString();
    }
  }
  if (f.folders) f.folders.forEach(find);
}
find(p.rootFolder[0]);
print(docId);
')

echo "bare_jrnl doc ID: $BARE_DOC_ID"
echo "references doc ID: $REFS_DOC_ID"

# Read bare_jrnl.tex lines into JSON and update mongo
python3 -c '
import json, subprocess

with open("/mnt/c/Users/mismael/Desktop/IEEE-Internet-of-Things-Journal---SEREPA-Survey/bare_jrnl.tex", "r", encoding="utf-8") as f:
    tex_lines = f.read().split("\n")

with open("/tmp/bare_lines.json", "w", encoding="utf-8") as f:
    json.dump(tex_lines, f)

with open("/mnt/c/Users/mismael/Desktop/IEEE-Internet-of-Things-Journal---SEREPA-Survey/references.bib", "r", encoding="utf-8") as f:
    bib_lines = f.read().split("\n")

with open("/tmp/bib_lines.json", "w", encoding="utf-8") as f:
    json.dump(bib_lines, f)
'

docker cp /tmp/bare_lines.json mongo:/tmp/bare_lines.json
docker cp /tmp/bib_lines.json mongo:/tmp/bib_lines.json

docker exec -i mongo mongosh --quiet sharelatex --eval '
const fs = require("fs");
const bareLines = JSON.parse(fs.readFileSync("/tmp/bare_lines.json", "utf8"));
const bibLines = JSON.parse(fs.readFileSync("/tmp/bib_lines.json", "utf8"));

db.docs.updateOne(
  { _id: ObjectId("'$BARE_DOC_ID'") },
  { $set: { lines: bareLines } }
);

db.docs.updateOne(
  { _id: ObjectId("'$REFS_DOC_ID'") },
  { $set: { lines: bibLines } }
);

print("Overleaf docstore successfully updated!");
'

# Update Redis cache directly so live web editor immediately reflects changes
python3 -c '
import subprocess
with open("/tmp/bare_lines.json", "rb") as f:
    data = f.read()
subprocess.run(["docker", "exec", "-i", "redis", "redis-cli", "-x", "set", "doclines:'$BARE_DOC_ID'"], input=data, check=True)

with open("/tmp/bib_lines.json", "rb") as f:
    data2 = f.read()
subprocess.run(["docker", "exec", "-i", "redis", "redis-cli", "-x", "set", "doclines:'$REFS_DOC_ID'"], input=data2, check=True)
'
echo "Redis cache synced!"

echo "Sync complete!"
