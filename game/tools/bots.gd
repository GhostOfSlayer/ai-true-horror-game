extends SceneTree
## Αυτόματος παίκτης από την αρχή ως το τέλος, χωρίς οθόνη.
## godot --headless --path . -s tools/bots.gd -- τέλος(good|bad|alone) στυλ(careful|reckless|learner) λάθος(0|1) [all|none|lies] [read] [κεφάλαιο] [knows=apple] [lied=sign] [sign=apple|steps|phrase] [real=D|A]
## all: τα λέει όλα στη γραμμή, none: δεν λέει τίποτα, lies: λέει μόνο ψέματα. Αλλιώς στην τύχη.
const DT := 1.0 / 30
var g: Node
var end_want := "good"
var careful := true
var wrong := false
var learner := false
var read := false
var tongue := ""         # all, none, lies
var log_t := 0.0
var stuck := 0.0
var last := Vector3.ZERO
var side := 0.0
var wait_c := 0.0
var ck := ""
var obj_s := ""
var obj_n := 0.0
var total := 0.0
var tap := 0
var vlog := []           # τι έγινε στη σκηνή της Βέργου
func _init() -> void: run()

func press_use(u: Dictionary) -> void:
	if u.hold <= 0: g.hud.holding = true
	else: g.hud.holding = true
	g.hud.set_meta("h", true)

func walk(p: Vector3, near := .9) -> bool:
	var v: Vector3 = p - g.pos; v.y = 0
	if v.length() < near: g.hud.move = Vector2.ZERO; return true
	var path: PackedVector2Array = g.plan.path(g.plan.cell(g.pos), g.plan.cell(p)); var to := p
	if path.size() > 1:
		to = Vector3(path[1].x * Plan.C, 0, path[1].y * Plan.C)
		if path.size() == 2 and g.plan.sees(g.pos, p): to = p
		var e: String = g.plan.edge(g.plan.cell(g.pos), g.plan.cell(to))
		if Plan.DOORS.has(e) and g.plan.cell(p) != g.plan.cell(g.pos):       # ευθυγράμμιση με την πόρτα
			var s: Vector3 = g.world._side(e)[0]; if (s - g.pos).length() > .5 or true:
				var ax := Vector3(1, 0, 0) if absf((Plan.pos(Plan.DOORS[e][0]) - Plan.pos(Plan.DOORS[e][1])).z) > .1 else Vector3(0, 0, 1)
				var off: float = (g.pos - s).dot(ax); if absf(off) > .2: to = g.pos - ax * off * 4.0
	var d: Vector3 = to - g.pos; d.y = 0; g.yaw = atan2(-d.x, -d.z) + side; g.pitch = 0
	g.hud.move = Vector2(0, -1.0 if not careful or not g.noise_matters or g.sub.mode in ["off", "script", "final", "stand", "ring"] or g.plan.dist(g.sub.position, g.pos) > 15 else -.5)
	stuck += DT; if stuck > .8:
		if (g.pos - last).length() < .25: side = [0.9, -0.9, 1.6, -1.6, 2.6][randi() % 5]
		else: side = 0.0
		last = g.pos; stuck = 0.0
	return false

func lure() -> String: return "A" if g.g.real == "D" else "D"
## Ποια απάντηση δίνει στη γραμμή, ανάλογα με το στόμα του. Στο route και στο exit ο δρόμος του είναι η μέση.
func speak(k: String, kinds: Array) -> int:
	var want := {"all": "true", "none": "", "lies": "lie"}.get(tongue, "") as String
	if k == "way": want = {"all": g.g.get("claim", "east"), "lies": "mid" if g.g.get("claim", "") == "east" else "east"}.get(tongue, "east") if tongue != "" else ["east", "mid"].pick_random()
	elif want != "":
		match k:
			"route": want = "mid" if want == "true" else "west"
			"coming": want = g.g.real if want == "true" else lure()
			"exit": want = "east"
	if want == "" and k == "apple": return kinds.find("")
	return maxi(0, kinds.find(want))

