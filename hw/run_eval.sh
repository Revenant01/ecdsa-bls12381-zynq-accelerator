#!/usr/bin/env bash
# Synth+impl of all hweval tops in the OrbStack Vivado VM; one timestamped summary per run.
#   ./run_eval.sh [period_ns=10] [part=xc7z020clg400-1] [label] ["tops"=default: all but ecdsa]  (env JOBS=3: parallel Vivado jobs)
# Output: reports/runs/<timestamp>[_<label>]/{summary.txt,<top>/} ; <top>/ holds Vivado's own reports + vivado.log
set -uo pipefail
cd "$(dirname "$0")"
PERIOD=${1:-10.0}; PART=${2:-xc7z020clg400-1}; LABEL=${3:-}
VM=${VM:-fpga-x86}
TS=$(date +%Y%m%d_%H%M%S)
SLUG=$(printf %s "$LABEL" | tr -c "A-Za-z0-9._-" "_" | sed "s/^_*//;s/_*$//")  # label -> safe folder suffix
RUN=reports/runs/$TS${SLUG:+_$SLUG}
TOPS=${4:-adder modadder montgomery ec_adder ec_mult calc_ecdsa}
for t in $TOPS; do
  [[ " adder modadder montgomery ec_adder ec_mult calc_ecdsa ecdsa " == *" $t "* ]] || { echo "unknown top '$t' (adder modadder montgomery ec_adder ec_mult calc_ecdsa ecdsa)" >&2; exit 1; }
done
for t in $TOPS; do mkdir -p "$RUN/$t"; done
# Each Vivado job holds ~4 GB+ (device model alone), so running all at once OOM-killed jobs on the 15 GB VM.
# Cap concurrency (JOBS, default 3) and start the heaviest tops first so the small ones fill the gaps.
JOBS=${JOBS:-2}
runtop() { orb -m "$VM" bash -lc "cd $PWD && vivado -mode batch -nojournal -nolog -source tcl/hweval_eval.tcl -tclargs $1 $PERIOD $PART $PWD/$RUN" > "$RUN/$1/vivado.log" 2>&1; }
export -f runtop; export VM PERIOD PART RUN
SCHED=; for t in ecdsa calc_ecdsa ec_mult ec_adder montgomery modadder adder; do [[ " $TOPS " == *" $t "* ]] && SCHED="$SCHED $t"; done
printf '%s\n' $SCHED | xargs -P "$JOBS" -I{} bash -c 'runtop {}'
S=$RUN/summary.txt
{
  echo "run:    $TS ${LABEL:+($LABEL)}"
  echo "git:    $(git rev-parse --short HEAD 2>/dev/null)$(git diff --quiet HEAD -- rtl 2>/dev/null || echo '+dirty rtl')"
  echo "part:   $PART   clock: $PERIOD ns"
  echo
  printf "%-11s | %7s %7s %4s %4s | %8s %9s | %8s %9s\n" top LUT FF DSP BRAM synthWNS synthFmax implWNS implFmax
  for t in $TOPS; do
    f=$RUN/$t/summary.txt
    if [ -f "$f" ]; then
      awk -v t="$t" '
        /^synth:/ {split($2,a,"[= ]"); l=$2; ff=$3; d=$4; b=$5; sl=$2}
        /^synth:/ {sA=$0}
        /^        WNS/ && !seen {sT=$0; seen=1; next}
        /^impl:/ {iA=$0}
        /^        WNS/ && seen {iT=$0}
        END {
          split(iA,x," "); split(sT,s," "); split(iT,i," ")
          gsub(/[A-Za-z]+=/,"",x[2]); gsub(/[A-Za-z]+=/,"",x[3]); gsub(/[A-Za-z]+=/,"",x[4]); gsub(/[A-Za-z]+=/,"",x[5])
          gsub(/WNS=/,"",s[1]); gsub(/Fmax=/,"",s[3]); gsub(/WNS=/,"",i[1]); gsub(/Fmax=/,"",i[3])
          printf "%-11s | %7s %7s %4s %4s | %8s %9s | %8s %9s\n", t, x[2],x[3],x[4],x[5], s[1],s[3], i[1],i[3]
        }' "$f"
    else
      printf "%-11s | FAILED (see %s/%s/vivado.log)\n" "$t" "$RUN" "$t"
    fi
  done
  for t in $TOPS; do
    f=$RUN/$t/util_impl.rpt; [ -f "$f" ] || continue
    echo; echo "=== $t: post-route utilization (full: $t/util_impl.rpt) ==="
    awk 'NR>28 && /^[0-9]+(\.[0-9]+)*\.? [A-Z]/{keep=($0 ~ /^(1\. Slice Logic|3\. Memory|4\. DSP)$/); if(keep)print "-- " $0; next} keep && /^[+|]/' "$f"
  done
  echo
  echo "WNS in ns, Fmax in MHz (= 1000/(clock-WNS)); area is post-route; per-top reports: ./"
} | tee "$S"
