class_name Person
extends Node3D
## Εργαζόμενος με μάσκα. Αντίγραφο αν copy: χωρίς ανάσα, κάρτα ανάποδα, δεν αντιδρά στο φως.
var kind := "manos"
var copy := false
var who := ""
var number := ""
const BONES := ["hips", "chest", "head", "armL", "foreL", "armR", "foreR", "legL", "shinL", "legR", "shinR"]
const UP := [-1, 0, 1, 1, 3, 1, 5, 0, 7, 0, 9]
const TALL := {"manos": 1.05, "sarri": .985, "vergou": .945, "maria": .99}
const BADGE := {"manos": Vector3(.088, 1.395, .128), "sarri": Vector3(.098, 1.33, .150), "vergou": Vector3(.088, 1.335, .152), "maria": Vector3(.086, 1.33, .158)}
static var _body := {}
var badge: Node3D
var sk: Skeleton3D
var chest: Node3D          # ακολουθούν τα οστά
var head: Node3D
var rest := []             # αρχή κάθε οστού
var tip := []              # τέλος κάθε οστού
var look := 0.0
var weight := 0.0
var puff: MeshInstance3D
var puff_m: StandardMaterial3D
var t := 0.0
var glare := 0.0           # πόση ώρα τον φωτίζεις κατάματα
var shield := 0.0
var quiet := false          # στο φινάλε: κρατά την ανάσα, χωρίς κάρτα, κανένα σημάδι
var follow := false
var dest: Variant = null   # πάει ευθεία εκεί
var phase := 0.0
var stride := 0.0
var face_player := true
var limp := 0.0
var gait := 0.0
var yank_v := Vector3.ZERO
signal stepped

static func make(k: String, name_s: String, num: String, is_copy: bool, cord := false) -> Person:
	var p := Person.new(); p.kind = k; p.who = name_s; p.number = num; p.copy = is_copy; p.set_meta("cord", cord); return p

func _pv(p: Vector3, parent: Node3D) -> Node3D:
	var n := Node3D.new(); n.position = p; parent.add_child(n); return n

## Διαβάζει το σώμα από το people/*.bin (φτιάχνεται από το tools/make_people.py).
static func body_of(k: String) -> Array:
	if _body.has(k): return _body[k]
	var f := FileAccess.open("res://people/%s.bin" % k, FileAccess.READ); var size := f.get_32(); var b := f.get_buffer(f.get_length() - 4).decompress(size, FileAccess.COMPRESSION_DEFLATE)
	var n := b.slice(0, 24).to_int32_array(); var j := b.slice(24, 24 + 264).to_float32_array(); var at := 288; var mesh := ArrayMesh.new(); var a := []; var z := []
	for i in 22: (a if i < 11 else z).append(Vector3(j[i * 3], j[i * 3 + 1], j[i * 3 + 2]))
	var cloth := Kit.mat("", .94); cloth.normal_enabled = true; cloth.normal_texture = Kit.tex("cloth_n"); cloth.normal_scale = .45; cloth.uv1_triplanar = true; cloth.uv1_scale = Vector3.ONE * 3.2; var hard := Kit.mat("", .42); var skin := Kit.mat("", .68)
	for m in 3:
		var v: int = n[m]; var arr := []; arr.resize(Mesh.ARRAY_MAX)
		for q in [[Mesh.ARRAY_VERTEX, 12], [Mesh.ARRAY_NORMAL, 12], [Mesh.ARRAY_COLOR, 16], [Mesh.ARRAY_BONES, 16], [Mesh.ARRAY_WEIGHTS, 16]]:
			var c := b.slice(at, at + v * q[1]); at += v * q[1]
			match q[0]:
				Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL: arr[q[0]] = c.to_vector3_array()
				Mesh.ARRAY_COLOR: arr[q[0]] = c.to_color_array()
				Mesh.ARRAY_BONES: arr[q[0]] = c.to_int32_array()
				_: arr[q[0]] = c.to_float32_array()
		arr[Mesh.ARRAY_INDEX] = b.slice(at, at + n[3 + m] * 4).to_int32_array(); at += n[3 + m] * 4; mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var ma: StandardMaterial3D = [cloth, hard, skin][m]; ma.vertex_color_use_as_albedo = true; ma.vertex_color_is_srgb = true; mesh.surface_set_material(m, ma)
	_body[k] = [mesh, a, z]; return _body[k]

func _on_bone(i: int, origin: Vector3) -> Node3D:
	var ba := BoneAttachment3D.new(); sk.add_child(ba); ba.bone_name = BONES[i]; return _pv(origin - rest[i], ba)

