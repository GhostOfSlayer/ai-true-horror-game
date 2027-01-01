class_name Story
extends Node
## Η νύχτα, κεφάλαιο κεφάλαιο. Κάθε κεφάλαιο είναι σημείο επιστροφής. Σβήνοντας τον κόμβο σταματούν όλα.
signal tick
const ORDER := ["start", "sarri", "key", "ward", "escort", "lines", "dorms", "dark", "run", "choose"]
const C := Plan.C
var m: Node
var now := 0.0
var dt := 0.0
var picked := -1
var skipped := false
var said := 0.0
var hint_t := 0.0
var friend: Person              # ποιος σε ακολουθεί
var target_text := ""
var chapter := ""
const HEAT := {"escort": .2, "lines": .55, "dorms": .7, "dark": .85}      # πόσο σε ψάχνει
const EASED := ["key", "ward", "escort", "lines", "dorms", "dark", "run"]
const BRIEF := {"lines": "Θυμήσου: η γιατρός έδωσε στη Βέργου ένα μήλο.", "choose": "Θυμήσου: η λέξη σας είναι «{w}», ο καφές της σκέτος. Τα πρώτα της λόγια: «Αλλιώς σε φανταζόμουν»."}
var kinds: Array = []           # είδος κάθε απάντησης που φαίνεται τώρα στη γραμμή (Data.ASK)
var asking := ""                # ποιο από τα 12 ρωτάει η γραμμή τώρα
var line_fake := false          # στη γραμμή είναι το αντίγραφο, όχι ο άνθρωπος
var fresh_ck := false           # ξεκινάς εδώ μετά από πιάσιμο ή «Συνέχεια»

func step(d: float) -> void:
	now += d; dt = d; said = maxf(0, said - d)
	if hint_t > 0: hint_t -= d; if hint_t <= 0: m.hud.hint = ""
	tick.emit()

func start(ck: String) -> void:
	var i := ORDER.find(ck); fresh_ck = true
	while i < ORDER.size():
		if App.part() > 0 and i >= App.part(): await _part(); return
		chapter = ORDER[i]; m.app.note("chapter " + chapter); m.world.mood.chapter(chapter, fresh_ck)
		if not fresh_ck: m.g.stuck = 0; m.sub.help = 0
		m.save(chapter); m.sub.heat = HEAT.get(chapter, 0.0); if m.g.get("direct", false) and BRIEF.has(chapter): hint(Data.fill(BRIEF[chapter], m.g), 7.0)
		if m.help() > 0 and chapter in EASED: hint("Τώρα ακούει λιγότερο. Περπάτα σιγά." if chapter != "run" else "Τώρα τρέχει πιο αργά. Μη σταματάς.", 7.0)
		m.g.erase("direct"); if chapter != "start": _files()
		await call("ch_" + chapter); fresh_ck = false; i += 1

# ---------------------------------------------------------------- εργαλεία
func wait(s: float) -> void:
	var e := now + s
	while now < e: await tick
func until(f: Callable, most := 1e9) -> void:
	var e := now + most
	while not f.call() and now < e: await tick
func done(u: Dictionary) -> void:
	while not u.done: await tick
func P(x: float, y: float) -> Vector3: return Vector3(x * C, 0, y * C)
func at(r: String) -> bool: return m.plan.room(m.pos) == r
func far(p: Vector3) -> float: return Vector2(m.pos.x - p.x, m.pos.z - p.z).length()
func obj(s: String, goal: Variant = null) -> void:
	if s != m.hud.objective: m.hud.objective = s; m.hud.objective_t = 0.0; m.sfx.play("tick", 3.0)
	m.goal = goal; m.marked = ""
func hint(s: String, secs := 1e9) -> void: m.hud.hint = s; hint_t = secs if secs < 1e8 else 0.0
func clear_hint(secs: float) -> void: hint_t = secs
func skip() -> void: skipped = true
func pick(i: int) -> void: if i < m.hud.choices.size(): picked = i
func stand(x: float, y: float, yaw: float) -> void: m.pos = P(x, y); m.yaw = yaw; m.pitch = 0.0; m.trail.clear()

func talk(id: String, from: Variant = null, name_as := "") -> void:
	var L: Array = Data.L[id]; var s := Data.fill(L[1], m.g); m.hud.speaker = name_as if name_as != "" else Data.WHO[L[0]]; m.hud.line = s; m.hud.line_t = 0; skipped = false
	var p: Variant = null
	if from is Person: p = from.mask_pos(); from.talking = true
	elif from is Vector3: p = from
	var copy: bool = id in Data.FAKE or from is Person and from.copy or line_fake
	var len: float = m.sfx.say(L[0] + ("~%d" % ear() if copy else ""), s, m.opt.voice, p); var e := now + len + .55 + s.length() * .006; var b := now
	while now < e and not (skipped and now - b > .3): await tick
	if from is Person and is_instance_valid(from): from.talking = false
	if skipped: m.sfx.hush()
	m.hud.line = ""; m.hud.speaker = ""

## Πόσο καλά αντιγράφει: 2 φανερά λάθη, 1 μόνο όσα ακούς αν προσέξεις. Όσο περισσότερες αλήθειες ειπώθηκαν σε γραμμή, τόσο καλύτερα.
func ear() -> int: return 1 if m.truths() >= Data.GOOD_EAR else 2

func choose(opts: Array, secs := 0.0) -> int:
	picked = -1; m.hud.choices = opts; var b := now
	while picked < 0:
		await tick
		if secs > 0:
			m.hud.choice_left = 1.0 - (now - b) / secs
			if now - b > secs: break
	m.hud.choices = []; m.hud.choice_left = -1; m.sfx.play("tap"); return picked

## Λες κάτι: φαίνεται, και το ακούει.
func me(s: String, on_phone := false) -> void:
	if on_phone and not s in m.g.said: m.g.said.append(s)
	m.hud.speaker = "ΕΣΥ"; m.hud.line = s; m.hud.line_t = 9; m.sub.hear(m.pos, 7.0); await wait(1.3); m.hud.line = ""; m.hud.speaker = ""

func answer(label := "ΣΗΚΩΣΕ ΤΟ") -> void:
	var u: Dictionary = m.use(null, label); var n := 0.0
	while not u.done:
		n -= dt
		if n <= 0: n = 1.9; m.sfx.play("buzz", .9); m.buzz(300)
		await tick
	m.sfx.play("pick")

## Το τέρας ψιθυρίζει κάτι που ακούστηκε στο τηλέφωνο: τη φράση σου ή ό,τι άλλο του έμαθες, αλήθεια ή ψέμα.
func murmur(p: Vector3, secret := "") -> void:
	var pool: Array = m.g.tape.keys().filter(func(k): return k != "voice"); var got: String = secret if secret in pool else pool.pick_random() if secret == "" and randf() < .7 else "phrase"
	var s: String = m.g.tape[got].s if m.g.tape.has(got) else Data.P[m.g.p]
	did(got, "murmur")
	m.sfx.say(whose(got), L10n.t(s), m.opt.voice, p, .9); m.hud.whisper = "«%s»" % L10n.t(s); m.hud.whisper_t = 3.2

## Με ποιανού φωνή το λέει: όποιου το είπε στη γραμμή. «it» είναι η δική σου.
func whose(k: String) -> String: var by: String = m.g.tape[k].by if m.g.tape.has(k) else "me"; return "it_" + by if by != "me" else "it"

## Τι έκανε με κάτι που άκουσε, με τη σειρά που έγινε. Το δείχνουν η σελίδα του χάρτη και το «Όσα του έμαθες».
func did(k: String, use: String) -> void:
	if m.g.tape.has(k) and not use in m.g.tape[k].use: m.g.tape[k].use.append(use)

## Μετά από μεγάλη κουβέντα: αν σε πιάσει, δεν την ξανακούς.
func mark(k: String, v: Variant) -> void: m.g[k] = v; m.save(chapter)

## Το έμαθε και είναι αλήθεια.
func knows(k: String) -> bool: return m.g.tape.has(k) and not m.g.tape[k].lie
## Του είπες ψέμα γι' αυτό, και το πιστεύει.
func lied(k: String) -> bool: return m.g.tape.has(k) and m.g.tape[k].lie
## Ειπώθηκε σε γραμμή. by: ποιος το είπε.
func tell(k: String, said_: String, lie := false, by := "me") -> void:
	if not m.g.tape.has(k): m.g.tape[k] = {"s": said_, "lie": lie, "by": by, "ck": chapter, "use": m.done_with(k, said_)}; m.hud.tape_new = true
	m.sfx.play("relay", .8, .5); hint("Ακούστηκε στη γραμμή. Το πιστεύει." if lie else "Ακούστηκε στη γραμμή.", 2.6)

## Ερώτηση πάνω σε γραμμή. Επιστρέφει το είδος της απάντησης (Data.ASK). Το save κρατάει μόνο ό,τι ειπώθηκε.
func on_line(k: String, opts: Array = []) -> String:
	var o: Array = (Data.ASK[k] if opts.is_empty() else opts).duplicate(); var last: Array = o.pop_back(); o.shuffle(); o.append(last)
	kinds = o.map(func(q): return q[1]); asking = k; m.hud.on_line = true
	var c := maxi(0, await choose(o.map(func(q): return q[0]))); m.hud.on_line = false; kinds = []; asking = ""; await me(o[c][0], true); return o[c][1]

## Στέκεται στο κατώφλι ενός δωματίου και ακούει. Όποιος κουνηθεί, το φέρνει μέσα. Επιστρέφει true αν έφυγε.
func _at_door(r: String, secs: float) -> void:
	var th: Vector3 = m.world._side(r)[0]; var grace := now + 1.5; var e := now + secs; var loud := 0.0; m.sub.mode = "script"; m.sub.way.clear(); m.sub.bend_to = .5; m.sfx.at("listen", th + Vector3(0, 1.8, 0), 1.6)
	while now < e:
		m.sub._face(m.pos - m.sub.position, dt, 3.0)
		if now > grace and m.vel > .1: loud += dt * (2.0 if m.vel > 1.4 else .6)
		else: loud = maxf(0.0, loud - dt * .3)
		if loud > .45 + .25 * m.help():
			m.sub.heard.emit(); m.sub.rear = 0.0; m.sub.bend_to = 0; m.sub.speed = 3.4; m.sub.mode = "final"
			while true: _after(true, 3.4); await tick
		await tick
	m.sub.bend_to = 0

func gear() -> void: m.has_torch = true; m.hud.show_map = true; m.hud.show_line = true; m.world.torch_item.visible = false
func door(r: String, label := "ΑΝΟΙΞΕ", hold := 0.0) -> Dictionary:
	var s: Array = m.world._side(r); var u: Dictionary = m.use(s[0], label, hold, 1.7); u.door = true; return u
func open(r: String) -> void: m.world.set_door(r, true); m.sfx.at("door", m.world._side(r)[0] + Vector3(0, 1.2, 0), 1.5); m.sub.hear(m.world._side(r)[0], 9.0)
func shut(r: String) -> void: m.world.set_door(r, false); m.sfx.at("slam", m.world._side(r)[0] + Vector3(0, 1.2, 0), 1.6)
func gate(g: String, up: bool) -> void:
	m.world.set_gate(g, up); var a: Array = Plan.GATES[g]; m.sfx.at("lift" if up else "slam", (Plan.pos(a[0]) + Plan.pos(a[1])) / 2 + Vector3(0, 1.5, 0), 1.5)
func lamps(p: Vector3, r: float, dead: float) -> void:
	for L in m.world.lamps: if (L.pos - p).length() < r: L.dead = dead

## Το τέρας απομακρύνεται και χάνεται όταν δεν το βλέπεις.
func dismiss() -> void:
	if m.sub.mode == "off": return
	var best := Vector2i(1, 4); var bd := 0.0
	for c: Vector2i in [Vector2i(1, 4), Vector2i(17, 4), Vector2i(1, 14), Vector2i(17, 14), Vector2i(9, 4)]:
		var q: float = m.plan.dist(Plan.pos(c), m.pos); var road: PackedVector2Array = m.plan.path(m.plan.corridor_of(m.sub.position), c, true)
		if road.has(Vector2(m.plan.corridor_of(m.pos))): q *= .1      # ποτέ από μέσα σου
		if q > bd: bd = q; best = c
	m.sub.bend_to = 0; m.sub.go(Plan.pos(best), 2.4, "script")
	await until(func(): return not m.plan.sees(m.sub.position, m.pos) and (m.sub.position - m.pos).length() > 6 or m.sub.way.is_empty(), 25); m.sub.hide_away()

