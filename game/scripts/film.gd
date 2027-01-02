class_name TitleFilm
extends ColorRect
## Η αρχική οθόνη: έτοιμες στρώσεις από τον κώδικα της ταινίας (tools/hall/title.js). Ζωντανά είναι μόνο οι εντάσεις, η ομίχλη, η σκόνη και το πότε χτυπάει.
## Στρώσεις: ruin ερείπιο, thing το ίδιο με εκείνο, bulb μόνο το λαμπάκι, alive όπως ήταν, z βάθος (-4 ως 24 μέτρα).
signal rang
const CYCLE := 27.0
const RING := Vector2(8.0, 12.6)
const THING := Vector2(13.35, 15.0)
const CODE := "shader_type canvas_item; render_mode unshaded;
uniform sampler2D ruin : filter_linear; uniform sampler2D thing : filter_linear; uniform sampler2D bulb : filter_linear; uniform sampler2D alive : filter_linear; uniform sampler2D depth : filter_linear;
uniform float aspect = 1.78; uniform float front = -6.0; uniform float who = 0.0; uniform float led = .5; uniform float end = 1.0; uniform float lamps = 1.0; uniform float expo = 1.0; uniform float fade = 0.0; uniform float later = 0.0;
vec3 L(sampler2D s, vec2 u){ vec3 c = textureLod(s, u, 0.0).rgb; return c * c * c * 6.0; }
float h21(vec2 p){ vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0)), f.x), f.y); }
vec3 tone(vec3 x, float warm){ x = mat3(vec3(.842, .0784, .0792), vec3(.0423, .8785, .0792), vec3(.0424, .0784, .8791)) * x; x = clamp((log2(max(x, vec3(1e-10))) + 12.47393) / 16.5, 0.0, 1.0); vec3 a = x * x; vec3 b = a * a; x = 15.5 * b * a - 40.14 * b * x + 31.96 * b - 6.868 * a * x + .4298 * a + .1191 * x - .00232;
	x = pow(max(x, vec3(0.0)), vec3(1.36 + .20 * warm)); x = mix(vec3(dot(x, vec3(.2126, .7152, .0722))), x, 1.22); return clamp(mat3(vec3(1.1968, -.0980, -.0990), vec3(-.0528, 1.1519, -.0989), vec3(-.0529, -.0980, 1.1511)) * x, 0.0, 1.0); }
void fragment(){
	float fit = aspect * .5625; vec2 k = fit > 1.0 ? vec2(1.0, 1.0 / fit) : vec2(fit, 1.0); vec2 at = vec2(clamp(.585, k.x * .5, 1.0 - k.x * .5), .47); at.y = clamp(at.y, k.y * .5, 1.0 - k.y * .5); vec2 u = (UV - .5) * k + at;
	float z = textureLod(depth, u, 0.0).r * 28.0 - 4.0; float w = 1.9 + max(z - 4.0, 0.0) * .42; float nz = vn(u * vec2(46.0, 26.0)); float life = clamp(smoothstep(w, -w, abs(z - 1.28) - front) * 1.5 - nz * .5, 0.0, 1.0);
	// η ομίχλη κινείται: φωτεινότερα και σκοτεινότερα κομμάτια, πιο πολύ μακριά
	vec2 q = u * vec2(7.0, 5.0); float fog = vn(q + vec2(TIME * .11, -TIME * .05)) * .6 + vn(q * 2.3 + vec2(-TIME * .17, TIME * .06)) * .4; float far = smoothstep(2.0, 20.0, z); float air = 1.0 + (fog - .5) * mix(.16, .55, far);
	vec3 c = L(ruin, u); if (who > 0.0) c = mix(c, L(thing, u), who); c = c * end * air + L(bulb, u) * led;
	if (life > 0.0 && later > .5) c = mix(c, L(alive, u) * lamps * (1.0 + (air - 1.0) * .35), life);
	// σκόνη
	vec3 dust = mix(vec3(.040, .062, .066) * end, vec3(.10, .060, .028), life); for (int i = 0; i < 5; i++) { float f = float(i); float s = .16 - .022 * f; vec2 g = vec2(UV.x * aspect, UV.y) + vec2(TIME * .0045 * (1.0 + f * .4) + .01 * sin(TIME * .31 + f), -TIME * .003 + .012 * sin(TIME * .23 + f * 2.0)) + f * 3.7; vec2 ci = floor(g / s); float r = h21(ci + f * 19.0); if (r > .36) continue; vec2 o = (vec2(h21(ci + 4.0 + f), h21(ci + 8.0 + f)) * .7 + .15 + .08 * vec2(sin(TIME * .4 + r * 30.0), cos(TIME * .35 + r * 40.0))) * s; float rad = .0011 + .0016 * h21(ci + 2.0) + .0030 * exp(-f * 1.1); float d = length(g - ci * s - o); c += dust * smoothstep(rad, rad * .25, d) * (.35 + .65 * smoothstep(.20, .55, u.x)) * (f < 1.5 ? .5 : 1.0); }
	vec2 v = UV - .5; float r2 = dot(v * vec2(1.0, .8), v * vec2(1.0, .8)); c *= mix(1.0, smoothstep(.62, .02, r2), .62); c = tone(c * expo, life);
	float l = dot(c, vec3(.3, .6, .1)); c += vec3(-.004, .004, .007) * (1.0 - smoothstep(0.0, .25, l)); vec2 p = floor(FRAGCOORD.xy / 1.5) + floor(fract(TIME * .37) * 41.0) * 7.3; c += (h21(p) + h21(p.yx * 1.3 + 5.0) - 1.0) * .024 * (.35 + 1.3 * sqrt(max(l, 0.0)) * (1.0 - l)); COLOR = vec4(c * fade, 1.0); }"
