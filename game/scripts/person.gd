class_name Person
extends Node3D
## Εργαζόμενος με μάσκα. Αντίγραφο αν copy: χωρίς ανάσα, κάρτα ανάποδα, δεν αντιδρά στο φως.
var kind := "manos"
var copy := false
var who := ""
var number := ""
const SHIELD := ["spine", "chest", "neck", "head", "clavL", "armL", "foreL", "handL", "fingL", "fing2L", "thumbL", "clavR", "armR", "foreR", "handR", "fingR", "fing2R", "thumbR"]
static var _body := {}
static var _mask: StandardMaterial3D
static var _glass: StandardMaterial3D
var H: Dictionary          # σκελετός και κινήσεις, από το Blender
var clips: Dictionary
var ix := {}
var sp := 0.0              # ομαλή ταχύτητα
var turn := 0.0
var last_yaw := 0.0
var badge: Node3D
var sk: Skeleton3D
var chest: Node3D          # ακολουθούν τα οστά
var head: Node3D
var rest := []             # αρχή κάθε οστού
var pose: Array[Quaternion] = []
var tmp: Array[Quaternion] = []
var look := 0.0
var puff: MeshInstance3D
var puff_m: StandardMaterial3D
var t := 0.0
var glare := 0.0           # πόση ώρα τον φωτίζεις κατάματα
var shield := 0.0
var quiet := false          # στο φινάλε: κρατά την ανάσα, χωρίς κάρτα, κανένα σημάδι
var follow := false
var dest: Variant = null   # πάει ευθεία εκεί
var phase := 0.0
var face_player := true
var limp := 0.0
var gait := 0.0
var yank_v := Vector3.ZERO
signal stepped

static func make(k: String, name_s: String, num: String, is_copy: bool, cord := false) -> Person:
	var p := Person.new(); p.kind = k; p.who = name_s; p.number = num; p.copy = is_copy; p.set_meta("cord", cord); return p

func _pv(p: Vector3, parent: Node3D) -> Node3D:
	var n := Node3D.new(); n.position = p; parent.add_child(n); return n

static func _skin(n: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_texture = load("res://people/%s.webp" % n); m.normal_enabled = true; m.normal_texture = load("res://people/%s_n.webp" % n); m.roughness_texture = load("res://people/%s_r.webp" % n); m.normal_scale = .6
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; m.metallic_specular = .4; return m

## Διαβάζει people/*.bin (φτιάχνονται με το Blender, tools/blender/). Επιστρέφει [πλέγμα, στοιχεία, κινήσεις].
static func read(path: String, mats: Dictionary) -> Array:
	var f := FileAccess.open(path, FileAccess.READ); var size := f.get_32(); var b := f.get_buffer(f.get_length() - 4).decompress(size, FileAccess.COMPRESSION_DEFLATE); var hn := b.decode_u32(0)
	var h: Dictionary = JSON.parse_string(b.slice(4, 4 + hn).get_string_from_utf8()); var at := 4 + hn; var me := ArrayMesh.new()
	for su in h.surfaces:
		var v := int(su[1]); var arr := []; arr.resize(Mesh.ARRAY_MAX)
		for q in [[Mesh.ARRAY_VERTEX, 12], [Mesh.ARRAY_NORMAL, 12], [Mesh.ARRAY_TANGENT, 16], [Mesh.ARRAY_TEX_UV, 8], [Mesh.ARRAY_BONES, 16], [Mesh.ARRAY_WEIGHTS, 16]]:
			var c := b.slice(at, at + v * q[1]); at += v * q[1]
			match q[0]:
				Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL: arr[q[0]] = c.to_vector3_array()
				Mesh.ARRAY_TEX_UV: arr[q[0]] = c.to_vector2_array()
				Mesh.ARRAY_BONES: arr[q[0]] = c.to_int32_array()
				_: arr[q[0]] = c.to_float32_array()
		var n := int(su[2]) * 4; arr[Mesh.ARRAY_INDEX] = b.slice(at, at + n).to_int32_array(); at += n; me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); me.surface_set_material(me.get_surface_count() - 1, mats[su[0]])
	var cl := {}; var nb: int = h.bones.size()
	for c in h.clips:
		var fr := int(c[2]); var q := b.slice(at, at + fr * nb * 16).to_float32_array(); at += fr * nb * 16; var p := b.slice(at, at + fr * 12).to_vector3_array(); at += fr * 12; var qs: Array[Quaternion] = []
		for i in fr * nb: qs.append(Quaternion(q[i * 4], q[i * 4 + 1], q[i * 4 + 2], q[i * 4 + 3]).normalized())
		cl[c[0]] = {"len": float(c[1]), "n": fr, "q": qs, "p": p}
	return [me, h, cl]

