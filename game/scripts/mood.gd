class_name Mood
extends Node3D
## Το φως της ταινίας σε όλο τον όροφο. Έξω από τις λάμπες όλα είναι κρύα και ήσυχα, και το κρύο φως μπαίνει από φεγγίτες και τζαμόπορτες.
## Το φως τους είναι ψημένο με σκιές και αναπηδήσεις (tools/blender/cold.py). Εδώ ζουν μόνο οι εντάσεις, ο αέρας, και ό,τι ζωντανεύει γύρω από ένα τηλέφωνο που χτυπάει.
const C := Plan.C
## Ανοίγματα: ζώνη, είδος, άξονας του τοίχου (0 = x, 1 = z), κέντρο x y z, προς τα πού κοιτάζει, μισό πλάτος, μισό ύψος. Τα διαβάζει και το cold.py.
const OPEN := [
	["N", "door", 0, 1.3, 1.25, 10.4, 1, 0.83, 0.90],
	["N", "sky", 1, 33.8, 2.26, 11.7, -1, 0.46, 0.27],
	["N", "sky", 1, 15.6, 2.26, 11.7, -1, 0.46, 0.27],
	["E", "door", 1, 44.2, 1.25, 37.7, -1, 0.83, 0.90],
	["E", "sky", 0, 45.5, 2.26, 15.6, -1, 0.46, 0.27],
	["E", "sky", 0, 45.5, 2.26, 28.6, -1, 0.46, 0.27],
	["W", "sky", 0, 1.3, 2.26, 15.6, 1, 0.46, 0.27],
	["W", "sky", 0, 1.3, 2.26, 28.6, 1, 0.46, 0.27],
	["M", "sky", 1, 7.8, 2.26, 24.7, -1, 0.46, 0.27],
	["M", "sky", 1, 28.6, 2.26, 24.7, -1, 0.46, 0.27],
	["C", "sky", 0, 22.1, 2.26, 15.6, 1, 0.46, 0.27],
	["C", "sky", 0, 22.1, 2.26, 28.6, 1, 0.46, 0.27],
	["S", "door", 0, 1.3, 1.25, 36.4, 1, 0.83, 0.90],
	["L", "sky", 1, 5.2, 2.56, 1.3, 1, 0.75, 0.22],
	["L", "sky", 1, 10.4, 2.56, 1.3, 1, 0.75, 0.22],
	["D", "sky", 1, 28.6, 2.38, 1.3, 1, 0.62, 0.32],
	["D", "sky", 1, 34.6, 2.38, 1.3, 1, 0.62, 0.32],
	["A", "sky", 1, 10.4, 2.38, 14.3, 1, 0.62, 0.32],
	["I", "sky", 1, 31.0, 2.38, 14.3, 1, 0.62, 0.30],
	["G", "sky", 1, 41.6, 2.38, 16.9, 1, 0.46, 0.27],
	["W1", "sky", 1, 5.2, 2.30, 27.3, 1, 0.55, 0.27],
	["K", "sky", 0, 35.1, 2.30, 31.8, -1, 0.62, 0.32]
]
const SOUTH := 12                # η τζαμόπορτα του Hall μέσα στο OPEN
## Το χρώμα του κρύου φωτός σε κάθε ζώνη, γραμμικό. Η ταινία σε κάθε πτέρυγα γέρνει προς το δικό της χρώμα.
const TONE := {"N": Vector3(.29, .70, .60), "E": Vector3(.27, .54, .94), "W": Vector3(.42, .62, .62), "M": Vector3(.34, .64, .78), "C": Vector3(.33, .65, .78), "S": Vector3(.33, .66, .80),
	"L": Vector3(.40, .72, .80), "D": Vector3(.26, .48, .98), "A": Vector3(.50, .64, .60), "I": Vector3(.36, .82, .70), "G": Vector3(.22, .40, .80), "W1": Vector3(.34, .68, .58), "K": Vector3(.30, .52, .72), "LIFT": Vector3(.16, .25, .30)}
const GAIN := {"L": 1.3, "D": 1.25, "A": 1.0, "I": 1.1, "G": .9, "W1": .8, "K": .7}
const SLOTS := 4

