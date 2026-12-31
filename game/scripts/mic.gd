class_name Mic
extends Node
## Η δοκιμή γραμμής. Γράφει δύο δευτερόλεπτα φωνής, μόνο στο κινητό (user://), και τα παίζει αργότερα παραμορφωμένα.
const FILE := "user://line_test.res"
const MAX := 5.0
var cap: AudioEffectCapture
var src: AudioStreamPlayer
var out: AudioStreamPlayer
var frames := PackedVector2Array()
var on := false
var level := 0.0
var clip: AudioStreamWAV

func _ready() -> void:
	var i := AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i, "Mic"); AudioServer.set_bus_mute(i, true); cap = AudioEffectCapture.new(); cap.buffer_length = .5; AudioServer.add_bus_effect(i, cap)
	i = AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i, "You"); AudioServer.set_bus_send(i, "Voice")
	var hp := AudioEffectHighPassFilter.new(); hp.cutoff_hz = 330; var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 2700
	var ds := AudioEffectDistortion.new(); ds.mode = AudioEffectDistortion.MODE_OVERDRIVE; ds.drive = .28; ds.post_gain = -2; var rv := AudioEffectReverb.new(); rv.room_size = .7; rv.wet = .3; rv.dry = .9
	for e in [hp, lp, ds, rv]: AudioServer.add_bus_effect(i, e)
	src = AudioStreamPlayer.new(); src.bus = "Mic"; add_child(src); out = AudioStreamPlayer.new(); out.bus = "You"; add_child(out)
	if ResourceLoader.exists(FILE): clip = load(FILE) as AudioStreamWAV

func allowed() -> bool: return OS.get_name() != "Android" or "android.permission.RECORD_AUDIO" in OS.get_granted_permissions()
func ask() -> void: if not allowed(): OS.request_permission("RECORD_AUDIO")
func arm() -> void:
	if src.playing: return
	_session("play-and-record"); src.stream = AudioStreamMicrophone.new(); src.play(); cap.clear_buffer()
func stop() -> void: on = false; src.stop(); src.stream = null; _session("playback")
## iPhone: με "playback" ακούγεται ο ήχος και με το κινητό στο αθόρυβο, αλλά το μικρόφωνο θέλει "play-and-record".
func _session(kind: String) -> void:
	if OS.has_feature("web"): JavaScriptBridge.eval("if (navigator.audioSession) navigator.audioSession.type = '%s'" % kind)
func forget() -> void:
	clip = null
	if FileAccess.file_exists(FILE): DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))

func start() -> void: frames.clear(); cap.clear_buffer(); on = true
func step(_d: float) -> void:
	if not src.playing: return
	var n := cap.get_frames_available(); if n <= 0: return
	var b := cap.get_buffer(n); var pk := 0.0
	for i in range(0, b.size(), 8): pk = maxf(pk, absf(b[i].x))
	level = lerpf(level, minf(1, pk * 3), .5)
	if on and frames.size() < MAX * AudioServer.get_mix_rate(): frames.append_array(b)

## Κρατά ό,τι ειπώθηκε. false αν δεν ακούστηκε τίποτα.
func finish() -> bool: on = false; return keep(frames, AudioServer.get_mix_rate())

func keep(f: PackedVector2Array, rate: float) -> bool:
	var pk := 0.0; var a := -1; var b := -1
	for v in f: pk = maxf(pk, absf(v.x))
	if pk < .012 or f.size() < rate * .5: return false
	for i in f.size():
		if absf(f[i].x) > pk * .12: 
			if a < 0: a = i
			b = i
	a = maxi(0, a - int(rate * .06)); b = mini(f.size() - 1, b + int(rate * .15)); if b - a < rate * .35: return false
	var by := PackedByteArray(); by.resize((b - a) * 2)
	for i in b - a: by.encode_s16(i * 2, int(clampf(f[a + i].x / pk * .85, -1, 1) * 32767))
	clip = AudioStreamWAV.new(); clip.format = AudioStreamWAV.FORMAT_16_BITS; clip.mix_rate = int(rate); clip.data = by; ResourceSaver.save(clip, FILE); return true

## Η φωνή σου, από την άλλη άκρη. Επιστρέφει διάρκεια, 0 αν δεν υπάρχει.
func say(vol := 1.0, pitch := .86) -> float:
	if clip == null: return 0.0
	out.stream = clip; out.volume_db = linear_to_db(vol); out.pitch_scale = pitch; out.play(); return clip.get_length() / pitch