## Η συνάντηση: κάπου στον δρόμο της επιστροφής έρχεται σίγουρα προς τα πάνω σας, από εκεί που δεν βλέπεις.
func _meet(when: Callable, from: Vector2i, line: String, sp := 1.6) -> void:
	if m.help() > 2: return      # δεν έρχεται πια σίγουρα καταπάνω σου
	var ch := chapter; await until(func(): return chapter != ch or m.plan.room(m.pos) == "." and when.call()); if chapter != ch or line != "" and friend == null: return
	if not m.plan.sees(m.sub.position, m.pos) and not m.plan.sees(Plan.pos(from), m.pos): m.sub.place(Plan.pos(from), "roam")
	var said_it := false; var e := now + 26
	while chapter == ch and now < e and m.sub.mode in ["roam", "hunt"]:
		if m.sub.mode == "roam": m.sub.go(Plan.pos(m.plan.corridor_of(m.pos)), sp, "roam")
		if line != "" and not said_it and m.sub.position.distance_to(m.pos) < 11 and m.hud.line == "": said_it = true; talk(line, friend)
		if m.sub.mode == "hunt" or m.sub.position.distance_to(m.pos) < 1.4: return
		await wait(.4)

func roam_from(x: int, y: int) -> void: m.sub.place(Plan.pos(Vector2i(x, y)), "roam"); m.sub.roam(m.pos); m.sub.deaf = 2.0; m.noise_matters = true

func follow(p: Person) -> void: friend = p; p.follow = true

## Φτάνεις στο ασανσέρ με κάποιον: χέρι στην πλάκα, μπαίνει, ανεβαίνει.
func lift_up(p: Person, before: String, after: String) -> void:
	obj("Φέρε %s στο ασανσέρ." % target_text, P(9, 14))
	await until(func(): return far(P(9, 14)) < 2.6)
	dismiss(); p.follow = false
	# αν έμεινε πίσω από γωνία, έρχεται από τον διάδρομο και όχι ευθεία μέσα από τοίχους
	var spot := P(9, 14.12) + Vector3(-.55, 0, 0); var pts := []
	if not m.plan.sees(p.position, spot):
		var road: PackedVector2Array = m.plan.path(Plan.cell(p.position), Vector2i(9, 14))
		for i in range(1, road.size()): pts.append(Vector3(road[i].x * C, 0, road[i].y * C))
	pts.append(spot); var secs := 5.0 + 2.0 * (pts.size() - 1); p.dest = pts.pop_front(); p.route = pts
	await until(func(): return p.dest == null, secs); p.route = []; await talk(before, p)
	var plate_p := P(9.41, 14.45); obj("Βάλε το χέρι σου στην πλάκα δίπλα στην πόρτα.", plate_p); await done(m.use(plate_p, "ΒΑΛΕ ΤΟ ΧΕΡΙ ΣΟΥ", 1.5, 1.6, 1.3))
	m.world.plate.albedo_color = Color(.2, .8, .3); m.sfx.play("relay", 1.0, .6); m.world.set_door("E", true); m.sfx.at("lift", P(9, 15) + Vector3(0, 1.5, 0), 1.2); obj(""); await wait(1.6)
	p.dest = P(9, 15.05); await until(func(): return p.dest == null, 5); p.face_player = true; await talk(after, p)
	await until(func(): return not at("E") and far(P(9, 15)) > 1.4, 12); if at("E"): m.pos = P(9, 14)
	m.world.set_door("E", false); m.sfx.at("lift", P(9, 15) + Vector3(0, 1.5, 0), 1.4); m.sfx.music("saved"); await wait(2.0); m.world.plate.albedo_color = Color(.5, .12, .05); m.drop(p); friend = null

func on_mark(r: String) -> void:
	if chapter == "start" and m.goal == null and r != "" and r != "W": m.marked = ""; m.map_note = "Εκεί δεν ακούγεται νερό. Δοκίμασε άλλο δωμάτιο."
	elif r != "": m.goal = null

# ---------------------------------------------------------------- 1. Μάνος
func start_gates() -> void:
	for g in ["mid", "west", "east"]: m.world.set_gate(g, g == "west", true)

func _intro() -> void:
	m.hud.dark = 1.0; m.hud.show_stick = false; m.frozen = true; m.hud.big = "Όροφος −3. Η βάρδια σου ξεκίνησε πριν από δέκα λεπτά."; await wait(2.4); m.hud.big = ""
	while m.hud.dark > 0: m.hud.dark = maxf(0, m.hud.dark - dt * .9); await tick

func start_ring(on: Dictionary) -> void:
	while on.v:
		m.sfx.at("buzz", m.world.desk_phone.global_position, 2.2); m.world.desk_light.albedo_color = Color(1, .15, .05); m.world.desk_phone.get_node("hs").rotation.z = PI / 2 + .06; await wait(.5); m.world.desk_phone.get_node("hs").rotation.z = PI / 2; m.world.desk_light.albedo_color = Color(.15, .02, .01); await wait(1.7)


func ch_start() -> void:
	start_gates(); stand(12.25, 12.35, .0); var ringing := {"v": true}
	await _intro(); start_ring(ringing); m.hud.teach = "look"; obj("Το τηλέφωνο χτυπάει."); await until(func(): return m.hud.looked >= .6, 6)
	m.hud.show_stick = true; m.frozen = false; m.hud.moved = 0; m.hud.teach = "move"; var phone: Vector3 = m.world.desk_phone.global_position; phone.y = 0; obj("Πλησίασε και σήκωσε το τηλέφωνο.", phone)
	await done(m.use(phone, "ΣΗΚΩΣΕ ΤΟ", 0, 1.9, .9)); ringing.v = false; m.hud.teach = ""; m.world.desk_phone.get_node("hs").visible = false; m.sfx.play("pick"); obj(""); m.frozen = true
	await talk("r0"); talk("r1"); m.frozen = false
	var t: Vector3 = m.world.torch_item.global_position; t.y = 0; obj("Πάρε τον φακό και το φορητό από το γραφείο.", t); await done(m.use(t, "ΠΑΡΕ ΤΑ", 0, 1.9, .9)); gear(); m.sfx.play("pick"); m.sfx.play("relay"); m.hud.line = ""; _file("log"); _file("steps")
	await _knock(); await talk("r2"); m.g.p = maxi(0, await choose(Data.P)); await me(Data.P[m.g.p]); tell("phrase", Data.P[m.g.p]); await talk(["r5a", "r5b", "r5c"][m.g.p])
	await talk("t1"); await _line_test(); tell("voice", "Εδώ κέντρο. Σας ακούω."); m.world.room_lamps.K.on = 1.0; obj("Βγες στον διάδρομο.", P(12, 13.35)); await done(door("K")); open("K"); await wait(.3)
	await talk("r3"); await talk("r4"); talk("r7"); m.hud.teach = "map"; m.map_note = "Ο Μάνος ακούει γύρω του μόνο νερό. Σε ποιο δωμάτιο είναι;"; obj("Άνοιξε τον χάρτη και βρες πού ακούγεται νερό."); 	await until(func(): return m.marked == "W" or m.pos.x < 4 * C, 75); m.hud.teach = ""; m.map_note = ""; obj("Βρες τον Μάνο στις Αντλίες.", Plan.pos(Plan.DOORS.W[0])); await until(func(): return m.hud.line == "" and m.hud.screen == "play"); await talk("r8"); await _tell_dest()
	_corridor(); await done(door("W", "ΑΝΟΙΞΕ", 1.6)); open("W"); var man: Person = m.add_person("manos", false, P(3.05, 12.9), PI); man.face_player = false
	await until(func(): return at("W") and far(man.position) < 4.2); man.face_player = true; obj(""); await talk("m1", man); await _prove(man, "m2x", "m2")
	await talk("m3", man); await talk("m4", man); await talk("m4b", man)
	if knows("dest"): await _pumps_visit(man)
	await talk("m5", man); target_text = "τον Μάνο"; follow(man); _steps(man); await lift_up(man, "m12", "m13")

## Λες πού πας και ανάβουν τα φώτα ως εκεί. Όποιος λέει ψέμα ή τίποτα, περπατάει στα σκοτεινά.
func _tell_dest() -> void:
	var k := await on_line("dest"); var way: Array = m.world.lamps.filter(func(L): return L.pos.z > 11.5 * C and L.pos.x < 11.5 * C)
	if k != "": tell("dest", "Πάω στις Αντλίες." if k == "true" else "Πάω στο Αρχείο.", k == "lie")
	for L in way: L.dead = -.8 if k == "true" else .8; L.flick = false
	if k == "lie": for L in m.world.lamps: if L.pos.z < 11.5 * C and L.pos.x < 7 * C: L.dead = -.8
	m.sfx.play("breaker" if k != "" else "off", .5); await talk({"true": "r8t", "lie": "r8l", "": "r8n"}[k])

## Του είπες πού πας, και ήρθε. Ο Μάνος το ακούει πρώτος.
func _pumps_visit(man: Person) -> void:
	await until(func(): return m.sub.mode == "off", 20); obj(""); m.sub.auto_roam = false; m.sub.place(P(1, 5), "script", 0); m.sub.go(P(1, 12), 1.5, "script")
	await until(func(): return m.sub.position.z > 8.5 * C, 12); await talk("m6", man); hint("Μην κουνηθείς. Ακούει."); did("dest", "pumps")
	await until(func(): return m.sub.way.is_empty(), 12); m.world.room_lamps.W.on = .2; m.sfx.play("off", .7); await _at_door("W", 7.5); hint(""); murmur(m.sub.position + Vector3(0, 1.8, 0), "dest"); await wait(1.6)
	m.sub.mode = "script"; m.sub.go(P(1, 4), 1.9, "script"); m.world.room_lamps.W.on = 1.0; await until(func(): return m.sub.position.z < 8.5 * C, 12); gate("west", false); m.sub.hide_away(); m.sub.auto_roam = true; await talk("m7", man)

## Πρώτο λεπτό: χτυπάει η πόρτα και λέει ακριβώς ό,τι μόλις ακούστηκε στο τηλέφωνο. Αν έχεις ξαναπαίξει, θυμάται τη φράση σου από την περασμένη βάρδια.
func _knock() -> void:
	var dp: Vector3 = m.world._side("K")[0]; var ear := dp + Vector3(0, 1.5, 0); obj(""); await wait(.7); m.world.room_lamps.K.on = 0.0; m.sfx.play("off", 1.0); m.buzz(120); await wait(1.1)
	for i in 3: m.sfx.at("metal1", ear, 1.9, .8); m.buzz(60); await wait(.42)
	await wait(.7); var last: int = m.opt.last
	await talk("k1", ear, "ΠΙΣΩ ΑΠΟ ΤΗΝ ΠΟΡΤΑ"); await wait(.5); obj("Μην ανοίξεις."); await talk("k2")
	if last >= 0:
		await wait(.6); var s := L10n.t(Data.P[clampi(last, 0, 2)]); m.sfx.play("sting", .6, .8); m.hud.whisper = "«%s»" % s; m.hud.whisper_t = 3.6; await wait(m.sfx.say("it", s, m.opt.voice, ear, 1.2) + 1.0); await talk("k3")
	for i in 5: m.sfx.at("step", ear + Vector3(-i * 1.3, -1.3, 0), 1.6 - i * .22, 1.0, true); await wait(.55)
	obj("")

func _open_when(u: Dictionary, r: String) -> void: await done(u); open(r)