const LIB := "
global uniform vec4 mz_a0; global uniform vec4 mz_a1; global uniform vec4 mz_a2; global uniform vec4 mz_a3; global uniform vec4 mz_b0; global uniform vec4 mz_b1; global uniform vec4 mz_b2; global uniform vec4 mz_b3;
global uniform vec4 mz_c0; global uniform vec4 mz_c1; global uniform vec4 mz_c2; global uniform vec4 mz_c3; global uniform vec4 mz_l; global uniform vec4 mz_w; global uniform vec4 mz_t;
uniform sampler2D mz_map : filter_linear, repeat_disable; const int SLOTS = COUNT;
vec4 mza(int i){ return i == 0 ? mz_a0 : i == 1 ? mz_a1 : i == 2 ? mz_a2 : mz_a3; } vec4 mzb(int i){ return i == 0 ? mz_b0 : i == 1 ? mz_b1 : i == 2 ? mz_b2 : mz_b3; } vec4 mzc(int i){ return i == 0 ? mz_c0 : i == 1 ? mz_c1 : i == 2 ? mz_c2 : mz_c3; }
float min_(vec4 b, vec3 w){ return step(b.x, w.x) * step(w.x, b.y) * step(b.z, w.z) * step(w.z, b.w); }
vec3 mcol(vec3 w){ return textureLod(mz_map, vec2(w.x / 49.4 + .0263158, w.z / 44.2 + .0294118), 0.0).rgb * mz_t.rgb; }
// γύρω από ένα τηλέφωνο που χτυπάει ο χώρος γίνεται όπως ήταν
float mlife(vec3 w){ return mz_l.w * hss(mz_l.z, mz_l.z - 2.6, distance(w.xz, mz_l.xy)); }
float msoft(vec3 o, vec3 d, float a, float b, vec3 c, float s){ vec3 q = c - o; float m = dot(q, d); float h = sqrt(max(dot(q, q) - m * m, 0.0) + s * s); return (atan((b - m) / h) - atan((a - m) / h)) / h; }
// ο αέρας: κάθε ζώνη φέγγει μόνο στο κομμάτι της ακτίνας που περνάει από μέσα της
vec3 mair(vec3 ro, vec3 rd, float t){ vec3 f = vec3(0.0); vec3 iv = 1.0 / mix(rd, sign(rd + 1e-6) * 1e-4, step(abs(rd), vec3(1e-4)));
	for (int i = 0; i < SLOTS; i++) { vec4 s = mzb(i); if (s.w < .004) continue; vec4 b = mza(i); vec4 c = mzc(i); vec2 x = (b.xy - ro.x) * iv.x; vec2 z = (b.zw - ro.z) * iv.z; float t0 = max(max(min(x.x, x.y), min(z.x, z.y)), 0.0); float t1 = min(min(max(x.x, x.y), max(z.x, z.y)), t); if (t1 <= t0) continue;
		vec3 q = s.xyz - ro; float mu = clamp(dot(rd, q) / length(q), 0.0, 1.0);
		if (c.w < 1.5) { float m2 = mu * mu; float ph = .12 + 1.3 * pow(mu, 34.0) + .42 * m2 * m2 * m2; f += c.rgb * s.w * ph * msoft(ro, rd, t0, t1, s.xyz, 6.4) * 6.4 * .134 * 6.4 * mz_w.y; }
		else f += c.rgb * s.w * (.16 + .5 * mu * mu * mu) * min(msoft(ro, rd, t0, t1, s.xyz, .55), 4.0) * mz_w.y * 2.2; }
	return f * mz_t.w + mz_h.rgb * (1.0 - exp(-t * .06)) + mcol(ro + rd * min(t, 12.0) * .8) * ((1.0 - exp(-t * .075)) * mz_w.w + (mz_e.y > .01 ? mz_e.y * exp(-max(ro.y, 0.0) * 2.6) * mlow(rd.y * 2.6, min(t, 60.0)) : 0.0)); }
// νερό που τρέχει στα τζάμια: το φως που πέφτει από αυτά κυματίζει
float mrain(vec3 w){ if (mz_e.x < .01) return 1.0; vec2 p = vec2(w.x + w.z, w.y * .35 + TIME * .22); float a = texture(hl_wall, p * vec2(.42, .30)).a; float b = texture(hl_wall, p * vec2(.31, .22) + vec2(.37, TIME * .05)).a; return mix(1.0, .25 + 2.6 * hss(.16, .0, abs(a - b)), mz_e.x); }

// κρύο φως σε ό,τι δεν έχει ψημένο: πόρτες, άνθρωποι, εκείνο
vec3 mlight(vec3 w, vec3 n, float ao){ vec3 c = vec3(0.0); for (int i = 0; i < SLOTS; i++) { vec4 s = mzb(i); if (s.w < .004 || min_(mza(i) + vec4(-.1, .1, -.1, .1), w) < .5) continue; vec3 o = s.xyz - w; float d2 = dot(o, o); float nl = clamp((dot(n, o * inversesqrt(d2)) + .2) / 1.2, 0.0, 1.0); vec4 k = mzc(i); c += k.rgb * s.w * (k.w < 1.5 ? 9.5 / (d2 + 6.0) : 1.5 / (d2 + 1.0)) * (nl + .12 * ao); } return (c * mz_t.w + mcol(w) * mz_w.z) * (.35 + .65 * ao); }
vec3 mobjk(vec3 w, vec3 n, vec3 cam, vec3 a, float ao, float k){ vec3 rd = w - cam; float t = length(rd); rd /= t; return htone(hl(a) * mlight(w, n, ao) * exp(-t * .022) + mair(cam, rd, t) * k, 0.0); }
vec3 mobj(vec3 w, vec3 n, vec3 cam, vec3 a, float ao){ return mobjk(w, n, cam, a, ao, 1.0); }
"
const DECL := "
#ifdef LITE
#define ANI filter_linear_mipmap
#else
#define ANI filter_linear_mipmap_anisotropic
#endif
uniform sampler2D light_cold : filter_linear, repeat_disable; uniform vec3 coldk = vec3(.1); uniform sampler2D hl_d : source_color, ANI, repeat_enable; uniform sampler2D hl_n : ANI, repeat_enable;
"
## Οι επιφάνειες του Level έξω από τον νότιο διάδρομο: τελευταίο κομμάτι του fragment.
const SURF := "
	vec3 ro = CAMERA_POSITION_WORLD; vec3 rd = w - ro; float vt = length(rd); rd /= vt; vec3 hp = hfilm(w); float life = mlife(w); vec3 a0 = hl(c); vec3 a1 = a0 * 1.7 + vec3(.030, .013, .005); float r0 = r; float r1 = r * .6; float nz = .5; float hb = clamp(1.3 - vt * .09, .25, 1.0); vec3 tg = clamp(mix(vec3(dot(tint, vec3(.33))), tint, 1.7), 0.0, 1.0);
