extends Node3D
## Παίκτης, κάμερα, ήχος, χρήση αντικειμένων και αποθήκευση. Τι συμβαίνει το λέει το story.gd.
const RUN := 2.9
const EYE := 1.62
const SAVE := "user://syndromitis.json"
var plan: Plan
var world: World
var sub: Subscriber
var hud: Hud
var sfx: Sfx
var story: Story
var app: App
var mic: Mic
var scares: Scares
var wings: Wings
var cam: Camera3D
var torch: SpotLight3D
var face: OmniLight3D
var fill: OmniLight3D
var fx: ShaderMaterial
var film: TitleFilm
var fx_rect: ColorRect
var env: Environment
var people: Array = []
var uses: Array = []
var state := "title"            # title, play, caught, end
var g := {}
const MENUS := ["pause", "settings", "how", "privacy", "confirm", "feedback", "keys", "warn"]
var opt := {"voice": true, "sens": 4, "far": 0, "ends": [], "last": -1, "lang": "", "vol": 8, "vib": true, "size": 0, "stats": true, "calm": false, "called": false, "bright": 3, "gfx": 1, "vvol": 8, "fvol": 8, "avol": 8, "flash": true, "warned": false, "keys": {}}
var pos := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var vel := 0.0
var still_for := 9.0
var bob := 0.0
var foot_n := 0
var trail: Array = []
var goal: Variant = null
var marked := ""
var map_note := ""
var phones_on := false
var ring_cd := 0.0
var noise_matters := false
var has_torch := false
var frozen := false
var t := 0.0
var caught_by := ""
var grab_room := 2.0            # από πόσο μακριά χωράει να ορμήσει χωρίς να βγει από τοίχο
var ct := 0.0                   # χρόνος μέσα στο caught
var roll := 0.0                 # γέρσιμο της κάμερας όσο σε κρατάει
var blink := 0.0
var torch_k := 1.0
var torch_gain := 1.0
var heart := 0.0
var fear := 0.0
var body_cd := 0.0
var ring_next := 0.0
var eyes := false               # η Χρύσα σου δείχνει το τέρας στον χάρτη
var auto := true                # false: τα bots οδηγούν το step μόνα τους

func _ready() -> void:
	Kit.small = Kit.small or OS.has_feature("mobile") or OS.has_feature("web") and int(JavaScriptBridge.eval("matchMedia('(pointer: fine)').matches ? 1 : 0")) == 0; Kit.open_all()
	plan = Plan.new(); env = Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(.5, .38, .36); env.ambient_light_energy = .10; env.fog_enabled = true; env.fog_light_color = Color(.02, .013, .012); env.fog_density = .05; env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_exposure = 1.25; env.tonemap_white = 4.0
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	world = World.new(plan); add_child(world); sub = Subscriber.new(plan); add_child(sub); sfx = Sfx.new(); add_child(sfx); mic = Mic.new(); add_child(mic)
	cam = Camera3D.new(); cam.fov = 70; cam.near = .05; cam.far = 60; add_child(cam); cam.make_current()
	torch = SpotLight3D.new(); torch.light_color = Color(1, .95, .87); torch.light_energy = 3.4; torch.spot_range = 19; torch.spot_angle = 48; torch.spot_angle_attenuation = 1.25; torch.spot_attenuation = .95
	torch.shadow_enabled = true; torch.shadow_bias = .06; torch.position = Vector3(.2, -.2, .05); cam.add_child(torch)
	face = OmniLight3D.new(); face.light_color = Color(1, .8, .7); face.omni_range = 1.7; face.light_energy = 0.0; face.position = Vector3(.45, .2, -.45); cam.add_child(face)
	fill = OmniLight3D.new(); fill.light_color = Color(1, .9, .78); fill.omni_range = 6.5; fill.omni_attenuation = .8; fill.light_energy = .22; fill.position = Vector3(0, .1, -.9); fill.light_specular = 0.0; cam.add_child(fill)
	if OS.has_feature("web"):
		# Browser: ένα μόνο πρόγραμμα για κάθε υλικό. Η μηχανή φτιάχνει άλλο για κάθε συνδυασμό φώτων, γι' αυτό δύο αόρατα φώτα φτάνουν παντού και ο συνδυασμός δεν αλλάζει ποτέ.
		# Ο φακός είναι δίπλα στο μάτι: η σκιά του σχεδόν δεν φαίνεται, αλλά διπλασίαζε τα προγράμματα και τη δουλειά κάθε καρέ.
		one_light()
	var dust := CPUParticles3D.new(); dust.amount = 36; dust.lifetime = 7; dust.preprocess = 7; dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; dust.emission_box_extents = Vector3(2, 1.2, 2.5); dust.gravity = Vector3(0, -.01, 0); dust.initial_velocity_max = .06; dust.position = Vector3(0, 0, -2.6)
	var qm := QuadMesh.new(); qm.size = Vector2(.011, .011); var dm := Kit.glow(Color(.5, .42, .32)); dm.albedo_texture = Kit.tex("halo"); dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; qm.material = dm; dust.mesh = qm; cam.add_child(dust)
	wings = Wings.new(); wings.m = self; add_child(wings); wings.build(); Mood.adopt(world); Mood.adopt(wings)
	scares = Scares.new(); scares.m = self; add_child(scares)
	var cl := CanvasLayer.new(); add_child(cl); var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nuniform float fear = 0.0;\nuniform float glitch = 0.0;\nuniform float edge = .8;\nvoid fragment(){ vec2 d = UV - .5; float v = smoothstep(.26 - fear * .12, .80, length(d)); float n = fract(sin(dot(floor(FRAGCOORD.xy / 2.0) + floor(TIME * 24.0) * 7.3, vec2(12.99, 78.23))) * 43758.5); float ln = step(.992 - glitch * .05, fract(sin(floor(UV.y * 90.0) * 91.7 + floor(TIME * 18.0) * 3.1) * 4375.5)) * glitch; COLOR = vec4(vec3(n * .30 + ln * .22) * (1.0 - v), v * edge + .04 + fear * .04 + ln * .28); }"
	fx = ShaderMaterial.new(); fx.shader = sh; r.material = fx; film = TitleFilm.new(); film.m = self; cl.add_child(film); film.rang.connect(func(): sfx.play("ring_far", .30)); cl.add_child(r); fx_rect = r; hud = Hud.new(); hud.m = self; cl.add_child(hud); hud.pressed.connect(_pressed)
	sub.stepped.connect(func(): sfx.at("step", sub.position, 1.5 if sub.speed > 2 else 1.0, 1.0, not plan.sees(sub.position, pos)))
	sub.heard.connect(func(): sfx.at("listen", sub.position + Vector3(0, 2.4, 0), 2.0, .8); if noise_matters and hud.objective != "": hud.hint = "Σε άκουσε. Σταμάτα."; story.clear_hint(2.6))
	sub.caught.connect(caught); world.went_out.connect(func(p: Vector3): if state == "play": sfx.at("off", p + Vector3(0, 2.5, 0), 1.7, randf_range(.75, 1.0), not plan.sees(p, pos)))
	var saved: Variant = read_safe("user://options.json")
	if saved != null: merge_opt(saved)
	if opt.lang == "": opt.lang = "el" if OS.get_locale_language() == "el" else "en"
	app = App.new(); app.m = self; add_child(app); apply_opt(); get_tree().set_quit_on_go_back(false)
	for k in ["manos", "sarri", "vergou", "maria"]: Person.body_of(k)      # έτοιμα από την αρχή, να μην κομπιάζει όταν εμφανίζονται
	title(); app.count("open")
	if OS.has_feature("web"): get_window().size_changed.connect(_turned)
	if FileAccess.file_exists("user://update/trying"): DirAccess.remove_absolute("user://update/trying")      # η ενημέρωση άνοιξε κανονικά

