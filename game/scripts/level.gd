class_name Level
extends Node3D
## Οι διάδρομοι από το Blender (tools/blender/make_level.py). Το φως είναι ψημένο ανά λάμπα σε τρία κανάλια,
## έτσι κάθε λάμπα τρεμοπαίζει, σβήνει ή κοκκινίζει χωρίς δυναμικά φώτα. Ο φακός πέφτει κανονικά από πάνω.
const LAYER := 512
const K := 2.6            # ένταση του ψημένου φωτός
var chunks: Array = []
var mats: Array[ShaderMaterial] = []
var cols := PackedColorArray()
var poss := PackedVector4Array()
var pal := PackedVector3Array()
var solids := []            # Rect2 των αντικειμένων στο πάτωμα

const CODE := "shader_type spatial;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D light : filter_linear, repeat_disable;
uniform sampler2D light_ao : filter_linear, repeat_disable;
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform vec4 lamp[32];
uniform vec4 lpos[32];
uniform vec3 pal[64];
uniform float gloss = 1.0;
uniform float bump = 1.0;
varying flat ivec3 id;
varying vec3 tint;
varying vec3 wp;
void vertex(){ id = ivec3(CUSTOM0.rgb + .5); tint = pal[int(CUSTOM0.a + .5)]; wp = VERTEX; }
#ifdef SPEC
float tube(vec4 l, vec3 r, vec3 n, float a){
	vec3 ax = l.w > .5 ? vec3(.62, 0.0, 0.0) : vec3(0.0, 0.0, .62); vec3 l0 = l.xyz - ax - wp; vec3 ld = ax * 2.0; float rl = dot(r, ld);
	float t = clamp((dot(r, l0) * rl - dot(l0, ld)) / (dot(ld, ld) - rl * rl + .0001), 0.0, 1.0); vec3 p = l0 + ld * t; vec3 c = dot(p, r) * r - p; p += c * clamp(.05 / max(length(c), .001), 0.0, 1.0);
	float d2 = dot(p, p); vec3 v = p * inversesqrt(d2); float c2 = max(dot(r, v), 0.0); float a2 = clamp(a + .05 / sqrt(d2), 0.0, 1.0);
	float q = a2 * a2; float k = c2 * c2 * (q - 1.0) + 1.0; return a / a2 * q / (k * k) * step(0.0, dot(n, v)) / (1.0 + d2 * .12);
}
#endif
void fragment(){
	vec3 w = wp; vec4 t = texture(alb, UV); vec3 m = texture(nm, UV).rgb;
#ifdef MAPPED
	vec3 lm = texture(light, UV2).rgb; float ao = texture(light_ao, UV2).r;
#else
	vec3 lm = COLOR.rgb; float ao = COLOR.a;
#endif
	lm *= lm;
	vec3 c = t.rgb; float r = m.b * gloss;
#ifdef TINTED
	c *= mix(vec3(1.0), tint * 2.0, t.a);
#elif defined(PLAIN)
	c *= tint;
#endif
	vec3 n = vec3(m.rg * 2.0 - 1.0, 0.0);
#ifdef WALL
	float s = w.x + w.z; vec3 g = texture(grime, vec2(s * .21, -w.y * .16 + s * .013)).rgb; float run = g.g * smoothstep(.5, 2.9, w.y); float low = smoothstep(.55, .0, w.y);
	c *= mix(vec3(1.0), vec3(.34, .29, .22), clamp(run * .85 + low * (.45 + g.b * .5), 0.0, 1.0)); c *= mix(vec3(1.0), vec3(.42, .42, .33), g.r * .75 * smoothstep(1.2, 2.6, w.y)); c *= .82 + .3 * g.b; r = mix(r, .28, run * .6);
#endif
#ifdef GROUND
	vec3 g = texture(grime, w.xz * .137).rgb; vec3 g2 = texture(grime, w.zx * .43 + .2).rgb; float wet = smoothstep(.52, .78, g.r * .9 + (g2.b - .5) * .35); float dirt = clamp((1.0 - ao) * 1.5 + g2.r * .35, 0.0, 1.0);
	c = mix(c, vec3(.060, .047, .034), dirt * .72 * (.6 + .6 * g2.b)); r = mix(r, .85, dirt * .8); c *= mix(1.0, .42, wet); r = mix(r, .13, wet); n.xy *= mix(1.0, .10, wet);
#endif
	n.xy *= bump; n.z = sqrt(max(1.0 - dot(n.xy, n.xy), .05)); vec3 vn = normalize(TANGENT * n.x + BINORMAL * n.y + NORMAL * n.z); vec3 wn = mat3(INV_VIEW_MATRIX) * vn;
	vec3 L0 = lamp[id.x].rgb; vec3 L1 = lamp[id.y].rgb; vec3 L2 = lamp[id.z].rgb;
	vec3 e = c * (L0 * lm.r + L1 * lm.g + L2 * lm.b);
	// το ανάγλυφο φαίνεται και στο ψημένο φως
	vec3 up = normalize(lpos[id.x].xyz - w) * lm.r + normalize(lpos[id.y].xyz - w) * lm.g + normalize(lpos[id.z].xyz - w) * lm.b; vec3 gn = mat3(INV_VIEW_MATRIX) * NORMAL; float ul = max(length(up), .001); up /= ul;
	e *= clamp(1.0 + (dot(up, wn) - dot(up, gn)) * 1.6, .25, 2.0);
#ifdef SPEC
	vec3 v = normalize(CAMERA_POSITION_WORLD - w); vec3 rf = reflect(-v, wn); float a = max(r * r, .012); float f = .035 + .75 * pow(1.0 - clamp(dot(v, wn), 0.0, 1.0), 5.0) * (1.0 - r);
	e += f * .075 * (L0 * smoothstep(.0, .05, lm.r) * tube(lpos[id.x], rf, wn, a) + L1 * smoothstep(.0, .05, lm.g) * tube(lpos[id.y], rf, wn, a) + L2 * smoothstep(.0, .05, lm.b) * tube(lpos[id.z], rf, wn, a));
#endif
	ALBEDO = c * mix(.35, 1.0, ao); NORMAL = vn; ROUGHNESS = clamp(r, .05, 1.0); SPECULAR = .45; EMISSION = e; AO = ao; AO_LIGHT_AFFECT = 0.0;
}"
const GLOW := "shader_type spatial; render_mode unshaded; uniform vec4 lamp[32]; varying flat int id[3]; varying vec3 wp; uniform vec4 lpos[32];
void vertex(){ wp = VERTEX; int b = int(CUSTOM0.r + .5); for (int k = 1; k < 3; k++) { int q = int(CUSTOM0[k] + .5); if (distance(lpos[q].xyz, wp) < distance(lpos[b].xyz, wp)) b = q; } id[0] = b; }
void fragment(){ vec3 c = lamp[id[0]].rgb; ALBEDO = c * 2.2 + c.r * .5 + .02; }"
## υλικό: [κώδικας, υφή, γυαλάδα, ανάγλυφο]
const MATS := {"floor": ["MAPPED GROUND SPEC", "floor", 1.0, 1.0], "plaster": ["MAPPED WALL", "plaster", 1.0, 1.25], "plaster-": ["WALL", "plaster", 1.0, 1.25], "paint": ["MAPPED WALL TINTED SPEC", "paint", 1.0, 1.0], "paint-": ["WALL TINTED SPEC", "paint", 1.0, 1.0],
	"ceil": ["MAPPED", "ceil", 1.0, 1.0], "ceil-": ["PLAIN", "ceil", 1.0, 1.0], "metal-": ["TINTED SPEC", "metal", .9, .8], "conc-": ["PLAIN", "conc", 1.0, 1.0], "paper-": ["PLAIN", "conc", 1.0, .3]}

