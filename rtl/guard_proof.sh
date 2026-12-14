#!/bin/bash
set -eu
cd "$(dirname "$0")"
"$YOSYS" -Q -p 'read_slang --single-unit -j 1 -DFORMAL --top tap_guard tap_guard.sv; prep -top tap_guard -flatten; async2sync; chformal -lower; opt; sat -set-assumes -set-init-zero -seq 2 -tempinduct -maxsteps 6 -prove-asserts -verify'
