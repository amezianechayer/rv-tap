#!/bin/bash
set -eu
cd "$(dirname "$0")"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
cp Dual.tla "$d"
for mode in normal alias early silent witness; do
  a=FALSE;b=FALSE;spec=Spec;inv=Safe
  case $mode in
    alias) a=TRUE;;
    early) b=TRUE;;
    silent) spec=Base;;
    witness) inv=Witness;;
  esac
  printf "SPECIFICATION %s\nCHECK_DEADLOCK FALSE\nCONSTANTS AliasBug = %s DrainBug = %s\nINVARIANT %s\nPROPERTY Completes\n" "$spec" "$a" "$b" "$inv" >"$d/check.cfg"
  cp "$d/check.cfg" "$mode.cfg"
  rc=0
  (cd "$d";java -Xmx512m -cp "$TLA2TOOLS" tlc2.TLC -workers 1 -fp 0 -seed 1 -config check.cfg Dual) >"$mode.log" 2>&1 || rc=$?
  case $mode in
    normal) test $rc = 0;grep 'No error has been found' "$mode.log";;
    silent) grep 'Temporal properties were violated' "$mode.log";;
    *) grep "Invariant $inv is violated" "$mode.log";;
  esac
done