func one_light() -> void:
	torch.shadow_enabled = false; torch_gain = 2.5      # χωρίς σκιά η μηχανή προσθέτει το φως του πριν από την καμπύλη των χρωμάτων: θέλει τόσο για να δείχνει ίδιο
	var a := OmniLight3D.new(); a.omni_range = 90.0; var b := SpotLight3D.new(); b.spot_range = 90.0; b.spot_angle = 89.0
	for q: Light3D in [a, b]: q.light_energy = .0001; q.light_specular = 0.0; cam.add_child(q)

func merge_opt(o: Dictionary) -> void:
	for k in opt:
		if o.has(k) and (typeof(o[k]) == typeof(opt[k]) or typeof(o[k]) == TYPE_FLOAT and typeof(opt[k]) == TYPE_INT): opt[k] = int(o[k]) if typeof(opt[k]) == TYPE_INT else o[k]
	if o.get("fast") == true and not o.has("gfx"): opt.gfx = 0      # ως την 3.4 υπήρχε μόνο «γρήγορα»
	for k in ["vvol", "fvol", "avol"]: opt[k] = clampi(opt[k], 0, 10)
	opt.gfx = clampi(opt.gfx, 0, 2); opt.keys = Controls.clean(opt.keys); L10n.keys = hud.ctl.names()
	opt.sens = clampi(opt.sens, 1, 7); opt.vol = clampi(opt.vol, 0, 10); opt.size = clampi(opt.size, 0, 2); opt.bright = clampi(opt.bright, 1, 5); opt.ends = opt.ends.map(func(x): return int(x))

func apply_opt() -> void:
	L10n.lang = "en" if opt.lang == "en" else "el"
	var hand := not hud.big_screen      # οθόνη στο χέρι, συχνά με φως στο δωμάτιο: πιο ανοιχτές σκιές, λιγότερο μαύρο στις άκρες
	env.tonemap_exposure = (1.5 if hand else 1.25) * BRIGHT[opt.bright - 1].x; env.ambient_light_energy = (.22 if hand else .10) * BRIGHT[opt.bright - 1].y; edge = .55 if hand else .80; world.hall.base = 1.5 if hand else 1.25; world.hall.expo = 1.02 if hand else .88
	_graphics()
	AudioServer.set_bus_volume_db(0, linear_to_db(opt.vol / 8.0)); AudioServer.set_bus_mute(0, opt.vol == 0)
	for q in [["Voice", opt.vvol], ["Fx", opt.fvol], ["Amb", opt.avol]]: var b := AudioServer.get_bus_index(q[0]); AudioServer.set_bus_volume_db(b, linear_to_db(q[1] / 8.0)); AudioServer.set_bus_mute(b, q[1] == 0)
	world.steady = not opt.flash
	for l in get_tree().get_nodes_in_group("tr"): l.text = L10n.t(l.get_meta("src"))
	for l in get_tree().get_nodes_in_group("badge"): var s: Array = l.get_meta("src"); l.text = L10n.t(s[0]) + "\n" + L10n.t(s[1])

## Πίσω του Android, και αυτόματη παύση όταν φεύγεις από την εφαρμογή.
func _notification(what: int) -> void:
	if hud == null: return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if hud.screen in ["map", "file"]: _pressed("close")
		elif hud.screen == "tape": _pressed("map")
		elif hud.screen == "play" and state == "play": _pressed("pause")
		elif hud.screen == "pause": _pressed("resume")
		elif hud.screen in MENUS or hud.screen == "chapters": _pressed("back")
		elif hud.screen == "title": get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and (OS.has_feature("web") or OS.has_feature("windows")) and state == "play" and hud.screen in ["play", "map", "tape"]: _pressed("pause")
	elif what == NOTIFICATION_APPLICATION_PAUSED and state == "play" and hud.screen in ["play", "map", "tape"]: _pressed("pause")

## Browser: αν γυρίσεις το κινητό όρθιο, η σελίδα ζητά να το ξαναγυρίσεις και το παιχνίδι περιμένει.
func _turned() -> void:
	var s := get_window().size
	if not hud.desk and s.y > s.x and state == "play" and hud.screen in ["play", "map", "tape"]: _pressed("pause")

