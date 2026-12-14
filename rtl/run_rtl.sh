#!/bin/sh
# RV-TAP v0.3 coordinator: build and run the testbench for N = 2, 4, 8 and three seeds each.
# Usage: sh run_rtl.sh [objdir]   (Verilator 5.020 used for the recorded results)
OBJ=${1:-/tmp/rvtap_obj}
cd "$(dirname "$0")"
fail=0
for n in 2 4 8; do
  verilator --binary --timing -Wno-fatal -Wno-WIDTH --top-module tb_coord -GN=$n -Mdir $OBJ/n$n tb_coord.sv rvtap_coord.sv > $OBJ.n$n.build.log 2>&1 || { echo "N=$n build FAILED"; fail=1; continue; }
  for seed in 1 2 3; do
    out=$($OBJ/n$n/Vtb_coord +verilator+seed+$seed | grep -E "transactions|violations|PASS|FAIL")
    echo "N=$n seed=$seed"; echo "$out" | sed 's/^/  /'
    echo "$out" | grep -q "^PASS" || fail=1
  done
done
[ $fail -eq 0 ] && echo "ALL PASS" || echo "SOME FAILED"
