class_name World
extends Node3D
## Χτίζει τον όροφο από το Plan: τοίχους, πόρτες, λάμπες, έπιπλα.
const C := Plan.C
const H := Plan.H
var plan: Plan
var lamps: Array = []          # {light, mat, halo, pos, base, flick, dead, path}
var room_lamps := {}           # δωμάτιο -> {light, mat, base, on}
var chunks: Array = []         # {node, pos, room}
var doors := {}                # δωμάτιο -> {pivot, open, target, label} (ασανσέρ: l, r)
var gates := {}                # ρολό -> {node, y, target}
var phones: Array = []         # {pos, cell, handset, light, ringing}
var rooms := {}                # δωμάτιο -> Node3D με τα έπιπλα
var window: MeshInstance3D
var win_mats := {}
var plate: StandardMaterial3D        # η πλάκα που διαβάζει το χέρι σου
var desk_phone: Node3D
const HANDSET := Vector3(-.1, 1.5, .1)   # το ακουστικό του τοίχου στη θέση του
var desk_light: StandardMaterial3D
var torch_item: Node3D
var key_item: Node3D
var breaker: Node3D
var sheets: Array = []
var wheels: Array = []
var washer_light: StandardMaterial3D
var ward_lamp: OmniLight3D
var power := "on"              # on, off, red
var t := 0.0
var eye := Vector3.ZERO
const LAYER := {".": 1, "L": 2, "D": 4, "A": 8, "I": 16, "G": 32, "W": 64, "K": 128, "E": 256}

func _init(p: Plan) -> void: plan = p

func _ready() -> void:
	_shell(); _doors(); _gates(); _phones(); _lamps(); _pipes(); _signs()
	for r in Plan.ROOMS: 
		rooms[r] = Node3D.new(); add_child(rooms[r])
	_office(); _pumps(); _laundry(); _infirmary(); _dorms(); _archive(); _generator(); _lift()
	for r in rooms: _layer(rooms[r], LAYER[r])

func _layer(n: Node, l: int) -> void:
	if n is VisualInstance3D and not n is Light3D: n.layers = l
	for c in n.get_children(): _layer(c, l)

# ---------------------------------------------------------------- κέλυφος
func _style(ch: String, c: Vector2i) -> Array:
	match ch:
		"L", "I": return ["tile", "tile", "ceil"]
		"W", "G": return ["conc", "conc", "conc"]
		"E": return ["door", "floor", "conc"]
		"K": return ["wall_red", "floor", "ceil"]
		"D": return ["wall_teal", "floor", "ceil"]
		"A": return ["wall_ochre", "floor", "ceil"]
	if c.y <= 5: return ["wall_green", "floor", "ceil"]
	if c.x >= 15: return ["wall_teal", "floor", "ceil"]
	if c.x <= 3: return ["wall_ochre", "floor", "ceil"]
	return ["wall_red", "floor", "ceil"]

func _shell() -> void:
	var mats := {}
	for n in ["tile", "conc", "door", "wall_red", "wall_teal", "wall_ochre", "wall_green", "floor", "ceil"]:
		var rough: float = {"tile": .45, "floor": .5, "conc": .85, "door": .5}.get(n, .82)
		mats[n] = Kit.mat(n, rough, Color.WHITE, 0.0, true)
	var wet := Kit.mat("conc", .16, Color(.62, .6, .58), 0.0, true); wet.metallic_specular = .7
	var tools := {}
	for y in Plan.MAP.size():
		for x in 19:
			var c := Vector2i(x, y); var ch := Plan.at(c)
			if ch == "#": continue
			var s := _style(ch, c); var o := Plan.pos(c)
			var ck := "%s|%d|%d" % [ch, x / 3, y / 3]
			if not tools.has(ck): tools[ck] = {}
			var walls := []
			for d: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]: walls.append(plan.edge(c, c + d))
			_slab(_tool(tools[ck], "wet" if ch == "W" else s[1]), o, false, walls)
			_slab(_tool(tools[ck], s[2] + "^"), o, true, walls)
			for i in 4:
				var e: String = walls[i]
				if e == "" or Plan.GATES.has(e): continue
				var yaw: float = [0.0, -PI / 2, PI, PI / 2][i]
				var st := _tool(tools[ck], s[0])
				if e == "#":
					if ch == "K" and c == Vector2i(11, 13) and i == 2: _wall(st, o, yaw, [[-1.3, -.8, 0, H], [.8, 1.3, 0, H], [-.8, .8, 0, 1.0], [-.8, .8, 2.0, H]])
					elif c == Vector2i(11, 14) and i == 0: _wall(st, o, yaw, [[-1.3, -.8, 0, H], [.8, 1.3, 0, H], [-.8, .8, 0, 1.0], [-.8, .8, 2.0, H]])
					else: _wall(st, o, yaw, [[-1.3, 1.3, 0, H]])
				else:
					var hw := Plan.HWE if e == "E" else Plan.HWD
					_wall(st, o, yaw, [[-1.3, -hw, 0, H], [hw, 1.3, 0, H], [-hw, hw, 2.25, H]])
	for ck in tools:
		var node := Node3D.new(); add_child(node); var ch: String = ck.split("|")[0]
		var box := AABB(); var first := true
		for m in tools[ck]:
			tools[ck][m].generate_tangents()
			var mi := Kit.inst(tools[ck][m].commit(), wet if m == "wet" else mats[m.trim_suffix("^")], node); mi.layers = LAYER[ch]
			if m.ends_with("^"): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			box = mi.get_aabb() if first else box.merge(mi.get_aabb()); first = false
		chunks.append({"node": node, "pos": box.get_center(), "room": ch})

func _tool(d: Dictionary, k: String) -> SurfaceTool:
	if not d.has(k): d[k] = SurfaceTool.new(); d[k].begin(Mesh.PRIMITIVE_TRIANGLES)
	return d[k]

func _grid(st: SurfaceTool, n: Vector3, nu: int, nv: int, f: Callable) -> void:
	for iv in nv:
		for iu in nu:
			for q in [[0, 0], [0, 1], [1, 0], [1, 0], [0, 1], [1, 1]]:
				var a: Array = f.call(float(iu + q[0]) / nu, float(iv + q[1]) / nv)
				st.set_normal(n); st.set_uv(a[1]); st.set_color(Color(a[2], a[2], a[2])); st.add_vertex(a[0])

