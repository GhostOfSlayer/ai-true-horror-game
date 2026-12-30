class_name World
extends Node3D
## Χτίζει τον όροφο από το Plan: τοίχους, πόρτες, λάμπες, έπιπλα.
const C := Plan.C
const H := Plan.H
var plan: Plan
var lamps: Array = []          # {light, mat, halo, pos, base, flick, dead, path}
var room_lamps := {}           # δωμάτιο -> {light, mat, base, on}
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
var washer_light: StandardMaterial3D
var ward_lamp: OmniLight3D
var power := "on"              # on, off, red
var t := 0.0
var eye := Vector3.ZERO
var level: Level
const MARK := {"vN": Color(.10, 1.0, .32), "vE": Color(.35, .70, 1.0), "vW": Color(1.0, .52, .16), "vS": Color(1.0, .10, .05)}
const ROOM := {"K": 1.0, "L": 1.0, "D": 1.0, "A": 1.0, "I": 1.0, "G": 1.0, "W": 1.0, "E": .8}      # ένταση του ψημένου φωτός ανά δωμάτιο
const LAYER := {".": 1, "L": 2, "D": 4, "A": 8, "I": 16, "G": 32, "W": 64, "K": 128, "E": 256}

func _init(p: Plan) -> void: plan = p

func _ready() -> void:
	level = Level.new(); add_child(level); plan.solids.append_array(level.solids); _doors(); _gates(); _phones(); _lamps(); _signs()
	for r in Plan.ROOMS: 
		rooms[r] = Node3D.new(); add_child(rooms[r])
	_office(); _pumps(); _laundry(); _infirmary(); _dorms(); _archive(); _generator(); _lift()
	for r in rooms: _layer(rooms[r], LAYER[r])

func _layer(n: Node, l: int) -> void:
	if n is VisualInstance3D and not n is Light3D: n.layers = l
	for c in n.get_children(): _layer(c, l)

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
		var p := Plan.pos(c); var L := _lamp(p, Color(.86, 1, .74) if c.y <= 5 else Color(.70, .88, 1) if c.x >= 15 else Color(1, .72, .42) if c.x <= 3 else Color(1, .84, .64), 5.4, 1, self)
		L.base = rng.randf_range(.65, 1.05); L.flick = rng.randf() < .25; L.path = plan.path(c, Vector2i(9, 14)).size()
		L.along = plan.edge(c, c + Vector2i(1, 0)) == ""
		if not L.along: L.box.rotation.y = PI / 2
		L.box.visible = false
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
	var L := _lamp(c, col, rng, LAYER[r], rooms[r]); L.box.visible = false; L.base = e; L.on = 1.0; room_lamps[r] = L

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
	var n: Node3D = rooms.K; var black := Kit.mat("", .3, Color("120e0d")); var steel := Kit.mat("", .4, Color("5c564e"), .5); var d := P(12, 11) + Vector3(0, 0, -.75)
	desk_phone = Node3D.new(); desk_phone.position = d + Vector3(.35, .81, .2); n.add_child(desk_phone)
	Kit.inst(Kit.tube([Vector3(0, 0, 0), Vector3(0, .05, 0), Vector3(0, .1, -.03)], [Vector2(.13, .12), Vector2(.12, .11), Vector2(.09, .05)], 16), black, desk_phone)
	var hs := Node3D.new(); hs.name = "hs"; hs.position = Vector3(0, .125, -.03); hs.rotation = Vector3(-PI / 2, 0, PI / 2); desk_phone.add_child(hs); handset(hs, black, 1.05)
	desk_light = Kit.glow(Color(.15, .02, .01)); Kit.ball(Vector3.ONE * .016, Vector3(.08, .07, .09), desk_light, desk_phone, 8)
	torch_item = Node3D.new(); torch_item.position = d + Vector3(.8, .84, .15); n.add_child(torch_item)
	Kit.cyl(.03, .2, Vector3.ZERO, steel, torch_item, Vector3(0, 0, PI / 2), 10); Kit.cyl(.045, .07, Vector3(.13, 0, 0), black, torch_item, Vector3(0, 0, PI / 2), 12)
	Kit.box(Vector3(.07, .035, .2), Vector3(-.02, -.01, .17), black, torch_item)
	# παράθυρο και κουμπί ασανσέρ
	win_mats = {"dark": Kit.mat("", .2, Color("151512")), "lit": Kit.glow(Color(.9, .9, .9)), "who": Kit.glow(Color(.9, .9, .9))}
	win_mats.lit.albedo_texture = Kit.tex("window_lit"); win_mats.who.albedo_texture = Kit.tex("window_who")
	window = Kit.box(Vector3(1.6, 1.0, .03), Vector3(11 * C, 1.5, 13.5 * C), win_mats.dark, self); window.layers = 1 | 128
	for x in [0.0]: Kit.box(Vector3(.04, 1.0, .06), Vector3(11 * C + x, 1.5, 13.5 * C), black, self).layers = 1 | 128
	var dl := OmniLight3D.new(); dl.light_color = Color(1, .78, .5); dl.light_energy = 1.5; dl.omni_range = 2.6; dl.position = d + Vector3(-.56, 1.12, .2); dl.light_cull_mask = LAYER.K | (1 << 12); n.add_child(dl)
	_room_lamp("K", P(12, 12), Color(1, .74, .48), 1.0)