# ---------------------------------------------------------------- ροή
const CAUGHT := 7.2            # πόσο κρατάει το πιάσιμο αν δεν το παραλείψεις
const TIP_AT := 4.4            # τότε βγαίνει η συμβουλή
func chapters_open() -> int: return Story.ORDER.size() - 1 if not opt.ends.is_empty() or App.all_open() else int(opt.far)
func has_save() -> bool: return FileAccess.file_exists(SAVE) or FileAccess.file_exists(SAVE + ".bak")

## Η πρόοδος δεν γράφεται ποτέ πάνω στην παλιά: πρώτα σε νέο αρχείο, και κρατιέται αντίγραφο.
static func write_safe(path: String, text: String) -> void:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null: return
	f.store_string(text); f.close()
	if FileAccess.get_file_as_string(path + ".tmp") != text: return
	if read_json(path) != null: DirAccess.copy_absolute(path, path + ".bak")
	DirAccess.rename_absolute(path + ".tmp", path)

static func read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path): return null
	var j := JSON.new()
	return j.data if j.parse(FileAccess.get_file_as_string(path)) == OK and j.data is Dictionary else null

static func read_safe(path: String) -> Variant:
	var o: Variant = read_json(path)
	return o if o != null else read_json(path + ".bak")

func drop_save() -> void:
	for p in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p): DirAccess.remove_absolute(p)

func title() -> void:
	reset(); world.mood.chapter("start", true); state = "title"; hud.screen = "title"; g = fresh()
	pos = Vector3(13.4 * Plan.C, 0, 14.15 * Plan.C); yaw = PI / 2 - .1; pitch = .02; has_torch = false
	sub.place(Plan.pos(Vector2i(10, 14)) + Vector3(0, 0, -.2), "stand", PI / 2 - .5); sfx.loop("room", .5); sfx.loop("dread", .18); sfx.music("title")

func fresh() -> Dictionary: return {"p": 0, "deaths": 0, "stuck": 0, "read": [], "tape": {}, "base": {}, "past": {}, "said": [], "quoted": [], "w": randi() % 3, "real": ["D", "A"].pick_random(), "first": randi() % 2}

func reset() -> void:
	scares.reset()
	if story: story.queue_free(); story = null
	for p in people: p.queue_free()
	people.clear(); uses.clear(); sub.hide_away(); sub.auto_roam = true; sub.kill = true; sub.body.visible = true; sub.deaf = 0; sub.heat = 0; sub.help = help(); sfx.stop_loops(); sfx.music(""); mic.stop(); hud.clear(); hud.dark = 0; world.power = "on"; world.set_window("dark"); world.lift_glow(false)
	for L in world.lamps: L.dead = 0.0; L.eaten = 0.0
	world.hall.reset()
	for r in world.room_lamps: world.room_lamps[r].on = 1.0
	for d in Plan.DOORS: world.snap_door(d, false)
	for k in Plan.GATES: world.set_gate(k, true, true)
	for p in world.phones: p.ringing = 0.0; p.handset.position = World.HANDSET
	var hs: Node3D = world.desk_phone.get_node("hs"); hs.visible = true; hs.rotation.z = PI / 2; world.desk_light.albedo_color = Color(.15, .02, .01)
	world.torch_item.visible = true; world.key_item.visible = true; world.breaker.rotation.x = 0; world.plate.albedo_color = Color(.5, .12, .05)
	goal = null; marked = ""; map_note = ""; phones_on = false; ring_cd = 0; noise_matters = false; eyes = false; has_torch = false; frozen = false; face.light_energy = 0; cam.h_offset = 0; cam.v_offset = 0; trail.clear(); still_for = 9; fear = 0

func begin(ck: String) -> void:
	reset(); state = "play"; hud.screen = "play"; story = Story.new(); story.m = self; add_child(story); sfx.loop("room", .5); story.start(ck)

func save(ck: String) -> void:
	g.ck = ck; g.base = g.tape.duplicate(true); var far := Story.ORDER.find(ck)
	if far > int(opt.far): opt.far = far; _write_opt()
	write_safe(SAVE, JSON.stringify(g))

func load_save() -> bool:
	var o: Variant = read_safe(SAVE)
	if not o is Dictionary or not o.has("ck") or not o.ck in Story.ORDER: return false
	g = fresh(); g.merge(o, true); for k in ["p", "deaths", "stuck", "w", "first"]: g[k] = int(g[k])
	if not o.has("tape"): _old_save(o)
	return true

## Αποθηκεύσεις ως την 3.4 κρατούσαν μόνο τρία μυστικά (known) και το χειρότερο που έγινε με το καθένα (did).
func _old_save(o: Dictionary) -> void:
	basics(Story.ORDER.find(o.ck)); var was: Array = o.get("known", []) if o.get("known") is Array else []; var d: Dictionary = o.get("did", {}) if o.get("did") is Dictionary else {}
	for q in [["coffee", "Η Χρύσα πίνει τον καφέ της σκέτο.", "sarri"], ["apple", "Ένα μήλο.", "lines"], ["word", Data.WORDS[clampi(g.w, 0, 2)] + ".", "choose"]]: if q[0] in was: g.tape[q[0]] = {"s": q[1], "lie": false, "by": "me", "ck": q[2], "use": []}
	for k in d: if g.tape.has(k) and Data.USES.has(d[k]): g.tape[k].use = [d[k]]
	for k in ["known", "did", "files", "dark"]: g.erase(k)

## Ό,τι έχει σίγουρα ακουστεί ως το κεφάλαιο i, για όποιον ξεκινά από τη μέση.
func basics(i: int) -> void:
	if i > 0:
		g.tape.phrase = {"s": Data.P[clampi(g.p, 0, 2)], "lie": false, "by": "me", "ck": "start", "use": []}; g.tape.voice = {"s": "Εδώ κέντρο. Σας ακούω.", "lie": false, "by": "me", "ck": "start", "use": []}
	if i > 1: g.tape.key = {"s": Data.L.s3t[1], "lie": false, "by": "sarri", "ck": "sarri", "use": []}

## Βοήθεια για όποιον κολλάει: 0 στα δύο πρώτα πιασίματα στο ίδιο κεφάλαιο, μετά ανεβαίνει ως το 4.
func help() -> int: return clampi(int(g.get("stuck", 0)) - 1, 0, 4)