func _slab(st: SurfaceTool, o: Vector3, top: bool, walls: Array) -> void:
	var w := walls.map(func(e): return e != "" and not Plan.GATES.has(e))
	_grid(st, Vector3.DOWN if top else Vector3.UP, 4, 4, func(u, v):
		var x: float = (u - .5) * C; var z: float = (v - .5) * C * (1.0 if top else -1.0)
		var a := 1.0
		if w[0]: a *= Kit.ao(z + C / 2)
		if w[2]: a *= Kit.ao(C / 2 - z)
		if w[1]: a *= Kit.ao(C / 2 - x)
		if w[3]: a *= Kit.ao(x + C / 2)
		var p := o + Vector3(x, H if top else 0.0, z)
		return [p, Vector2(p.x, p.z) / 2.4, a])

## Τοίχος στην πλευρά που δείχνει το yaw (0 = προς -z), κοιτάζει προς τα μέσα.
func _wall(st: SurfaceTool, o: Vector3, yaw: float, parts: Array) -> void:
	var b := Basis(Vector3.UP, yaw); var n := b * Vector3(0, 0, 1)
	for p in parts:
		var x0: float = p[0]; var x1: float = p[1]; var y0: float = p[2]; var y1: float = p[3]
		if x1 - x0 < .02 or y1 - y0 < .02: continue
		_grid(st, n, maxi(1, roundi((x1 - x0) / .65)), maxi(1, roundi((y1 - y0) / .6)), func(u, v):
			var x := lerpf(x0, x1, u); var y := lerpf(y1, y0, 1.0 - v)
			var w := o + b * Vector3(x, y, -C / 2)
			var along := w.dot(b * Vector3(1, 0, 0))
			return [w, Vector2(along / 3.9, 1.0 - y / H), Kit.ao(y) * lerpf(1.0, Kit.ao(H - y), .8)])

# ---------------------------------------------------------------- πόρτες, ρολά
func _side(d: String) -> Array:      # [σημείο στο κατώφλι, yaw που κοιτάζει προς τον διάδρομο]
	var a: Vector2i = Plan.DOORS[d][0]; var b: Vector2i = Plan.DOORS[d][1]
	var v := Vector3(b.x - a.x, 0, b.y - a.y)
	return [(Plan.pos(a) + Plan.pos(b)) / 2, atan2(v.x, v.z)]

func _doors() -> void:
	var leaf := Kit.mat("door", .5); var frame := Kit.mat("", .6, Color("1d1310")); var metal := Kit.mat("", .3, Color("9a8a70"), .8)
	var lift := Kit.mat("lift", 1.0, Color(.42, .45, .46), .45); lift.roughness_texture = Kit.tex("lift_r")
	for m: StandardMaterial3D in [leaf, lift]: m.uv1_scale = Vector3(3, 2, 1)      # κάθε όψη του κουτιού πιάνει το 1/3 × 1/2 της υφής
	for d in Plan.DOORS:
		var s := _side(d); var root := Node3D.new(); add_child(root); root.position = s[0]; root.rotation.y = s[1]
		var hw: float = Plan.HWE if d == "E" else Plan.HWD
		for x in [-hw - .03, hw + .03]: Kit.box(Vector3(.12, 2.3, .26), Vector3(x, 1.15, 0), frame, root)
		Kit.box(Vector3(hw * 2 + .2, .12, .26), Vector3(0, 2.3, 0), frame, root)
		var plate := Kit.box(Vector3(1.5, .3, .03), Vector3(0, 2.57, .015), Kit.mat("", .5, Color("1b1512")), root)
		var lab := Kit.text(Plan.ROOMS[d].name, Vector3(0, 2.57, .04), 0, 104, Color("e9d3ad"), root); lab.shaded = false; lab.modulate = Color(.62, .54, .42)
		if d == "E":
			var ll := Kit.box(Vector3(.8, 2.24, .06), Vector3(-.4, 1.12, 0), lift, root)
			var rr := Kit.box(Vector3(.8, 2.24, .06), Vector3(.4, 1.12, 0), ll.material_override, root)
			doors[d] = {"l": ll, "r": rr, "open": 0.0, "target": 0.0, "root": root}
		else:
			var pv := Node3D.new(); pv.position = Vector3(-hw, 0, -.02); root.add_child(pv)
			var b := Kit.box(Vector3(hw * 2, 2.24, .07), Vector3(hw, 1.12, 0), leaf, pv)
			for z in [-.07, .07]: Kit.box(Vector3(.16, .035, .05), Vector3(hw * 2 - .14, 1.03, z), metal, pv)
			doors[d] = {"pivot": pv, "open": 0.0, "target": 0.0, "root": root, "leaf": b}
		_layer(root, 1 | LAYER[d])

func set_door(d: String, open: bool) -> void:
	doors[d].target = 1.0 if open else 0.0; plan.door_open[d] = open

func snap_door(d: String, open: bool) -> void: set_door(d, open); doors[d].open = doors[d].target; _pose_door(d)

func _pose_door(d: String) -> void:
	var D: Dictionary = doors[d]
	if d == "E": D.l.position.x = -.4 - D.open * .78; D.r.position.x = .4 + D.open * .78
	else: D.pivot.rotation.y = D.open * 1.75

func _gates() -> void:
	var m := Kit.mat("conc", .5, Color(.75, .62, .5), .3)
	for g in Plan.GATES:
		var a: Vector2i = Plan.GATES[g][0]; var b: Vector2i = Plan.GATES[g][1]
		var n := Node3D.new(); add_child(n); n.position = (Plan.pos(a) + Plan.pos(b)) / 2; n.rotation.y = 0.0 if a.x == b.x else PI / 2
		for i in 12: Kit.box(Vector3(C, .235, .07 if i % 2 else .1), Vector3(0, .12 + i * .24, 0), m, n)
		for z in [-.08, .08]: Kit.text("ΚΛΕΙΣΤΟ", Vector3(0, 1.55, z), 0.0 if z > 0 else PI, 150, Color("8f2a1c"), n)
		gates[g] = {"node": n, "y": 0.0, "target": 0.0}
		set_gate(g, true, true)

