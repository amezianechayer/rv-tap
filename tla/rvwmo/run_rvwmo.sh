#!/bin/sh
# RV-TAP v0.3: RVWMO ordering model, 4 fence settings x 2 invariants (results_rvwmo.txt).
J=${TLA2TOOLS:-tla2tools.jar}
cd "$(dirname "$0")"
for wo in TRUE FALSE; do for ir in TRUE FALSE; do for inv in TableNew ReadFinal; do
  r=$(java -cp $J tlc2.TLC -workers 2 -config cfg_${wo}_${ir}_${inv}.cfg TapRvwmo.tla 2>&1)
  v=$(echo "$r" | grep -oE "is violated|No error has been found" | head -1)
  n=$(echo "$r" | grep -oE "[0-9]+ distinct states found" | tail -1)
  echo "FenceWO=$wo FenceIR=$ir $inv: $v ($n)"
done; done; done
