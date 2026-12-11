#!/bin/bash
# Build every runnable golden (not COMPILE_FAIL/XFAIL) with $1 and count builds whose
# stderr contains LLVM's "ignoring invalid debug info" warning.
BC="$(realpath "$1")"; ROOT="$(pwd)"; T=$(mktemp -d)
export BLOOD_RUST_RUNTIME="${RUNTIME_A:-$ROOT/bootstrap/libblood_runtime_blood.a}"
n=0; bad=0; buildfail=0
for f in tests/golden/t[0-9][0-9]_*.blood; do
  head -1 "$f" | grep -qE '^// (COMPILE_FAIL|XFAIL):' && continue
  n=$((n+1))
  if ! timeout 60 "$BC" build "$f" --build-dir "$T/b" -o "$T/out" --stdlib-path "$ROOT/stdlib" >"$T/log" 2>&1; then buildfail=$((buildfail+1)); fi
  if grep -q "ignoring invalid debug info" "$T/log"; then bad=$((bad+1)); echo "INVALID_DEBUG_INFO $(basename $f)"; fi
  rm -rf "$T/b" "$T/out"
done
echo "debuginfo-scan: $n runnable goldens built, $bad with invalid debug info, $buildfail build failures"
