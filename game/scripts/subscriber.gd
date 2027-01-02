class_name Subscriber
extends Node3D
## Ο Συνδρομητής. Δεν βλέπει, ακούει: βήματα, φωνές, κουδούνια. Σέρνει το καλώδιό του σε όλο τον όροφο.
signal stepped
signal caught
signal heard
const EAR := Vector3(0, .40, .26)       # μέσα στο πάνω άκρο του ακουστικού, μετρημένο από το κόκαλο του κεφαλιού
const TRAIL := 90
const GAP := .15
var plan: Plan
var sk: Skeleton3D
var H: Dictionary
var clips: Dictionary
var pose: Array[Quaternion] = []
var tmp: Array[Quaternion] = []
var rest: Array[Vector3] = []
var sp := 0.0
var gait := 0.0
var lean := Vector2.ZERO        # x: γέρνει στη στροφή, y: γέρνει μπροστά όταν ορμά
var last_yaw := 0.0
var ear := 0.0                 # πόσο έχει γυρίσει το κεφάλι προς τον ήχο
var ear_to := 0.0
var bone := {}
var rear := 9.0                # χρόνος από τη στιγμή που σε άκουσε
var search_k := 0.0
const RISE := 6.0              # πιο κοντά από τόσο τρέχει όρθιος, πιο μακριά στα τέσσερα
var tall := false
var rise := 9.0                # πόσο έχει προχωρήσει η εναλλαγή από τα τέσσερα στα δύο (0..1)
var crawl_k := 0.0
var near := 99.0               # απόσταση από τον παίκτη
var arms_back := false
var grab := false              # στο πιάσιμο: χέρια γύρω από το πρόσωπό σου
var body: Node3D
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
var help := 0                  # 0 ως 4: όσο σε πιάνει στο ίδιο κεφάλαιο, ακούει πιο κοντά και κυνηγάει πιο αργά
var heat := 0.0                # 0 αδιάφορο, 1 σε ψάχνει: ακούει πιο μακριά, τρέχει πιο γρήγορα, κόβει τον δρόμο σου
var ahead: PackedVector2Array = []   # ο δρόμος που έχει μπροστά του ο παίκτης
var rest_t := 0.0              # ησυχία: αφού σε άκουσε από κοντά και έφυγε, μένει μακριά λίγη ώρα
var auto_roam := true         # μετά το άκουσμα φεύγει μόνο του

## Δέρμα πτώματος: πιο βαθιές σκιές στις ζάρες, σκουραίνει στις άκρες, υγρό εκεί που είναι λείο.
const SKIN := "shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D rgh : filter_linear_mipmap;
void fragment(){
	vec3 a = texture(tex, UV).rgb; float l = dot(a, vec3(.3, .59, .11)); a = mix(vec3(l) * vec3(1.02, 1.0, .90), a, .62); a *= mix(.42, 1.12, smoothstep(.02, .17, l)); vec3 n = texture(nrm, UV).rgb;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); float r = texture(rgh, UV).r; a *= 1.0 - .62 * smoothstep(.25, 1.0, f); a *= 1.0 - .8 * smoothstep(.10, .45, length(n.xy - .5));
	ALBEDO = pow(a, vec3(1.3, 1.36, 1.42)) * .6; NORMAL_MAP = n; NORMAL_MAP_DEPTH = 1.35; ROUGHNESS = clamp(r * .88, .2, 1.0); SPECULAR = .5;
}"

