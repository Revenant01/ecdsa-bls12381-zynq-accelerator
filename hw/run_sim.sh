#!/usr/bin/env bash
# Run the module and end-to-end testbenches without Vivado.
# Small units use Icarus Verilog; scalar mult and full verify (millions of cycles) use Verilator.
#   ./run_sim.sh            all testbenches (~1 min)
#   ./run_sim.sh ec_adder   one testbench
set -euo pipefail
cd "$(dirname "$0")"
OUT=${OUT:-/tmp/ecdsa_sim}; mkdir -p "$OUT"

declare -A RTL=(
  [adder]="rtl/adder/adder.v"
  [modadder]="rtl/adder/modadder.v"
  [montgomery]="rtl/montgomery/montgomery.v"
  [ec_adder]="rtl/adder/modadder.v rtl/montgomery/montgomery.v rtl/ec/ec_adder_v3.v"
  [ec_mult]="rtl/adder/modadder.v rtl/montgomery/montgomery.v rtl/ec/ec_adder_v3.v rtl/ec/ec_mult.v"
  [calc_ecdsa]="rtl/adder/modadder.v rtl/montgomery/montgomery.v rtl/ec/ec_adder_v3.v rtl/ec/ec_mult.v rtl/top/calc_ecdsa.v"
)
ORDER="adder modadder montgomery ec_adder ec_mult calc_ecdsa"
fail=0
for t in ${1:-$ORDER}; do
  log="$OUT/tb_$t.log"
  if [[ $t == ec_mult || $t == calc_ecdsa ]]; then
    verilator --binary --timing -Wno-fatal -Wno-lint -Wno-style -j 4 --top-module "tb_$t" \
      -Mdir "$OUT/vl_$t" "tb/tb_$t.v" ${RTL[$t]} > "$OUT/build_$t.log" 2>&1
    (cd "$OUT" && "./vl_$t/Vtb_$t") > "$log" 2>&1
  else
    iverilog -g2012 -o "$OUT/tb_$t" "tb/tb_$t.v" ${RTL[$t]}
    (cd "$OUT" && vvp -n "./tb_$t") > "$log" 2>&1
  fi
  # adder/modadder/montgomery tbs print "error = <expected - result>"; the others print PASS/FAIL
  pass=$(grep -cE "^PASS|TEST PASSED|^error *=0+$" "$log" || true)
  bad=$(grep -cE "FAIL|^error *=.*[1-9a-f]" "$log" || true)
  printf "%-12s pass=%-3s fail=%-3s (%s)\n" "$t" "$pass" "$bad" "$log"
  [[ $bad -eq 0 && $pass -gt 0 ]] || fail=1
done
exit $fail