func think() -> void:
	var h: Variant = g.hud; g.hud.move = Vector2.ZERO
	if learner and (h.hint.begins_with("Σταμάτα") or g.sub.mode == "listen" and (g.sub.position - g.pos).length() < 2.5): h.holding = false; return      # τρέχει, αλλά υπακούει στην προειδοποίηση
	if h.holding and tap > 0: tap -= 1; if tap == 0: h.holding = false
	if h.screen == "file": g._pressed("close"); return
	if h.screen == "map": g._pressed("close"); return
	if not h.choices.is_empty():
		wait_c += DT; if wait_c < (2.5 if read else .3): return
		wait_c = 0
		if not g.story.kinds.is_empty() and (tongue != "" or g.story.asking == "way"): g._pressed("choice:%d" % speak(g.story.asking, g.story.kinds)); return
		var n: int = h.choices.size(); var i := randi() % n; var safe := ["Όχι από το τηλέφωνο.", "Όχι στο τηλέφωνο.", "Πεινάω.", "Ένα μήλο.", "Η Χρύσα πίνει τον καφέ της σκέτο.", "Ο Μάνος μετράει τα βήματά του.", "Δώδεκα. Δεκατρία."]
		if not wrong: for q in safe: if q in h.choices: i = h.choices.find(q); break
		if wrong and n >= 2: i = h.choices.find(Data.P[g.g.p]) if Data.P[g.g.p] in h.choices else i
		g._pressed("choice:%d" % maxi(0, i)); return
	if h.line != "" and not read: g._pressed("skip")
	if h.looked < 1: h.looked += DT
	for u in g.uses:
		if u.done: continue
		if u.pos == null: h.holding = true; tap = 2 if u.hold <= 0 else 0; return
	if g.frozen: return
	var near_m: bool = g.sub.mode != "off" and g.sub.body.visible and (g.sub.position - g.pos).length() < (5.0 if g.sub.mode in ["hunt", "listen"] else 3.0) and g.plan.sees(g.sub.position, g.pos)
	if careful and near_m and g.sub.mode in ["hunt", "listen", "roam"]: h.holding = false; return
	if h.hint.begins_with("Μην κουνηθείς") or h.hint.begins_with("Σίγασέ"): return
	if h.objective.begins_with("Άνοιξε τον χάρτη και βρες"): g.marked = "W"
	if h.objective.begins_with("Άνοιξε τον χάρτη και χτύπα") and g.ring_cd <= 0: g._pressed("ph:3"); return
	if h.objective.begins_with("Βρες πού σου έδεσε"): g.marked = "I"
	if h.objective.begins_with("Ποια είναι η αληθινή"): g.marked = lure() if wrong and not g.has_meta("trapped") else g.g.real
	# χρήση που φτάνω
	var goal: Variant = g.goal if g.goal != null else (Plan.pos(Plan.DOORS[g.marked][0]) if g.marked != "" else null)
	if g.story.chapter == "choose":
		var cand: Variant = null
		for p in g.people:
			if p.kind == "maria" and ((end_want == "good" and not p.copy) or (end_want == "bad" and p.copy)): cand = p.position
		for u in g.uses: if u.label.ends_with("ΜΑΖΙ ΜΟΥ") and cand != null: goal = cand
		if end_want == "alone": for u in g.uses: if u.label.begins_with("ΑΝΕΒΑ"): goal = u.pos
	if wrong and g.plan.room(g.pos) == lure() and not g.has_meta("trapped"):
		for u in g.uses: if u.label.begins_with("ΑΚΟΥ"): goal = u.pos
		if goal == null or g.marked != "" and goal == Plan.pos(Plan.DOORS[lure()][0]): var sp: Vector2 = Story.SPOT[lure()]; goal = Vector3(sp.x, 0, sp.y + .45) * Plan.C if absf(g.pos.x / Plan.C - sp.x) < .15 or lure() == "D" else Vector3(sp.x, 0, 8.05) * Plan.C
	var best: Variant = null
	for u in g.uses:
		if u.done or u.pos == null or u.label.begins_with("ΔΙΑΒ"): continue
		if goal != null and (u.pos - g.pos).length() < u.r - .15 and ((u.pos - goal).length() < (.3 if g.story.chapter == "choose" else 1.6) or u.has("door") and _door_on_path(u, goal)): best = u; break
		if goal == null and (best == null or (u.pos - g.pos).length() < (best.pos - g.pos).length()): best = u
	if best != null and (best.pos - g.pos).length() < best.r - .1 and g.plan.sees(g.pos, best.pos.lerp(g.pos, .3)):
		var v: Vector3 = best.pos - g.pos; g.yaw = atan2(-v.x, -v.z); g.pitch = atan2(best.y - 1.6, maxf(v.length(), .3))
		h.holding = true; tap = 2 if best.hold <= 0 else 0
		if best.label.begins_with("ΑΚΟΥ"): g.set_meta("trapped", true)
		return
	h.holding = false
	if goal == null and best != null: goal = best.pos
	if goal == null and h.objective.begins_with("Φέρε τη Σαρρή"): goal = Plan.pos(Vector2i(9, 12 if g.pos.z < 11.5 * Plan.C else 14))     # μετά το τηλεφώνημα δεν υπάρχει βέλος
	if goal == null:
		if h.objective.begins_with("Ψάξε"): goal = Plan.pos(Vector2i(1, 2))
		else: return
	if wrong and g.plan.room(g.pos) == lure() and not g.has_meta("trapped") and g.plan.room(goal) == lure():
		var d: Vector3 = goal - g.pos; g.yaw = atan2(-d.x, -d.z); h.move = Vector2(0, -.5); return
	walk(goal, .5 if g.story.chapter == "choose" else .75)

