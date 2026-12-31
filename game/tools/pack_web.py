"""Το web παίρνει δύο πακέτα: index.pck για υπολογιστή, mobile.pck για κινητό. Διαλέγει η σελίδα, με τον ίδιο έλεγχο που κάνει και το main.gd.
python3 tools/pack_web.py <φάκελος του web export> <mobile.pck>"""
import hashlib, json, os, re, shutil, sys
d, pck = sys.argv[1:3]; shutil.copy(pck, f'{d}/mobile.pck')
p = f'{d}/index.html'; s = open(p, encoding='utf-8').read()
c = json.loads(re.search(r'const GODOT_CONFIG = (\{.*\});', s)[1]); c['fileSizes']['mobile.pck'] = os.path.getsize(f'{d}/mobile.pck')
s = re.sub(r'const GODOT_CONFIG = \{.*\};', lambda m: "const GODOT_CONFIG = " + json.dumps(c) + ";\nif (!matchMedia('(pointer: fine)').matches) GODOT_CONFIG.mainPack = 'mobile.pck';", s)
open(p, 'w', encoding='utf-8').write(s)
p = f'{d}/index.service.worker.js'; s = open(p, encoding='utf-8').read(); a = 'const CACHEABLE_FILES = ["index.wasm","index.pck"];'; assert a in s
# ό,τι δεν χρησιμοποιεί η συσκευή δεν κατεβαίνει ποτέ: το ένα από τα δύο πακέτα αρκεί για να ανοίξει χωρίς δίκτυο
s = s.replace(a, 'const CACHEABLE_FILES = ["index.wasm","index.pck","mobile.pck"];')
b = 'const missing = fullCache.some((v) => v === undefined);'; assert b in s
s = s.replace(b, "const missing = FULL_CACHE.some((n, i) => !n.endsWith('.pck') && fullCache[i] === undefined) || !FULL_CACHE.some((n, i) => n.endsWith('.pck') && fullCache[i] !== undefined);")
open(p, 'w', encoding='utf-8').write(s); print('index.pck', c['fileSizes']['index.pck'] // 1024, 'KB, mobile.pck', c['fileSizes']['mobile.pck'] // 1024, 'KB')
p = f'{d}/version.json'; v = json.load(open(p)); v['mobile_sha256'] = hashlib.sha256(open(f'{d}/mobile.pck', 'rb').read()).hexdigest(); v['sha256'] = hashlib.sha256(open(f'{d}/index.pck', 'rb').read()).hexdigest(); open(p, 'w').write(json.dumps(v) + '\n')