#ifdef FILMTEX
	vec3 hg = hdir(gn);
  #if defined(GROUND)
	vec2 u = vec2(hp.z / 7.8, .5 - hp.x / 2.6); vec4 q = texture(hl_d, u); vec3 k = texture(hl_n, u).rgb; a0 = hl(q.rgb) * .625; nz = (q.a - .15) / .85; float pd = hss(.34, .48, texture(grime, hp.xz * .083).r * .75 + texture(grime, hp.zx * .31 + .2).b * .25) * (1.0 - life); a0 *= mix(.62, .30, pd); r0 = mix(k.b, .05, pd); wn = normalize(vec3(-(k.r - .5) * 2.0 * hb * (1.0 - pd * .93), 1.0, -(k.g - .5) * 2.0 * hb * (1.0 - pd * .93)));
	vec2 gg = hp.xz / .325; vec2 fw = max(fwidth(hp.xz) / .325, vec2(.001)); vec2 ci = 2.0 * (abs(fract((gg - .5 * fw) * .5) - .5) - abs(fract((gg + .5 * fw) * .5) - .5)) / fw; a1 = mix(vec3(.50, .40, .265), vec3(.125, .012, .011), .5 - .5 * ci.x * ci.y); r1 = .16;
  #elif defined(WALL)
	bool side = abs(hg.x) > .6; float hy = hp.y < 1.18 ? hp.y * .8347 : .985 + (hp.y - 1.18) * 1.1134; float of = fract(sin(dot(round(abs(gn.xz) * w.xz * 2.0), vec2(12.9, 78.2))) * 437.5); vec2 u = vec2((side ? hp.z : hp.x) / 8.0 + of, 1.0 - hy / 3.0); vec4 q = texture(hl_d, u); vec3 k = texture(hl_n, u).rgb; a0 = hl(q.rgb) * .625; nz = (q.a - .15) / .85; r0 = k.b; vec2 kn = (k.rg - .5) * 2.0 * hb; vec3 hn = normalize(hg + (side ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)) * kn.x + vec3(0.0, 1.0, 0.0) * kn.y); wn = vec3(-hn.z, hn.y, -hn.x);
	a1 = vec3(.594, .482, .318) * (.95 + .08 * nz); r1 = .42;
    #ifdef TINTED
	float rk = clamp((a0.r - max(a0.g, a0.b) * 1.6) * 30.0, 0.0, 1.0); a0 = mix(a0, tg * dot(a0, vec3(.9, .4, .3)) * 2.6, rk); a1 = tg * .75; r1 = .20;
    #endif
  #else
	vec2 u = vec2(hp.z / 7.8, .5 - hp.x / 2.6); vec4 q = texture(hl_d, u); vec3 k = texture(hl_n, u).rgb; a0 = hl(q.rgb) * .625; nz = (q.a - .15) / .85; r0 = .85; wn = normalize(vec3(-(k.r - .5) * 2.0 * hb, -1.0, -(k.g - .5) * 2.0 * hb)); a1 = vec3(.50, .43, .32); r1 = .8;
  #endif
#elif defined(WALL) || defined(GROUND)
	nz = g.b; a1 = hl(t.rgb) * 1.3; a1 *= mix(vec3(1.0), hl(tint * 2.0), t.a * .6);
#endif
	float hh = clamp(life * 1.7 - nz * .7, 0.0, 1.0); vec3 a = mix(a0, a1, hh); float rr = mix(r0, r1, hh);
#ifdef MAPPED
	vec3 cl = texture(light_cold, UV2).rgb;
#else
	vec3 cl = coldv;
#endif
	cl *= cl * coldk; cl.b *= mrain(w); vec3 zc = mcol(w + gn * .17); float oc = .5 + .5 * (ao * ao * .55 + ao * .45); vec3 sd = vec3(0.0); vec3 sp = vec3(0.0); vec3 rc = vec3(0.0);
#if defined(GROUND)
	vec3 rf = reflect(rd, wn); rf.y = max(rf.y, .02); rf = normalize(rf); float bl = rr * rr;
