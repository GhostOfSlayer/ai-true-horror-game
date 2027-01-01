class_name Person
extends Node3D
## Εργαζόμενος με μάσκα. Αντίγραφο αν copy: χωρίς ανάσα, κάρτα ανάποδα, δεν αντιδρά στο φως.
var kind := "manos"
var copy := false
var who := ""
var number := ""
const SHIELD := ["spine", "chest", "neck", "head", "clavL", "armL", "foreL", "handL", "fingL", "fing2L", "thumbL", "clavR", "armR", "foreR", "handR", "fingR", "fing2R", "thumbR"]
static var _body := {}
static var _glass: ShaderMaterial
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
var look_v := 0.0          # το κεφάλι ξεκινά και σταματά μαλακά, σαν ελατήριο
var go_v := 0.0            # η ταχύτητα που έχει τώρα: ανεβαίνει και κόβεται σιγά σιγά
var lean := Vector2.ZERO   # x: γέρνει στη στροφή, y: γέρνει μπροστά όταν ξεκινά
var puff: MeshInstance3D
var puff_m: StandardMaterial3D
var t := 0.0
var glare := 0.0           # πόση ώρα τον φωτίζεις κατάματα
var shield := 0.0
var blocked := 0.0        # πόση ώρα του κλείνεις τον δρόμο
var dazzled := 0.0        # πόση ώρα συνολικά τον τυφλώνεις
var quiet := false          # στο φινάλε: κρατά την ανάσα, χωρίς κάρτα, κανένα σημάδι
var follow := false
var plan: Plan             # για να μην περνά από τοίχους όσο σε ακολουθεί
var dest: Variant = null   # πάει ευθεία εκεί
var route: Array = []         # και μετά από εκεί, σημείο σημείο
var pace := 1.35              # πόσο γρήγορα πάει στο dest
var phase := 0.0
var face_player := true
var stare: Variant = null     # σημείο που κοιτάζει παγωμένος
var limp := 0.0
var gait := 0.0
var yank_v := Vector3.ZERO
var eyes: ShaderMaterial
var blink := 2.0           # πότε ανοιγοκλείνει ξανά τα μάτια
var gaze := Vector2.ZERO
var glance := Vector2.ZERO
var glance_t := 0.0
var head_g := Vector2.ZERO  # το κεφάλι ακολουθεί τα μάτια με καθυστέρηση
var nod := 0.0             # πάνω κάτω: κοιτάζει τα μάτια σου
var talking := false       # το βάζει το story όσο μιλάει
var talk_k := 0.0
var talk_t := 0.0
var talk_n := 0
var act := ""              # μεγάλη κίνηση της στιγμής: look, fix, stumble
var act_t := 0.0
var act_in := 3.0          # σε πόσο έρχεται η επόμενη
var cower_k := 0.0
var acts_rng := RandomNumberGenerator.new()      # δικοί του αριθμοί: οι κινήσεις δεν αλλάζουν την τύχη του παιχνιδιού
var scared := 0.0          # 0 ως 1: το τέρας είναι κοντά
var fear := 0.0
signal stepped

static func make(k: String, name_s: String, num: String, is_copy: bool, cord := false) -> Person:
	var p := Person.new(); p.kind = k; p.who = name_s; p.number = num; p.copy = is_copy; p.set_meta("cord", cord); return p

func _pv(p: Vector3, parent: Node3D) -> Node3D:
	var n := Node3D.new(); n.position = p; parent.add_child(n); return n