## Δοκιμή γραμμής με το μικρόφωνο. Αν δεν θέλει ή δεν γίνεται, η ιστορία συνεχίζει ίδια.
func _line_test() -> void:
	m.hud.mic_note = true; var c := await choose(["Μίλα στο μικρόφωνο", "Συνέχισε χωρίς φωνή"]); m.hud.mic_note = false
	if c != 0: await me("Εδώ κέντρο. Σας ακούω.", true); await talk("t3"); return
	m.mic.ask(); await until(func(): return m.mic.allowed(), 25)
	if not m.mic.allowed(): await me("Εδώ κέντρο. Σας ακούω.", true); await talk("t3"); return
	m.mic.arm(); m.hud.rec = true; var ok := false
	for tries in 2:
		var u: Dictionary = m.use(null, "ΚΡΑΤΑ ΚΑΙ ΠΕΣ ΤΟ", 99.0); var held := 0.0
		while true:
			m.hud.rec_level = m.mic.level
			if m.hud.holding:
				if held == 0: m.mic.start()
				held += dt; u.prog = held / 5.0 * 99.0
				if held > 5: break
			elif held > .4: break
			elif held > 0: held = 0.0
			await tick
		u.done = true; m.hud.holding = false; ok = m.mic.finish()
		if ok: break
		if tries == 0: hint("Δεν ακούστηκε. Κράτα το κουμπί όση ώρα μιλάς.", 3.5)
	m.hud.rec = false; m.mic.stop(); if ok: m.g.said.append("Εδώ κέντρο. Σας ακούω.")
	await talk("t2" if ok else "t3")

func _prove(p: Person, bad: String, good: String) -> void:
	var opts := [[Data.P[m.g.p], bad], ["Με έστειλε η Χρύσα.", "m2y"], ["Πεινάω.", good]]; opts.shuffle()
	while true:
		var c := maxi(0, await choose(opts.map(func(o): return o[0]))); await me(opts[c][0]); await talk(opts[c][1], p)
		if opts[c][1] == good: return
		opts.remove_at(c)

## Μικρά πράγματα στον πρώτο διάδρομο.
func _corridor() -> void:
	await until(func(): return m.plan.room(m.pos) == "." and m.pos.x < 9.2 * C); lamps(P(12, 14), 2.0, 1.0); m.sfx.at("off", P(12, 14) + Vector3(0, 2.5, 0), 1.8)
	var ph: Dictionary = m.world.phones[4]; await _alive(ph); await until(func(): return far(ph.pos) < 2.7); ph.handset.position.y = 1.02; ph.handset.position.z = .2; m.sfx.at("pick", ph.pos, 1.2); await wait(.5); m.sfx.say("it", L10n.t(Data.P[m.g.p]), m.opt.voice, ph.pos, .8); did("phrase", "wall")
	m.hud.speaker = "ΤΟ ΤΗΛΕΦΩΝΟ ΤΟΥ ΤΟΙΧΟΥ"; m.hud.line = Data.P[m.g.p]; m.hud.line_t = 0; await wait(3.4); m.hud.line = ""; m.hud.speaker = ""
	# το καλώδιο που γλιστράει γύρω από τη γωνία
	m.sub.place(P(1, 8.2), "script", PI); m.sub.body.visible = false; m.sub.trail.clear()
	for i in Subscriber.TRAIL: var k := i * Subscriber.GAP; var z := 8.45 * C + k; m.sub.trail.append(Vector3(C, 0, minf(z, 14 * C)) + Vector3(maxf(0, z - 14 * C), 0, 0))
	m.sub._cord(); lamps(P(1, 12), 2.0, .75); await until(func(): return far(P(1, 14)) < 5.4); m.sub.go(P(1, 4), 2.1, "script"); m.sfx.at("metal1", P(1, 10) + Vector3.UP, 2.0); await wait(6.0)
	if not knows("dest"): gate("west", false); m.buzz(120)
	await wait(1.5); m.sub.hide_away(); m.sub.body.visible = true
	if lied("dest"): did("dest", "archive"); for i in 3: m.sfx.at("bang", P(4, 9), 1.6, .9, true); await wait(1.1)

## Όσο χτυπάει το 40, ο διάδρομος γίνεται όπως ήταν και κάποιος έρχεται από το βάθος. Σωπαίνει, το φως φεύγει, και στη θέση του στέκεται εκείνο.
func _alive(ph: Dictionary) -> void:
	await until(func(): return far(ph.pos) < 7.2); m.world.ring(4, 30.0); m.ring_next = 0.0; var who: Person = m.add_person("manos", false, P(2.5, 14), PI / 2); who.act_in = 99.0; who.pace = .95; who.dest = P(4.4, 14)
	var e := now + 4.6; await until(func(): return far(ph.pos) < 3.3, 6.0); await wait(maxf(.6, minf(1.2, e - now))); m.world.phones[4].ringing = 0.0; m.sfx.play("off", .9, .7)
	await until(func(): return m.world.hall.life < who.position.distance_to(ph.pos) - .4, 2.5); var at := who.position * Vector3(1, 0, 0) + P(0, 14) * Vector3(0, 0, 1); m.drop(who)
	m.sub.place(at, "script", PI / 2); m.buzz(60); await wait(.75); m.world.hall.blackout = .28; m.sfx.at("off", at + Vector3(0, 2.5, 0), 2.0, .8); await wait(.12); m.sub.hide_away(); await wait(.5)

func _steps(p: Person) -> void:
	await until(func(): return m.pos.x > 3.2 * C and m.pos.z > 13.4 * C); await talk("m10", p); await until(func(): return m.pos.x > 5.6 * C); await talk("m11", p)
	for i in 7: m.sfx.at("step", m.pos + Vector3(-7.5 + i * .3, .3, 0), .9, 1.05, true); await wait(.62)

# ---------------------------------------------------------------- 2. Σαρρή
func ch_sarri() -> void:
	gear(); start_gates(); m.world.set_gate("west", false, true); m.world.snap_door("K", true)
	if fresh_ck: stand(9, 13.9, 0)
	await wait(1.2); await answer(); gate("mid", true)
	for L in m.world.lamps: L.dead = 0.0
	if m.g.has("near"): await talk("s1")
	else: await _first_call()
	if not m.g.has("near"):
		await talk("s3"); var k := await on_line("key")
		if k == "true": await talk("s3t"); tell("key", Data.L.s3t[1], false, "sarri")
		elif k == "lie": tell("key", "Το βρήκα ήδη. Στο Αρχείο ήταν.", true); await talk("s3l")
		else: await talk("s3n")
		await talk("s4"); await talk("s5"); mark("near", 1)
	await _comes_near(); await talk("s6c"); var q := await on_line("coffee")
	if q != "": tell("coffee", "Η Χρύσα πίνει τον καφέ της σκέτο." if q == "true" else "Η Χρύσα πίνει τον καφέ της με γάλα.", q == "lie")
	await talk({"true": "s6a", "lie": "s6l", "": "s6b"}[q])

func _first_call() -> void:
	await talk("r10"); await talk("s1"); var o := ["Πείτε μου κάτι που δεν έχει ακουστεί.", "Τι έχετε γύρω σας;"]; var c := maxi(0, await choose(o)); await me(o[c], true); await talk("s2b" if c == 1 else "s2a")

## Ο πρώτος αληθινός κίνδυνος, για όλους: όσο μιλούσες, πλησίαζε. Οι λάμπες σβήνουν μπροστά του, μένεις ακίνητος, φεύγει.
func _comes_near() -> void:
	obj(""); m.phones_on = false; m.sub.auto_roam = false; await talk("s5b"); m.sfx.play("off", .8, .8); m.buzz(120)
	m.sub.place(P(9, 4), "roam", 0); obj("Μην κουνηθείς όσο είναι κοντά."); await _close_in(1.45, true); m.sub.auto_roam = true; m.noise_matters = false; obj(""); await talk("s5c")

func ch_key() -> void:
	gear(); start_gates(); m.world.set_gate("mid", true, fresh_ck); m.world.set_gate("west", true, true); m.world.set_gate("east", true, true); m.world.snap_door("K", true); m.world.snap_door("W", true)
	if fresh_ck: stand(9, 13.9, 0)
	m.phones_on = false; var told: bool = knows("key")
	if told: obj("Πάρε το κλειδί από το Ιατρείο.", Plan.pos(Plan.DOORS.I[0]))
	else: obj("Βρες πού σου έδεσε το χέρι η γιατρός."); m.map_note = "Το κλειδί είναι εκεί που σου έδεσε το χέρι η γιατρός. Σε ποιο δωμάτιο;"; m.hud.teach = "map"; _key_help()
	if m.g.get("seen", 0) == 0: _sighting()
	var idoor := door("I"); await done(idoor); open("I"); m.map_note = ""; m.hud.teach = ""; await until(func(): return at("I")); _file("it")
	var kp: Vector3 = m.world.key_item.global_position; kp.y = 0; obj("Το κλειδί είναι πάνω στο γραφείο.", kp); await done(m.use(kp, "ΠΑΡΕ ΤΟ ΚΛΕΙΔΙ", 0, 1.7, .85)); m.world.key_item.visible = false; m.sfx.play("metal2", .8)
	if not told: await _key_quiet(); return
	# του είπε η γιατρός πού είναι το κλειδί, και μπαίνει μέσα
	did("key", "ward"); obj(""); await wait(.9); m.world.room_lamps.I.on = 0.0; m.sfx.play("off", 1.0); lamps(P(9, 7), 5.0, 1.0); m.sub.auto_roam = false; m.sub.place(P(9, 4.3), "script", 0); m.sub.go(P(9, 7), 1.7, "script"); m.noise_matters = true
	await wait(1.6); hint("Μην κουνηθείς. Ακούει."); await until(func(): return m.sub.way.is_empty(), 9); m.sub.way = [P(9.95, 7)]; m.sub.speed = 1.25
	if at("I"): m.sub.way.append(m.pos + (P(9.95, 7) - m.pos).normalized() * 1.0)      # αν έχεις ήδη βγει, μένει στην πόρτα, δεν κόβει μέσα από τοίχο
	var out: Vector3 = P(9.95, 7); await until(func(): return m.sub.way.is_empty() or (m.sub.position - m.pos).length() < 1.25, 9)
	if at("I") and (m.sub.position - m.pos).length() > 1.7: m.sub.position = m.pos + (m.sub.position - m.pos).normalized() * 1.5
	m.sub.mode = "listen"; m.sub.wait = 8.5; m.sub.way.clear(); m.sfx.at("listen", m.pos + Vector3(0, 2, 0), 1.6); await wait(2.4); murmur(m.sub.position + Vector3(0, 1.8, 0), "coffee"); await wait(2.1)
	# το φορητό χτυπάει δίπλα στο αυτί του
	hint("Σίγασέ το!"); var u: Dictionary = m.use(null, "ΣΙΓΑΣΕ ΤΟ"); m.sfx.play("buzz", .7); m.buzz(500); await until(func(): return u.done, 3.4 + m.help())
	if not u.done: m.caught("phone"); return
	hint("Μην κουνηθείς."); await until(func(): return m.sub.mode == "stand", 9); m.sub.bend_to = 0; m.sub.way = [out, P(9, 7), P(9, 5), P(9, 4), P(6, 4)]; m.sub.speed = 1.5; m.sub.mode = "script"; await wait(2.6); hint("")
	await until(func(): return m.sub.position.z < 5 * C or m.sub.way.is_empty(), 14); m.sub.hide_away(); m.world.room_lamps.I.on = 1.0; m.g.seen = 1

func _key_help() -> void:
	await wait(50); if chapter == "key" and not m.world.doors.I.target and m.marked == "" and m.goal == null: hint("Το χέρι σου στο έδεσε στο Ιατρείο.", 6.0)

## Δεν ακούστηκε πού είναι το κλειδί. Με ψέμα ψάχνει αλλού, με σιωπή περνάει απ' έξω.
func _key_quiet() -> void:
	obj(""); m.g.seen = 1; await wait(1.4)
	if lied("key"):
		did("key", "search"); hint("Κάπου μακριά πέφτουν ράφια. Ψάχνει στο Αρχείο.", 5.0)
		for q in [["crash", 1.0], ["bang", .8], ["metal1", 1.6], ["crash", .7]]: m.sfx.at(q[0], P(4, 8), 3.0, q[1], true); m.buzz(70); await wait(1.3)
		return
	m.world.room_lamps.I.on = 0.0; m.sfx.play("off", 1.0); m.sub.auto_roam = false; m.sub.place(P(9, 4.3), "script", 0); m.sub.go(P(9, 7), 1.6, "script"); m.noise_matters = true; hint("Μην κουνηθείς. Περνάει απ’ έξω.")
	await until(func(): return m.sub.way.is_empty(), 12); await _at_door("I", 5.0); hint(""); m.sub.go(P(9, 13), 1.6, "script") if m.pos.z < 5 * C else m.sub.go(P(15, 9), 1.6, "script")
	await until(func(): return m.sub.position.x > 12 * C or m.sub.way.is_empty(), 14); m.sub.hide_away(); m.sub.auto_roam = true; m.world.room_lamps.I.on = 1.0

