extends SceneTree
## Στιγμιότυπα χώρων: godot --path . --rendering-driver opengl3 -s tools/shots.gd -- outdir [όνομα...] [en] [size=1920x1080] [pc|pad]
## pc: πληκτρολόγιο, κορυφαία γραφικά. pad: χειριστήριο.
var g: Node
var dir := ""
var only: Array = []
func _init() -> void: run()
func shot(n: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(dir + "/" + n + ".jpg", .9)
func go(n: String, x: float, y: float, yaw: float, pitch := 0.0, f := Callable()) -> void:
	if not only.is_empty() and not n in only: return
	g.reset(); g.state = "view"; g.hud.screen = "play"; g.hud.show_stick = false; g.has_torch = true
	for d in Plan.DOORS: if d != "E": g.world.snap_door(d, true)
	g.pos = Vector3(x * Plan.C, 0, y * Plan.C); g.yaw = yaw; g.pitch = pitch
	if f.is_valid(): f.call()
	for i in 14: g.step(.05); g.sub.step(.05, g.pos, 0.0, 9.0)
	g.blink = -1; g.torch.visible = g.has_torch; await shot(n)
func run() -> void:
	var a := OS.get_cmdline_user_args(); dir = a[0]; only = Array(a.slice(1)); var z := PackedStringArray(["1600", "720"]); for q in only: if q.begins_with("size="): z = q.substr(5).split("x")
	for i in 3: await process_frame      # το παράθυρο παίρνει πρώτα το μέγεθος του project
	root.size = Vector2i(int(z[0]), int(z[1])); for i in 4: await process_frame
	g = load("res://main.tscn").instantiate(); root.add_child(g); await process_frame; g.auto = false; if "web" in OS.get_cmdline_user_args(): g.one_light(); g.opt.lang = "en" if "en" in only else "el"
	if "pc" in only or "pad" in only: g.hud.big_screen = true; g.hud._desk(true); g.opt.gfx = 2
	if "pad" in only: g.hud.use_pad(true)
	g.apply_opt()
	if only.is_empty() or "title" in only: 
		for i in 5: g.step(.05)
		await shot("title")
	await go("office", 12.2, 12.7, 0.05, -.12); await go("office2", 12.0, 11.6, PI - .2, -.05)
	await go("corr", 9, 13.6, 0.0); await go("corrw", 7.5, 14, PI / 2); await go("north", 13.5, 4, PI / 2)
	await go("lobby", 9, 12.9, PI); await go("pumps", 2.2, 12.3, -PI / 2 - .2); await go("laundry", 3.2, 3.3, .3)
	await go("ward", 10.2, 7.3, -PI / 2 + .3); await go("dorms", 12.4, 2.7, .5); await go("archive", 4.2, 8.2, .25); await go("gen", 16.2, 7.0, PI / 2 + .6)
	await go("mon", 9, 8.7, 0.0, 0.0, func(): g.sub.place(Plan.pos(Vector2i(9, 7)) + Vector3(.2, 0, .4), "stand", 0.4))
	await go("show", 9, 9.35, .02, .06, func(): g.sub.place(Plan.pos(Vector2i(9, 8)) + Vector3(.12, 0, .25), "stand", -.12))
	await go("show2", 9, 9.0, .12, .16, func(): g.sub.place(Plan.pos(Vector2i(9, 8)) + Vector3(-.05, 0, .55), "stand", .1); g.cam.fov = 48)
	g.cam.fov = 70
	await go("monfar", 5, 9, PI / 2, 0.0, func(): g.sub.place(Plan.pos(Vector2i(2, 9)), "stand", PI / 2 - .4))
	await go("monlisten", 9, 8.7, 0.0, .1, func(): g.sub.place(Plan.pos(Vector2i(9, 8)) + Vector3(0, 0, .05), "stand", 0.0); g.sub.bend_to = 1.0; g.sub.bend = 1.0)
	await go("monwalk", 9, 9.2, 0.0, 0.0, func(): g.sub.place(Plan.pos(Vector2i(9, 7)), "script", 0.0); g.sub.go(Plan.pos(Vector2i(9, 9)), 1.8, "script"))
	await go("monhunt", 9, 9.6, 0.0, 0.0, func(): g.sub.place(Plan.pos(Vector2i(9, 7)) - Vector3(0, 0, 1.0), "script", 0.0); g.sub.go(Plan.pos(Vector2i(9, 9)), 3.4, "script"))
	await go("grab", 9, 10.0, 0.0, 0.0, func(): g.g = g.fresh(); g.has_torch = true; g.sub.place(g.pos, "stand", 0.0); g.state = "caught"; g.ct = 0.0; g._caught(.4); g.ct = .1)
	for i in 3: await go("lunge%d" % i, 9, 10.0, 0.0, 0.0, func(): g.g = g.fresh(); g.has_torch = true; g.sub.place(g.pos, "stand", 0.0); g.state = "caught"; g.ct = [.1, .2, .6][i] - .75; g._caught(.05))
	await go("s_pipe", 9, 13.6, 0.0, -.2, func(): g.scares.play("pipe"); for i in 9: g.scares._run(.05))
	await go("s_lamp", 9, 10.9, 0.0, .15, func(): g.scares.play("lamp"); g.scares._run(.05))
	await go("s_figure", 9, 13.6, 0.0, 0.0, func(): g.scares.play("figure"))
	await go("people", 9, 10.0, 0.0, -.08, func():
		for i in 4: g.add_person(["manos", "sarri", "vergou", "maria"][i], i == 2, Plan.pos(Vector2i(9, 9)) + Vector3(-.95 + i * .63, 0, .3), 0.0))
	await go("pback", 9, 10.0, 0.0, -.08, func():
		for i in 4: var q = g.add_person(["manos", "sarri", "vergou", "maria"][i], false, Plan.pos(Vector2i(9, 9)) + Vector3(-.95 + i * .63, 0, .3), PI * .86 if i % 2 else -PI / 2); q.face_player = false)
	await go("pwalk", 9, 10.0, 0.0, -.08, func():
		for i in 4: var q = g.add_person(["manos", "sarri", "vergou", "maria"][i], false, Plan.pos(Vector2i(9, 9)) + Vector3(-1.45 + i * .63, 0, .3), 0.0); q.dest = q.position + Vector3(4, 0, 1.2); q.phase = i * .8)
	await go("face", 9, 9.85, 0.0, -.12, func(): g.add_person("maria", false, Plan.pos(Vector2i(9, 9)) + Vector3(-.3, 0, .55)); g.add_person("maria", true, Plan.pos(Vector2i(9, 9)) + Vector3(.3, 0, .55)))
	await go("close", 9, 9.62, 0.0, -.06, func(): g.add_person("maria", true, Plan.pos(Vector2i(9, 9)) + Vector3(.1, 0, .8)))
	for i in 4:
		var k: String = ["manos", "sarri", "vergou", "maria"][i]
		await go("near_" + k, 9, 9.62, 0.0, -.02 if i == 0 else -.12, func(): g.cam.fov = 34; g.add_person(k, false, Plan.pos(Vector2i(9, 9)) + Vector3(0, 0, .85)).dazzled = 9.0; g.people[0].talking = i % 2 == 0)
	g.cam.fov = 70
	await go("scared", 9, 9.9, 0.0, -.08, func():
		for i in 4: g.add_person(["manos", "sarri", "vergou", "maria"][i], false, Plan.pos(Vector2i(9, 9)) + Vector3(-.95 + i * .63, 0, .3), 0.0)
		g.sub.place(Plan.pos(Vector2i(9, 11)), "stand", 0.0)
		for q in g.people: q.dazzled = 9.0)
	await go("talk", 9, 9.9, 0.0, -.08, func():
		for i in 4: g.add_person(["manos", "sarri", "vergou", "maria"][i], false, Plan.pos(Vector2i(9, 9)) + Vector3(-.95 + i * .63, 0, .3), 0.0).talking = true
		for q in g.people: q.dazzled = 9.0)
	await go("back", 9, 9.8, 0.0, -.1, func(): var p = g.add_person("vergou", true, Plan.pos(Vector2i(9, 9)) + Vector3(.1, 0, .6), PI, true); p.face_player = false)
	await go("copy", 13, 9.0, PI / 2, -.1, func(): g.world.power = "off"; g.add_person("manos", true, Plan.pos(Vector2i(12, 9)) + Vector3(.2, 0, .5), -PI / 2 + .6, true))
	await go("red", 15.5, 14, PI / 2, 0.0, func(): g.world.power = "red")
	await go("desk", 12.25, 12.2, 0.0, -.25)
	await go("u_map", 9, 12, 0.4, 0.0, func(): g.hud.screen = "map"; g.phones_on = true; g.eyes = true; g.sub.place(Plan.pos(Vector2i(14, 9)), "stand"); g.marked = "I"; g.hud.objective = "Πάρε το κλειδί από το Ιατρείο."; g.world.set_gate("east", false, true))
	await go("u_file", 9, 12, 0.4, 0.0, func(): g.hud.file_text = Data.FILES.it[0]; g.hud.file_note = Data.FILES.it[1]; g.hud.screen = "file")
	await go("u_file2", 9, 12, 0.4, 0.0, func(): g.hud.file_text = Data.FILES.try[0]; g.hud.file_note = Data.FILES.try[1]; g.hud.screen = "file")
	await go("u_pause", 9, 12, 0.4, 0.0, func(): g.hud.screen = "pause")
	await go("u_set", 9, 12, 0.4, 0.0, func(): g.hud.screen = "settings")
	for k in ["pic", "play", "prog"]: await go("u_set_" + k, 9, 12, 0.4, 0.0, func(): g.hud.screen = "settings"; g.hud.tab = k)
	await go("u_keys", 9, 12, 0.4, 0.0, func(): g.hud.screen = "keys"); await go("u_warn", 9, 12, 0.4, 0.0, func(): g.hud.screen = "warn")
	await go("u_rec", 12.25, 12.2, 0.0, -.25, func(): g.hud.rec = true; g.hud.rec_level = .7; g.hud.use_label = "ΚΡΑΤΑ ΚΑΙ ΠΕΣ ΤΟ"; g.hud.use_hold = 5.0; g.hud.hint = "Δεν ακούστηκε. Κράτα το κουμπί όση ώρα μιλάς.")
	await go("u_mic", 12.25, 12.2, 0.0, -.25, func(): g.hud.mic_note = true; g.hud.choices = ["Μίλα στο μικρόφωνο", "Συνέχισε χωρίς φωνή"])
	await go("u_priv", 9, 12, 0.4, 0.0, func(): g.hud.screen = "privacy")
	for k in Data.FILES: await go("f_" + k, 9, 12, 0.4, 0.0, func(): g.hud.file_text = Data.FILES[k][0]; g.hud.file_note = Data.FILES[k][1]; g.hud.screen = "file")
	await go("p_K", 12.0, 11.35, 0.1, -.55); await go("p_W", 3.0, 12.95, PI, -.05); await go("p_L", 4.6, 3.05, PI, -.05); await go("p_D", 13.4, 1.05, 0.0, -.05); await go("p_I", 10.79, 6.2, 0.0, -.5); await go("p_A", 5.5, 8.2, -PI / 2, -.5)
	await go("u_teach", 9, 12, 0.0, 0.0, func(): g.hud.show_stick = true; g.hud.teach = "sneak"; g.hud.show_map = true; g.hud.show_line = true; g.hud.objective = "Φέρε τη Σαρρή στο ασανσέρ."; g.hud.speaker = "ΔΡ. ΣΑΡΡΗ"; g.hud.line = Data.L.s3[1]; g.hud.line_t = 99.0; g.goal = Plan.pos(Vector2i(3, 3)))
	await go("u_two", 9, 13.0, PI, -.05, func():
		g.has_torch = false; g.world.lift_glow(true); g.world.power = "red"; for c in [false, true]: g.add_person("maria", c, Vector3(8.72 if c else 9.28, 0, 14.22) * Plan.C, PI).quiet = true
		g.hud.choices = ["Ποια είναι η λέξη μας;", "Τι δεν έχεις πει σε κανέναν;", "Πώς πίνεις τον καφέ σου;", "Τι μου είπες όταν με είδες;"])
	await go("u_chap", 9, 12, 0.0, 0.0, func(): g.opt.far = 6; g.opt.ends = []; g.hud.screen = "chapters")
	await go("u_caught", 9, 12, 0.0, 0.0, func(): g.state = "caught"; g.ct = 1.55; g.g = g.fresh())
	await go("liftnear", 9.1, 13.9, PI + .35)
	await go("doors", 4.0, 4.0, 0.6)
	await go("wall", 7.6, 14, PI, 0.0)
	await go("u_whisper", 9, 8.7, 0.0, .1, func(): g.sub.place(Plan.pos(Vector2i(9, 8)) + Vector3(0, 0, .05), "stand", 0.0); g.sub.bend_to = 1.0; g.sub.bend = 1.0; g.hud.whisper = "«Σκέτο. Σκέτο.»"; g.hud.whisper_t = 9.0)
	var T := {"phrase": ["Θα έρθω και για σένα.", false, "me", "start", ["wall", "murmur", "call"]], "voice": ["Εδώ κέντρο. Σας ακούω.", false, "me", "start", ["answer"]], "dest": ["Πάω στις Αντλίες.", false, "me", "start", ["pumps"]], "key": ["Το βρήκα ήδη. Στο Αρχείο ήταν.", true, "me", "sarri", ["search"]], "coffee": ["Η Χρύσα πίνει τον καφέ της με γάλα.", true, "me", "sarri", ["slip", "lie"]], "place": ["Είμαι έξω από το Ιατρείο.", false, "me", "ward", []], "apple": ["Ένα μήλο.", false, "line", "lines", ["line", "lure"]]}
	var fake := func() -> void:
		g.g = g.fresh()
		for k in T: g.g.tape[k] = {"s": T[k][0], "lie": T[k][1], "by": T[k][2], "ck": T[k][3], "use": T[k][4]}
	await go("u_learned", 9, 12, 0.0, 0.0, func(): fake.call(); g.story = Story.new(); g.story.m = g; g.hud.screen = "end"; g.hud.pages = g.story._learned(); g.hud.page = 0; g.hud.page_t = 12.0; g.story.free(); g.story = null)
	await go("u_learned2", 9, 12, 0.0, 0.0, func(): fake.call(); g.story = Story.new(); g.story.m = g; g.hud.screen = "end"; g.hud.pages = g.story._learned(); g.hud.page = 1; g.hud.page_t = 12.0; g.story.free(); g.story = null)
	await go("u_tape", 9, 12, 0.0, 0.0, func(): fake.call(); g.hud.screen = "tape")
	await go("u_line", 9, 12.6, 0.0, 0.0, func(): g.hud.choices = Data.ASK.place.map(func(q): return q[0]); g.hud.on_line = true; g.hud.speaker = "ΧΡΥΣΑ"; g.hud.line = Data.L.r11[1]; g.hud.line_t = 99.0)
	await go("u_line4", 9, 12.6, 0.0, 0.0, func(): g.hud.choices = Data.ASK.route.map(func(q): return q[0]); g.hud.on_line = true)
	await go("holds", 9, 10.3, 0.0, -.05, func(): var v = g.add_person("vergou", false, Plan.pos(Vector2i(9, 10)) + Vector3(.3, 0, -.9)); v.face_player = false; v.stare = Plan.pos(Vector2i(6, 9)); g.hud.whisper = "«Νίκη. Έλα σε μένα.»"; g.hud.whisper_t = 9.0; g.hud.use_label = "ΚΡΑΤΑ ΤΗΝ"; g.hud.use_hold = 1.4)
	await go("v_north", 9, 6.2, 0.0, .03); await go("v_east", 13.6, 9, -PI / 2, 0.0); await go("v_west", 3.6, 9, PI / 2, 0.0); await go("v_west2", 1.35, 9.0, PI / 2, -.12); await go("v_east2", 16.6, 9.25, -PI / 2 - .2, -.1); await go("v_south", 9, 11.6, PI, .03); await go("v_north2", 9.1, 4.35, .1, -.05)
	await go("room_K2", 12.6, 13.0, PI * .5, -.08); await go("room_K3", 12.0, 11.75, 0.0, -.3); await go("room_L2", 1.9, 1.75, .2, -.1); await go("room_L3", 4.6, 2.0, -.2, -.1); await go("room_I2", 11.8, 7.8, .75, -.1); await go("room_I3", 11.2, 6.7, PI + .5, -.1); await go("room_D2", 12.2, 2.9, -.6, -.05); await go("room_D3", 11.6, 1.6, PI - .5, -.05)
	await go("room_A2", 5.2, 8.2, PI / 2 + .1, 0.0); await go("room_G2", 16.0, 8.1, .9, -.1); await go("room_G3", 15.3, 7.4, PI + .1 - .5, -.05); await go("room_W2", 2.4, 11.4, -PI / 2 - .5, -.12); await go("room_E", 9, 14.0, PI, 0.0, func(): g.world.snap_door("E", true)); await go("room_E2", 9, 15.2, 0.0, 0.0, func(): g.world.snap_door("E", true))
	await go("w_north", 5.6, 4, -PI / 2, .05, func(): g.sub.place(Plan.pos(Vector2i(10, 4)), "stand", -PI / 2)); await go("w_west", 1, 13.6, 0.0, .03); await go("w_east", 17, 13.9, 0.0, .02, func(): g.sub.place(Plan.pos(Vector2i(17, 10)) + Vector3(0, 0, 1.0), "stand", 0.0)); await go("w_south", 7.0, 14, -PI / 2, .12)
	await go("u_end", 9, 12, 0.0, 0.0, func(): g.hud.screen = "end"; g.hud.pages = [{"text": ["ΤΕΛΟΣ 2 ΑΠΟ 3", "Του άνοιξες", "Σε έπιασε 2 φορές."], "px": 56}]; g.hud.page_t = 9.0)
	quit()