func _ready() -> void:
	var f := FileAccess.open("res://level/corridors.bin", FileAccess.READ); var size := f.get_32(); var b := f.get_buffer(f.get_length() - 4).decompress(size, FileAccess.COMPRESSION_DEFLATE)
	var hn := b.decode_u32(0); var h: Dictionary = JSON.parse_string(b.slice(4, 4 + hn).get_string_from_utf8()); var at := 4 + hn; var made := {}
	cols.resize(32); poss.resize(32)
	for i in h.lamps.size(): poss[i] = Vector4(h.lamps[i][0] * Plan.C, Plan.H - .09, h.lamps[i][1] * Plan.C, 1.0 if h.alongx[i] else 0.0)
	for q in h.pal: pal.append(Vector3(q[0], q[1], q[2]))
	pal.resize(64)
	for q in h.solids: solids.append(Rect2(q[0] - q[2] / 2, q[1] - q[3] / 2, q[2], q[3]))
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var nodes := {}
	for su in h.surfaces:
		var v := int(su[2]); var arr := []; arr.resize(Mesh.ARRAY_MAX)
		var o := at
		arr[Mesh.ARRAY_VERTEX] = b.slice(o, o + v * 12).to_vector3_array(); o += v * 12; arr[Mesh.ARRAY_NORMAL] = b.slice(o, o + v * 12).to_vector3_array(); o += v * 12
		arr[Mesh.ARRAY_TANGENT] = b.slice(o, o + v * 16).to_float32_array(); o += v * 16; arr[Mesh.ARRAY_TEX_UV] = b.slice(o, o + v * 8).to_vector2_array(); o += v * 8
		arr[Mesh.ARRAY_TEX_UV2] = b.slice(o, o + v * 8).to_vector2_array(); o += v * 8; arr[Mesh.ARRAY_COLOR] = b.slice(o, o + v * 16).to_color_array(); o += v * 16
		arr[Mesh.ARRAY_CUSTOM0] = b.slice(o, o + v * 16).to_float32_array(); o += v * 16
		var ix := b.slice(o, o + int(su[3]) * 4).to_int32_array(); at = o + int(su[3]) * 4
		# χαρτογραφημένες και μη επιφάνειες έχουν άλλο υλικό
		var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]; var a := PackedInt32Array(); var c := PackedInt32Array()
		for i in range(0, ix.size(), 3): (a if uv2[ix[i]].x >= 0.0 else c).append_array([ix[i], ix[i + 1], ix[i + 2]])
		var k := "%d|%d" % [su[1][0], su[1][1]]
		if not nodes.has(k): var n := Node3D.new(); add_child(n); nodes[k] = n; chunks.append({"node": n, "pos": Vector3((su[1][0] * 3 + 1) * Plan.C, 0, (su[1][1] * 3 + 1) * Plan.C)})
		for q in [[a, su[0]], [c, su[0] + "-"]]:
			if q[0].is_empty(): continue
			var ar := arr.duplicate(); ar[Mesh.ARRAY_INDEX] = q[0]; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, fmt); if not made.has(q[1]): made[q[1]] = _mat(q[1])
			var mi := Kit.inst(me, made[q[1]], nodes[k]); mi.layers = LAYER; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q[1] in ["metal-", "plaster-", "paint-", "plaster", "paint"] or q[1].begins_with("p_") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _mat(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); var sh := Shader.new(); var d: Array = ["PLAIN SPEC", n.trim_suffix("-").substr(2), 1.0, 1.0] if n.begins_with("p_") else MATS.get(n, [])
	if d.is_empty(): sh.code = GLOW
	else:
		var defs := ""
		for x in d[0].split(" "): defs += "#define %s\n" % x
		sh.code = CODE.replace("shader_type spatial;", "shader_type spatial;\n" + defs)
	m.shader = sh; m.set_shader_parameter("lpos", poss); m.set_shader_parameter("pal", pal); mats.append(m)
	if not d.is_empty():
		m.set_shader_parameter("alb", load("res://level/%s_d.webp" % d[1])); m.set_shader_parameter("nm", load("res://level/%s_m.webp" % d[1])); m.set_shader_parameter("light", load("res://level/light.webp")); m.set_shader_parameter("light_ao", load("res://level/light_ao.webp"))
		m.set_shader_parameter("grime", load("res://level/grime.webp")); m.set_shader_parameter("gloss", d[2]); m.set_shader_parameter("bump", d[3])
	return m

## Χρώμα επί ένταση για κάθε λάμπα, από το World.step.
func light(i: int, c: Color) -> void: cols[i] = Color(c.r * K, c.g * K, c.b * K)
func flush(player: Vector3) -> void:
	for m in mats: m.set_shader_parameter("lamp", cols)
	for c in chunks: c.node.visible = Vector2(c.pos.x - player.x, c.pos.z - player.z).length() < 28.0