## Οι φάκελοι: πού είναι ο καθένας. [σημείο που στέκεσαι, ύψος ματιάς, ετικέτα]
const PAPERS := {"log": [Vector2(11.93, 10.80), .85], "steps": [Vector2(3.0, 13.44), 1.5], "it": [Vector2(10.79, 5.72), .85], "list": [Vector2(4.6, 3.44), 1.5], "try": [Vector2(5.83, 8.2), .85], "rules": [Vector2(13.4, .56), 1.5]}
var papers := {}
func _file(k: String) -> void:
	if papers.has(k): return
	var a: Array = PAPERS[k]; var u: Dictionary = m.use(P(a[0].x, a[0].y), "ΔΙΑΒΑΣΕ ΤΟΝ ΦΑΚΕΛΟ" if k == "it" else "ΔΙΑΒΑΣΕ", 0, 1.7 if a[1] < 1 else 1.5, a[1]); papers[k] = u
	await done(u); papers.erase(k); m.hud.file_text = Data.FILES[k][0]; m.hud.file_note = Data.FILES[k][1]; m.hud.release(); m.hud.screen = "file"; m.sfx.play("tap")
	if not k in m.g.read: m.g.read.append(k); m.save(chapter)
	await wait(1.0); _file(k)
## Σε κάθε κεφάλαιο μετά το πρώτο διαβάζονται όλοι, όπου κι αν βρεθείς.
func _files() -> void:
	for k in PAPERS:
		if k != "it" or chapter != "key": _file(k)

## Πρώτη φορά που το βλέπεις: περνάει τη διασταύρωση και το καλώδιο συνεχίζει να περνάει.
func _sighting() -> void:
	await until(func(): return m.pos.z < 12.9 * C and absf(m.pos.x - 9 * C) < 1.3); 
	if lied("key"): await _to_archive(); return
	m.sub.place(P(5.6, 9), "script", PI / 2); m.sub.go(P(17, 9), 1.75, "script"); await until(func(): return m.sub.position.x > 8.1 * C, 8); m.sfx.play("sting", .75, .8); m.buzz(200)
	await until(func(): return m.sub.position.x > 14.5 * C, 14); if chapter == "key" and m.sub.mode == "script" and m.sub.position.x > 14 * C: m.sub.hide_away()

## Πίστεψε ότι το κλειδί είναι στο Αρχείο: το βλέπεις να στρίβει προς τα εκεί.
func _to_archive() -> void:
	m.sub.place(P(12.4, 9), "script", -PI / 2); m.sub.go(P(4, 9), 1.9, "script"); await until(func(): return m.sub.position.x < 9.9 * C, 8); m.sfx.play("sting", .75, .8); m.buzz(200); await until(func(): return m.sub.position.x < 4.6 * C, 14)
	if chapter == "key" and m.sub.mode == "script" and m.sub.position.x < 5 * C: m.sub.hide_away()

func ch_ward() -> void:
	if fresh_ck: _normal(); stand(9, 7.4, 0)
	m.world.key_item.visible = false; m.world.set_door("I", true); m.sub.auto_roam = true; m.sub.place(m.world.phones[0].stand, "stand", PI); m.sub.bend = .45; m.sub.bend_to = .45; m.noise_matters = true; m.phones_on = false
	for L in m.world.lamps: L.dead = 0.0
	obj("Πήγαινε στα Πλυντήρια με το κλειδί.", Plan.pos(Plan.DOORS.L[0]))
	if not fresh_ck:
		await answer(); if knows("key"): await talk("r9")
	_lights_out(); _guard(); await until(func(): return m.pos.z < 5.4 * C or m.sub.mode != "stand"); m.phones_on = true; await talk("r11"); var k := await on_line("place")
	if k != "": tell("place", "Είμαι έξω από το Ιατρείο." if k == "true" else "Γύρισα στο Κέντρο.", k == "lie")
	await talk({"true": "r11t", "lie": "r11l", "": "r11n"}[k])
	if k == "true": await _to_the_spot()
	elif k == "lie": did("place", "office"); shut("K"); m.sub.go(P(12, 14), 2.6, "ring"); m.sub.wait = 16.0
	else: await _ring_away()
	m.hud.teach = ""; m.map_note = ""; hint("Το ακούει. Φεύγει." if k != "lie" else "Πάει στο Κέντρο, να σε βρει.", 3.0); obj("Ξεκλείδωσε τα Πλυντήρια.", Plan.pos(Plan.DOORS.L[0])); await done(door("L", "ΞΕΚΛΕΙΔΩΣΕ", 1.0)); open("L")
	var s: Person = m.add_person("sarri", false, P(1.35, 1.95), 0); s.face_player = false; obj("Ψάξε πίσω από τα σεντόνια."); await until(func(): return at("L") and (far(s.position) < 1.8 or far(s.position) < 3.6 and m.pos.z < 2.34 * C and m.aim(s.mask_pos()) < .6)); s.face_player = true; obj("")
	await talk("s9", s)
	if not knows("coffee"):      # με ψέμα ή σιωπή στη γραμμή, η απόδειξη γίνεται από κοντά
		await talk("s8", s); var o := [Data.P[m.g.p], "Η Χρύσα πίνει τον καφέ της σκέτο."]; if randf() < .5: o.reverse()
		while true:
			var c := maxi(0, await choose(o)); await me(o[c])
			if o[c] != Data.P[m.g.p]: await talk("s8a", s); break
			await talk("s8b", s); o.remove_at(c)
	await talk("s10", s); await talk("s11", s); await talk("s13", s)

## Έρχεται εκεί που είπες ότι στέκεσαι. Φεύγεις από εκεί ή μένεις ακίνητος, ώσπου η Χρύσα να χτυπήσει το 37.
func _to_the_spot() -> void:
	did("place", "spot"); obj("Φύγε από εκεί που είπες."); hint("Άκουσε πού είσαι. Έρχεται στο Ιατρείο.", 5.0); m.sub.auto_roam = false; m.sub.go(P(9, 7), 1.9, "roam"); var e := now + 24
	await until(func(): return m.sub.position.distance_to(P(9, 7)) < 1.2 or m.sub.mode in ["listen", "hunt"], 16); await until(func(): return not m.sub.mode in ["listen", "hunt"] or now > e, 14); await wait(3.5)
	m.sub.auto_roam = true; m.sub.mode = "stand"; m.world.ring(3); m.sub.ring(m.world.phones[3].stand); m.ring_cd = 16.0

## Τον τραβάς εσύ, με τηλέφωνο από τον χάρτη.
func _ring_away() -> void:
	m.hud.teach = "map"; obj("Άνοιξε τον χάρτη και χτύπα ένα τηλέφωνο μακριά του."); m.map_note = "Πάτα ένα κόκκινο τηλέφωνο, μακριά από τα Πλυντήρια."
	while true:
		await until(func(): return m.hud.screen == "map" or m.sub.mode == "ring"); m.hud.teach = "phone"; await until(func(): return m.sub.mode == "ring")
		if (m.sub.target - P(4, 4)).length() < 4: hint("Πιο μακριά. Αυτό είναι δίπλα του.", 3.0); m.sub.mode = "stand"; m.ring_cd = 2.0; m.world.phones[0].ringing = 0.0
		else: return

## Αν πλησιάσεις το τέρας όσο στέκεται, σε ακούει.
func _guard() -> void:
	while m.sub.mode == "stand":
		if far(m.sub.position) < 3.4 and m.vel > 1.4: m.sub.go(m.pos, 3.0, "hunt")
		await tick

## Την πρώτη φορά που σβήνουν λάμπες στον διάδρομό σου, η Χρύσα σου λέει τι σημαίνει.
func _lights_out() -> void:
	if m.g.has("d1"): return
	var ch := chapter; var gone := {"n": 0}; var on := func(p: Vector3) -> void: if m.plan.sees(p, m.pos): gone.n += 1
	m.world.went_out.connect(on); await until(func(): return chapter != ch or gone.n > 0 and m.hud.line == "" and m.hud.choices.is_empty() and m.sub.mode in ["roam", "ring"] and m.sub.position.distance_to(m.pos) > 6.0)
	m.world.went_out.disconnect(on)
	if chapter == ch: m.g.d1 = 1; await talk("d1")

func _normal() -> void:
	gear(); for g in Plan.GATES: m.world.set_gate(g, true, true)
	for r in ["K", "W", "I"]: m.world.snap_door(r, true)
	m.phones_on = true; m.noise_matters = true

func ch_escort() -> void:
	_normal(); m.world.snap_door("L", true); m.world.key_item.visible = false; target_text = "τη Σαρρή"
	if fresh_ck: stand(3, 2.6, PI); m.add_person("sarri", false, P(2.6, 2.2), PI); roam_from(15, 9)
	elif m.sub.mode == "off": roam_from(15, 9)
	m.hud.teach = "sneak"; _unteach(12); follow(m.people.back())
	if m.plan.room(m.pos) == "L": obj("Βγες από τα Πλυντήρια με τη Σαρρή.", Plan.pos(Plan.DOORS.L[1]))
	_lights_out(); await _fake_call(); await lift_up(friend, "s14", "s15")

## Το παραπλανητικό τηλεφώνημα. Η «Χρύσα» σου λέει να πας από δυτικά, και αποφασίζεις με τα πόδια σου.
## Στην πρώτη βάρδια είναι πάντα το τέρας, μετά 50-50. Αν της πεις από πού έρχεσαι, εκεί θα σε περιμένει: πες άλλο δρόμο από αυτόν που θα πάρεις.
func _fake_call() -> void:
	await until(func(): return m.plan.room(m.pos) == ".")
	if m.sub.mode != "off" and m.plan.sees(m.sub.position, m.pos): await dismiss()
	m.sub.hide_away(); obj("")
	if not m.g.has("call"):
		var fake: bool = not m.opt.called or randf() < .5
		m.frozen = true; await answer(); line_fake = fake; await talk("h1"); await talk("h2")
		if knows("coffee"): await talk("h2c")
		elif lied("coffee") and fake: await talk("h2l"); did("coffee", "slip")
		var k := await on_line("route"); var asked := k == "ask"
		if asked: await talk("h3f" if fake else "h3r"); m.sfx.at("listen", P(9, 7) + Vector3(0, 2, 0), 1.6); k = await on_line("route", Data.ASK.route.filter(func(q): return q[1] != "ask"))
		if k != "": tell("route", "Έρχομαι από δυτικά." if k == "west" else "Έρχομαι από τη μέση."); await talk("h4")
		line_fake = false; m.sfx.play("hang"); m.frozen = false; m.opt.called = true; m._write_opt()
		if fake: did("phrase", "call"); if knows("coffee"): did("coffee", "call")
		mark("call", {"fake": fake, "asked": asked, "claim": k})
	else: hint("Στο φορητό είπε: «Πήγαινε από δυτικά.»", 7.0)
	obj("Φέρε τη Σαρρή στο ασανσέρ.")        # χωρίς βέλος: τον δρόμο τον διαλέγεις εσύ
	var way := {"v": ""}
	await until(func(): way.v = _route(); return way.v != "" or far(P(9, 14)) < 2.6)
	if way.v != "": _outcome(way.v, 2.2 if m.g.call.asked else 1.7)

## Ποιον δρόμο πήρες: west, mid ή east.
func _route() -> String:
	var x: float = m.pos.x / C; var y: float = m.pos.z / C
	if x < 1.5 and y > 10.3: return "west"
	if not (y > 5.6 and y < 8.4 or y > 9.6 and y < 13.4): return ""
	return "mid" if absf(x - 9) < .6 else "east" if x > 16.5 else ""

