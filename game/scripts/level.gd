class_name Level
extends Node3D
## Οι διάδρομοι από το Blender (tools/blender/make_level.py). Το φως είναι ψημένο ανά λάμπα σε τρία κανάλια,
## έτσι κάθε λάμπα τρεμοπαίζει, σβήνει ή κοκκινίζει χωρίς δυναμικά φώτα. Ο φακός πέφτει κανονικά από πάνω.
const LAYER := 512
const K := 2.6            # ένταση του ψημένου φωτός
var chunks := {}            # κομμάτι -> {node, room}
var keys := {}              # δωμάτιο ή σημάδι πτέρυγας -> λάμπες
var see := {}               # κελί -> κομμάτια που φαίνονται από εκεί
var mats: Array[ShaderMaterial] = []
var cols := PackedColorArray()
var poss := PackedVector4Array()
var coldk := Vector3.ONE * .1
var solids := []            # Rect2 των αντικειμένων στο πάτωμα

const UNPACK := "{ float q = CUSTOM0.a; vec3 u = vec3(mod(q, 256.0), mod(floor(q / 256.0), 256.0), floor(q / 65536.0)) / 255.0; tint = u * u * 1.3; }"
const CODE := "shader_type spatial;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D light : filter_linear, repeat_disable;
uniform sampler2D light_ao : filter_linear, repeat_disable;
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform vec4 lamp[40];
uniform vec4 lpos[40];
uniform float gloss = 1.0;
uniform float bump = 1.0;
varying flat ivec3 id;
varying vec3 tint;
varying vec3 wp;
//COLDV
void vertex(){ id = ivec3(CUSTOM0.rgb + .5); UNPACK wp = VERTEX; COLDU }
//HALLLIB
#ifdef SPEC
float tube(vec4 l, vec3 r, vec3 n, float a){
	vec3 ax = l.w > 1.5 ? vec3(.04, 0.0, 0.0) : l.w > .5 ? vec3(.62, 0.0, 0.0) : vec3(0.0, 0.0, .62); vec3 l0 = l.xyz - ax - wp; vec3 ld = ax * 2.0; float rl = dot(r, ld);
	float t = clamp((dot(r, l0) * rl - dot(l0, ld)) / (dot(ld, ld) - rl * rl + .0001), 0.0, 1.0); vec3 p = l0 + ld * t; vec3 c = dot(p, r) * r - p; p += c * clamp(.05 / max(length(c), .001), 0.0, 1.0);
	float d2 = dot(p, p); vec3 v = p * inversesqrt(d2); float c2 = max(dot(r, v), 0.0); float a2 = clamp(a + .05 / sqrt(d2), 0.0, 1.0);
	float q = a2 * a2; float k = c2 * c2 * (q - 1.0) + 1.0; return a / a2 * q / (k * k) * step(0.0, dot(n, v)) / (1.0 + d2 * .12);
}
#endif
void fragment(){
	vec3 w = wp; vec4 t = texture(alb, UV); t.a = clamp((t.a - .1) / .9, 0.0, 1.0); vec3 m = texture(nm, UV).rgb;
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
	c = mix(c, vec3(.060, .047, .034), dirt * .72 * (.6 + .6 * g2.b)); r = mix(r, .85, dirt * .8); c *= mix(1.0, .55, wet); r = mix(r, .13, wet); n.xy *= mix(1.0, .10, wet);
#endif
	n.xy *= bump; n.z = sqrt(max(1.0 - dot(n.xy, n.xy), .05)); vec3 vn = normalize(TANGENT * n.x + BINORMAL * n.y + NORMAL * n.z); vec3 wn = mat3(INV_VIEW_MATRIX) * vn;
	vec3 L0 = lamp[id.x].rgb; vec3 L1 = lamp[id.y].rgb; vec3 L2 = lamp[id.z].rgb;
	vec3 gn = mat3(INV_VIEW_MATRIX) * NORMAL; vec3 e = vec3(0.0);
	//OLD
	{ e = c * (L0 * lm.r + L1 * lm.g + L2 * lm.b);
	// το ανάγλυφο φαίνεται και στο ψημένο φως
	vec3 up = normalize(lpos[id.x].xyz - w) * lm.r + normalize(lpos[id.y].xyz - w) * lm.g + normalize(lpos[id.z].xyz - w) * lm.b; float ul = max(length(up), .001); up /= ul;
	e *= clamp(1.0 + (dot(up, wn) - dot(up, gn)) * 1.6, .25, 2.0);
#ifdef SPEC
	vec3 v = normalize(CAMERA_POSITION_WORLD - w); vec3 rf = reflect(-v, wn); float a = max(r * r, .012); float f = .035 + .75 * pow(1.0 - clamp(dot(v, wn), 0.0, 1.0), 5.0) * (1.0 - r);
	e += f * .075 * (L0 * smoothstep(.0, .05, lm.r) * tube(lpos[id.x], rf, wn, a) + L1 * smoothstep(.0, .05, lm.g) * tube(lpos[id.y], rf, wn, a) + L2 * smoothstep(.0, .05, lm.b) * tube(lpos[id.z], rf, wn, a));
#endif
	}
//HALL
	ALBEDO = c * mix(.35, 1.0, ao); NORMAL = vn; ROUGHNESS = clamp(r, .05, 1.0); SPECULAR = SHINE; EMISSION = e; AO = ao; AO_LIGHT_AFFECT = 0.0;
}"
const LIT := "shader_type spatial; render_mode unshaded; uniform vec4 lamp[40]; uniform float own = 1.0; varying vec3 tint; uniform vec4 lpos[40]; varying float k; void vertex(){ UNPACK float a = 0.0; float dm = 1e9; for (int i = 0; i < 3; i++) { int q = int(CUSTOM0[i] + .5); float d = distance(lpos[q].xyz, VERTEX); if (d < dm) { dm = d; a = max(lamp[q].r, max(lamp[q].g, lamp[q].b)); } } k = mix(clamp(a * .9, 0.0, 1.4), 1.0, own); } void fragment(){ ALBEDO = tint * 1.6 * k; }"
const PANEL := "shader_type spatial; uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nm; uniform vec4 lamp[40]; uniform vec4 lpos[40]; varying flat int id; varying vec3 wp;
void vertex(){ wp = VERTEX; int b = int(CUSTOM0.r + .5); for (int k = 1; k < 3; k++) { int q = int(CUSTOM0[k] + .5); if (distance(lpos[q].xyz, wp) < distance(lpos[b].xyz, wp)) b = q; } id = b; }
void fragment(){ vec3 t = texture(alb, UV).rgb; vec3 l = lamp[id].rgb; ALBEDO = t * .5; ROUGHNESS = .18; SPECULAR = .5; EMISSION = t * mix(l, vec3(max(l.r, max(l.g, l.b))), .55) * .42; }"
const GLOW := "shader_type spatial; render_mode unshaded; uniform vec4 lamp[40]; varying flat int id[3]; varying vec3 wp; uniform vec4 lpos[40];
void vertex(){ wp = VERTEX; int b = int(CUSTOM0.r + .5); for (int k = 1; k < 3; k++) { int q = int(CUSTOM0[k] + .5); if (distance(lpos[q].xyz, wp) < distance(lpos[b].xyz, wp)) b = q; } id[0] = b; }
void fragment(){ vec3 c = lamp[id[0]].rgb; ALBEDO = c * 2.2 + c.r * .5 + .02; }"
## υλικό: [κώδικας, υφή, γυαλάδα, ανάγλυφο]
const MATS := {"floor": ["MAPPED GROUND SPEC", "floor", 1.0, 1.0], "plaster": ["MAPPED WALL", "plaster", 1.0, 1.25], "plaster-": ["WALL", "plaster", 1.0, 1.25], "paint": ["MAPPED WALL TINTED SPEC", "paint", 1.0, 1.0], "paint-": ["WALL TINTED SPEC", "paint", 1.0, 1.0],
	"ceil": ["MAPPED", "ceil", 1.0, 1.0], "ceil-": ["PLAIN", "ceil", 1.0, 1.0], "metal-": ["TINTED SPEC", "metal", .9, .8], "conc-": ["PLAIN", "conc", 1.0, 1.0], "paper-": ["PLAIN", "conc", 1.0, .3],
	"tile": ["MAPPED WALL TINTED SPEC", "tile", 1.0, 1.0], "tfloor": ["MAPPED GROUND TINTED SPEC", "tile", 1.0, 1.0], "cwall": ["MAPPED WALL SPEC", "block", .9, 1.1], "cfloor": ["MAPPED GROUND SPEC", "slab", 1.0, 1.0], "cceil": ["MAPPED WALL", "slab", 1.0, .8],
	"wood-": ["PLAIN SPEC", "wood", .9, 1.0], "cloth-": ["PLAIN", "cloth", 1.0, 1.0], "card-": ["PLAIN", "card", 1.0, .6], "glass-": ["PLAIN SPEC", "wood", .16, .05]}