const HEAD := "shader_type spatial; render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D rgh : filter_linear_mipmap;
void fragment(){ ALBEDO = texture(tex, UV).rgb * vec3(.62, .57, .54); NORMAL_MAP = texture(nrm, UV).rgb; ROUGHNESS = texture(rgh, UV).r; SPECULAR = .28; }"
## Φως από πίσω: γράφει το περίγραμμα του κεφαλιού και του καλωδίου πάνω στο σκοτάδι, στο χρώμα της λάμπας που έχει πίσω του.
const RIM := "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled; uniform vec3 col = vec3(0.0); uniform vec3 dir = vec3(0.0, 1.0, 0.0);
void fragment(){ vec3 n = normalize(NORMAL); float f = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0); vec3 b = normalize((VIEW_MATRIX * vec4(dir, 0.0)).xyz); ALBEDO = col * pow(f, 2.0) * (.22 + .78 * max(dot(n, b), 0.0)); }"
## Πόσα εκατοστά παχαίνει κάθε μέλος, για να διαβάζεται από μακριά: πόδια και χέρια ναι, κεφάλι όχι.
const FAT := {"hips": .8, "spine": .9, "chest": .6, "neck": 1.1, "arm": 1.2, "fore": 1.5, "hand": 1.0, "leg": 1.7, "shin": 1.5, "foot": .9, "toe": .7, "ix1": .7, "ix2": .5, "md1": .7, "md2": .5, "tb1": .7, "tb2": .5}
const COIL := [Vector3(0, 2.13, -.02), Vector3(-.05, 1.95, -.19), Vector3(-.11, 1.65, -.25), Vector3(-.09, 1.28, -.26), Vector3(-.12, .80, -.42), Vector3(-.08, .30, -.50), Vector3(0, .045, -.70)]
var rim := ShaderMaterial.new()
var ear_glow: MeshInstance3D     # το λαμπάκι της γραμμής μέσα στο ακουστικό: ανάβει όσο ακούει
var ear_mat: StandardMaterial3D
var ear_light: OmniLight3D

func _shape(arr: Array, n: String, h: Dictionary) -> void:
	if n != "sub": return
	var fat := PackedFloat32Array(); for b: String in h.bones: fat.append(float(FAT.get(b, FAT.get(b.left(-1), 0.0))) * .01)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]; var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]; var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	for i in v.size():
		var p := v[i]; var k := 0.0; var cable := false
		if p.z < -.14 or p.y > 1.95 and p.z < .0:
			for q in COIL.size() - 1: if Geometry3D.get_closest_point_to_segment(p, COIL[q], COIL[q + 1]).distance_to(p) < .052: cable = true; break
		if cable: k = .0065
		else: for j in 4: k += fat[bo[i * 4 + j]] * we[i * 4 + j]
		v[i] = p + nn[i] * k
	arr[Mesh.ARRAY_VERTEX] = v

func pivot(p: Vector3, parent: Node3D) -> Node3D:
	var n := Node3D.new(); n.position = p; parent.add_child(n); return n

func _init(p: Plan) -> void: plan = p