## Ρούχα, δέρμα και δέρμα μάσκας σε ένα υλικό. Η υφή τραχύτητας ξεχωρίζει το ύφασμα (πάνω από .8), που παίρνει ύφανση και χνούδι από κοντά.
const BODY := "shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D rgh : filter_linear_mipmap;
uniform sampler2D weave : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D weave_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float rubber = 0.0;
uniform vec3 tint : source_color = vec3(1.0);
varying float h;
void vertex(){ h = VERTEX.y; }
void fragment(){
	vec3 a = texture(tex, UV).rgb; vec4 rm = texture(rgh, UV); float r = rm.r; float metal = rm.g * rubber; float cloth = smoothstep(.78, .86, r) * (1.0 - rubber);
	float w = texture(weave, UV * 13.0).g; float big = texture(weave, UV * 1.7 + .31).g; float skin = (1.0 - rubber) * (1.0 - cloth) * smoothstep(.10, .25, a.r - a.b);
	a *= mix(1.0, .62 + .62 * w, cloth * .8) * mix(1.0, .70 + .5 * big, .6);
	a = mix(a, a * tint, rubber * (1.0 - metal)); a = mix(a, vec3(dot(a, vec3(.3, .59, .11))) * vec3(1.05, .97, .88), .45 * cloth); a = mix(a, mix(vec3(dot(a, vec3(.3, .59, .11))), a, .55) * vec3(.56, .50, .46), skin); a /= 1.0 + rubber * 2.6 * dot(a, vec3(.33));
	a *= mix(vec3(.62, .54, .47), vec3(1.0), smoothstep(-.05, .75, h));
	vec3 n = texture(nrm, UV).rgb; vec3 d = texture(weave_n, UV * 13.0).rgb; n.xy += (d.xy - .5) * cloth * .55;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = a * (1.0 + f * cloth * 1.4); NORMAL_MAP = n; NORMAL_MAP_DEPTH = mix(.8, 1.0, cloth); ROUGHNESS = clamp(r + (w - .5) * .25 * (1.0 - cloth) + rubber * (big - .4) * .25, .2, 1.0); SPECULAR = mix(.45, .16, cloth) + metal * .4;
}"
## Μαλλιά: λεπτές τρίχες, χωρίς γυαλάδα πλαστικού.
const HAIR := "shader_type spatial; render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
float rnd(float x){ return fract(sin(x * 91.7) * 4375.5); }
void fragment(){
	vec4 c = texture(tex, UV); vec2 g = vec2(dFdx(UV.x), dFdy(UV.y)); float l = dot(c.rgb, vec3(.33));
	float a = UV.x * 340.0 + sin(UV.y * 23.0) * 5.0; float s = mix(rnd(floor(a)), rnd(floor(a) + 1.0), smoothstep(0.0, 1.0, fract(a))); float keep = 1.0 - smoothstep(.0012, .004, length(g));
	c.rgb = mix(vec3(l), c.rgb, .45) * .7; ALBEDO = c.rgb * mix(.55, .22 + .72 * s, keep); ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = .42; ROUGHNESS = .85; SPECULAR = .12 + .2 * s * keep;
}"
## Τζάμια της μάσκας με μάτια βαθιά πίσω τους. Τα αντίγραφα δεν έχουν μάτια. alive: 0 σβήνει τα μάτια, wide: φόβος, fog: αχνός από την ανάσα.
const LENS := "shader_type spatial;
uniform sampler2D dirt : source_color, filter_linear_mipmap, repeat_enable;
uniform float alive = 1.0; uniform float blink = 0.0; uniform float wide = 0.0; uniform float fog = 0.0; uniform vec2 gaze = vec2(0.0); uniform vec3 iris : source_color = vec3(.20, .11, .05); uniform vec3 skin : source_color = vec3(.62, .44, .35);
void fragment(){
	vec2 p = UV; float edge = length(p * vec2(1.13, 1.0)); vec3 v = vec3(dot(VIEW, TANGENT), dot(VIEW, BINORMAL), max(dot(VIEW, NORMAL), .3)); vec2 o = v.xy / v.z; o *= min(1.0, .9 / max(length(o), .001)); vec2 q = (p - o * .34) / .66; q.y -= .04;
	float sgn = 1.0 - 2.0 * UV2.x; q.x *= sgn; float open = mix(.34, .48, wide) * (1.0 - blink); float x = q.x; float arch = max(1.0 - x * x, 0.0); float up = open * pow(arch, .62) * (1.0 - .10 * x) + .03 * x; float lo = open * .66 * pow(arch, .8) - .03 * x;
	float ed = max(fwidth(q.y) * 1.4, .02); float eye = smoothstep(-ed, ed, min(up - q.y, q.y + lo)) * step(abs(x), 1.0);
	vec2 e = q - vec2(gaze.x * sgn, gaze.y) * .24 + vec2(.0, .02); float r = length(e); float ang = atan(e.y, e.x + .0001);
	vec3 c = mix(vec3(.40, .355, .32), vec3(.30, .13, .11), smoothstep(.34, .95, abs(q.x)) * .9); c = mix(c, vec3(.30, .07, .06), .55 * smoothstep(.86, 1.0, sin(ang * 23.0 + sin(r * 31.0) * 1.6)) * smoothstep(.34, .6, r));
	float ray = .75 + .25 * sin(ang * 31.0 + sin(r * 60.0)) * sin(ang * 13.0); float ir = .335; float pu = mix(.155, .10, wide);
	c = mix(c, iris * ray * (.30 + r * 2.2) * (1.0 - .85 * smoothstep(ir * .74, ir, r)), smoothstep(ir + ed, ir - ed, r)); c = mix(c, vec3(.002), smoothstep(pu + ed, pu - ed, r)); c *= .22 + .78 * smoothstep(-.02, .26, up - q.y); c *= .6 + .4 * smoothstep(-.02, .12, q.y + lo);
	vec3 s = skin * (.55 - .30 * smoothstep(.2, 1.0, length(q * vec2(.7, .9)))); s *= 1.0 - .6 * exp(-pow((q.y - up - .15) * 13.0, 2.0)) * arch; s *= 1.0 - .35 * exp(-pow((q.y + lo + .16) * 9.0, 2.0)) * arch; s = mix(s, vec3(.20, .07, .055), .45 * exp(-pow((q.y + lo + .03) * 16.0, 2.0)) * arch);
	float lash = exp(-pow((q.y - up - .02) * 20.0, 2.0)) * smoothstep(1.05, .9, abs(x)); s *= 1.0 - .9 * lash;
	vec3 a = mix(s, c, eye) * (1.0 - smoothstep(.45, .98, edge) * .93) * alive;
	float d = texture(dirt, UV * .21 + UV2 * .37).g; float grime = smoothstep(.40, .80, d + smoothstep(.45, 1.05, edge) * .55) * .75;
	a = mix(a * .58 + vec3(.004, .005, .005), vec3(.055, .05, .042), grime) + vec3(.13, .14, .14) * fog * smoothstep(-.1, -.95, p.y + sin(p.x * 5.0) * .06);
	ALBEDO = a; ROUGHNESS = clamp(.07 + grime * .45 + fog * .2, 0.0, 1.0); SPECULAR = .75;
}"
static var _code := {}
static func _shader(c: String) -> ShaderMaterial:
	if not _code.has(c): var s := Shader.new(); s.code = Hall.actor(c, .55 if c in [Subscriber.SKIN, Subscriber.HEAD] else 1.0); _code[c] = s
	var m := ShaderMaterial.new(); m.shader = _code[c]; m.set_shader_parameter("mz_map", Mood.map); return m