#endif
	for (int i = 0; i < SLOTS; i++) { vec4 s = mzb(i); if (s.w < .004 || min_(mza(i) + vec4(-.1, .1, -.1, .1), w) < .5) continue; vec3 o = s.xyz - w; float d2 = dot(o, o); sd += o * (s.w / (d2 * sqrt(d2) + .2)); vec4 k2 = mzc(i);
#if defined(GROUND)
		bool ax = mod(k2.w, 2.0) < .5; float ra = ax ? rf.x : rf.z; float tz = (ax ? o.x : o.z) / (abs(ra) < .001 ? .001 : ra); if (tz > 0.0) { vec3 h2 = rf * tz - o; float b = bl * tz * .9 + .03; vec2 e2 = k2.w < 1.5 ? vec2(abs(abs(ax ? h2.z : h2.x) - .46) - .37, abs(h2.y) - .90) : vec2(abs(ax ? h2.z : h2.x) - .5, abs(h2.y) - .28); rc += k2.rgb * s.w * mz_t.w * (k2.w < 1.5 ? 2.3 : 5.0) * hss(b, -b, e2.x) * hss(b, -b, e2.y); }
#elif defined(SPEC) && !defined(LITE)
		sp += k2.rgb * s.w * mz_t.w * hspec(wn, -rd, o * inversesqrt(d2), rr, .05) * (k2.w < 1.5 ? 30.0 / (d2 + 6.0) : 3.0 / (d2 + 1.0)) * min(1.0, cl.r * 14.0);
#endif
	}
	float sl = max(length(sd), .0001); sd /= sl; float rel = clamp(1.0 + (dot(wn, sd) - dot(gn, sd)) * 1.5, .15, 2.2);
	vec3 cold = (zc * (cl.r * 2.3 * rel + cl.b * 6.0 * clamp(rel, .5, 1.6)) + COLD * hl_k.x * 2.3 * cl.g) * mz_t.w * oc + zc * mz_w.z * oc;
	// οι λάμπες του ορόφου: ζεστές, με το ανάγλυφο στη φορά τους
	vec3 up = normalize(lpos[id.x].xyz - w) * lm.r + normalize(lpos[id.y].xyz - w) * lm.g + normalize(lpos[id.z].xyz - w) * lm.b; float ul = max(length(up), .001); up /= ul; vec3 WK = mix(vec3(.72, .95, .88), vec3(1.3, .66, .26) * 2.4, life) * mz_w.x;
	vec3 warm = (L0 * lm.r + L1 * lm.g + L2 * lm.b) * WK * clamp(1.0 + (dot(up, wn) - dot(up, gn)) * 1.4, .25, 2.0) + vec3(1.0, .60, .27) * life * .17 * oc;
#if defined(SPEC) && (defined(GROUND) || !defined(LITE))
	{ vec3 r3 = reflect(rd, wn); float al = max(rr * rr, .012); float f = .035 + .75 * pow(1.0 - clamp(dot(-rd, wn), 0.0, 1.0), 5.0) * (1.0 - rr); sp += f * .055 * WK / mz_w.x * (L0 * smoothstep(.0, .05, lm.r) * tube(lpos[id.x], r3, wn, al) + L1 * smoothstep(.0, .05, lm.g) * tube(lpos[id.y], r3, wn, al) + L2 * smoothstep(.0, .05, lm.b) * tube(lpos[id.z], r3, wn, al)); }
#endif
	vec3 hc = a * (warm + cold) + sp;
#if defined(GROUND)
	{ float f = .04 + .96 * pow(1.0 - clamp(dot(wn, -rd), 0.0, 1.0), 5.0); float gl = (1.0 - hss(.1, .7, rr)) * min(f, .85); rc += (zc * mz_w.z * 1.6 + zc * cl.r * .5 + (L0 * lm.r + L1 * lm.g + L2 * lm.b) * WK * .30) * oc;
#ifndef LITE
	rc += mair(w, rf, 14.0) * 3.5;
#endif
	hc += rc * gl; }
#endif
	hc = hc * exp(-vt * .022) + mair(ro, rd, min(vt, 40.0)); e = htone(hc, life); c = hs(a * .55); vn = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz); r = max(rr, .25); FOG = vec4(0.0);
"
## Κάσες, κάγκελα και ό,τι χτίζεται εδώ: δύο χρώματα, ερείπιο και όπως ήταν
const PROP := "shader_type spatial; render_mode cull_disabled;
LIBvarying vec3 wp; varying vec3 a1; void vertex(){ a1 = CUSTOM0.rgb; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){ vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL); vec3 rd = wp - CAMERA_POSITION_WORLD; float t = length(rd); rd /= t; float h = mlife(wp); vec3 a = mix(COLOR.rgb, a1, h); vec3 c = a * (mcol(wp + n * .17) * (.30 + mz_w.z) + vec3(1.0, .71, .43) * h * .3); ALBEDO = hs(a * .55); ROUGHNESS = .6; SPECULAR = .3; EMISSION = htone(c * exp(-t * .022) + mair(CAMERA_POSITION_WORLD, rd, t), h); FOG = vec4(0.0); }"
## Τα τζάμια: φως χωρίς να φαίνεται τι είναι πίσω. UV σε μέτρα από το κέντρο, UV2.x 1 για φεγγίτη.
const PANE := "shader_type spatial; render_mode unshaded, cull_disabled;
LIBvarying vec3 wp; void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){ vec3 rd = wp - CAMERA_POSITION_WORLD; float t = length(rd); rd /= t; float nz = texture(hl_wall, UV * .3 + wp.zx * .07).a; float nb = texture(hl_wall, UV * vec2(.23, .11) + wp.zx * .03).r; vec3 k = mcol(wp) * mz_t.w; nz *= mix(1.0, .55 + .8 * texture(hl_wall, vec2(UV.x * 1.9 + wp.z, UV.y * .22 + TIME * .16)).a, mz_e.x);
	vec3 c = k * (UV2.x > .5 ? 4.2 * (.5 + .6 * nz) : 2.5 * (.55 + .55 * nz + .3 * nb) * hss(-1.25, -1.0, UV.y) * (.65 + .35 * hss(-.85, .65, UV.y))); ALBEDO = htone(c * exp(-t * .022) + mair(CAMERA_POSITION_WORLD, rd, t), 0.0); FOG = vec4(0.0); }"
