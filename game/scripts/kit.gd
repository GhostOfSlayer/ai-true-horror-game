class_name Kit
extends RefCounted
## Βοηθοί για υλικά και πλέγματα.
static var _tex := {}

## Οι υφές του χώρου και των ανθρώπων ανοίγουν από τα ίδια τα webp, όλες μαζί σε παράλληλα νήματα.
## Στο κινητό διαβάζονται έτοιμες από το small/ (tools/small.gd): μικρότερες, και μένουν συμπιεσμένες και στην κάρτα.
static var _pics := {}
static var small := "small" in OS.get_cmdline_user_args()      # στις εικόνες και στις μετρήσεις: -- small
const PEOPLE := ["manos", "maria", "sarri", "vergou", "mask"]
static func _open(p: String) -> Image:
	var s := "res://small/%s.bin" % p.get_file().get_basename()
	if (small or not FileAccess.file_exists(p)) and FileAccess.file_exists(s):
		var f := FileAccess.open(s, FileAccess.READ); var w := f.get_16(); var h := f.get_16(); var fm := f.get_32(); var n := f.get_32()
		return Image.create_from_data(w, h, true, fm, f.get_buffer(f.get_length() - 12).decompress(n, FileAccess.COMPRESSION_BROTLI))
	return _webp(p)
