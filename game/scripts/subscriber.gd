class_name Subscriber
extends Node3D
## Ο Συνδρομητής. Δεν βλέπει, ακούει: βήματα, φωνές, κουδούνια. Σέρνει το καλώδιό του σε όλο τον όροφο.
signal stepped
signal caught
signal heard
const TRAIL := 90
const GAP := .15
var plan: Plan
var legs: Array = []
var arms: Array = []
var upper: Node3D
var body: Node3D
var head: Node3D
var cord := MultiMesh.new()
var trail: PackedVector3Array = []
var mat := StandardMaterial3D.new()
var mode := "off"              # off, script, stand, roam, hunt, listen, ring, final
var target := Vector3.ZERO
var way: Array = []
var speed := 0.0
var wait := 0.0
var bend := 0.0
var bend_to := 0.0
var phase := 0.0
var stride := 0.0
var deaf := 0.0                # δευτερόλεπτα που αγνοεί βήματα, αφού σε άφησε
var t := 0.0
var rng := RandomNumberGenerator.new()
var cord_node: MultiMeshInstance3D
var kill := true
var heat := 0.0                # 0 αδιάφορο, 1 σε ψάχνει: ακούει πιο μακριά, τρέχει πιο γρήγορα, κόβει τον δρόμο σου
var ahead: PackedVector2Array = []   # ο δρόμος που έχει μπροστά του ο παίκτης
var auto_roam := true         # μετά το άκουσμα φεύγει μόνο του

func part(pts: Array, r: Array, parent: Node3D, sides := 9) -> void: Kit.inst(Kit.tube(pts, r, sides), mat, parent)
func pivot(p: Vector3, parent: Node3D) -> Node3D:
	var n := Node3D.new(); n.position = p; parent.add_child(n); return n

func _init(p: Plan) -> void: plan = p

func _ready() -> void:
	mat.albedo_color = Color(.014, .011, .012); mat.roughness = .5; mat.metallic_specular = .36; mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	body = pivot(Vector3.ZERO, self)
	part([Vector3(-.12, 1.3, 0), Vector3(0, 1.22, 0), Vector3(.12, 1.3, 0)], [.06, .1, .06], body)
	for s in [-1.0, 1.0]:
		var hip := pivot(Vector3(s * .1, 1.28, 0), body); legs.append(hip)
		part([Vector3.ZERO, Vector3(s * .035, -.3, .04), Vector3(s * .03, -.62, .08), Vector3(s * .02, -.95, .0), Vector3(s * .02, -1.25, -.03), Vector3(s * .025, -1.27, .17)], [.085, .06, .046, .042, .028, .012], hip)
	upper = pivot(Vector3(0, 1.26, 0), body)
	part([Vector3(0, -.06, 0), Vector3(0, .16, .01), Vector3(0, .42, .03), Vector3(0, .68, .06), Vector3(0, .86, .1), Vector3(0, .95, .12)], [Vector2(.13, .1), Vector2(.09, .075), Vector2(.17, .12), Vector2(.215, .13), Vector2(.16, .1), Vector2(.05, .05)], upper, 14)
	for i in 5:       # πλευρά
		for s in [-1.0, 1.0]: part([Vector3(s * .02, .34 + i * .085, .155), Vector3(s * .13, .37 + i * .085, .13), Vector3(s * .19, .41 + i * .085, .04)], [.008, .013, .006], upper, 5)
	for s in [-1.0, 1.0]:
		var sh := pivot(Vector3(s * .19, .84, .08), upper); arms.append(sh)
		part([Vector3.ZERO, Vector3(s * .1, -.07, 0), Vector3(s * .15, -.68, .03), Vector3(s * .11, -1.36, .16)], [.062, .05, .033, .024], sh)
		for f in 4:
			var x: float = s * .11 + (f - 1.5) * .026
			part([Vector3(s * .11, -1.35, .16), Vector3(x, -1.55, .19), Vector3(x + (f - 1.5) * .014, -1.76 - .03 * (f % 2), .24)], [.013, .009, .002], sh, 5)
	part([Vector3(0, .9, .1), Vector3(.015, 1.08, .17), Vector3(.04, 1.22, .24)], [.055, .036, .045], upper)
	head = pivot(Vector3(.05, 1.28, .27), upper); head.scale = Vector3.ONE * 1.12
	part([Vector3(0, -.23, .06), Vector3(.03, -.13, -.03), Vector3(.04, 0, -.06), Vector3(.03, .13, -.03), Vector3(0, .23, .06)], [.055, .045, .042, .045, .055], head, 18)
	var hole := Kit.mat("", .3, Color(.22, .13, .1))
	for y in [-.23, .23]:
		Kit.ball(Vector3(.105, .085, .08), Vector3(0, y, .09), mat, head, 24)
		for k in 7:
			var a := TAU * k / 6.0; var rr := 0.0 if k == 6 else .045
			Kit.ball(Vector3.ONE * .009, Vector3(cos(a) * rr, y + sin(a) * rr * .8, .168), hole, head, 6)
	# καλώδιο από τον σβέρκο ως το πάτωμα
	for q in [[upper, [Vector3(.05, 1.16, .2), Vector3(-.06, .95, -.22), Vector3(-.14, .45, -.3), Vector3(-.1, .0, -.24)]], [body, [Vector3(-.1, 1.26, -.24), Vector3(-.14, .8, -.4), Vector3(-.1, .3, -.5), Vector3(0, .05, -.7)]]]:
		var pts := []; var rad := []; var c0: Array = q[1]
		for i in 90:
			var k := i / 89.0 * 2.999; var sg := int(k)
			var c: Vector3 = c0[sg].cubic_interpolate(c0[sg + 1], c0[maxi(sg - 1, 0)], c0[mini(sg + 2, 3)], k - sg); var an := i * .95
			pts.append(c + Vector3(cos(an), sin(an) * .3, sin(an)) * .03); rad.append(.0085)
		part(pts, rad, q[0], 4)
	var hp := []; var hr := []
	for i in 13: hp.append(Vector3(cos(i * TAU / 6) * .03, .034 + sin(i * TAU / 6) * .03, (i / 12.0 - .5) * GAP * 1.12)); hr.append(.0085)
	cord.transform_format = MultiMesh.TRANSFORM_3D; cord.mesh = Kit.tube(hp, hr, 4, false); cord.instance_count = TRAIL; cord.visible_instance_count = 0
	cord_node = MultiMeshInstance3D.new(); cord_node.multimesh = cord; cord_node.material_override = mat; cord_node.top_level = true; cord_node.custom_aabb = AABB(Vector3(-5, -1, -5), Vector3(60, 5, 60)); add_child(cord_node)
	_layers(self); visible = false; rng.randomize()

