#!/bin/bash
# Run every repro under .ci-scratch/repros/<name>/*.blood with the given compiler.
# For each: compile+run output, exit code, and an `opt -passes=verify` check of the emitted IR.
BC="$(realpath "$1")"; ROOT="$(pwd)"
export BLOOD_RUST_RUNTIME="${RUNTIME_A:-$ROOT/bootstrap/libblood_runtime_blood.a}" BLOOD_STDLIB_PATH="$ROOT/stdlib"
OPTBIN=$(command -v opt-18 || command -v opt)
for f in $(cd .ci-scratch/repros && ls */*.blood | grep -v '/lib\.blood$'); do
  d="$ROOT/.ci-scratch/repros/$(dirname $f)"; b=$(basename $f .blood)
  echo "===== $f"
  ( cd "$d" && rm -rf build && timeout 120 "$BC" run "$b.blood" 2>&1 | grep -vE '^  [A-Z][a-zA-Z /]+\.\.\. (done|FAILED)$'; echo "[exit ${PIPESTATUS[0]}]"
    mkdir -p "$ROOT/repro_ir"; n=$(basename "$d")_$b
    [ -f "build/debug/$b.ll" ] && cp "build/debug/$b.ll" "$ROOT/repro_ir/$n.ll"
    if [ -x "build/debug/$b" ] && command -v gdb >/dev/null; then
      timeout 60 "build/debug/$b" >/dev/null 2>&1; rc=$?
      if [ $rc -ge 128 ] && [ $rc -ne 124 ]; then timeout 120 gdb -batch -ex run -ex bt -ex "info registers rip" --args "build/debug/$b" > "$ROOT/repro_ir/$n.gdb.txt" 2>&1; echo "[gdb bt saved: repro_ir/$n.gdb.txt]"; fi
    fi
    if [ -f "build/debug/$b.ll" ]; then
      v=$("$OPTBIN" -passes=verify -disable-output "build/debug/$b.ll" 2>&1); echo "[opt verify rc=$? ${v:+: $(echo "$v" | head -3 | tr '\n' ' ')}]"
    fi; rm -rf build )
done