## Πού περιμένει: εκεί που του είπες. Αν δεν του είπες, εκεί που σε έστειλε το ίδιο, ή στη μέση αν η Χρύσα ήταν αληθινή.
func _outcome(way: String, sp: float) -> void:
	var fake: bool = m.g.call.fake; var claim: String = m.g.call.get("claim", ""); var trap := claim if claim != "" else "west" if fake else "mid"; if trap == "mid" and claim == "" and way == "east": trap = "east"
	if m.g.tape.has("route"): m.g.tape.route.lie = claim != way; did("route", "ambush" if claim == way else "empty")
	m.app.note("call %s said %s went %s" % ["fake" if fake else "real", claim, way])
	if way == trap and way == "west":            # το ρολό κλείνει πίσω σου και έρχεται από μπροστά
		gate("west", false); m.buzz(200)
		if m.help() > 2: return
		m.sub.place(P(5, 14), "roam", -PI / 2); _close_in(sp, true)
	elif way == trap:                        # πέφτεις πάνω του
		if m.help() > 2: return
		var c := Plan.cell(m.pos); m.sub.place(Plan.pos(Vector2i(c.x, 9 if c.y < 9 else 14)), "roam", PI if c.y < 9 else 0.0); talk("s16", friend); _close_in(sp, claim != "")
	elif way == "west":                      # το βλέπεις να περνάει μακριά, προς τον άλλο δρόμο
		await until(func(): return chapter != "escort" or m.pos.z > 8.6 * C); if chapter != "escort" or m.pos.x > 2 * C: return
		m.sub.place(P(7, 9), "script", PI / 2); m.sub.go(P(17, 9), 1.75, "script"); m.sfx.play("sting", .6, .8); talk("s17", friend)
		await until(func(): return m.sub.mode != "script" or m.sub.way.is_empty(), 20); if chapter == "escort" and m.sub.mode == "script": m.sub.hide_away()
	else:                        # άδειος δρόμος, και πίσω σου ένα τηλέφωνο με τη δική του φωνή
		var y0: float = m.pos.z; await until(func(): return chapter != "escort" or absf(m.pos.z - y0) > 1.3 * C, 20); if chapter != "escort": return
		var ph: Dictionary = m.world.phones[0]
		for q in m.world.phones: if q.pos.z < m.pos.z and far(q.pos) < far(ph.pos): ph = q
		ph.handset.position.y = 1.02; ph.handset.position.z = .2; m.sfx.at("pick", ph.pos, 1.8); await wait(.6)
		var s := L10n.t(m.g.tape.route.s if m.g.tape.has("route") else Data.P[m.g.p]); m.sfx.play("sting", .6, .8); m.sfx.say("it", s, m.opt.voice, ph.pos + Vector3(0, 1.5, 0), 1.6); m.hud.whisper = "«%s»" % s; m.hud.whisper_t = 3.6

## Έρχεται προς τα πάνω σου. Αν μείνεις ακίνητος όταν σκύψει, φεύγει.
func _close_in(sp: float, whispers: bool) -> void:
	var ch := chapter; var home: Vector3 = m.sub.position; m.sub.deaf = 0.0; m.noise_matters = true; var e := now + 26; var said_it := false
	while chapter == ch and now < e and m.sub.mode in ["roam", "hunt"]:
		if m.sub.mode == "roam": m.sub.go(Plan.pos(m.plan.corridor_of(m.pos)), sp, "roam")
		if not said_it and m.sub.position.distance_to(m.pos) < 6.5:
			said_it = true; hint("Μην κουνηθείς. Ακούει.", 6.0)
			if whispers: murmur(m.sub.position + Vector3(0, 1.8, 0))
		await wait(.2)
	await until(func(): return chapter != ch or m.sub.mode != "listen")
	if chapter != ch or m.sub.mode == "off": return
	m.sub.bend_to = 0; m.sub.go(home, 2.0, "script")        # γυρίζει από εκεί που ήρθε, να μη σε κρατάει ακίνητο ξανά και ξανά
	await until(func(): return chapter != ch or m.sub.mode != "script" or m.sub.way.is_empty(), 15); if chapter == ch and m.sub.mode == "script": m.sub.hide_away()

func _unteach(s: float) -> void: await wait(s); if m.hud.teach == "sneak": m.hud.teach = ""

# ---------------------------------------------------------------- 3. Δύο γραμμές
const SPOT := {"D": Vector2(12.72, 1.35), "A": Vector2(3.33, 6.15)}
func ch_lines() -> void:
	_normal(); m.world.snap_door("L", true); var home: String = m.g.real; var lure := "A" if home == "D" else "D"
	if fresh_ck: stand(9, 13.9, 0)
	if not m.g.has("lines"):
		await wait(2.0); m.sfx.music("calm"); await talk("q1"); await wait(9.0); m.sfx.music("", .8); await answer(); await talk("r12")
		var no := {"a": L10n.t("ΓΡΑΜΜΗ %d") % (1 + m.g.first), "b": L10n.t("ΓΡΑΜΜΗ %d") % (2 - m.g.first)}; var order := ["a", "b"] if m.g.first == 0 else ["b", "a"]; var room := {"a": home, "b": lure}
		for w in order: await talk(w + ("1" if room[w] == "D" else "1A"), null, no[w])
		for w in order: await talk(w + "2", null, no[w])
		var qs := [["Πώς σε λένε;", "3"], ["Ποιον ξέρεις εδώ κάτω;", "4"], ["Τι σου έδωσε το πρωί η γιατρός;", "5"], ["Σου άρεσε το πορτοκάλι της γιατρού;", "7"]]; qs.shuffle()
		for i in 2:
			hint("Δύο ερωτήσεις." if i == 0 else "Μία ακόμα."); asking = "apple"; kinds = qs.map(func(q): return {"5": "true", "7": "lie"}.get(q[1], "")); m.hud.on_line = true; var c := maxi(0, await choose(qs.map(func(q): return q[0]))); hint(""); m.hud.on_line = false; kinds = []; asking = ""; var q: Array = qs[c]; qs.remove_at(c); await me(q[0], true)
			for w in order: await talk(w + q[1] + (["x", "y"][m.g.w % 2] if w == "b" and q[1] == "5" else ""), null, no[w])
			if q[1] == "5": tell("apple", "Ένα μήλο.", false, "line"); did("apple", "line")
			if q[1] == "7": tell("apple", "Το πορτοκάλι της γιατρού.", true); did("apple", "agreed")
			if q[1] in ["5", "7"]: qs = qs.filter(func(z): return not z[1] in ["5", "7"])
		for w in order: await talk(w + "8", null, no[w])
		m.g.come = await on_line("coming"); if m.g.come != "": tell("coming", "Έρχομαι εκεί με τα κρεβάτια." if m.g.come == "D" else "Έρχομαι εκεί με τους φακέλους.", m.g.come != home)
		mark("lines", "Γραμμή 1: κρεβάτια.\nΓραμμή 2: ράφια και φάκελοι." if room[order[0]] == "D" else "Γραμμή 1: ράφια και φάκελοι.\nΓραμμή 2: κρεβάτια.")
	m.map_note = m.g.lines; var come: String = m.g.get("come", "")
	m.hud.teach = "map"; obj("Ποια είναι η αληθινή Βέργου; Πάτα το δωμάτιό της στον χάρτη."); var tr := {"sprung": false}
	if come == home: _she_opens(home)
	else: _open_when(door(home), home)
	_trap(tr, lure, home)
	if come != "": did("coming", "guard" if come == home else "decoy"); _haunt(come)
	else: _lines_roam(); _meet(func(): return m.pos.z < 12.4 * C and m.pos.z > 5 * C, Vector2i(14, 4) if home == "D" else Vector2i(3, 9), "", 1.9); _lines_help()
	var v: Person = m.add_person("vergou", false, P(SPOT[home].x, SPOT[home].y), 0); await until(func(): return at(home)); m.hud.teach = ""; m.map_note = ""; obj("Βρες τη Βέργου εδώ μέσα.", v.position); await until(func(): return at(home) and far(v.position) < 3.2); obj(""); tr.off = true
	if lied("apple"): await _orange(v)
	await talk("v1", v); await talk("v2", v); var o := ["Η Χρύσα με οδηγεί από την αρχή.", "Ίσως να μην ήταν η Χρύσα."]; var c := maxi(0, await choose(o)); await me(o[c]); await talk(["v3a", "v3b"][c], v)

## Της είπες ότι πας σε εκείνη, και ανοίγει. Ένα αντίγραφο δεν ανοίγει ποτέ πόρτα μόνο του. Το άκουσε όμως κι αυτό.
func _she_opens(home: String) -> void: await wait(4.0); open(home); m.buzz(90); hint("Κάπου άνοιξε μια πόρτα.", 4.0)

## Στέκεται έξω από το δωμάτιο που ακούστηκε στη γραμμή. Φεύγει μόνο με κουδούνι ή αν σε ακούσει.
func _haunt(r: String) -> void:
	var c: Vector2i = Plan.DOORS[r][1]; await wait(5.0); if chapter != "lines": return
	if m.sub.mode == "off": roam_from(c.x, c.y) if not m.plan.sees(Plan.pos(c), m.pos) else roam_from(17, 12)
	var turn := 0
	while chapter == "lines" and not at(m.g.real):
		if m.sub.mode == "roam" and m.sub.way.is_empty(): turn = 1 - turn; m.sub.go(Plan.pos(c + Vector2i(0 if turn else 2, 0)), 1.3, "roam"); m.sub.wait = 6.0
		await wait(1.0)

## Τη ρώτησες για πορτοκάλι, και τώρα δεν είναι σίγουρη για σένα.
func _orange(v: Person) -> void:
	await talk("v0", v); var o := ["Ένα μήλο.", "Ένα πορτοκάλι.", Data.P[m.g.p]]; o.shuffle()
	while true:
		var c := maxi(0, await choose(o)); await me(o[c])
		if o[c] == "Ένα μήλο.": await talk("v0b", v); return
		o.remove_at(c); m.sub.hear(m.pos, 30.0); await talk("v0x", v)

func _lines_roam() -> void: await wait(5); if chapter == "lines" and m.sub.mode == "off": roam_from(17, 12) if m.pos.x < 12 * C else roam_from(1, 6)
func _lines_help() -> void:
	await wait(80); if chapter == "lines" and not at("D") and not at("A") and m.marked == "" and m.goal == null: hint("Κρεβάτια: Κοιτώνες. Φάκελοι: Αρχείο.", 6.0)

## Το λάθος δωμάτιο: κάποια στέκεται με την πλάτη.
func _trap(tr: Dictionary, r: String, home: String) -> void:
	await done(door(r)); if chapter != "lines": open(r); return
	open(r); m.sub.hide_away(); var f: Person = m.add_person("vergou", true, P(SPOT[r].x, SPOT[r].y), PI, true); f.face_player = false
	await until(func(): return chapter != "lines" or at(r) and far(f.position) < 3.6); if chapter != "lines": return
	await talk("b2", f, "ΒΕΡΓΟΥ;"); if chapter != "lines": return
	var u: Dictionary = m.use(f.position, "ΑΚΟΥΜΠΗΣΕ ΤΗΝ", 0, 1.5, 1.4); await until(func(): return u.done or not at(r)); u.done = true
	if not at(r): return
	f.face_player = true; await wait(1.1); m.sfx.play("sting", 1.0, 1.2); m.sfx.at("yank", f.position + Vector3.UP, 2.4); f.yank_v = Vector3(0, 3.4, 0); m.world.room_lamps[r].on = 0.0; m.buzz(350); await wait(.8); m.drop(f)
	hint("Δεν ήταν αυτή. Έρχεται. Μην κουνηθείς.", 5.0); m.sub.place(P(9, 6), "roam"); m.sub.go(Plan.pos(Plan.DOORS[r][1]), 3.4, "hunt"); await wait(7); m.world.room_lamps[r].on = .6; obj("Η αληθινή είναι στους Κοιτώνες." if home == "D" else "Η αληθινή είναι στο Αρχείο.", Plan.pos(Plan.DOORS[home][0]))

func ch_dorms() -> void:
	var home: String = m.g.real; var other := "A" if home == "D" else "D"
	_normal(); for r in ["L", home]: m.world.snap_door(r, true)
	m.world.snap_door(other, m.world.doors[other].open > .5); target_text = "τη Βέργου"
	if fresh_ck:
		if home == "D": stand(12, 2.7, PI); m.add_person("vergou", false, P(12.3, 2.2), PI)
		else: stand(4, 7.5, PI); m.add_person("vergou", false, P(3.7, 7.0), PI)
	if m.sub.mode == "off": roam_from(3 if home == "D" else 15, 9)
	for p in m.people: if p.kind == "vergou" and not p.copy: follow(p)
	if not m.g.has("sign"): await _agree(friend)
	if not m.g.has("signcall"): await _sign_call()
	m.eyes = m.g.tape.has("sign")
	obj("Φέρε τη Βέργου στο ασανσέρ.", P(9, 14)); await _lured(friend, Plan.DOORS[home][1]); await lift_up(friend, "v5", "v6")

