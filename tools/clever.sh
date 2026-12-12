#!/usr/bin/env bash
set -euo pipefail
exec "${CLEVER_BIN:-${CLEVER:-clever}}" "$@"