func _layers(n: Node) -> void:
	if n is VisualInstance3D: n.layers = 1 << 12
	for c in n.get_children(): _layers(c)

func place(p: Vector3, m := "stand", facing := 0.0) -> void:
	position = p; mode = m; visible = m != "off"; rotation.y = facing; way.clear(); bend = 0; bend_to = 0; trail.clear()
	for i in TRAIL: trail.append(p - Vector3(sin(facing), 0, cos(facing)) * (.7 + i * GAP * .7) if i < 12 else p - Vector3(sin(facing), 0, cos(facing)) * (.7 + 12 * GAP * .7))
	_cord()

func hide_away() -> void: mode = "off"; visible = false; trail.clear(); cord.visible_instance_count = 0

## Πηγαίνει κάπου από τους διαδρόμους.
func go(p: Vector3, sp: float, m := "") -> void:
	target = p; speed = sp; way.clear()
	if m != "": mode = m
	var path := plan.path(plan.corridor_of(position), plan.corridor_of(p), true)
	for i in path.size():
		if i == 0 and path.size() > 1: continue
		way.append(Vector3(path[i].x * Plan.C, 0, path[i].y * Plan.C))
	if plan.room(p) == "." and not way.is_empty(): way[-1] = p

func hear(p: Vector3, loud: float) -> void:
	if not mode in ["roam", "hunt", "listen"] or deaf > 0: return
	if plan.dist(position, p) > loud * (1.0 + heat * .4): return
	if mode != "hunt": heard.emit()
	go(p, lerpf(3.05, 3.75, heat), "hunt")

func ring(p: Vector3) -> bool:
	if not mode in ["roam", "hunt", "listen", "stand", "ring"]: return false
	go(p, 2.5, "ring"); bend_to = 0; wait = 11.0; return true

func roam(player: Vector3, want := 9.0) -> void:
	if want < 15 and rng.randf() < heat and ahead.size() > 5:
		var q := Vector2i(ahead[rng.randi_range(4, mini(8, ahead.size() - 1))])
		if Plan.at(q) == ".": go(Plan.pos(q), 1.4 + heat * .6, "roam"); return
	var best := Vector3.ZERO; var bs := -1.0
	for i in 14:
		var c := Vector2i(rng.randi_range(1, 17), rng.randi_range(4, 14))
		if Plan.at(c) != ".": continue
		var p := Plan.pos(c); var dp := plan.dist(p, player); var s := rng.randf() * 6.0 - absf(dp - want) * .5 - (4.0 if dp < 5 else 0.0) - plan.dist(p, position) * .08
		if bs < -900 or s > bs or best == Vector3.ZERO: bs = s; best = p
	go(best if best != Vector3.ZERO else position, 1.4 + heat * .5, "roam")

