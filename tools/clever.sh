#!/usr/bin/env bash
# Runs the Clever compiler: $CLEVER_BIN if set, else the build of the cleverlang worktree that
# carries Fs.scanOpen/scanRead/scanClose and Out.term (until they are on cleverlang's main).
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
export PATH="$HOME/.elan/bin:$PATH"
if [[ -n ${CLEVER_BIN:-} ]]; then bin=$CLEVER_BIN
elif [[ -x $here/../cleverlang-wt-dulce/.lake/build/bin/clever ]]; then bin=$here/../cleverlang-wt-dulce/.lake/build/bin/clever
else echo "tools/clever.sh: no clever binary (set CLEVER_BIN)" >&2; exit 2
fi
exec "$bin" "$@"
