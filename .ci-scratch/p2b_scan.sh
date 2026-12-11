#!/bin/bash
# Compile every golden test and corpus program with the (instrumented) compiler $1 and
# collect its "[p2b-discard]" lines: errors Phase 2b raised in imported-module bodies.
BC="$(realpath "$1")"; ROOT="$(pwd)"; T=$(mktemp -d)
export BLOOD_RUST_RUNTIME="${RUNTIME_A:-$ROOT/bootstrap/libblood_runtime_blood.a}"
scan() { # scan <label> <file>
  ( cd "$(dirname "$2")" && timeout 120 "$BC" check "$(basename "$2")" --stdlib-path "$ROOT/stdlib" 2>&1 ) \
    | grep '^\[p2b-discard\]' | sed "s|^|$1 |"
}
for f in tests/golden/t[0-9][0-9]_*.blood; do scan "golden:$(basename $f)" "$f"; done > p2b_golden.txt
for d in corpus/*/; do
  n=$(basename "$d"); e="$d$n.blood"
  [ -f "$e" ] || e="$d/main.blood"; [ -f "$e" ] || e="$d/bf.blood"; [ -f "$e" ] || { echo "corpus:$n NO-ENTRY"; continue; }
  scan "corpus:$n" "$e"
done > p2b_corpus.txt
echo "p2b-scan: golden lines=$(wc -l < p2b_golden.txt) (files=$(cut -d' ' -f1 p2b_golden.txt | sort -u | wc -l)); corpus lines=$(wc -l < p2b_corpus.txt)"
for f in p2b_golden.txt p2b_corpus.txt; do echo "== $f by kind"; awk '{print $5, ($6=="(KEPT"?"KEPT":"")}' $f | sort | uniq -c | sort -rn; done
