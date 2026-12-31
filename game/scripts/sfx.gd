class_name Sfx
extends Node
## Ήχοι: επίπεδοι, στον χώρο, βρόχοι και φωνές.
## Οι φράσεις είναι ηχογραφημένες (voice/, από tools/make_voices.py). Όποια λείπει, λέγεται με συλλαβές χωρίς λέξεις.
var flat: Array = []
var space: Array = []
var loops := {}
var near: Array = []          # δύο κανάλια ομιλίας από το ακουστικό και δύο στον χώρο, εναλλάξ
var near3: Array = []
var turn := 0
## Αυτά ανεβοκατεβαίνουν με την «Ατμόσφαιρα». Ό,τι σε προειδοποιεί (σύρσιμο, βόμβος, παράσιτα) μένει στα εφέ.
const AMB := ["room", "water", "washer", "generator", "dial", "wind", "drip"]
var talk1: AudioStreamPlayer    # η ηχογραφημένη φράση, από κοντά στο αυτί ή στον χώρο
var talk3: AudioStreamPlayer3D
var speech: Array = []        # [χρόνος, συλλαβή, τόνος]
var speech_t := 0.0
var speech_who := ""
var speech_pos: Variant = null
var speech_vol := 1.0
var cache := {}
var rng := RandomNumberGenerator.new()
## ρόλος: [φωνή, από τηλέφωνο]
const VOICES := {"manos": ["manos", false], "sarri": ["sarri", true], "sarrif": ["sarri", false], "vergou": ["vergou", false], "line": ["vergou", true], "maria": ["maria", true], "mariaf": ["maria", false], "it": ["it", false]}
const SYL := 14

func _ready() -> void:
	var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -.5; AudioServer.add_bus_effect(0, lim)     # ό,τι κι αν παίζει μαζί, δεν σπάει ο ήχος
	for k in ["Voice", "Fx", "Amb"]: var i := AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i, k)      # οι τρεις εντάσεις των Ρυθμίσεων
	for b in [["World", .32, "Fx"], ["Far", .5, "Fx"], ["AmbWorld", .32, "Amb"]]:
		var i := AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i, b[0]); AudioServer.set_bus_send(i, b[2])
		if b[0] == "Far": var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 620; AudioServer.add_bus_effect(i, lp)
		var rv := AudioEffectReverb.new(); rv.room_size = .62; rv.damping = .55; rv.wet = b[1]; rv.dry = .85; rv.hipass = .1; AudioServer.add_bus_effect(i, rv)
	for i in 8: var p := AudioStreamPlayer.new(); p.bus = "Fx"; add_child(p); flat.append(p)
	for i in 12: space.append(_p3())
	var ph := AudioServer.bus_count; AudioServer.add_bus(ph); AudioServer.set_bus_name(ph, "Phone"); AudioServer.set_bus_send(ph, "Voice")
	var hp := AudioEffectHighPassFilter.new(); hp.cutoff_hz = 420; var lo := AudioEffectLowPassFilter.new(); lo.cutoff_hz = 2900; var ds := AudioEffectDistortion.new(); ds.mode = AudioEffectDistortion.MODE_OVERDRIVE; ds.drive = .22
	for e in [hp, lo, ds]: AudioServer.add_bus_effect(ph, e)
	for i in 2: var q := AudioStreamPlayer.new(); add_child(q); near.append(q); near3.append(_p3())
	# δικός τους δίαυλος χωρίς εφέ: το τηλέφωνο και η ηχώ είναι ήδη μέσα στα αρχεία
	for i in 2: var p := AudioStreamPlayer.new(); p.bus = "Amb"; add_child(p); band.append(p)
	talk1 = AudioStreamPlayer.new(); add_child(talk1); talk1.bus = "Voice"; talk3 = _p3(); talk3.bus = "Voice"

func _p3() -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); p.unit_size = 3.2; p.max_distance = 45; p.bus = "World"; p.attenuation_filter_cutoff_hz = 9000; add_child(p); return p

func get_s(k: String, loop := false) -> AudioStream:
	var id := k + ("*" if loop else "")
	if not cache.has(id):
		var s: AudioStreamWAV = load("res://sfx/%s.wav" % k)
		if loop: s = s.duplicate(); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate)
		cache[id] = s
	return cache[id]

func play(k: String, vol := 1.0, pitch := 1.0) -> void:
	for p in flat:
		if not p.playing: p.stream = get_s(k); p.volume_db = linear_to_db(maxf(vol, .001)); p.pitch_scale = pitch; p.play(); return

func at(k: String, pos: Vector3, vol := 1.0, pitch := 1.0, far := false) -> void:
	for p in space:
		if not p.playing: p.stream = get_s(k); p.bus = "Far" if far else "World"; p.position = pos; p.volume_db = linear_to_db(maxf(vol, .001)); p.pitch_scale = pitch; p.play(); return