func _ready() -> void:
	mat.albedo_color = Color(.014, .011, .012); mat.roughness = .5; mat.metallic_specular = .36; mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	body = pivot(Vector3.ZERO, self)
	# σώμα, κεφάλι και κινήσεις από το Blender
	var skin := Person._shader(SKIN)
	for q in [["tex", ""], ["nrm", "_n"], ["rgh", "_r"]]: skin.set_shader_parameter(q[0], Kit.pic("res://people/sub%s.webp" % q[1]))
	var bake := Person._shader(HEAD)
	for q in [["tex", ""], ["nrm", "_n"], ["rgh", "_r"]]: bake.set_shader_parameter(q[0], Kit.pic("res://people/subhead%s.webp" % q[1]))
	var B := Person.read("res://people/sub.bin", {"sub": skin, "subhead": bake}, _shape); H = B[1]; clips = B[2]; sk = Skeleton3D.new(); body.add_child(sk); var nb: int = H.bones.size()
	for i in nb: rest.append(Vector3(H.rest[i][0], H.rest[i][1], H.rest[i][2])); sk.add_bone(H.bones[i]); bone[H.bones[i]] = i; pose.append(Quaternion.IDENTITY); tmp.append(Quaternion.IDENTITY)
	for i in nb:
		if H.up[i] >= 0: sk.set_bone_parent(i, int(H.up[i]))
		sk.set_bone_rest(i, Transform3D(Basis(), rest[i] - (rest[int(H.up[i])] if H.up[i] >= 0 else Vector3.ZERO)))
	sk.reset_bone_poses(); var mi := MeshInstance3D.new(); mi.mesh = B[0]; sk.add_child(mi); mi.skin = sk.create_skin_from_rest_transforms(); mi.skeleton = mi.get_path_to(sk); mi.custom_aabb = AABB(Vector3(-1.6, -.2, -1.6), Vector3(3.2, 3.4, 3.2))
	Kit.blob(self, .75); var rs := Shader.new(); rs.code = RIM; rim.shader = rs; mi.material_overlay = rim
	for q in ["pk1L", "pk2L", "pk1R", "pk2R"]: sk.set_bone_pose_scale(bone[q], Vector3.ONE * .02)      # τέσσερα δάχτυλα, να μην μπλέκονται
	var ba := BoneAttachment3D.new(); sk.add_child(ba); ba.bone_name = "head"; ear_mat = Kit.glow(Color.BLACK); ear_mat.albedo_texture = Kit.tex("halo"); ear_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; ear_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; ear_mat.disable_fog = true
	var qm := QuadMesh.new(); qm.size = Vector2(.34, .34); ear_glow = Kit.inst(qm, ear_mat, ba, EAR); ear_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ear_light = OmniLight3D.new(); ear_light.light_color = Color(1, .12, .05); ear_light.omni_range = 2.4; ear_light.light_specular = .3; ear_light.position = EAR + Vector3(0, 0, .12); ba.add_child(ear_light)
	var hp := []; var hr := []
	for i in 13: hp.append(Vector3(cos(i * TAU / 6) * .042, .046 + sin(i * TAU / 6) * .042, (i / 12.0 - .5) * GAP * 1.12)); hr.append(.0125)
	cord.transform_format = MultiMesh.TRANSFORM_3D; cord.mesh = Kit.tube(hp, hr, 4, false); cord.instance_count = TRAIL; cord.visible_instance_count = 0
	cord_node = MultiMeshInstance3D.new(); cord_node.multimesh = cord; cord_node.material_override = Hall.plain(Color(.05, .04, .04), .5); cord_node.top_level = true; cord_node.custom_aabb = AABB(Vector3(-5, -1, -5), Vector3(60, 5, 60)); add_child(cord_node)
	_layers(self); visible = false; rng.randomize()

func _layers(n: Node) -> void:
	if n is VisualInstance3D: n.layers = 1 << 12
	for c in n.get_children(): _layers(c)

func place(p: Vector3, m := "stand", facing := 0.0) -> void:
	position = p; mode = m; grab = false; rest_t = 0.0; tall = false; rise = 9.0; crawl_k = 1.0; visible = m != "off"; rotation.y = facing; way.clear(); bend = 0; bend_to = 0; trail.clear()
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
	if plan.dist(position, p) > loud * (1.0 + heat * .4) * (1.0 - help * .15): return
	if mode != "hunt": heard.emit(); rear = 0.0
	go(p, lerpf(3.05, 3.75, heat), "hunt")

func ring(p: Vector3) -> bool:
	if not mode in ["roam", "hunt", "listen", "stand", "ring"]: return false
	go(p, 2.5, "ring"); bend_to = 0; wait = 11.0; return true

func roam(player: Vector3, want := 9.0) -> void:
	if rest_t > 0: want = maxf(want, 20.0)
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
	t += d; deaf = maxf(0, deaf - d); rest_t = maxf(0, rest_t - d)
	var to := player - position; to.y = 0; var dist := to.length(); var v := 0.0; near = dist
	match mode:
		"listen":
			_face(to, d, 5.0); wait -= d; bend_to = 1.0 if dist < 2.0 else .25
			if dist < 2.3 and moving > .12 and wait < 5.0 - help * .4 and kill: caught.emit(); return
			if wait <= 0:
				bend_to = 0; deaf = 3.5; rest_t = lerpf(24.0, 12.0, heat)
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
	if dist < keep and mode != "script" and dist > .01: position = plan.collide(position - to / dist * minf(keep - dist, d * 2.5 if mode == "listen" else 9.0), .3)      # ποτέ πίσω μέσα από τοίχο
	elif mode == "script" and v > 0 and dist < .95 and dist > .01:      # σε προσπερνάει από το πλάι, ποτέ από μέσα σου
		var n := to / dist; var side := Vector3(n.z, 0, -n.x); if not way.is_empty() and side.dot(way[0] - position) < 0: side = -side
		position = plan.collide(player - n * .95 + side * speed * d, .3)
	# το κεφάλι γυρίζει προς τον ήχο: όσο ακούει προς εσένα, όσο περπατά προς εκεί που πάει
	var at: Vector3 = to if mode == "listen" else (way[0] - position if not way.is_empty() else Vector3.ZERO)
	ear_to = clampf(wrapf(atan2(at.x, at.z) - rotation.y, -PI, PI), -.9, .9) if at.length() > .1 else 0.0
	bend = lerpf(bend, bend_to, minf(1, d * 2.6)); _pose(d, v)