## Απλό υλικό, το χρησιμοποιεί το τέρας.
static func _skin(n: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_texture = Kit.pic("res://people/%s.webp" % n); m.normal_enabled = true; m.normal_texture = Kit.pic("res://people/%s_n.webp" % n); m.roughness_texture = Kit.pic("res://people/%s_r.webp" % n)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; m.metallic_specular = .4; return m

static func _wear(n: String) -> ShaderMaterial:
	var m := _shader(BODY)
	for q in [["tex", ""], ["nrm", "_n"], ["rgh", "_r"]]: m.set_shader_parameter(q[0], Kit.pic("res://people/%s%s.webp" % [n, q[1]]))
	m.set_shader_parameter("weave", Kit.tex("cloth")); m.set_shader_parameter("weave_n", Kit.tex("cloth_n")); m.set_shader_parameter("rubber", 1.0 if n == "mask" else 0.0); return m

## Κάθε τζάμι παίρνει δικές του συντεταγμένες: κέντρο στο 0, άκρη στο 1. Από αυτές ζωγραφίζονται τα μάτια.
static func _lens(arr: Array) -> void:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var uv := PackedVector2Array(); var u2 := PackedVector2Array(); var tn := PackedFloat32Array(); var lo := [Vector3.INF, Vector3.INF]; var hi := [-Vector3.INF, -Vector3.INF]
	for p in v: var s := int(p.x > 0); lo[s] = lo[s].min(p); hi[s] = hi[s].max(p)
	for p in v: var s := int(p.x > 0); var q: Vector3 = (p - (lo[s] + hi[s]) / 2) / ((hi[s].y - lo[s].y) / 2); uv.append(Vector2(q.x, q.y)); u2.append(Vector2(s, 0)); tn.append_array([1.0, 0.0, 0.0, 1.0])
	arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_TEX_UV2] = u2; arr[Mesh.ARRAY_TANGENT] = tn