static func _webp(p: String) -> Image:
	var im := Image.new(); im.load_webp_from_buffer(FileAccess.get_file_as_bytes(p)); var w := im.get_width()
	if small and not p.contains("/light") and (w > 1024 or p.ends_with("_m.webp") or p.begins_with("res://level/") and w <= 512): im.resize(w / 2, im.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	if not p.contains("/light"): im.generate_mipmaps()
	return im
static func open_all() -> void:
	var L := []; for d in ["res://level/", "res://people/"]: for f in DirAccess.get_files_at(d): if f.ends_with(".webp"): L.append(d + f)
	if L.size() < 20:      # το πακέτο κινητού δεν έχει τα μεγάλα
		for f in DirAccess.get_files_at("res://small"): if f.ends_with(".bin"): L.append("res://%s/%s.webp" % ["people" if f.begins_with("sub") or f.get_basename().get_slice("_", 0) in PEOPLE else "level", f.get_basename()])
	var im := []; im.resize(L.size())
	# ο browser δεν έχει νήματα: εκεί μία μία, και το WorkerThreadPool ούτε να αναφέρεται με το όνομά του
	var wp: Object = Engine.get_singleton("WorkerThreadPool") if not OS.has_feature("web") else null
	if wp: wp.wait_for_group_task_completion(wp.add_group_task(func(i: int) -> void: im[i] = _open(L[i]), L.size(), -1, true))
	else: for i in L.size(): im[i] = _open(L[i])
	for i in L.size(): _pics[L[i]] = ImageTexture.create_from_image(im[i]); im[i] = null
static func pic(p: String) -> Texture2D:
	if not _pics.has(p): _pics[p] = ImageTexture.create_from_image(_open(p))
	return _pics[p]

## Ένα Shader για κάθε κώδικα. Κάθε αντικείμενο Shader μεταφράζεται χωριστά από την κάρτα (4-8 φορές), ακόμη κι αν ο κώδικας είναι ίδιος: στον browser αυτό είναι πάγωμα.
static var _shaders := {}
static func shader(code: String) -> Shader:
	if not _shaders.has(code): var s := Shader.new(); s.code = code; _shaders[code] = s
	return _shaders[code]

static func tex(n: String) -> Texture2D:
	if not _tex.has(n):
		var im: Image = (load("res://tex/%s.png" % n) as Texture2D).get_image()
		if im.is_compressed(): im.decompress()
		im.generate_mipmaps(); _tex[n] = ImageTexture.create_from_image(im)
	return _tex[n]

static func mat(t: String, rough := .9, col := Color.WHITE, metal := 0.0, vcol := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = rough; m.metallic = metal; m.vertex_color_use_as_albedo = vcol
	m.metallic_specular = .4
	if t != "":
		m.albedo_texture = tex(t); m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var nn: String = ("wall_n" if t.begins_with("wall") else t + "_n")
		if ResourceLoader.exists("res://tex/%s.png" % nn): m.normal_enabled = true; m.normal_texture = tex(nn); m.normal_scale = .9
	return m

static func glow(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = col; m.disable_fog = false; return m

static func inst(me: Mesh, m: Material, parent: Node3D, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = me; mi.material_override = m; mi.position = pos; parent.add_child(mi); return mi

static func box(size: Vector3, pos: Vector3, m: Material, parent: Node3D) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = size; return inst(b, m, parent, pos)

static func cyl(r: float, h: float, pos: Vector3, m: Material, parent: Node3D, rot := Vector3.ZERO, sides := 14, top := -1.0) -> MeshInstance3D:
	var c := CylinderMesh.new(); c.top_radius = r if top < 0 else top; c.bottom_radius = r; c.height = h; c.radial_segments = sides; c.rings = maxi(1, int(h / 1.5))
	var mi := inst(c, m, parent, pos); mi.rotation = rot; return mi

static func ball(r: Vector3, pos: Vector3, m: Material, parent: Node3D, seg := 14) -> MeshInstance3D:
	var s := SphereMesh.new(); s.radius = 1; s.height = 2; s.radial_segments = seg; s.rings = seg / 2
	var mi := inst(s, m, parent, pos); mi.scale = r; return mi

static func text(s: String, pos: Vector3, yaw: float, px: int, col: Color, parent: Node3D, shaded := true, f := "sofia") -> Label3D:
	var l := Label3D.new(); l.text = L10n.t(s); l.set_meta("src", s); l.add_to_group("tr"); l.font = load("res://fonts/%s.ttf" % f); l.font_size = px; l.pixel_size = .002; l.modulate = col
	l.outline_size = 0; l.position = pos; l.rotation.y = yaw; l.shaded = shaded; l.double_sided = false; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; parent.add_child(l); return l

## Σωλήνας γύρω από καμπύλη. r: Array από float ή Vector2 (πλάτος, βάθος).
static func tube(p: Array, r: Array, sides := 10, cap := true) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := p.size(); var u := Vector3.RIGHT
	for i in n:
		var dir: Vector3 = (p[mini(i + 1, n - 1)] - p[maxi(i - 1, 0)]).normalized()
		u = u - dir * u.dot(dir)
		u = u.normalized() if u.length() > .05 else dir.cross(Vector3.FORWARD).normalized()
		var v := dir.cross(u)
		var rr: Vector2 = r[i] if r[i] is Vector2 else Vector2(r[i], r[i])
		for k in sides:
			var a := TAU * k / sides
			st.set_normal((u * cos(a) / maxf(rr.x, .001) + v * sin(a) / maxf(rr.y, .001)).normalized()); st.set_uv(Vector2(float(k) / sides, float(i) / n))
			st.add_vertex(p[i] + u * cos(a) * rr.x + v * sin(a) * rr.y)
	for i in n - 1:
		for k in sides:
			var a := i * sides + k; var b := i * sides + (k + 1) % sides
			for x in [a, a + sides, b, b, a + sides, b + sides]: st.add_index(x)
	if cap:
		for e in [0, n - 1]:
			st.set_normal((p[e] - p[1 if e == 0 else n - 2]).normalized()); st.add_vertex(p[e])
			var c := n * sides + (0 if e == 0 else 1)
			for k in sides:
				var a: int = e * sides + k; var b: int = e * sides + (k + 1) % sides
				for x in ([c, a, b] if e == 0 else [c, b, a]): st.add_index(x)
	return st.commit()

static func ao(d: float) -> float: return lerpf(.38, 1.0, smoothstep(-.1, .8, d))

## Μαλακή σκιά κάτω από μια μορφή.
static var _blob: ShaderMaterial
static func blob(parent: Node3D, r: float) -> MeshInstance3D:
	if _blob == null: _blob = ShaderMaterial.new(); _blob.shader = shader("shader_type spatial; render_mode unshaded, depth_draw_never, shadows_disabled; void fragment(){ float d = length(UV - .5) * 2.0; ALBEDO = vec3(0.0); ALPHA = .72 * pow(max(1.0 - d, 0.0), 1.4); }")
	var q := PlaneMesh.new(); q.size = Vector2(r, r) * 2.0; var m := inst(q, _blob, parent, Vector3(0, .012, 0)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m