func _listen(s: float) -> void: mode = "listen"; way.clear(); wait = s

func _face(v: Vector3, d: float, k := 6.0) -> void:
	if v.length() > .05: rotation.y = lerp_angle(rotation.y, atan2(v.x, v.z), minf(1, d * k))

func _walk(d: float) -> float:
	if way.is_empty(): return 0.0
	var speed := self.speed * (1.0 - help * .09) if mode in ["hunt", "final"] else self.speed
	var to: Vector3 = way[0] - position; to.y = 0; var l := to.length()
	if l < .12 or (way.size() > 1 and l < .5): way.pop_front(); return speed
	var step_to := position + to / l * minf(speed * d, l)
	var a := Plan.cell(position); var b := Plan.cell(step_to)
	if mode in ["roam", "hunt", "ring"] and a != b and Plan.GATES.has(plan.edge(a, b)) and plan.blocked(a, b): way.clear(); return 0.0      # ρολό έκλεισε στον δρόμο του
	position = step_to; _face(to, d); stride += speed * d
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

## Σπασμωδική κίνηση: ο χρόνος προχωρά με μικρά άλματα, σαν χαλασμένο φιλμ.
func _pose(d: float, v: float) -> void:
	sp = lerpf(sp, v, minf(1, d * 6)); gait = lerpf(gait, 1.0 if v > 0 else 0.0, minf(1, d * 7)); var hunt := smoothstep(2.3, 3.1, sp); phase += v * d / lerpf(clips.walk.len, clips.hunt.len, hunt)
	if near < RISE and not tall:
		tall = true
		if hunt > .5: rise = 0.0; crawl_k = 0.0
	elif near > RISE + 3.0: tall = false
	if rise < 1.0:
		rise += v * d / clips.rise.len; phase = fposmod(rise, 1.0)
		if not tall: rise = 9.0
	crawl_k = move_toward(crawl_k, 0.0 if tall else 1.0, d * 4.0)
	var nb := rest.size(); var root := Person.sample(clips.stand, fposmod(snappedf(t, .07) / clips.stand.len, 1.0), nb, pose); var u := fposmod(snappedf(phase, 1.0 / 22.0), 1.0)
	if gait > .01:
		var g := smoothstep(0.0, 1.0, gait)
		if hunt < .99: root = root.lerp(Person.sample(clips.walk, u, nb, tmp), g); _mix(g)
		if hunt > .01 and rise < 1.0:
			# η κίνηση από το Blender αντικαθιστά τον βηματισμό· στην αρχή της σβήνει ό,τι έμεινε από τη φάση των τεσσάρων
			var k := smoothstep(0.0, .12, rise)
			if k < .99: root = root.lerp(Person.sample(clips.crawl, u, nb, tmp), g * hunt); _mix(g * hunt)
			root = root.lerp(Person.sample(clips.rise, snappedf(rise, 1.0 / 40.0), nb, tmp), g * hunt * k); _mix(g * hunt * k)
		else:
			if hunt > .01 and crawl_k < .99: root = root.lerp(Person.sample(clips.hunt, u, nb, tmp), g * hunt); _mix(g * hunt)
			if hunt > .01 and crawl_k > .01: root = root.lerp(Person.sample(clips.crawl, u, nb, tmp), g * hunt * crawl_k); _mix(g * hunt * crawl_k)
	search_k = move_toward(search_k, 1.0 if v <= 0 and mode in ["roam", "stand"] else 0.0, d * 1.5); rear += d
	if search_k > .01: root = root.lerp(Person.sample(clips.search, fposmod(snappedf(t, .05) / clips.search.len, 1.0), nb, tmp), search_k); _mix(search_k)
	if rear < clips.rear.len:
		var k: float = rear / clips.rear.len; var e := smoothstep(0.0, .15, k) * smoothstep(0.0, .2, 1.0 - k); root = root.lerp(Person.sample(clips.rear, k, nb, tmp), e); _mix(e)
	if bend > .01: root = root.lerp(Person.sample(clips.listen, fposmod(snappedf(t, .05) / clips.listen.len, 1.0), nb, tmp), bend); _mix(bend)
	if grab: root = Person.sample(clips.grab, fposmod(t / clips.grab.len, 1.0), nb, pose)
	else: _weight(d, v)
	for i in nb: sk.set_bone_pose_rotation(i, pose[i])
	if grab or arms_back:      # μούρη με μούρη τα χέρια μένουν δίπλα στο κεφάλι του: αλλιώς περνούν μέσα από την κάμερα και κόβονται
		var back := smoothstep(1.3, .55, near) if grab else 0.0; arms_back = grab
		for q in ["armL", "armR"]: var i: int = bone[q]; sk.set_bone_pose_position(i, rest[i] - rest[int(H.up[i])] + Vector3(.10 if q == "armL" else -.10, .02, -.42) * back)
	sk.set_bone_pose_position(0, rest[0] + root); sk.set_bone_pose_scale(bone.head, Vector3.ONE * (1.0 if grab else lerpf(1.0, 1.3, smoothstep(3.5, 9.0, near))))
	# το λαμπάκι: αργός σφυγμός όσο γυρνάει, σταθερό και δυνατό όταν σε ακούει
	var on := 1.0 if mode in ["listen", "hunt", "final"] or rear < 2.0 else .35 + .45 * pow(maxf(0.0, sin(t * 2.1)), 3.0)
	if grab: on = 0.0
	ear_mat.albedo_color = Color(1, .10, .04) * on * lerpf(.35, .8, smoothstep(2.0, 14.0, near)); ear_glow.scale = Vector3.ONE * lerpf(.5, 1.25, smoothstep(3.0, 16.0, near)); ear_light.light_energy = on * .9; ear_light.visible = near < 14.0

