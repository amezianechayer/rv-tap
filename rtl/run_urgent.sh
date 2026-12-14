#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
obj=$(mktemp -d)
trap 'rm -rf "$obj"' EXIT
verilator --binary --timing -Wno-fatal --top-module tb_coord_urgent -Mdir "$obj" tb_coord_urgent.sv rvtap_coord_urgent.sv rvtap_coord.sv -j 2
"$obj/Vtb_coord_urgent"