func set_gate(g: String, open: bool, snap := false) -> void:
	gates[g].target = H if open else 0.0; plan.set_gate(g, open)
	if snap: gates[g].y = gates[g].target; gates[g].node.position.y = gates[g].y; gates[g].node.visible = not open

# ---------------------------------------------------------------- τηλέφωνα
func _phones() -> void:
	var black := Kit.mat("", .3, Color("120e0d"))
	for p in Plan.PHONES:
		var s := Vector3(p.s.x, 0, p.s.y); var n := Node3D.new(); add_child(n)
		n.position = Plan.pos(p.c) + s * (C / 2 - .06); n.rotation.y = atan2(-s.x, -s.z)
		Kit.box(Vector3(.3, .44, .12), Vector3(0, 1.48, 0), black, n)
		for i in 9: Kit.box(Vector3(.03, .025, .01), Vector3((i % 3 - 1) * .05 + .05, 1.5 - (i / 3) * .045, .065), Kit.mat("", .5, Color("b9ab90")), n)
		var hs := Node3D.new(); hs.position = HANDSET; n.add_child(hs); handset(hs, black, .85)
		var lm := Kit.glow(Color(.12, .02, .01)); Kit.ball(Vector3.ONE * .022, Vector3(.1, 1.64, .06), lm, n, 8)
		Kit.text(str(p.ext), Vector3(.05, 1.3, .066), 0, 34, Color("b9ab90"), n)
		phones.append({"pos": n.position + Vector3(0, 1.5, 0), "cell": p.c, "stand": Plan.pos(p.c) + s * .55, "side": s, "handset": hs, "led": lm, "ringing": 0.0, "ext": p.ext, "node": n})

static func handset(n: Node3D, m: Material, k := 1.0) -> void:
	Kit.inst(Kit.tube([Vector3(0, -.11, .02) * k, Vector3(0, -.05, -.015) * k, Vector3(0, .05, -.015) * k, Vector3(0, .11, .02) * k], [.022 * k, .02 * k, .02 * k, .022 * k], 8), m, n)
	for y in [-.12, .12]: Kit.ball(Vector3(.042, .036, .034) * k, Vector3(0, y, .03) * k, m, n, 10)

# ---------------------------------------------------------------- φώτα
func _lamps() -> void:
	var spots := []
	for x in [2, 5, 9, 13, 16]: spots.append(Vector2i(x, 4))
	for x in [3, 6, 9, 12, 15]: spots.append(Vector2i(x, 9))
	for x in [1, 4, 7, 9, 12, 15, 17]: spots.append(Vector2i(x, 14))
	for y in [7, 12]: spots.append(Vector2i(1, y)); spots.append(Vector2i(17, y))
	for y in [6, 11]: spots.append(Vector2i(9, y))
	var rng := RandomNumberGenerator.new(); rng.seed = 4
	for c: Vector2i in spots:
		var p := Plan.pos(c); var L := _lamp(p, Color(1, .70, .42), 5.4, 1, self)
		L.base = rng.randf_range(.65, 1.05); L.flick = rng.randf() < .25; L.path = plan.path(c, Vector2i(9, 14)).size()
		L.along = plan.edge(c, c + Vector2i(1, 0)) == ""
		if not L.along: L.box.rotation.y = PI / 2
		lamps.append(L)

func _lamp(p: Vector3, col: Color, rng: float, layer: int, parent: Node3D) -> Dictionary:
	var l := OmniLight3D.new(); l.light_color = col; l.omni_range = rng; l.omni_attenuation = 1.25; l.position = p + Vector3(0, H - .4, 0); l.light_cull_mask = layer | (1 << 12)
	l.light_specular = .6; parent.add_child(l)
	var m := Kit.glow(col); var b := Kit.box(Vector3(1.0, .06, .16), p + Vector3(0, H - .06, 0), m, parent); b.layers = layer
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hm := Kit.glow(col); hm.albedo_texture = Kit.tex("halo"); hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; hm.disable_fog = true
	var q := QuadMesh.new(); q.size = Vector2(2.0, 1.3); var h := Kit.inst(q, hm, parent, p + Vector3(0, H - .16, 0)); h.layers = layer; h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return {"light": l, "mat": m, "halo": hm, "hnode": h, "box": b, "pos": p, "base": 1.0, "flick": false, "dead": 0.0, "col": col, "path": 0}

func _room_lamp(r: String, c: Vector3, col: Color, e: float, rng := 7.5) -> void:
	var L := _lamp(c, col, rng, LAYER[r], rooms[r]); L.base = e; L.on = 1.0; room_lamps[r] = L

func _pipes() -> void:
	var m := Kit.mat("", .45, Color("3d322b"), .5); var rust := Kit.mat("", .6, Color("4b2a1a"), .3)
	for y in [4, 9, 14]:
		for seg in 4:
			var x := (1 + seg * 4 + 2) * C; var z: float = y * C
			for p in [[-1.02, 2.72, .075, m], [-.8, 2.8, .04, rust], [1.05, 2.76, .05, m]]:
				var c := Kit.cyl(p[2], 4 * C, Vector3(x, p[1], z + p[0]), p[3], self, Vector3(0, 0, PI / 2), 8); c.layers = 1; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [1, 9, 17]:
		for seg in 2:
			var c := Kit.cyl(.06, 5 * C, Vector3(x * C - 1.05, 2.74, (4 + seg * 5 + 2.5) * C), m, self, Vector3(PI / 2, 0, 0), 8); c.layers = 1; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# χαρτιά, σκουπίδια, σταγόνες
	var paper := Kit.mat("", .9, Color("9b917f")); var rng := RandomNumberGenerator.new(); rng.seed = 9
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var bm := BoxMesh.new(); bm.size = Vector3(.21, .004, .29); mm.mesh = bm; mm.instance_count = 90
	var i := 0
	while i < 90:
		var c := Vector2i(rng.randi_range(1, 17), rng.randi_range(4, 14))
		if Plan.at(c) != ".": continue
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Plan.pos(c) + Vector3(rng.randf_range(-1.1, 1.1), .004 + i * .00006, rng.randf_range(-1.1, 1.1)))); i += 1
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = paper; mi.layers = 1; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