## how: πώς σε έπιασε, για να ταιριάζει η συμβουλή.
func caught(how := "") -> void:
	if state != "play" or frozen: return
	caught_by = how if how != "" else "lift" if story.chapter == "choose" else sub.mode
	roll = 0.0
	scares.stop(); sfx.music("", .1); _face_room(); hud.teach = ""; app.note("caught"); state = "caught"; ct = 0.0; hud.release(); hud.hint = ""; hud.use_label = ""; hud.choices = []; hud.line = ""; hud.rec = false; mic.stop(); hud.screen = "play"; sfx.hush(); sfx.play("tear", .3); sfx.play("sting", .3, 1.35)
	if opt.calm: buzz(500)
	else: sfx.loop("dread", 0.0); sfx.play("scream", .55); sfx.play("crash", .2, .7); buzz(900)

## Γωνία σε κάθε πιάσιμο της βάρδιας: [κοίταγμα πάνω/κάτω, γέρσιμο]. Ίσια, γερτά, από ψηλά, από χαμηλά.
const ANGLES := [[0.0, 0.0], [0.0, .38], [.42, -.12], [-.36, .14]]

## Τι σου λέει όταν σε πιάνει: κάτι που είπες στο τηλέφωνο και δεν το έχει ξαναπεί. Αλλιώς το πιο παλιό.
## Πόσες αλήθειες άκουσε, εκτός από τη φράση και τη φωνή σου που τις ακούει πάντα.
func truths() -> int: return g.tape.keys().filter(func(k): return not k in ["phrase", "voice"] and not g.tape[k].lie).size()

func death_line() -> String:
	var pool: Array = [Data.P[g.p]] + g.said
	var best: String = pool[0]
	for s: String in pool:
		if g.quoted.find(s) < g.quoted.find(best): best = s
	g.quoted.erase(best); g.quoted.append(best); return best

## Πόσο ελεύθερος χώρος υπάρχει μπροστά, ως 2 μέτρα.
func _free(a: float) -> float:
	var dir := Vector3(-sin(a), 0, -cos(a)); var side := Vector3(-dir.z, 0, dir.x)
	for i in range(1, 21):
		for s: float in [0.0, .35, -.35]:       # χωράει και η χοάνη του, όχι μόνο η μέση του
			var q := pos + dir * i * .1 + side * s
			if plan.collide(q, .12).distance_to(q) > .01: return (i - 1) * .1
	return 2.0

## Κοντά σε τοίχο το τέρας θα έβγαινε πίσω του: γυρίζεις πρώτα εκεί που έχει χώρο.
func _face_room() -> void:
	var best := yaw; var room := 0.0
	for off: float in [0.0, PI / 4, -PI / 4, PI / 2, -PI / 2, PI * .75, -PI * .75, PI]:
		var f := _free(yaw + off)
		if f > room + .05: room = f; best = yaw + off
		if room >= 1.6: break
	yaw = best; grab_room = clampf(room, .7, 2.0)

func ending(pages: Array, n := 0) -> void:
	if n > 0: app.count("ending-%d" % n)
	if n > 0 and not n in opt.ends: opt.ends.append(n)
	if n > 0: opt.last = int(g.p); _write_opt()
	state = "end"; hud.screen = "end"; hud.pages = pages; hud.page = 0; hud.page_t = 0; hud.release(); sub.hide_away(); mic.forget(); sfx.music("end%d" % n if n > 0 else "saved")
	drop_save()

func buzz(ms: int) -> void:
	if not opt.vib: return
	if hud.pad and hud.ctl.pad >= 0: Input.start_joy_vibration(hud.ctl.pad, .25, minf(1.0, .3 + ms / 500.0), ms / 1000.0)
	else: Input.vibrate_handheld(ms)

func _pressed(id: String) -> void:
	var a := id.split(":")
	if a[0] not in ["skip", "choice", "use"]: app.note(id)
	if hud.menu(a): return
	match a[0]:
		"new":
			if has_save(): ask_new(-1)
			else: new_shift(-1)
		"continue":
			sfx.play("tap")
			if load_save(): begin(g.ck)
			else: drop_save()
		"chapters": sfx.play("tap"); hud.screen = "chapters"
		"back": sfx.play("tap"); hud.screen = "title"
		"chapter":
			var i := int(a[1])
			if i <= chapters_open():
				if has_save(): ask_new(i)
				else: new_shift(i)
		"again":
			if state == "caught" and ct > 1.2:
				if ct < TIP_AT: ct = TIP_AT - .001       # το πρώτο πάτημα πάει στη συμβουλή, δεν την προσπερνά
				elif ct > TIP_AT + .6: hud.big = ""; ct = maxf(ct, CAUGHT)
		"map": sfx.play("tap"); hud.release(); hud.screen = "map"
		"tape": sfx.play("tap"); hud.tape_page = 0; hud.screen = "tape"
		"tapes": sfx.play("tap"); hud.tape_page = (hud.tape_page + 1) % maxi(1, ceili(g.tape.size() / float(Hud.PER)))
		"pause": hud.release(); hud.screen = "pause"
		"resume", "close": sfx.play("tap"); hud.screen = "play"; hud.objective_t = 0
		"quit": title()
		"page":
			hud.page += 1; hud.page_t = 0; sfx.play("relay")
			if hud.page >= hud.pages.size(): title()
		"room":
			sfx.play("tap"); marked = "" if marked == a[1] else a[1]; if story: story.on_mark(marked)
		"ph": ring_phone(int(a[1]))
		"choice": if story: story.pick(int(a[1]))
		"skip": if story: story.skip()

## Σβήνει την πρόοδο, κρατάει τις ρυθμίσεις.
func wipe() -> void:
	opt.far = 0; opt.ends = []; opt.last = -1; opt.called = false; mic.forget(); _write_opt()
	drop_save()
	title(); hud.screen = "settings"; hud.back_to = "title"

func restore(o: Dictionary) -> void:
	wipe(); merge_opt(o.opt); apply_opt(); _write_opt()
	if o.get("save") is Dictionary:
		write_safe(SAVE, JSON.stringify(o.save))

