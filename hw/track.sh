#!/usr/bin/env bash
# Append one optimization-log entry (area, timing, cycles) to reports/optimization_<design>.txt.
#   ./track.sh "what I changed" [design=montgomery] [run_dir=latest run containing <design>]
# Area/timing come from the run_eval.sh run folder; cycles from FRESH run_sim.sh runs of each top in the run (worst case over the tb tests).
set -euo pipefail
cd "$(dirname "$0")"
NAME=${1:?usage: ./track.sh "name" [design] [run_dir]}; D=${2:-montgomery}
OUT=${OUT:-/tmp/ecdsa_sim}
case " adder modadder montgomery ec_adder ec_mult calc_ecdsa ecdsa " in *" $D "*) ;;
  *) echo "'$D' is not a design (adder modadder montgomery ec_adder ec_mult calc_ecdsa ecdsa)." >&2
     echo "Usage: ./track.sh \"name in quotes\" [design]   e.g. ./track.sh \"8.0ns clk mont-final-pipe\"" >&2; exit 1;;
esac
RUN=${3:-}
if [ -z "$RUN" ]; then
  for r in reports/runs/*/; do [ -f "$r$D/util_impl.rpt" ] && RUN=${r%/}; done   # glob is sorted -> last = newest
fi
[ -n "$RUN" ] && [ -f "$RUN/$D/util_impl.rpt" ] || { echo "no run with $D found; run ./run_eval.sh first" >&2; exit 1; }
LOG=reports/optimization_$D.txt; touch "$LOG"
RID=$(basename "$RUN")
grep -q "run $RID" "$LOG" && { echo "run $RID is already in $LOG; not appending" >&2; exit 1; }

# cycles: fresh sim so the number matches the current RTL (tb prints "cycles ... = N").
# simcyc <top> -> "<max> <min> <ntests> <pass|FAIL>"; max = worst case, used for the time figure.
simcyc() {
  local sim ok v
  [ -f "tb/tb_$1.v" ] || { echo "- - 0 n/a"; return; }   # no standalone testbench (e.g. ecdsa): no cycle count
  sim=$(OUT=$OUT ./run_sim.sh "$1" 2>&1 | head -1) || true
  case $sim in *"fail=0"*) ok=pass;; *) ok=FAIL;; esac
  v=$(sed -nE 's/.*cycles[^=]*=[^0-9]*([0-9]+).*/\1/p' "$OUT/tb_$1.log" 2>/dev/null | sort -n || true)
  if [ -n "$v" ]; then echo "$(echo "$v" | tail -1) $(echo "$v" | head -1) $(echo "$v" | wc -l | tr -d ' ') $ok"; else echo "- - 0 $ok"; fi
}
fmax() { sed -nE 's/.*Fmax=([0-9.]+).*/\1/p' <<<"$1"; }
tus()  { awk -v c="$1" -v f="$2" 'BEGIN{ if (c ~ /^[0-9]+$/ && f > 0) printf "%.3f us", c/f; else print "n/a" }'; }
read -r CMAX CMIN CN ok <<<"$(simcyc "$D")"

U=$RUN/$D/util_impl.rpt
row() { awk -F'|' -v k="$1" '$2 ~ "^ *"k" *$" {gsub(/ /,"",$3); gsub(/ /,"",$7); print $3" ("$7"%)"; exit}' "${2:-$U}"; }
S=$RUN/$D/summary.txt
CLK=$(awk '/^clock:/{print $2}' "$S")
IMPL=$(awk '/^impl:/{f=1} f&&/WNS=/{print; exit}' "$S")   # "WNS=0.050 ns, Fmax=100.5 MHz"
SYN=$(awk '/^synth:/{f=1} f&&/WNS=/{print; exit}' "$S")
n_tops=$(ls -d "$RUN"/*/util_impl.rpt 2>/dev/null | wc -l | tr -d " ")
N=$(( $(grep -cE '^[0-9]+- ' "$LOG" || true) + 1 ))
GIT=$(awk '/^git:/{$1=""; print substr($0,2); exit}' "$RUN/summary.txt" 2>/dev/null)   # state when the run happened
{
  [ -s "$LOG" ] && echo
  echo "$N- $NAME:   [run $RID, git $GIT]"
  if [ "$CMAX" != "$CMIN" ]; then echo "cycles : $CMAX   (worst of $CN tests, best $CMIN; sim: $ok)"; else echo "cycles : ${CMAX/#-/n/a}   (sim: $ok)"; fi
  echo "util   : LUT $(row 'Slice LUTs')  FF $(row 'Slice Registers')  DSP $(row DSPs)  BRAM $(row 'Block RAM Tile')"
  echo "timing : clk ${CLK} ns | impl $(echo $IMPL) | synth $(echo $SYN)"
  echo "time   : $(tus "$CMAX" "$(fmax "$IMPL")")  ($CMAX cycles / $(fmax "$IMPL") MHz impl)"
  echo "evals  : $(n=0; l=; for t in adder modadder montgomery ec_adder ec_mult calc_ecdsa ecdsa; do [ -f "$RUN/$t/util_impl.rpt" ] && { n=$((n+1)); l="${l:+$l }$t"; }; done; if [ $n -ge 6 ]; then echo "all $n ($(echo $l))"; else echo "$(echo $l) only ($n/7)"; fi)"
  if [ "$n_tops" -gt 1 ]; then
    echo "tops   :"
    for t in adder modadder montgomery ec_adder ec_mult calc_ecdsa ecdsa; do
      f=$RUN/$t/util_impl.rpt; [ -f "$f" ] || continue
      im=$(awk '/^impl:/{f=1} f&&/WNS=/{print; exit}' "$RUN/$t/summary.txt" | xargs)
      read -r tmax tmin tn tok <<<"$(simcyc "$t")"
      printf "  %-10s LUT %s  FF %s  DSP %s  BRAM %s | %s | cycles %s%s, time %s%s\n" "$t" "$(row 'Slice LUTs' "$f")" "$(row 'Slice Registers' "$f")" "$(row DSPs "$f")" "$(row 'Block RAM Tile' "$f")" \
        "$im" "${tmax/#-/n/a}" "$([ "$tmax" != "$tmin" ] && echo " (worst of $tn)")" "$(tus "$tmax" "$(fmax "$im")")" "$([ "$tok" = FAIL ] && echo ' [SIM FAILED]')"
    done
  fi
} | tee -a "$LOG"