## Το τζάμι του κέντρου όταν μέσα είναι σκοτάδι: αντιφέγγει λίγο το φως του διαδρόμου
const GLASS := "shader_type spatial; render_mode unshaded;
LIBvarying vec3 wp; void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){ vec3 rd = wp - CAMERA_POSITION_WORLD; float t = length(rd); rd /= t; vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL); float f = .05 + .95 * pow(1.0 - abs(dot(rd, n)), 4.0); float nz = texture(hl_wall, wp.xy * vec2(.35, .5)).a; float st = hss(.08, .0, abs(fract((wp.x + wp.y * .55) * .62) - .5) - .16); vec3 rf = reflect(rd, n);
	vec3 c = COLD * hl_k.x * (.010 + f * (.13 + .9 * pow(max(-rf.x, 0.0), 6.0)) + st * .012) * (.45 + .9 * nz) + WARM * hl_m.w * (.03 + .25 * f) * (.5 + .6 * nz); ALBEDO = htone(c, hl_m.w); FOG = vec4(0.0); }"
## Δέσμες φωτός κάτω από τους φεγγίτες: λίγα φύλλα ανάμεσα στα κάγκελα, με σκόνη που κινείται αργά
const BEAM := "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
LIBvarying vec3 wp; void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){ vec3 rd = wp - CAMERA_POSITION_WORLD; float t = length(rd); rd /= t; float fc = abs(dot(rd, normalize(mat3(INV_VIEW_MATRIX) * NORMAL))); float nz = texture(hl_wall, vec2(UV.x * .30 + UV2.x * .37 - TIME * .006, UV.y * .22 + UV2.x + TIME * .004)).a; float a = hss(0.0, .10, UV.x) * pow(1.0 - UV.x, 1.6) * hss(0.0, .22, UV.y) * hss(1.0, .78, UV.y) * hss(.02, .35, fc) * hss(.3, 3.2, t) * (.45 + .8 * nz); vec3 k = mcol(wp) * mz_t.w; ALBEDO = hs(k * a * .032 * mz_w.y * 22.0 * hl_k.w); }"

static var ready_ := false
static var map: ImageTexture
static var _im: Image
static var DOORS: Array = OPEN.filter(func(q): return q[1] == "door")
static var _mats := {}
var w: World
var src: Array = []              # [Vector4 κουτί, θέση, χρώμα, είδος, ζώνη]
var slots: Array = []            # [ποια πηγή, πόσο έχει ανάψει]
var life := Vector4(0, 0, 0, 0)
var t := 0.0
var cold := 1.7                  # πόσο δυνατό είναι το κρύο φως
var warm := .14                  # οι λάμπες
var mist := .075
var amb := .06
var haze := .075               # η ομίχλη που γεμίζει το βάθος
var here := 0.0                 # πόσο ζωντανός είναι ο χώρος εκεί που στέκεται ο παίκτης
var tint := Vector3.ONE
var dip := 1.0                   # εκείνο περνάει: το φως χαμηλώνει

static func lib() -> String: return Hall.lib() + LIB.replace("COUNT", "3" if Kit.small else "4")
static func dress(m: ShaderMaterial) -> void: m.set_shader_parameter("mz_map", map); m.set_shader_parameter("hl_wall", Kit.pic("res://level/hall_wall_d.webp"))
static func mat(code: String) -> ShaderMaterial:
	if not _mats.has(code): var m := ShaderMaterial.new(); var s := Shader.new(); s.code = code.replace("LIB", lib()); m.shader = s; dress(m); _mats[code] = m
	return _mats[code]

static func globals() -> void:
	if ready_: return
	ready_ = true
	for q in ["a", "b", "c"]: for i in 4: RenderingServer.global_shader_parameter_add("mz_%s%d" % [q, i], RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO)
	for q in ["mz_l", "mz_w", "mz_t", "mz_e", "mz_h"]: RenderingServer.global_shader_parameter_add(q, RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ONE)
	_im = Image.create(76, 68, false, Image.FORMAT_RGBAH); map = ImageTexture.create_from_image(_im); paint()

## Ποια ζώνη είναι ένα κελί. Οι διάδρομοι σμίγουν μαλακά στις διασταυρώσεις.
static func zone(c: Vector2i) -> String:
	var r := Plan.at(c)
	if r == "W": return "W1"
	if r == "E": return "LIFT"
	if r != ".": return r if r != "#" else ""
	return "N" if c.y == 4 else "M" if c.y == 9 and c.x > 1 and c.x < 17 else "S" if c.y == 14 and c.x > 1 and c.x < 17 else "W" if c.x == 1 else "E" if c.x == 17 else "C"

## Ο χάρτης με το χρώμα του κρύου φωτός. own: αλλαγές ανά ζώνη από το κεφάλαιο.
static var _own: Variant = null
static func paint(own := {}) -> void:
	if _own == own: return
	_own = own; var cell := {}
	for y in 17: for x in 19: var z := zone(Vector2i(x, y)); if z != "": var v: Vector3 = TONE[z] * GAIN.get(z, 1.0) * own.get(z, Vector3.ONE); cell[Vector2i(x, y)] = v
	for j in 68: for i in 76:
		var p := Vector2((i + .5) / 4.0 - .5, (j + .5) / 4.0 - .5); var c := Vector2i(roundi(p.x), roundi(p.y)); var v := Vector3.ZERO
		if cell.has(c):
			v = cell[c]
			if Plan.at(c) == ".":      # μαλακό πέρασμα προς τα γειτονικά κελιά του διαδρόμου
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if Plan.at(c + d) != ".": continue
					var k := maxf(0.0, (p - Vector2(c)).dot(Vector2(d))); v = v.lerp(cell[c + d], k)
		_im.set_pixel(i, j, Color(v.x, v.y, v.z, 1))
	map.update(_im)

