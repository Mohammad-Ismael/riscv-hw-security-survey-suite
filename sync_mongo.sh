#!/bin/bash
set -e

PROJECT_ID="6b029e33c8697d7a63c0ecfa"

# Copy latest files to container
docker cp /mnt/c/Users/mismael/Desktop/IEEE-Internet-of-Things-Journal---SEREPA-Survey/bare_jrnl.tex sharelatex:/tmp/bare_jrnl.tex
docker cp /mnt/c/Users/mismael/Desktop/IEEE-Internet-of-Things-Journal---SEREPA-Survey/references.bib sharelatex:/tmp/references.bib

# Get doc IDs from Mongo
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

# Update documents cleanly via document-updater API inside sharelatex
docker exec -i sharelatex python3 -c '
import urllib.request, json, sys

project_id = "'$PROJECT_ID'"
bare_doc_id = "'$BARE_DOC_ID'"
refs_doc_id = "'$REFS_DOC_ID'"

def sync_doc(doc_id, filepath):
    with open(filepath, "r", encoding="utf-8") as f:
        lines = f.read().split("\n")
    data = json.dumps({"lines": lines, "source": "api"}).encode("utf-8")
    req = urllib.request.Request(
        f"http://localhost:3003/project/{project_id}/doc/{doc_id}",
        data=data,
        headers={"Content-Type": "application/json"}
    )
    resp = urllib.request.urlopen(req)
    if resp.getcode() == 200:
        print(f"Synced {filepath} -> doc {doc_id} successfully (HTTP 200)")
    else:
        print(f"Error syncing {filepath}: HTTP {resp.getcode()}", file=sys.stderr)

sync_doc(bare_doc_id, "/tmp/bare_jrnl.tex")
sync_doc(refs_doc_id, "/tmp/references.bib")
'

echo "Sync complete and live in Overleaf!"
