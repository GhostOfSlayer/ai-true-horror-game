"""Φωνές του παιχνιδιού: voice/<γλώσσα>/<md5 του «ρόλος|φράση»>.ogg
  godot --headless --path . -s tools/lines.gd -- /tmp/lines.json
  python3 tools/make_voices.py /tmp/lines.json <φάκελος μοντέλου Supertonic 3 ή -> [0/4]
Για κάθε ατάκα ψάχνει πρώτα ηχογράφηση ηθοποιού: ../voices/rec/<el|en>/<όνομα από το ../voices/lines.csv>.(wav|flac|ogg|mp3|m4a).
Αν δεν υπάρχει, τη λέει η συνθετική φωνή (OpenRAIL-M). Το χρώμα του τηλεφώνου, οι ανάσες και τα λάθη του αντιγράφου μπαίνουν εδώ, άρα οι ηχογραφήσεις δίνονται καθαρές.
Φτιάχνει μόνο όσες λείπουν ή έχουν νεότερη ηχογράφηση, και σβήνει όσες δεν λέγονται πια. Με «-» δουλεύει χωρίς μοντέλο, μόνο με τις ηχογραφήσεις.
Οι στεγνές συνθετικές μένουν στο VOICE_RAW (προεπιλογή /tmp/voice_raw), ώστε να αλλάζει το φινίρισμα χωρίς νέα σύνθεση.
Μοντέλο: sherpa-onnx-supertonic-3-tts-int8 από τα releases του k2-fsa/sherpa-onnx (tts-models). Θέλει sherpa-onnx, numpy, scipy, soundfile, ffmpeg."""
import glob, hashlib, json, os, re, subprocess, sys, tempfile
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt

SR = 44100
PHONE = 'highpass=f=250,lowpass=f=4200,acompressor=threshold=-20dB:ratio=2'
ROOM = 'aecho=.9:.8:25|45:.10|.05'
IT = 'asetrate=38808,aresample=44100,aecho=.9:.8:90:.18'            # η δική σου φωνή, όπως την κρατάει αυτό
MIX = 'asetrate=41200,aresample=44100,aecho=.9:.8:90:.18'           # η φωνή άλλου μέσα από το ίδιο στόμα
# ρόλος: (συνθετική φωνή, ταχύτητα, χρώμα, ύψος ανάσας)
ROLE = {'maria': (0, 1.05, PHONE, 1.15), 'mariaf': (0, 1.05, ROOM, 1.15), 'sarri': (2, .86, PHONE, 1.0), 'sarrif': (2, .9, ROOM, 1.0), 'manos': (7, 1.0, ROOM, .8),
        'vergou': (3, .95, ROOM, 1.2), 'line': (3, .98, PHONE, 1.2), 'it': (6, .95, IT, 1), 'it_sarri': (2, .86, MIX, 1), 'it_line': (3, .98, MIX, 1), 'it_maria': (0, 1.05, MIX, 1)}
RAW = os.environ.get('VOICE_RAW', '/tmp/voice_raw'); REC = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../voices/rec')
key = lambda role, text: hashlib.md5(f'{role}|{text}'.encode()).hexdigest()
tts = None

def synth(role, text, lang):
    """Στεγνή συνθετική φωνή, με απόλυτη σιωπή ανάμεσα στις προτάσεις."""
    global tts
    sid, speed = ROLE[role][:2]; f = f'{RAW}/{lang}_{key(f"{sid}:{speed}", text)}.wav'
    if os.path.exists(f): return sf.read(f)[0]
    import sherpa_onnx
    if tts is None:
        M = sys.argv[2] + '/'
        tts = sherpa_onnx.OfflineTts(sherpa_onnx.OfflineTtsConfig(model=sherpa_onnx.OfflineTtsModelConfig(supertonic=sherpa_onnx.OfflineTtsSupertonicModelConfig(
            duration_predictor=M + 'duration_predictor.int8.onnx', text_encoder=M + 'text_encoder.int8.onnx', vector_estimator=M + 'vector_estimator.int8.onnx',
            vocoder=M + 'vocoder.int8.onnx', tts_json=M + 'tts.json', unicode_indexer=M + 'unicode_indexer.bin', voice_style=M + 'voice.bin'), num_threads=int(os.environ.get('OMP_NUM_THREADS', 4)))))
    seg = []; say = text.replace('Δρ.', 'Δόκτωρ').replace('Dr.', 'Doctor')       # η τελεία δεν είναι τέλος πρότασης
    parts = [p for p in re.split(r'(?<=[.!;?…])\s+', re.sub('[«»"]', '', say)) if p.strip()]
    for i, p in enumerate(parts):
        g = sherpa_onnx.GenerationConfig(); g.sid = sid; g.num_steps = 32; g.silence_scale = .6; g.extra = {'lang': lang}
        g.speed = speed * (1.08 if p.endswith('!') else .9 if p.endswith(('...', '…')) else 1.0)
        a = tts.generate(p, g); assert a.sample_rate == SR; seg.append(np.array(a.samples))
        if i < len(parts) - 1: seg.append(np.zeros(int(SR * (.45 if len(p) < 14 else .28))))
    x = np.concatenate(seg); os.makedirs(RAW, exist_ok=True); sf.write(f + f'.{os.getpid()}.wav', x, SR); os.replace(f + f'.{os.getpid()}.wav', f); return x