func _write_opt() -> void:
	write_safe("user://options.json", JSON.stringify(opt))

## Νέα βάρδια από την αρχή (-1) ή από κεφάλαιο. Αν υπάρχει αποθηκευμένη, πρώτα ρωτάει.
func ask_new(i: int) -> void: sfx.play("tap"); hud.ask = "new"; hud.chapter = i; hud.back_to = hud.screen; hud.screen = "confirm"

## Την πρώτη φορά, πριν από όλα, η προειδοποίηση για φώτα και τρομάγματα.
func new_shift(i: int) -> void:
	if not opt.warned: hud.chapter = i; hud.back_to = "title"; hud.screen = "warn"; return
	sfx.play("relay"); mic.forget(); g = fresh()
	if i < 0: app.count("new-game"); begin("start")
	else: g.direct = true; basics(i); begin(Story.ORDER[i])

func ring_phone(i: int) -> void:
	if ring_cd > 0 or not phones_on: sfx.play("relay"); return
	for p in world.phones: p.ringing = 0.0
	ring_cd = 16.0; world.ring(i); sfx.play("pick"); sub.ring(world.phones[i].stand)

# ---------------------------------------------------------------- εργαλεία για το story
func use(p: Variant, label: String, hold := 0.0, r := 1.55, look_y := 1.2) -> Dictionary:
	var u := {"pos": p, "label": label, "hold": hold, "r": r, "y": look_y, "prog": 0.0, "done": false}; uses.append(u); return u

func add_person(k: String, copy: bool, p: Vector3, yaw_v := 0.0, cord := false) -> Person:
	var S: Array = {"manos": ["Λ. ΜΑΝΟΣ", "ΣΥΝΤΗΡΗΣΗ"], "sarri": ["Ι. ΣΑΡΡΗ", "ΙΑΤΡΟΣ"], "vergou": ["Ν. ΒΕΡΓΟΥ", "ΒΟΗΘΟΣ"], "maria": ["Χ. ΔΟΥΚΑ", "ΑΣΦΑΛΕΙΑ"]}[k]
	var q := Person.make(k, S[0], S[1], copy, cord); q.plan = plan; add_child(q); q.position = p; q.rotation.y = yaw_v; people.append(q)
	q.stepped.connect(func(): sfx.at("foot2", q.position, .7, randf_range(.9, 1.1))); return q

func drop(q: Person) -> void: people.erase(q); q.queue_free()

func aim(p: Vector3) -> float: return (-cam.global_basis.z).angle_to(p - cam.global_position)

# ---------------------------------------------------------------- κάθε καρέ
func _process(d: float) -> void:
	if not warmed and Warm.wanted(self):
		if warm == null: warm = Warm.new(); warm.m = self; add_child(warm)
		warmed = warm.step(); return
	if auto: step(minf(d, .05)); _keep_smooth(d)

const BRIGHT := [Vector2(.7, .5), Vector2(.85, .75), Vector2(1, 1), Vector2(1.35, 3.5), Vector2(1.75, 7)]      # έκθεση, φως στις σκιές
var rich := false
var warm: Warm
var warmed := false
var heavy := 0                # συνεχόμενα πολύ αργά καρέ
var least := .56              # ως πού χαμηλώνει η ανάλυση του 3D
var edge := .8             # πόσο σκοτεινές είναι οι άκρες της οθόνης
var gfx := -1            # ποια ρύθμιση γραφικών ισχύει τώρα
var slow := 0.0

## «Αυτόματα»: στον υπολογιστή λάμψη γύρω από τα φώτα, πιο λείες άκρες, πιο καθαρές σκιές· στο κινητό το 3D ως 820 γραμμές.
## «Κορυφαία»: στον υπολογιστή σκιές στις γωνίες και στις επαφές (SSAO), 3D σε 1,5 φορά την ανάλυση, πιο ψιλές σκιές· στο κινητό πλήρης ανάλυση.
## «Γρήγορα»: 3D ως 720 γραμμές, χωρίς εξομάλυνση. Τα γράμματα μένουν πάντα καθαρά.
func _graphics() -> void:
	if gfx == opt.gfx: return      # αλλιώς κάθε αλλαγή ρύθμισης θα ανέβαζε ξανά την ανάλυση που χαμήλωσε μόνη της
	gfx = opt.gfx; var fast: bool = gfx == 0; slow = 0.0; var v := get_viewport(); var win := get_window().size
	rich = not fast and hud.big_screen; env.glow_enabled = rich
	v.msaa_3d = Viewport.MSAA_DISABLED if fast else Viewport.MSAA_4X if rich else Viewport.MSAA_2X
	var top: bool = gfx == 2; env.ssao_enabled = top and rich; env.ssao_radius = .55; env.ssao_intensity = 3.2; env.ssao_power = 1.4
	v.positional_shadow_atlas_size = 8192 if top and rich else 4096 if rich else 1024
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if rich else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	if rich: env.glow_intensity = .55; env.glow_strength = 1.05; env.glow_bloom = .04; env.glow_hdr_threshold = .85; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	# ποτέ ακριβώς 1 χωρίς τα έξτρα εφέ: στο 1 η μηχανή χρησιμοποιεί άλλα προγράμματα, και μόλις χαμήλωνε η ανάλυση τα ετοίμαζε όλα ξανά μέσα στη βάρδια
	var side := maxf(mini(win.x, win.y), 1.0); var web := OS.has_feature("web") and not hud.big_screen; var lines := (540.0 if fast else 640.0) if web else 720.0 if fast else 820.0
	v.scaling_3d_scale = (1.5 if top and win.x * win.y <= 2100000 else 1.0) if rich else .99 if top else clampf(lines / side, .45 if web else .5, .99); least = clampf(400.0 / side, .34, .56) if web else .56