func _signs() -> void:
	var board := Kit.mat("", .5, Color("17110f"))
	for s in [[Vector2i(9, 12), 0.0, "↑ ΙΑΤΡΕΙΟ   ↑ ΠΛΥΝΤΗΡΙΑ   ↑ ΚΟΙΤΩΝΕΣ"], [Vector2i(9, 10), 0.0, "← ΑΡΧΕΙΟ     ΓΕΝΝΗΤΡΙΑ →"], [Vector2i(9, 5), 0.0, "← ΠΛΥΝΤΗΡΙΑ     ΚΟΙΤΩΝΕΣ →"],
			[Vector2i(9, 5), PI, "ΑΣΑΝΣΕΡ ↑"], [Vector2i(9, 10), PI, "ΑΣΑΝΣΕΡ ↑"], [Vector2i(4, 14), -PI / 2, "ΑΝΤΛΙΕΣ ↑"], [Vector2i(4, 14), PI / 2, "ΑΣΑΝΣΕΡ ↑"], [Vector2i(14, 9), -PI / 2, "ΓΕΝΝΗΤΡΙΑ ↑"], [Vector2i(14, 14), PI / 2, "ΑΣΑΝΣΕΡ ↑"]]:
		var n := Node3D.new(); add_child(n); n.position = Plan.pos(s[0]) + Vector3(0, 2.42, 0); n.rotation.y = s[1]
		Kit.box(Vector3(2.0, .26, .03), Vector3.ZERO, board, n)
		var l := Kit.text(s[2], Vector3(0, 0, .02), 0, 62, Color(.62, .54, .42), n, false); l.font_size = 60
		_layer(n, 1)
	var no := Kit.text("ΜΗ ΣΗΚΩΝΕΤΕ\nΤΟ ΤΗΛΕΦΩΝΟ", Plan.pos(Vector2i(6, 14)) + Vector3(-.75, 1.75, C / 2 - .02), PI, 74, Color("6b1510"), self); no.layers = 1
	no = Kit.text("ΜΗΝ ΚΟΥΝΗΘΕΙΣ\nΟΤΑΝ ΑΚΟΥΕΙ", Plan.pos(Vector2i(9, 6)) + Vector3(C / 2 - .02, 1.75, 0), -PI / 2, 74, Color("6b1510"), self); no.layers = 1

# ---------------------------------------------------------------- δωμάτια
func solid(c: Vector3, sx: float, sz: float) -> void: plan.solids.append(Rect2(c.x - sx / 2, c.z - sz / 2, sx, sz))
func P(x: float, y: float) -> Vector3: return Vector3(x * C, 0, y * C)