var m: Node
var mat := ShaderMaterial.new()
var t := 0.0
var from := 0                 # πόσες στρώσεις έχουν φορτώσει
var work := -1
var got := {}

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; var s := Shader.new(); s.code = CODE; mat.shader = s; material = mat; visible = false

func _load(k: String) -> void: var im := Image.new(); im.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://title/%s.webp" % k)); got[k] = im
func _put(k: String) -> void: if got.has(k): mat.set_shader_parameter("depth" if k == "z" else k, ImageTexture.create_from_image(got[k])); got.erase(k); from += 1

## Ανοίγει τις στρώσεις: το ερείπιο αμέσως, οι άλλες μία μία όσο κοιτάς. Κλείνοντας αδειάζει τη μνήμη.
func show_it(on: bool) -> void:
	if on == visible: return
	visible = on
	if on: t = 0.0; from = 0; for k in ["z", "ruin", "bulb"]: _load(k); _put(k)
	else:
		_wait(); got.clear()
		for k in ["ruin", "thing", "bulb", "alive", "depth"]: mat.set_shader_parameter(k, null)

func _wait() -> void:
	if work >= 0: Engine.get_singleton("WorkerThreadPool").wait_for_task_completion(work); work = -1

func _exit_tree() -> void: _wait()

func step(d: float) -> void:
	if not visible: return
	t += d; var wp: Object = Engine.get_singleton("WorkerThreadPool") if not OS.has_feature("web") else null
	if from in [3, 4] and t > 1.2 + (from - 3):
		var k: String = ["thing", "alive"][from - 3]
		if got.has(k) and (work < 0 or wp.is_task_completed(work)): _wait(); _put(k)
		elif work < 0 and not got.has(k):
			if wp: work = wp.add_task(_load.bind(k))
			else: _load(k)
	var u := fmod(t, CYCLE); var calm: bool = m.world.steady; var full := from >= 5
	# το φως τρέχει προς το βάθος όσο χτυπάει, και γυρίζει πίσω από τα μακριά
	var fr := -6.0
	if full and u > RING.x and u < RING.y + 2.5: fr = lerpf(-3.0, 34.0, pow(clampf((u - RING.x - .05) / 1.3, 0, 1), 1.25)) if u < RING.y else lerpf(34.0, -6.0, 1.0 - pow(1.0 - clampf((u - RING.y - .1) / 1.35, 0, 1), 1.25))
	if full and u >= RING.x and u - d < RING.x: rang.emit()
	var beat: bool = full and u > RING.x and u < RING.y and (fmod(u - RING.x, 1.0) < .38 or fmod(u - RING.x, 1.0) > .52 and fmod(u - RING.x, 1.0) < .90)
	var end := 1.0 + .05 * sin(t * 2.3) * sin(t * .83) + .03 * sin(t * 5.1 + 2.0); var who := 1.0 if full and u > RING.y + .2 and u < THING.y else 0.0
	if u > THING.y - .06 and u < THING.y + .16: end = .10
	elif not calm and fmod(t, 7.7) < .09: end *= .80
	var P := {"aspect": size.x / maxf(size.y, 1.0), "front": fr, "who": who, "end": end, "later": 1.0 if full else 0.0, "expo": m.BRIGHT[m.opt.bright - 1].x, "fade": smoothstep(0.0, .9, t),
		"led": (.95 + .05 * sin(t * 126.0) * float(not calm)) if beat else .55 if full and u > RING.x and u < RING.y else .42 + .04 * sin(t * 1.9), "lamps": 1.0 + (.0 if calm else .03 * sin(t * 51.0) + (.0 if u > RING.x + .5 or fmod(t * 17.0, 1.0) > .4 else -.5))}
	for k in P: mat.set_shader_parameter(k, P[k])