## Βρόχος με όνομα. pos == null: παντού.
func loop(k: String, vol: float, pos: Variant = null, file := "") -> void:
	if not loops.has(k):
		if vol <= .001: return
		var p: Node = AudioStreamPlayer.new() if pos == null else _p3()
		if pos == null: add_child(p)
		p.bus = ("Amb" if pos == null else "AmbWorld") if k in AMB else "Fx" if pos == null else "World"
		p.stream = get_s(file if file != "" else k, true); loops[k] = p; p.volume_db = -60; p.play()
	if pos != null: loops[k].position = pos
	loops[k].volume_db = linear_to_db(maxf(vol, .0005))

## Μουσική: λίγα κομμάτια σε λίγες στιγμές. Το προηγούμενο σβήνει όσο μπαίνει το νέο. "" για σιωπή.
const LOOPED := ["title", "run"]
var band: Array = []
var tune := ""
func music(k: String, fade := 1.6) -> void:
	if k == tune: return
	tune = k; band.reverse()
	for i in 2:
		var p: AudioStreamPlayer = band[i]; if p.has_meta("tw") and p.get_meta("tw").is_valid(): p.get_meta("tw").kill()
		var tw := create_tween(); p.set_meta("tw", tw)
		if i == 0 and k != "":
			var s: AudioStreamOggVorbis = load("res://music/%s.ogg" % k); s.loop = k in LOOPED; p.stream = s; p.volume_db = -40 if k in LOOPED else -4; p.play(); tw.tween_property(p, "volume_db", -4.0, .1 if not k in LOOPED else fade)
		else: tw.tween_property(p, "volume_db", -60.0, fade); tw.tween_callback(p.stop)

func stop_loops() -> void:
	for k in loops: loops[k].queue_free()
	loops.clear(); hush()

## Λέει μια γραμμή χωρίς λέξεις: μία συλλαβή κάθε δύο περίπου φωνήεντα, στον ρυθμό που γράφεται το κείμενο. Επιστρέφει τη διάρκεια.
## Το ίδιο κείμενο ακούγεται πάντα ίδιο, άρα όταν το τέρας επαναλαμβάνει κάτι το αναγνωρίζεις.
func say(who: String, text: String, aloud := true, pos: Variant = null, vol := 1.0) -> float:
	hush(); var at := Data.beats(text); var slow := 1.7 if who.begins_with("it") else 1.0; var full: float = (at[-1] if not at.is_empty() else 0.0) * slow + .25
	if not aloud: return full
	var f := voice_file(who, text)
	if not ResourceLoader.exists(f): who = who.get_slice("~", 0).get_slice("_", 0); f = voice_file(who, text)      # χωρίς δικό του αρχείο, λέγεται καθαρά
	if ResourceLoader.exists(f):
		var s: AudioStream = load(f); var q: Node = talk1 if pos == null else talk3
		if pos != null: q.position = pos
		q.stream = s; q.volume_db = linear_to_db(maxf(vol * (1.0 if pos == null else 1.5), .001)); q.play()
		return maxf(full, s.get_length())
	if OS.is_debug_build() and OS.has_environment("NOVOICE"): print("NOVOICE ", who, "|", text)
	rng.seed = hash(text); var last := -9.0; var gap := .30 if who.begins_with("it") else .125; var inside := false
	for i in text.length():
		var v := text[i].to_lower() in "αεηιουωάέήίόύώϊϋΐΰaeiouy"
		if v and not inside and at[i] * slow - last >= gap:
			last = at[i] * slow; var rest := text.substr(i); var end := 99
			for c in ".;,": var e := rest.find(c); if e >= 0: end = mini(end, e)
			var asks: bool = end < 5 and rest[end] == ";"; var falls: bool = end < 4 and rest[end] == "."
			speech.append([last, rng.randi() % SYL, (1.05 - .1 * i / text.length()) * rng.randf_range(.94, 1.07) * (1.24 if asks else .88 if falls else 1.0)])
		inside = v
	rng.randomize(); speech_t = 0; speech_who = who; speech_pos = pos; speech_vol = vol; return full

static func voice_file(who: String, text: String) -> String: return "res://voice/%s/%s.ogg" % [L10n.lang, (who + "|" + text).md5_text()]

func hush() -> void:
	speech.clear(); talk1.stop(); talk3.stop()

## Στην παύση σταματά και η φράση, και συνεχίζει από εκεί που έμεινε.
func freeze(on: bool) -> void:
	for p in band: p.stream_paused = on
	talk1.stream_paused = on; talk3.stream_paused = on

func step(d: float) -> void:
	if speech.is_empty(): return
	speech_t += d
	if speech_t < speech[0][0]: return
	var s: Array = speech.pop_front(); var V: Array = VOICES.get(speech_who, VOICES.it); turn = 1 - turn; var p: Node = near[turn] if speech_pos == null else near3[turn]
	p.stream = get_s("v_%s_%d" % [V[0], s[1]]); p.bus = "Phone" if V[1] else "Voice"; p.pitch_scale = s[2]; p.volume_db = linear_to_db(maxf(speech_vol * (1.6 if speech_pos != null else .8), .001))
	if speech_pos != null: p.position = speech_pos
	p.play()
