class_name Hud
extends Control
## Ό,τι ζωγραφίζεται πάνω από τον κόσμο: χειριστήρια, στόχος, διάλογοι, χάρτης, χαρτιά, τίτλος, τέλος.
signal pressed(id: String)
const R := 120.0
const SNEAK := .52
const CREAM := Color("f0dcc0")
const INK := Color("1a0f0d")
const RED := Color("d8432c")
var m: Node                       # main
var screen := "title"             # title, play, map, file, pause, end
var move := Vector2.ZERO
var look := Vector2.ZERO
var move_id := -1
var look_id := -1
var use_id := -1
var origin := Vector2.ZERO
var holding := false
var objective := ""
var objective_t := 9.0
var hint := ""
var use_label := ""
var use_hold := 0.0
var use_prog := 0.0
var speaker := ""
var line := ""
var line_t := 0.0
var choices: Array = []
var choice_left := -1.0           # 0..1, αλλιώς χωρίς χρονόμετρο
var file_text := ""
var file_note := ""
var chevron := false
var chev_yaw := 0.0
var chev_m := 0
var noise := 0.0                  # 0..1 πόσο ακούγεσαι
var static_k := 0.0               # 0..1 πόσο κοντά είναι
var show_stick := true
var whisper := ""             # τι ψιθυρίζει το τέρας, γραμμένο
var whisper_t := 0.0
var show_map := false
var show_line := false
var buzz := false
var rec := false                  # δοκιμή γραμμής με το μικρόφωνο
var rec_level := 0.0
var mic_note := false             # εξήγηση πριν ζητηθεί άδεια για το μικρόφωνο
var on_line := false              # ό,τι απαντήσεις τώρα ακούγεται στη γραμμή
var tape_new := false             # μπήκε κάτι καινούριο στο «Τι άκουσε»
var tape_page := 0
var teach := ""                   # look, move, map, still, sneak
var looked := 0.0
var moved := 0.0
var dark := 0.0                   # μαύρο κάλυμμα
var big := ""                     # κείμενο πάνω στο μαύρο
var big_col := CREAM
var pages: Array = []             # τέλος
var page := 0
var page_t := 0.0
var t := 0.0
var hot: Array = []
var pad := false                  # χειριστήριο: κρύβει τον μοχλό της αφής και δείχνει ποιο κουμπί είναι διαλεγμένο
var big_screen := false          # υπολογιστής, όχι κινητό στο χέρι
var ctl: Controls
var tab := "sound"
var desk := false                 # πληκτρολόγιο και ποντίκι. Αλλάζει με ό,τι άγγιξες τελευταίο
var touched_at := -10000
var had_lock := false             # το ποντίκι ήταν κλειδωμένο: αν φύγει μόνο του (Esc του browser), παύση
var mouse_look := false           # σύρσιμο με το ποντίκι, αν ο browser δεν δίνει κλείδωμα
var kb_move := false
var esc_at := -10000
var scale_k: float:            # μέγεθος γραμμάτων
	get: return [1.0, 1.15, 1.3][m.opt.size]
var back_to := "title"
var ask := ""                     # delete, import, new
var chapter := -1                 # από πού ξεκινά η νέα βάρδια που περιμένει το «Ναι»
var pending: Dictionary = {}
var note := ""
var box: TextEdit
var sofia: Font = load("res://fonts/sofia.ttf")
var mono: Font = load("res://fonts/cousine.ttf")
var hand: Font = load("res://fonts/mansalva.ttf")

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	L10n.desk = false
	ctl = Controls.new(); ctl.m = m; ctl.hud = self; add_child(ctl); L10n.pad = false; L10n.keys = ctl.names()
	big_screen = OS.has_feature("pc"); if OS.has_feature("windows"): _desk(true)
	if OS.has_feature("web") and int(JavaScriptBridge.eval("matchMedia('(pointer: fine)').matches ? 1 : 0")) == 1: big_screen = true; _desk(true)

func use_pad(on: bool) -> void:
	if pad == on: return
	pad = on; L10n.pad = on; ctl.sel = ""
	for l in get_tree().get_nodes_in_group("tr"): l.text = L10n.t(l.get_meta("src"))

func _desk(on: bool) -> void:
	use_pad(false)
	if desk == on: return
	desk = on; L10n.desk = on
	for l in get_tree().get_nodes_in_group("tr"): l.text = L10n.t(l.get_meta("src"))

func clear() -> void:
	move = Vector2.ZERO; look = Vector2.ZERO; move_id = -1; look_id = -1; use_id = -1; holding = false; objective = ""; hint = ""; use_label = ""; speaker = ""; line = ""; choices = []; whisper_t = 0
	choice_left = -1; chevron = false; show_map = false; show_line = false; buzz = false; teach = ""; big = ""; pages = []; rec = false; mic_note = false; on_line = false; tape_new = false; show_stick = true; static_k = 0; use_prog = 0

func _input(e: InputEvent) -> void:
	if e is InputEventKey: _key(e)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT: _click(e)
	elif e is InputEventMouseMotion:
		if screen == "play" and (mouse_look or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED) and (not pad or e.relative.length() > 3.0): _desk(true); look += e.relative; looked += e.relative.length() / 700.0
	elif e is InputEventScreenTouch:
		touched_at = Time.get_ticks_msec(); _desk(false)
		var p: Vector2 = make_input_local(e).position
		if e.pressed:
			for i in range(hot.size() - 1, -1, -1):
				if hot[i][0].has_point(p):
					var id: String = hot[i][1]
					if id == "use": use_id = e.index; holding = true
					pressed.emit(id); return
			if screen != "play": return
			if p.x < size.x * .42 and show_stick:
				if move_id < 0: move_id = e.index; origin = Vector2(clampf(p.x, 150, size.x), clampf(p.y, 170, size.y - 130)); _stick(p)
			elif look_id < 0: look_id = e.index
		else:
			if e.index == move_id: move_id = -1; move = Vector2.ZERO
			if e.index == look_id: look_id = -1
			if e.index == use_id: use_id = -1; holding = false
	elif e is InputEventScreenDrag:
		if e.index == move_id: _stick(make_input_local(e).position)
		elif e.index == look_id: look += e.relative; looked += e.relative.length() / 700.0

func _stick(p: Vector2) -> void: move = ((p - origin) / R).limit_length(1.0)

func _hit(p: Vector2) -> String:
	for i in range(hot.size() - 1, -1, -1):
		if hot[i][0].has_point(p): return hot[i][1]
	return ""

