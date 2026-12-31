class_name Controls
extends Node
## Πλήκτρα που αλλάζουν και χειριστήριο. Η οθόνη (hud.gd) κρατά την αφή και το ποντίκι.
## Στα μενού το χειριστήριο πάει από κουμπί σε κουμπί πάνω στο hud.hot, άρα κάθε νέο κουμπί δουλεύει μόνο του.
const KEYS := {"fwd": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D, "run": KEY_SHIFT, "use": KEY_E, "map": KEY_M, "skip": KEY_SPACE}
const NAMES := {"fwd": "Μπροστά", "back": "Πίσω", "left": "Αριστερά", "right": "Δεξιά", "run": "Τρέξιμο", "use": "Χρήση", "map": "Χάρτης", "skip": "Προσπέρασμα λόγων"}
## Δεν δίνονται σε άλλη δουλειά.
const TAKEN := [KEY_ESCAPE, KEY_P, KEY_TAB, KEY_F11, KEY_1, KEY_2, KEY_3, KEY_4, KEY_ENTER, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]
const DEAD := .18
var m: Node
var hud: Node
var waiting := ""             # ποια ενέργεια περιμένει νέο πλήκτρο
var pad := -1                 # ποιο χειριστήριο παίζει
var sel := ""                 # το κουμπί που δείχνει το χειριστήριο
var again := 0.0              # επανάληψη όσο κρατάς τον μοχλό σε μενού
var walking := false

func _ready() -> void: Input.joy_connection_changed.connect(_plugged)

func key(a: String) -> int: var k: int = int(m.opt.keys.get(a, 0)); return k if k > 0 else KEYS[a]
func key_name(a: String) -> String: return OS.get_keycode_string(key(a) as Key)
## Τα ονόματα μέσα στις οδηγίες: {go}, {run}, {use}, {map}, {skip}.
func names() -> Dictionary:
	var go := " ".join(["fwd", "left", "back", "right"].map(func(a): return key_name(a)))
	return {"go": go, "run": key_name("run"), "use": key_name("use"), "map": key_name("map"), "skip": key_name("skip")}

## Νέο πλήκτρο. Αν το έχει άλλη ενέργεια, αλλάζουν θέση. Επιστρέφει μήνυμα.
func bind(k: int) -> String:
	var a := waiting; waiting = ""
	if k == KEY_ESCAPE: return ""
	if k in TAKEN: return "Αυτό το πλήκτρο έχει άλλη δουλειά."
	for b in KEYS: if b != a and key(b) == k: m.opt.keys[b] = key(a)
	m.opt.keys[a] = k; L10n.keys = names(); m._write_opt(); return ""

func reset() -> void: m.opt.keys = {}; L10n.keys = names(); m._write_opt()

## Ό,τι ήρθε από αρχείο ή αντίγραφο προόδου: μόνο γνωστές ενέργειες, χωρίς διπλά.
static func clean(d: Dictionary) -> Dictionary:
	var o := {}; var used := []
	for a in KEYS:
		var k: int = int(d[a]) if d.get(a) is int or d.get(a) is float else KEYS[a]
		if k <= 0 or k in TAKEN or k in used: return {}
		used.append(k); o[a] = k
	return {} if o == KEYS else o

# ---------------------------------------------------------------- χειριστήριο
func _plugged(id: int, on: bool) -> void:
	if not on and id == pad:
		pad = -1; hud.use_pad(false)
		if m.state == "play" and hud.screen in ["play", "map", "tape"]: m._pressed("pause")

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton: pad = e.device; hud.use_pad(true); _button(e.button_index, e.pressed)
	elif e is InputEventJoypadMotion and absf(e.axis_value) > .5: pad = e.device; hud.use_pad(true)

func roaming() -> bool: return hud.screen == "play" and hud.choices.is_empty()

