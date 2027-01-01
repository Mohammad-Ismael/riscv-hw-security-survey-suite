#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$here/../../../repositories/cheshire/repo"
deps="$repo/.bender/git/checkouts"
check_tree() {
  local dir="$1" rev="$2"
  if [[ ! -d "$dir" ]] || [[ "$(cd "$dir" && git rev-parse HEAD)" != "$rev" ]]; then
    echo "Expected checkout $dir at $rev" >&2
    exit 1
  fi
}
check_tree "$repo" 6c6dd5e834347f72c7be31cd6c41021ec293c5b9
select_dep() {
  local rev="$1" path
  shift
  for path in "$@"; do
    if [[ -d "$path" ]] && [[ "$(cd "$path" && git rev-parse HEAD)" == "$rev" ]]; then
      (cd "$path" && git diff --quiet HEAD -- .) || exit 1
      echo "$path"
      return
    fi
  done
  echo "Missing Bender dependency $rev" >&2
  return 1
}
cpu=$(select_dep 4c02b24fe7c04690f626776a92274da24f80d1da "$deps"/cva6-*)
cells=$(select_dep 9afda9abb565971649c2aa0985639c096f351171 "$deps"/common_cells-*)
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
verilator --version
build=$(mktemp -d)
sed -e "s|^cva6/|$cpu/|" -e "s|common_cells/|$cells/|" "$here/inputs.f" > "$build/inputs.f"
for name in original expanded; do
  verilator --binary --timing -j 3 --top-module tb -Wno-fatal --timescale 1ns/1ps \
    --Mdir "$build/$name" -f "$build/inputs.f" "$here/$name.sv"
  "$build/$name/Vtb"
done