## Το κλείδωμα του ποντικιού ζητιέται μόνο μέσα από κλικ ή πλήκτρο, αλλιώς ο browser το αρνείται.
func _grab() -> void:
	if desk and screen == "play" and m.state == "play" and choices.is_empty(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _click(e: InputEventMouseButton) -> void:
	if Time.get_ticks_msec() - touched_at < 800: return      # ο browser στέλνει και «κλικ» μετά από άγγιγμα
	if not e.pressed:
		mouse_look = false
		if use_id == -2: use_id = -1; holding = false
		return
	_desk(true)
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:      # ο δείκτης δεν φαίνεται: το κλικ κάνει ό,τι δείχνει η οθόνη
		if m.state == "caught": pressed.emit("again")
		elif screen == "play" and use_label != "" and choices.is_empty(): use_id = -2; holding = true; pressed.emit("use")
		elif screen == "play" and line != "" and choices.is_empty(): pressed.emit("skip")
		return
	var id := _hit(make_input_local(e).position)
	if id != "":
		if id == "use": use_id = -2; holding = true
		pressed.emit(id)
	elif screen == "play": mouse_look = true
	_grab()

func _key(e: InputEventKey) -> void:
	var k := e.physical_keycode if e.physical_keycode != 0 else e.keycode      # ίδια θέση πλήκτρων και με ελληνική διάταξη
	if not e.pressed:
		if k in [ctl.key("use"), ctl.key("skip")] and use_id == -3: use_id = -1; holding = false
		return
	if e.echo or screen == "feedback" and k != KEY_ESCAPE: return
	_desk(true)
	if ctl.waiting != "": note = ctl.bind(k); esc_at = Time.get_ticks_msec(); return
	var using: bool = screen == "play" and m.state == "play" and use_label != "" and choices.is_empty()
	match k:
		KEY_F11:
			if OS.has_feature("windows"): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		KEY_ESCAPE, KEY_P:
			# το ίδιο Esc που ξεκλείδωσε το ποντίκι (και έκανε παύση) δεν πρέπει να τη βγάλει
			if (screen != "title" or OS.has_feature("windows") and k == KEY_ESCAPE) and Time.get_ticks_msec() - esc_at > 300: m._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4:
			var i: int = k - (KEY_1 if k <= KEY_4 else KEY_KP_1)
			if screen == "play" and i < choices.size(): pressed.emit("choice:%d" % i)
	if k == ctl.key("map") or k == KEY_TAB:
		if screen in ["map", "tape"]: pressed.emit("close")
		elif screen == "play" and m.state == "play" and show_map: pressed.emit("map")
	elif k == ctl.key("use") and (using or screen == "file"):
		if using: use_id = -3; holding = true; pressed.emit("use")
		else: pressed.emit("close")
	elif k in [ctl.key("skip"), KEY_ENTER, KEY_KP_ENTER]:
		if m.state == "caught": pressed.emit("again")
		elif screen in ["title", "warn"]: pressed.emit("go" if screen == "warn" else "continue" if m.has_save() else "new")
		elif screen == "end":
			for h in hot: if h[1] == "page": pressed.emit("page"); break
		elif screen == "play" and line != "" and choices.is_empty(): pressed.emit("skip")
		elif using and k == ctl.key("skip"): use_id = -3; holding = true; pressed.emit("use")
	_grab()

## WASD και βελάκια: περπάτημα κάτω από το όριο του θορύβου, με Shift τρέξιμο.
func _keys_and_lock() -> void:
	var v := Vector2.ZERO
	if desk and not pad and screen == "play":
		var on := func(a: Key, b: Key) -> float: return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0
		v = Vector2(on.call(ctl.key("right"), KEY_RIGHT) - on.call(ctl.key("left"), KEY_LEFT), on.call(ctl.key("back"), KEY_DOWN) - on.call(ctl.key("fwd"), KEY_UP))
	if v != Vector2.ZERO: move = v.normalized() * (1.0 if Input.is_physical_key_pressed(ctl.key("run")) else SNEAK * .96); kb_move = true
	elif kb_move: move = Vector2.ZERO; kb_move = false
	var want: bool = desk and not pad and screen == "play" and choices.is_empty() and m.state in ["play", "caught"]
	var locked := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if locked and not want: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif had_lock and want and not locked and m.state == "play" and not pad: esc_at = Time.get_ticks_msec(); pressed.emit("pause")
	had_lock = want and locked

func release() -> void: mouse_look = false; kb_move = false; move = Vector2.ZERO; move_id = -1; look_id = -1; use_id = -1; holding = false; look = Vector2.ZERO

func _process(d: float) -> void:
	_keys_and_lock(); t += d; line_t += d; objective_t += d; page_t += d; whisper_t = maxf(0, whisper_t - d); queue_redraw()

# ---------------------------------------------------------------- σχέδιο
func txt(s: String, p: Vector2, px: int, col: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, f: Font = null, shadow := true) -> void:
	var fo := f if f else sofia; s = L10n.t(s)
	if al == HORIZONTAL_ALIGNMENT_CENTER and w < 0: w = 1400; p.x -= 700
	if al == HORIZONTAL_ALIGNMENT_RIGHT and w < 0: w = 1400; p.x -= 1400
	if shadow: draw_string_outline(fo, p, s, al, w, px, 8, Color(0, 0, 0, col.a * .8))
	draw_string(fo, p, s, al, w, px, col)

func wrap_h(s: String, px: int, w: float, f: Font) -> float: return f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, w, px).y

func btn(id: String, r: Rect2, label: String, px := 42, fill := Color(.06, .035, .035, .82), col := CREAM, grow := 10.0) -> void:
	draw_rect(r, fill); draw_rect(r, Color(col, .55), false, 2.0)
	txt(label, Vector2(r.position.x, r.get_center().y + px * .34), px, col, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, null, false); hot.append([r.grow(grow), id])

func _draw() -> void:
	hot = []
	match screen:
		"title": _title()
		"play": _play()
		"map": _map()
		"tape": _tape()
		"file": _file()
		"pause": _pause()
		"chapters": _chapters()
		"end": _end()
		"settings": _settings()
		"how": _how()
		"privacy": _privacy()
		"confirm": _confirm()
		"feedback": _feedback()
		"keys": _keys()
		"warn": _warning()
	ctl.settle()
	if box and screen != "feedback": box.queue_free(); box = null; DisplayServer.virtual_keyboard_hide()

func coil(a: Vector2, b: Vector2, r: float, turns: float, col: Color, w: float) -> void:
	var pts := PackedVector2Array(); var n := int(turns * 14)
	for i in n + 1:
		var k := float(i) / n; var an := k * turns * TAU; pts.append(a.lerp(b, k) + Vector2(cos(an) * r * .8, sin(an) * r + sin(k * PI) * 26.0))
	draw_polyline(pts, col, w, true)

func _title() -> void:
	var x := 110.0
	var sh := Color(.004, .008, .010, .74); var no := Color(sh, 0.0); draw_polygon([Vector2.ZERO, Vector2(size.x * .30, 0), Vector2(size.x * .30, size.y), Vector2(0, size.y)], [sh, Color(sh, .60), Color(sh, .60), sh]); draw_polygon([Vector2(size.x * .30, 0), Vector2(size.x * .56, 0), Vector2(size.x * .56, size.y), Vector2(size.x * .30, size.y)], [Color(sh, .60), no, no, Color(sh, .60)])
	txt("Ο Συνδρομητής", Vector2(x, 185), 140, CREAM); txt("Όροφος −3, νυχτερινή βάρδια. Βγάλε έξω τους ζωντανούς.", Vector2(x + 4, 240), 40, Color(CREAM, .8))
	var y := 266.0; var dim := Color(.06, .035, .035, .82)
	if m.has_save(): btn("continue", Rect2(x, y, 420, 80), "Συνέχεια", 48, CREAM, INK); y += 93
	btn("new", Rect2(x, y, 420, 80), "Νέα βάρδια", 48, dim if m.has_save() else CREAM, CREAM if m.has_save() else INK); y += 93
	if m.chapters_open() > 0: btn("chapters", Rect2(x, y, 420, 80), "Κεφάλαια", 48, dim); y += 93
	btn("how", Rect2(x, y, 320, 74), "Πώς παίζεται", 36, dim, CREAM, 6); btn("settings", Rect2(x + 336, y, 320, 74), "Ρυθμίσεις", 36, dim, CREAM, 6)
	txt(L10n.t("Έκδοση %s") % App.VERSION, Vector2(size.x - 24, size.y - 26), 24, Color(CREAM, .5), HORIZONTAL_ALIGNMENT_RIGHT)
	txt("Φόρα ακουστικά.", Vector2(x, size.y - 40), 32, Color(CREAM, .75))

func _chapters() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .8)); txt("Κεφάλαια", Vector2(60, 92), 72, CREAM); btn("back", Rect2(size.x - 290, 30, 230, 84), "Πίσω", 44, CREAM, INK)
	var w := (size.x - 120 - 4 * 18) / 5.0; var h := (size.y - 150 - 130 - 18) / 2.0
	for i in Story.ORDER.size():
		var r := Rect2(60 + (i % 5) * (w + 18), 150 + (i / 5) * (h + 18), w, h); var ok: bool = i <= m.chapters_open()
		if ok: btn("chapter:%d" % i, r, "", 40, Color(.12, .06, .05, .9), CREAM, 4)
		else: draw_rect(r, Color(.06, .035, .035, .6))
		txt(str(i + 1), r.position + Vector2(20, 58), 52, Color(1, .66, .36) if ok else Color(CREAM, .25), HORIZONTAL_ALIGNMENT_LEFT, -1, null, false); txt(Data.CHAPTERS[Story.ORDER[i]] if ok else "Κλειστό", Vector2(r.position.x + 20, r.end.y - 26), 38, Color(CREAM, 1.0 if ok else .3), HORIZONTAL_ALIGNMENT_LEFT, -1, null, false)
	for i in 3: var got: bool = (i + 1) in m.opt.ends; txt(L10n.t("Τέλος %d: %s") % [i + 1, L10n.t(Data.ENDS[i] if got else "δεν το είδες ακόμα")], Vector2(60 + i * (size.x - 120) / 3.0, size.y - 50), 34, CREAM if got else Color(CREAM, .4))

