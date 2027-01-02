class_name Warm
extends CanvasLayer
## Ετοιμάζει από πριν όλα τα προγράμματα της κάρτας γραφικών, ένα σε κάθε καρέ, με μπάρα. Αλλιώς τα ετοιμάζει όλα μαζί το πρώτο καρέ της βάρδιας,
## και στον browser αυτό ήταν πάγωμα μισού λεπτού. Ζωγραφίζει κάθε υλικό πολύ κάτω από τον όροφο, με τα ίδια φώτα που έχει ο παίκτης:
## κοντά (φτάνουν όλα), μακριά (μόνο ο φακός), και σε πολλά αντίτυπα όπου το παιχνίδι το χρησιμοποιεί έτσι.
const AT := Vector3(0, -120, 0)
var m: Node
var todo: Array = []             # [υλικό, σε πολλά αντίτυπα]
var n := 0
var at := 0
var room := Node3D.new()
var bar := Control.new()
var was_torch := false
var lit := false
var wait := 2

static func wanted(m_: Node) -> bool: return m_.get_tree().current_scene == m_ and DisplayServer.get_name() != "headless"

func _ready() -> void:
	layer = 60; m.add_child(room); room.position = AT
	bar.set_anchors_preset(Control.PRESET_FULL_RECT); bar.mouse_filter = Control.MOUSE_FILTER_STOP; bar.draw.connect(_draw_bar); add_child(bar)
	var seen := {}; _walk(m, seen)
	for c in Kit._shaders: if not seen.has(Kit._shaders[c]): seen[Kit._shaders[c]] = true; var q := ShaderMaterial.new(); q.shader = Kit._shaders[c]; todo.append([q, false])
	n = todo.size(); was_torch = m.torch.visible

func _walk(o: Node, seen: Dictionary) -> void:
	for c in o.get_children(): _walk(c, seen)
	if o is Label3D:      # οι πινακίδες: το υλικό τους το φτιάχνει η μηχανή
		var k := "label%s%s%s%s%s%s" % [o.shaded, o.billboard, o.alpha_cut, o.no_depth_test, o.double_sided, o.texture_filter]
		if seen.has(k): return
		seen[k] = true; var c := Label3D.new()
		for f in ["shaded", "billboard", "alpha_cut", "no_depth_test", "double_sided", "texture_filter", "font", "font_size", "outline_size", "pixel_size"]: c.set(f, o.get(f))
		c.text = "16"; todo.append([c, false]); return
	if not o is GeometryInstance3D: return
	var many := o is MultiMeshInstance3D or o is CPUParticles3D; var l: Array = [o.material_override, o.material_overlay]; var me: Mesh = o.mesh if o is MeshInstance3D or o is CPUParticles3D else o.multimesh.mesh if o is MultiMeshInstance3D and o.multimesh else null
	if me: for i in me.get_surface_count(): l.append(me.surface_get_material(i)); if o is MeshInstance3D: l.append(o.get_surface_override_material(i))
	for q in l:
		if q == null: continue
		var k: Variant = q.shader if q is ShaderMaterial else _key(q)
		if many: k = str(k) + "+"
		if not seen.has(k): seen[k] = true; todo.append([q, many])

## Δύο απλά υλικά με τις ίδιες επιλογές μοιράζονται το ίδιο πρόγραμμα.
func _key(q: Material) -> String:
	if not q is BaseMaterial3D: return str(q.get_rid())
	var s := "%d %d %d %d %d %d %d" % [q.transparency, q.shading_mode, q.blend_mode, q.cull_mode, q.depth_draw_mode, q.billboard_mode, q.texture_filter]
	for f in ["normal_enabled", "emission_enabled", "rim_enabled", "clearcoat_enabled", "ao_enabled", "backlight_enabled", "uv1_triplanar", "vertex_color_use_as_albedo", "disable_receive_shadows", "no_depth_test", "disable_fog", "proximity_fade_enabled", "distance_fade_mode"]: s += str(int(q.get(f)))
	return s + str(q.roughness_texture != null) + str(q.metallic_texture != null) + str(q.emission_operator)

## Ένα βήμα. true όταν τελειώσουν όλα.
func step() -> bool:
	if wait > 0: wait -= 1; return false      # πρώτα να φανεί η οθόνη
	for c in room.get_children(): c.queue_free()
	if at >= n:
		print("warm ", n)
		for q in todo: if q[0] is Label3D: q[0].free()
		m.torch.visible = was_torch; room.queue_free(); queue_free(); return true
	# στον browser φτάνει μία φορά (κοίτα τα αόρατα φώτα στο main), αλλού χωρίς φακό και με φακό, κοντά και μακριά
	var web := OS.has_feature("web"); m.torch.visible = lit or web; var i := at
	if lit or web: at += 1
	lit = not lit and not web
	m.cam.global_position = AT; m.cam.global_rotation = Vector3.ZERO
	var q: Array = todo[i]; var me := QuadMesh.new(); me.size = Vector2(.5, .5)
	if q[0] is Label3D: var la: Label3D = q[0].duplicate(); la.position.z = -1.6; room.add_child(la); bar.queue_redraw(); return false
	me.material = q[0]
	for z in ([-1.6] if web else [-1.6, -11.0]):
		var o: GeometryInstance3D
		if q[1]: var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = me; mm.instance_count = 2; mm.set_instance_transform(0, Transform3D.IDENTITY); mm.set_instance_transform(1, Transform3D(Basis.IDENTITY, Vector3(.1, .1, .1))); o = MultiMeshInstance3D.new(); o.multimesh = mm
		else: o = MeshInstance3D.new(); o.mesh = me
		o.position = Vector3(0 if z > -5.0 else .8, 0, z); room.add_child(o)
	bar.queue_redraw(); return false

func _draw_bar() -> void:
	var s := bar.size; bar.draw_rect(Rect2(Vector2.ZERO, s), Color.BLACK); var w := minf(420.0, s.x * .5); var p := Vector2(s.x / 2 - w / 2, s.y * .56); var f: Font = m.hud.sofia
	bar.draw_string(f, Vector2(0, s.y * .48), L10n.t("Ανάβουν τα φώτα του ορόφου"), HORIZONTAL_ALIGNMENT_CENTER, s.x, 30, Color(.80, .77, .68))
	bar.draw_rect(Rect2(p, Vector2(w, 3)), Color(.80, .77, .68, .20)); bar.draw_rect(Rect2(p, Vector2(w * at / maxi(n, 1), 3)), Color(.80, .77, .68))
