#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p out
case ${DULCE_IO:-release} in
  release) main=src/main.clvr ;;
  full)
    mkdir -p out/full
    cp clever.toml out/full/
    cp src/{browse,main,plan,render,scan,tree}.clvr out/full/
    main=out/full/main.clvr ;;
  *) echo 'DULCE_IO must be release or full' >&2; exit 2 ;;
esac
tools/clever.sh c "$main" --exe -o out/dulce
echo out/dulce