# ---------------------------------------------------------------- φινίρισμα
def spans(x, quiet=.16):
    """Πού μιλάει: [(αρχή, τέλος)], με σιωπή τουλάχιστον quiet ανάμεσα."""
    n = SR // 100; e = np.sqrt(np.array([np.mean(x[i:i + n] ** 2) for i in range(0, len(x), n)])); on = np.where(e > e.max() * .012)[0]; out = []
    for i in on:
        if out and (i - out[-1][1]) * n < quiet * SR: out[-1][1] = i
        else: out.append([i, i])
    return [(max(0, a * n - n), min(len(x), (b + 2) * n)) for a, b in out]

def band(x, a, b): return sosfilt(butter(2, [a, b], 'band', fs=SR, output='sos'), x)

def breath(R, k, d):
    """Μικρή εισπνοή. k: 0.8 άντρας ως 1.2 νεαρή γυναίκα."""
    n = int(SR * d); t = np.linspace(0, 1, n); w = R.normal(size=n)
    y = band(w, 900 * k, 1900 * k) * .9 + band(w, 2500 * k, 4300 * k) * .55 + band(w, 300 * k, 700 * k) * .25
    return y / np.abs(y).max() * np.clip(t / .55, 0, 1) ** 1.5 * np.clip((1 - t) / .22, 0, 1)

def joined(parts, fade=.004):
    """Ενώνει κομμάτια χωρίς «κλικ»."""
    f = int(SR * fade); out = parts[0].copy()
    for p in parts[1:]:
        p = p.copy(); q = min(f, len(p), len(out)); r = np.linspace(0, 1, q); out[-q:] = out[-q:] * (1 - r) + p[:q] * r; out = np.concatenate([out, p[q:]])
    return out

def bend(x, ratio):
    """Αλλάζει το ύψος μέσα στη λέξη. ratio: ένας λόγος ανά δείγμα."""
    pos = np.cumsum(ratio); pos = pos[pos < len(x) - 1]; return np.interp(pos, np.arange(len(x)), x)

def human(x, R, k, real, near):
    """Ο άνθρωπος παίρνει ανάσα. Στην ηχογράφηση υπάρχει ήδη."""
    if real: return x
    s = spans(x); pk = np.abs(x).max(); out = []; g = .085 if near else .06
    if sum(b - a for a, b in s) > 1.7 * SR: out += [breath(R, k, R.uniform(.26, .36)) * pk * g, np.zeros(int(SR * .05))]
    for i, (a, b) in enumerate(s):
        out.append(x[a:b])
        if i == len(s) - 1: break
        gap = min(.65, (s[i + 1][0] - b) / SR)
        if b - a > 1.1 * SR: d = R.uniform(.24, .34); out += [np.zeros(int(SR * .09)), breath(R, k, d) * pk * g, np.zeros(int(SR * max(.04, gap - d - .09)))]
        else: out.append(np.zeros(int(SR * gap)))
    return np.concatenate(out)

def wrong(x, R, level):
    """Το αντίγραφο: καμία ανάσα και κολλημένες προτάσεις, λάθος τονισμός, και στο 2 μια κομμένη λέξη."""
    seg = [x[a:b].copy() for a, b in spans(x)]; i = max(range(len(seg)), key=lambda q: len(seg[q]))
    # τονισμός: μια συλλαβή στη μέση ανεβαίνει, και το τέλος δεν κατεβαίνει όπως θα έπρεπε
    p = seg[i]; n = len(p); c = R.uniform(.35, .6); w = .11 if level == 2 else .07; t = np.arange(n) / n
    up = (.30 if level == 2 else .15) * np.exp(-((t - c) / w) ** 2); end = (.20 if level == 2 else .10) * np.clip((t - .72) / .28, 0, 1); seg[i] = bend(p, 1 + up + end)
    if level == 2 and len(seg[i]) > .55 * SR:      # κομμένη λέξη: λείπει ένα κομμάτι, και το προηγούμενο ακούγεται δύο φορές
        p = seg[i]; a = int(len(p) * R.uniform(.55, .7)); cut = int(SR * R.uniform(.06, .09)); rep = int(SR * R.uniform(.07, .1))
        seg[i] = joined([p[:a], p[a - rep:a], p[a + cut:]])
    parts = []
    for q in seg: parts += [q, np.zeros(int(SR * (.05 if level == 2 else .09)))]
    y = np.concatenate(parts[:-1]); e = np.sqrt(sosfilt(butter(1, 6, fs=SR, output='sos'), y ** 2).clip(1e-9)); return y * (e.max() / e.clip(e.max() * .12)) ** (.45 if level == 2 else .3)      # ίδια ένταση παντού, σαν διαβασμένο

