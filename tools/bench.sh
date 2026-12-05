#!/usr/bin/env bash
# tools/bench.sh [PATH] [ROUNDS]: warm-cache wall times of dulce, dust, dua, gdu and pdu on
# PATH, each tool's default non-interactive mode, alternating tools every round (one warm-up
# run each first). Cold-cache runs need `sudo purge` (macOS) before each run; not done here.
set -u
here=$(cd "$(dirname "$0")/.." && pwd)
P=${1:-$HOME/projects/clever}; R=${2:-5}
run() { case $1 in
  dulce) "$here/bin/dulce" -n 30 --no-color "$P" ;;
  dust) dust -n 30 "$P" ;;
  dua) dua aggregate "$P" ;;
  gdu) gdu-go -n -p "$P" ;;
  pdu) pdu "$P" ;;
esac; }
now() { perl -MTime::HiRes=time -e 'printf "%.3f", time'; }
tools=(dulce dust dua gdu pdu)
for t in "${tools[@]}"; do run "$t" >/dev/null 2>&1; done
uptime
for ((r = 1; r <= R; r++)); do
  for t in "${tools[@]}"; do
    s=$(now); run "$t" >/dev/null 2>&1; e=$(now)
    echo "$t $(perl -e "printf '%.2f', $e - $s")"
  done
done | awk '{a[$1] = a[$1] " " $2} END {for (k in a) print k ":" a[k]}' | sort
uptime