func _play() -> void:
	if dark > 0: draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, dark))
	if big != "": var bw := minf(size.x - 120, 1400); draw_multiline_string(sofia, Vector2(size.x / 2 - bw / 2, size.y * .47), L10n.t(big), HORIZONTAL_ALIGNMENT_CENTER, bw, 62, -1, big_col)      # μεγάλες φράσεις: σε δεύτερη γραμμή, όχι κομμένες
	if m.state == "caught" and m.ct > 1.2: hot.append([Rect2(Vector2.ZERO, size), "again"]); txt("Πάτα για να συνεχίσεις", Vector2(size.x / 2, size.y - 50), 34, Color(CREAM, .6), HORIZONTAL_ALIGNMENT_CENTER)
	if dark > .98 or m.state == "caught": return     # τίποτα πάνω στο πρόσωπο του τέρατος
	if whisper_t > 0 and line == "" and choices.is_empty(): txt(whisper, Vector2(size.x / 2, size.y * .66), 44, Color(.95, .32, .22, minf(1, whisper_t) * .95), HORIZONTAL_ALIGNMENT_CENTER, -1, hand)
	# στόχος
	if objective != "":
		var flash := clampf(1.0 - (objective_t - 1.0) / 1.5, 0, 1); var op := int(38 * scale_k); var w := sofia.get_string_size(L10n.t(objective), HORIZONTAL_ALIGNMENT_LEFT, -1, op).x + 64
		draw_rect(Rect2(size.x / 2 - w / 2, 18, w, 62), Color(.05, .03, .03, .72)); draw_rect(Rect2(size.x / 2 - w / 2, 18, 8, 62), RED)
		txt(objective, Vector2(size.x / 2, 62), op, CREAM.lerp(Color(1, .75, .4), flash), HORIZONTAL_ALIGNMENT_CENTER, -1, null, false)
		if chevron:
			var c := Vector2(size.x / 2, 122); var a := chev_yaw
			var f := func(v: Vector2) -> Vector2: return c + v.rotated(a)
			draw_colored_polygon(PackedVector2Array([f.call(Vector2(0, -24)), f.call(Vector2(18, 16)), f.call(Vector2(0, 7)), f.call(Vector2(-18, 16))]), Color(CREAM, .9)); txt(L10n.t("%d μ") % chev_m, c + Vector2(34, 12), 32, Color(CREAM, .85))
	btn("pause", Rect2(26, 22, 70, 62), "II", 34)
	# χάρτης και φορητό
	if show_map: btn("map", Rect2(size.x - 236, 20, 210, 88), L10n.t("ΧΑΡΤΗΣ") + (" · Y" if pad else " · " + ctl.key_name("map") if desk else ""), 42, CREAM if teach == "map" and fmod(t, .9) < .5 else Color(.06, .035, .035, .82), INK if teach == "map" and fmod(t, .9) < .5 else CREAM)
	if show_line: _scope(Rect2(size.x - 236, 118, 210, 44))
	if show_stick and not desk and not pad and not m.frozen and choices.is_empty():      # όχι κάτω από τις επιλογές διαλόγου
		var c := origin if move_id >= 0 else Vector2(230, size.y - 200); var on := move_id >= 0; var loud := move.length() > SNEAK
		draw_arc(c, R, 0, TAU, 48, Color(CREAM, .5 if on else .3), 4, true); draw_arc(c, R * SNEAK, 0, TAU, 40, Color(CREAM, .4 if on else .22), 2, true)
		draw_circle(c + move * R, 46, Color(RED if on and loud and teach_noise() else CREAM, .5 if on else .22))
		if on and loud and teach_noise(): draw_arc(c, R + 12 + fmod(t * 70, 34), 0, TAU, 48, Color(RED, .5 * (1 - fmod(t * 70, 34) / 34)), 3, true)
	if teach == "look" and looked < 1.0:
		var q := Vector2(size.x * .73, size.y * .52); draw_line(q - Vector2(130, 0), q + Vector2(130, 0), Color(CREAM, .3), 4); draw_circle(q + Vector2(sin(t * 2.4) * 110, 0), 38, Color(CREAM, .6)); _tip("Σύρε εδώ για να κοιτάξεις γύρω", q - Vector2(0, 70))
	if teach == "move" and moved < 1.5: _stick_tip("Σύρε εδώ για να περπατήσεις")
	if teach == "sneak": _stick_tip("Λίγο: σιγά.   Τέρμα: σε ακούει.")
	if hint != "":
		var hp := int(46 * scale_k); var full := L10n.t(hint); var most := minf(1100, size.x - 160)
		var box_ := sofia.get_multiline_string_size(full, HORIZONTAL_ALIGNMENT_CENTER, most, hp); var one := sofia.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, hp).x
		var hw := minf(one, most) + 60; var hy := size.y * (.18 if rec else .30); var more := maxf(0.0, box_.y - sofia.get_height(hp))
		draw_rect(Rect2(size.x / 2 - hw / 2, hy - 48, hw, 70 + more), Color(CREAM, .93))
		if one <= most: txt(hint, Vector2(size.x / 2, hy + 3), hp, INK, HORIZONTAL_ALIGNMENT_CENTER, -1, null, false)
		else: draw_multiline_string(sofia, Vector2(size.x / 2 - most / 2, hy + 3), full, HORIZONTAL_ALIGNMENT_CENTER, most, hp, -1, INK)
	if use_label != "" and choices.is_empty():
		var label := ("A · " if pad else ctl.key_name("use") + " · " if desk else "") + L10n.t(use_label)
		var w := maxf(260, sofia.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x + 70); var r := Rect2(size.x - 50 - w, size.y - 220, w, 118)
		if buzz: r.position += Vector2(randf_range(-6, 6), randf_range(-4, 4))
		draw_rect(r, Color(CREAM, .95)); if use_prog > 0: draw_rect(Rect2(r.position, Vector2(r.size.x * use_prog, r.size.y)), Color(RED, .9))
		txt(label, Vector2(r.position.x, r.get_center().y + 16), 46, INK, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, null, false)
		if use_hold > 0: var hw := maxf(r.size.x, sofia.get_string_size(L10n.t("κράτα το πατημένο"), HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 12); txt("κράτα το πατημένο", Vector2(minf(r.get_center().x - hw / 2, size.x - 24 - hw), r.position.y - 16), 32, CREAM, HORIZONTAL_ALIGNMENT_CENTER, hw)
		hot.append([r.grow(24), "use"])
	if desk and not pad and m.state == "play" and choices.is_empty() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: txt("Κάνε κλικ για να κοιτάς με το ποντίκι", Vector2(size.x / 2, size.y * .56), 34, Color(CREAM, .8), HORIZONTAL_ALIGNMENT_CENTER)
	if rec: _rec()
	if mic_note: _mic_note()
	_dialogue()

func teach_noise() -> bool: return m.noise_matters
## Οδηγία σε πλαίσιο. Το p είναι το κάτω μέσο του. Τα τρία κενά αλλάζουν γραμμή.
func _tip(s: String, p: Vector2) -> void:
	var px := int(50 * minf(scale_k, 1.15)); var rows := L10n.t(s).split("   "); var w := 0.0
	for row in rows: w = maxf(w, sofia.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	var lh := px * 1.15; var box := Rect2(clampf(p.x - w / 2 - 24, 20, size.x - w - 68), p.y - rows.size() * lh - 20, w + 48, rows.size() * lh + 20)
	draw_rect(box, Color(.05, .03, .03, .8))
	for i in rows.size(): txt(rows[i], Vector2(box.get_center().x, box.position.y + px + 4 + i * lh), px, CREAM, HORIZONTAL_ALIGNMENT_CENTER, -1, null, false)

## Πάνω από το χειριστήριο, πιο ψηλά και από τον κόκκινο κύκλο του θορύβου. Αν ο αντίχειρας είναι ψηλά, δίπλα του.
func _stick_tip(s: String) -> void:
	var c := origin if move_id >= 0 else Vector2(230, size.y - 200)
	var y := c.y - R - 56
	_tip(s, Vector2(c.x, y) if y > 330 else Vector2(c.x + R + 330, c.y))

func _rec() -> void:
	var w := 860.0; var r := Rect2(size.x / 2 - w / 2, size.y * .27, w, 250); draw_rect(r, Color(.03, .02, .02, .86)); txt("«Εδώ κέντρο. Σας ακούω.»", Vector2(size.x / 2, r.position.y + 84), 68, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	for i in 41: var h := 4.0 + rec_level * 70.0 * absf(sin(i * 1.3 + t * 9)) * (1 - absf(i - 20) / 22.0); draw_rect(Rect2(size.x / 2 - 328 + i * 16, r.position.y + 150 - h / 2, 8, h), Color(1, .66, .36) if holding else Color(CREAM, .35))
	txt("Η ηχογράφηση μένει μόνο σε αυτή τη συσκευή και σβήνεται όταν τελειώσεις το παιχνίδι.", Vector2(size.x / 2, r.end.y - 22), 28, Color(CREAM, .75), HORIZONTAL_ALIGNMENT_CENTER)

## Πριν ζητηθεί άδεια για το μικρόφωνο: τι θα γίνει με τη φωνή σου.
func _mic_note() -> void:
	var w := 1000.0; var body := "Αν δεχτείς, γράφεται μία φράση και ακούγεται αργότερα μέσα στο παιχνίδι. Δεν στέλνεται πουθενά. Τη σβήνεις όποτε θέλεις από τις Ρυθμίσεις."; var px := int(34 * minf(scale_k, 1.15))
	var h := sofia.get_multiline_string_size(L10n.t(body), HORIZONTAL_ALIGNMENT_CENTER, w - 80, px).y; var r := Rect2(size.x / 2 - w / 2, size.y * .2, w, h + 130); draw_rect(r, Color(.03, .02, .02, .9)); draw_rect(Rect2(r.position, Vector2(8, r.size.y)), Color(1, .66, .36))
	txt("Η φωνή σου μένει μόνο σε αυτή τη συσκευή", Vector2(size.x / 2, r.position.y + 62), 48, CREAM, HORIZONTAL_ALIGNMENT_CENTER); draw_multiline_string(sofia, Vector2(r.position.x + 40, r.position.y + 112), L10n.t(body), HORIZONTAL_ALIGNMENT_CENTER, w - 80, px, -1, Color(CREAM, .85))

func _scope(r: Rect2) -> void:
	draw_rect(r, Color(.03, .02, .02, .8)); var pts := PackedVector2Array()
	for i in 43:
		var a := (sin(i * 1.7 + t * 31) + sin(i * .9 - t * 17)) * .5 * randf_range(.6, 1.0) * static_k * 19.0 + sin(i * .5 + t * 5) * 1.5
		pts.append(Vector2(r.position.x + i * 5, r.get_center().y + a))
	draw_polyline(pts, Color(1, .74, .36).lerp(RED, static_k), 2.5, true)

var timed := ""
var beats := PackedFloat32Array()
func _dialogue() -> void:
	var w := 860.0; var x := size.x / 2 - w / 2; var y := size.y - 28.0
	if not choices.is_empty():
		var wide := choices.size() > 2; var bw := 650.0; var bx := size.x / 2 - bw - 6 if wide else size.x - 700; var rows := ceili(choices.size() / 2.0) if wide else choices.size(); y -= rows * 88
		for i in choices.size(): btn("choice:%d" % i, Rect2(bx + (i % 2 * (bw + 12) if wide else 0.0), y + (i / 2 if wide else i) * 88, bw, 78), ("%d.  " % (i + 1) if desk and not pad else "") + L10n.t(choices[i]), int(40 * minf(scale_k, 1.15)), Color(CREAM, .95), INK, 4)
		if on_line:      # πάνω από τις απαντήσεις: αυτό δεν το ακούει μόνο ο άνθρωπος
			var wt := bw * 2 + 12 if wide else bw; var tag := L10n.t("ΣΤΗ ΓΡΑΜΜΗ · ό,τι πεις το ακούει κι εκείνο"); y -= 50; draw_rect(Rect2(bx, y, wt, 44), Color(RED, .92)); var pts := PackedVector2Array()
			for i in 26: pts.append(Vector2(bx + 14 + i * 3.4, y + 22 + sin(i * 1.3 + t * 22) * sin(i * .121) * 13.0))
			draw_polyline(pts, CREAM, 2.5, true); txt(tag, Vector2(bx + 116, y + 33), int(30 * minf(1.0, (wt - 130) / sofia.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x)), CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, null, false)
		if choice_left >= 0: y -= 16; draw_rect(Rect2(bx, y, (bw * 2 + 12 if wide else bw) * choice_left, 8), RED)
		y -= 14
	if line != "":
		var full := L10n.t(line); var lp := int(42 * scale_k)
		if full != timed: timed = full; beats = Data.beats(full)
		var n := 0; while n < beats.size() and beats[n] <= line_t: n += 1
		var shown := full.substr(0, n); var h := sofia.get_multiline_string_size(full, HORIZONTAL_ALIGNMENT_CENTER, w - 60, lp).y; var top := y - h - 26 - (34 if speaker != "" else 0)
		draw_rect(Rect2(x, top, w, y - top), Color(.03, .02, .02, .74)); if speaker != "": txt(speaker, Vector2(x, top + 36), 28, Color(1, .66, .36), HORIZONTAL_ALIGNMENT_CENTER, w, null, false)
		draw_multiline_string(sofia, Vector2(x + 30, top + (34 if speaker != "" else 0) + 46), shown if shown.length() < full.length() else full, HORIZONTAL_ALIGNMENT_CENTER, w - 60, lp, -1, CREAM)
		if choices.is_empty(): hot.append([Rect2(x, top, w, y - top), "skip"])

const WINGS := {"N": Color("d3dcbf"), "E": Color("c9d9d8"), "W": Color("ebd6a4"), "S": Color("ecd3bf")}
func _map() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.02, .014, .012, .93)); var s := minf((size.y - 60) / 16.2, (size.x - 480) / 18.0); var o := Vector2(36, 30) + Vector2(s, s) * -.5
	var paper := Rect2(o + Vector2(s, s) * .5, Vector2(18, 16.2) * s); draw_rect(paper, Color("c9bb98")); for i in 5: draw_line(paper.position + Vector2(0, paper.size.y * i / 4), paper.position + Vector2(paper.size.x, paper.size.y * i / 4), Color(0, 0, 0, .05), 3)
	var at := func(p: Vector3) -> Vector2: return o + Vector2(p.x / Plan.C + .5, p.z / Plan.C + .5) * s
	for y in Plan.MAP.size():
		for x in 19:
			var ch := Plan.at(Vector2i(x, y)); if ch == "#": continue
			draw_rect(Rect2(o + Vector2(x, y) * s, Vector2(s, s)).grow(.5), WINGS[Plan.wing(Vector2i(x, y))] if ch == "." else Color("a8976f") if m.marked != ch else Color("d9734d"))
	for r in Plan.ROOMS:
		var a := Vector2(99, 99); var b := Vector2.ZERO
		for y in Plan.MAP.size():
			for x in 19:
				if Plan.at(Vector2i(x, y)) == r: a = a.min(Vector2(x, y)); b = b.max(Vector2(x + 1, y + 1))
		var rc := Rect2(o + a * s, (b - a) * s); draw_rect(rc, INK, false, 4)
		var q: Vector2 = (Vector2(Plan.DOORS[r][0]) + Vector2(Plan.DOORS[r][1])) / 2 + Vector2(.5, .5); draw_circle(o + q * s, 9 if m.world.doors[r].target > .5 else 8, Color("3c7a3a") if m.world.doors[r].target > .5 and r != "E" else Color("8f2a1c"))
		if r == "E": txt("ΑΣΑΝΣΕΡ", o + (b + Vector2(.15, -.25)) * s, 28, INK, HORIZONTAL_ALIGNMENT_LEFT, -1, null, false)
		else: var fw := sofia.get_string_size(L10n.t(Plan.ROOMS[r].name), HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x; txt(Plan.ROOMS[r].name, Vector2(rc.position.x - 60, rc.get_center().y + 11), int(32 * minf(1.0, (rc.size.x - 14) / fw)), INK, HORIZONTAL_ALIGNMENT_CENTER, rc.size.x + 120, null, false)
		hot.append([rc.grow(4), "room:" + r])
	# τα σημάδια των πτερύγων
	for w in Plan.MARKS:
		var c: Vector2 = o + (Vector2(Plan.MARKS[w]) + Vector2(.5, .5)) * s; var h := s * .36; var k: Color = {"N": Color("1f7a45"), "E": Color("1d5c8c"), "W": Color("b0741a"), "S": Color("9c2114")}[w]; draw_rect(Rect2(c - Vector2(h, h), Vector2(h, h) * 2), k)
		var tri := func(pts: Array) -> void: draw_colored_polygon(PackedVector2Array(pts.map(func(q: Vector2) -> Vector2: return c + q * h)), CREAM)
		match w:
			"N": draw_rect(Rect2(c + Vector2(-.45, -.65) * h, Vector2(.9, 1.3) * h), CREAM, false, 3); draw_line(c + Vector2(-.4, -.6) * h, c + Vector2(.4, .6) * h, CREAM, 3); draw_line(c + Vector2(.4, -.6) * h, c + Vector2(-.4, .6) * h, CREAM, 3)
			"E": tri.call([Vector2(-.3, .7), Vector2(-.3, -.1), Vector2(-.12, -.35), Vector2(-.12, -.75), Vector2(.12, -.75), Vector2(.12, -.35), Vector2(.3, -.1), Vector2(.3, .7)])
			"W": tri.call([Vector2(-.2, .7), Vector2(-.2, -.1), Vector2(.2, -.1), Vector2(.2, .7)]); tri.call([Vector2(0, -.8), Vector2(.18, -.4), Vector2(0, -.18), Vector2(-.18, -.4)])
			"S": tri.call([Vector2(-.6, -.1), Vector2(0, -.7), Vector2(.6, -.1)]); tri.call([Vector2(-.6, .15), Vector2(.6, .15), Vector2(0, .75)])
	for g in Plan.GATES:
		if not m.plan.gate_open[g]:
			var a: Vector2 = at.call(Plan.pos(Plan.GATES[g][0])); var b: Vector2 = at.call(Plan.pos(Plan.GATES[g][1])); var c := (a + b) / 2; var v := (b - a).orthogonal() * .5; draw_line(c - v, c + v, Color("8f2a1c"), 9)
	if m.phones_on:
		for i in Plan.PHONES.size():
			var P: Dictionary = Plan.PHONES[i]; var c: Vector2 = at.call(Plan.pos(P.c)) - Vector2(P.s) * s * .02; var ringing: bool = m.world.phones[i].ringing > 0; var pul := (sin(t * 6) * .5 + .5) * 6 if ringing or teach == "phone" else 0.0
			draw_circle(c, s * .43 + pul, Color("8f2a1c") if m.ring_cd <= 0 or ringing else Color("7a6b58")); txt(str(P.ext), Vector2(c.x - 40, c.y + 9), 27, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 80, null, false); hot.append([Rect2(c - Vector2(s, s) * .62, Vector2(s, s) * 1.24), "ph:%d" % i])
	var me: Vector2 = at.call(m.pos); var f := Vector2(-sin(m.yaw), -cos(m.yaw)); draw_colored_polygon(PackedVector2Array([me + f * 20, me - f * 12 + f.orthogonal() * 13, me - f * 12 - f.orthogonal() * 13]), Color("14100e")); draw_arc(me, 20 + sin(t * 4) * 3, 0, TAU, 24, Color("14100e", .5), 2, true)
	if m.eyes and m.sub.mode != "off":      # η Χρύσα το βλέπει στην κάμερα και σου το δείχνει
		var e: Vector2 = at.call(m.sub.position); draw_circle(e, 17 + sin(t * 7) * 3, Color(RED, .35)); draw_circle(e, 12, RED); draw_arc(e, 6, 0, TAU, 16, INK, 3, true)
	var rx := paper.end.x + 36; var w := size.x - rx - 30
	btn("close", Rect2(rx, 30, w, 92), "Κλείσε τον χάρτη", 42, CREAM, INK)
	var n: int = m.g.tape.size(); var flash := tape_new and fmod(t, .9) < .5
	btn("tape", Rect2(rx, 134, w, 78), L10n.t("Τι άκουσε στη γραμμή (%d)") % n, 36, RED if flash else Color(.06, .035, .035, .82), CREAM, 4)
	draw_multiline_string(sofia, Vector2(rx, 268), L10n.t(m.map_note if m.map_note != "" else objective), HORIZONTAL_ALIGNMENT_LEFT, w, int(40 * minf(scale_k, 1.1)), -1, Color(1, .75, .45))
	draw_multiline_string(sofia, Vector2(rx, 420), L10n.t("Πάτα ένα δωμάτιο και το βέλος σε οδηγεί εκεί.") + ("\n" + L10n.t("Πάτα ένα κόκκινο τηλέφωνο για να χτυπήσει.") if m.phones_on else ""), HORIZONTAL_ALIGNMENT_LEFT, w, 34, -1, Color(CREAM, .85))
	if m.phones_on and m.ring_cd > 0: txt(L10n.t("Η γραμμή ελευθερώνεται σε %d") % ceili(m.ring_cd), Vector2(rx, 560), 30, Color(CREAM, .7))
	if m.eyes: txt("Το κόκκινο μάτι είναι αυτό." if m.sub.mode != "off" else "Τώρα δεν το πιάνει καμία κάμερα.", Vector2(rx, 620), 34, RED)

## «Τι άκουσε»: κάθε πράγμα που ειπώθηκε σε γραμμή, πού, αν ήταν ψέμα, και τι έχει κάνει με αυτό ως τώρα.
const PER := 5
func _tape() -> void:
	tape_new = false; draw_rect(Rect2(Vector2.ZERO, size), Color(.02, .014, .012, .96)); txt("Τι άκουσε στη γραμμή", Vector2(60, 84), 60, CREAM); btn("map", Rect2(size.x - 290, 26, 230, 84), "Πίσω", 44, CREAM, INK)
	var ks: Array = m.g.tape.keys(); ks.reverse(); var many := maxi(1, ceili(ks.size() / float(PER))); tape_page = clampi(tape_page, 0, many - 1)
	if ks.is_empty(): txt("Τίποτα ακόμα. Ό,τι πεις σε τηλέφωνο γράφεται εδώ.", Vector2(60, 200), 40, Color(CREAM, .8))
	for i in range(tape_page * PER, mini(ks.size(), tape_page * PER + PER)):
		var e: Dictionary = m.g.tape[ks[i]]; var y := 132.0 + (i - tape_page * PER) * 98.0; var use: Array = e.use.filter(func(u): return u != "murmur") if e.use.size() > 1 else e.use
		draw_rect(Rect2(60, y, size.x - 120, 88), Color(.10, .055, .045, .9)); draw_rect(Rect2(60, y, 8, 88), Color("d9a441") if e.lie else RED)
		_fit("«%s»" % L10n.t(e.s), Vector2(88, y + 40), 38, size.x * .40, CREAM)
		var where := L10n.t(Data.CHAPTERS[e.ck]) + (" · " + L10n.t(BY[e.by]) if BY.has(e.by) else ""); txt(where, Vector2(88, y + 74), 26, Color(CREAM, .6), HORIZONTAL_ALIGNMENT_LEFT, -1, null, false)
		if e.lie: txt("ΨΕΜΑ", Vector2(88 + sofia.get_string_size(where, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 20, y + 74), 26, Color("d9a441"), HORIZONTAL_ALIGNMENT_LEFT, -1, null, false)
		_fit(" ".join(use.map(func(u): return L10n.t(Data.USES[u]))) if not use.is_empty() else L10n.t("Δεν το έχει χρησιμοποιήσει ακόμα."), Vector2(size.x * .47, y + 40), 32, size.x * .53 - 90, Color("e39a86") if not use.is_empty() else Color(CREAM, .5), 2)
	if many > 1: btn("tapes", Rect2(size.x - 330, size.y - 84, 270, 66), L10n.t("Σελίδα %d από %d") % [tape_page + 1, many], 32)
	txt("Έμαθε πολλές αλήθειες. Τώρα σας αντιγράφει καλύτερα." if m.truths() >= Data.GOOD_EAR else "Ό,τι ακούστηκε, το ξέρει. Το πιστεύει ακόμα κι αν ήταν ψέμα.", Vector2(60, size.y - 40), 32, RED if m.truths() >= Data.GOOD_EAR else Color(CREAM, .75))

const BY := {"line": "το είπε η Βέργου", "sarri": "το είπε η γιατρός", "maria": "το είπε η Χρύσα"}

## Κείμενο που μικραίνει ώσπου να χωρέσει, σε μία ή δύο γραμμές.
func _fit(s: String, p: Vector2, px: int, w: float, col: Color, rows := 1) -> void:
	while px > 18 and sofia.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, w, px).y > sofia.get_height(px) * rows + 4: px -= 1
	draw_multiline_string(sofia, p, s, HORIZONTAL_ALIGNMENT_LEFT, w, px, -1, col)

func _file() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .8)); var r := Rect2(size.x / 2 - 520, 26, 1040, size.y - 52); draw_rect(r, Color("cdbf9d")); draw_rect(Rect2(r.position, Vector2(12, r.size.y)), Color("8f2a1c"))
	var body := L10n.t(file_text); var px := int(29 * minf(scale_k, 1.1))
	while px > 20 and mono.get_multiline_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 940: px -= 1      # οι γραμμές σπάνε μόνο εκεί που τις έκοψε όποιος το έγραψε
	while px > 20 and mono.get_multiline_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, 940, px).y > r.size.y - 132: px -= 1     # να μη φτάνει στη σημείωση
	draw_multiline_string(mono, r.position + Vector2(56, 62), body, HORIZONTAL_ALIGNMENT_LEFT, 940, px, -1, INK); txt(file_note, r.position + Vector2(56, r.size.y - 46), 42, Color("7a1f16"), HORIZONTAL_ALIGNMENT_LEFT, -1, hand, false)
	btn("close", Rect2(r.end.x + 20, r.position.y, 220, 110), "Κλείσε", 46, CREAM, INK)