func _office() -> void:
	var n: Node3D = rooms.K; var wood := Kit.mat("", .55, Color("4a2e1e")); var black := Kit.mat("", .3, Color("120e0d")); var cream := Kit.mat("", .5, Color("a3957a")); var steel := Kit.mat("", .4, Color("5c564e"), .5)
	var d := P(12, 11) + Vector3(0, 0, -.75)
	Kit.box(Vector3(2.4, .06, .85), d + Vector3(0, .78, 0), wood, n); for x in [-1.05, 1.05]: Kit.box(Vector3(.3, .76, .75), d + Vector3(x, .38, 0), wood, n)
	solid(d, 2.4, .9)
	# τηλεφωνικό κέντρο με υποδοχές και λαμπάκια
	Kit.box(Vector3(1.5, .85, .3), d + Vector3(-.1, 1.22, -.28), Kit.mat("", .45, Color("2b211b")), n)
	for i in 40: Kit.cyl(.016, .02, d + Vector3(-.72 + (i % 10) * .1, 1.02 + (i / 10) * .13, -.12), black if i % 3 else Kit.glow(Color(.85, .45, .12) if i % 7 else Color(.9, .12, .05)), n, Vector3(PI / 2, 0, 0), 8)
	for i in 4:
		var pts := []; var a := Vector3(-.62 + i * .2, 1.02 + (i % 3) * .13, -.1); var b := Vector3(-.42 + i * .24, 1.28 - (i % 2) * .13, -.1)
		for k in 9: pts.append(d + a.lerp(b, k / 8.0) + Vector3(0, -sin(k / 8.0 * PI) * .16, sin(k / 8.0 * PI) * .1))
		Kit.inst(Kit.tube(pts, [.008, .008, .008, .008, .008, .008, .008, .008, .008], 5), Kit.mat("", .5, [Color("7c2018"), Color("2d4a2f"), Color("8a6a20"), Color("23435a")][i]), n)
	desk_phone = Node3D.new(); desk_phone.position = d + Vector3(.35, .81, .2); n.add_child(desk_phone)
	Kit.inst(Kit.tube([Vector3(0, 0, 0), Vector3(0, .05, 0), Vector3(0, .1, -.03)], [Vector2(.13, .12), Vector2(.12, .11), Vector2(.09, .05)], 16), black, desk_phone)
	var hs := Node3D.new(); hs.name = "hs"; hs.position = Vector3(0, .125, -.03); hs.rotation = Vector3(-PI / 2, 0, PI / 2); desk_phone.add_child(hs); handset(hs, black, 1.05)
	desk_light = Kit.glow(Color(.15, .02, .01)); Kit.ball(Vector3.ONE * .016, Vector3(.08, .07, .09), desk_light, desk_phone, 8)
	torch_item = Node3D.new(); torch_item.position = d + Vector3(.8, .84, .15); n.add_child(torch_item)
	Kit.cyl(.03, .2, Vector3.ZERO, steel, torch_item, Vector3(0, 0, PI / 2), 10); Kit.cyl(.045, .07, Vector3(.13, 0, 0), black, torch_item, Vector3(0, 0, PI / 2), 12)
	Kit.box(Vector3(.07, .035, .2), Vector3(-.02, -.01, .17), black, torch_item)
	# λάμπα γραφείου, καφές, χαρτιά
	Kit.cyl(.09, .02, d + Vector3(-.85, .82, .1), black, n); Kit.cyl(.012, .4, d + Vector3(-.85, 1.0, .1), steel, n); Kit.cyl(.13, .13, d + Vector3(-.8, 1.22, .13), Kit.mat("", .4, Color("2f4a37")), n, Vector3(.5, 0, -.3), 16, .05)
	Kit.cyl(.04, .09, d + Vector3(-.35, .855, .25), cream, n)
	for i in 4: Kit.box(Vector3(.22, .004, .3), d + Vector3(-.45 + i * .06, .815 + i * .003, .18 - i * .03), cream, n).rotation.y = i * .23
	# καρέκλα
	var ch := P(12, 11) + Vector3(-.75, 0, .35); Kit.box(Vector3(.46, .06, .46), ch + Vector3(0, .47, 0), black, n); Kit.box(Vector3(.44, .5, .05), ch + Vector3(0, .82, .22), black, n); Kit.cyl(.03, .45, ch + Vector3(0, .24, 0), steel, n); Kit.box(Vector3(.5, .04, .5), ch + Vector3(0, .03, 0), steel, n); solid(ch, .4, .4)
	# ντουλάπια
	for i in 3:
		var q := P(13, 11) + Vector3(1.0, 0, -.3 + i * .62); Kit.box(Vector3(.5, 1.35, .58), q + Vector3(0, .675, 0), steel, n)
		for k in 3: Kit.box(Vector3(.02, .03, .2), q + Vector3(-.26, .35 + k * .42, 0), black, n)
	solid(P(13, 11) + Vector3(1.0, 0, .32), .5, 1.9)
	Kit.box(Vector3(.02, .9, 1.3), P(11, 12) + Vector3(-1.28, 1.6, 0), Kit.mat("", .8, Color("6e5a41")), n)
	for i in 7: Kit.box(Vector3(.01, .24, .17), P(11, 12) + Vector3(-1.262, 1.42 + (i % 2) * .34, -.5 + i * .16), cream, n).rotation.x = (i % 3 - 1) * .07
	# παράθυρο και κουμπί ασανσέρ
	win_mats = {"dark": Kit.mat("", .2, Color("151512")), "lit": Kit.glow(Color(.9, .9, .9)), "who": Kit.glow(Color(.9, .9, .9))}
	win_mats.lit.albedo_texture = Kit.tex("window_lit"); win_mats.who.albedo_texture = Kit.tex("window_who")
	window = Kit.box(Vector3(1.6, 1.0, .03), Vector3(11 * C, 1.5, 13.5 * C), win_mats.dark, self); window.layers = 1 | 128
	for x in [-.8, 0.0, .8]: Kit.box(Vector3(.05, 1.0, .08), Vector3(11 * C + x, 1.5, 13.5 * C), black, self).layers = 1 | 128
	var dl := OmniLight3D.new(); dl.light_color = Color(1, .78, .5); dl.light_energy = 1.5; dl.omni_range = 2.6; dl.position = d + Vector3(-.62, 1.15, .22); dl.light_cull_mask = LAYER.K | (1 << 12); n.add_child(dl)
	_room_lamp("K", P(12, 12), Color(1, .74, .48), 1.0)

func _pumps() -> void:
	var n: Node3D = rooms.W; var iron := Kit.mat("conc", .4, Color(.4, .5, .45), .5); var rust := Kit.mat("", .55, Color("5a2f1c"), .3); var pipe := Kit.mat("", .4, Color("4a4a42"), .6)
	for i in 2:
		var c := P(4.1, 11.35 + i * 1.3); Kit.box(Vector3(1.9, .3, 1.1), c + Vector3(0, .15, 0), Kit.mat("conc", .9), n); Kit.cyl(.42, 1.3, c + Vector3(-.1, .78, 0), iron, n, Vector3(0, 0, PI / 2), 20); Kit.cyl(.5, .1, c + Vector3(-.75, .78, 0), rust, n, Vector3(0, 0, PI / 2), 20)
		var w := Node3D.new(); w.position = c + Vector3(-.85, .78, 0); n.add_child(w); var tm := TorusMesh.new(); tm.inner_radius = .3; tm.outer_radius = .37; tm.rings = 24; tm.ring_segments = 8
		Kit.inst(tm, rust, w).rotation.z = PI / 2; for k in 3: Kit.box(Vector3(.04, .66, .05), Vector3.ZERO, rust, w).rotation.x = k * PI / 3
		wheels.append(w); solid(c, 2.0, 1.15)
		Kit.cyl(.14, 2.2, c + Vector3(.5, 1.9, 0), pipe, n)
	for x in 5: Kit.cyl(.09 + .05 * (x % 2), 7.8, P(2.7 + x * .55, 12) + Vector3(0, 2.6 - .1 * (x % 3), 0), pipe if x % 3 else rust, n, Vector3(PI / 2, 0, 0), 10)
	for i in 5: Kit.cyl(.08, 2.9, P(5.38, 10.7 + i * .5) + Vector3(0, 1.45, 0), pipe if i % 2 else rust, n, Vector3.ZERO, 10)
	_room_lamp("W", P(3, 12), Color(.75, .95, .62), .8, 8.0)