static func F(q: Array, a: float, y: float, d: float) -> Vector3:      # σημείο μπροστά από ένα άνοιγμα: a κατά μήκος του τοίχου, d προς τα μέσα
	return Vector3(q[3] + d * q[6], y, q[5] + a) if q[2] == 0 else Vector3(q[3] + a, y, q[5] + d * q[6])

static func box_of(z: String) -> Vector4:
	var x0 := 99; var x1 := -1; var y0 := 99; var y1 := -1
	for y in 17: for x in 19:
		if z == "N" and y == 4 and Plan.at(Vector2i(x, y)) == "." or z == "M" and y == 9 and Plan.at(Vector2i(x, y)) == "." or z == "S" and y == 14 and Plan.at(Vector2i(x, y)) == "." or z in ["W", "C", "E"] and x == {"W": 1, "C": 9, "E": 17}[z] and Plan.at(Vector2i(x, y)) == "." or z.length() > 0 and not z in ["N", "M", "S", "W", "C", "E"] and zone(Vector2i(x, y)) == z: x0 = mini(x0, x); x1 = maxi(x1, x); y0 = mini(y0, y); y1 = maxi(y1, y)
	return Vector4(x0 * C - C / 2, x1 * C + C / 2, y0 * C - C / 2, y1 * C + C / 2)

func build(world: World) -> void:
	w = world; var b := Hall.Bit.new(); var wood := Color(.045, .035, .028); var wood1 := Color(.20, .10, .05); var iron := Color(.02, .02, .02); var iron1 := Color(.05, .05, .05); var beams := SurfaceTool.new(); beams.begin(Mesh.PRIMITIVE_TRIANGLES); var panes := SurfaceTool.new(); panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in OPEN:
		var door: bool = q[1] == "door"; var tone: Vector3 = TONE[q[0]] * GAIN.get(q[0], 1.0); src.append([box_of(q[0]), F(q, 0, q[4], .05), tone, (0.0 if q[2] == 0 else 1.0) + (0.0 if door else 2.0), q[0]])
		if q[0] == "S": continue
		var bx := func(a: float, y: float, d: float, sa: float, sy: float, sd: float, c0: Color, c1: Color) -> void: b.box(Vector3(sd, sy, sa) if q[2] == 0 else Vector3(sa, sy, sd), Transform3D(Basis(), F(q, a, y, d)), c0, c1, .5)
		var hw: float = q[7]; var hh: float = q[8]; var y: float = q[4]
		var pane := func(a0: float, a1: float, y0: float, y1: float, d: float) -> void:
			var p := [F(q, a0, y0, d), F(q, a1, y0, d), F(q, a1, y1, d), F(q, a0, y1, d)]; var uv := [Vector2(a0, y0 - y), Vector2(a1, y0 - y), Vector2(a1, y1 - y), Vector2(a0, y1 - y)]
			for i in [0, 1, 2, 0, 2, 3]: panes.set_uv(uv[i]); panes.set_uv2(Vector2(0 if door else 1, 0)); panes.set_normal(F(q, 0, 0, 1) - F(q, 0, 0, 0)); panes.add_vertex(p[i])
		if door:
			bx.call(0.0, 1.17, .012, 1.96, 2.34, .02, Color(.030, .034, .032), Color(.10, .06, .035))
			for s in [-1.0, 1.0]:
				for k in [[.35, .95], [.99, 1.60], [1.64, 2.15]]: pane.call(s * .46 - .37, s * .46 + .37, k[0], k[1], .026)
				bx.call(s * 1.02, 1.18, .03, .09, 2.36, .10, wood, wood1); bx.call(s * .05, 1.05, .05, .018, .22, .05, iron, Color(.25, .18, .07))
			bx.call(0.0, 2.34, .03, 2.14, .10, .10, wood, wood1)
		else:
			pane.call(-hw, hw, y - hh, y + hh, .012)
			for s in [-1.0, 1.0]: bx.call(s * (hw + .03), y, .02, .07, hh * 2 + .13, .07, wood, wood1); bx.call(0.0, y + s * (hh + .03), .02, hw * 2 + .13, .07, .07, wood, wood1)
			for i in 3: bx.call((i - 1) * hw * .5, y, .045, .020, hh * 2, .020, iron, iron1)
			bx.call(0.0, y, .045, hw * 2, .020, .020, iron, iron1)
			# η δέσμη: τέσσερα φύλλα κατά μήκος της και δύο οριζόντια
			var dr := (F(q, 0, 0, 1) - F(q, 0, 0, 0)) * cos(.72) + Vector3.DOWN * sin(.72); var side := F(q, 1, 0, 0) - F(q, 0, 0, 0); var up := side.cross(dr).normalized(); if up.y < 0: up = -up
			var o := F(q, 0, y, .05); var L := 3.3; var sheet := func(c0: Vector3, c1: Vector3, e0: Vector3, e1: Vector3, n: Vector3, id: float) -> void:
				var p := [c0 - e0, c0 + e0, c1 + e1, c1 - e1]; var uv := [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]
				for i in [0, 1, 2, 0, 2, 3]: beams.set_uv(uv[i]); beams.set_uv2(Vector2(id, 0)); beams.set_normal(n); beams.add_vertex(p[i])
			for i in 4: var a := (i - 1.5) * hw * .5; sheet.call(o + side * a, o + dr * L + side * a * 2.1, up * hh * .95, up * hh * 2.1, side, i * .23 + q[3] * .1)
			for s in [-.45, .0, .45]: sheet.call(o + up * hh * s, o + dr * L + up * hh * s * 2.1, side * hw, side * hw * 2.1, up, s + .6 + q[5] * .1)
	# κάσα γύρω από το τζάμι του κέντρου
	for k in [[0.0, 2.03, 1.76, .08], [0.0, 1.09, 1.80, .36], [-.84, 1.5, .08, 1.06], [.84, 1.5, .08, 1.06], [0.0, 1.5, .05, 1.0]]: b.box(Vector3(k[2], k[3], .17 if k[3] == .36 else .09), Transform3D(Basis(), Vector3(11 * C + k[0], k[1], 13.5 * C + .02)), Color(.022, .018, .015), wood1, .5)
	b.node(self, mat(PROP)); var pn := Kit.inst(panes.commit(), mat(PANE), self); pn.layers = Level.LAYER; var bm := Kit.inst(beams.commit(), mat(BEAM), self); bm.layers = Level.LAYER
	for n in get_children(): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in SLOTS: slots.append([-1, 0.0])
	# ατμός από τα πλυντήρια, μόνο στο κεφάλαιό τους
	steam = CPUParticles3D.new(); steam.amount = 14; steam.lifetime = 6.0; steam.preprocess = 6.0; steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; steam.emission_box_extents = Vector3(5.2, .1, 2.6); steam.position = Vector3(3.0 * C, .15, 2.2 * C); steam.direction = Vector3.UP; steam.spread = 12; steam.gravity = Vector3(0, .03, 0); steam.initial_velocity_min = .18; steam.initial_velocity_max = .38; steam.scale_amount_min = .8; steam.scale_amount_max = 1.5
	var qm := QuadMesh.new(); qm.size = Vector2(1.9, 1.9); var sm := Kit.glow(Color(.5, .8, .85)); sm.albedo_texture = Kit.tex("halo"); sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; sm.vertex_color_use_as_albedo = true; qm.material = sm; steam.mesh = qm
	var gr := Gradient.new(); gr.set_color(0, Color(0, 0, 0)); gr.set_color(1, Color(0, 0, 0)); gr.add_point(.3, Color(.17, .18, .18)); gr.add_point(.6, Color(.11, .12, .12)); steam.color_ramp = gr; steam.emitting = false; steam.visible = false; add_child(steam)