func _pause() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .82)); txt("Παύση", Vector2(size.x / 2, 150), 80, CREAM, HORIZONTAL_ALIGNMENT_CENTER); var x := size.x / 2 - 300
	btn("resume", Rect2(x, 210, 600, 92), "Συνέχεια", 48, CREAM, INK); btn("how", Rect2(x, 324, 600, 84), "Πώς παίζεται", 42); btn("settings", Rect2(x, 430, 600, 84), "Ρυθμίσεις", 42); btn("quit", Rect2(x, 536, 600, 84), "Αρχική οθόνη", 42)

# ---------------------------------------------------------------- μενού
func para(s: String, p: Vector2, w: float, px: int, col := CREAM) -> void: draw_multiline_string(sofia, p, L10n.t(s), HORIZONTAL_ALIGNMENT_LEFT, w, px, -1, col)

func _sheet(title: String) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.02, .014, .012, .95)); txt(title, Vector2(60, 92), 64, CREAM); btn("back", Rect2(size.x - 290, 30, 230, 84), "Πίσω", 44, CREAM, INK)

func _stepper(id: String, r: Rect2, label: String, value: String) -> void:
	txt(label, Vector2(r.position.x, r.get_center().y + 12), 34, CREAM); btn(id + "-", Rect2(r.end.x - 330, r.position.y, 90, r.size.y), "−", 52, Color(.06, .035, .035, .82), CREAM, 4)
	txt(value, Vector2(r.end.x - 165, r.get_center().y + 11), 30, CREAM, HORIZONTAL_ALIGNMENT_CENTER); btn(id + "+", Rect2(r.end.x - 90, r.position.y, 90, r.size.y), "+", 46, Color(.06, .035, .035, .82), CREAM, 4)

