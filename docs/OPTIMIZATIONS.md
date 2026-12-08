# Optimization log

Each change after the course submission gets an ID (`OPT-NN`), a short name, a commit whose message
starts with the ID, and a git tag (`opt-NN`), so every step can be diffed and measured on its own:

```sh
git diff opt-01 opt-02          # what one optimization changed
git checkout opt-02 && hw/run_sim.sh
```

Course-era history (baseline, one-cycle Montgomery loop, 3-cycle modular adder) is in
[optimization.txt](optimization.txt).

Baseline for this log: tag `course-final` (commit 2955c12), full verify 5,413,359 cycles (54.1 ms at
100 MHz), 33,900 LUT, 68,063 FF, WNS +0.023 ns.

## Applied

Vivado column: `montgomery` alone (`hw/run_eval.sh`), xc7z020clg400-1, 10 ns constraint, post-route.
Reference `course-final`: LUT 2,692, FF 2,710, WNS +0.050 ns (run 20261208_125314).
At a 10 ns target the tools stop once timing is met, so WNS differences of a few tenths of a ns are
within run-to-run noise; compare Fmax with a tighter constraint (e.g. 8 ns).

| ID | Name | Module | Change | Goal | Verify cycles | Vivado | Commit |
|---|---|---|---|---|---|---|---|
| OPT-01 | `mont-control-only-reset` | montgomery.v | Async reset on all registers → sync reset on `state`/`done` only; datapath (≈1,930 FF per instance, 2 instances) unreset | Area, routing | 5,413,359 (unchanged) | LUT 2,396 (−296), FF 2,717; FDCE 1,945 → 0, FDRE 763 → 2,715; WNS +0.005 ns | 23acd74 |
| OPT-02 | `mont-final-pipe` | montgomery.v | Final C − M and its borrow registered in FINAL, result selected in new state FINAL2; removes the carry chain → 381-bit mux path (old critical path). Montgomery 386 → 387, EC add 4,665 → 4,677 cycles; +382 FF per instance | Frequency | 5,427,281 (+0.26%) | LUT 2,249, FF 3,099, WNS +0.162 ns; at 8 ns: Fmax 108.8 MHz | 1ccf026 |
| OPT-03 | `mont-a-shiftreg` | montgomery.v | Bits of A from a shift register (A_sr[0], A_sr[1]) instead of `in_a[counter]`/`in_a[next_counter]`, two 381-to-1 muxes on the critical path; +381 FF per instance | Frequency | 5,427,281 (unchanged) | at 8 ns: Fmax 113.9 MHz (from 108.8), LUT 2,538, FF 3,485; LUT6 390 → 165; worst path now the carry chain | 4ed1560 |
| OPT-04 | `mont-carry-save` | montgomery.v | C kept as sum + carry vectors; each iteration is a 3:2 compressor (no carry chain); new state CPA resolves C + Cc on the shared adder at the end. +385 FF, Montgomery 387 → 388 | Frequency | 5,441,203 (+0.26%) | at 8 ns: Fmax 110.9 MHz (−2.6%), LUT 4,362 (+1,824), FF 3,887; worst path add_b → adder → B_plus_M/diff. **Reverted** (eec0901): full system calc_ecdsa 101.8 → 98.1 MHz, +1,919 LUT; loop alone would reach only ~140 MHz | c332f0d |
| OPT-06 | `ecmult-shamir` | ec_mult.v, calc_ecdsa.v | Shamir's trick: ec_mult takes a second scalar and computes k·P + k2·Q in one doubling chain (adds P, Q or precomputed P+Q per bit pair); C = m·G + r·P in one call, separate Q, L and Q+L removed | Cycles | **3,897,564 (−28.2% vs OPT-03)**, 39.0 ms | 8 ns: calc_ecdsa 96.2 MHz (from 101.8), LUT 31,643 (+1,271), FF 59,806 (−2,878); verify time at Fmax 53.3 → 40.5 ms (−24%). New path: k_reg[bit_idx] → operand mux → ec_adder_*q (8 levels, −1.96 ns) | db7626a |
| OPT-06b | `ecmult-k-shiftreg` | ec_mult.v | k and k2 shift left once per bit; current bit = top bit instead of `k_reg[bit_idx_q]` (255-to-1 muxes driving the 1,143-bit operand select). No extra FF | Frequency | 3,897,564 (unchanged) | 8 ns: calc_ecdsa 102.1 MHz (from 96.2), LUT 31,994 (+351), FF 59,805; ec_mult 104.8 → 110.3 MHz. With OPT-06: same clock as OPT-03 (101.8), verify 53.3 → 38.2 ms (−28%) | 729f176 |
| OPT-07 | `ecadd-dedicated-double` | ec_adder_v3.v, ec_mult.v | Doubling sequence with 8 Montgomery products (RCB Alg. 9, a = 0) selected by `i_double`; reuses the adder's datapath and temporaries. Doubling 4,677 → ~3,119 cycles. Model: scripts/model_dbl_opt07.py | Cycles | **3,107,596 (−20.3%)** | **Reverted**: 8 ns ec_adder LUT 22,282 → 36,407 (+63%), ec_mult 104.4 MHz, ec_mult time −16.8%. ~20 new 381-bit mux connections; too big for the device | f64562a |
| OPT-07v2 | `ecadd-double-reuse` | ec_adder_v3.v, ec_mult.v | Same 8-product doubling, scheduled on existing connections only (P = Q pairs, x + 0 copies via zero temporaries, the addition's ×2 chains); connection inventory unchanged. Schedule + checker: scripts/model_dbl_opt07v2.py | Cycles | **3,113,704 (−20.1%)** | not rerun | 182ef02 |

### Findings from the reports

- OPT-01: the LUT saving comes from the flip-flop type. With the async reset every datapath flop was
  an FDCE whose CLR pin was taken by `resetn`, so the design's own clears (`C <= 0` on start, `add_a <= 0`
  in SETUP) were built in LUTs. As FDRE they use the flop's synchronous reset pin.