## Στάση από κίνηση: u από 0 ως 1.
static func sample(c: Dictionary, u: float, nb: int, out: Array[Quaternion]) -> Vector3:
	var x: float = clampf(u, 0, 1) * (c.n - 1); var i := mini(int(x), maxi(c.n - 2, 0)); var k: float = x - i; var a := i * nb; var q: Array[Quaternion] = c.q
	if c.n == 1:
		for j in nb: out[j] = q[j]
		return c.p[0]
	for j in nb: out[j] = q[a + j].slerp(q[a + nb + j], k)
	return c.p[i].lerp(c.p[i + 1], k)

static func body_of(k: String) -> Array:
	if _body.has(k): return _body[k]
	if _mask == null:
		_mask = _skin("mask"); _glass = Kit.mat("", .05, Color("0b0f10"), .35); _glass.metallic_specular = 1.0; _glass.rim_enabled = true; _glass.rim = .35
	var hair := StandardMaterial3D.new(); hair.albedo_texture = load("res://people/%s_hair.webp" % k); hair.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; hair.alpha_scissor_threshold = .42; hair.cull_mode = BaseMaterial3D.CULL_DISABLED; hair.roughness = .62; hair.metallic_specular = .35
	_body[k] = read("res://people/%s.bin" % k, {k: _skin(k), "mask": _mask, "glass": _glass, "hair": hair}); return _body[k]

func _on_bone(i: int, origin: Vector3) -> Node3D:
	var ba := BoneAttachment3D.new(); sk.add_child(ba); ba.bone_name = H.bones[i]; return _pv(origin - rest[i], ba)

func _ready() -> void:
	var B := body_of(kind); H = B[1]; clips = B[2]; sk = Skeleton3D.new(); add_child(sk); var nb: int = H.bones.size()
	for i in nb: rest.append(Vector3(H.rest[i][0], H.rest[i][1], H.rest[i][2])); sk.add_bone(H.bones[i]); ix[H.bones[i]] = i; pose.append(Quaternion.IDENTITY); tmp.append(Quaternion.IDENTITY)
	for i in nb:
		if H.up[i] >= 0: sk.set_bone_parent(i, int(H.up[i]))
		sk.set_bone_rest(i, Transform3D(Basis(), rest[i] - (rest[int(H.up[i])] if H.up[i] >= 0 else Vector3.ZERO)))
	sk.reset_bone_poses(); var mi := MeshInstance3D.new(); mi.mesh = B[0]; sk.add_child(mi); mi.skin = sk.create_skin_from_rest_transforms(); mi.skeleton = mi.get_path_to(sk); mi.custom_aabb = AABB(Vector3(-1, -.2, -1), Vector3(2, 2.4, 2))
	chest = _on_bone(ix.chest, Vector3.ZERO); head = _on_bone(ix.head, Vector3.ZERO)
	# κάρτα στο στήθος
	var bn := Vector3(H.badge_n[0], H.badge_n[1], H.badge_n[2]); var b := _pv(Vector3(H.badge[0], H.badge[1], H.badge[2]) + bn * .012, chest); badge = b; b.rotation = Vector3(-asin(bn.y) * .5, atan2(bn.x, bn.z), .04); Kit.box(Vector3(.105, .07, .006), Vector3.ZERO, Kit.mat("", .5, Color("d8cfb8")), b); Kit.box(Vector3(.105, .014, .0065), Vector3(0, .03, 0), Kit.mat("", .5, Color("8f2a1c")), b)
	var l := Kit.text(L10n.t(who) + "\n" + L10n.t(number), Vector3(0, -.008, .005), 0, 60, Color("14100e"), b); l.remove_from_group("tr"); l.add_to_group("badge"); l.set_meta("src", [who, number]); l.pixel_size = .00034; l.double_sided = true; l.line_spacing = -8
	if copy: l.scale.x = -1
	puff_m = Kit.glow(Color.BLACK); puff_m.albedo_texture = Kit.tex("halo"); puff_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; puff_m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; puff_m.billboard_keep_scale = true
	var q := QuadMesh.new(); q.size = Vector2(.5, .38); puff = Kit.inst(q, puff_m, head); puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if get_meta("cord"):
		var pts := []; var rad := []
		for i in 220:
			var k := i / 219.0; var c := Vector3(0, .1, -.1).lerp(Vector3(0, -.5, -.32), minf(1, k * 3)) if k < .33 else Vector3(sin((k - .33) * 5) * .25, -.5 - minf(.39, (k - .33) * 3), -.32 - (k - .33) * 2.6)
			pts.append(c + Vector3(cos(i * .9), sin(i * .9), sin(i * .9) * .4) * .026); rad.append(.0075)
		Kit.inst(Kit.tube(pts, rad, 4), Kit.mat("", .4, Color("0c0a0a")), chest, Vector3(0, rest[ix.neck].y - .02, 0))
	_layers(self); t = randf() * 6.0; phase = randf(); last_yaw = rotation.y; _pose(0.0)