## Διαβάζει people/*.bin (φτιάχνονται με το Blender, tools/blender/). Επιστρέφει [πλέγμα, στοιχεία, κινήσεις].
static func read(path: String, mats: Dictionary, shape := Callable()) -> Array:
	var f := FileAccess.open(path, FileAccess.READ); var size := f.get_32(); var b := f.get_buffer(f.get_length() - 4).decompress(size, FileAccess.COMPRESSION_BROTLI); var hn := b.decode_u32(0)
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
		var n := int(su[2]) * 4; arr[Mesh.ARRAY_INDEX] = b.slice(at, at + n).to_int32_array(); at += n
		if su[0] == "glass": _lens(arr)
		if shape.is_valid(): shape.call(arr, su[0], h)
		me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); me.surface_set_material(me.get_surface_count() - 1, mats[su[0]])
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
	if _glass == null: _glass = _shader(LENS)
	var mask := _wear("mask"); mask.set_shader_parameter("tint", {"manos": Color(.62, .60, .58), "sarri": Color(1.25, 1.22, 1.12), "vergou": Color(.86, .95, .74), "maria": Color(.72, .78, .88)}[k])
	var hair := _shader(HAIR); hair.set_shader_parameter("tex", Kit.pic("res://people/%s_hair.webp" % k))
	_body[k] = read("res://people/%s.bin" % k, {k: _wear(k), "mask": mask, "glass": _glass, "hair": hair}); return _body[k]

func _on_bone(i: int, origin: Vector3) -> Node3D:
	var ba := BoneAttachment3D.new(); sk.add_child(ba); ba.bone_name = H.bones[i]; return _pv(origin - rest[i], ba)

