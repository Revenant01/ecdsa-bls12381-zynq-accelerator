# ECDSA Verification HW/SW Co-Design Accelerator

Target platform: Xilinx Zynq-7000 (7z020-clg400) · Clock: 100 MHz · Vivado 2023.1

---

## Overview

This project implements a hardware-accelerated **ECDSA signature verifier** on the **BLS12-381** elliptic curve. The design follows a HW/SW co-design approach: an ARM Cortex-A9 (PS) orchestrates the computation by passing inputs through a DMA interface to custom RTL logic (PL) that performs the heavy elliptic-curve arithmetic.

### What it computes

Given a message `m`, signature `(K, s)`, public key `P`, and generator `G` on BLS12-381, the accelerator verifies:

```
Q  = m · G          (EC scalar multiplication)
L  = r · P          (EC scalar multiplication, r = K_x mod n)
C  = Q + L          (EC point addition)
D  = s · K          (EC scalar multiplication)
valid ⟺  C_z · D_x ≡ D_z · C_x  (mod p)   [projective comparison via Montgomery]
```

All arithmetic is performed in projective coordinates over a 381-bit prime field using Montgomery multiplication.

---

## Repository Structure

```
.
├── hw/
│   ├── rtl/
│   │   ├── adder/          # 384-bit adder and 381-bit modular adder
│   │   ├── montgomery/     # 381-bit Montgomery multiplier
│   │   ├── ec/             # EC point adder (projective) and scalar multiplier
│   │   └── top/            # ECDSA top-level, AXI interfacer, DMA controller
│   ├── tb/                 # self-checking testbenches, unit level up to full verify (tb_calc_ecdsa.v)
│   ├── run_sim.sh          # runs them all with Icarus/Verilator, no Vivado needed
│   ├── tcl/                # Vivado scripts: project build, block designs, constraints, optimization settings
│   ├── wcfg/               # waveform layout for the system testbench
│   ├── export/             # ecdsa_project_wrapper.xsa (hardware platform incl. bitstream) for Vitis/SDK
│   └── reports/            # post-route timing (before/after phys_opt), utilization, power (Vivado 2023.1)
├── sw/
│   └── main.c              # ARM C application (Xilinx SDK)
├── scripts/
│   ├── curves.py           # BLS12-381 curve parameters
│   ├── modularFunct.py     # Modular arithmetic helpers
│   ├── helpers.py          # Utility functions + testvector.c generator
│   ├── SW.py               # SW-only reference ECDSA implementation
│   ├── HW.py               # HW-accurate reference (bit-serial Montgomery)
│   ├── testvectors.py      # CLI entry point for test vector generation
│   ├── gen_tb_calc_ecdsa.py # writes hw/tb/tb_calc_ecdsa.v (valid + tampered signatures)
│   ├── software_tv.py      # Basic SW test vector generator (add/mul/mont)
│   └── generated/
│       └── testvector.c    # ⚠️ AUTO-GENERATED — do not edit manually.
│                           #   Regenerate with: python testvectors.py ECDSA_verify <seed>
└── docs/
    ├── optimization.txt    # Optimization log (cycle counts, WNS, resource usage)
    └── report/             # final report and slides (LaTeX + PDF)
```

---

## Hardware Architecture

```
interfacer.v          AXI-Lite CSR (8×32-bit regs) + AXI Full DMA (1024-bit bus)
└── ecdsa.v           Top-level FSM: sequences 13 DMA RX transfers, triggers
    │                 computation, then 15 DMA TX transfers back to PS memory
    └── calc_ecdsa.v  Runs 3 EC scalar mults + 1 EC add (one shared ec_mult, in sequence) + 2 Montgomery mults
        ├── ec_mult.v            Double-and-add scalar multiplier (255-bit scalar)
        │   └── ec_adder_v3.v   15-stage projective point adder (handles point at ∞)
        │       ├── modadder ×3  4-cycle pipelined modular add/subtract (381-bit)
        │       └── montgomery   381-bit Montgomery multiplier (one per stage)
        └── montgomery.v         Standalone Montgomery multiplier (for final comparison)
```

### Module summary

| Module | Description | Latency |
|---|---|---|
| `adder.v` | 384-bit add/subtract (1 cycle) | 1 cycle |
| `modadder.v` | 381-bit modular add/subtract | 4 cycles |
| `montgomery.v` | 381-bit Montgomery multiplication | ~386 cycles |
| `ec_adder_v3.v` | Projective EC point addition (a=0 curve) | ~4,665 cycles |
| `ec_mult.v` | EC scalar multiplication (double-and-add) | 1.68M–1.86M cycles (depends on the scalar) |
| `calc_ecdsa.v` | Full ECDSA verify computation | ~5.4M cycles ≈ 54 ms @ 100 MHz |
| `interfacer.v` | AXI-Lite CSR + AXI Full DMA bridge | — |
| `ecdsa.v` | Top-level DMA FSM + ECDSA controller | — |

---

## Timing Results

Timing closed at **100 MHz** on Zynq 7z020-clg400 (-1 speed grade):

| Metric | Value |
|---|---|
| WNS (setup) | **+0.023 ns** |
| Critical path | Montgomery adder chain (37 logic levels: 33× CARRY4 + 4× LUT3) |
| Total data path delay | 9.792 ns (logic 54.9% + routing 45.1%) |
| Setup before post-route phys_opt | −0.065 ns (4 failing endpoints) → closed by `Performance_ExplorePostRoutePhysOpt` |
| Hold (WHS) | +0.010 ns |
| Slice LUTs | 33,900 / 53,200 (63.7 %) |
| Slice registers | 68,063 / 106,400 (64.0 %) |
| BRAM / DSP | 0 / 0 (datapath is LUT + carry-chain only) |

