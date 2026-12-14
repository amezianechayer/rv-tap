#!/bin/bash
set -eu
cd "$(dirname "$0")"
"$YOSYS" -Q -p "read_slang --single-unit -j 1 --top refine rvtap_coord.sv rvtap_dual.sv refine.sv; prep -top refine -flatten; async2sync; chformal -lower; opt; sat -set-assumes -set-init-zero -seq 12 -prove-asserts -verify; sat -set-assumes -set-init-zero -seq 8 -prove witness 0 -falsify -show witness"
