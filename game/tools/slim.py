"""Μικραίνει τη λήψη. Τρέχει από το game/ μετά από κάθε εξαγωγή του Blender: python3 tools/slim.py
Πλέγματα: στρογγύλεμα και brotli αντί για deflate. Υφές: webp 82. Ψημένο φως: μένει χωρίς απώλειες (αλλιώς το webp
θα ανακάτευε το φως της μιας λάμπας με της άλλης), μόνο στρογγυλεμένο ανά 3 στάθμες. Ό,τι έχει ήδη περάσει, το αφήνει όπως είναι.
Θέλει numpy, pillow, brotli."""
import glob, io, json, os, struct, zlib
import brotli, numpy as np
from PIL import Image

def read(p):
    d = open(p, 'rb').read(); size = struct.unpack('<I', d[:4])[0]
    if d[4] != 0x78: return None                      # ήδη brotli
    b = zlib.decompress(d[4:]); assert len(b) == size; return b

def write(p, b):
    open(p, 'wb').write(struct.pack('<I', len(b)) + brotli.compress(b, quality=11, lgwin=24))

def level(p, b):
    """Στρογγυλεύει θέσεις, κάθετους, υφές και φως. Στις χαρτογραφημένες κορυφές το φως ανά κορυφή δεν διαβάζεται ποτέ."""
    b = bytearray(b); hn = struct.unpack('<I', b[:4])[0]; h = json.loads(b[4:4 + hn]); at = 4 + hn
    for su in h['surfaces']:
        v = su[2]; parts = {}
        for k, w, q in (('pos', 3, 1024), ('nrm', 3, 64), ('tan', 4, 32), ('uv', 2, 1024), ('uv2', 2, 0), ('col', 4, 384), ('cus', 4, 0)):
            a = np.frombuffer(b, '<f4', v * w, at).reshape(v, w).copy()
            if q: a = (np.round(a * q) / q).astype('<f4') + np.float32(0)
            parts[k] = (at, a); at += v * w * 4
        parts['col'][1][parts['uv2'][1][:, 0] >= 0] = 0
        for o, a in parts.values(): b[o:o + a.nbytes] = a.tobytes()
        at += su[3] * 4
    write(p, bytes(b))

for p in sorted(glob.glob('level/*.bin') + glob.glob('people/*.bin')):
    b = read(p)
    if b is None: continue
    n = os.path.getsize(p)
    level(p, b) if p.endswith('corridors.bin') else write(p, b)
    print(p, n // 1024, '->', os.path.getsize(p) // 1024, 'KB')

for p in sorted(glob.glob('level/*.webp') + glob.glob('people/*.webp')):
    n = os.path.getsize(p); im = Image.open(p); out = io.BytesIO()
    if im.info.get('exif', b'').endswith(b'slim'): continue        # έχει ήδη περάσει
    if p == 'level/light.webp':
        a = np.asarray(im.convert('RGB'))
        Image.fromarray((np.minimum((a.astype(int) + 1) // 3 * 3, 255)).astype('u1'), 'RGB').save(out, 'WEBP', lossless=True, quality=100, method=6, exif=b'slim')
    else:
        if n < 60000: continue
        im.load(); im.save(out, 'WEBP', quality=82, method=6, exif=b'slim')
        if out.tell() > n * .8: continue             # δεν αξίζει η απώλεια
    open(p, 'wb').write(out.getvalue()); print(p, n // 1024, '->', out.tell() // 1024, 'KB')

for p in sorted(glob.glob('small/*.raw')):                          # υφές κινητού από το tools/small.gd
    d = open(p, 'rb').read(); open(p[:-3] + 'bin', 'wb').write(d[:12] + brotli.compress(d[12:], quality=11, lgwin=24)); os.remove(p)
