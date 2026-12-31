extends SceneTree
## Ψεύτικα δάχτυλα πάνω στα πραγματικά κουμπιά, και έλεγχος του μικροφώνου με τεχνητό ήχο.
var g: Node
var bad := 0
func _init() -> void: run()
func wait(n: int) -> void: for i in n: await process_frame
func finger(i: int, p: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = down; root.push_input(e, true)
func drag(i: int, p: Vector2, rel: Vector2) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.position = p; e.relative = rel; root.push_input(e, true)
func ok(what: String, v: bool) -> void: print("OK    " if v else "ΛΑΘΟΣ ", what); bad += 0 if v else 1
func tap(id: String) -> bool:
	for h in g.hud.hot:
		if h[1] == id: finger(7, h[0].get_center(), true); await wait(2); finger(7, h[0].get_center(), false); await wait(3); return true
	print("δεν βρέθηκε κουμπί ", id); return false
func run() -> void:
	root.size = Vector2i(1600, 720); g = load("res://main.tscn").instantiate(); root.add_child(g); await wait(5); g.opt.lang = "el"; g.apply_opt(); g.g = g.fresh()
	await tap("new"); ok("προειδοποίηση πριν την πρώτη βάρδια", g.hud.screen == "warn"); await tap("flash"); ok("χωρίς αναβοσβήσιμο", not g.opt.flash and g.world.steady); await tap("flash"); await tap("calm"); await tap("calm"); await tap("go"); ok("νέα βάρδια", g.state == "play" and g.story != null and g.opt.warned)
	g.begin("escort"); await wait(5); g.sub.hide_away(); var p0: Vector3 = g.pos; var y0: float = g.yaw
	finger(0, Vector2(250, 500), true); drag(0, Vector2(250, 380), Vector2(0, -120)); finger(1, Vector2(1100, 300), true); drag(1, Vector2(1200, 300), Vector2(100, 0)); await wait(40)
	ok("περπάτημα και ματιά μαζί", (g.pos - p0).length() > .1 and absf(g.yaw - y0) > .1); finger(0, Vector2(250, 380), false); finger(1, Vector2(1200, 300), false); await wait(3); ok("σταματάει", g.vel == 0.0)
	await tap("map"); ok("χάρτης", g.hud.screen == "map"); await tap("ph:3"); ok("χτυπάει τηλέφωνο", g.world.phones[3].ringing > 0); await tap("room:D"); ok("σημάδι δωματίου", g.marked == "D"); await tap("close"); ok("κλείσιμο χάρτη", g.hud.screen == "play")
	await tap("pause"); ok("παύση", g.hud.screen == "pause"); await tap("settings"); var v: bool = g.opt.voice; await tap("voices"); ok("αλλαγή φωνών", g.opt.voice != v); await tap("voices"); await tap("vol-"); await tap("vol+"); await tap("vvol-"); ok("χωριστή ένταση φωνών", g.opt.vvol == 7 and AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Voice")) < -.5 and absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Fx"))) < .1); await tap("vvol+"); await tap("fvol-"); await tap("fvol+"); await tap("avol-"); await tap("avol+"); await tap("tab:pic"); await tap("bright+"); ok("φωτεινότητα", g.opt.bright == 4 and g.env.tonemap_exposure > 1.25); await tap("bright-"); await tap("gfx-"); ok("γρήγορα γραφικά", g.opt.gfx == 0 and root.msaa_3d == Viewport.MSAA_DISABLED); await tap("gfx+"); ok("αυτόματα γραφικά", root.msaa_3d != Viewport.MSAA_DISABLED); await tap("tab:play"); await tap("sens+"); await tap("sens-"); await tap("lang"); ok("αγγλικά", L10n.lang == "en" and L10n.t("Παύση") == "Paused"); await tap("lang"); await tap("tab:prog"); await tap("privacy"); ok("απόρρητο", g.hud.screen == "privacy"); await tap("back")
	var ids: Array = g.hud.hot.map(func(h): return h[1]); ok("κρυμμένα σχόλια και μέτρηση", not "feedback" in ids and not "stats" in ids)
	var tone := PackedVector2Array(); for i in 44100: var a := sin(i * .05) * .2; tone.append(Vector2(a, a))
	await tap("tab:sound"); g.mic.keep(tone, 44100); await tap("unvoice"); ok("σβήσε τη φωνή μου", g.mic.clip == null and not FileAccess.file_exists(Mic.FILE)); await tap("unvoice"); ok("καμία φωνή", g.hud.note.begins_with("Δεν υπάρχει"))
	var code: String = g.app.export_code(); var o2: Dictionary = g.app.read_code(code); ok("αντίγραφο προόδου", o2.has("save") and g.app.read_code("SYN1.zzz!").is_empty()); g.restore(o2); ok("επαναφορά", g.has_save()); await wait(2); await tap("tab:prog"); await tap("delete"); await tap("yes"); ok("διαγραφή", not g.has_save()); g.restore(o2); await wait(2); await tap("back"); g.begin("escort"); await wait(3); await tap("pause"); await tap("how"); ok("πώς παίζεται", g.hud.screen == "how"); await tap("back"); ok("πίσω στην παύση", g.hud.screen == "pause"); await tap("resume"); ok("συνέχεια", g.hud.screen == "play")
	var u: Dictionary = g.use(null, "ΔΟΚΙΜΗ", .2); await wait(3); var c := Vector2.ZERO
	for h in g.hud.hot: if h[1] == "use": c = h[0].get_center()
	finger(3, c, true); var n := 0
	while not u.done and n < 600: await process_frame; n += 1
	finger(3, c, false); ok("κράτημα κουμπιού", u.done); g.hud.choices = ["Α", "Β"]; await wait(3); g.story.picked = -1; await tap("choice:1"); ok("απάντηση", g.story.picked == 1); g.hud.choices = []
	g.story.tell("apple", "Ένα μήλο."); await tap("map"); await tap("tape"); ok("σελίδα «Τι άκουσε»", g.hud.screen == "tape"); await tap("map"); await tap("close"); g.caught(); await wait(2); ok("πιάσιμο", g.state == "caught"); while g.ct < 1.4: await process_frame
	await wait(2); await tap("again"); await tap("again"); ok("νωρίς πάτημα δείχνει τη συμβουλή", g.state == "caught" and g.hud.big == Data.tip(g.caught_by, int(g.g.stuck))); while g.ct < 5.1: await process_frame
	await wait(2); await tap("again"); n = 0
	while g.state != "play" and n < 200: await process_frame; n += 1
	ok("επιστροφή στο ίδιο κεφάλαιο", g.story.chapter == "escort" and g.g.deaths == 1 and not g.g.tape.has("apple")); ok("παράλειψη στο πιάσιμο", n < 30); await wait(3); await tap("pause"); await tap("quit"); ok("αρχική με συνέχεια", g.state == "title" and g.has_save()); await tap("new"); ok("νέα βάρδια ρωτάει", g.hud.screen == "confirm" and g.state == "title"); await tap("back"); ok("Όχι κρατά τη βάρδια", g.hud.screen == "title" and g.has_save()); await tap("new"); await tap("yes"); ok("Ναι ξεκινά νέα", g.state == "play" and g.story.chapter == "start" and g.g.deaths == 0); g.g.deaths = 1; g.save("escort"); g.title(); await wait(3); await tap("continue"); ok("συνέχεια βάρδιας", g.story != null and g.story.chapter == "escort" and g.g.deaths == 1)
	var f := PackedVector2Array(); for i in 44100 * 2: var a := sin(i * .05) * .2 if i > 20000 and i < 70000 else 0.0; f.append(Vector2(a, a))
	ok("φωνή κρατιέται", g.mic.keep(f, 44100)); ok("κόβει τη σιωπή", absf(g.mic.clip.get_length() - 1.34) < .1); ok("παίζεται", g.mic.say() > 1.0); var s := PackedVector2Array(); s.resize(44100); ok("σιωπή απορρίπτεται", not g.mic.keep(s, 44100)); ok("αρχείο υπάρχει", FileAccess.file_exists(Mic.FILE))
	g.ending([{"text": ["x"]}], 2); await wait(2); ok("θυμάται το τέλος", g.opt.ends == [2]); ok("σβήνεται στο τέλος", not FileAccess.file_exists(Mic.FILE) and g.mic.clip == null and not g.has_save()); g.title(); await wait(3); await tap("chapters"); ok("οθόνη κεφαλαίων", g.hud.screen == "chapters"); await tap("chapter:9"); ok("ξεκινά στο φινάλε", g.state == "play" and g.story.chapter == "choose" and g.hud.hint.begins_with("Θυμήσου"))
	# παλιές αποθηκεύσεις: 3.4 με τρία μυστικά, με μισή κουβέντα, και μία χαλασμένη
	for ck in Story.ORDER:
		g.write_safe(g.SAVE, JSON.stringify({"p": 1, "deaths": 2, "stuck": 1, "files": 3, "known": ["coffee", "apple"], "base": ["coffee"], "said": ["Θα έρθω και για σένα."], "quoted": [], "did": {"coffee": "call", "phrase": "lure"}, "w": 2, "real": "A", "first": 1, "ck": ck, "sign": "apple", "call": {"fake": true, "asked": false}, "lines": "Γραμμή 1: κρεβάτια.", "seen": 1, "dark": 1}))
		var good: bool = g.load_save(); g.begin(g.g.ck); await wait(4); ok("παλιά αποθήκευση, " + ck, good and g.state == "play" and g.story.chapter == ck and g.story.knows("coffee") and g.story.knows("apple"))
	g.write_safe(g.SAVE, "{\"ck\": 4}"); g.write_safe(g.SAVE, "{\"ck\": 5}"); ok("χαλασμένη αποθήκευση δεν φορτώνει", not g.load_save()); g.drop_save(); g.title(); await wait(2)
	var len1: float = g.sfx.say("maria", "Εδώ κέντρο. Σας ακούω."); var a1: Array = g.sfx.speech.duplicate(true); g.sfx.say("it", "x"); g.sfx.say("maria", "Εδώ κέντρο. Σας ακούω."); ok("ίδια φράση, ίδιος ήχος", a1 == g.sfx.speech and a1.size() >= 4 and len1 < 3.0); print(a1)
	var said: float = g.sfx.say("maria", Data.L["r0"][1]); ok("ηχογραφημένη φράση", g.sfx.talk1.playing and g.sfx.speech.is_empty() and said > 1.0); g.sfx.hush(); ok("σταματά η φράση", not g.sfx.talk1.playing)
	await pads(); print("λάθη: ", bad); quit()