Full reports: `hw/reports/`. The synthesis and implementation settings used are in `hw/tcl/vivado_optimize.tcl`.

---

## Test Vector Generation

The Python scripts in `scripts/` provide a complete software reference for generating and verifying test vectors.

**Generate a test vector for ECDSA verify (seed = 2025.1):**
```bash
cd scripts/
python testvectors.py ECDSA_verify 2025.1
```
This produces `scripts/generated/testvector.c` with all input/output values pre-formatted as C arrays (128-byte aligned, shifted by 643 bits to match the AXI DMA packing used in `main.c`).

**Generate basic arithmetic test vectors (SW lab sessions):**
```bash
python software_tv.py add 2025
python software_tv.py mod_add 2025
python software_tv.py mont_mul 2025
```

### Python dependencies
```
pip install py_ecc  # or equivalent BLS12-381 library (for curves.py constants)
```

---

## Software (ARM side)

`sw/main.c` runs on the Cortex-A9 and:
1. Packs all ECDSA inputs (modulus, G, K, s, Public key, K_X_Modn) as 128-byte-aligned arrays
2. Writes base addresses to AXI-Lite CSRs (`RXADDR`, `TXADDR`)
3. Writes `COMMAND = 1` to trigger the accelerator
4. Polls `STATUS` register until done
5. Reads back 15× 381-bit results (Q, L, C, D points + LHS/RHS + valid flag)
6. Checks `valid == 1` and `LHS == RHS`

---

## Optimization Log

See [`docs/optimization.txt`](docs/optimization.txt) for the full iteration history. Key milestones:

| Component | Baseline | Optimized | Speedup |
|---|---|---|---|
| `montgomery.v` | 769 cycles | 386 cycles | 2× |
| `ec_adder_v3.v` | 9,259 cycles | 4,665 cycles | ~2× |
| `ec_mult.v` | 3,694,345 cycles | 1,860,541 cycles | ~2× |

The main optimization was reducing the modular adder from a sequential FSM to a **pipelined design**, which halved the EC adder latency and propagated up to halve the overall scalar multiplication time.

---

## Simulation

No Vivado needed: Icarus Verilog runs the unit tests and Verilator runs the multi-million-cycle ones.

```sh
hw/run_sim.sh              # all testbenches, about 1 minute
hw/run_sim.sh calc_ecdsa   # one testbench
```

| Testbench | What it checks | Result |
|---|---|---|
| `tb_adder`, `tb_modadder` | 384-bit add/sub, modular add/sub | 4/4, 4/4 |
| `tb_montgomery` | Montgomery product | 1/1 |
| `tb_ec_adder` | point addition incl. point at infinity and doubling | 21/21, 4,665 cycles each |
| `tb_ec_mult` | scalar multiplication, 10 random scalars | 10/10, 1.68M–1.86M cycles |
| `tb_calc_ecdsa` | full verify: 3 valid signatures accepted; tampered `s`, tampered message and wrong public key rejected | 6/6, ~5.4M cycles (≈54 ms) |

EC results are compared as projective points (`X1·Z2 = X2·Z1`, `Y1·Z2 = Y2·Z1` mod p), because the
same point has many `(X:Y:Z)` representations. The full-verify time matches the 51–56 ms measured on
the board; `sw/main.c` reports it in ARM CPU cycles (~34M).

## Security notes

- **Not constant time.** `ec_mult` skips leading zeros and only adds on 1-bits, so its latency
  depends on the scalar (1.68M–1.86M cycles above). This is acceptable for verification, where every
  input is public. A signer would need a constant-time ladder (e.g. Montgomery ladder).
- **x-coordinate comparison.** The final check compares only x(C) with x(s·K) (`C_z·D_x = D_z·C_x`), as
  ECDSA does, so the point −K is accepted in place of K. This is the usual ECDSA malleability.
- This is a course project: inputs are not validated as curve points and there is no fault protection.

## How to Reproduce

Requires Vivado 2023.1 and the PYNQ-Z2 board files (part `xc7z020clg400-1`).

```sh
cd hw
vivado -mode batch -source tcl/build_project.tcl -tclargs ecdsa   # creates project_hw/ with both block designs
vivado project_hw/project_hw.xpr                                   # optional: source tcl/vivado_optimize.tcl in the Tcl console
# run synthesis, implementation and bitstream generation, then:
vivado -mode batch -source tcl/hw_export.tcl                        # writes export/ecdsa_project_wrapper.xsa
```

`tcl/ecdsa_project.tcl` recreates the PS7 + accelerator block design, and `tcl/tb_ecdsa_project.tcl`
creates `tb_ecdsa_project_wrapper`, which `hw/tb/tb_ecdsa_wrapper.v` simulates. Use `-tclargs adder`
or `-tclargs mult` to build only the adder or Montgomery evaluation designs.

To skip the hardware build, `hw/export/ecdsa_project_wrapper.xsa` is the exported platform from the
run whose reports are in `hw/reports/`. Create a Vitis/SDK platform from it, then build and run
`sw/main.c` together with `scripts/generated/testvector.c` (or regenerate it with
`python scripts/testvectors.py ECDSA_verify <seed>`).

The Vivado project scripts are based on the KU Leuven *Digital Design Platforms* course framework.
