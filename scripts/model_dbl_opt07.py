# OPT-07 model: the exact stage schedule planned for ec_adder_v3's doubling sequence
# (Renes-Costello-Batina 2016, Alg. 9, a = 0, b3 = 12), with the RTL's Montgomery products.
import sys, random; sys.path.insert(0, __import__('os').path.dirname(__import__('os').path.abspath(__file__)))
import SW, helpers, curves
q = curves.q
mm = lambda a, b: SW.MontMul(a, b, q)
ad = lambda a, b: (a + b) % q
sb = lambda a, b: (a - b) % q

def dbl(P):
    X, Y, Z = P
    t2 = mm(Z, Z)                                   # D1
    t0 = mm(Y, Y); t2x2 = ad(t2, t2)                # D2
    t1 = mm(Y, Z); t2x4 = ad(t2x2, t2x2); t0x2 = ad(t0, t0)          # D3
    t3 = mm(X, Y); t2x8 = ad(t2x4, t2x4); t0x4 = ad(t0x2, t0x2)      # D4
    t2b = ad(t2x8, t2x4); Z3a = ad(t0x4, t0x4)      # D5 (adds only): 12*Z^2, 8*Y^2
    X3a = mm(t2b, Z3a); Y3b = ad(t0, t2b); t2bx2 = ad(t2b, t2b)      # D6
    Z3 = mm(t1, Z3a); t2c = ad(t2bx2, t2b)          # D7
    t0b = sb(t0, t2c)                               # D8 (adds only)
    Y3a = mm(t0b, Y3b)                              # D9
    X3b = mm(t0b, t3)                               # D10
    return (ad(X3b, X3b), ad(X3a, Y3a), Z3)         # D11 (adds only): X3, Y3, Z3

def same(P, Q):  # projective equality
    return all((P[i]*Q[j] - Q[i]*P[j]) % q == 0 for i, j in [(0,2),(1,2),(0,1)]) and any(P)

G = helpers.affineToProjective(curves.G)
inf = (0, 1, 0)
random.seed(7); n = curves.groupOrder
pts = [G, inf] + [SW.EC_scalar_mult(random.randrange(1, n), G) for _ in range(40)]
for P in pts:
    assert same(dbl(P), SW.EC_addition(P, P)), P
# scalar mult with the new doubling must match the reference (doubling feeds addition and back)
def smul(k, P):
    R = inf
    for b in bin(k)[2:]:
        R = dbl(R)
        if b == '1': R = SW.EC_addition(R, P)
    return R
for _ in range(5):
    k = random.randrange(1, n); P = pts[random.randrange(2, len(pts))]
    assert same(smul(k, P), SW.EC_scalar_mult(k, P))
print("OK: dbl == EC_addition(P,P) on", len(pts), "points incl. G and infinity; 5 scalar mults match")
print("8 Montgomery products, 3 add-only stages")