## Αν η συσκευή ζορίζεται παρ' όλα αυτά, πρώτα σβήνουν τα έξτρα εφέ και μετά χαμηλώνει η ανάλυση του 3D.
func _keep_smooth(d: float) -> void:
	heavy = heavy + 1 if d >= .25 else 0      # ένα αργό καρέ είναι φόρτωση, πολλά μαζί είναι συσκευή που δεν προλαβαίνει
	if d < .25 or heavy > 3: slow = clampf(slow + (d * (2.0 if d > .05 else 1.0) if d > .0285 else -d * .5), 0.0, 3.0)
	if slow > 2.0 and rich and env.ssao_enabled: env.ssao_enabled = false; get_viewport().scaling_3d_scale = 1.0; slow = 0.0
	if slow > 2.0 and rich: rich = false; env.glow_enabled = false; get_viewport().scaling_3d_scale = .99; get_viewport().msaa_3d = Viewport.MSAA_2X; get_viewport().positional_shadow_atlas_size = 2048; slow = 0.0
	if slow > 2.0 and get_viewport().scaling_3d_scale > least + .01: get_viewport().scaling_3d_scale = maxf(least, get_viewport().scaling_3d_scale - .1); slow = 0.0

func step(d: float) -> void:
	film.show_it(state == "title"); film.step(d); fx_rect.visible = state != "title"; get_viewport().disable_3d = state == "title"; t += d; sfx.step(d); mic.step(d); sfx.freeze(state == "play" and hud.screen in MENUS)
	if state == "play" and hud.screen in MENUS: return
	if state == "play" and hud.screen != "file": 
		_control(d); ring_cd = maxf(0, ring_cd - d); story.step(d)
		if state != "play": return
		sub.step(d, pos, vel, still_for); _use(d); _bodies(d); _warn(); scares.step(d)
	elif state == "caught": _caught(d)
	elif state == "title": yaw = PI / 2 - .1 + sin(t * .13) * .05; sub.step(d, pos, 0, 9)
	for p in people:
		var ds: float = (sub.position - p.position).length() if sub.mode != "off" and sub.body.visible and plan.sees(sub.position, p.position) else 99.0
		p.scared = clampf((11.0 - ds) / 7.0, 0, 1); p.step(d, pos, trail, has_torch and torch.visible and aim(p.mask_pos()) < .3 and (p.position - pos).length() < 6); _make_way(p, d)
	_ambient(d); fx.set_shader_parameter("edge", .22); if rich: env.ssao_intensity = 0.0; env.glow_bloom = 0.0
	world.it = sub if state != "title" else null; world.step(d, pos); wings.step(d); sub.rim.set_shader_parameter("dir", world.back[1]); sub.rim.set_shader_parameter("col", _rim())
	cam.position = Vector3(pos.x, EYE + sin(bob * 2) * .03, pos.z); cam.rotation = Vector3(pitch, yaw, sin(bob) * .006 + (roll if state == "caught" else 0.0))

## Περίγραμμα του τέρατος: δυνατό από μακριά, σχεδόν τίποτα από κοντά όπου το βλέπει ο φακός.
func _rim() -> Vector3:
	var b: Color = world.back[0] + Color(.10, .11, .12); return Vector3(b.r, b.g, b.b) * lerpf(.10, .85, smoothstep(2.5, 11.0, (sub.position - pos).length()))

func _control(d: float) -> void:
	var k = (1.1 + opt.sens * .42) / maxf(hud.size.x, 1.0); yaw -= hud.look.x * k * 1.25; pitch = clampf(pitch - hud.look.y * k, -1.0, .9); hud.look = Vector2.ZERO
	var mv := hud.move if hud.screen == "play" and not frozen else Vector2.ZERO
	if mv.length() < .14: mv = Vector2.ZERO
	var l := mv.length(); var sp := 0.0
	if l > 0: sp = lerpf(.8, 1.3, l / Hud.SNEAK) if l < Hud.SNEAK else lerpf(1.7, RUN, (l - Hud.SNEAK) / (1 - Hud.SNEAK))
	var v := Vector3(mv.x, 0, mv.y).normalized().rotated(Vector3.UP, yaw) * sp
	if mv.y > .3: v *= .75
	var before := pos; pos = _around_people(before, plan.collide(pos + v * d, .32)); vel = (pos - before).length() / maxf(d, .001)
	if l > 0: vel = maxf(vel, .2); still_for = 0.0; hud.moved += d
	else: vel = 0.0; still_for += d
	if trail.is_empty() or (trail[0] - pos).length() > .25:
		trail.insert(0, pos); if trail.size() > 90: trail.resize(90)
	if l > 0:
		bob += d * 1.75 * maxf(vel, .8); var n := int(bob / PI)
		if n != foot_n:
			foot_n = n; var loud := l >= Hud.SNEAK; sfx.play("foot", .55 if loud else .14, randf_range(.85, 1.15))
			var rad := lerpf(7.0, 13.0, (l - Hud.SNEAK) / (1 - Hud.SNEAK)) if loud else 2.0
			if plan.room(pos) != ".": rad *= .6
			sub.hear(pos, rad)

## Ούτε εκείνοι περνούν από μέσα σου: κάνουν τον γύρο. Αν τους κλείνεις τον δρόμο πάνω από 2 δευτερόλεπτα, περνούν.
func _make_way(p: Person, d: float) -> void:
	var off := Vector2(p.position.x - pos.x, p.position.z - pos.z)
	if off.length() >= .7 or p.dest == null and not p.follow or p.yank_v != Vector3.ZERO: p.blocked = maxf(0.0, p.blocked - d * .5); return
	p.blocked += d
	if p.blocked > 2.0: return
	if p.dest != null:      # γέρνει προς την πλευρά του στόχου, για να μη μείνει ακριβώς μπροστά σου
		var to := Vector2(p.dest.x - pos.x, p.dest.z - pos.z).normalized(); var side := off.orthogonal().normalized(); off += side * (1.0 if side.dot(to) >= 0 else -1.0) * d * 1.2
	off = off.normalized() * .7; p.position = plan.collide(Vector3(pos.x + off.x, p.position.y, pos.z + off.y), .25)