func _laundry() -> void:
	var n: Node3D = rooms.L; var white := Kit.mat("", .35, Color("a5a498")); var dark := Kit.mat("", .15, Color("0c0f10"), .3)
	for i in 5:
		var c := P(.72 + i * .36, 1) + Vector3(0, 0, -.88); c.x = P(1, 1).x - .75 + i * .82
		Kit.box(Vector3(.76, .95, .72), c + Vector3(0, .475, 0), white, n); var tm := TorusMesh.new(); tm.inner_radius = .2; tm.outer_radius = .27; tm.rings = 24; tm.ring_segments = 8
		Kit.inst(tm, Kit.mat("", .3, Color("6b6a62"), .7), n, c + Vector3(0, .5, .37)).rotation.x = PI / 2
		var gm: StandardMaterial3D = dark
		if i == 2: washer_light = Kit.glow(Color(.7, .42, .15)); gm = washer_light
		Kit.cyl(.2, .02, c + Vector3(0, .5, .37), gm, n, Vector3(PI / 2, 0, 0), 24)
	solid(P(1, 1) + Vector3(.9, 0, -.88), 4.1, .8)
	# σεντόνια σε σειρές
	var cloth := ShaderMaterial.new(); var sh := Shader.new()
	sh.code = "shader_type spatial; render_mode cull_disabled; uniform sampler2D tex:source_color,filter_linear_mipmap,repeat_enable; uniform sampler2D nrm:hint_normal,repeat_enable; instance uniform float push=0.0; void vertex(){ float k=1.0-UV.y; k=UV.y; float w=sin(VERTEX.x*3.1+TIME*.7+NODE_POSITION_WORLD.x)*.045+sin(VERTEX.x*7.0-TIME*.4)*.02; VERTEX.z+=w*k+push*k*exp(-VERTEX.x*VERTEX.x*3.0); } void fragment(){ ALBEDO=texture(tex,UV*vec2(1.0,1.0)).rgb*.95; NORMAL_MAP=texture(nrm,UV).rgb; ROUGHNESS=.95; BACKLIGHT=vec3(.22,.18,.14); }"
	cloth.shader = sh; cloth.set_shader_parameter("tex", Kit.tex("cloth")); cloth.set_shader_parameter("nrm", Kit.tex("cloth_n"))
	for row in 3:
		for k in 5:
			if (row == 0 and k == 2) or (row == 1 and k == 4) or (row == 2 and k == 1): continue
			var q := QuadMesh.new(); q.size = Vector2(1.9, 1.95); q.subdivide_width = 12; q.subdivide_depth = 8
			var c := P(.95 + k * .96, 3.0 - row * .62) + Vector3(.1 * (row % 2), 0, -.15); var m := Kit.inst(q, cloth, n, c + Vector3(0, 1.35, 0)); sheets.append(m); solid(c, 1.75, .06)
		Kit.cyl(.008, 5 * C, P(3, 3.0 - row * .62) + Vector3(0, 2.33, -.15), dark, n, Vector3(0, 0, PI / 2), 5)
	_room_lamp("L", P(3, 2), Color(1, .86, .62), .75, 9.0)

func _infirmary() -> void:
	var n: Node3D = rooms.I; var steel := Kit.mat("", .35, Color("7d7f78"), .6); var bed := Kit.mat("cloth", .9, Color(.8, .85, .8)); var white := Kit.mat("", .4, Color("9da194"))
	for i in 2:
		var c := P(12, 6.1 + i * 1.55) + Vector3(.25, 0, 0); Kit.box(Vector3(1.9, .16, .8), c + Vector3(0, .62, 0), bed, n); Kit.box(Vector3(.35, .1, .6), c + Vector3(.7, .74, 0), white, n)
		for x in [-.9, .9]: for z in [-.35, .35]: Kit.cyl(.018, .9 if x > 0 else .62, c + Vector3(x, .45 if x > 0 else .31, z), steel, n, Vector3.ZERO, 6)
		solid(c, 1.95, .85)
	var d := P(11, 6) + Vector3(-.3, 0, -.75); Kit.box(Vector3(1.5, .05, .7), d + Vector3(0, .76, 0), white, n); for x in [-.65, .65]: Kit.box(Vector3(.05, .75, .6), d + Vector3(x, .37, 0), steel, n)
	solid(d, 1.5, .75)
	key_item = Node3D.new(); key_item.position = d + Vector3(.3, .8, .12); n.add_child(key_item); var brass := Kit.mat("", .25, Color("c99a3c"), .8)
	var tm := TorusMesh.new(); tm.inner_radius = .02; tm.outer_radius = .035; Kit.inst(tm, brass, key_item); Kit.box(Vector3(.1, .012, .016), Vector3(.08, 0, 0), brass, key_item); Kit.box(Vector3(.012, .012, .035), Vector3(.12, 0, .015), brass, key_item); Kit.box(Vector3(.08, .006, .05), Vector3(-.07, -.005, 0), Kit.mat("", .8, Color("7c2018")), key_item)
	Kit.box(Vector3(.24, .012, .32), d + Vector3(-.25, .795, .05), Kit.mat("", .8, Color("a78a55")), n); Kit.box(Vector3(.21, .006, .29), d + Vector3(-.24, .805, .05), Kit.mat("", .9, Color("cfc4a8")), n).rotation.y = .1
	var cab := P(10, 8) + Vector3(-.3, 0, .98); Kit.box(Vector3(1.5, 1.8, .4), cab + Vector3(0, .9, 0), white, n); Kit.box(Vector3(1.3, .8, .02), cab + Vector3(0, 1.25, -.2), Kit.mat("", .1, Color("1a2321"), .2), n); solid(cab, 1.5, .5)
	for i in 8: Kit.cyl(.035, .1, cab + Vector3(-.5 + i * .14, 1.86, 0), Kit.mat("", .2, [Color("5c2a18"), Color("31453a"), Color("80764f")][i % 3]), n, Vector3.ZERO, 8)
	Kit.box(Vector3(.5, .9, .02), P(11, 8) + Vector3(0, 1.6, 1.28), white, n); Kit.text("Α\nΚ Ο\nΥ Ε Ι\nΣ Ε Α Κ\nΟΥΕΙΣΕ", P(11, 8) + Vector3(0, 1.6, 1.265), PI, 60, Color("14100e"), n)
	_room_lamp("I", P(11, 7), Color(.86, 1, .86), .95, 7.5)

