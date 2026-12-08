"""OPT-07v2: doubling schedule for ec_adder_v3 (Renes-Costello-Batina 2016, Alg. 9, a = 0, b3 = 12).

The schedule below is the single source of truth for the RTL states s_D1..s_D13. This script
  1. checks every operand and destination against the connections the complete-addition sequence
     already has (so the doubling adds no 381-bit multiplexer inputs), and
  2. simulates it with the RTL's Montgomery product and checks R = 2P against EC_addition(P, P).
Zero operands: t_s6 and t_s8 are cleared in IDLE and never written by the doubling.
    python3 scripts/model_dbl_opt07v2.py hw/rtl/ec/ec_adder_v3.v
"""
import os, re, sys, random, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import SW, helpers, curves

# stage: list of ops. ('M', dest, a, b) multiply; ('A1'|'A2'|'A3', dest, a, b, sub) add/subtract.
SCHEDULE = [
    [('M', 't_m2', 'r_Zp', 'r_Zq')],                                                   # v = Z^2
    [('M', 't_m1', 'r_Yp', 'r_Yq'), ('A2', 't_2m2', 't_m2', 't_m2', 0)],                # u = Y^2, 2v
    [('M', 't_m5', 'r_Yp', 'r_Zq'), ('A2', 't_4m2', 't_2m2', 't_2m2', 0),               # w = YZ, 4v
     ('A3', 't_s10', 't_m1', 't_s6', 0)],                                               # u copy
    [('M', 't_m6', 'r_Xp', 'r_Yq'), ('A2', 't_8m2', 't_4m2', 't_4m2', 0),               # t = XY, 8v
     ('A3', 't_2s10', 't_s10', 't_s10', 0), ('A1', 't_s12', 't_m5', 't_s8', 0)],        # 2u, w copy
    [('A2', 't_s4', 't_8m2', 't_4m2', 0), ('A3', 't_4s10', 't_2s10', 't_2s10', 0),      # 12v, 4u
     ('A1', 't_s3', 't_m6', 't_s8', 0)],                                                # t copy
    [('A2', 't_12m2', 't_8m2', 't_4m2', 0), ('A3', 't_s9', 't_4s10', 't_4s10', 0)],     # 12v, 8u
    [('M', 't_m8', 't_s4', 't_s9'), ('A2', 't_2m2', 't_8m2', 't_4m2', 0),               # X3a = 12v*8u, 12v
     ('A1', 't_s11', 't_m1', 't_12m2', 0)],                                             # Y3b = u + 12v
    [('M', 't_m4', 't_s12', 't_s9'), ('A2', 't_4m2', 't_2m2', 't_2m2', 0)],             # Z3 = w*8u, 24v
    [('A2', 't_12m2', 't_2m2', 't_4m2', 0)],                                            # 36v
    [('A1', 't_s0', 't_m1', 't_12m2', 1)],                                              # t0b = u - 36v
    [('M', 't_m9', 't_s0', 't_s11')],                                                   # Y3a = t0b*Y3b
    [('M', 't_m0', 't_s0', 't_s3')],                                                    # X3b = t0b*t
    [('A1', 't_Sx', 't_m0', 't_m0', 0), ('A2', 't_Sy', 't_m8', 't_m9', 0),              # X3 = 2 X3b
     ('A3', 't_Sz', 't_m4', 't_s6', 0)],                                                # Y3, Z3
]
PORT = {'M': ('r_montMul1_a_q', 'r_montMul1_b_q', 'w_montMul1_res')}
PORT.update({f'A{k}': (f'r_modaddSub{k}_a_q', f'r_modaddSub{k}_b_q', f'w_modaddSub{k}_res') for k in (1, 2, 3)})

def connections(rtl):
    src = re.sub(r"//.*", "", open(rtl).read())
    conn = collections.defaultdict(set)
    for lhs, rhs in re.findall(r"(\{[^{}]*\}|\b\w+)\s*<=\s*(\{[^;]*\}|[^;]+);", src):
        L = [x.strip() for x in lhs.strip("{}").split(",")]
        R = [x.strip() for x in rhs.strip().strip("{}").split(",")]
        if len(L) == len(R):
            for l, r in zip(L, R): conn[l].add(r)
    return conn

def check_connections(rtl):
    conn, new = connections(rtl), []
    for st in SCHEDULE:
        for op in st:
            pa, pb, res = PORT[op[0]]
            for dst, s in ((pa, op[2]), (pb, op[3]), (op[1], res)):
                if s not in conn[dst]: new.append(f"{dst} <- {s}")
    return sorted(set(new))

q = curves.q
def dbl(P):
    reg = collections.defaultdict(int)          # IDLE clears every temporary
    reg.update(r_Xp=P[0], r_Yp=P[1], r_Zp=P[2], r_Xq=P[0], r_Yq=P[1], r_Zq=P[2])
    for st in SCHEDULE:
        out = {}
        for op in st:                            # all ops in a stage read the values from its start
            a, b = reg[op[2]], reg[op[3]]
            out[op[1]] = SW.MontMul(a, b, q) if op[0] == 'M' else ((a - b) if op[4] else (a + b)) % q
        reg.update(out)
    return reg['t_Sx'], reg['t_Sy'], reg['t_Sz']

def same(P, Q):
    return any(P) and all((P[i]*Q[j] - Q[i]*P[j]) % q == 0 for i, j in [(0, 2), (1, 2), (0, 1)])

if __name__ == "__main__":
    rtl = sys.argv[1] if len(sys.argv) > 1 else "hw/rtl/ec/ec_adder_v3.v"
    new = check_connections(rtl)
    print(f"new connections: {len(new)}", *new, sep="\n  ")
    G, n = helpers.affineToProjective(curves.G), curves.groupOrder
    random.seed(7)
    pts = [G, (0, 1, 0)] + [SW.EC_scalar_mult(random.randrange(1, n), G) for _ in range(40)]
    assert all(same(dbl(P), SW.EC_addition(P, P)) for P in pts)
    mults = sum(op[0] == 'M' for st in SCHEDULE for op in st)
    print(f"math OK on {len(pts)} points (incl. G, infinity); {mults} products, "
          f"{sum(all(op[0] != 'M' for op in st) for st in SCHEDULE)} add-only stages")