func _ready() -> void:
	var B := body_of(kind); H = B[1]; clips = B[2]; sk = Skeleton3D.new(); add_child(sk); var nb: int = H.bones.size()
	for i in nb: rest.append(Vector3(H.rest[i][0], H.rest[i][1], H.rest[i][2])); sk.add_bone(H.bones[i]); ix[H.bones[i]] = i; pose.append(Quaternion.IDENTITY); tmp.append(Quaternion.IDENTITY)
	for i in nb:
		if H.up[i] >= 0: sk.set_bone_parent(i, int(H.up[i]))
		sk.set_bone_rest(i, Transform3D(Basis(), rest[i] - (rest[int(H.up[i])] if H.up[i] >= 0 else Vector3.ZERO)))
	sk.reset_bone_poses(); var mi := MeshInstance3D.new(); mi.mesh = B[0]; sk.add_child(mi); mi.skin = sk.create_skin_from_rest_transforms(); mi.skeleton = mi.get_path_to(sk); mi.custom_aabb = AABB(Vector3(-1, -.2, -1), Vector3(2, 2.4, 2))
	for i in H.surfaces.size():
		if H.surfaces[i][0] == "glass": eyes = _shader(LENS); eyes.set_shader_parameter("dirt", Kit.tex("cloth")); mi.set_surface_override_material(i, eyes)
	eyes.set_shader_parameter("iris", {"manos": Color("4a3220"), "sarri": Color("56665a"), "vergou": Color("5f4a30"), "maria": Color("55646e")}[kind]); eyes.set_shader_parameter("skin", {"manos": Color("a87a5c"), "sarri": Color("c8a48c"), "vergou": Color("cfa890"), "maria": Color("bb937a")}[kind]); eyes.set_shader_parameter("alive", 0.0 if copy else 1.0)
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
	Kit.blob(self, .5)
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
	if alive and act != "":
		var c: Dictionary = clips[act]; var u := act_t / float(c.len); var e := smoothstep(0.0, .12, u) * smoothstep(0.0, .12, 1.0 - u); var r2 := sample(c, u, nb, tmp)
		if act == "stumble": root += r2 * e; for n in SHIELD: pose[ix[n]] = pose[ix[n]].slerp(tmp[ix[n]], e)
		elif gait < .5:      # στέκεται: όλο το σώμα
			root = root.lerp(r2, e); for i in nb: pose[i] = pose[i].slerp(tmp[i], e)
		else: for n in SHIELD: pose[ix[n]] = pose[ix[n]].slerp(tmp[ix[n]], e)      # περπατάει: κοιτάζει πίσω χωρίς να σταματήσει
	if alive and cower_k > .002:
		var e := smoothstep(0.0, 1.0, cower_k); var r2 := sample(clips.cower, fposmod(t / clips.cower.len, 1.0), nb, tmp); root = root.lerp(r2, e)
		for i in nb: pose[i] = pose[i].slerp(tmp[i], e)
	if alive and talk_k > .002:
		var c: Dictionary = clips.talk if (kind in ["manos", "maria"]) != (talk_n % 3 == 2) else clips.talk2; var e := smoothstep(0.0, 1.0, talk_k) * (1.0 - .6 * gait); sample(c, fmod(talk_t / c.len, 1.0), nb, tmp)
		for n in SHIELD: pose[ix[n]] = pose[ix[n]].slerp(tmp[ix[n]], e)
	if alive and fear > .002:
		var e := smoothstep(0.0, 1.0, fear) * (.9 - .5 * gait); sample(clips.fear, 0, nb, tmp)
		for n in SHIELD: pose[ix[n]] = pose[ix[n]].slerp(tmp[ix[n]], e)
		var sh := .012 * e; pose[ix.chest] = Quaternion(Vector3.RIGHT, sin(t * 31.0) * sh) * pose[ix.chest]; pose[ix.head] = Quaternion(Vector3.BACK, sin(t * 27.0 + 1.0) * sh) * pose[ix.head]
	if shield > .002:
		var e := smoothstep(0.0, 1.0, shield); sample(clips.shield, 0, nb, tmp)
		for n in SHIELD: pose[ix[n]] = pose[ix[n]].slerp(tmp[ix[n]], e)
	if limp > 0:
		sample(clips.limp, 0, nb, tmp); root = root.lerp(Vector3.ZERO, limp)
		for i in nb: pose[i] = pose[i].slerp(tmp[i], limp)
	if alive and limp <= 0: _life(nb)
	var lk := (look + head_g.x * .5 * (1.0 - limp)) * (1.0 - limp) * (1.0 - .35 * shield); pose[ix.chest] = Quaternion(Vector3.UP, lk * .15) * pose[ix.chest]; pose[ix.neck] = Quaternion(Vector3.UP, lk * .30) * pose[ix.neck]; pose[ix.head] = Quaternion(Vector3.UP, lk * .42) * pose[ix.head]
	pose[ix.head] = pose[ix.head] * Quaternion(Vector3.RIGHT, (nod + head_g.y * .25) * (1.0 - limp) * (1.0 - .6 * shield))
	for i in nb: sk.set_bone_pose_rotation(i, pose[i])
	sk.set_bone_pose_position(0, rest[0] + root)

## Όσα κάνει ένα ζωντανό σώμα πάνω από την κίνηση: αλλάζει πόδι, ανασαίνει με τους ώμους, γέρνει στη στροφή, γνέφει όσο μιλάει.
func _life(nb: int) -> void:
	var still := 1.0 - clampf(gait, 0.0, 1.0); var seed_ := float(kind.hash() % 97)
	var w := (sin(t * .53 + seed_) + .6 * sin(t * .31 + seed_ * 2.0)) * .6      # βάρος από το ένα πόδι στο άλλο
	_turn_bone("spine", Vector3.BACK, w * .022 * still + lean.x * .6); _turn_bone("chest", Vector3.BACK, -w * .012 * still + lean.x * .4); _turn_bone("head", Vector3.BACK, -w * .02 * still - lean.x * .5)
	_turn_bone("spine", Vector3.RIGHT, lean.y)
	var br := sin(fmod(t, lerpf(3.4, 1.9, fear)) / lerpf(3.4, 1.9, fear) * TAU) * lerpf(1.0, 2.2, fear)
	_turn_bone("chest", Vector3.RIGHT, -br * .012); _turn_bone("neck", Vector3.RIGHT, br * .008)
	_turn_bone("clavL", Vector3.BACK, br * .018); _turn_bone("clavR", Vector3.BACK, -br * .018)
	if talk_k > .002:      # μικρά νεύματα στον ρυθμό της φράσης
		_turn_bone("head", Vector3.RIGHT, (sin(talk_t * 5.1) * .5 + sin(talk_t * 2.3 + 1.0)) * .035 * talk_k); _turn_bone("head", Vector3.BACK, sin(talk_t * 1.7) * .03 * talk_k)