func _ready() -> void:
	Hall.globals(); Mood.globals()
	var f := FileAccess.open("res://level/corridors.bin", FileAccess.READ); var size := f.get_32(); var b := f.get_buffer(f.get_length() - 4).decompress(size, FileAccess.COMPRESSION_BROTLI)
	var hn := b.decode_u32(0); var h: Dictionary = JSON.parse_string(b.slice(4, 4 + hn).get_string_from_utf8()); var at := 4 + hn; var made := {}
	cols.resize(40); poss.resize(40)
	for i in h.lamps.size(): var q: Array = h.lamps[i]; poss[i] = Vector4(q[0], q[1], q[2], q[3]); if q[4] != "": (keys.get_or_add(q[4], []) as Array).append(i)
	see = h.see; coldk = Vector3(h.cold[0], h.cold[1], h.cold[2])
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
		var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]; var a := PackedInt32Array(); var c := PackedInt32Array(); var na := PackedInt32Array(); var nc := PackedInt32Array()
		var hall: bool = su[1][0] is float and int(su[1][1]) == 4; var vx: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var room: bool = su[1][0] is String; var k: String = str(su[1][0]) + "|0" if room else "%d|%d" % [su[1][0], su[1][1]]
		var shell: bool = su[0] in ["plaster", "paint", "floor", "ceil"]; var by_door: bool = not hall and not shell and not room and Mood.DOORS.any(func(q): return int(su[1][0]) == int(q[3] / Plan.C + .5) / 3 and int(su[1][1]) == int(q[5] / Plan.C + .5) / 3)
		if not hall and not by_door:      # τα πιο πολλά κομμάτια: μόνο χωρισμός σε χαρτογραφημένα και μη
			for i in range(0, ix.size(), 3):
				if uv2[ix[i]].x >= 0.0: a.append(ix[i]); a.append(ix[i + 1]); a.append(ix[i + 2])
				else: c.append(ix[i]); c.append(ix[i + 1]); c.append(ix[i + 2])
		else:
			for i in range(0, ix.size(), 3):
				var p0 := vx[ix[i]]; var p1 := vx[ix[i + 1]]; var p2 := vx[ix[i + 2]]
				if hall and su[0] in ["glow", "metal"] and _old_lamp(p0): continue      # οι λάμπες εδώ είναι του Hall
				if by_door and _at_door(p0) and _at_door(p1) and _at_door(p2): continue
				if hall and not shell and _old_rail(p0) and _old_rail(p1) and _old_rail(p2): continue
				var tri := [ix[i], ix[i + 1], ix[i + 2]]; var mapped := uv2[ix[i]].x >= 0.0
				if hall and minf(p0.z, minf(p1.z, p2.z)) < EDGE - .01: (na if mapped else nc).append_array(tri)      # οι άκρες του κομματιού που ανήκουν στους άλλους διαδρόμους
				if not hall or maxf(p0.z, maxf(p1.z, p2.z)) > EDGE + .01: (a if mapped else c).append_array(tri)
		if not nodes.has(k): var n := Node3D.new(); add_child(n); nodes[k] = n; chunks[k] = {"node": n, "room": su[1][0] if room else ""}
		for q in [[a, su[0], hall], [c, su[0] + "-", hall], [na, su[0], false], [nc, su[0] + "-", false]]:
			if q[0].is_empty(): continue
			var ar := arr.duplicate(); ar[Mesh.ARRAY_INDEX] = q[0]; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, fmt); var cut: bool = hall and not q[2]; var mk: String = q[1] + ("@" if q[2] else "~" if cut else ""); if not made.has(mk): made[mk] = _mat(q[1], q[2], cut)
			var mi := Kit.inst(me, made[mk], nodes[k]); mi.layers = LAYER * (2 if room else 1); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q[1] in ["metal-", "plaster-", "paint-", "plaster", "paint", "wood-", "cloth-", "card-", "tile", "cwall"] or q[1].begins_with("p_") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

