#!/usr/bin/env bash
# Run the module and end-to-end testbenches without Vivado.
# Small units use Icarus Verilog; scalar mult and full verify (millions of cycles) use Verilator.
#   ./run_sim.sh            all testbenches (~1 min)
#   ./run_sim.sh ec_adder   one testbench
set -euo pipefail
cd "$(dirname "$0")"
OUT=${OUT:-/tmp/ecdsa_sim}; mkdir -p "$OUT"

rtl() {  # bash 3.2 (macOS) has no associative arrays
  local A=rtl/adder/modadder.v M=rtl/montgomery/montgomery.v E=rtl/ec/ec_adder_v3.v
  case $1 in
    adder) echo rtl/adder/adder.v;;
    modadder) echo $A;;
    montgomery) echo $M;;
    ec_adder) echo $A $M $E;;
    ec_mult) echo $A $M $E rtl/ec/ec_mult.v;;
    calc_ecdsa) echo $A $M $E rtl/ec/ec_mult.v rtl/top/calc_ecdsa.v;;
  esac
}
ORDER="adder modadder montgomery ec_adder ec_mult calc_ecdsa"
fail=0
for t in ${1:-$ORDER}; do
  log="$OUT/tb_$t.log"
  if [[ $t == ec_mult || $t == calc_ecdsa ]]; then
    verilator --binary --timing -Wno-fatal -Wno-lint -Wno-style -j 4 --top-module "tb_$t" \
      -Mdir "$OUT/vl_$t" "tb/tb_$t.v" $(rtl $t) > "$OUT/build_$t.log" 2>&1
    (cd "$OUT" && "./vl_$t/Vtb_$t") > "$log" 2>&1
  else
    iverilog -g2012 -o "$OUT/tb_$t" "tb/tb_$t.v" $(rtl $t)
    (cd "$OUT" && vvp -n "./tb_$t") > "$log" 2>&1
  fi
  # adder/modadder/montgomery tbs print "error = <expected - result>"; the others print PASS/FAIL
  pass=$(grep -cE "^PASS|TEST PASSED|^error *=0+$" "$log" || true)
  bad=$(grep -cE "FAIL|^error *=.*[1-9a-f]" "$log" || true)
  printf "%-12s pass=%-3s fail=%-3s (%s)\n" "$t" "$pass" "$bad" "$log"
  # cycle counts the tbs print ("cycles: = N", "cycles=N", "cycles for ... = N"): distinct values with repeat counts
  sed -nE 's/.*cycles[^=]*=[^0-9]*([0-9]+).*/\1/p' "$log" | awk '
    {if(!($1 in c))o[++n]=$1; c[$1]++}
    END{if(n){printf "%-12s cycles:", ""; for(i=1;i<=n;i++)printf " %s%s", o[i], (c[o[i]]>1 ? " (x" c[o[i]] ")" : ""); print ""}}'
  [[ $bad -eq 0 && $pass -gt 0 ]] || fail=1
done
exit $fail
