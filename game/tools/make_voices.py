"""Φτιάχνει τις φωνές σε voice/<γλώσσα>/<md5 του «ρόλος|φράση»>.ogg με το Supertonic 3 (συνθετική ομιλία, OpenRAIL-M).
godot --headless --path . -s tools/lines.gd -- /tmp/lines.json && python3 tools/make_voices.py <φάκελος μοντέλου> /tmp/lines.json
Μοντέλο: sherpa-onnx-supertonic-3-tts-int8 από τα releases του k2-fsa/sherpa-onnx (tts-models). Θέλει sherpa-onnx, numpy, soundfile, ffmpeg.
Φτιάχνει μόνο όσες λείπουν και σβήνει όσες δεν λέγονται πια."""
import glob, hashlib, json, os, re, subprocess, sys, tempfile
import numpy as np, sherpa_onnx, soundfile as sf

M, lines = sys.argv[1] + '/', json.load(open(sys.argv[2], encoding='utf-8'))
tts = sherpa_onnx.OfflineTts(sherpa_onnx.OfflineTtsConfig(model=sherpa_onnx.OfflineTtsModelConfig(supertonic=sherpa_onnx.OfflineTtsSupertonicModelConfig(
    duration_predictor=M + 'duration_predictor.int8.onnx', text_encoder=M + 'text_encoder.int8.onnx', vector_estimator=M + 'vector_estimator.int8.onnx',
    vocoder=M + 'vocoder.int8.onnx', tts_json=M + 'tts.json', unicode_indexer=M + 'unicode_indexer.bin', voice_style=M + 'voice.bin'), num_threads=4)))
PHONE = 'highpass=f=250,lowpass=f=4200,acompressor=threshold=-20dB:ratio=2'
ROOM = 'aecho=.9:.8:25|45:.10|.05'
IT = 'asetrate=38808,aresample=44100,aecho=.9:.8:90:.18'
# ρόλος: (φωνή, ταχύτητα, χρώμα)
ROLE = {'maria': (0, 1.05, PHONE), 'mariaf': (0, 1.05, ROOM), 'sarri': (2, .86, PHONE), 'sarrif': (2, .9, ROOM), 'manos': (7, 1.0, ROOM),
        'vergou': (3, .95, ROOM), 'line': (3, .98, PHONE), 'it': (6, .95, IT)}

def say(role, text, lang):
    sid, speed, fx = ROLE[role]; seg = []; sr = 44100
    text = text.replace('Δρ.', 'Δόκτωρ').replace('Dr.', 'Doctor')       # η τελεία δεν είναι τέλος πρότασης
    parts = [p for p in re.split(r'(?<=[.!;?…])\s+', text.replace('«', '').replace('»', '').replace('"', '')) if p.strip()]
    for i, p in enumerate(parts):
        g = sherpa_onnx.GenerationConfig(); g.sid = sid; g.num_steps = 32; g.silence_scale = .6; g.extra = {'lang': lang}
        g.speed = speed * (1.08 if p.endswith('!') else .9 if p.endswith(('...', '…')) else 1.0)
        a = tts.generate(p, g); sr = a.sample_rate; seg.append(np.array(a.samples))
        if i < len(parts) - 1: seg.append(np.zeros(int(sr * (.45 if len(p) < 14 else .28))))
    return np.concatenate(seg), sr, fx

part, parts_n = map(int, sys.argv[3].split('/')) if len(sys.argv) > 3 else (0, 1)      # 0/4, 1/4…: μοιράζει τη δουλειά σε παράλληλες εκτελέσεις
want = set()
with tempfile.TemporaryDirectory() as tmp:
    for lang, L in lines.items():
        os.makedirs('voice/' + lang, exist_ok=True)
        for n, key in enumerate(L):
            role, text = key.split('|', 1)
            out = f'voice/{lang}/{hashlib.md5(key.encode()).hexdigest()}.ogg'; want.add(out)
            if os.path.exists(out) or n % parts_n != part: continue
            x, sr, fx = say(role, text, lang); sf.write(tmp + '/in.wav', x, sr)
            subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', tmp + '/in.wav', '-af', fx, '-ac', '1', tmp + '/fx.wav'], check=True)
            y, sr = sf.read(tmp + '/fx.wav'); sf.write(tmp + '/in.wav', y / max(abs(y).max(), 1e-9) * .8, sr)
            subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', tmp + '/in.wav', '-ar', '22050', '-c:a', 'libvorbis', '-q:a', '0', out], check=True)
            print(lang, n + 1, len(L), role, text[:50], flush=True)
for f in glob.glob('voice/*/*.ogg'):
    if f.replace(os.sep, '/') not in want: os.remove(f); print('σβήστηκε', f)
