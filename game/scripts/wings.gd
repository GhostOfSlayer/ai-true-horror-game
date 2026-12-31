class_name Wings
extends Node3D
## Κάθε πτέρυγα έχει το σχήμα και τον ήχο της, πάνω από το χρώμα και το σημάδι της.
## Βόρεια: ακουστικά κρεμασμένα από το ταβάνι. Δυτικά: ξύλα που στηρίζουν το ταβάνι. Ανατολικά: πλαστικές κουρτίνες. Νότια: καλώδια που καταλήγουν όλα στο Κέντρο.
const C := Plan.C
const H := Plan.H
var m: Node
var sets: Array = []            # MultiMesh των ακουστικών: καλώδια, σώμα
var hung: Array = []            # [σημείο, μήκος, φάση, ταλάντωση]
var strips: ShaderMaterial
var west := Node3D.new()        # ξύλα και κουρτίνες φαίνονται μόνο κοντά στον διάδρομό τους
var east := Node3D.new()
var next := {"N": 3.0, "W": 5.0, "E": 2.0, "S": 6.0}
var t := 0.0
var rng := RandomNumberGenerator.new()

const PLASTIC := "shader_type spatial; render_mode cull_disabled, depth_draw_never, specular_schlick_ggx; uniform vec3 a = vec3(0.0, -50.0, 0.0); uniform vec3 b = vec3(0.0, -50.0, 0.0); varying float lit; varying vec2 at;
float shove(vec3 w, vec3 p, float drop){ vec2 d = w.xz - p.xz; return exp(-dot(d, d) * 2.6) * drop; }
void vertex(){ vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float drop = clamp((2.5 - w.y) / 1.6, 0.0, 1.0); at = vec2(w.x, w.y); float sa = shove(w, a, drop); float sb = shove(w, b, drop);
	VERTEX.x += (sign(w.x - a.x + .001) * sa + sign(w.x - b.x + .001) * sb) * .42; VERTEX.z += ((w.z < a.z ? -1.0 : 1.0) * sa + (w.z < b.z ? -1.0 : 1.0) * sb) * .30 + sin(TIME * .9 + w.x * 5.0) * .018 * drop; lit = drop; }
void fragment(){ float dirt = fract(sin(dot(floor(at * vec2(3.2, 1.0)), vec2(12.9, 78.2))) * 4375.5); float edge = smoothstep(.40, .5, abs(UV.x - .5)); float low = smoothstep(1.0, .2, at.y); ALBEDO = mix(vec3(.20, .26, .28), vec3(.13, .11, .06), clamp(low * .8 + dirt * .25, 0.0, 1.0)); ROUGHNESS = .34; SPECULAR = .35; ALPHA = clamp(.20 + edge * .26 + low * .28 + dirt * .10, 0.0, .8); }"

func build() -> void:
	rng.seed = 16; add_child(west); add_child(east); _north(); _west(); _east(); _south()

func _mm(mesh: Mesh, mat: Material, n: int) -> MultiMesh:
	var q := MultiMesh.new(); q.transform_format = MultiMesh.TRANSFORM_3D; q.mesh = mesh; q.instance_count = n; var i := MultiMeshInstance3D.new(); i.multimesh = q; i.material_override = mat; i.layers = 1; i.custom_aabb = AABB(Vector3(0, 0, 3.4 * C), Vector3(19 * C, H, 1.3 * C)); add_child(i); return q

## Δεκάδες ακουστικά που κάποιος κρέμασε για να μην μπορεί να τα σηκώσει κανείς. Στη μέση κρέμονται ψηλά, να περνάς από κάτω.
func _north() -> void:
	for i in 82:
		var x := 1.4 + i * .198 + rng.randf_range(-.1, .1); if absf(x - 3) < .55 or absf(x - 12) < .55 or absf(x - 9) < .4: continue
		var side := rng.randf_range(-1.0, 1.0); var mid := absf(side) < .72
		hung.append([Vector3(x * C, H - .02, 4 * C + side * 1.04), rng.randf_range(.42, .72) if mid else rng.randf_range(.75, 1.5), rng.randf() * TAU, 0.0])
	var cy := CylinderMesh.new(); cy.top_radius = .009; cy.bottom_radius = .009; cy.height = 1.0; cy.radial_segments = 5; cy.rings = 1
	sets = [_mm(cy, Kit.mat("", .6, Color(.10, .085, .07)), hung.size())]
	Level._load_things() if Level._things.is_empty() else null
	for q in Level._things.handset: sets.append(_mm(q[1], Kit.mat("", .32, Color(.30, .245, .17)), hung.size()))
	_sway(0.0, true)

