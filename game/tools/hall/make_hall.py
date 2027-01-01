"""Υφές του νότιου διαδρόμου από την ταινία: node tools/hall/bake.js <tmp> και μετά python3 tools/hall/make_hall.py <tmp> (από το game/)."""
import sys, numpy as np
from PIL import Image
D = sys.argv[1]; J = {'wall': (4096, 1536), 'floor': (4096, 1366), 'ceil': (2048, 684)}
for k, (w, h) in J.items():
    d = np.fromfile(f'{D}/{k}_d.raw', 'u1').reshape(h, w, 4)[::-1]; m = np.fromfile(f'{D}/{k}_m.raw', 'u1').reshape(h, w, 4)[::-1, :, :3]
    Image.fromarray(d, 'RGBA').save(f'level/hall_{k}_d.webp', quality=86, method=6, alpha_quality=80, exact=True, exif=b'slim'); Image.fromarray(m, 'RGB').save(f'level/hall_{k}_m.webp', quality=86, method=6, exif=b'slim')
w = [np.asarray(Image.open(f'{D}/{n}_{l}.png').convert('RGB')) for n, l in (('words', 'el'), ('words', 'en'), ('paper', 'el'), ('paper', 'en'))]
# μία υφή για όλα τα γραπτά: κόκκινο/πράσινο κανάλι ελληνικά/αγγλικά για τον τοίχο, από κάτω τα δύο χαρτιά
a = np.zeros((1024, 2048, 3), 'u1'); a[:512, :1024, 0] = w[0][..., 0]; a[:512, 1024:, 0] = w[1][..., 0]
for i in (0, 1): p = np.asarray(Image.fromarray(w[2 + i]).resize((1024, 512), Image.LANCZOS)); a[512:, i * 1024:(i + 1) * 1024] = p
Image.fromarray(a).save('level/hall_text_d.webp', quality=88, method=6, exif=b'slim')
