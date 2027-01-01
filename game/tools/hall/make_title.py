"""Οι στρώσεις της αρχικής οθόνης: python3 tools/hall/make_title.py <φάκελος του title.js> (από το game/)."""
import os, sys
import numpy as np
from PIL import Image
d = sys.argv[1]; os.makedirs('title', exist_ok=True)
for k in ('ruin', 'thing', 'bulb', 'alive'):
    p = f'{d}/{k}/{k}.png' if os.path.isdir(f'{d}/{k}') else f'{d}/{k}.png'; im = Image.open(p).convert('RGB'); w, h = im.size
    if k == 'bulb': im = im.resize((w // 2, h // 2), Image.LANCZOS)
    im.save(f'title/{k}.webp', quality=97, method=6)
    if k == 'ruin':
        z = np.fromfile(os.path.join(os.path.dirname(p), 'z.raw'), np.uint8).reshape(h, w); Image.fromarray(z).resize((w // 2, h // 2), Image.BOX).convert('RGB').save('title/z.webp', lossless=True, method=6)
for f in sorted(os.listdir('title')):
    if f.endswith('.webp'):
        open(f'title/{f}.import', 'w').write('[remap]\n\nimporter="keep"\n'); print(f, os.path.getsize('title/' + f) // 1024, 'KB')