## Οι ρυθμίσεις σε τέσσερις καρτέλες.
const TABS := [["sound", "Ήχος"], ["pic", "Εικόνα"], ["play", "Παιχνίδι"], ["prog", "Πρόοδος"]]
const GFX := ["Γρήγορα", "Αυτόματα", "Κορυφαία"]
func _settings() -> void:
	_sheet("Ρυθμίσεις"); var o: Dictionary = m.opt; var f := Color(.1, .06, .05, .9); var tw := (size.x - 120 - 36) / 4.0; var web := OS.has_feature("web")
	for i in 4: var on: bool = TABS[i][0] == tab; btn("tab:" + TABS[i][0], Rect2(60 + i * (tw + 12), 128, tw, 64), TABS[i][1], 36, CREAM if on else f, INK if on else CREAM, 4)
	var w := (size.x - 180) / 2.0; var at := [0]
	var spot := func() -> Rect2: var i: int = at[0]; at[0] += 1; return Rect2(60 + (i / 5) * (w + 60), 222 + (i % 5) * 80, w, 66)
	match tab:
		"sound":
			_stepper("vol", spot.call(), "Συνολική ένταση", str(o.vol)); _stepper("vvol", spot.call(), "Ένταση φωνών", str(o.vvol)); _stepper("fvol", spot.call(), "Ένταση εφέ", str(o.fvol)); _stepper("avol", spot.call(), "Ατμόσφαιρα και μουσική", str(o.avol))
			at[0] = 5; btn("voices", spot.call(), "Φωνές: ανοιχτές" if o.voice else "Φωνές: κλειστές", 34, f, CREAM, 4)
			btn("unvoice", spot.call(), "Σβήσε τη φωνή μου", 34, f, CREAM if m.mic.clip != null else Color(CREAM, .45), 4)
			if not web: btn("vib", spot.call(), "Δόνηση: ναι" if o.vib else "Δόνηση: όχι", 34, f, CREAM, 4)
		"pic":
			_stepper("bright", spot.call(), "Φωτεινότητα", str(o.bright)); _stepper("gfx", spot.call(), "Γραφικά", L10n.t(GFX[o.gfx])); _stepper("size", spot.call(), "Μέγεθος γραμμάτων", L10n.t(["Κανονικό", "Μεγάλο", "Πολύ μεγάλο"][o.size]))
			at[0] = 5; btn("flash", spot.call(), "Φώτα που αναβοσβήνουν: ναι" if o.flash else "Φώτα που αναβοσβήνουν: όχι", 34, f, CREAM, 4)
			if OS.has_feature("pc"): btn("full", spot.call(), "Πλήρης οθόνη: ναι" if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else "Πλήρης οθόνη: όχι", 34, f, CREAM, 4)
		"play":
			btn("lang", spot.call(), "Γλώσσα: Ελληνικά", 34, f, CREAM, 4); _stepper("sens", spot.call(), "Ταχύτητα ματιάς", str(o.sens))
			at[0] = 5; btn("calm", spot.call(), "Απότομα τρομάγματα: λιγότερα" if o.calm else "Απότομα τρομάγματα: ναι", 34, f, CREAM, 4)
			if big_screen: btn("keys", spot.call(), "Πλήκτρα", 34, f, CREAM, 4)
		"prog":
			btn("export", spot.call(), "Αντίγραφο προόδου", 34, f, CREAM, 4); btn("import", spot.call(), "Επαναφορά", 34, f, CREAM, 4); btn("delete", spot.call(), "Διαγραφή προόδου", 34, Color(.3, .06, .04, .9), CREAM, 4)
			at[0] = 5; btn("download" if m.app.update_ready else "update", spot.call(), "Επανεκκίνηση τώρα" if m.app.update_done else "Κατέβασε τη νέα έκδοση" if m.app.update_ready else "Έλεγχος για ενημέρωση", 34, f, CREAM, 4)
			btn("privacy", spot.call(), "Απόρρητο", 34, f, CREAM, 4)
			# όσα δεν είναι συνδεδεμένα (App.FORM_URL, App.STATS) δεν φαίνονται
			if App.FORM_URL != "": btn("feedback", spot.call(), "Στείλε σχόλια", 34, f, CREAM, 4)
			if App.STATS != "": btn("stats", spot.call(), "Ανώνυμη μέτρηση: ναι" if o.stats else "Ανώνυμη μέτρηση: όχι", 34, f, CREAM, 4)
	txt(note if note != "" else m.app.update_msg, Vector2(size.x / 2, 650), 30, Color(1, .75, .45), HORIZONTAL_ALIGNMENT_CENTER)
	txt(L10n.t("Συνθετικές φωνές: Supertonic") + " · " + L10n.t("Έκδοση %s") % App.VERSION + (" · " + Time.get_datetime_string_from_unix_time(App.build(), true).left(16) + " UTC" if App.build() > 0 else ""), Vector2(size.x - 24, size.y - 24), 26, Color(CREAM, .6), HORIZONTAL_ALIGNMENT_RIGHT)