func _door_on_path(u: Dictionary, goal: Vector3) -> bool:
	var p: PackedVector2Array = g.plan.path(g.plan.cell(g.pos), g.plan.cell(goal))
	for i in p.size() - 1:
		var e: String = g.plan.edge(Vector2i(p[i]), Vector2i(p[i + 1]))
		if Plan.DOORS.has(e) and (g.world._side(e)[0] - u.pos).length() < .3: return true
	return false

func run() -> void:
	var a := OS.get_cmdline_user_args(); end_want = a[0]; careful = a[1] == "careful"; learner = a[1] == "learner"; wrong = a[2] == "1"; read = "read" in a
	for q in ["all", "none", "lies"]: if q in a: tongue = q
	if "film" in a: root.size = Vector2i(1600, 720)
	g = load("res://main.tscn").instantiate(); root.add_child(g); await process_frame; g.auto = false; seed(hash(a))
	var st := "start"
	for c in Story.ORDER: if c in a: st = c
	var gap := {}; var heard := {}; var seen := {}; g.sub.heard.connect(func(): heard[ck] = heard.get(ck, 0) + 1)
	g.g = g.fresh()
	for q in a:       # π.χ. knows=apple sign=apple real=D, για να δοκιμάσεις ένα κεφάλαιο με ό,τι έχει ήδη ακουστεί
		for w in ["knows=", "lied="]: if q.begins_with(w): g.g.tape[q.get_slice("=", 1)] = {"s": "Ένα μήλο.", "lie": w == "lied=", "by": "me", "ck": "start", "use": []}
		if q.begins_with("sign=") or q.begins_with("real="): g.g[q.get_slice("=", 0)] = q.get_slice("=", 1)
	if st != "start": g.basics(Story.ORDER.find(st))
	g.begin(st); var ct := 0.0; var deaths := 0
	while g.state in ["play", "caught"] and total < 2600:
		if g.state == "play": think()
		if g.state == "play" and g.story and g.story.chapter != ck: print("%7.1f  %s" % [total, g.story.chapter]); ck = g.story.chapter
		if g.hud.objective != obj_s: obj_s = g.hud.objective; obj_n = 0
		obj_n += DT
		if obj_n > 240: print("ΚΟΛΛΗΣΕ ", ck, " | ", obj_s, " pos=", g.pos / Plan.C, " goal=", g.goal, " marked=", g.marked, " line=", g.hud.line, " uses=", g.uses.map(func(u): return u.label), " sub=", g.sub.mode, g.sub.position / Plan.C, " frozen=", g.frozen); break
		if g.g.deaths != deaths: deaths = g.g.deaths; print("%7.1f  πιάστηκε στο %s από %s, βοήθεια %d" % [total, ck, g.caught_by, g.help()])
		if g.state == "play" and g.sub.mode != "off" and g.sub.body.visible and (g.sub.position - g.pos).length() < 14 and g.plan.sees(g.sub.position, g.pos): seen[ck] = snappedf(seen.get(ck, 0.0) + DT, .01)
		if ck == "run" and "human" in a: g.hud.move *= .86
		if g.sub.mode != "off": gap[ck] = snappedf(minf(gap.get(ck, 99.0), (g.sub.position - g.pos).length()), .1)
		g.step(DT); total += DT; ct += DT
		for q in g.app.moves:
			if (q.contains(" lure ") or q.contains(" hold ")) and not q in vlog: vlog.append(q)
		if "film" in a and int(total * 30) % 60 == 0:
			await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("/tmp/w/film/%04d.jpg" % int(total), .8)
		elif int(total * 30) % 400 == 0: await process_frame
	print("  σκηνή Βέργου: ", vlog); print("  real=", g.g.real, " first=", g.g.first, "")
	for k in g.g.tape: print("    %-7s %s %s" % [k, "ΨΕΜΑ" if g.g.tape[k].lie else "     ", g.g.tape[k].use])
	print("%7.1f  ΤΕΛΟΣ state=%s deaths=%d %s" % [total, g.state, g.g.deaths, g.hud.pages[-1].text if not g.hud.pages.is_empty() else ""]); print("  άκουσε ", heard, "  φάνηκε(δ) ", seen, "  κοντά(μ) ", gap); quit()