func _dorms() -> void:
	var n: Node3D = rooms.D; var steel := Kit.mat("", .45, Color("4d5450"), .5); var bed := Kit.mat("cloth", .95, Color(.6, .62, .55))
	for i in 5:
		var c := P(10, 1) + Vector3(-.55 + i * 2.62, 0, -.1); if i == 4: c.x -= .1
		for h in [.42, 1.5]: Kit.box(Vector3(.9, .14, 2.0), c + Vector3(0, h, 0), bed, n); Kit.box(Vector3(.5, .09, .32), c + Vector3(0, h + .11, -.75), Kit.mat("cloth", .9), n)
		for x in [-.45, .45]: for z in [-1.0, 1.0]: Kit.cyl(.025, 1.95, c + Vector3(x, .97, z), steel, n, Vector3.ZERO, 6)
		solid(c, .95, 2.05)
	for i in 7:
		var c := P(13.2, 3) + Vector3(i * .55, 0, 1.0); if c.x > P(14, 0).x + 1.1: continue
		Kit.box(Vector3(.5, 1.9, .5), c + Vector3(0, .95, 0), steel, n); Kit.text(str(12 + i), c + Vector3(0, 1.6, -.26), PI, 50, Color("b9ab90"), n)
	solid(P(13.2, 3) + Vector3(1.1, 0, 1.0), 2.8, .55)
	_room_lamp("D", P(12, 2), Color(.7, .85, 1), .55, 9.0)