## Βάρος πάνω από τη σπασμωδική κίνηση: γέρνει στις στροφές και στο ξεκίνημα, ανασαίνει βαριά, τινάζει το κεφάλι.
func _weight(d: float, v: float) -> void:
	var spin := wrapf(rotation.y - last_yaw, -PI, PI) / maxf(d, .001); last_yaw = rotation.y
	lean = lean.lerp(Vector2(clampf(-spin * v * .035, -.16, .16), clampf((v - sp) * .08, -.08, .16)), minf(1, d * 4))
	ear = lerpf(ear, ear_to, minf(1, d * 3.0)); var br := sin(t * (1.6 + gait * 2.4)) * (.035 - .015 * gait)
	var jerk := maxf(0.0, sin(snappedf(t, .07) * .9) - .97) * 12.0      # πού και πού ένα απότομο τίναγμα
	_turn_bone("spine", Vector3.BACK, lean.x * .6); _turn_bone("chest", Vector3.BACK, lean.x * .5); _turn_bone("spine", Vector3.RIGHT, lean.y)
	var low: float = crawl_k * gait * smoothstep(2.3, 3.1, sp) * (1.0 if rise >= 1.0 else 0.0); if low > .01: _turn_bone("neck", Vector3.RIGHT, -.25 * low); _turn_bone("head", Vector3.RIGHT, .65 * low)      # στα τέσσερα κρατάει το ακουστικό όρθιο, να το βλέπεις
	_turn_bone("chest", Vector3.RIGHT, br); _turn_bone("clavL", Vector3.BACK, br * 1.5); _turn_bone("clavR", Vector3.BACK, -br * 1.5)
	_turn_bone("neck", Vector3.UP, ear * .35); _turn_bone("head", Vector3.UP, ear * .5); _turn_bone("head", Vector3.BACK, ear * .25 - lean.x + jerk)

func _turn_bone(n: String, axis: Vector3, a: float) -> void:
	var i: int = bone[n]; pose[i] = Quaternion(axis, a) * pose[i]

func _mix(k: float) -> void:
	for i in pose.size(): pose[i] = pose[i].slerp(tmp[i], k)