func _turn_bone(n: String, axis: Vector3, a: float) -> void:
	var i: int = ix[n]; pose[i] = Quaternion(axis, a) * pose[i]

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
			var best := -1; var bd := 1e9
			for i in range(6, trail.size()):
				var q: float = (trail[i] - position).length()
				if q < bd and plan.sees(position, trail[i]): bd = q; best = i      # μόνο ίχνη που δεν έχουν τοίχο ανάμεσα
			var next: Vector3 = trail[maxi(6, best - 1)] if best >= 0 else goal
			if best < 0:      # κανένα ίχνος σε ευθεία: από τα κελιά του ορόφου
				var road := plan.path(Plan.cell(position), Plan.cell(goal))
				if road.size() > 1: next = Vector3(road[1].x * Plan.C, 0, road[1].y * Plan.C)
			var tn := next - position; tn.y = 0
			v = clampf(to.length() * 2.2, .6, 3.0); v = minf(v, go_v + d * 7.0)
			if tn.length() > .01: position = plan.collide(position + tn.normalized() * minf(v * d, tn.length()), .2); rotation.y = lerp_angle(rotation.y, atan2(tn.x, tn.z), minf(1, d * 7))
	if dest != null:
		var to: Vector3 = dest - position; to.y = 0
		if to.length() < .06: dest = route.pop_front()
		else:
			v = minf(pace, go_v + d * 5.0)
			if route.is_empty(): v = minf(v, .35 + to.length() * 3.0)      # φρενάρει πριν σταθεί
			position += to.normalized() * minf(v * d, to.length()); rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1, d * 6))
	var accel := (v - go_v) / maxf(d, .001); go_v = v
	if v < .05 and face_player:
		var to := player - position; rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1, d * 2.5))
	elif v < .05 and stare != null: var to: Vector3 = stare - position; rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1, d * 5))
	# στροφή επιτόπου: μικρά βήματα αντί να γλιστρά
	var spin := wrapf(rotation.y - last_yaw, -PI, PI) / maxf(d, .001); var dy := absf(spin)
	lean = lean.lerp(Vector2(clampf(-spin * v * .025, -.09, .09), clampf(accel * .025, -.05, .08)), minf(1, d * 5)); last_yaw = rotation.y; turn = lerpf(turn, clampf(dy - .25, 0.0, .5) if v < .05 else 0.0, minf(1, d * 6)); sp = lerpf(sp, v, minf(1, d * 7))
	gait = lerpf(gait, 1.0 if v > .05 else turn, minf(1, d * 8)); var n0 := int(phase * 2.0)
	phase += (v if v > .05 else turn * 1.4) * d / lerpf(clips.walk.len, clips.run.len, smoothstep(1.75, 2.6, sp))
	if int(phase * 2.0) != n0 and v > .05: stepped.emit()
	if not copy: glare = minf(1, glare + d * 2.2) if lit else maxf(0, glare - d * 1.2)
	# κρύβει τα μάτια για λίγο, μετά συνηθίζει το φως και μισοκλείνει τα μάτια. Αν τον αφήσεις στο σκοτάδι, το ξανακάνει
	if glare > .45: dazzled += d
	elif glare <= 0: dazzled = maxf(0, dazzled - d * .5)
	shield = lerpf(shield, 1.0 if glare > .45 and dazzled < 1.7 else 0.0, minf(1, d * (6 if dazzled < 1.7 else 3)))
	var want := 0.0; var near := (player - position).length()
	if face_player and near < 6: want = clampf(wrapf(atan2(player.x - position.x, player.z - position.z) - rotation.y, -PI, PI), -1.0, 1.0)
	var st := minf(d, .05); look_v += ((want - look) * 30.0 - look_v * 10.0) * st; look += look_v * st; _alive(d, player, near); _acts(d); _pose(d)
	var k := fmod(t, lerpf(3.4, 1.9, fear)) / 1.5
	puff.visible = not copy and not quiet and k < 1.0; badge.visible = not quiet
	if puff.visible: puff.position = Vector3(H.mouth[0] + .03, H.mouth[1] + k * .05, H.mouth[2] + .06 + k * .28); puff.scale = Vector3.ONE * (.35 + k * .8); puff_m.albedo_color = Color(.5, .52, .55) * (sin(k * PI) * .34)

