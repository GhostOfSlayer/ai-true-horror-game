"""Ψημένο φως του νότιου διαδρόμου, με αληθινές αναπηδήσεις (radiosity): python3 tools/hall/light.py (από το game/) -> level/hall_light.bin
Ο διάδρομος είναι ίσιος, οπότε κάθε λάμπα ρίχνει το ίδιο φως, μετατοπισμένο: αρκεί ένας πίνακας (απόσταση × θέση στη διατομή).
Δύο πίνακες RGBA16F 128×48: λάμπα (απόσταση ως 14 μ.) και παράθυρο στο βάθος (απόσταση 45·s²). Σειρές: 16 τοίχος κάτω->πάνω, 16 πάτωμα μέση->άκρη, 16 ταβάνι."""
import numpy as np, struct, brotli
W, H, NX = 1.3, 2.9, 128; rng = np.random.default_rng(3)
def ring(n):          # σημεία και κάθετοι γύρω από τη διατομή
    P = []; N = []; A = []; K = []
    for i in range(n):
        t = (i + .5) / n
        P += [(W, t * H), (-W, t * H), ((t * 2 - 1) * W, 0), ((t * 2 - 1) * W, H)]; N += [(-1, 0), (1, 0), (0, 1), (0, -1)]; A += [H / n, H / n, 2 * W / n, 2 * W / n]; K += ['w', 'w', 'f', 'c']
    return np.array(P), np.array(N, float), np.array(A), K
def rho(P, K, dirty):
    r = np.zeros((len(K), 3))
    for i, k in enumerate(K): r[i] = (.19, .018, .016) if k == 'w' and P[i, 1] < 1.1 else (.58, .47, .31) if k == 'w' else (.32, .21, .145) if k == 'f' else (.49, .42, .31)
    return r * (.62 if dirty else 1.0)
def lamp(p, n):       # όπως στην ταινία: εγκάρσιος σωλήνας 1,16 μ. που φωτίζει κυρίως προς τα κάτω
    e = np.zeros(len(p))
    for s in np.linspace(-.54, .54, 9):
        o = np.array([s, 2.775, 0]) - p; d2 = (o ** 2).sum(1); l = o / np.sqrt(d2)[:, None]; e += np.clip((l * n).sum(1), 0, 1) * (.05 + .95 * np.clip(l[:, 1], 0, 1) ** 2.6) * 6.2 / (d2 + .2) / np.pi / 9
    return e
def win(p, n):        # δύο φύλλα με τζάμι
    e = np.zeros(len(p)); q = [(sx * .46 + u, 1.25 + v) for sx in (-1, 1) for u in np.linspace(-.3, .3, 5) for v in np.linspace(-.8, .8, 9)]
    for x, y in q:
        o = np.array([x, y, 0]) - p; d2 = (o ** 2).sum(1); l = o / np.sqrt(d2)[:, None]; e += np.clip((l * n).sum(1), 0, 1) * np.clip(-l[:, 2], 0, 1) / (d2 + .05)
    return e * 30 / np.pi / len(q) * 1.0
def solve(f, L0, L1, dx, dirty):
    P, N, A, K = ring(7); zs = np.arange(L0, L1, dx) + dx / 2; nz = len(zs); m = len(K)
    p = np.array([(x, y, z) for z in zs for x, y in P]); n = np.array([(a, b, 0) for z in zs for a, b in N]); a = np.tile(A * dx, nz); r = np.tile(rho(P, K, dirty), (nz, 1))
    E0 = f(p, n); B = r * E0[:, None]; tot = B.copy()
    def gather(q, qn, B):      # συντελεστές μορφής στα ίσια, χωρίς εμπόδια: ο διάδρομος είναι κυρτός
        out = np.zeros((len(q), 3))
        for i in range(0, len(q), 256):
            o = p[None] - q[i:i + 256, None]; d2 = (o ** 2).sum(2); d = np.sqrt(d2); c1 = np.clip((o * qn[i:i + 256, None]).sum(2), 0, None); c2 = np.clip(-(o * n[None]).sum(2), 0, None); F = c1 * c2 / (d2 * d2 * np.pi + a[None] * d * .5 + 1e-4) * a[None]; out[i:i + 256] = F @ B
        return out
    for _ in range(3): B = r * gather(p, n, B); tot += B
    return lambda q, qn: f(q, qn)[:, None] + gather(q, qn, tot)
def table(f, dist, E):
    o = np.zeros((48, NX, 4), 'f4')
    for face in range(3):
        for i in range(16):
            t = i / 15; eps = .03
            q = [(W - .001, eps + t * (H - 2 * eps)), (t * (W - eps), .001), (t * (W - eps), H - .001)][face]; nn = [(-1, 0, 0), (0, 1, 0), (0, -1, 0)][face]
            o[face * 16 + i, :, :3] = E(np.array([(q[0], q[1], z) for z in dist]), np.tile(np.array(nn, float), (NX, 1))); o[face * 16 + i, :, 3] = f(np.array([(q[0], q[1], z) for z in dist]), np.tile(np.array(nn, float), (NX, 1)))
    return o
s = np.linspace(0, 1, NX); d1 = s * 14; d2 = s * s * 45 + .02
a = table(lamp, d1, solve(lamp, -15, 15, .42, False)); b = table(win, d2, solve(win, 0, 46, .42, True))
print('λάμπα: πάτωμα από κάτω', a[16, 0], 'στα 4 μ.', a[16, 36], '\nπαράθυρο: τοίχος στα 2, 8, 14 μ.', *[b[8, int(round((x / 45) ** .5 * 127))] for x in (2, 8, 14)])
raw = np.concatenate([a, b]).astype('<f2').tobytes(); open('level/hall_light.bin', 'wb').write(struct.pack('<I', len(raw)) + brotli.compress(raw, quality=11))