const EDGE := 35.05             # εκεί αρχίζει ο νότιος διάδρομος
static func _old_lamp(p: Vector3) -> bool: return p.y > 2.70 and absf(p.z - 36.4) < .30 and Hall.LX.any(func(x): return absf(p.x - x) < .80)
## Η μπάρα του τοίχου περνούσε πάνω από την τζαμόπορτα.
static func _old_rail(p: Vector3) -> bool: return p.x < 1.62 and absf(p.z - 36.4) < 1.25 and p.y > .70 and p.y < 1.25

## Ό,τι στεκόταν μπροστά από μια τζαμόπορτα του Mood φεύγει. Το ίδιο κάνει και το cold.py.
static func _at_door(p: Vector3) -> bool:
	if p.y < .02 or p.y > 2.5: return false
	for q in Mood.DOORS:
		var d: float = ((p.x - q[3]) if q[2] == 0 else (p.z - q[5])) * q[6]; var a: float = (p.z - q[5]) if q[2] == 0 else (p.x - q[3])
		if d > -.2 and d < .34 and absf(a) < 1.25: return true
	return false

func _mat(n: String, hall := false, cut := false) -> ShaderMaterial:
	var m := ShaderMaterial.new(); var sh := Shader.new(); var d: Array = ["PLAIN SPEC", n.trim_suffix("-").substr(2), 1.0, 1.0] if n.begins_with("p_") else MATS.get(n, [])
	if n in ["lit-", "candle-"]: sh.code = LIT.replace("UNPACK", UNPACK); m.set_shader_parameter("own", 1.0 if n == "lit-" else 0.0)
	elif n == "panel-": sh.code = PANEL; m.set_shader_parameter("alb", Kit.pic("res://level/panel_d.webp"))
	elif d.is_empty(): sh.code = GLOW
	else:
		var defs := ""
		for x in d[0].split(" "): defs += "#define %s\n" % x
		defs += "#define SHINE %s\n" % (".22" if d[1] == "paint" else ".45")
		if hall and not Kit.small: defs += "#define HQ\n"
		if not hall and Kit.small: defs += "#define LITE\n"      # στο κινητό τα πατώματα αντιφεγγίζουν μόνο τα ανοίγματα και τις λάμπες
		var film: String = {"floor": "floor", "ceil": "ceil", "plaster": "wall", "paint": "wall", "plaster-": "wall", "paint-": "wall"}.get(n, "")
		if film != "" and not hall: defs += "#define FILMTEX\n"
		var body: String = CODE.replace("//HALLLIB", Hall.lib() + Hall.DECL).replace("//HALL", Hall.SURF).replace("//OLD", "if (w.z < 35.05) discard;\n\tif (false)") if hall else CODE.replace("//HALLLIB", Mood.lib() + Mood.DECL).replace("//HALL", Mood.SURF).replace("//OLD", "if (w.z > 35.05) discard;\n\tif (false)" if cut else "if (false)")
		sh.code = body.replace("//COLDV", "" if hall else "varying vec3 coldv;").replace("COLDU", "" if hall else "{ float q = UV2.y; coldv = vec3(mod(q, 256.0), mod(floor(q / 256.0), 256.0), floor(q / 65536.0)) / 255.0; }").replace("UNPACK", UNPACK).replace("shader_type spatial;", "shader_type spatial;\n" + defs)
		if not hall: Mood.dress(m); m.set_shader_parameter("light_cold", Kit.pic("res://level/light_cold.webp")); m.set_shader_parameter("coldk", coldk)
		if film != "" and not hall: m.set_shader_parameter("hl_d", Kit.pic("res://level/hall_%s_d.webp" % film)); m.set_shader_parameter("hl_n", Kit.pic("res://level/hall_%s_m.webp" % film))
	m.shader = sh; m.set_shader_parameter("lpos", poss); mats.append(m)
	if hall and not d.is_empty(): Hall.dress(m, {"floor": "floor", "ceil": "ceil"}.get(n, "wall"))
	if not d.is_empty():
		m.set_shader_parameter("alb", Kit.pic("res://level/%s_d.webp" % d[1])); m.set_shader_parameter("nm", Kit.pic("res://level/%s_m.webp" % d[1])); m.set_shader_parameter("light", Kit.pic("res://level/light.webp")); m.set_shader_parameter("light_ao", Kit.pic("res://level/light_ao.webp"))
		m.set_shader_parameter("grime", Kit.pic("res://level/grime.webp")); m.set_shader_parameter("gloss", d[2]); m.set_shader_parameter("bump", d[3])
	return m