## Συμφωνείτε σύνθημα. Αν έχει ακουστεί σε γραμμή, το ξέρει κι εκείνο.
func _agree(v: Person) -> void:
	await talk("n1", v); var o := ["apple", "steps", "phrase"]; o.shuffle(); hint("Διάλεξε σύνθημα.")
	var c := maxi(0, await choose(o.map(func(k): return _sign(k)))); hint(""); await me(_sign(o[c])); await talk("n2", v); await talk("v4", v); mark("sign", o[c])

## Η Χρύσα ζητάει το σύνθημα στη γραμμή. Κέρδος: βλέπεις το τέρας στον χάρτη ως το ασανσέρ.
func _sign_call() -> void:
	await wait(.8); await answer(); await talk("r20"); var other: String = ["apple", "steps"].filter(func(q): return q != m.g.sign)[0]
	var o := [[_sign(m.g.sign), "true"], [_sign(other), "lie"], ["Τα συνθήματα τα λέμε από κοντά.", ""]]; var k := await on_line("sign", o)
	if k != "": tell("sign", _sign(m.g.sign) if k == "true" else _sign(other), k == "lie")
	await talk("r20n" if k == "" else "r20t"); m.sfx.play("hang", .8); mark("signcall", k)

func _sign(k: String) -> String: return Data.SIGNS.get(k, Data.P[m.g.p])

## Τη φωνάζει από ένα τηλέφωνο με ό,τι του έμαθες εσύ. Τίποτα: δεν πάει. Κάποιο μυστικό: διστάζει. Το σύνθημα: φεύγει προς τα εκεί.
func _lured(v: Person, from: Vector2i) -> void:
	if not m.plan.sees(m.sub.position, m.pos): m.sub.hide_away()        # ησυχία ως τη φωνή
	var ph := {}; var gone := 0.0; var was: Vector3 = m.pos
	while ph.is_empty():
		if m.plan.room(m.pos) == ".": gone += far(was)
		was = m.pos; var late := gone > 7.0 * C or far(P(9, 14)) < 4.2 * C       # ως το ασανσέρ γίνεται σίγουρα, όποιον δρόμο κι αν πάρεις
		if late and m.hud.line == "" and m.plan.room(v.position) == "." and (v.position - m.pos).length() < 5.0 and (m.sub.mode in ["off", "roam"] or far(P(9, 14)) < 2.6):
			ph = _side_phone()
			if ph.is_empty(): ph = _near_phone()
		elif m.plan.room(m.pos) == "." and m.plan.room(v.position) == "." and (v.position - m.pos).length() < 3.5 and m.hud.line == "" and m.plan.dist(Plan.pos(from), m.pos) > 9.0 and (m.sub.mode == "off" or m.sub.mode == "roam" and not m.plan.sees(m.sub.position, m.pos)): ph = _side_phone()
		await tick
	var k: String = m.g.sign; var wrong := "sign" if lied("sign") else "apple" if lied("apple") and k != "phrase" and not knows("sign") else ""
	var level := 0 if wrong != "" else 2 if k == "phrase" or knows("sign") or k == "apple" and knows("apple") else 1 if knows("apple") or knows("coffee") else 0
	if level == 2 and m.help() > 2: level = 1        # μετά από πολλά πιασίματα μόνο διστάζει
	m.app.note("lure %s %d" % [k, level]); var at_phone: Vector3 = ph.stand; var cell := _beyond(at_phone)
	m.sub.hide_away(); ph.handset.position.y = 1.02; ph.handset.position.z = .2; m.sfx.at("pick", ph.pos, 1.8); await wait(.7)
	await _call_out("Νίκη.", ph.pos); m.sfx.play("sting", .6, .8)
	if wrong != "":              # φωνάζει με το ψέμα σου: η Βέργου καταλαβαίνει αμέσως
		await _call_out(m.g.tape.sign.s if wrong == "sign" else Data.ORANGE, ph.pos); did(wrong, "wrong"); await talk("n9" if wrong == "sign" else "n10", v); m.sfx.at("crash", ph.pos, 2.4); m.buzz(200); m.sub.place(Plan.pos(cell), "roam")
		if wrong == "sign" and m.pos.z < 11.6 * C: await answer(); await talk("r21"); gate("mid", false)      # το ψέμα το πίστεψε και η Χρύσα
		return
	var bait: String = ("sign" if knows("sign") else k) if level == 2 else "apple" if knows("apple") else "coffee" if knows("coffee") else "phrase"
	await _call_out(_sign(k) if level == 2 else Data.P[m.g.p] if bait == "phrase" else Data.ECHO[bait], ph.pos); did(bait, "lure")
	if level == 0:
		if await _holds(v, ph): m.sub.place(Plan.pos(cell), "roam"); _meet(func(): return true, cell, "v7", 1.9); return
		level = 1
	var way: PackedVector2Array = m.plan.path(Plan.cell(v.position), ph.cell, true); var pts := []
	for i in range(1, way.size()): pts.append(Vector3(way[i].x * C, 0, way[i].y * C))
	if level == 1: pts = pts.slice(0, 2)
	else: pts[-1] = at_phone
	var slow := .5 - .1 * mini(int(m.g.stuck), 3); var secs: float = maxf(0.0, way.size() * C - 5.0) / slow + 3.5; v.follow = false; v.pace = 1.5 if level == 2 else .9; v.dest = pts.pop_front(); v.route = pts
	m.sub.place(Plan.pos(cell), "roam"); m.sub.deaf = 2.0; m.noise_matters = true; var on := {"v": true}; _to_phone(on, at_phone, m.plan.dist(Plan.pos(cell), at_phone), secs + 1.5)
	talk("n6" if level == 2 else "n4", v); obj("Φέρε πίσω τη Βέργου.", v.position); hint("Δεν είσαι εσύ αυτός. Πιάσε της το χέρι πριν φτάσει." if level == 2 else "Η φωνή βγαίνει από το τηλέφωνο. Πες της το σύνθημα.", 6.0)
	if level == 2: var a := v.position; await until(func(): return (v.position - a).length() > 5.0 or v.dest == null, 6); v.pace = slow      # σε προσπερνά, και μετά διστάζει. Πιο αργά μετά από κάθε πιάσιμο εδώ
	var u: Dictionary = m.use(v.position, "ΠΙΑΣΕ ΤΟ ΧΕΡΙ ΤΗΣ" if level == 2 else "ΠΕΣ ΤΟ ΣΥΝΘΗΜΑ", 0, 1.5 if level == 2 else 2.6)
	while not u.done:
		u.pos = v.position; m.goal = v.position
		if level == 2 and v.dest == null and m.sub.mode in ["roam", "listen", "hunt"] and (m.sub.position - v.position).length() < 1.6: u.done = true; on.v = false; await _taken(v); return
		await tick
	v.route = []; v.dest = null; v.pace = 1.35; obj("Φέρε τη Βέργου στο ασανσέρ.", P(9, 14))
	if level == 1: await me(_sign(k))
	v.follow = true; on.v = false; await talk("n7" if level == 2 else "n5", v)
	if level == 2: hint("Το σύνθημα είχε ακουστεί στη γραμμή.", 4.0)

## Δεν της είπε το σύνθημα, και η Βέργου παγώνει. Οι λάμπες σβήνουν μία μία προς το μέρος σας ώσπου να την κρατήσεις. Αν αργήσεις, κάνει βήμα.
func _holds(v: Person, ph: Dictionary) -> bool:
	v.follow = false; v.dest = null; v.face_player = false; v.stare = ph.pos; await talk("n3", v); obj("Κράτα τη Βέργου.", v.position)
	var u: Dictionary = m.use(v.position, "ΚΡΑΤΑ ΤΗΝ", 1.4, 2.4); var row: Array = m.world.lamps.filter(func(L): return L.dead < .5 and far(L.pos) < 16.0)
	row.sort_custom(func(a, b): return (a.pos - ph.pos).length() < (b.pos - ph.pos).length()); var next := now + .8; var lines := ["Νίκη.", "Έλα.", "Νίκη. Έλα σε μένα."]; var n := 0; var end: float = now + 10.0 + 2.0 * m.help()
	while not u.done and now < end:
		u.pos = v.position; m.goal = v.position
		if now > next:
			next = now + 1.7
			if n < row.size(): row[n].dead = 1.0; m.sfx.at("off", row[n].pos + Vector3(0, 2.5, 0), 2.0); m.buzz(90)
			if n % 2 == 0: var say := L10n.t(lines[mini(n / 2, 2)]); m.hud.whisper = "«%s»" % say; m.hud.whisper_t = 1.8; m.sfx.say("it", say, m.opt.voice, ph.pos.lerp(v.position, minf(n * .22, .85)), 1.3 + n * .15)
			n += 1
		await tick
	var ok: bool = u.done; u.done = true; v.stare = null; v.face_player = true; m.app.note("hold %s" % ok); _relight(row)
	if not ok: return false
	m.hud.whisper_t = 0.0; m.sfx.play("hang", .9); m.buzz(200); obj("Φέρε τη Βέργου στο ασανσέρ.", P(9, 14)); await talk("n8", v); v.follow = true; return true

func _relight(row: Array) -> void:
	await wait(6.0)
	for L in row: L.dead = 0.0; await wait(.5)

func _near_phone() -> Dictionary:
	var best := {}; var bd := 1e9
	for q in m.world.phones: var d: float = m.plan.dist(q.stand, m.pos); if d > 1.6 * C and d < bd and q.ringing <= 0: bd = d; best = q
	return best

func _call_out(s: String, p: Vector3) -> void:
	var say := L10n.t(s); m.hud.whisper = "«%s»" % say; m.hud.whisper_t = 3.2; await wait(m.sfx.say("it", say, m.opt.voice, p, 1.6) + .5)

## Έφτασε πριν από σένα.
func _taken(v: Person) -> void:
	lamps(v.position, 5.0, 1.0); m.sfx.play("sting", 1.0, 1.2); m.sfx.at("yank", v.position + Vector3.UP, 2.4); v.yank_v = Vector3(0, 3.4, 0); m.buzz(350); m.sub.hide_away(); await wait(.8); friend = null; m.drop(v); await wait(1.4); m.caught("lure")

## Ένα τηλέφωνο που το βλέπεις στο βάθος και δεν είναι πάνω στον δρόμο σου.
func _side_phone() -> Dictionary:
	var road: PackedVector2Array = m.plan.path(Plan.cell(m.pos), Vector2i(9, 14)); var best := {}; var bd := 5.3 * C
	for q in m.world.phones:
		var d := far(q.stand)
		if d > 2.6 * C and d < bd and q.ringing <= 0 and not road.has(Vector2(q.cell)) and m.plan.sees(m.pos, Plan.pos(q.cell)): best = q; bd = d
	return best

## Από πού έρχεται: κελί διαδρόμου πέρα από το τηλέφωνο, που δεν το βλέπεις.
func _beyond(p: Vector3) -> Vector2i:
	var best := Vector2i(17, 14); var bs := 1e9
	for y in range(4, 15):
		for x in range(1, 18):
			var c := Vector2i(x, y); var q := Plan.pos(c)
			if Plan.at(c) != "." or m.plan.sees(q, m.pos) or m.plan.dist(q, m.pos) < m.plan.dist(q, p) + C: continue
			var s := absf(m.plan.dist(q, p) - 14.0); if s < bs: bs = s; best = c
	return best

## Ξαναγυρίζει στο τηλέφωνο, εκτός αν το τραβήξει κάτι άλλο: βήμα σου ή άλλο κουδούνι. Αν σε άκουσε και έμεινες ακίνητος, αργεί να ξαναγυρίσει και προλαβαίνεις.
func _to_phone(on: Dictionary, p: Vector3, way: float, secs: float) -> void:
	var sp := clampf(way / secs, .9, 2.4); var free := now + maxf(0.0, secs - way / sp)      # φτάνει μαζί της, όσο αργά κι αν πάει
	while on.v and chapter == "dorms":
		if m.sub.mode in ["hunt", "listen"]: free = now + 7.0
		if m.sub.mode == "roam" and now > free and (m.sub.target - p).length() > .1: m.sub.go(p, sp, "roam")
		if m.sub.mode == "roam": m.sub.wait = maxf(m.sub.wait, 1.0)
		await wait(.2)

