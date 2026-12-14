#!/usr/bin/env bash
set -eu
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
cp "$(dirname "$0")/TapInterProof.tla" "$d"
cd "$d"
"${TLAPM:-tlapm}" --threads 2 TapInterProof.tla