## Χρώμα επί ένταση για κάθε λάμπα, από το World.step.
func light(i: int, c: Color) -> void: cols[i] = Color(c.r * K, c.g * K, c.b * K)
func flush(player: Vector3, open: Callable) -> void:
	for m in mats: m.set_shader_parameter("lamp", cols)
	var c := Plan.cell(player); var v: Array = see.get("%d,%d" % [c.x, c.y], [])
	for k in chunks: chunks[k].node.visible = k in v and (chunks[k].room == "" or open.call(chunks[k].room))

# ---------------------------------------------------------------- όσα κινούνται
const DYN := "shader_type spatial;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D nm : filter_linear_mipmap_anisotropic, repeat_enable; uniform float gloss = 1.0; uniform float bump = 1.0; uniform bool masked = false;
LIBvarying vec3 tint; varying vec3 wp;
void vertex(){ UNPACK wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){ vec4 t = texture(alb, UV); t.a = clamp((t.a - .1) / .9, 0.0, 1.0); vec3 m = texture(nm, UV).rgb; ALBEDO = t.rgb * (masked ? mix(vec3(1.0), tint * 2.0, t.a) : tint) * mix(.25, 1.0, COLOR.r); vec2 n = (m.rg - .5) * bump + .5; NORMAL_MAP = vec3(n, 1.0); ROUGHNESS = clamp(m.b * gloss, .06, 1.0); SPECULAR = .5; AO = COLOR.r; AO_LIGHT_AFFECT = .4; n = n * 2.0 - 1.0; EMISSION = mobj(wp, normalize(mat3(INV_VIEW_MATRIX) * normalize(TANGENT * n.x + BINORMAL * n.y + NORMAL)), CAMERA_POSITION_WORLD, ALBEDO, COLOR.r); ALBEDO *= .6; FOG = vec4(0.0); }"
const DYNS := {"metal": ["metal", .85, .8], "bake": ["wood", .42, .12], "glass": ["wood", .12, .04], "shutter": ["shutter", 1.0, 1.0], "wood": ["wood", .9, 1.0], "card": ["card", 1.0, .6], "paper": ["conc", 1.0, .3]}
const SHEET := "shader_type spatial; render_mode cull_disabled; uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D nm : filter_linear_mipmap, repeat_enable; instance uniform float push = 0.0; LIBvarying vec3 wp; varying flat vec4 own;
void vertex(){ vec3 np = NODE_POSITION_WORLD; own = fract(sin(vec4(dot(np.xz, vec2(12.9, 78.2)), dot(np.xz, vec2(39.3, 11.1)), dot(np.xz, vec2(73.1, 52.2)), dot(np.xz, vec2(26.6, 94.7)))) * 4375.5); float k = clamp(.5 - VERTEX.y / 1.95, 0.0, 1.0); VERTEX.z += (sin(VERTEX.x * 3.1 + TIME * .7 + NODE_POSITION_WORLD.x) * .030 + sin(VERTEX.x * 7.0 - TIME * .4) * .012) * k + push * k * exp(-VERTEX.x * VERTEX.x * 3.0); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	// κάθε σεντόνι έχει δικό του λεκέ: άλλη θέση, άλλο μέγεθος, άλλη φορά, άλλη ηλικία. Μερικά είναι καθαρά.
	vec2 u = UV - .5; if (own.x > .5) u.x = -u.x; if (own.y > .5) u.y = -u.y; float an = (own.z - .5) * 2.4; u = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * u * mix(.55, 1.7, own.w) + own.yx; vec3 s = texture(alb, u).rgb; vec2 w = texture(nm, UV * 2.0).rg - .5;
	float st = clamp((s.r - s.b * 1.12) * 5.0 - .35, 0.0, 1.0); vec3 c = vec3(.70, .665, .585) * (1.0 + (w.x + w.y) * .5) * mix(1.0, .82, smoothstep(.2, 1.0, own.y) * UV.y);
	c = mix(c, mix(s, own.z > .6 ? vec3(.16, .045, .03) : own.z > .3 ? vec3(.34, .25, .12) : s, .75), st * step(.22, own.w) * mix(.55, 1.0, own.x));
	ALBEDO = c * mix(.45, 1.0, COLOR.r) * .8; NORMAL_MAP = vec3(texture(nm, UV * 2.0).rg, 1.0); ROUGHNESS = .96; SPECULAR = .2; BACKLIGHT = c * .30; { vec3 sn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL); vec3 rd = wp - CAMERA_POSITION_WORLD; float t = length(rd); rd /= t; float fl = .62 + .55 * sin(UV.x * 23.0 + own.x * 9.0 + sin(UV.x * 9.0 + own.y * 5.0) * 2.0) * (.35 + .65 * UV.y); vec3 l = (SLOTS < 4 ? mlight(wp, vec3(0.0), COLOR.r) * 4.2 : mlight(wp, sn, COLOR.r) + mlight(wp, -sn, COLOR.r) * 1.6) * fl * 1.5 + mcol(wp) * mz_w.z * .8; EMISSION = htone(hl(ALBEDO) * l * exp(-t * .022) + mair(CAMERA_POSITION_WORLD, rd, t), 0.0); ALBEDO *= .55; FOG = vec4(0.0); } }"