## Ποιες πηγές μετράνε για αυτό που βλέπει ο παίκτης: όσες φωτίζουν τον χώρο του, και μετά οι πιο κοντινές.
## Πόσο χαμηλώνει ο φακός: το φως της ταινίας φτάνει για να βλέπεις, και όπου χτυπάει τηλέφωνο δεν χρειάζεται.
func dim(_p: Vector3) -> float: return lerpf(.72, .92, here)

## Τα απλά υλικά του χώρου (χαρτιά, ξύλα, ρολά) παίρνουν το ίδιο φως.
static func adopt(n: Node) -> void:
	for c in n.get_children(): adopt(c)
	if not n is MeshInstance3D and not n is MultiMeshInstance3D: return
	var old: Variant = n.material_override
	if not old is StandardMaterial3D or old.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or old.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or old.emission_enabled: return
	if not _plain.has(old): var m := Hall.plain(old.albedo_color, old.roughness); _plain[old] = m; if old.albedo_texture: m.set_shader_parameter("tex", old.albedo_texture); m.set_shader_parameter("uvs", Vector2(old.uv1_scale.x, old.uv1_scale.y))
	n.material_override = _plain[old]
static var _plain := {}

## Το κεφάλαιο δίνει στον όροφο τον δικό του ουρανό και καιρό. Η νύχτα προχωράει από τους φεγγίτες ως το χάραμα.
## tint χρώμα, cold ένταση, haze ομίχλη στο βάθος, mist δέσμες, fog χαμηλή ομίχλη, rain βροχή στα τζάμια, cloud σύννεφα που περνάνε, glow δικό του φως στον αέρα, warm λάμπες, zone αλλαγές ανά χώρο.
const PLAIN := {"tint": Vector3.ONE, "cold": 1.7, "haze": .075, "mist": .075, "amb": .06, "fog": 0.0, "rain": 0.0, "cloud": 0.0, "glow": Vector3.ZERO, "warm": .14}
const SKY := {
	"start": {},
	"sarri": {"tint": Vector3(.86, 1.06, .92), "rain": 1.0, "cold": 1.9},
	"key": {"tint": Vector3(.92, 1.0, 1.06), "cold": 1.45, "fog": .40, "haze": .06},
	"ward": {"tint": Vector3(1.10, 1.02, .88), "mist": .10, "haze": .09, "zone": {"L": Vector3(1.35, 1.3, 1.2)}},
	"escort": {"tint": Vector3(.86, .98, 1.14), "cloud": 1.0, "cold": 2.0},
	"lines": {"zone": {"W": Vector3(2.3, .95, .38), "A": Vector3(1.9, .95, .42), "W1": Vector3(1.9, .95, .42), "E": Vector3(2.0, .62, 1.25), "G": Vector3(2.0, .7, 1.2), "D": Vector3(1.9, .72, 1.1)}},
	"dorms": {"tint": Vector3(.88, .98, 1.18), "cold": 2.4, "haze": .045, "mist": .06},
	"dark": {"tint": Vector3(.72, .94, 1.20), "cold": 2.1, "haze": .05, "fog": .24},
	"run": {"tint": Vector3(.80, .80, 1.05), "cold": .55, "haze": .012, "amb": .03, "glow": Vector3(.060, .0036, .0018), "warm": .40},
	"choose": {"tint": Vector3(1.55, .80, .82), "cold": 1.5, "haze": .07, "glow": Vector3(.010, .0018, .0016), "warm": .35},
	"dawn": {"tint": Vector3(2.7, .95, .42), "cold": 2.4, "haze": .11, "mist": .10, "warm": .30}
}
var want := PLAIN.duplicate()
var now := PLAIN.duplicate()
var sky := "start"
var steam: CPUParticles3D
func chapter(k: String, snap := false) -> void:
	sky = k; want = PLAIN.duplicate(); want.merge(SKY.get(k, {}), true); paint(want.get("zone", {}))
	if steam: steam.emitting = k == "ward"; steam.visible = k == "ward"
	if snap: now = want.duplicate(); _apply(1.0)