func _sway(d: float, all := false) -> void:
	for i in hung.size():
		var h: Array = hung[i]; var p: Vector3 = h[0]; var near := 0.0
		for q in ([] if all else [m.pos, m.sub.position] if m.sub.mode != "off" else [m.pos]): near = maxf(near, 1.0 - Vector2(p.x - q.x, p.z - q.z).length() / 1.6)
		h[3] = lerpf(h[3], clampf(near, 0.0, 1.0) * (1.0 if m and m.vel > .1 else .5), minf(1.0, d * (4.0 if near > h[3] else .35)))
		var amp: float = .025 + h[3] * .20; var b := Basis(Vector3.RIGHT, sin(t * 1.7 + h[2]) * amp) * Basis(Vector3.BACK, sin(t * 1.3 + h[2] * 2.0) * amp); var l: float = h[1]
		sets[0].set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3(1, l, 1)), p + b * Vector3(0, -l / 2, 0)))
		for k in range(1, sets.size()): sets[k].set_instance_transform(i, Transform3D(b * Basis(Vector3.UP, h[2] + sin(t * .4 + h[2]) * .5) * Basis.from_scale(Vector3.ONE * 1.25), p + b * Vector3(0, -l - .19, 0)))

func _wood() -> StandardMaterial3D:
	var w := StandardMaterial3D.new(); w.albedo_texture = Kit.pic("res://level/wood_d.webp"); w.albedo_color = Color(.30, .27, .24); w.roughness = .9; w.uv1_triplanar = true; w.uv1_scale = Vector3(.9, .9, .9); w.metallic_specular = .25; return w

## Κορμοί και σανίδες, σαν στοά ορυχείου. Χαμηλώνουν το πέρασμα χωρίς να το στενεύουν.
func _west() -> void:
	var w := _wood()
	for y in [5.0, 6.3, 8.1, 10.9, 12.95]:
		var z: float = y * C; var tilt := rng.randf_range(-.03, .03); var lo := 2.36 + rng.randf_range(-.05, .06)
		for s in [-1.0, 1.0]:
			var p := Kit.box(Vector3(.17, lo, .17), Vector3(C + s * 1.19, lo / 2, z), w, west); p.rotation = Vector3(tilt, 0, -s * .015); p.layers = 1
			var br := Kit.box(Vector3(.09, .78, .09), Vector3(C + s * .93, lo - .24, z), w, west); br.rotation.z = s * .82; br.layers = 1
		var top := Kit.box(Vector3(2.58, .21, .20), Vector3(C, lo + .09, z), w, west); top.rotation = Vector3(0, tilt, tilt); top.layers = 1
	for q in [[5.0, 6.3, -.5], [5.0, 6.3, .35], [6.3, 8.1, -.2], [10.9, 12.95, .4], [10.9, 12.95, -.45]]:
		var b := Kit.box(Vector3(.24, .045, (q[1] - q[0]) * C + .3), Vector3(C + q[2], 2.62, (q[0] + q[1]) / 2 * C), w, west); b.rotation.z = rng.randf_range(-.06, .06); b.layers = 1

## Κουρτίνες από ψυκτικό θάλαμο. Πίσω τους βλέπεις μόνο σκιές, και ένα κόκκινο φωτάκι.
func _east() -> void:
	strips = ShaderMaterial.new(); var sh := Shader.new(); sh.code = PLASTIC; strips.shader = sh; var rail := Kit.mat("", .5, Color(.10, .11, .12), .6)
	for y in [5.45, 8.3, 11.0, 13.2]:
		Kit.box(Vector3(2.56, .07, .07), Vector3(17 * C, 2.52, y * C), rail, east).layers = 1
		for i in 9:
			var q := QuadMesh.new(); var l := 2.38 - rng.randf_range(0.0, .16) - (.9 if rng.randf() < .12 else 0.0); q.size = Vector2(.33, l); q.subdivide_depth = 8; q.subdivide_width = 1
			var n := Kit.inst(q, strips, east, Vector3(17 * C - 1.14 + i * .285, 2.5 - l / 2, y * C + (.02 if i % 2 else -.02))); n.rotation.y = rng.randf_range(-.10, .10); n.layers = 1; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Όλες οι γραμμές του ορόφου περνούν από εδώ και μπαίνουν στο Κέντρο.