func _pumps() -> void:
	_room_lamp("W", P(3, 12), Color(.75, .95, .62), .8, 8.0)

func _laundry() -> void:
	var n: Node3D = rooms.L; var dark := Kit.mat("", .15, Color("0c0f10"), .3)
	washer_light = Kit.glow(Color(.7, .42, .15)); Kit.cyl(.2, .02, Vector3(P(1, 1).x - .75 + 2 * .82, .5, P(1, 1).z - .88 + .345), washer_light, n, Vector3(PI / 2, 0, 0), 24)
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
	var n: Node3D = rooms.I; var d := P(11, 6) + Vector3(-.3, 0, -.75)
	key_item = Node3D.new(); key_item.position = d + Vector3(.3, .8, .12); n.add_child(key_item); var brass := Kit.mat("", .25, Color("c99a3c"), .8)
	var tm := TorusMesh.new(); tm.inner_radius = .02; tm.outer_radius = .035; Kit.inst(tm, brass, key_item); Kit.box(Vector3(.1, .012, .016), Vector3(.08, 0, 0), brass, key_item); Kit.box(Vector3(.012, .012, .035), Vector3(.12, 0, .015), brass, key_item); Kit.box(Vector3(.08, .006, .05), Vector3(-.07, -.005, 0), Kit.mat("", .8, Color("7c2018")), key_item)
	Kit.text("Α\nΚ Ο\nΥ Ε Ι\nΣ Ε Α Κ\nΟΥΕΙΣΕ", P(11, 8) + Vector3(0, 1.6, 1.265), PI, 60, Color("14100e"), n)
	_room_lamp("I", P(11, 7), Color(.86, 1, .86), .95, 7.5)

func _dorms() -> void:
	for i in 5: Kit.text(str(12 + i), P(13.2, 3) + Vector3(i * .55, 1.6, .74), PI, 50, Color("b9ab90"), rooms.D)
	_room_lamp("D", P(12, 2), Color(.7, .85, 1), .55, 9.0)

func _archive() -> void:
	_room_lamp("A", P(4, 7.8), Color(1, .66, .36), .5, 7.0)

func _generator() -> void:
	var n: Node3D = rooms.G; var c := P(14.3, 7.5)
	Kit.text("ΓΕΝΝΗΤΡΙΑ 400V", Vector3(c.x + .705, 1.34, c.z + 1.0), PI / 2, 40, Color("d9c7a4"), n)
	var p := P(16, 8) + Vector3(-.4, 0, 1.22); Kit.text("ΓΕΝΙΚΟΣ", p + Vector3(0, 1.88, -.10), PI, 60, Color("d9c7a4"), n)
	breaker = Node3D.new(); breaker.position = p + Vector3(0, 1.3, -.1); n.add_child(breaker); Kit.cyl(.025, .36, Vector3(0, -.16, -.08), Kit.mat("", .4, Color("8f1f14")), breaker, Vector3(.35, 0, 0), 8); Kit.ball(Vector3.ONE * .05, Vector3(0, -.34, -.14), Kit.mat("", .3, Color("8f1f14")), breaker, 10)
	_room_lamp("G", P(15.5, 7.3), Color(1, .16, .08), 0.9, 7.5)