func _keys() -> void:
	_sheet("Πλήκτρα"); var w := (size.x - 180) / 2.0; var i := 0
	for a in Controls.KEYS:
		var r := Rect2(60 + (i / 4) * (w + 60), 170 + (i % 4) * 88, w, 72); var on: bool = ctl.waiting == a; i += 1
		btn("bind:" + a, r, "", 34, CREAM if on else Color(.1, .06, .05, .9), CREAM, 4); var c := INK if on else CREAM
		txt(Controls.NAMES[a], Vector2(r.position.x + 28, r.get_center().y + 12), 36, c, HORIZONTAL_ALIGNMENT_LEFT, -1, null, false); txt("Πάτα ένα πλήκτρο…" if on else ctl.key_name(a), Vector2(r.end.x - 28, r.get_center().y + 12), 36, c, HORIZONTAL_ALIGNMENT_RIGHT, -1, null, false)
	btn("rekeys", Rect2(size.x / 2 - 220, 545, 440, 66), "Πλήκτρα όπως ήταν", 34, Color(.1, .06, .05, .9), CREAM, 4)
	txt(note if note != "" else "Πάτα μια ενέργεια και μετά το πλήκτρο που θέλεις.", Vector2(size.x / 2, 664), 32, Color(1, .75, .45) if note != "" else Color(CREAM, .75), HORIZONTAL_ALIGNMENT_CENTER)