func _button(b: int, down: bool) -> void:
	if not down:
		if b == JOY_BUTTON_A and hud.use_id == -4: hud.use_id = -1; hud.holding = false
		return
	match b:
		JOY_BUTTON_A:
			if m.state == "caught": hud.pressed.emit("again")
			elif roaming():
				if hud.use_label != "": hud.use_id = -4; hud.holding = true; hud.pressed.emit("use")
				elif hud.line != "": hud.pressed.emit("skip")
			elif sel != "": hud.pressed.emit(sel)
		JOY_BUTTON_X: if roaming() and hud.line != "": hud.pressed.emit("skip")
		JOY_BUTTON_Y:
			if hud.screen in ["map", "tape"]: hud.pressed.emit("close")
			elif roaming() and m.state == "play" and hud.show_map: hud.pressed.emit("map")
		JOY_BUTTON_B: if hud.screen != "title" and hud.screen != "play": m._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		JOY_BUTTON_START: if hud.screen in ["play", "pause", "map", "tape"]: m._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		JOY_BUTTON_DPAD_UP: _go(Vector2.UP)
		JOY_BUTTON_DPAD_DOWN: _go(Vector2.DOWN)
		JOY_BUTTON_DPAD_LEFT: _go(Vector2.LEFT)
		JOY_BUTTON_DPAD_RIGHT: _go(Vector2.RIGHT)

func _stick(x: int, y: int) -> Vector2:
	var v := Vector2(Input.get_joy_axis(pad, x), Input.get_joy_axis(pad, y)); var l := v.length()
	return Vector2.ZERO if l < DEAD else v / l * minf(1.0, (l - DEAD) / (.96 - DEAD))

func _process(d: float) -> void:
	if not hud.pad or pad < 0: return
	var l := _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	if roaming():
		if l != Vector2.ZERO: hud.move = l; walking = true
		elif walking: hud.move = Vector2.ZERO; walking = false
		var r := _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
		if r != Vector2.ZERO: var v: Vector2 = r * r.length() * hud.size.x * d * Vector2(.72, .5); hud.look += v; hud.looked += v.length() / 700.0
		return
	if walking: hud.move = Vector2.ZERO; walking = false
	again = maxf(0.0, again - d)
	if l.length() < .5: again = 0.0
	elif again <= 0: again = .24; _go(Vector2(signf(l.x), 0) if absf(l.x) > absf(l.y) else Vector2(0, signf(l.y)))

## Ποια κουμπιά πιάνει το χειριστήριο τώρα.
func spots() -> Array:
	return hud.hot.filter(func(h): return h[1].begins_with("choice:") if hud.screen == "play" else h[1] not in ["again", "type"])

func rect(id: String) -> Rect2:
	for h in spots(): if h[1] == id: return h[0]
	return Rect2()

func _go(dir: Vector2) -> void:
	var a := rect(sel); if sel == "" or not a.has_area(): return
	var c := a.get_center(); var best := ""; var bs := 1e9
	for h in spots():
		if h[1] == sel: continue
		var to: Vector2 = h[0].get_center() - c; var along := to.dot(dir)
		if along < 8.0: continue
		var side := maxf(0.0, absf(to.dot(dir.orthogonal())) - (h[0].size.x if dir.x == 0 else h[0].size.y) * .5); var s := along + side * 2.5
		if s < bs: bs = s; best = h[1]
	if best != "": sel = best; m.sfx.play("tick", 1.6)

## Μετά από κάθε καρέ της οθόνης: αν το κουμπί που έδειχνε χάθηκε, πάει στο κύριο της νέας.
func settle() -> void:
	if not hud.pad or roaming(): return
	var on := spots(); var ids: Array = on.map(func(h): return h[1])
	if not sel in ids:
		sel = ""
		for want in ["continue", "new", "resume", "go", "choice:0", "page", "tab:" + hud.tab, "close", "back"]: if want in ids: sel = want; break
		if sel == "" and not ids.is_empty(): sel = ids[0]
	var r := rect(sel)
	if r.has_area(): r = r.grow(-2); hud.draw_rect(r, Color(Hud.RED, .75 + .25 * sin(hud.t * 6)), false, 6.0)