ACC = dict(zip('άέήίόύώ', 'αεηιουω')); BACK = {v: k for k, v in ACC.items()}
def misplace(text):
    """Μετακινεί τον τόνο μιας λέξης με τρεις συλλαβές και πάνω."""
    words = [w for w in re.findall(r'\w+', text) if len(re.findall('[αεηιουωάέήίόύώ]+', w.lower())) >= 3 and re.search('[άέήίόύώ]', w)]
    if not words: return text
    w = max(words, key=len); m = re.search('[άέήίόύώ]', w); g = list(re.finditer('[αεηιουωάέήίόύώ]+', w)); at = [q.start() <= m.start() < q.end() for q in g].index(True)
    to = g[at + 1] if at + 1 < len(g) else g[at - 1]; s = list(w); s[m.start()] = ACC[m[0]]; j = to.end() - 1
    if s[j] not in BACK: return text
    s[j] = BACK[s[j]]; return text.replace(w, ''.join(s), 1)

def finish(x, role, level, k, real, tmp):
    """Από καθαρή φωνή σε αρχείο παιχνιδιού. level: 0 άνθρωπος, 1 καλό αντίγραφο, 2 κακό αντίγραφο."""
    fx, high = ROLE[role][2:]; R = np.random.default_rng(int(k[:8], 16)); a = spans(x); x = x[a[0][0]:a[-1][1]]
    y = human(x, R, high, real, fx == ROOM) if level == 0 else wrong(x, R, level)
    sf.write(tmp + '/in.wav', y / max(np.abs(y).max(), 1e-9) * .8, SR)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', tmp + '/in.wav', '-af', fx, '-ac', '1', tmp + '/fx.wav'], check=True)
    y, sr = sf.read(tmp + '/fx.wav'); sf.write(tmp + '/in.wav', y / max(np.abs(y).max(), 1e-9) * .8, sr)

def main():
    lines, model = json.load(open(sys.argv[1], encoding='utf-8')), sys.argv[2]; part, of = map(int, sys.argv[3].split('/')) if len(sys.argv) > 3 else (0, 1)
    want = set(); jobs = []; recs = {}
    for f in glob.glob(REC + '/*/*.*'):
        lang, n = f.replace(os.sep, '/').split('/')[-2:]; recs[lang, n.rsplit('.', 1)[0]] = f
    for e in lines:
        for lang in ('el', 'en'):
            for lv in ([2] if e['role'].startswith('it') else {0: [0], 1: [1, 2], 2: [0, 1, 2]}[e['copy']]):
                k = key(e['role'] + (f'~{lv}' if lv and not e['role'].startswith('it') else ''), e[lang]); out = f'voice/{lang}/{k}.ogg'; want.add(out); rec = lv and recs.get((lang, e['f'].replace('w6e', 'f6ex'))) or recs.get((lang, e['f']))      # τη λέξη η ψεύτικη τη λέει αλλιώς, αν ηχογραφήθηκε
                if not os.path.exists(out) or rec and os.path.getmtime(rec) > os.path.getmtime(out): jobs.append((e, lang, lv, k, out, rec))
    with tempfile.TemporaryDirectory() as tmp:
        for n, (e, lang, lv, k, out, rec) in enumerate(jobs):
            if n % of != part or not rec and model == '-': continue
            os.makedirs('voice/' + lang, exist_ok=True)
            if rec: subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', rec, '-ac', '1', '-ar', str(SR), '-af', 'highpass=f=70', tmp + '/rec.wav'], check=True); x = sf.read(tmp + '/rec.wav')[0]
            else: x = synth(e['role'], misplace(e[lang]) if lv == 2 and lang == 'el' and not e['role'] == 'it' else e[lang], lang)
            finish(x, e['role'], lv, k, bool(rec), tmp)
            subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', tmp + '/in.wav', '-ar', '22050', '-c:a', 'libvorbis', '-q:a', '0', out], check=True)
            print(lang, n + 1, len(jobs), 'ηχογράφηση' if rec else 'συνθετική', e['f'], lv, e[lang][:50], flush=True)
    for f in glob.glob('voice/*/*.ogg') if part == 0 else []:
        if f.replace(os.sep, '/') not in want: os.remove(f); print('σβήστηκε', f)

if __name__ == '__main__': main()