func _south() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var hub := Vector3(11.55 * C, H - .12, 14 * C - 1.18)
	for i in 15:
		var x := 2.4 + i * .97 + rng.randf_range(-.2, .2); var s := 1.0 if i % 2 else -1.0; var a := Vector3(x * C, H - .06, 14 * C + s * 1.2); var b := Vector3((x + rng.randf_range(.5, 1.0)) * C * 1.0, H - .06, 14 * C - s * 1.2); var sag := rng.randf_range(.22, .48); var pts := []; var rr := []; var r := rng.randf_range(.010, .024)
		for k in 13: var u := k / 12.0; pts.append(a.lerp(b, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0)); rr.append(r)
		st.append_from(Kit.tube(pts, rr, 6, false), 0, Transform3D())
	for i in 7:       # η δέσμη προς την πόρτα του Κέντρου, από τις δύο μεριές
		var from := Vector3((8.0 if i % 2 else 15.6) * C, H - .1 - i * .012, 14 * C - 1.1 + i * .05); var pts := []; var rr := []
		for k in 22: var u := k / 21.0; pts.append(from.lerp(hub + Vector3((i - 3) * .05, 0, 0), u) - Vector3(0, absf(sin(u * PI * (3 + i % 3))) * (.05 + i * .02), -sin(u * 9.0 + i) * .03)); rr.append(.014 + (i % 3) * .005)
		pts.append(hub + Vector3((i - 3) * .06, -.55, .02)); rr.append(.014 + (i % 3) * .005); st.append_from(Kit.tube(pts, rr, 6, false), 0, Transform3D())
	Kit.inst(st.commit(), Kit.mat("", .42, Color(.022, .019, .018)), self).layers = 1

func step(d: float) -> void:
	t += d; var c := Plan.cell(m.pos); var here: bool = m.plan.room(m.pos) == "."; var w := Plan.wing(c) if here else ""
	west.visible = m.pos.x < 5 * C; east.visible = m.pos.x > 11 * C
	if c.y <= 7: _sway(d)
	if c.x >= 14: strips.set_shader_parameter("a", m.pos); strips.set_shader_parameter("b", m.sub.position if m.sub.mode != "off" else Vector3(0, 0, -50))
	if m.state != "play": return
	# ήχοι: ένας μόνιμος χαμηλά και κάτι που ακούγεται πού και πού
	for k in [["dial", "N", Vector3(clampf(m.pos.x, 2 * C, 16 * C), 2.0, 4 * C), .20], ["wind", "W", Vector3(C, 1.5, clampf(m.pos.z, 5 * C, 13 * C) + 2.0), .5], ["drip", "E", Vector3(17 * C, 0.0, clampf(m.pos.z, 5 * C, 13 * C) - 2.0), .8]]:
		if w == k[1] or m.sfx.loops.has(k[0]): m.sfx.loop(k[0], k[3] * (1.0 - m.fear * .8) if w == k[1] else .001, k[2])
	if w == "" or m.hud.line != "" or m.fear > .5: return
	next[w] -= d
	if next[w] > 0: return
	next[w] = rng.randf_range(7.0, 15.0); var side := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * 3.0
	match w:
		"N": _whisper()
		"W": m.sfx.at("creak", m.pos * Vector3(0, 0, 1) + Vector3(C, 2.4, side.z * 1.6), 1.0, rng.randf_range(.8, 1.15))
		"S": for i in rng.randi_range(3, 7): m.sfx.at("relay", Vector3(m.pos.x + side.x * 1.4, 2.7, 14 * C), 1.8, rng.randf_range(.7, 1.3)); await get_tree().create_timer(rng.randf_range(.06, .22)).timeout

## Ένα από τα κρεμασμένα ακουστικά μιλάει λίγο, πολύ σιγά. Ποτέ λέξεις.
func _whisper() -> void:
	var best: Array = hung[0]
	for h in hung: if absf((h[0] - m.pos).length() - 2.4) < absf((best[0] - m.pos).length() - 2.4): best = h
	best[3] = 1.0; var who: String = ["manos", "sarri", "vergou", "maria"][rng.randi() % 4]
	for i in rng.randi_range(4, 8):
		if m.state != "play": return
		m.sfx.at("v_%s_%d" % [who, rng.randi() % 14], best[0] - Vector3(0, best[1], 0), .32, rng.randf_range(.9, 1.1), false); await get_tree().create_timer(rng.randf_range(.16, .30)).timeout
