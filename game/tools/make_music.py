"""Η μουσική: λίγα κομμάτια, πολλή σιωπή. python3 tools/make_music.py music/
Ένα μοτίβο τεσσάρων φθόγγων σε κάθε κομμάτι: μι, ρε, λα, σι. Στο κακό τέλος παίζεται ξεκούρδιστο."""
import os, subprocess, sys, tempfile
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
SR = 32000; out = sys.argv[1]; R = np.random.default_rng(16); os.makedirs(out, exist_ok=True)
hz = lambda n: 440 * 2 ** ((n - 69) / 12)
def lp(x, f): return sosfilt(butter(2, f, 'low', fs=SR, output='sos'), x)
def hp(x, f): return sosfilt(butter(2, f, 'high', fs=SR, output='sos'), x)
def canvas(d): return np.zeros((int(SR * d), 2))
def put(c, x, at, g=1.0, pan=0.0):
    i = int(at * SR); x = x[:max(0, len(c) - i)]; c[i:i + len(x), 0] += x * g * np.sqrt((1 - pan) / 2); c[i:i + len(x), 1] += x * g * np.sqrt((1 + pan) / 2)
def felt(n, d=5.0, v=.7, off=0.0):
    """Παλιό πιάνο με τσόχα: μαλακό χτύπημα, λίγο ξεκούρδιστο."""
    t = np.arange(int(SR * d)) / SR; f = hz(n) * 2 ** (off / 1200); y = 0
    for k in range(1, 9):
        fk = f * k * np.sqrt(1 + .0004 * k * k)
        if fk > SR * .45: break
        for dt in (-.7, .9): y = y + np.sin(2 * np.pi * fk * 2 ** (dt / 1200) * t + k) * np.exp(-t * (.55 + .38 * k) * (f / 330) ** .4) * v ** (k * .9) / k ** .8
    knock = lp(R.normal(size=t.size), 380) * np.exp(-t * 55) * 1.2
    return (y + knock) * np.minimum(1, t / .006) * np.clip((d - t) / .4, 0, 1)
def pad(ns, d, cut=700, a=3.0, r=4.0, wob=.0):
    t = np.arange(int(SR * d)) / SR; y = 0
    for n in ns:
        for dt in (-9, -3, 4, 10):
            f = hz(n) * 2 ** ((dt + 14 * wob * np.sin(2 * np.pi * .09 * t + n + dt)) / 1200); p = np.cumsum(f) / SR + R.random(); y = y + (2 * (p % 1) - 1)
    return lp(lp(y, cut), cut * 1.4) * np.clip(t / a, 0, 1) ** 1.5 * np.clip((d - t) / r, 0, 1) ** 1.5 / len(ns) / 4
def hall(c, wet=.45, d=3.6):
    t = np.arange(int(SR * d)) / SR; y = c.copy()
    for s in (0, 1):
        ir = lp(R.normal(size=t.size), 3600) * np.exp(-t * 6.9 / d) * np.minimum(1, t / .02); ir /= np.sqrt((ir ** 2).sum()); y[:, s] = c[:, s] + fftconvolve(c[:, s], ir)[:len(c)] * wet
    return y
def ring(c):
    """Κλείνει τον κύκλο: ό,τι περισσεύει στο τέλος ακούγεται στην αρχή."""
    n = len(c) // 2; return c[:n] + c[n:]