func _layers(n: Node) -> void:
	if n is VisualInstance3D: n.layers = 1 << 12
	for c in n.get_children(): _layers(c)

func mask_pos() -> Vector3: return global_position + Vector3(0, H.eye[1], 0)

## Ανακατεύει στάση, περπάτημα και τρέξιμο, και βάζει από πάνω το βλέμμα και το χέρι που κρύβει τα μάτια.
func _pose(d: float) -> void:
	var nb := rest.size(); var alive := not copy and not quiet; var root: Vector3 = sample(clips.idle, fmod(t / clips.idle.len, 1.0), nb, pose) if alive else sample(clips.still, 0, nb, pose)
	if gait > .002:
		var run := smoothstep(1.75, 2.6, sp); var u := fposmod(phase, 1.0); var r2 := sample(clips.walk, u, nb, tmp); var g := smoothstep(0.0, 1.0, gait)
		if run < .999:
			for i in nb: pose[i] = pose[i].slerp(tmp[i], g)
		root = root.lerp(r2, g)
		if run > .001:
			r2 = sample(clips.run, u, nb, tmp); root = root.lerp(r2, g * run)
			for i in nb: pose[i] = pose[i].slerp(tmp[i], g * run)
	if shield > .002:
		var e := smoothstep(0.0, 1.0, shield); sample(clips.shield, 0, nb, tmp)
		for n in SHIELD: pose[ix[n]] = pose[ix[n]].slerp(tmp[ix[n]], e)
	if limp > 0:
		sample(clips.limp, 0, nb, tmp); root = root.lerp(Vector3.ZERO, limp)
		for i in nb: pose[i] = pose[i].slerp(tmp[i], limp)
	var lk := look * (1.0 - limp) * (1.0 - .35 * shield); pose[ix.chest] = Quaternion(Vector3.UP, lk * .15) * pose[ix.chest]; pose[ix.neck] = Quaternion(Vector3.UP, lk * .30) * pose[ix.neck]; pose[ix.head] = Quaternion(Vector3.UP, lk * .42) * pose[ix.head]
	for i in nb: sk.set_bone_pose_rotation(i, pose[i])
	sk.set_bone_pose_position(0, rest[0] + root)

## trail: τα ίχνη του παίκτη, το πιο πρόσφατο πρώτο. lit: τον χτυπάει ο φακός στο πρόσωπο.
func step(d: float, player: Vector3, trail: Array, lit: bool) -> void:
	t += d; var v := 0.0
	if yank_v != Vector3.ZERO:
		limp = minf(1, limp + d * 6); position += yank_v * d; yank_v *= 1.0 + d * 3.0; rotation.x = -limp * 1.1; _pose(d)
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
	# στροφή επιτόπου: μικρά βήματα αντί να γλιστρά
	var dy := absf(wrapf(rotation.y - last_yaw, -PI, PI)) / maxf(d, .001); last_yaw = rotation.y; turn = lerpf(turn, clampf(dy - .25, 0.0, .5) if v < .05 else 0.0, minf(1, d * 6)); sp = lerpf(sp, v, minf(1, d * 7))
	gait = lerpf(gait, 1.0 if v > .05 else turn, minf(1, d * 8)); var n0 := int(phase * 2.0)
	phase += (v if v > .05 else turn * 1.4) * d / lerpf(clips.walk.len, clips.run.len, smoothstep(1.75, 2.6, sp))
	if int(phase * 2.0) != n0 and v > .05: stepped.emit()
	if not copy: glare = minf(1, glare + d * 2.2) if lit else maxf(0, glare - d * 1.2)
	shield = lerpf(shield, 1.0 if glare > .45 else 0.0, minf(1, d * 6))
	var want := 0.0; var near := (player - position).length()
	if face_player and near < 6: want = clampf(wrapf(atan2(player.x - position.x, player.z - position.z) - rotation.y, -PI, PI), -1.0, 1.0)
	look = lerpf(look, want, minf(1, d * 4)); _pose(d)
	var k := fmod(t, 3.4) / 1.5
	puff.visible = not copy and not quiet and k < 1.0; badge.visible = not quiet
	if puff.visible: puff.position = Vector3(H.mouth[0] + .03, H.mouth[1] + k * .05, H.mouth[2] + .06 + k * .28); puff.scale = Vector3.ONE * (.35 + k * .8); puff_m.albedo_color = Color(.5, .52, .55) * (sin(k * PI) * .34)