func _archive() -> void:
	var n: Node3D = rooms.A; var steel := Kit.mat("", .5, Color("3b3530"), .4); var box := Kit.mat("carton", .95); var rng := RandomNumberGenerator.new(); rng.seed = 3
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = false; var bm := BoxMesh.new(); bm.size = Vector3(.42, .3, .36); mm.mesh = bm; var tf := []
	for s in 5:
		var c := P(1.75 + s * 1.05, 6.85) + Vector3(.1, 0, 0)
		if s == 2: c = P(1.75 + s * 1.05, 6.55) + Vector3(.1, 0, 0)
		var lz := 4.4 if s != 2 else 2.8
		for h in [.1, .65, 1.2, 1.75, 2.3]: Kit.box(Vector3(.5, .03, lz), c + Vector3(0, h, 0), steel, n)
		for z in [-lz / 2, 0.0, lz / 2]: for x in [-.24, .24]: Kit.box(Vector3(.04, 2.35, .04), c + Vector3(x, 1.17, z), steel, n)
		for h in 4:
			var z := -lz / 2 + .3
			while z < lz / 2 - .15:
				if rng.randf() < .8: tf.append(Transform3D(Basis(Vector3.UP, PI / 2 + rng.randf_range(-.12, .12)), c + Vector3(rng.randf_range(-.03, .03), .27 + h * .55, z)))
				z += .45
		solid(c, .55, lz)
	mm.instance_count = tf.size(); for i in tf.size(): mm.set_instance_transform(i, tf[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = box; n.add_child(mi)
	var d := P(5.75, 8.05) + Vector3(.2, 0, .55); Kit.box(Vector3(.9, .05, .6), d + Vector3(0, .76, 0), Kit.mat("", .55, Color("4a2e1e")), n); for x in [-.4, .4]: Kit.box(Vector3(.05, .75, .5), d + Vector3(x, .37, 0), steel, n)
	Kit.box(Vector3(.26, .012, .34), d + Vector3(0, .795, 0), Kit.mat("", .8, Color("8f2a1c")), n); Kit.box(Vector3(.21, .006, .29), d + Vector3(.01, .806, 0), Kit.mat("", .9, Color("cfc4a8")), n); solid(d, .9, .6)
	_room_lamp("A", P(4, 7.8), Color(1, .66, .36), .5, 7.0)

func _generator() -> void:
	var n: Node3D = rooms.G; var iron := Kit.mat("conc", .4, Color(.55, .4, .28), .5); var black := Kit.mat("", .3, Color("120e0d")); var steel := Kit.mat("", .4, Color("5c564e"), .5)
	var c := P(14.3, 7.5); var green := Kit.mat("", .55, Color("3c4a40"), .2); var dark := Kit.mat("", .6, Color("211d1a"), .3); solid(c, 1.9, 3.5); var face := c.x + .62
	Kit.box(Vector3(1.7, .18, 3.4), c + Vector3(0, .14, 0), dark, n); Kit.box(Vector3(1.05, .75, 1.9), c + Vector3(0, .62, -.55), green, n); Kit.box(Vector3(1.15, .07, 1.95), c + Vector3(0, 1.02, -.55), dark, n)
	for q in 5:       # κύλινδροι με σωλήνες εξάτμισης προς το μέρος σου
		var z := c.z - 1.3 + q * .38; Kit.cyl(.13, .34, Vector3(c.x, 1.2, z), steel, n, Vector3.ZERO, 14); Kit.cyl(.155, .05, Vector3(c.x, 1.38, z), dark, n, Vector3.ZERO, 14)
		Kit.inst(Kit.tube([Vector3(c.x + .1, 1.24, z), Vector3(c.x + .42, 1.24, z), Vector3(c.x + .56, 1.36, z), Vector3(c.x + .56, 1.55, z)], [.05, .05, .05, .05], 9), iron, n); Kit.box(Vector3(.03, .5, .26), Vector3(c.x + .535, .62, z), dark, n)
	Kit.cyl(.09, 1.95, Vector3(c.x + .56, 1.58, c.z - .55), iron, n, Vector3(PI / 2, 0, 0), 12); Kit.cyl(.10, 1.3, Vector3(c.x + .56, 2.2, c.z - 1.4), iron, n)
	Kit.cyl(.52, .95, c + Vector3(0, .78, 1.0), green, n, Vector3(PI / 2, 0, 0), 26); for q in 9: Kit.cyl(.56, .035, c + Vector3(0, .78, .62 + q * .095), dark, n, Vector3(PI / 2, 0, 0), 26)
	Kit.cyl(.14, .3, c + Vector3(0, .78, 1.6), steel, n, Vector3(PI / 2, 0, 0), 14)
	Kit.box(Vector3(.3, .5, .62), Vector3(face - .05, 1.42, c.z + 1.0), green, n); for q in 3: Kit.cyl(.075, .02, Vector3(face + .105, 1.5, c.z + .8 + q * .2), Kit.glow(Color(.85, .55, .25) if q < 2 else Color(.7, .1, .05)), n, Vector3(0, 0, PI / 2), 18); Kit.box(Vector3(.012, .055, .008), Vector3(face + .12, 1.515, c.z + .8 + q * .2), dark, n)
	Kit.text("ΓΕΝΝΗΤΡΙΑ 400V", Vector3(face + .105, 1.28, c.z + 1.0), PI / 2, 40, Color("d9c7a4"), n)
	var p := P(16, 8) + Vector3(-.4, 0, 1.22); Kit.box(Vector3(1.0, 1.3, .16), p + Vector3(0, 1.35, 0), steel, n); Kit.text("ΓΕΝΙΚΟΣ", p + Vector3(0, 1.88, -.085), PI, 60, Color("d9c7a4"), n)
	breaker = Node3D.new(); breaker.position = p + Vector3(0, 1.3, -.1); n.add_child(breaker); Kit.cyl(.025, .36, Vector3(0, -.16, -.08), Kit.mat("", .4, Color("8f1f14")), breaker, Vector3(.35, 0, 0), 8); Kit.ball(Vector3.ONE * .05, Vector3(0, -.34, -.14), Kit.mat("", .3, Color("8f1f14")), breaker, 10)
	_room_lamp("G", P(15.5, 7.3), Color(1, .16, .08), 0.9, 7.5)

func _lift() -> void:
	var n: Node3D = rooms.E; var steel := Kit.mat("", .3, Color("7a7468"), .7)
	Kit.cyl(.025, 2.2, P(9, 15) + Vector3(0, .95, 1.2), steel, n, Vector3(0, 0, PI / 2), 8)
	_room_lamp("E", P(9, 15), Color(1, .9, .72), 1.3, 5.0); room_lamps.E.light.light_cull_mask |= 1
	var bp := Vector3(9 * C + 1.06, 1.3, 14.5 * C - .05); var st := Kit.mat("", .4, Color("5c564e"), .5); Kit.box(Vector3(.36, .52, .07), bp, st, self); plate = Kit.glow(Color(.5, .12, .05))
	Kit.box(Vector3(.27, .34, .02), bp + Vector3(0, -.04, -.035), plate, self); var blk := Kit.glow(Color(.03, .02, .02))
	Kit.box(Vector3(.1, .1, .012), bp + Vector3(0, -.1, -.044), blk, self); for f in 4: Kit.box(Vector3(.018, .1 - absf(f - 1.4) * .012, .012), bp + Vector3(-.036 + f * .024, -.0, -.044), blk, self)
	Kit.box(Vector3(.016, .07, .012), bp + Vector3(.07, -.08, -.044), blk, self).rotation.z = -.6; Kit.text("ΧΕΡΙ", bp + Vector3(0, .185, -.04), PI, 44, Color("d9c7a4"), self)
	ward_lamp = OmniLight3D.new(); ward_lamp.light_color = Color(1, .66, .34); ward_lamp.light_energy = 0.0; ward_lamp.omni_range = 4.6; ward_lamp.position = Vector3(11 * C, 1.6, 13.5 * C + .7); ward_lamp.light_cull_mask = 1 | (1 << 12); add_child(ward_lamp)

func set_window(k: String) -> void:
	window.material_override = win_mats[k]

## Ένα κόκκινο φως ασφαλείας πάνω από το ασανσέρ, για την τελευταία σκηνή.
func lift_glow(on: bool) -> void:
	ward_lamp.position = Vector3(9 * C, 2.2, 13.65 * C); ward_lamp.light_color = Color(1, .3, .16); ward_lamp.light_energy = 2.2 if on else 0.0; ward_lamp.omni_range = 4.0

func ring(i: int, secs := 9.0) -> void: phones[i].ringing = secs

# ---------------------------------------------------------------- κάθε καρέ
func step(d: float, player: Vector3) -> void:
	t += d; eye = player; var here := plan.room(player)
	for i in lamps.size():
		var L: Dictionary = lamps[i]; var near = (L.pos - player).length_squared() < 330.0
		var on: float = L.base * (1.0 - L.dead)
		if power == "off": on = 0.0
		if L.flick and (fmod(t * 1.3 + i, 4.1) < .3 or fmod(t + i * 2.0, 7.0) < .12): on *= .12
		var col: Color = L.col
		if power == "red":
			col = Color(1, .1, .05); on = .3 + .8 * pow(maxf(0, sin(t * 4.5 + L.path * .8)), 3.0)
		L.light.visible = near and on > .02; L.light.light_color = col; L.light.light_energy = on * 1.35
		L.mat.albedo_color = Color(col.r, col.g * 1.15, col.b * 1.3) * maxf(on, .03); L.halo.albedo_color = col * on * .5; L.hnode.visible = near and on > .05
	for r in room_lamps:
		var L: Dictionary = room_lamps[r]; var vis: bool = here == r or doors[r].open > .02
		var on: float = L.base * L.on
		if power != "on" and r != "E" and r != "G": on = 0.0
		if r in ["I", "D", "A"] and fmod(t * 1.1 + r.unicode_at(0), 5.3) < .16: on *= .2
		L.light.visible = vis and on > .02; L.light.light_energy = on * 1.35; L.mat.albedo_color = L.col * maxf(on, .03); L.halo.albedo_color = L.col * on * .5; rooms[r].visible = vis
	for c in chunks:
		var dv: float = Vector2(c.pos.x - player.x, c.pos.z - player.z).length()
		c.node.visible = dv < 27.0 and (c.room == "." or c.room == here or doors[c.room].open > .02)
	for r in doors:
		var D: Dictionary = doors[r]
		if D.open != D.target: D.open = move_toward(D.open, D.target, d / (1.7 if r == "E" else .75)); _pose_door(r)
	for g in gates:
		var G: Dictionary = gates[g]
		if G.y != G.target: G.y = move_toward(G.y, G.target, d * (1.1 if G.target > 0 else 5.0)); G.node.position.y = G.y; G.node.visible = G.y < H - .05
	for p in phones:
		p.ringing = maxf(0.0, p.ringing - d); var r: bool = p.ringing > 0 and fmod(p.ringing, 2.0) > .8
		p.led.albedo_color = Color(1, .15, .05) if r and fmod(t, .12) < .06 else Color(.12, .02, .01); p.handset.rotation.z = randf_range(-.08, .08) if r else 0.0
	for w in wheels: w.rotation.x += d * 1.4