# ---------------------------------------------------------------- 4. Χρύσα
func power_off() -> void: m.world.power = "off"; m.sfx.play("off", 1.0, .7); m.buzz(250)

func ch_dark() -> void:
	_normal(); for r in ["L", "D"]: m.world.snap_door(r, true)
	if fresh_ck: stand(9, 13.9, 0)
	obj(""); await wait(1.5)
	if not m.g.has("dark"): await talk("q2"); m.sfx.loop("room", .001); await wait(3.2)
	power_off(); gate("east", false); await wait(2.2)
	if not m.g.has("dark"):
		await answer(); await talk("r13"); var o := ["Πώς ξέρω ότι είσαι άνθρωπος;", "Έρχομαι."]; var c := maxi(0, await choose(o)); await me(o[c], true); await talk(["r14a", "r14b"][c]); await talk("r15"); await _secrets(); mark("dark", 1)
	if knows("fear"): m.world.set_gate("east", true, fresh_ck)
	obj("Πήγαινε στη Χρύσα, στη Γεννήτρια.", Plan.pos(Plan.DOORS.G[0]))
	for q in [["manos", 9.3, 11.0], ["sarri", 11.0, 8.72], ["vergou", 14.0, 9.28]]: var f: Person = m.add_person(q[0], true, P(q[1], q[2]), randf() * TAU, true); f.face_player = false; f.set_meta("whisper", true)
	roam_from(3, 9); m.sub.deaf = 6.0; _your_voice(); await done(door("G", "ΧΤΥΠΑ")); m.g.heard = 1; await _exam(); open("G"); var w: Person = m.add_person("maria", false, P(15.4, 6.9), PI / 2); dismiss()
	await until(func(): return at("G")); obj(""); m.sfx.music("calm"); await talk("w1", w)
	if not knows("fear"): await talk("w1b", w)
	await talk("w4", w); await talk("w2", w); await talk("w2b", w); var wo := [["Από ανατολικά.", "east"], ["Από τη μέση.", "mid"]]; kinds = wo.map(func(q): return q[1]); asking = "way"; var wc := maxi(0, await choose(wo.map(func(q): return q[0]))); kinds = []; asking = ""; await me(wo[wc][0]); m.g.way = wo[wc][1]
	if m.g.tape.has("exit"): m.g.tape.exit.lie = m.g.way != m.g.get("claim", "")
	var b: Vector3 = m.world.breaker.global_position; b.y = 0; obj("Σήκωσε τον διακόπτη.", b); await done(m.use(b, "ΣΗΚΩΣΕ ΤΟΝ", 2.2, 1.7, 1.2))
	m.world.breaker.rotation.x = -2.3; m.sfx.music("", .1); m.sfx.play("breaker", 1.0); m.buzz(400); m.world.power = "red"; await wait(.8); m.drop(w)

## Στη γραμμή, μέσα στο σκοτάδι: τι φοβάται, και από πού θα τρέξετε.
func _secrets() -> void:
	var k := await on_line("fear")
	if k == "true": await talk("r15t"); tell("fear", "Φοβάμαι.", false, "maria"); gate("east", true)
	elif k == "lie": tell("fear", "Ξέρω. Δεν φοβάσαι τίποτα.", true); await talk("r15l")
	else: await talk("r15n")
	await talk("r17"); m.g.claim = await on_line("exit")
	if m.g.claim != "": tell("exit", "Από ανατολικά." if m.g.claim == "east" else "Από τη μέση.")
	await talk("r17y" if m.g.claim != "" else "r17n")

## Η Χρύσα εξετάζει εσένα, πίσω από κλειστή πόρτα. Ό,τι έχει ακουστεί σε τηλέφωνο δεν μετράει, και το λάθος κάνει θόρυβο.
func _exam() -> void:
	var dp: Vector3 = m.world._side("G")[0] + Vector3(-.6, 1.6, 0); m.sfx.at("metal1", dp, 1.4); await wait(.6); await talk("g1", dp)
	var o := [[Data.P[m.g.p], false], ["Ξέρω πώς πίνεις τον καφέ σου.", not knows("coffee")], ["Ξέρω τι έδωσε η γιατρός στη Βέργου.", not knows("apple")], ["Ο Μάνος μετράει τα βήματά του.", true]]; o.shuffle()
	while true:
		var c := maxi(0, await choose(o.map(func(q): return q[0]))); await me(o[c][0])
		if o[c][1]: await talk("g2", dp); return
		o.remove_at(c); m.sub.deaf = 0; m.sub.hear(m.pos, 60.0); await talk("g2x", dp)

## Χτυπάει το τηλέφωνο και ακούς τον εαυτό σου.
func _your_voice() -> void:
	await until(func(): return m.pos.z < 9.6 * C and m.pos.x > 9.6 * C); if chapter != "dark": return
	if m.g.get("heard", 0): _meet(func(): return true, Vector2i(17, 12), "", 2.1); return
	m.sub.deaf = 14.0; await answer(); await wait(.7); m.g.heard = 1; did("voice", "answer"); m.hud.speaker = "ΤΟ ΚΕΝΤΡΟ"; m.hud.line = "Εδώ κέντρο. Σας ακούω."; m.hud.line_t = 0; var l: float = m.mic.say(1.0)
	if l <= 0: l = m.sfx.say("it", L10n.t("Εδώ κέντρο. Σας ακούω."), m.opt.voice)
	await wait(l + 1.2); m.sfx.play("hang", .8); m.hud.line = ""; m.hud.speaker = ""; await wait(1.0); await talk("r16"); m.sub.deaf = 0.0; _meet(func(): return true, Vector2i(17, 12), "", 2.1)

func ch_run() -> void:
	_normal(); for r in ["L", "D", "G"]: m.world.snap_door(r, true)
	m.world.power = "red"; m.world.breaker.rotation.x = -2.3; var way: String = m.g.get("way", "east"); var claim: String = m.g.get("claim", ""); var ready: bool = claim == way or m.help() > 0 or not m.g.has("way")
	for q in ["east", "mid"]: m.world.set_gate(q, q == way and ready or q != way and q == claim and false, true)
	m.world.set_gate("west", false, true); m.sfx.music("run", 1.0)
	for p in m.people.duplicate(): if p.get_meta("cord"): m.drop(p)
	if fresh_ck: stand(16, 7.3, -PI / 2)
	var w: Person = m.add_person("maria", false, P(15.4, 7.0), PI / 2); var stop := P(14.6, 14) if way == "east" else P(9, 12.4); obj("Τρέχα στο ασανσέρ.", P(9, 14) if ready else stop); m.phones_on = false; talk("w3b" if fresh_ck else "w3", w); follow(w); w.position = P(15.4, 7.0)
	var n := 0.0; var calls := 0.0; var fooled := 0.0; var began := now
	if claim != "" and claim != way: did("exit", "gate"); fooled = now + 6.5; m.sub.place(P(17, 13) if claim == "east" else P(9, 11.2), "script", 0); _bang(P(14.5, 14) if claim == "east" else P(9, 12.5), fooled)      # χτυπάει το ρολό που του είπες
	else:
		if claim != "": did("exit", "ahead")
		m.sub.place(P(15 if claim != "" else 13, 4), "final", PI / 2); m.sub.go(P(17, 4), 2.2, "final")
	m.sfx.play("sting", .9)
	while m.pos.x > 13.3 * C or m.pos.z < 13 * C:
		n -= dt; calls -= dt
		if not ready and far(stop) < 7.5: ready = true; gate(way, true); m.goal = P(9, 14)
		if n <= 0 and now > fooled: n = .25; var gap: float = m.plan.dist(m.sub.position, m.pos); _after(now - began > 9.0, 3.8 if gap > 9 else 2.72 if gap > 3.5 else 2.55)
		if calls <= 0 and now > fooled: calls = 5.5; murmur(m.sub.position + Vector3(0, 2.3, 0))
		await tick

## Στο κυνηγητό κανένα δωμάτιο δεν σε κρύβει: μπαίνει από την πόρτα, και βγαίνει από την πόρτα.
func _after(enter: bool, sp: float) -> void:
	if not enter and m.plan.room(m.pos) != "." and m.plan.room(m.sub.position) == ".": m.sub.go(Plan.pos(m.plan.corridor_of(m.pos)), sp, "final"); return      # στην αρχή περιμένει έξω
	if m.plan.room(m.pos) == "." and m.plan.room(m.sub.position) == ".": m.sub.go(m.pos, sp, "final"); return
	var way := []; var cells: PackedVector2Array = m.plan.path(Plan.cell(m.sub.position), Plan.cell(m.pos))
	for i in range(1, cells.size() - 1): way.append(Vector3(cells[i].x * C, 0, cells[i].y * C))
	var n := cells.size()      # αν το τελευταίο βήμα περνάει πόρτα, πρώτα στο άνοιγμα και μετά σε σένα, όχι λοξά μέσα από την κάσα
	if n > 1 and m.plan.edge(Vector2i(cells[n - 2]), Vector2i(cells[n - 1])) != "": way.append(Vector3(cells[n - 1].x * C, 0, cells[n - 1].y * C))
	way.append(Vector3(m.pos.x, 0, m.pos.z)); m.sub.mode = "final"; m.sub.speed = sp; m.sub.target = m.pos; m.sub.way = way

func _bang(p: Vector3, end: float) -> void:
	while now < end and chapter == "run": m.sfx.at("bang", p + Vector3(0, 1.4, 0), 3.2, randf_range(.8, 1.0)); m.buzz(60); await wait(.9)