## Πριν από την πρώτη βάρδια: φώτα και τρομάγματα.
func _warning() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.02, .014, .012, .97)); var w := minf(1180, size.x - 120); var x := size.x / 2 - w / 2; var o: Dictionary = m.opt; var f := Color(.1, .06, .05, .9)
	txt("Πριν ξεκινήσεις", Vector2(x, 110), 68, CREAM); para("Το παιχνίδι έχει φώτα που αναβοσβήνουν και απότομα τρομάγματα με δυνατό ήχο. Αν έχεις φωτοευαισθησία ή δεν τα θέλεις, άλλαξέ τα εδώ. Τα βρίσκεις πάντα και στις Ρυθμίσεις.", Vector2(x, 176), w, 36, Color(CREAM, .9))
	btn("flash", Rect2(x, 350, w / 2 - 12, 84), "Φώτα που αναβοσβήνουν: ναι" if o.flash else "Φώτα που αναβοσβήνουν: όχι", 34, f, CREAM, 4); btn("calm", Rect2(x + w / 2 + 12, 350, w / 2 - 12, 84), "Απότομα τρομάγματα: λιγότερα" if o.calm else "Απότομα τρομάγματα: ναι", 34, f, CREAM, 4)
	btn("go", Rect2(x, 470, w, 96), "Ξεκίνα τη βάρδια", 48, CREAM, INK); txt("Φόρα ακουστικά. Παίζεται καλύτερα στο σκοτάδι.", Vector2(size.x / 2, 640), 32, Color(CREAM, .7), HORIZONTAL_ALIGNMENT_CENTER)

func _text_page(title: String, parts: Array) -> void:
	_sheet(title); var y := 170.0; var w := size.x - 120; var px := int(32 * minf(scale_k, 1.15))
	for s in parts: para(s, Vector2(60, y), w, px); y += sofia.get_multiline_string_size(L10n.t(s), HORIZONTAL_ALIGNMENT_LEFT, w, px).y + 18

const HOW := ["Είσαι στο κέντρο, στον όροφο −3. Βρες τους ζωντανούς και φέρε τους έναν έναν στο ασανσέρ.",
	"Αριστερά σέρνεις για να περπατήσεις, δεξιά για να κοιτάξεις. Ό,τι γράφει το κουμπί κάτω δεξιά, το πατάς ή το κρατάς.",
	"Αυτό δεν βλέπει, ακούει. Λίγο τον μοχλό: περπατάς σιγά. Αν είναι κοντά, μην κουνηθείς.",
	"Στον χάρτη πατάς δωμάτιο για να σε οδηγήσει το βέλος, ή τηλέφωνο για να χτυπήσει και να το τραβήξεις εκεί.",
	"Ό,τι πεις στο τηλέφωνο, το μαθαίνει. Μπορείς να μιλήσεις και να κερδίσεις κάτι τώρα, να μην πεις τίποτα, ή να πεις ψέμα. Στον χάρτη βλέπεις τι έχει ακούσει."]
const PRIVACY := ["Το παιχνίδι δεν ζητάει όνομα, email ή λογαριασμό και δεν έχει διαφημίσεις. Η πρόοδός σου μένει σε αυτή τη συσκευή.",
	"Μικρόφωνο: αν δεχτείς, η φράση σου γράφεται μόνο σε αυτή τη συσκευή. Δεν στέλνεται πουθενά. Σβήνεται στη νέα βάρδια, στο τέλος, ή όποτε πατήσεις «Σβήσε τη φωνή μου» στις Ρυθμίσεις."]
## Μπαίνουν στο «Απόρρητο» μόνο αν είναι στ' αλήθεια συνδεδεμένα.
const PRIVACY_OFF := "Δεν μετράμε τίποτα και δεν στέλνουμε τίποτα: ούτε στατιστικά, ούτε αναφορές, ούτε τι έκανες στο παιχνίδι."
const PRIVACY_STATS := 	"Ανώνυμη μέτρηση (GoatCounter): μόνο ότι άνοιξε το παιχνίδι, ξεκίνησε βάρδια ή φάνηκε ένα τέλος. Κλείνει από τις Ρυθμίσεις."
const PRIVACY_FORM := "Σχόλια: στέλνονται μόνο όταν πατήσεις «Αποστολή», και βλέπεις πριν τι περιέχουν."
const PRIVACY_NET := ["Η ενημέρωση ρωτάει και κατεβάζει από το GitHub, μόνο όταν την πατήσεις.", "Η online έκδοση φορτώνει από το GitHub Pages, που βλέπει τη σύνδεσή σου όπως κάθε σελίδα."]

func _how() -> void: _text_page("Πώς παίζεται", HOW)
func _privacy() -> void:
	var p := PRIVACY.duplicate()
	if App.STATS == "" and App.FORM_URL == "": p.append(PRIVACY_OFF)
	if App.STATS != "": p.append(PRIVACY_STATS)
	if App.FORM_URL != "": p.append(PRIVACY_FORM)
	_text_page("Απόρρητο", p + PRIVACY_NET)