func _apply(k: float) -> void:
	for q in PLAIN: now[q] = lerp(now[q], want[q], k)
	tint = now.tint; cold = now.cold; haze = now.haze; mist = now.mist; amb = now.amb; warm = now.warm

func step(d: float, player: Vector3, snap := false) -> void:
	t += d; _apply(1.0 if snap else minf(1.0, d * .7)); var order := []
	dip = 1.0 - now.cloud * (.62 * smoothstep(.35, .75, .5 + .5 * sin(t * .31) * sin(t * .13 + 1.0) + .12 * sin(t * .9)))
	if w.it != null and w.it.mode != "off" and w.it.body.visible: dip *= lerpf(1.0, .74, smoothstep(11.0, 4.0, (w.it.position - player).length()))      # κοντά του και το φως από έξω χαμηλώνει
	for i in src.size():
		var b: Vector4 = src[i][0]; var gap := Vector2(maxf(maxf(b.x - player.x, player.x - b.y), 0), maxf(maxf(b.z - player.z, player.z - b.w), 0)).length(); order.append([gap * 2.2 + Vector2(src[i][1].x - player.x, src[i][1].z - player.z).length() * (.35 if src[i][3] < 1.5 else 1.0), i])
	order.sort(); var n := 3 if Kit.small else SLOTS; var want := []
	for i in n: want.append(order[i][1])
	for s in slots:
		if s[0] >= 0 and not s[0] in want: s[1] = 0.0 if snap else s[1] - d * 3.5; if s[1] <= 0.0: s[0] = -1; s[1] = 0.0
		elif s[0] >= 0: s[1] = 1.0 if snap else minf(1.0, s[1] + d * 2.5)
	for i in want:
		if slots.any(func(s): return s[0] == i): continue
		for k in n: if slots[k][0] < 0: slots[k] = [i, 1.0 if snap else 0.0]; break
	var S := RenderingServer
	for i in SLOTS:
		var s: Array = slots[i]; var on: bool = s[0] >= 0 and i < n; var q: Array = src[s[0]] if on else src[0]; var c: Vector3 = q[2]; var hall: bool = on and s[0] == SOUTH
		S.global_shader_parameter_set("mz_a%d" % i, q[0]); S.global_shader_parameter_set("mz_b%d" % i, Vector4(q[1].x, q[1].y, q[1].z, smoothstep(0, 1, s[1]) * (w.hall.glow if hall else 1.0) if on else 0.0)); c *= tint; S.global_shader_parameter_set("mz_c%d" % i, Vector4(c.x, c.y, c.z, q[3]))
	# όσο χτυπάει ένα τηλέφωνο (εκτός από το 40, που είναι του Hall) ζωντανεύει ο χώρος γύρω του
	var ph: Variant = null
	for i in w.phones.size(): if i != Hall.PHONE and w.phones[i].ringing > 0: ph = w.phones[i]
	if ph != null: life.x = ph.pos.x; life.y = ph.pos.z; life.w = move_toward(life.w, 1.0, d * 2.0); life.z = move_toward(life.z, 9.0, d * 7.0)
	else: life.z = move_toward(life.z, 0.0, d * 8.0); if life.z <= 0: life.w = 0.0
	here = life.w * smoothstep(life.z, life.z - 4.0, Vector2(player.x - life.x, player.z - life.y).length())
	var pulse: float = .75 if w.steady else .45 + 1.1 * pow(maxf(0, sin(t * 4.5)), 3.0); var gl: Vector3 = now.glow * (pulse if w.power == "red" else 1.0 if sky != "run" else 0.0)
	S.global_shader_parameter_set("mz_e", Vector4(now.rain, now.fog, 0, 0)); S.global_shader_parameter_set("mz_h", Vector4(gl.x, gl.y, gl.z, 0)); S.global_shader_parameter_set("hl_t", Vector4(tint.x, tint.y, tint.z, 1))
	S.global_shader_parameter_set("mz_l", life); S.global_shader_parameter_set("mz_w", Vector4(warm, mist, amb, haze)); S.global_shader_parameter_set("mz_t", Vector4(tint.x, tint.y, tint.z, cold * dip * (1.0 - .6 * here) * (1.0 + .04 * sin(t * .83) * sin(t * 2.3))))
