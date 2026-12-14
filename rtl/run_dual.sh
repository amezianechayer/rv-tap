#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
obj=$(mktemp -d)
trap 'rm -rf "$obj"' EXIT
verilator --binary --assert -DASSERTIONS --timing -Wno-fatal --top-module tb_dual -Mdir "$obj" tb_dual.sv rvtap_dual.sv rvtap_coord.sv -j 2
"$obj/Vtb_dual"