func _ready() -> void:
	var B := body_of(kind); rest = B[1]; tip = B[2]; sk = Skeleton3D.new(); add_child(sk); sk.scale = Vector3.ONE * TALL[kind]
	for i in 11: sk.add_bone(BONES[i])
	for i in 11:
		if UP[i] >= 0: sk.set_bone_parent(i, UP[i])
		sk.set_bone_rest(i, Transform3D(Basis(), rest[i] - (rest[UP[i]] if UP[i] >= 0 else Vector3.ZERO)))
	sk.reset_bone_poses(); var mi := MeshInstance3D.new(); mi.mesh = B[0]; sk.add_child(mi); mi.skin = sk.create_skin_from_rest_transforms(); mi.skeleton = mi.get_path_to(sk); mi.custom_aabb = AABB(Vector3(-1, -.2, -1), Vector3(2, 2.4, 2))
	chest = _on_bone(1, Vector3.ZERO); head = _on_bone(2, Vector3.ZERO); var glass := Kit.mat("", .05, Color("0b0f10"), .35); glass.metallic_specular = 1.0; glass.rim_enabled = true; glass.rim = .35
	for s in [-1.0, 1.0]: var ln := Kit.ball(Vector3(.0275, .0275, .011), Vector3(s * .0385, 1.672, .110), glass, head, 20); ln.rotation.y = s * .30
	# κάρτα στο στήθος
	var b := _pv(BADGE[kind], chest); badge = b; b.rotation = Vector3(-.06, .22, 0); Kit.box(Vector3(.105, .07, .006), Vector3.ZERO, Kit.mat("", .5, Color("d8cfb8")), b); Kit.box(Vector3(.105, .014, .0065), Vector3(0, .03, 0), Kit.mat("", .5, Color("8f2a1c")), b)
	var l := Kit.text(L10n.t(who) + "\n" + L10n.t(number), Vector3(0, -.008, .005), 0, 60, Color("14100e"), b); l.remove_from_group("tr"); l.add_to_group("badge"); l.set_meta("src", [who, number]); l.pixel_size = .00034; l.double_sided = true; l.line_spacing = -8
	if copy: l.scale.x = -1
	puff_m = Kit.glow(Color.BLACK); puff_m.albedo_texture = Kit.tex("halo"); puff_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; puff_m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; puff_m.billboard_keep_scale = true
	var q := QuadMesh.new(); q.size = Vector2(.5, .38); puff = Kit.inst(q, puff_m, head); puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if get_meta("cord"):
		var pts := []; var rad := []
		for i in 220:
			var k := i / 219.0; var c := Vector3(0, .1, -.1).lerp(Vector3(0, -.5, -.32), minf(1, k * 3)) if k < .33 else Vector3(sin((k - .33) * 5) * .25, -.5 - minf(.39, (k - .33) * 3), -.32 - (k - .33) * 2.6)
			pts.append(c + Vector3(cos(i * .9), sin(i * .9), sin(i * .9) * .4) * .026); rad.append(.0075)
		Kit.inst(Kit.tube(pts, rad, 4), Kit.mat("", .4, Color("0c0a0a")), chest, Vector3(0, 1.42, 0))
	_layers(self); t = randf() * 3.0

func _layers(n: Node) -> void:
	if n is VisualInstance3D: n.layers = 1 << 12
	for c in n.get_children(): _layers(c)

func mask_pos() -> Vector3: return global_position + Vector3(0, 1.64 * TALL[kind], 0)

func _turn(i: int, e: Vector3) -> void: sk.set_bone_pose_rotation(i, Quaternion.from_euler(e))
## Χέρι: κατεύθυνση μπράτσου και πήχη στον χώρο του στήθους.
func _arm(i: int, u: Vector3, f: Vector3) -> void:
	var a := Quaternion((tip[i] - rest[i]).normalized(), u.normalized()); sk.set_bone_pose_rotation(i, a); sk.set_bone_pose_rotation(i + 1, a.inverse() * Quaternion((tip[i + 1] - rest[i + 1]).normalized(), f.normalized()))