## Δεν περνάς μέσα από ανθρώπους: γλιστράς γύρω τους. Αν σε πλησιάσουν εκείνοι, μπορείς πάντα να απομακρυνθείς.
const BODY := .55
func _around_people(from: Vector3, to: Vector3) -> Vector3:
	for p in people:
		var off := Vector2(to.x - p.position.x, to.z - p.position.z); var was := Vector2(from.x - p.position.x, from.z - p.position.z).length()
		if off.length() >= BODY or off.length() >= was: continue
		off = off.normalized() * minf(BODY, was)
		to = plan.collide(Vector3(p.position.x + off.x, to.y, p.position.z + off.y), .32)
	return to

func _use(d: float) -> void:
	uses = uses.filter(func(u): return not u.done); var best: Variant = null; var bs := 9.0
	for u in uses:
		if u.pos == null: best = u; break
		var to: Vector3 = u.pos - pos; to.y = 0
		if to.length() > u.r or (plan.cell(u.pos) != plan.cell(pos) and not plan.sees(pos, u.pos) and not u.has("door")): continue
		var a := aim(Vector3(u.pos.x, u.y, u.pos.z))
		if to.length() < 1.3: a = minf(a, absf(Vector2(-sin(yaw), -cos(yaw)).angle_to(Vector2(to.x, to.z))))      # από κοντά, ό,τι είναι χαμηλά δεν θέλει να σκύψεις
		if a > .75 and to.length() > .5: continue
		if a + to.length() * .2 < bs: bs = a + to.length() * .2; best = u
	hud.use_label = best.label if best != null else ""; hud.use_hold = best.hold if best != null else 0.0
	if best == null: hud.use_prog = 0; return
	hud.buzz = best.pos == null
	if hud.holding and hud.screen == "play":
		if best.hold <= 0: best.done = true; hud.holding = false; hud.use_label = ""; sfx.play("tap")
		else:
			var was: float = best.prog; best.prog += d
			if int(was * 4) != int(best.prog * 4): sfx.play("relay", .6, .7 + best.prog * .1)
			if best.prog >= best.hold: best.done = true; hud.holding = false; hud.use_label = ""
	elif best.hold > 0: best.prog = maxf(0, best.prog - d * .6)
	hud.use_prog = clampf(best.prog / best.hold, 0, 1) if best.hold > 0 else 0.0

## Ακίνητα αντίγραφα: αν περάσεις ξυστά, λένε δικά σου λόγια και τα ακούει.
func _bodies(d: float) -> void:
	body_cd -= d
	if body_cd > 0: return
	for p in people:
		if p.get_meta("cord") and p.has_meta("whisper") and (p.position - pos).length() < 1.35 and plan.sees(pos, p.position):
			body_cd = 14.0; story.murmur(p.position + Vector3(0, 1.5, 0)); sub.hear(p.position, 16.0); return

## Μετά από πολλά πιασίματα σε προειδοποιεί πριν σε ακούσει.
func _warn() -> void:
	if state != "play" or help() < 1 or not noise_matters or vel < .1 or hud.hint != "" or not sub.mode in ["roam", "hunt", "listen"]: return
	if (sub.position - pos).length() < 7.5 and plan.sees(sub.position, pos): story.hint("Σταμάτα. Μην κουνηθείς.", 1.5)

## Σε έπιασε: η ιστορία γυρίζει πίσω, αλλά ό,τι έκανε με τα λόγια σου έγινε. Το «Όσα του έμαθες» το θυμάται.
func _remember() -> void:
	for k in g.tape: g.past["%s|%s" % [k, g.tape[k].s]] = g.tape[k].use.duplicate()
	g.tape = g.base.duplicate(true)
	for k in g.tape: g.tape[k].use = done_with(k, g.tape[k].s, g.tape[k].use)
func done_with(k: String, said: String, use := []) -> Array:
	var o: Array = use.duplicate()
	for u in g.past.get("%s|%s" % [k, said], []): if not u in o: o.append(u)
	return o

func _caught(d: float) -> void:
	ct += d; var fw := Vector3(-sin(yaw), 0, -cos(yaw)); var wild: bool = not opt.calm
	var v: int = int(g.deaths) % ANGLES.size(); var tilt: float = ANGLES[v][0]; roll = ANGLES[v][1] * minf(1.0, ct / .15)
	# ορμάει πάνω σου: από τα δύο μέτρα στα μούτρα σου σε ένα πέμπτο του δευτερολέπτου
	var far: float = lerpf(grab_room, .5, minf(1.0, pow(ct / .2, 2))) - maxf(0.0, ct - .2) * .08 if wild else minf(grab_room, maxf(1.02, 1.5 - ct * 1.4))
	sub.position = Vector3(pos.x, EYE - 2.33, pos.z) + fw * far; sub.rotation.y = atan2(-fw.x, -fw.z); sub.bend = 0; sub.t += d * (2.5 if wild else 1.0); sub.grab = true; sub._pose(d, 0)
	if wild or tilt != 0.0:       # το κεφάλι του εκεί που κοιτάς, όποια στάση κι αν έχει
		var head: Vector3 = sub.sk.global_transform * sub.sk.get_bone_global_pose(sub.sk.find_bone("head")).origin
		sub.position += Vector3(pos.x, EYE + .12 * cos(tilt), pos.z) + (fw * cos(tilt) + Vector3.UP * sin(tilt)) * far - head
	pitch = lerpf(pitch, tilt, minf(1, d * 14)); var sk := (.075 if wild else .02) if ct < (.95 if wild else .8) else 0.0; cam.h_offset = randf_range(-sk, sk); cam.v_offset = randf_range(-sk, sk)
	torch.visible = ct < (.95 if wild else .8) and (not opt.flash or fmod(ct, .12) < (.1 if wild else .08)); face.light_energy = (1.5 if wild else 1.0) if ct < .95 else 0.0
	hud.dark = 0.0 if ct < .95 else 1.0
	if ct > .95 and ct - d <= .95: sub.hide_away(); world.power = "off"
	if ct > 1.6 and ct - d <= 1.6:
		var raw := death_line(); var said := L10n.t(raw); hud.big_col = Hud.RED; hud.big = "«%s»" % said; sfx.say("it", said, opt.voice)
		for k: String in g.tape: if g.tape[k].s == raw: story.did(k, "grab")
	if ct > TIP_AT and ct - d <= TIP_AT: hud.big_col = Hud.CREAM; hud.big = Data.tip(caught_by, int(g.stuck))
	if ct > CAUGHT:
		g.deaths += 1; g.stuck += 1; _remember()
		save(g.ck); begin(g.ck)

