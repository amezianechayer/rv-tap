#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
obj=$(mktemp -d)
trap 'rm -rf "$obj"' EXIT
verilator --binary --assert -DASSERTIONS --timing -Wno-fatal --top-module tb_guard -Mdir "$obj" tb_guard.sv rvtap_dual.sv rvtap_coord.sv tap_guard.sv -j 2
"$obj/Vtb_guard"
