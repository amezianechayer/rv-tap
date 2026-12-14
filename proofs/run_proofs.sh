#!/usr/bin/env bash
# Positive and negative models plus checked parametric proof. Logs go to the requested directory.
set -eu
src=$(cd "$(dirname "$0")" && pwd)
out=$(realpath -m "${1:-proof-results}")
mkdir -p "$out"
jar=$(realpath "${TLA2TOOLS:?set TLA2TOOLS to tla2tools.jar}")
tlapm=$(command -v "${TLAPM:-tlapm}")
lib=$(dirname "$(dirname "$tlapm")")/lib/tlaps
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
cp "$src/"*.{tla,cfg} "$src/negative/"*.{tla,cfg} "$d/"
cp "$lib/TLAPS.tla" "$d/"
cd "$d"
"$tlapm" --threads 2 TapInterProof.tla >"$out/certification.log" 2>&1
java -cp "$jar" tlc2.TLC -workers 1 -seed 1 -fp 0 -config tlc_ChkHet.cfg MC_TapInter >"$out/positive.log" 2>&1
grep -q 'No error has been found' "$out/positive.log"
for inv in AInterNew Drain; do
 rc=0
 java -cp "$jar" tlc2.TLC -workers 1 -seed 1 -fp 0 -config "tlc_ChkBad_$inv.cfg" MC_NoSound >"$out/$inv.log" 2>&1 || rc=$?
 test "$rc" = 12 && grep -q "Invariant $inv is violated" "$out/$inv.log" || exit 1
done