func _ambient(d: float) -> void:
	var ds := (sub.position - pos).length() if sub.mode != "off" and sub.body.visible else 99.0; var see := ds < 24 and plan.sees(sub.position, pos)
	var near := clampf(1.0 - (ds - 1.5) / (13.0 if see else 9.0), 0, 1) if state != "title" else 0.0
	fear = lerpf(fear, near, minf(1, d * 3)); hud.static_k = clampf(1.0 - (ds - 1.0) / 15.0, 0, 1); fx.set_shader_parameter("fear", fear if state != "caught" else 0.0); fx.set_shader_parameter("glitch", fear * .7 if near > .45 and opt.flash else 0.0)
	if state != "title": sfx.loop("dread", fear * .75)
	sfx.loop("room", .5 * (1.0 if see or state != "play" else smoothstep(7.0, 17.0, ds)))      # πριν το δεις, σωπαίνει ο όροφος
	sfx.loop("line", maxf(0.0, hud.static_k - .15) * .28 if hud.show_line else 0.0)
	if sub.mode != "off": sfx.loop("slither", 1.3 if not sub.way.is_empty() and sub.mode != "stand" else .001, sub.position)
	elif sfx.loops.has("slither"): sfx.loops.slither.volume_db = -60
	heart -= d
	if heart <= 0 and fear > .12 and state == "play": heart = lerpf(1.35, .42, fear); sfx.play("heart", .2 + fear * .8); if fear > .75: buzz(25)
	# κοντά σε τοίχο ο φακός χαμηλώνει, σαν να συνηθίζει το μάτι
	var fw := Vector3(-sin(yaw), 0, -cos(yaw)); var free := 3.0; var c0 := plan.cell(pos)
	for i in range(1, 11):
		var c1 := plan.cell(pos + fw * i * .3); if c1 != c0 and (absi(c1.x - c0.x) + absi(c1.y - c0.y) > 1 or plan.blocked(c0, c1)): free = i * .3; break
		c0 = c1
	for p in people:       # να μην καίγονται τα πρόσωπα όταν μιλάτε από κοντά
		var to: Vector3 = p.position - pos; if to.length() < 2.6 and fw.dot(to.normalized()) > .75: free = minf(free, lerpf(1.25, 2.9, smoothstep(.7, 2.6, to.length())))
	torch_k = lerpf(torch_k, clampf(pow(free / 2.9, 1.5), .1, 1.0), minf(1, d * 6))
	blink -= d; if opt.flash and fear > .5 and randf() < d * fear * 1.8: blink = randf_range(.04, .13)
	var close := people.any(func(q): return (q.position - pos).length_squared() < 7.0)
	if state != "caught": torch.visible = has_torch and blink <= 0; torch.light_energy = torch_gain * (4.4 - fear * .7) * torch_k * (1.0 - lerpf(world.mood.dim(pos) * (.55 if close else 1.0), lerpf(.58, .9, world.hall.alive), world.hall.here)) * (.7 if plan.room(pos) == "L" else 1.0); fill.visible = torch.visible and (close or not Kit.small)      # στο κινητό μόνο για πρόσωπα: για τα υπόλοιπα φτάνει το ψημένο φως
	world.mood.bare = move_toward(world.mood.bare, 0.0 if has_torch else 1.0, d * 1.5)
	torch.light_color = Color(.66, .90, 1.0).lerp(Color(1, .95, .87), maxf(world.hall.here * world.hall.alive, world.mood.here)); fill.light_color = torch.light_color      # κρύο φως, εκτός αν γύρω είναι ζωντανό
	fill.light_energy = lerpf(.55, .80 if close else .28, torch_k) * (1.0 - fear * .4)      # το φως του φακού που γυρίζει πίσω από τον τοίχο
	var here := plan.room(pos)
	for a in [["water", "W", Vector2(4, 12), 1.5], ["washer", "L", Vector2(2, 1), 1.0], ["generator", "G", Vector2(14, 8), 1.2]]:
		var on: bool = state == "play" and (a[0] != "generator" or world.power != "off") and (a[0] != "washer" or world.power == "on"); var p := Vector3(a[2].x, .5, a[2].y) * Vector3(Plan.C, 1, Plan.C); var dist := (p - pos).length()
		if dist < 26 or sfx.loops.has(a[0]): sfx.loop(a[0], (a[3] * (1.0 if here == a[1] or world.doors[a[1]].open > .4 else .4)) if on and dist < 26 else .001, p)
	ring_next -= d
	if ring_next <= 0:
		ring_next = 2.0
		for p in world.phones: if p.ringing > 0: sfx.at("ring_far", p.pos, 3.0, 1.0, not plan.sees(pos, Plan.pos(p.cell)))
	# βέλος
	sub.ahead = PackedVector2Array(); var gl: Variant = goal if goal != null else ((Plan.pos(Plan.DOORS[marked][0])) if marked != "" else null); hud.chevron = gl != null and state == "play"
	if gl != null:
		var p := plan.path(plan.cell(pos), plan.cell(gl)); var nx: Vector3 = gl; sub.ahead = p
		if p.size() > 2: nx = Vector3(p[2].x * Plan.C, 0, p[2].y * Plan.C); if p.size() > 3 and not plan.sees(pos, nx): nx = Vector3(p[1].x * Plan.C, 0, p[1].y * Plan.C)
		elif p.size() == 2 and not plan.sees(pos, gl): nx = Vector3(p[1].x * Plan.C, 0, p[1].y * Plan.C)
		var v := nx - pos; hud.chev_yaw = -wrapf(atan2(-v.x, -v.z) - yaw, -PI, PI); hud.chev_m = maxi(1, roundi(maxf((gl - pos).length(), (p.size() - 1) * Plan.C)))
		if (gl - pos).length() < 1.2: hud.chevron = false