static var _things := {}
static var _dyn := {}

static func _load_things() -> void:
	var f := FileAccess.open("res://level/things.bin", FileAccess.READ); var size := f.get_32(); var b := f.get_buffer(f.get_length() - 4).decompress(size, FileAccess.COMPRESSION_BROTLI)
	var hn := b.decode_u32(0); var h: Dictionary = JSON.parse_string(b.slice(4, 4 + hn).get_string_from_utf8()); var o := 4 + hn
	for su in h.things:
		var v := int(su[2]); var arr := []; arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = b.slice(o, o + v * 12).to_vector3_array(); o += v * 12; arr[Mesh.ARRAY_NORMAL] = b.slice(o, o + v * 12).to_vector3_array(); o += v * 12
		arr[Mesh.ARRAY_TANGENT] = b.slice(o, o + v * 16).to_float32_array(); o += v * 16; arr[Mesh.ARRAY_TEX_UV] = b.slice(o, o + v * 8).to_vector2_array(); o += v * 8
		arr[Mesh.ARRAY_COLOR] = b.slice(o, o + v * 16).to_color_array(); o += v * 16; arr[Mesh.ARRAY_CUSTOM0] = b.slice(o, o + v * 16).to_float32_array(); o += v * 16
		arr[Mesh.ARRAY_INDEX] = b.slice(o, o + int(su[3]) * 4).to_int32_array(); o += int(su[3]) * 4
		var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); (_things.get_or_add(su[0], []) as Array).append([su[1], me])