func ch_choose() -> void:
	_normal(); for r in ["L", "D", "G"]: m.world.snap_door(r, true)
	m.world.set_gate("mid", false, true); m.phones_on = false; m.noise_matters = false
	for p in m.people.duplicate(): m.drop(p)
	friend = null; m.sub.hide_away(); m.sfx.music("", .1); power_off(); if fresh_ck: stand(12.6, 14, PI / 2)
	m.has_torch = false; m.sfx.play("off", .8, 1.3); obj("Σταμάτησε να σε κυνηγάει. Η Χρύσα δεν είναι πίσω σου."); await wait(2.6); await answer(); await talk("c1"); var wk := await on_line("word", [[Data.WORDS[m.g.w] + ".", "true"], [Data.WORDS[(m.g.w + 1) % 3] + ".", "lie"], ["Όχι στο τηλέφωνο.", ""]])
	if wk != "": tell("word", Data.WORDS[m.g.w if wk == "true" else (m.g.w + 1) % 3] + ".", wk == "lie")
	await talk("c2a" if wk == "true" else "c2b"); m.sfx.play("hang", .8); m.world.power = "red"; m.world.lift_glow(true); hint("Ο φακός σου έσβησε. Σου μένουν οι ερωτήσεις.", 4.0)
	var left := randf() < .5; var a: Person = m.add_person("maria", not left, P(9.28, 14.22), PI); var b: Person = m.add_person("maria", left, P(8.72, 14.22), PI)      # a: η αριστερή όπως τις βλέπεις από τον διάδρομο
	for p: Person in [a, b]: p.quiet = true
	var real: Person = a if not a.copy else b; var fake: Person = b if real == a else a; m.world.room_lamps.E.on = 1.0
	obj("Δύο Χρύσες στο ασανσέρ. Πλησίασε.", P(9, 13.8)); await until(func(): return far(P(9, 14.2)) < 3.4); obj(""); await _stage()
	var nm := {real: "Η ΜΙΑ ΧΡΥΣΑ", fake: "Η ΑΛΛΗ ΧΡΥΣΑ"}; var pair := [real, fake]; if randf() < .5: pair.reverse()
	var first := ["w5", "f5"]; first.shuffle()      # ποια λέει τι είναι τύχη: η πρώτη φράση δεν προδίδει καμία
	for i in 2: _spot(pair[i]); await talk(first[i], pair[i], "ΧΡΥΣΑ, ΑΡΙΣΤΕΡΑ" if pair[i] == a else "ΧΡΥΣΑ, ΔΕΞΙΑ")
	# κρίνεται από όσα είπες: ό,τι ακούστηκε στη γραμμή το απαντούν και οι δύο. Ερώτηση που δεν μπορεί να έχει ακούσει υπάρχει μόνο αν δεν του έμαθες κανένα μυστικό της Χρύσας.
	var gave := ["fear", "coffee", "word"].filter(func(k): return knows(k)); m.app.note("final %s" % str(gave))
	var say_f := {"a": "f6a" if knows("fear") else "f6al" if lied("fear") else "f6ax", "b": "f6b", "c": "f6ck" if knows("coffee") else "f6cy" if lied("coffee") else ["f6cx", "f6cy"].pick_random(), "d": ["f6dx", "f6dy"].pick_random(), "e": "w6e" if knows("word") else "f6ex" if lied("word") else ["f6ex", "f6ey"].pick_random()}
	var qs := [["Τι δεν έχεις πει σε κανέναν;", "a"], ["Πώς πίνεις τον καφέ σου;", "c"], ["Ποια είναι η λέξη μας;", "e"], ["Τι μου είπες όταν με είδες;", "d"] if gave.is_empty() else ["Τι μου είπες να θυμάμαι;", "b"]]; qs.shuffle()
	hint("Κρατούν και οι δύο την ανάσα τους. Καμία δεν φοράει κάρτα.", 4.0); await wait(1.2)
	var many := 2 + int(knows("word")) - int(knows("fear") and knows("coffee"))      # της είπες τη λέξη στη γραμμή: κρατάει την πόρτα παραπάνω, αλλά την ξέρει κι εκείνο. Του έμαθες και τα δύο μυστικά της: μία λιγότερη
	for i in many:
		hint("Μία ερώτηση. Ξέρει ήδη πολλά." if many == 1 else "Μία ακόμα." if i == many - 1 else "Τρεις ερωτήσεις." if many == 3 and i == 0 else "Δύο ερωτήσεις."); var c := maxi(0, await choose(qs.map(func(q): return q[0]))); hint(""); var q: Array = qs[c]; qs.remove_at(c); await me(q[0]); pair.shuffle()
		var kk: String = {"a": "fear", "c": "coffee", "e": "word"}.get(q[1], "")
		if kk != "": did(kk, "lie" if lied(kk) else "maria")
		for p in pair: _spot(p); await talk("w6" + q[1] if p == real else say_f[q[1]], p, "ΧΡΥΣΑ, ΑΡΙΣΤΕΡΑ" if p == a else "ΧΡΥΣΑ, ΔΕΞΙΑ")
	m.frozen = false; for p in m.people: p.set_meta("spot", false)
	obj("Πάρε μαζί σου τη Χρύσα, ή ανέβα χωρίς καμία."); var ua: Dictionary = m.use(a.position, "Η ΑΡΙΣΤΕΡΗ ΜΑΖΙ ΜΟΥ", 1.0, 1.7, 1.5); var ub: Dictionary = m.use(b.position, "Η ΔΕΞΙΑ ΜΑΖΙ ΜΟΥ", 1.0, 1.7, 1.5); var plate_p := P(9.41, 14.45); var alone: Dictionary = m.use(plate_p, "ΑΝΕΒΑ ΧΩΡΙΣ ΚΑΜΙΑ", 2.5, 1.2, 1.3)
	await until(func(): return ua.done or ub.done or alone.done); var who: Person = a if ua.done else (b if ub.done else null); ua.done = true; ub.done = true; alone.done = true
	if who == real: m.world.mood.chapter("dawn"); await _good(real, fake, plate_p)
	elif who == fake: await _bad(real, fake, plate_p)
	else: await _alone(a, b)

## Η σκηνή στήνεται μόνη της: ο παίκτης έρχεται απέναντι και βλέπει και τις δύο.
func _stage() -> void:
	m.frozen = true; m.hud.release(); var to := P(9, 13.35); var end := now + 5.0
	while now < end and (absf(m.pos.x - to.x) > .06 or absf(m.pos.z - to.z) > .06 or absf(angle_difference(m.yaw, PI)) > .03):
		if absf(m.pos.x - to.x) > .06: m.pos.x = move_toward(m.pos.x, to.x, dt * 2.2)
		else: m.pos.z = move_toward(m.pos.z, to.z, dt * 2.0)
		m.yaw = lerp_angle(m.yaw, PI, 1.0 - exp(-dt * 3.5)); m.pitch = lerpf(m.pitch, -.05, 1.0 - exp(-dt * 3.5)); await tick

func _spot(p: Person) -> void:
	for q in m.people: q.set_meta("spot", q == p)

func _open_lift() -> void: m.world.plate.albedo_color = Color(.2, .8, .3); m.world.set_door("E", true); m.sfx.at("lift", P(9, 15) + Vector3(0, 1.5, 0), 1.2)

func _ride() -> void:
	await until(func(): return m.pos.z > 14.78 * C, 40); m.frozen = true; m.pos = P(9, 15.12); m.hud.release()

func _good(real: Person, fake: Person, plate_p: Vector3) -> void:
	real.dest = P(9, 14.12) + Vector3(.35, 0, -.5); m.sfx.play("yank", 1.0); m.sfx.play("sting", 1.0, 1.1); m.buzz(500); fake.yank_v = Vector3(-7.0, .6, -1.2); await wait(.7); m.drop(fake); m.sub.auto_roam = false; m.sub.place(P(3.2, 14), "final", PI / 2); m.sub.go(m.pos, 1.7, "final"); murmur(m.sub.position + Vector3(0, 2, 0))
	obj("Βάλε το χέρι σου στην πλάκα.", plate_p); var chase := {"on": true}; _chase(chase); await done(m.use(plate_p, "ΒΑΛΕ ΤΟ ΧΕΡΙ ΣΟΥ", 1.4, 1.6, 1.3)); _open_lift(); obj("Μπες στο ασανσέρ.", P(9, 15.1)); await wait(.5); real.dest = P(9, 15.2) + Vector3(-.6, 0, .1)
	await _ride(); chase.on = false; m.sub.kill = false; m.sub.place(P(6.9, 14), "script", PI / 2); m.sub.go(P(9, 13.75), 3.5, "script"); m.sub.bend_to = .5; real.position = P(9, 15.2) + Vector3(-.6, 0, .1); obj(""); var turn := now + .7
	while now < turn: m.yaw = lerp_angle(m.yaw, 0, dt * 7); m.pitch = lerpf(m.pitch, .05, dt * 7); await tick
	m.world.set_door("E", false); m.sfx.at("step", P(9, 14), 2.0)
	while m.world.doors.E.open > .05: m.yaw = lerp_angle(m.yaw, 0, dt * 6); await tick
	m.sfx.play("slam", 1.0); m.buzz(300); await wait(1.0); m.sfx.play("lift", .8); m.world.room_lamps.E.on = .8; await wait(1.6); await talk("w9", real); await wait(.6); m.sfx.play("buzz", .5); await wait(1.4); m.sfx.play("buzz", .5); await wait(1.0)
	_finish([{"text": ["Κλείδωσε κάτω. Ανεβήκατε όλοι."]}, {"text": ["Στον θάλαμο του ασανσέρ χτυπάει ένα τηλέφωνο.", "Κανείς δεν το σηκώνει."]}], 1)

func _chase(c: Dictionary) -> void:
	while c.on: m.sub.go(m.pos, 1.75, "final"); await wait(.4)

func _bad(real: Person, fake: Person, plate_p: Vector3) -> void:
	talk("w8", real); obj("Βάλε το χέρι σου στην πλάκα.", plate_p); await done(m.use(plate_p, "ΒΑΛΕ ΤΟ ΧΕΡΙ ΣΟΥ", 1.4, 1.6, 1.3)); _open_lift(); obj("Μπες στο ασανσέρ.", P(9, 15.1)); await wait(1.0); fake.face_player = false; fake.dest = P(9, 15.25) + Vector3(-.55, 0, 0)
	await _ride(); m.world.set_door("E", false); fake.position = P(9, 15.25) + Vector3(-.55, 0, 0); obj(""); while m.world.doors.E.open > .05: m.yaw = lerp_angle(m.yaw, 0, dt * 6); await tick
	m.sfx.play("lift", .8); await wait(1.5); m.has_torch = false; m.world.room_lamps.E.on = .25; await wait(1.5); fake.face_player = true; m.frozen = false; m.hud.show_stick = false; await wait(1.0)
	var l: float = m.mic.say(1.0); if l <= 0: l = m.sfx.say("it", L10n.t("Εδώ κέντρο. Σας ακούω."), m.opt.voice)
	did("voice", "out"); m.hud.speaker = "ΧΡΥΣΑ"; m.hud.line = "Εδώ κέντρο. Σας ακούω."; m.hud.line_t = 0; await wait(l + .8); m.world.room_lamps.E.on = 0.0; m.sfx.play("tear", .9, .8); await wait(1.2)
	_finish([{"text": ["Η πόρτα ανοίγει πάνω. Σας περιμένουν όλοι.", "Εκείνη βγαίνει πρώτη. Δεν παίρνει ανάσα."]}, {"text": ["Από εκείνη τη νύχτα, το κέντρο απαντάει πάντα με το πρώτο χτύπημα.", "Με τη δική σου φωνή."]}], 2)

func _alone(a: Person, b: Person) -> void:
	_open_lift(); obj("Μπες στο ασανσέρ.", P(9, 15.1)); await _ride(); m.world.set_door("E", false); obj(""); a.position = P(8.72, 14.0); b.position = P(9.28, 14.0); while m.world.doors.E.open > .05: m.yaw = lerp_angle(m.yaw, 0, dt * 6); await tick
	m.sfx.play("lift", .8); await wait(3.0); _finish([{"text": ["Δεν ήξερες ποια να πιστέψεις. Ανέβηκες χωρίς καμία."]}, {"text": ["Το τηλέφωνο χτυπάει ακόμα κάθε βράδυ.", "«Έλα σε μένα όταν βγουν όλοι. Αντέχω.»"]}], 3)

## Τέλος του δοκιμαστικού build: ό,τι του έμαθες ως εδώ, χωρίς τέλος ιστορίας.
func _part() -> void:
	var d: int = m.g.deaths; var pages: Array = [{"text": ["Εδώ τελειώνει το δοκιμαστικό.", "Κεφάλαια 1 ως 5 από τα 10."]}]; pages.append_array(_learned())
	pages.append({"text": [_deaths(d), L10n.t("Διάβασες %d από τους %d φακέλους.") % [m.g.read.size(), Data.FILES.size()]], "px": 48}); m.ending(pages)
	while true: await tick

func _deaths(d: int) -> String: return L10n.t("Σε έπιασε %d φορά." if d == 1 else "Σε έπιασε %d φορές.") % d if d > 0 else L10n.t("Δεν σε έπιασε ούτε μία φορά.")

func _finish(pages: Array, n: int) -> void:
	var d: int = m.g.deaths; pages.append_array(_learned())
	pages.append({"text": [L10n.t("ΤΕΛΟΣ %d ΑΠΟ 3") % n, Data.ENDS[n - 1], _deaths(d), L10n.t("Διάβασες %d από τους %d φακέλους.") % [m.g.read.size(), Data.FILES.size()]], "px": 48}); m.ending(pages, n)
	while true: await tick

## «Όσα του έμαθες»: όλη η αλυσίδα. Τι ειπώθηκε, πού, και τι έκανε με αυτό. Πέντε σε κάθε σελίδα.
func _learned() -> Array:
	var out := []; var rows := []; var T: Dictionary = m.g.tape; var kept := Data.INFO.keys().filter(func(k): return not T.has(k)).map(func(k): return L10n.t(Data.INFO[k]))
	for k in T:
		var e: Dictionary = T[k]; var use: Array = e.use.filter(func(u): return not u in ["murmur", "grab"]); if use.is_empty(): use = e.use.slice(-1)      # ό,τι έκανε με αυτό μετράει πιο πολύ από το ότι σου το είπε
		rows.append({"s": L10n.t(e.s), "at": L10n.t(Data.CHAPTERS[e.ck]), "by": e.by, "lie": e.lie, "did": " ".join((use if not use.is_empty() else ["none"]).map(func(u): return L10n.t(Data.USES[u])))})
	for i in range(0, rows.size(), 5): out.append({"learned": rows.slice(i, i + 5), "kept": ""})
	out[-1].kept = L10n.t("Δεν του είπες: %s.") % ", ".join(kept) if not kept.is_empty() else L10n.t("Του τα είπες όλα.")
	return out
