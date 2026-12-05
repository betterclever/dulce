#!/usr/bin/env bash
# Builds out/dulce: `clever c --exe`, then the emitted C again with clang -O3.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p out
tools/clever.sh c src/main.clvr --exe -o out/dulce
echo out/dulce