func step(d: float, player: Vector3, moving: float, still_for: float) -> void:
	if mode == "off": return
	t += d; deaf = maxf(0, deaf - d)
	var to := player - position; to.y = 0; var dist := to.length(); var v := 0.0
	match mode:
		"listen":
			_face(to, d, 5.0); wait -= d; bend_to = 1.0 if dist < 2.0 else .25
			if dist < 2.3 and moving > .12 and wait < 5.0 and kill: caught.emit(); return
			if wait <= 0:
				bend_to = 0; deaf = 3.5
				if auto_roam: roam(player, 20.0)
				else: mode = "stand"
		"stand": pass
		_:
			v = _walk(d)
			if mode == "final":
				if dist < 1.0 and kill: caught.emit(); return
			elif mode == "hunt" or mode == "roam":
				if dist < 1.0 and still_for < .3 and mode == "hunt" and kill and plan.sees(position, player): caught.emit(); return
				if dist < 1.25 and deaf <= 0 and plan.sees(position, player): _listen(5.6)
				elif way.is_empty():
					if mode == "hunt": _listen(3.2)
					else:
						wait -= d
						if wait <= 0: wait = rng.randf_range(1.0, 3.5) * (1.0 - heat * .6); roam(player)
			elif mode == "ring" and way.is_empty():
				wait -= d; bend_to = .45
				if wait <= 0: bend_to = 0; roam(player)
	var keep := 1.75 if mode == "listen" else .8
	if dist < keep and mode != "script" and dist > .01: position -= to / dist * minf(keep - dist, d * 2.5 if mode == "listen" else 9.0)
	bend = lerpf(bend, bend_to, minf(1, d * 2.6)); _pose(d, v)

func _listen(s: float) -> void: mode = "listen"; way.clear(); wait = s

func _face(v: Vector3, d: float, k := 6.0) -> void:
	if v.length() > .05: rotation.y = lerp_angle(rotation.y, atan2(v.x, v.z), minf(1, d * k))

func _walk(d: float) -> float:
	if way.is_empty(): return 0.0
	var to: Vector3 = way[0] - position; to.y = 0; var l := to.length()
	if l < .12 or (way.size() > 1 and l < .5): way.pop_front(); return speed
	position += to / l * minf(speed * d, l); _face(to, d); stride += speed * d
	if stride > 1.05: stride = 0; stepped.emit()
	if trail.is_empty() or (trail[0] - _tail()).length() > GAP:
		trail.insert(0, _tail()); if trail.size() > TRAIL: trail.resize(TRAIL)
		_cord()
	return speed

func _tail() -> Vector3: return position - Vector3(sin(rotation.y), 0, cos(rotation.y)) * .7

func _cord() -> void:
	cord.visible_instance_count = maxi(0, trail.size() - 1)
	for i in trail.size() - 1:
		var a := trail[i]; var b := trail[i + 1]; var v := a - b
		if v.length() < .02: v = Vector3(0, 0, .1)
		var side := v.normalized().cross(Vector3.UP) * sin(i * .32 + 1.0) * .13 * minf(1.0, i / 8.0)
		cord.set_instance_transform(i, Transform3D(Basis.looking_at(v.normalized().rotated(Vector3.UP, cos(i * .32 + 1.0) * .28 * minf(1.0, i / 8.0))), (a + b) / 2 + side))

## Σπασμωδική κίνηση: η στάση αλλάζει λίγες φορές το δευτερόλεπτο.
func _pose(d: float, v: float) -> void:
	phase += d * v * 2.3; var p := floorf(phase * 3.0) / 3.0; var amp := .34 if v > 0 else 0.0
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		legs[i].rotation.x = lerpf(legs[i].rotation.x, sin(p) * amp * s, .5); arms[i].rotation.x = -sin(p) * .16 * s * (1.0 if v > 0 else 0.0) + sin(t * .9 + i) * .04 - bend * .75
		arms[i].rotation.z = s * bend * .22
	body.position.y = -absf(sin(p)) * .05 * (1.0 if v > 0 else 0.0)
	upper.rotation.x = .06 + bend * .92 + (sin(t * 23.0) * .012 if bend > .5 else 0.0)
	head.rotation = Vector3(-bend * .8, 1.25 - bend * .7, .3 + sin(t * .4) * .08 + bend * .5 * sin(t * .8) + (.45 if fmod(t, 3.7) < .1 else 0.0))