func _confirm() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.02, .014, .012, .96)); var x := size.x / 2 - 420
	para({"delete": "Να σβηστεί όλη η πρόοδος; Βάρδια, κεφάλαια και τέλη. Δεν γυρίζει πίσω.", "import": "Να αντικατασταθεί η πρόοδός σου με αυτήν του αντιγράφου;", "new": "Να ξεκινήσεις νέα βάρδια; Η τρέχουσα θα χαθεί. Τα κεφάλαια και τα τέλη μένουν."}[ask], Vector2(x, 260), 840, 44)
	btn("back", Rect2(x, 420, 400, 96), "Όχι", 46, CREAM, INK); btn("yes", Rect2(x + 440, 420, 400, 96), "Ναι, σβήσε" if ask == "delete" else "Ναι", 46, Color(.3, .06, .04, .95))

func _feedback() -> void:
	_sheet("Στείλε σχόλια"); var w := (size.x - 150) * .5
	if box == null:
		box = TextEdit.new(); box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY; box.add_theme_font_override("font", sofia); box.add_theme_font_size_override("font_size", 34); add_child(box)
	box.position = Vector2(60, 140); box.size = Vector2(w, 240); box.placeholder_text = L10n.t("Γράψε εδώ τι σου άρεσε ή τι χάλασε.")
	hot.append([Rect2(box.position, box.size), "type"])
	btn("send", Rect2(60, 400, w, 80), "Αποστολή", 40, CREAM, INK); para(note, Vector2(60, 530), w, 30, Color(1, .75, .45))
	txt("Μαζί με το σχόλιο στέλνονται αυτά:", Vector2(90 + w, 160), 30, CREAM)
	draw_multiline_string(mono, Vector2(90 + w, 200), m.app.details(), HORIZONTAL_ALIGNMENT_LEFT, w, 20, 24, Color(CREAM, .75))

## Ό,τι πατιέται στα μενού. true αν το ανέλαβε.
func menu(a: PackedStringArray) -> bool:
	var o: Dictionary = m.opt
	match a[0]:
		"how", "settings": back_to = screen; screen = a[0]; note = ""; m.app.update_msg = ""
		"privacy", "feedback", "keys": screen = a[0]; note = ""; ctl.waiting = ""
		"tab": tab = a[1]; note = ""; m.app.update_msg = ""
		"bind": ctl.waiting = a[1] if ctl.waiting != a[1] else ""; note = ""
		"rekeys": ctl.waiting = ""; ctl.reset(); note = ""
		"flash": o.flash = not o.flash
		"go": o.warned = true; m._write_opt(); m.new_shift(chapter); return true
		"full": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		"vvol-", "vvol+", "fvol-", "fvol+", "avol-", "avol+": var q := a[0].left(4); o[q] = clampi(o[q] + (1 if a[0].ends_with("+") else -1), 0, 10)
		"back":
			if screen == "chapters": return false
			screen = "settings" if screen in ["privacy", "feedback", "keys"] or screen == "confirm" and ask != "new" else back_to; note = ""; ctl.waiting = ""
		"lang": o.lang = "en" if o.lang == "el" else "el"; m.app.update_msg = ""; note = ""
		"vol-", "vol+": o.vol = clampi(o.vol + (1 if a[0] == "vol+" else -1), 0, 10)
		"sens-", "sens+": o.sens = clampi(o.sens + (1 if a[0] == "sens+" else -1), 1, 7)
		"size-", "size+": o.size = clampi(o.size + (1 if a[0] == "size+" else -1), 0, 2)
		"bright-", "bright+": o.bright = clampi(o.bright + (1 if a[0] == "bright+" else -1), 1, 5)
		"gfx-", "gfx+": o.gfx = clampi(o.gfx + (1 if a[0] == "gfx+" else -1), 0, 2)
		"voices": o.voice = not o.voice
		"vib": o.vib = not o.vib; m.buzz(60)
		"stats": o.stats = not o.stats
		"unvoice": note = "Η φωνή σου σβήστηκε από τη συσκευή." if m.mic.clip != null else "Δεν υπάρχει ηχογράφηση της φωνής σου."; m.mic.forget()
		"calm": o.calm = not o.calm
		"update": note = ""; m.app.check_update()
		"download": m.app.download()
		"export": note = m.app.copy_out(m.app.export_code(), "Ο κωδικός αντιγράφηκε. Φύλαξέ τον κάπου.")
		"import":
			pending = m.app.read_code(m.app.paste_in())
			if pending.is_empty(): note = "Αντίγραψε πρώτα τον κωδικό και μετά πάτα «Επαναφορά»."
			else: ask = "import"; screen = "confirm"
		"delete": ask = "delete"; screen = "confirm"
		"yes":
			if ask == "new": m.new_shift(chapter); return true
			if ask == "delete": m.wipe(); note = "Η πρόοδος σβήστηκε."
			else: m.restore(pending); note = "Η πρόοδος επανήλθε."
			screen = "settings"
		"type": if box: box.grab_focus(); DisplayServer.virtual_keyboard_show(box.text)
		"send":
			if box and box.text.strip_edges() != "" and note != "Στέλνεται…":
				note = "Στέλνεται…"; m.app.send_feedback(box.text, func(msg: String): note = msg)
			elif box and box.text.strip_edges() == "": note = "Γράψε πρώτα ένα σχόλιο."
		_: return false
	m.sfx.play("tap")
	if a[0] in ["lang", "vol-", "vol+", "sens-", "sens+", "size-", "size+", "voices", "vib", "stats", "calm", "bright-", "bright+", "gfx-", "gfx+", "flash", "vvol-", "vvol+", "fvol-", "fvol+", "avol-", "avol+"]: m.apply_opt(); m._write_opt()
	return true

## «Όσα του έμαθες»: η αλυσίδα. Τι ειπώθηκε, πού, και τι έκανε με αυτό.
func _learned(P: Dictionary) -> void:
	var n: int = P.learned.size(); var step := 92.0; var y := 150.0; var a := size.x * .06; var b := size.x * .47; var w := size.x * .94 - b
	txt("Όσα του έμαθες", Vector2(size.x / 2, 78), 56, Color(RED, clampf(page_t * 1.2, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER)
	for i in n:
		var q: Dictionary = P.learned[i]; var k := clampf(page_t - .6 - i * .8, 0, 1); var yy := y + i * step; var hit := k > 0 and k < .16
		if k <= 0: continue
		_fit("«%s»" % q.s, Vector2(a + (randf_range(-7, 7) if hit else 0.0), yy + 6), 38, b - a - 70, Color(CREAM, k)); var where: String = q.at + (" · " + L10n.t(BY[q.by]) if BY.has(q.by) else "")
		txt(where, Vector2(a, yy + 40), 26, Color(CREAM, k * .55)); if q.lie: txt("ΨΕΜΑ", Vector2(a + sofia.get_string_size(where, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 20, yy + 40), 26, Color("d9a441", k))
		var k2 := clampf(page_t - 1.0 - i * .8, 0, 1); draw_line(Vector2(b - 54, yy + 8), Vector2(lerpf(b - 54, b - 18, k2), yy + 8), Color(RED, k2), 3.0, true); if k2 > .9: draw_colored_polygon(PackedVector2Array([Vector2(b - 20, yy), Vector2(b - 6, yy + 8), Vector2(b - 20, yy + 16)]), RED)
		_fit(q.did, Vector2(b + 6, yy + 6), 33, w, Color(Color("e0a595"), k2), 2)
	if P.kept != "": _fit(P.kept, Vector2(a, y + n * step + 18), 30, size.x * .72, Color(Color("8fa58c"), clampf(page_t - 1.0 - n * .8, 0, 1)), 3)
	if page_t > 1.2 + n * .8: btn("page", Rect2(size.x - 330, size.y - 100, 280, 80), "Συνέχεια", 42, CREAM, INK)

func _end() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	if page >= pages.size(): return
	var P: Dictionary = pages[page]; var y := size.y * .47
	if P.has("learned"): _learned(P); return
	var lines: Array = P.text; y -= (lines.size() - 1) * 33
	for i in lines.size(): txt(lines[i], Vector2(size.x / 2, y + i * 68), P.get("px", 48), Color(P.get("col", CREAM), clampf(page_t * 1.1 - i * .8, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER)
	if page_t > 1.0 + lines.size() * .8:
		btn("page", Rect2(size.x - 330, size.y - 116, 280, 84), "Αρχική" if page == pages.size() - 1 else "Συνέχεια", 42, CREAM, INK)