## Μεγάλες κινήσεις: διπλώνει όταν το τέρας είναι πολύ κοντά, κοιτάζει πίσω, φτιάχνει τη μάσκα, σκοντάφτει.
func _acts(d: float) -> void:
	var on := not copy and not quiet and limp <= 0 and shield < .1
	cower_k = move_toward(cower_k, 1.0 if on and scared > .7 and gait < .15 and not talking else 0.0, d * 3.0)
	if act != "":
		act_t += d
		if act_t >= float(clips[act].len) or talking or not on or (act == "fix" and (gait > .2 or scared > .3)): act = ""
		return
	act_in -= d
	if act_in > 0 or not on or talking or cower_k > 0: return
	var moving := gait > .6
	if moving: act = "stumble" if follow and acts_rng.randf() < .25 else "look"; act_in = acts_rng.randf_range(5.0, 9.0)
	else: act = "look" if scared > .25 or acts_rng.randf() < .4 else "fix"; act_in = acts_rng.randf_range(4.0, 8.0)
	act_t = 0.0

## Μικρές κινήσεις που δείχνουν άνθρωπο: βλέμμα, βλεφάρισμα, χέρια όταν μιλάει, φόβος. Τα αντίγραφα δεν κάνουν τίποτα από αυτά.
func _alive(d: float, player: Vector3, near: float) -> void:
	var on := not copy and not quiet; eyes.set_shader_parameter("alive", 1.0 if on else 0.0)
	if not on: head_g = Vector2.ZERO; nod = 0.0; return
	if talking and talk_k < .05: talk_t = 0.0; talk_n += 1
	talk_k = lerpf(talk_k, 1.0 if talking else 0.0, minf(1, d * 4)); talk_t += d; fear = lerpf(fear, scared, minf(1, d * 3))
	# κοιτάζει εσένα, και πού και πού αλλού. Όταν φοβάται, πιο συχνά και πίσω του
	glance_t -= d
	if glance_t <= 0:
		var away := randf() < (.25 if talking else lerpf(.45, .75, fear)); glance = Vector2(randf_range(.35, 1.0) * (1 if randf() < .5 else -1), randf_range(-.4, .3)) if away else Vector2.ZERO; glance_t = randf_range(.5, 1.3) * (1.0 - .5 * fear) if away else randf_range(1.4, 3.6) * (1.0 - .6 * fear)
	gaze = gaze.lerp(glance if near < 6 else Vector2.ZERO, minf(1, d * 16)); eyes.set_shader_parameter("gaze", gaze + Vector2(sin(t * 7.3), sin(t * 9.1)) * .025)
	head_g = head_g.lerp(glance, minf(1, d * 3.5)); nod = lerpf(nod, clampf(atan2(H.eye[1] - 1.62, maxf(near, .5)), -.25, .25) if near < 3 else 0.0, minf(1, d * 3))
	blink -= d
	if blink < -.16: blink = randf_range(1.6, 4.5) * (1.0 - .5 * fear) if randf() > .15 else .12
	eyes.set_shader_parameter("blink", maxf(maxf(shield, glare * .28), sin(clampf(-blink / .16, 0, 1) * PI))); eyes.set_shader_parameter("wide", fear); eyes.set_shader_parameter("fog", clampf(sin(clampf(fmod(t, lerpf(3.4, 1.9, fear)) / 2.2, 0, 1) * PI), 0, 1) * lerpf(.35, .8, fear))