func key(k: Key, down := true) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e); await wait(3)
func joy(b: JoyButton, down := true) -> void: var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = down; Input.parse_input_event(e); await wait(3)
func axis(a: JoyAxis, v: float) -> void: var e := InputEventJoypadMotion.new(); e.axis = a; e.axis_value = v; Input.parse_input_event(e); await wait(2)

## Πλήκτρα που αλλάζουν, και ένα ψεύτικο χειριστήριο.
func pads() -> void:
	g.title(); g.hud._desk(true); await wait(3); g.hud.menu(PackedStringArray(["settings"])); g.hud.menu(PackedStringArray(["keys"])); await wait(2)
	g._pressed("bind:fwd"); await key(KEY_I); ok("νέο πλήκτρο", g.hud.ctl.key("fwd") == KEY_I and L10n.t("Σύρε εδώ για να περπατήσεις") == "Περπάτα με I A S D"); g._pressed("bind:use"); await key(KEY_I, false); await key(KEY_M); ok("ίδιο πλήκτρο αλλάζει θέση", g.hud.ctl.key("use") == KEY_M and g.hud.ctl.key("map") == KEY_E)
	g._pressed("bind:run"); await key(KEY_P); ok("πιασμένο πλήκτρο", g.hud.ctl.key("run") == KEY_SHIFT and g.hud.note != ""); g._pressed("rekeys"); ok("πλήκτρα όπως ήταν", g.hud.ctl.key("fwd") == KEY_W and g.opt.keys.is_empty())
	g.merge_opt({"keys": {"fwd": 73.0, "use": "x"}}); ok("πλήκτρα από αρχείο", g.hud.ctl.key("fwd") == KEY_I and g.hud.ctl.key("use") == KEY_E); g._pressed("rekeys")
	g.begin("escort"); await wait(5); g.sub.hide_away(); await key(KEY_W, false); var p0: Vector3 = g.pos; await key(KEY_W); await wait(30); ok("περπάτημα με πλήκτρα", (g.pos - p0).length() > .1); await key(KEY_W, false)
	await axis(JOY_AXIS_LEFT_Y, -1.0); p0 = g.pos; var y0: float = g.yaw; await axis(JOY_AXIS_RIGHT_X, 1.0); await wait(30); ok("χειριστήριο: περπάτημα και ματιά", g.hud.pad and (g.pos - p0).length() > .2 and absf(g.yaw - y0) > .1)
	await axis(JOY_AXIS_LEFT_Y, 0.0); await axis(JOY_AXIS_RIGHT_X, 0.0); await wait(2); ok("χειριστήριο: σταματάει", g.vel == 0.0)
	var u: Dictionary = g.use(null, "ΔΟΚΙΜΗ", .2); await wait(3); await joy(JOY_BUTTON_A); var n := 0
	while not u.done and n < 600: await process_frame; n += 1
	await joy(JOY_BUTTON_A, false); ok("χειριστήριο: κράτημα", u.done and not g.hud.holding); g.hud.choices = ["Α", "Β", "Γ"]; g.story.picked = -1; await wait(3); await joy(JOY_BUTTON_DPAD_RIGHT); await joy(JOY_BUTTON_A); ok("χειριστήριο: απάντηση", g.story.picked == 1); g.hud.choices = []; await joy(JOY_BUTTON_A, false)
	await joy(JOY_BUTTON_Y); ok("χειριστήριο: χάρτης", g.hud.screen == "map"); await joy(JOY_BUTTON_B); await joy(JOY_BUTTON_START); ok("χειριστήριο: παύση", g.hud.screen == "pause" and g.hud.ctl.sel == "resume"); await joy(JOY_BUTTON_DPAD_DOWN); await joy(JOY_BUTTON_DPAD_DOWN); await joy(JOY_BUTTON_A); ok("χειριστήριο: μενού", g.hud.screen == "settings"); await joy(JOY_BUTTON_B); await joy(JOY_BUTTON_A); ok("χειριστήριο: συνέχεια", g.hud.screen in ["play", "how"])
	finger(0, Vector2(250, 500), true); await wait(2); finger(0, Vector2(250, 500), false); ok("η αφή ξαναπαίρνει τον έλεγχο", not g.hud.pad and not g.hud.desk)