## trail: τα ίχνη του παίκτη, το πιο πρόσφατο πρώτο. lit: τον χτυπάει ο φακός στο πρόσωπο.
func step(d: float, player: Vector3, trail: Array, lit: bool) -> void:
	t += d; var v := 0.0
	if yank_v != Vector3.ZERO:
		limp = minf(1, limp + d * 6); position += yank_v * d; yank_v *= 1.0 + d * 3.0; rotation.x = -limp * 1.1; _turn(1, Vector3(limp * .6, 0, 0)); _turn(2, Vector3(limp * .9, 0, 0))
		for q in [3, 5]: _arm(q, Vector3(-.2 if q == 3 else .2, -1 + limp, limp), Vector3(0, -1 + limp * 1.1, limp))
		return
	if follow and trail.size() > 7 and (player - position).length() > 1.5:
		var goal: Vector3 = trail[6]; var to := goal - position; to.y = 0
		if to.length() > 12: position = goal
		if to.length() > .1:
			# ακολουθεί τα ίχνη σου, ποτέ μέσα από τοίχους
			var best := 6; var bd := 1e9
			for i in range(6, trail.size()):
				var q: float = (trail[i] - position).length()
				if q < bd: bd = q; best = i
			var next: Vector3 = trail[maxi(6, best - 1)]; var tn := next - position; tn.y = 0
			v = clampf(to.length() * 2.2, .6, 3.0)
			if tn.length() > .01: position += tn.normalized() * minf(v * d, tn.length()); rotation.y = lerp_angle(rotation.y, atan2(tn.x, tn.z), minf(1, d * 7))
	if dest != null:
		var to: Vector3 = dest - position; to.y = 0
		if to.length() < .06: dest = null
		else: v = 1.35; position += to.normalized() * minf(v * d, to.length()); rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1, d * 6))
	if v < .05 and face_player:
		var to := player - position; rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1, d * 2.5))
	phase += v * d * 4.0; stride += v * d
	if stride > .78: stride = 0; stepped.emit()
	gait = lerpf(gait, 1.0 if v > .05 else 0.0, minf(1, d * 8)); var amp := .37 * gait; var alive := not copy and not quiet
	var br := sin(t * TAU / 3.4) if alive else 0.0; weight = lerpf(weight, sin(t * .37) * (1 - gait) if alive else 0.0, minf(1, d * 2))
	sk.position = Vector3(weight * .018, -absf(sin(phase)) * .022 * gait - .004, 0)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0; var sw := sin(phase) * s; var li := 7 + i * 2
		_turn(li, Vector3(-sw * amp, 0, -weight * .02 + (.035 * s if gait < .5 else 0.0))); _turn(li + 1, Vector3(maxf(0, cos(phase) * s) * .95 * gait + .03 + (maxf(0, weight * s) * .10), 0, 0))
	_turn(0, Vector3(0, sin(phase) * .06 * gait, weight * .03)); _turn(1, Vector3(.03 + gait * .05 + br * .012, -sin(phase) * .12 * gait, -weight * .045)); sk.set_bone_pose_scale(1, Vector3(1 + br * .010, 1 + br * .004, 1 + br * .022))
	if not copy: glare = minf(1, glare + d * 2.2) if lit else maxf(0, glare - d * 1.2)
	shield = lerpf(shield, 1.0 if glare > .45 else 0.0, minf(1, d * 6)); var ease_s := smoothstep(0.0, 1.0, shield)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; var a := sin(phase) * amp * .8 * (-s) + br * .012
		var u := Vector3(s * .17, -.98, -.02).rotated(Vector3.RIGHT, -a); var f := Vector3(-s * .02, -.95, .30 + gait * .12).rotated(Vector3.RIGHT, -a * 1.25 - .04)
		if i == 1 and ease_s > .001: u = u.slerp(Vector3(.50, -.12, .86).normalized(), ease_s); f = f.slerp(Vector3(-.80, .58, .12).normalized(), ease_s)       # σκεπάζει τα μάτια με τον πήχη
		_arm(3 + i * 2, u, f)
	var want := 0.0; var near := (player - position).length()
	if face_player and near < 6: want = clampf(wrapf(atan2(player.x - position.x, player.z - position.z) - rotation.y, -PI, PI), -1.0, 1.0)
	look = lerpf(look, want, minf(1, d * 4)); _turn(2, Vector3(ease_s * .26 + (sin(t * .9) * .02 if alive else 0.0), look * .8 - ease_s * .25, sin(t * .7) * .03 if alive else 0.0))
	var k := fmod(t, 3.4) / 1.5
	puff.visible = not copy and not quiet and k < 1.0; badge.visible = not quiet
	if puff.visible: puff.position = Vector3(.03, 1.58 + k * .05, .22 + k * .28); puff.scale = Vector3.ONE * (.35 + k * .8); puff_m.albedo_color = Color(.5, .52, .55) * (sin(k * PI) * .34)