func _lift() -> void:
	_room_lamp("E", P(9, 15), Color(1, .9, .72), 1.3, 5.0); room_lamps.E.light.light_cull_mask |= 1 | Level.LAYER
	var bp := Vector3(9 * C + 1.06, 1.3, 14.5 * C - .05); var st := Kit.mat("", .4, Color("5c564e"), .5); Kit.box(Vector3(.36, .52, .07), bp, st, self); plate = Kit.glow(Color(.5, .12, .05))
	Kit.box(Vector3(.27, .34, .02), bp + Vector3(0, -.04, -.035), plate, self); var blk := Kit.glow(Color(.03, .02, .02))
	Kit.box(Vector3(.1, .1, .012), bp + Vector3(0, -.1, -.044), blk, self); for f in 4: Kit.box(Vector3(.018, .1 - absf(f - 1.4) * .012, .012), bp + Vector3(-.036 + f * .024, -.0, -.044), blk, self)
	Kit.box(Vector3(.016, .07, .012), bp + Vector3(.07, -.08, -.044), blk, self).rotation.z = -.6; Kit.text("ΧΕΡΙ", bp + Vector3(0, .185, -.04), PI, 44, Color("d9c7a4"), self)
	ward_lamp = OmniLight3D.new(); ward_lamp.light_color = Color(1, .66, .34); ward_lamp.light_energy = 0.0; ward_lamp.omni_range = 4.6; ward_lamp.position = Vector3(11 * C, 1.6, 13.5 * C + .7); ward_lamp.light_cull_mask = 1 | Level.LAYER | (1 << 12); add_child(ward_lamp)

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
		level.light(i, col * on)
		L.mat.albedo_color = Color(col.r, col.g * 1.15, col.b * 1.3) * maxf(on, .03); L.halo.albedo_color = col * on * .5; L.hnode.visible = near and on > .05
	for r in level.keys:
		if r[0] != "v": continue            # τα σημάδια των πτερύγων έχουν μπαταρία: μένουν και στο σκοτάδι
		var k := 1.0 if power == "on" else .45
		if r == "vW": k *= .82 + .12 * sin(t * 7.3) + .10 * sin(t * 12.7 + 1.0)
		elif r == "vE": k *= .25 if fmod(t, 5.7) < .10 or fmod(t + 1.0, 8.3) < .22 and fmod(t, .10) < .05 else 1.0
		for i in level.keys[r]: level.light(i, MARK[r] * k)
	for r in room_lamps:
		var L: Dictionary = room_lamps[r]; var vis: bool = here == r or doors[r].open > .02
		var on: float = L.base * L.on
		if power != "on" and r != "E" and r != "G": on = 0.0
		if r in ["I", "D", "A"] and fmod(t * 1.1 + r.unicode_at(0), 5.3) < .16: on *= .2
		for i in level.keys[r].size(): level.light(level.keys[r][i], (L.col if not (r == "K" and i == 1) else Color(1, .72, .42)) * on * ROOM[r])
		L.light.visible = vis and on > .02; L.light.light_energy = on * 1.35; L.mat.albedo_color = L.col * maxf(on, .03); L.halo.albedo_color = L.col * on * .5; rooms[r].visible = vis
	level.flush(player, func(r): return here == r or doors[r].open > .02)
	for r in doors:
		var D: Dictionary = doors[r]
		if D.open != D.target: D.open = move_toward(D.open, D.target, d / (1.7 if r == "E" else .75)); _pose_door(r)
	for g in gates:
		var G: Dictionary = gates[g]
		if G.y != G.target: G.y = move_toward(G.y, G.target, d * (1.1 if G.target > 0 else 5.0)); G.node.position.y = G.y; G.node.visible = G.y < H - .05
	for p in phones:
		p.ringing = maxf(0.0, p.ringing - d); var r: bool = p.ringing > 0 and fmod(p.ringing, 2.0) > .8
		p.led.albedo_color = Color(1, .15, .05) if r and fmod(t, .12) < .06 else Color(.12, .02, .01); p.handset.rotation.z = randf_range(-.08, .08) if r else 0.0
