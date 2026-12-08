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
| OPT-01 | `mont-control-only-reset` | montgomery.v | Async reset on all registers → sync reset on `state`/`done` only; datapath (≈1,930 FF per instance, 2 instances) unreset | Area, routing | 5,413,359 (unchanged) | LUT 2,396, FF 2,717, WNS +0.005 ns | 23acd74 |
| OPT-02 | `mont-final-pipe` | montgomery.v | Final C − M and its borrow registered in FINAL, result selected in new state FINAL2; removes the carry chain → 381-bit mux path (old critical path). Montgomery 386 → 387, EC add 4,665 → 4,677 cycles; +382 FF per instance | Frequency | 5,427,281 (+0.26%) | LUT 2,249, FF 3,099, WNS +0.162 ns | 1ccf026 |

## Planned

| ID | Name | Module | Idea | Goal |
|---|---|---|---|---|
| OPT-03 | `mont-carry-save` | montgomery.v | Keep C as sum + carry in the loop, one carry-propagate add at the end | Frequency |
| OPT-04 | `mont-radix4` | montgomery.v | Two bits of A per cycle (≈191 iterations) | Cycles |
| OPT-05 | `modadd-parallel-select` | modadder.v | Compute a±b and a±b∓q together, select by borrow (4 → 2 cycles) | Area, cycles |

Vivado column: "not rerun" means only simulation was done. Measure each OPT with
`hw/run_eval.sh 10 xc7z020clg400-1 opt-NN`, which synthesizes and implements every module on its own
and reports LUT, FF, DSP, BRAM, WNS and Fmax; run it on `course-final` once for the reference numbers.