static func dyn(n: String) -> ShaderMaterial:
	if _dyn.has(n): return _dyn[n]
	var m := ShaderMaterial.new(); var sh := Shader.new(); _dyn[n] = m; m.shader = sh
	if n == "lit": sh.code = LIT.replace("UNPACK", UNPACK); return m
	var d: Array = DYNS.get(n, ["sheet", 1.0, 1.0]); sh.code = (SHEET if n == "sheet" else DYN.replace("UNPACK", UNPACK)).replace("LIB", Mood.lib()); Mood.dress(m)
	m.set_shader_parameter("alb", Kit.pic("res://level/%s_d.webp" % d[0])); m.set_shader_parameter("nm", Kit.pic("res://level/%s_m.webp" % d[0])); m.set_shader_parameter("gloss", d[1]); m.set_shader_parameter("bump", d[2]); m.set_shader_parameter("masked", n == "metal"); return m

## Ένα αντικείμενο από το things.bin, έτοιμο με τα υλικά του.
static func thing(n: String, parent: Node3D, pos := Vector3.ZERO) -> Node3D:
	if _things.is_empty(): _load_things()
	var root := Node3D.new(); root.position = pos; parent.add_child(root)
	for q in _things[n]: Kit.inst(q[1], dyn(q[0]), root)
	return root