def save(name, c, peak=.7, q=2):
    c = c / np.abs(c).max() * peak; c = np.stack([hp(c[:, 0], 32), hp(c[:, 1], 32)], 1)
    with tempfile.NamedTemporaryFile(suffix='.raw') as f:
        f.write((np.clip(c, -1, 1) * 32767).astype('<i2').tobytes()); f.flush()
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 's16le', '-ar', str(SR), '-ac', '2', '-i', f.name, '-c:a', 'libvorbis', '-q:a', str(q), f'{out}/{name}.ogg'], check=True)
    print(name, round(len(c) / SR, 1), 's', os.path.getsize(f'{out}/{name}.ogg') // 1024, 'KB')
M = [76, 74, 69, 71]                                                    # μι ρε λα σι

# τίτλος: το μοτίβο, και μετά πολλή ώρα τίποτα
L = 44.0; c = canvas(L * 2)
for i, (n, at) in enumerate(zip(M, (1.5, 3.3, 5.1, 8.4))): put(c, felt(n, 6, .62), at, .5 - i * .03, -.2 + i * .12)
for n, at in ((57, 1.5), (52, 8.4), (53, 20.0), (52, 27.0)): put(c, felt(n, 8, .5), at, .4, -.3)
for n, at in ((76, 20.0), (74, 21.8), (68, 23.6)): put(c, felt(n, 6, .6), at, .42, .2)
put(c, pad([45, 52, 57], 17, 420), 7, .5, -.1); put(c, pad([41, 48, 57], 9, 420), 19, .45, .1); put(c, pad([40, 47, 56], 12, 420), 26, .45)
save('title', ring(hall(c)), .55)

# ησυχία: δύο άνθρωποι στην ίδια γραμμή
c = canvas(34)
for n, at, g in ((64, .8, .4), (69, 2.4, .42), (71, 4.0, .42), (72, 5.6, .45), (71, 8.2, .36), (76, 12, .42), (74, 13.8, .42), (69, 15.6, .42), (71, 18.6, .4), (69, 23, .34)): put(c, felt(n, 6, .55), at, g, R.uniform(-.25, .25))
for ns, at, d in (([45, 52, 60], .6, 9), ([41, 48, 57], 8, 8), ([48, 55, 64], 12, 7), ([43, 50, 59], 18, 6), ([45, 52, 57], 22.5, 10)): put(c, pad(ns, d, 520, 2.4, 3.5), at, .5); put(c, felt(ns[0], 7, .45), at, .34, -.2)
save('calm', hall(c), .5)

# ένας έξω: τρεις νότες, ανεβαίνει το ασανσέρ
c = canvas(13)
for n, at in ((69, .3), (71, 1.7), (76, 3.1)): put(c, felt(n, 7, .6), at, .45, .1)
put(c, pad([45, 57, 64], 11, 640, 2, 6), .4, .5); put(c, felt(45, 8, .5), .3, .4, -.2)
save('saved', hall(c), .5)

# τρέξε: καρδιά, σύρμα που τεντώνει, κανένας ρυθμός για χορό
L = 24.0; c = canvas(L * 2); beat = .5
def thud(f=52, d=.42): t = np.arange(int(SR * d)) / SR; return np.sin(2 * np.pi * (f + 46 * np.exp(-t * 34)) * t) * np.exp(-t * 11)
def wire(n, d=.34): t = np.arange(int(SR * d)) / SR; return lp(np.sign(np.sin(2 * np.pi * hz(n) * t)) * np.exp(-t * 13), 900)
for i in range(int(L / beat)):
    at = i * beat; put(c, thud(), at, .9 if i % 2 == 0 else .55)
    if i % 8 not in (3, 6): put(c, wire((33, 33, 34, 33, 33, 36, 33, 32)[i % 8]), at, .30, .25 * (-1) ** i)
    if i % 4 == 3: put(c, thud(47, .3), at + beat * .5, .45)
for k, (ns, at) in enumerate((([57, 58], 0), ([57, 60, 61], 6), ([57, 63], 12), ([56, 57, 62], 18))): put(c, pad(ns, 8, 900 + 150 * k, 4, 2.0, .6), at, .5, .3 * (-1) ** k)
for n, at in ((88, 7.5), (86, 13.5), (81, 19.5)): put(c, felt(n, 3, .8), at, .16, .4)
save('run', ring(hall(c, .25, 1.8)), .62)

# τέλη: το ίδιο μοτίβο. 1 λύνεται, 2 ξεκουρδίζει, 3 μένει στη μέση
c = canvas(34)
for i, (n, at) in enumerate(((76, .6), (74, 2.2), (69, 3.8), (71, 5.4), (73, 8.6), (76, 12), (74, 13.6), (73, 15.2), (69, 18.4), (64, 21), (69, 24))): put(c, felt(n, 7, .58), at, .45, -.2 + .04 * i)
for ns, at, d in (([45, 52, 57], .4, 8), ([45, 52, 61], 8.2, 5), ([50, 57, 66], 11.8, 7), ([45, 52, 61, 64], 18, 15)): put(c, pad(ns, d, 700, 2, 4), at, .55); put(c, felt(ns[0], 8, .45), at, .36, -.2)
save('end1', hall(c), .55)
c = canvas(32)
for i, (n, at) in enumerate(zip(M + M, (.6, 2.2, 3.8, 5.4, 11, 12.9, 15.0, 18.4))): put(c, felt(n - (12 if i > 3 else 0), 7, .6, 0 if i < 2 else -18 * (i - 1)), at, .45, .1 * (-1) ** i)
put(c, pad([33, 45, 46], 28, 420, 6, 7, 1.0), 3, .8); put(c, pad([57, 58, 64], 14, 900, 7, 6, 1.2), 14, .34, .3)
save('end2', hall(c), .55)
c = canvas(28); t = np.arange(int(SR * .8)) / SR; bell = lp((np.sin(2 * np.pi * 420 * t) + .8 * np.sin(2 * np.pi * 445 * t)) * (.55 + .45 * np.sign(np.sin(2 * np.pi * 22 * t))) * np.minimum(1, t / .01) * np.minimum(1, (.8 - t) / .12), 900)
for n, at in zip(M[:3], (.6, 2.4, 4.4)): put(c, felt(n, 8, .55), at, .45)
for at in (9, 12.2, 15.4, 18.6): put(c, bell, at, .10 * (1 - at / 30), .3)
put(c, pad([45, 52], 22, 380, 6, 8), 2, .5); put(c, felt(69, 8, .5), 21.5, .3)
save('end3', hall(c, .6), .5)