- The standalone critical path is not the carry chain: in the baseline, OPT-01 and the 8 ns OPT-02 run it
  is `counter`/`in_a` → `add_b`, 9 levels of LUT6/MUXF7 with ~80% routing delay. `in_a[counter]` and
  `in_a[next_counter]` are 381-to-1 multiplexers indexed by the loop counter. The carry-chain loop path
  (`add_sub` → 385-bit adder → `add_a`, 35 levels, 32 CARRY4) is a close second at ~9.5 ns.

- OPT-03 (8 ns run 20261208_160233): the mux path is gone. Worst path is `add_b_reg[1]` → 385-bit adder
  → `C_reg[366]`, 36 levels (33 CARRY4), 64% logic delay; the final subtraction into `diff` is the same
  chain. Failing endpoints 1,134 → 537, total negative slack −581 → −179 ns. The carry chain is now the
  only limit, which is what OPT-04 removes.

## Planned

Ordered by expected effect on verify time (estimates from operation counts).

| ID | Name | Module | Idea | Goal |
|---|---|---|---|---|
| OPT-05 | `verify-range-check` | calc_ecdsa.v | Reject s, r outside [1, n−1] and Cz = 0 or Dz = 0 (closes the s = 0 forgery); deferred | Correctness |
| OPT-08 | `modadd-parallel-select` | modadder.v | Compute both candidates, register with the borrow, then select; fewer stages and registers | Area, frequency |
| OPT-09 | `mont-radix4` | montgomery.v | Two bits of A per cycle | Cycles |

Vivado column: "not rerun" means only simulation was done. Measure each OPT with
`hw/run_eval.sh 10 xc7z020clg400-1 opt-NN`, which synthesizes and implements every module on its own
and reports LUT, FF, DSP, BRAM, WNS and Fmax; run it on `course-final` once for the reference numbers.
