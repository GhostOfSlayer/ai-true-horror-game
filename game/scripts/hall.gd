class_name Hall
extends Node3D
## Ο νότιος διάδρομος όπως στην ταινία (film/): κρύο φως από την τζαμόπορτα στο βάθος, λαμπάκι στο τηλέφωνο 40, βρεγμένο πάτωμα.
## Όσο χτυπάει το 40, το φως τρέχει λάμπα λάμπα και ο διάδρομος γίνεται όπως ήταν. Όταν σωπαίνει, το φως γυρίζει πίσω από τα μακριά.
## Υφές και φως είναι ψημένα από τον κώδικα της ταινίας (tools/hall/). Ζωντανά είναι μόνο οι εντάσεις, ο αέρας και ό,τι κινείται.
## Συντεταγμένες της ταινίας μέσα στα shader: x δεξιά (βορράς), z προς το βάθος (δύση). Το τηλέφωνο είναι στο z 1.28.
const C := Plan.C
const Z0 := 16.88                 # film z = Z0 - x
const MID := 14 * C               # film x = MID - z
const PHONE := 4                  # το 40 στο Plan.PHONES
const LX := [2.6, 6.5, 10.4, 14.3, 18.2, 23.4, 27.3, 31.2, 35.1, 39.0, 44.2]
const REAL := {10: 0, 11: 2, 12: 4, 13: 5, 14: 7, 15: 9, 16: 10}      # λάμπα του ορόφου -> θέση στο LX. Οι υπόλοιπες είναι καμένες.
const REACH := 17.0
const LZ := [14.28, 10.38, 6.48, 2.58, -1.32, -6.52, -10.42, -14.32, -18.22, -22.12, -27.32]      # οι λάμπες στο z της ταινίας

const LIB := "
global uniform vec4 hl_a; global uniform vec4 hl_b; global uniform vec4 hl_c; global uniform vec4 hl_f; global uniform vec4 hl_k; global uniform vec4 hl_m; global uniform vec4 hl_t; global uniform vec4 mz_e; global uniform vec4 mz_h;
#define COLD (vec3(.33, .66, .80) * hl_t.rgb)
uniform sampler2D hl_lut : filter_linear, repeat_disable; uniform sampler2D hl_wall : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
const float HW = 1.3; const float HH = 2.9; const float HE = 15.58; const vec3 WARM = vec3(1.0, .71, .43); const vec3 AMB = vec3(1.0, .42, .10);
// οι λάμπες (σειρά 3: ένταση, θέση) και οι πηγές του Mood (σειρές 0-2) έρχονται σε μια μικρή υφή. Με ξεχωριστά uniform και ερωτηματικά κάθε πρόγραμμα ήθελε διπλάσια ώρα να ετοιμαστεί.
global uniform sampler2D mz_src : filter_nearest, repeat_disable;
// στο Compatibility χρώματα και EMISSION δίνονται σε sRGB και τα μετατρέπει η μηχανή· εδώ ο λογαριασμός γίνεται γραμμικά
vec3 hl(vec3 c){ return pow(max(c, vec3(0.0)), vec3(2.2)); } vec3 hs(vec3 c){ return pow(max(c, vec3(0.0)), vec3(.4545)); }
float hss(float a, float b, float x){ x = clamp((x - a) / (b - a), 0.0, 1.0); return x * x * (3.0 - 2.0 * x); }
vec2 hlmp(int i){ return texelFetch(mz_src, ivec2(i, 3), 0).xy; } float hlamp(int i){ return hlmp(i).x; }
vec3 hfilm(vec3 w){ return vec3(36.4 - w.z, w.y, 16.88 - w.x); }
vec3 hdir(vec3 d){ return vec3(-d.z, d.y, -d.x); }
float hlife(float z){ return hss(1.9, -1.9, abs(z - hl_f.x) - hl_f.y) * hss(hl_f.w, hl_f.w + 2.5, abs(z - hl_f.z)); }
int hlow(float z){ vec4 q = vec4(z + 4.2); return int(dot(step(q, vec4(10.38, 6.48, 2.58, -1.32)), vec4(1.0)) + dot(step(q, vec4(-6.52, -10.42, -14.32, -18.22)), vec4(1.0)) + .5); }
vec3 htab(float d, float row, float v){ return textureLod(hl_lut, vec2((clamp(d, 0.0, 1.0) * 127.0 + .5) / 128.0, (row + .5 + clamp(v, 0.0, 1.0) * 15.0) / 96.0), 0.0).rgb; }
float p34(float x){ float a = x * x; float b = a * a; b *= b; b *= b; return b * b * a; } float p5(float x){ float a = x * x; return a * a * x; }
float hspec(vec3 n, vec3 v, vec3 l, float r, float soft){ vec3 h = normalize(v + l); float nh = clamp(dot(n, h), 0.0, 1.0); float nv = clamp(dot(n, v), 0.0, 1.0) + .001; float nl = clamp(dot(n, l), 0.0, 1.0); float a = max(r * r, .003); float q = min(a + soft, 1.0); float d = nh * nh * (q * q - 1.0) + 1.0; float k = a * .5 + .01; float g = 1.0 / ((nl * (1.0 - k) + k) * (nv * (1.0 - k) + k)); float f = .04 + .96 * p5(1.0 - clamp(dot(v, h), 0.0, 1.0)); return min(f * q * q / (3.1416 * d * d) * mix(1.0, a / q, .5) * g * .25 * nl, 30.0); }
float hpatch(vec3 p, out vec3 l, out float d2){ vec3 pl = vec3(-1.15, 2.25, -.55); vec3 o = pl - p; d2 = dot(o, o); l = o / sqrt(d2); vec3 ax = vec3(.6944, -.2353, .6801); vec3 r = vec3(.6997, 0.0, -.7144); vec3 u = vec3(.1681, .9719, .1646); vec3 k = -l; vec2 q = vec2(dot(k, r), dot(k, u)) / max(dot(k, ax), .01); vec2 e = abs(q - vec2(.02, 0.0)) - vec2(.36, .22); float g = hss(.035, -.035, max(e.x, e.y)) * step(.01, dot(k, ax)); g *= mix(.12, 1.0, hss(.008, .030, abs(q.x - .02)) * hss(.008, .030, abs(q.y))); return g; }
// φως σε σημείο p (ταινίας) με κάθετο n. plane: επίπεδο του διαδρόμου, διαβάζει το ψημένο. Αλλιώς για αντικείμενα. s: γυαλάδες
vec3 hlight(vec3 p, vec3 n, vec3 gn, vec3 v, float r, float ao, bool plane, bool shiny, out vec3 s){
	vec3 c = vec3(0.0); s = vec3(0.0); float row = gn.y > .7 ? 16.0 : gn.y < -.7 ? 32.0 : 0.0; float hv = row > 1.0 ? abs(p.x) / HW : p.y / HH; plane = plane && abs(gn.z) < .7; vec3 rf = reflect(-v, n); int lo = hlow(p.z);
	for (int j = 0; j < 3; j++) { vec2 lp = hlmp(lo + j); float I = lp.x; if (I < .002) continue; float dz = lp.y - p.z; vec3 o = vec3(0.0, 2.775, lp.y) - p; vec3 ld = o + vec3(clamp(-o.x, -.58, .58), 0.0, 0.0);
		if (plane) { float b = 1.0 + (dot(n - gn, normalize(ld))) * .9; c += WARM * I * htab(abs(dz) / 14.0, row, hv) * max(b, .2) * ao; }
		else { float d2 = dot(ld, ld); vec3 l = ld * inversesqrt(d2); c += WARM * I * ((.05 + .95 * pow(clamp(l.y, 0.0, 1.0), 2.6)) * clamp((dot(n, l) + .25) / 1.25, 0.0, 1.0) * 1.97 / (d2 + .2) + .45 * htab(abs(dz) / 14.0, 0.0, .45) * ao); }
		if (shiny) { float tr = (rf.x * dot(o, rf) - o.x) / (1.0 - rf.x * rf.x + .001); vec3 ls = o + vec3(clamp(tr, -.58, .58), 0.0, 0.0); s += WARM * I * hspec(n, v, normalize(ls), r, .03) * 2.6 / (dot(ls, ls) + .2); } }
	vec3 o = vec3(0.0, 1.35, HE) - p; float d2 = dot(o, o); vec3 l = o * inversesqrt(d2); float wd = sqrt(max(HE - p.z, 0.0) / 45.0);
	if (plane) c += COLD * hl_k.x * htab(wd, 48.0 + row, hv) * max(1.0 + dot(n - gn, l) * 1.6, .15) * ao * 2.0;
	else c += COLD * hl_k.x * (9.5 / (d2 + 6.0) * clamp((dot(n, l) + .15) / 1.15, 0.0, 1.0) + htab(wd, 48.0, .45) * ao);
	if (shiny) { s += COLD * hl_k.x * hspec(n, v, l, r, .05) * 30.0 / (d2 + 6.0); }
	c += COLD * hl_m.x * ao;
	if (p.z > -3.0 && p.z < 6.0) { vec3 pl; float pd; float g = hpatch(p, pl, pd); if (g > .001) { float sh = 1.0; if (gn.x < -.7 && p.x > 1.2) { vec3 q = p + pl * (.09 / max(-pl.x, .05)); vec2 e = abs(q.zy - vec2(1.28, 1.47)) - vec2(.165, .235); sh = hss(-.012, .03, max(e.x, e.y)); } vec3 k = COLD * vec3(.8, .97, 1.1) * hl_k.y * g * 11.0 / (pd + .3) * sh; c += k * clamp(dot(n, pl), 0.0, 1.0) * .318; if (shiny) s += k * hspec(n, v, pl, r, .01); } c += COLD * hl_k.y * .03 * exp(-length(p - vec3(1.2, 1.3, 1.5)) * .6) * ao; }
	if (p.z < 9.0 && p.z > -7.0) { vec3 b = vec3(1.185, 1.645, 1.16) - p; float b2 = dot(b, b); float bd = sqrt(b2); vec3 bl = b / bd; c += AMB * hl_c.w * (clamp((dot(n, bl) + .1) / 1.1, 0.0, 1.0) * .115 / (b2 + .006) * exp(-bd * .9) + .022 * exp(-bd * 1.5) * ao); if (shiny) s += AMB * hl_c.w * hspec(n, v, bl, r, .01) * .36 / (b2 + .006) * exp(-bd * .9); }
	return c; }
// atan(u) - atan(v) για u >= v, με λάθος κάτω από 0,0002. Ο αέρας το ζητάει σε κάθε σημείο της οθόνης, και το έτοιμο atan είναι το πιο βαρύ κομμάτι του.
float datan(float u, float v){ float y = u - v; float x = 1.0 + u * v; float ax = abs(x); float q = min(ax, y) / max(max(ax, y), 1e-9); float s = q * q; q += ((-.0464964749 * s + .15931422) * s - .327622764) * s * q; q = y > ax ? 1.5707963 - q : q; return x < 0.0 ? 3.1415927 - q : q; }
float hairl(vec3 o, vec3 d, float tm, vec3 c){ vec3 q = o - c; float b = dot(q, d); float h = inversesqrt(max(dot(q, q) - b * b, 1e-4)); return datan((tm + b) * h, b * h) * h; }
float mlow(float k, float t){ float x = clamp(k * t, -20.0, 20.0); return abs(x) < .02 ? t * (1.0 - .5 * x) : (1.0 - exp(-x)) / k; }
// ο αέρας: ό,τι φως μαζεύεται ως την απόσταση t. Όταν κοιτάς από άλλο διάδρομο, μετράει μόνο το κομμάτι μέσα σε αυτόν.
vec3 hair(vec3 ro, vec3 rd, float t){ float t0 = 0.0; if (ro.x > HW && rd.x < -.001) { t0 = min((HW - ro.x) / rd.x, t); } ro += rd * t0; t -= t0; vec3 f = vec3(0.0); float zm = ro.z + rd.z * min(t, 7.0) * .5;
	for (int i = 0; i < HAIR_N; i++) { vec2 lp = hlmp(i); float I = lp.x; if (I < .002 || abs(lp.y - zm) > 13.0) continue; f += WARM * I * min(hairl(ro, rd, t, vec3(0.0, 2.60, lp.y)), 9.0) * .0062; }
	if (abs(ro.z - 1.2) < 9.0) f += AMB * hl_c.w * min(hairl(ro, rd, t, vec3(1.15, 1.645, 1.16)), 60.0) * .0042;
	float mu = clamp(dot(rd, normalize(vec3(0.0, 1.45, HE - .3) - ro)), 0.0, 1.0); float m2 = mu * mu; float m4 = m2 * m2; float m7 = m4 * m2 * mu; float ph = .10 + 1.7 * p34(mu) + .42 * m7; float d0 = (HE - ro.z) * .134; float d1 = (HE - ro.z - rd.z * t) * .134;
	float k = abs(rd.z) > .03 ? datan(max(d0, d1), min(d0, d1)) / (.134 * abs(rd.z)) : t / (1.0 + d0 * d0); return f + COLD * hl_k.x * ph * k * hl_m.y + COLD * mz_e.y * (1.0 - hl_m.w) * exp(-max(ro.y, 0.0) * 2.6) * mlow(rd.y * 2.6, min(t, 60.0)) + mz_h.rgb * (1.0 - exp(-t * .06)); }
vec3 htone(vec3 x, float warm){ x *= hl_k.z; x = mat3(vec3(.842, .0784, .0792), vec3(.0423, .8785, .0792), vec3(.0424, .0784, .8791)) * x; x = clamp((log2(max(x, vec3(1e-10))) + 12.47393) / 16.5, 0.0, 1.0); vec3 a = x * x; vec3 b = a * a; x = 15.5 * b * a - 40.14 * b * x + 31.96 * b - 6.868 * a * x + .4298 * a + .1191 * x - .00232;
	x = pow(max(x, vec3(0.0)), vec3(1.36 + .20 * warm)); x = mix(vec3(dot(x, vec3(.2126, .7152, .0722))), x, 1.22); x = mat3(vec3(1.1968, -.0980, -.0990), vec3(-.0528, 1.1519, -.0989), vec3(-.0529, -.0980, 1.1511)) * x; x = clamp(x, 0.0, 1.0); x += vec3(-.004, .004, .007) * (1.0 - smoothstep(0.0, .25, dot(x, vec3(.3, .6, .1))));
	// το παιχνίδι θα ξαναπεράσει τη δική του καμπύλη (filmic, λευκό 4): δίνουμε την αντίστροφη, ώστε στην οθόνη να βγει το χρώμα της ταινίας
	vec3 y = pow(max(x, vec3(0.0)), vec3(2.2)) * HWT + .0333333; vec3 qa = .88 * (1.0 - y); vec3 qb = .6 * (.1 - y); vec3 qc = .2 * (.01 - y * .3); return hs(max((-qb + sqrt(max(qb * qb - 4.0 * qa * qc, vec3(0.0)))) / (2.0 * qa), vec3(0.0)) * hl_k.w); }
// πόσο μέσα στον διάδρομο είναι ένα σημείο του κόσμου
float hin(vec3 w){ return hss(34.90, 35.06, w.z) * hss(37.86, 37.74, w.z); }
// ένα αντικείμενο ή σώμα με το φως και τον αέρα του διαδρόμου, έτοιμο για EMISSION. a σε sRGB, wn στον κόσμο
vec3 hobj(vec3 w, vec3 wn, vec3 cam, vec3 a, float r, float ao, float sp){ vec3 p = hfilm(w); vec3 ro = hfilm(cam); vec3 rd = p - ro; float t = length(rd); rd /= t; vec3 n = hdir(wn); vec3 s; vec3 c = hl(a) * hlight(p, n, n, -rd, max(r, .12), ao, false, sp > .01, s) + s * sp; return htone(c * exp(-t * .022) + hair(ro, rd, t), hl_m.w); }
"
## Οι επιφάνειες του Level: αυτό μπαίνει στο τέλος του fragment, εκεί που τα χνάρια του παλιού φωτός έχουν ήδη υπολογιστεί.
const DECL := "uniform sampler2D hl_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D hl_n : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D hl_text : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
"
const SURF := "
	float hm = hss(33.0, 35.05, w.z); vec3 hro = hfilm(CAMERA_POSITION_WORLD); vec3 hp = hfilm(w); vec3 hrd = hp - hro; float ht = length(hrd); hrd /= ht; float fa = 1.0 - exp(-ht * .05);
	if (hm > 0.0) {
		vec3 hg = hdir(gn); float life = hlife(hp.z); vec3 a0 = hl(c); vec3 a1 = a0 * 1.5; float r0 = r; float r1 = r * .5; vec3 hn = hdir(wn); float nz = .5; float pl = 0.0; float sp = 0.0; float hb = clamp(1.3 - ht * .09, .25, 1.0);
#ifdef GROUND
		vec2 u = vec2(hp.z / 7.8, .5 - hp.x / 2.6); vec4 q = texture(hl_d, u); vec3 k = texture(hl_n, u).rgb; a0 = hl(q.rgb) * .625; nz = (q.a - .15) / .85; r0 = k.b; hn = normalize(vec3((k.g - .5) * 2.0 * hb, 1.0, (k.r - .5) * 2.0 * hb)); pl = 1.0; sp = 1.0;
		vec2 fw = max(fwidth(hp.xz) / .325, vec2(.001)); vec2 g2 = hp.xz / .325; vec2 ci = 2.0 * (abs(fract((g2 - .5 * fw) * .5) - .5) - abs(fract((g2 + .5 * fw) * .5) - .5)) / fw; float ck = .5 - .5 * ci.x * ci.y; vec2 ed = min(fract(g2), 1.0 - fract(g2)); float gr = (1.0 - hss(.006, .016 + max(fw.x, fw.y), min(ed.x, ed.y))) * clamp(1.0 - max(fw.x, fw.y) * 6.0, 0.0, 1.0);
		a1 = mix(vec3(.50, .40, .265), vec3(.125, .012, .011), ck) * (1.0 - .5 * gr); r1 = .15 + .05 * nz;
#else
		if (f_wall) { bool side = abs(hg.x) > .6; float hy = hp.y < 1.18 ? hp.y * .8347 : .985 + (hp.y - 1.18) * 1.1134; vec2 u = vec2((side ? hp.z + (hp.x < 0.0 ? 1.73 : 0.0) : hp.x + hp.z) / 8.0, 1.0 - hy / 3.0); vec4 q = texture(hl_d, u); vec3 k = texture(hl_n, u).rgb; a0 = hl(q.rgb) * .625; nz = (q.a - .15) / .85; r0 = k.b; vec2 kn = (k.rg - .5) * 2.0 * hb; hn = normalize(hg + (side ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)) * kn.x + vec3(0.0, 1.0, 0.0) * kn.y); pl = 1.0;
		float lw = step(hp.y, 1.18); a1 = mix(vec3(.594, .482, .318), vec3(.188, .0156, .015), lw) * (.95 + .08 * nz); r1 = mix(.42, .20, lw); sp = lw * (1.0 - smoothstep(.45, .7, r0));
		if (side && hp.x > 0.0) { vec2 tq = vec2((3.14 - hp.z) / 1.56, (hp.y - 1.30) / .78); if (all(greaterThan(tq, vec2(0.0))) && all(lessThan(tq, vec2(1.0)))) { float tx = texture(hl_text, vec2(tq.x * .5 + (hl_m.z > .5 ? .5 : 0.0), (1.0 - tq.y) * .5)).r; a0 = mix(a0, vec3(.34, .014, .010) * (.6 + .5 * nz), hss(.04, .7, tx) * .95); }
			vec2 pe = abs(hp.zy - vec2(1.28, 1.47)) - vec2(.165, .235); ao *= 1.0 - .55 * exp(-max(max(pe.x, pe.y), 0.0) / .05); }
		} else if (f_map) { vec2 u = vec2(hp.z / 7.8, .5 - hp.x / 2.6); vec4 q = texture(hl_d, u); vec3 k = texture(hl_n, u).rgb; a0 = hl(q.rgb) * .625; nz = (q.a - .15) / .85; r0 = .85; hn = normalize(vec3((k.g - .5) * 2.0 * hb, -1.0, (k.r - .5) * 2.0 * hb)); pl = 1.0; a1 = vec3(.50, .43, .32) * (1.0 - .1 * nz); r1 = .8;
		} else { nz = texture(hl_wall, vec2(hp.z + hp.y * .7, hp.y + hp.x) * .31).a; a0 *= .8; a1 *= vec3(1.0, .9, .82);
		if (f_tint) {
		// σωλήνες: πράσινοι και κόκκινοι όσο ζουν, σκουριά μετά
		float gp = step(hp.y, 2.60) * step(.9, abs(hp.x)); vec3 pc = mix(vec3(.035, .085, .055), vec3(.20, .022, .016), hp.x < 0.0 ? 1.0 - gp : gp); a1 = mix(a1, pc, step(2.2, hp.y) * step(.8, abs(hp.x))); { float rl = step(.84, hp.y) * step(hp.y, 1.06) + step(1.10, hp.y) * step(hp.y, 1.26); a1 = vec3(.20, .022, .016) * (.8 + .4 * nz); a1 = mix(a1, vec3(.21, .10, .045) * (.75 + .4 * nz), rl); a0 = mix(a0, vec3(.06, .042, .028) * (.5 + nz), rl); } { float bz = min(min(min(abs(hp.z - 11.33), abs(hp.z - 14.83)), min(abs(hp.z - 4.23), abs(hp.z + 4.27))), min(min(abs(hp.z + 7.07), abs(hp.z + 8.77)), min(abs(hp.z + 13.77), abs(hp.z + 17.27)))); a1 = mix(a1, vec3(.40, .33, .22) * (.86 + .2 * nz), step(bz, .10) * step(abs(hp.y - 1.60), .13)); }      // τα κουτιά των καλωδίων μένουν κρεμ, όχι κόκκινα
		a0 = mix(a0, mix(vec3(.045, .030, .020), pc * .55, smoothstep(.45, .7, nz)), step(2.2, hp.y) * .8); sp = .45; r1 = .38; r0 = max(r0, .45);
		} else if (f_spec) {
		a1 = mix(a0 * 1.3, vec3(.20, .095, .042) * (.7 + .5 * nz), step(.66, hp.y)); a0 = mix(a0, vec3(.05, .034, .022), .5) * (.5 + nz); sp = .6; r1 = .34;
		} }
#endif
		float hh = clamp(life * 1.7 - nz * .7, 0.0, 1.0); vec3 ha = mix(a0, a1, hh); float rr = mix(r0, r1, hh); float oc = .5 + .5 * (ao * ao * .55 + ao * .45); vec3 s; vec3 hc = ha * hlight(hp, hn, hg, -hrd, rr, oc, pl > .5, sp > .01, s) + s * sp * mix(.6, 1.0, oc);
		// ό,τι φωτίζουν τα σήματα και οι λάμπες των άλλων διαδρόμων
		vec3 oe = vec3(0.0); if (id.x < 10 || id.x > 16) oe += L0 * lm.r; if (id.y < 10 || id.y > 16) oe += L1 * lm.g; if (id.z < 10 || id.z > 16) oe += L2 * lm.b; hc += ha * oe * .014;
#ifdef GROUND
		{ vec3 rf = reflect(hrd, hn); rf.y = max(rf.y, .02); rf = normalize(rf); float f = .04 + .96 * p5(1.0 - clamp(dot(hn, -hrd), 0.0, 1.0)); float gl = (1.0 - hss(.1, .7, rr)) * min(f, .85); vec3 rc = vec3(0.0);
			float tx = ((rf.x > 0.0 ? HW : -HW) - hp.x) / (abs(rf.x) < .001 ? .001 : rf.x); float ty = HH / rf.y; float tz = rf.z > .001 ? (HE - hp.z) / rf.z : 99.0; float tm = min(tx, min(ty, tz));
			if (rf.z > .02) { vec3 h = hp + rf * tz; float b = rr * rr * tz * .9 + .03; vec2 e = vec2(abs(abs(h.x) - .46) - .37, abs(h.y - 1.25) - .90); rc += COLD * hl_k.x * 2.3 * hss(b, -b, e.x) * hss(b, -b, e.y) * hss(.6, -.1, tz - tm); }
  #ifdef HQ
			vec3 q3 = hp + rf * tm; if (tm < tz) { float lf = hss(.3, .8, hlife(q3.z)); vec3 qa = ty < tx ? mix(vec3(.16, .13, .09), vec3(.50, .43, .32), lf) : mix(mix(vec3(.24, .19, .12), vec3(.08, .012, .01), step(q3.y, 1.18)), mix(vec3(.58, .47, .31), vec3(.19, .016, .015), step(q3.y, 1.18)), lf); vec3 s2; rc += qa * hlight(q3, ty < tx ? vec3(0.0, -1.0, 0.0) : vec3(-sign(rf.x), 0.0, 0.0), ty < tx ? vec3(0.0, -1.0, 0.0) : vec3(-sign(rf.x), 0.0, 0.0), -rf, .8, .8, true, false, s2); }
			rc += hair(hp, rf, min(tm, 16.0));
  #else
			rc += WARM * (hlamp(hlow(hp.z)) + hlamp(hlow(hp.z) + 1) + hlamp(hlow(hp.z) + 2)) * .035 + COLD * hl_k.x * .030 * pow(clamp(dot(rf, normalize(vec3(0.0, 1.45, HE) - hp)), 0.0, 1.0), 9.0);
  #endif
			hc += rc * gl; }
#endif
		hc = hc * exp(-ht * .022) + hair(hro, hrd, min(ht, 30.0)); hc = htone(hc, hl_m.w); e = mix(e, hc, hm); c = mix(c, hs(ha * .55), hm); vn = normalize(mix(vn, (VIEW_MATRIX * vec4(-hn.z, hn.y, -hn.x, 0.0)).xyz, hm)); r = mix(r, max(rr, .25), hm); fa *= 1.0 - hm;
	}
	FOG = vec4(.02, .013, .012, fa);
"
## Αντικείμενα του διαδρόμου: COLOR το χρώμα ερειπωμένο, CUSTOM0 το χρώμα όπως ήταν και η γυαλάδα. UV2.x: 1 για ό,τι φέγγει (λάμπα UV2.y)
const PROP := "shader_type spatial; render_mode CULL;
LIBvarying vec3 wp; varying vec3 a1; varying float gl; varying flat vec2 em;
void vertex(){ a1 = CUSTOM0.rgb; gl = CUSTOM0.a; em = UV2; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){ vec3 p = hfilm(wp); vec3 ro = hfilm(CAMERA_POSITION_WORLD); vec3 rd = p - ro; float t = length(rd); rd /= t; vec3 n = hdir(normalize(mat3(INV_VIEW_MATRIX) * NORMAL)); float nz = texture(hl_wall, vec2(p.z + p.y * .7, p.y + p.x) * .31).a; float h = clamp(hlife(p.z) * 1.7 - nz * .7, 0.0, 1.0); vec3 c;
	if (em.x > 1.5) { c = COLD * 2.2 * hl_k.y * (.6 + .6 * nz); ALBEDO = vec3(0.0); }
	else if (em.x > .5) { float I = hlamp(int(em.y + .5)); c = mix(vec3(1.0, .42, .12), vec3(1.0, .74, .42), clamp(I, 0.0, 1.0)) * I * 11.0 + vec3(.012, .013, .012); ALBEDO = vec3(0.0); }
	else { vec3 a = mix(COLOR.rgb * (.45 + .8 * nz), a1, h); float r = mix(min(gl + .35, .85), gl, h); vec3 s; c = a * hlight(p, n, n, -rd, r, .8, false, true, s); c += s; ALBEDO = hs(a * .55); ROUGHNESS = r; }
	EMISSION = htone(c * exp(-t * .022) + hair(ro, rd, t), hl_m.w); SPECULAR = .3; FOG = vec4(0.0); }"
## Τα αντικείμενα από το things.bin (τηλέφωνο, πόρτες, πινακίδες) όταν στέκονται εδώ. Έξω από τον διάδρομο μένουν όπως ήταν.
const THING := "shader_type spatial;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D nm : filter_linear_mipmap_anisotropic, repeat_enable; uniform float gloss = 1.0; uniform float bump = 1.0; uniform bool masked = false; uniform vec3 dim = vec3(1.0);
LIBvarying vec3 tint; varying vec3 wp;
void vertex(){ UNPACK wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){ vec4 t = texture(alb, UV); t.a = clamp((t.a - .1) / .9, 0.0, 1.0); vec3 m = texture(nm, UV).rgb; vec3 a = t.rgb * (masked ? mix(vec3(1.0), tint * 2.0, t.a) : tint) * mix(.25, 1.0, COLOR.r); vec3 n = vec3((m.rg - .5) * bump * 2.0, 0.0); n.z = sqrt(max(1.0 - dot(n.xy, n.xy), .05)); NORMAL = normalize(TANGENT * n.x + BINORMAL * n.y + NORMAL * n.z); ROUGHNESS = clamp(m.b * gloss, .06, 1.0); SPECULAR = .5; AO = COLOR.r; AO_LIGHT_AFFECT = .4; float h = hin(wp);
	if (h > 0.0) { a *= mix(vec3(1.0), dim, h); EMISSION = hobj(wp, normalize(mat3(INV_VIEW_MATRIX) * NORMAL), CAMERA_POSITION_WORLD, a, clamp(m.b * gloss, .22, 1.0), COLOR.r, 1.0) * h; a *= 1.0 - .5 * h; FOG = vec4(.02, .013, .012, (1.0 - exp(-length(VERTEX) * .05)) * (1.0 - h)); }
	ALBEDO = a; }"
## Σκέτο χρώμα: καλώδια και ό,τι δεν έχει υφή
const PLAIN := "shader_type spatial; uniform vec3 col : source_color = vec3(.05); uniform float rough = .5; uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable; uniform vec2 uvs = vec2(1.0);
LIBvarying vec3 wp; void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){ float h = hin(wp); vec3 a = col * texture(tex, UV * uvs).rgb; ALBEDO = a * (1.0 - .5 * h); ROUGHNESS = rough; if (h > 0.0) { EMISSION = hobj(wp, normalize(mat3(INV_VIEW_MATRIX) * NORMAL), CAMERA_POSITION_WORLD, a, rough, 1.0, .5) * h; FOG = vec4(.02, .013, .012, (1.0 - exp(-length(VERTEX) * .05)) * (1.0 - h)); } else { EMISSION = mobj(wp, normalize(mat3(INV_VIEW_MATRIX) * NORMAL), CAMERA_POSITION_WORLD, a, 1.0); ALBEDO *= .6; FOG = vec4(0.0); } }"
## Ουρά για τους shader των σωμάτων (Person, Subscriber): μέσα στον διάδρομο παίρνουν το φως και τον αέρα του
const ACTOR := "
	{ vec3 hw = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; float hh = hss(34.0, 35.2, hw.z) * hss(38.2, 37.7, hw.z); if (hh > 0.0) { vec3 q = (NORMAL_MAP * 2.0 - 1.0) * NORMAL_MAP_DEPTH; q.z = sqrt(max(1.0 - dot(q.xy, q.xy), .05)); vec3 hn = normalize(mat3(INV_VIEW_MATRIX) * (TANGENT * q.x + BINORMAL * q.y + NORMAL * q.z)); EMISSION = hobj(hw, hn, CAMERA_POSITION_WORLD, ALBEDO * DARKEN, max(ROUGHNESS, .28), .8, SPECULAR) * hh; FOG = vec4(.02, .013, .012, (1.0 - exp(-length(VERTEX) * .05)) * (1.0 - hh)); } else { vec3 q = (NORMAL_MAP * 2.0 - 1.0) * NORMAL_MAP_DEPTH; q.z = sqrt(max(1.0 - dot(q.xy, q.xy), .05)); EMISSION += mobjk(hw, normalize(mat3(INV_VIEW_MATRIX) * (TANGENT * q.x + BINORMAL * q.y + NORMAL * q.z)), CAMERA_POSITION_WORLD, ALBEDO * (AIRK > .9 ? 1.8 : DARKEN), AO, AIRK); FOG = vec4(0.0); } }
}"
static func actor(code: String, k := 1.0) -> String:
	var e := code.rfind("}"); var i := code.find(";") + 1
	if code.substr(i, 13) == " render_mode ": i = code.find(";", i) + 1
	return code.left(i) + Mood.lib() + code.substr(i, e - i) + ACTOR.replace("DARKEN", "%.2f" % k).replace("AIRK", "1.0" if k > .9 else ".30")
## Το χαρτί με τα εσωτερικά δίπλα στο τηλέφωνο
const PAPER := "shader_type spatial; render_mode cull_disabled; uniform sampler2D hl_text : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
LIBvarying vec3 wp; varying vec3 o; void vertex(){ float g = hlife(.9); vec2 k = VERTEX.xy; VERTEX.z += (1.0 - g) * (.034 * smoothstep(.02, -.13, k.y) * smoothstep(-.02, .09, k.x) + .006 * sin(k.y * 40.0) * smoothstep(.10, -.10, k.y)) + .004 * smoothstep(.10, -.13, k.y); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){ vec2 u = UV; float nz = texture(hl_wall, u * .13 + .37).a; float g = hlife(.9); vec4 t = texture(hl_text, vec2(u.x * .5 + (hl_m.z > .5 ? .5 : 0.0), .5 + u.y * .5)); vec3 a = mix(vec3(.66, .61, .47) * (.60 + .45 * nz), vec3(.90, .87, .76), g); a = mix(a, vec3(.10, .09, .08), t.r * .85); a = mix(a, vec3(.62, .07, .04), t.g * (1.0 - g) * .9); if (u.y > .93 - .05 * nz * (1.0 - g)) discard; ALBEDO = a * .5; EMISSION = hobj(wp, normalize(mat3(INV_VIEW_MATRIX) * NORMAL), CAMERA_POSITION_WORLD, a, .8, 1.0, 0.0); FOG = vec4(0.0); }"
## Η τζαμόπορτα στο τέλος: κρύο φως χωρίς να φαίνεται τι είναι πίσω
const DOOR := "shader_type spatial; render_mode unshaded;
LIBvarying vec3 wp; void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){ vec3 p = hfilm(wp); vec3 ro = hfilm(CAMERA_POSITION_WORLD); vec3 rd = p - ro; float t = length(rd); rd /= t; vec2 a = vec2(abs(p.x), p.y); vec2 g = abs(a - vec2(.46, 1.25)); float in_ = max(g.x - .37, g.y - .90); float mu = min(abs(a.y - .95), abs(a.y - 1.62)); float nz = texture(hl_wall, vec2(p.x, p.y) * .3).a; float nb = texture(hl_wall, vec2(p.x * .23 + .4, p.y * .11)).r; float aa = fwidth(p.x) + .002;
	float gs = hss(aa, -aa, in_) * hss(.018 - aa, .020 + aa, mu); vec3 c = vec3(.05, .06, .055) * .10 * COLD * hl_k.x; c = mix(c, COLD * hl_k.x * 2.5 * (.55 + .55 * nz + .3 * nb) * hss(0.0, .25, a.y) * (.65 + .35 * hss(.4, 1.9, a.y)), gs); ALBEDO = htone(c * exp(-t * .022) + hair(ro, rd, t), hl_m.w); FOG = vec4(0.0); }"

var w: World
var life := -4.0                 # πόσο μακριά έχει φτάσει το φως από το τηλέφωνο
var out_from := 0.0
var ringing := false
var since := 9.0                 # πόση ώρα χτυπάει ή σωπαίνει
var lit := PackedFloat32Array()
var bulb := .05
var blackout := 0.0              # το φως στο βάθος κόβεται για μια στιγμή
var cold: OmniLight3D
var amber: OmniLight3D
var halo: MeshInstance3D
var dust: CPUParticles3D
var chair: Node3D
var green: Node3D
var dry: Node3D
var frames: Array = []
var tilted: Array = []
var fall := 1.0
var glow := 1.0                  # πόσο φέγγει η τζαμόπορτα τώρα
var alive := 0.0                 # 0 ερείπιο, 1 όπως ήταν
var eaten := Vector2(-99, 0)
var here := 0.0                  # πόσο μέσα στον διάδρομο είναι ο παίκτης
var t := 0.0
static var _mats := {}
static var _lut: ImageTexture
static var ready_ := false
static var src: Image
static var src_tex: ImageTexture

static func lib() -> String:
	var white := 4.0; var wt := (white * (.88 * white + .06) + .002) / (white * (.88 * white + .6) + .06) - .0333333
	return LIB.replace("HAIR_N", "5" if Kit.small else "11").replace("HWT", "%.6f" % wt)

static func globals() -> void:
	if ready_: return
	ready_ = true
	for q in ["hl_a", "hl_b", "hl_c", "hl_f", "hl_k", "hl_m"]: RenderingServer.global_shader_parameter_add(q, RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO)
	src = Image.create(11, 4, false, Image.FORMAT_RGBAF); src_tex = ImageTexture.create_from_image(src); RenderingServer.global_shader_parameter_add("mz_src", RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, src_tex)
	RenderingServer.global_shader_parameter_add("hl_t", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ONE)
	var f := FileAccess.open("res://level/hall_light.bin", FileAccess.READ); var n := f.get_32(); _lut = ImageTexture.create_from_image(Image.create_from_data(128, 96, false, Image.FORMAT_RGBAH, f.get_buffer(f.get_length() - 4).decompress(n, FileAccess.COMPRESSION_BROTLI)))

static func dress(m: ShaderMaterial, d := "") -> void:
	m.set_shader_parameter("hl_lut", _lut); m.set_shader_parameter("hl_wall", Kit.pic("res://level/hall_wall_d.webp"))
	if d != "": m.set_shader_parameter("hl_d", Kit.pic("res://level/hall_%s_d.webp" % d)); m.set_shader_parameter("hl_n", Kit.pic("res://level/hall_%s_m.webp" % d)); m.set_shader_parameter("hl_text", Kit.pic("res://level/hall_text_d.webp"))

static func mat(code: String, cull := "cull_back") -> ShaderMaterial:
	var k := code.left(60) + cull + str(code.length())
	if not _mats.has(k): var m := ShaderMaterial.new(); m.shader = Kit.shader(code.replace("CULL", cull).replace("LIB", lib())); dress(m); _mats[k] = m
	return _mats[k]

# ---------------------------------------------------------------- πλέγματα με δύο χρώματα
class Bit:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var a := PackedFloat32Array(); var u2 := PackedVector2Array(); var ix := PackedInt32Array()
	func face(p: Array, c0: Color, c1: Color, rough: float, em := Vector2.ZERO) -> void:
		var q: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized(); var b := v.size()
		for i in p.size(): v.append(p[i]); n.append(q); c.append(c0); a.append_array([c1.r, c1.g, c1.b, rough]); u2.append(em)
		for i in range(1, p.size() - 1): ix.append_array([b, b + i, b + i + 1])
	func box(s: Vector3, x: Transform3D, c0: Color, c1: Color, rough: float, em := Vector2.ZERO) -> void:
		var h := s / 2
		for q in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.BACK, Vector3.UP], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK], [Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
			face([x * ((q[0] - q[1] - q[2]) * h), x * ((q[0] - q[1] + q[2]) * h), x * ((q[0] + q[1] + q[2]) * h), x * ((q[0] + q[1] - q[2]) * h)], c0, c1, rough, em)
	func rod(p: Array, r: Array, sides: int, c0: Color, c1: Color, rough: float, em := Vector2.ZERO) -> void:
		var me := Kit.tube(p, r, sides); var ar := me.surface_get_arrays(0); var b := v.size()
		for i in ar[Mesh.ARRAY_VERTEX].size(): v.append(ar[Mesh.ARRAY_VERTEX][i]); n.append(ar[Mesh.ARRAY_NORMAL][i]); c.append(c0); a.append_array([c1.r, c1.g, c1.b, rough]); u2.append(em)
		for i in ar[Mesh.ARRAY_INDEX]: ix.append(b + i)
	## Επιφάνεια από σειρές σημείων με ομαλή σκίαση (φύλλα).
	func sheet(rows: Array, c0: Color, c1: Color, rough: float) -> void:
		var b := v.size(); var w: int = rows[0].size()
		for j in rows.size():
			for e in w:
				var al: Vector3 = rows[mini(j + 1, rows.size() - 1)][e] - rows[maxi(j - 1, 0)][e]; var si: Vector3 = rows[j][mini(e + 1, w - 1)] - rows[j][maxi(e - 1, 0)]; var q := al.cross(si)
				v.append(rows[j][e]); n.append(q.normalized() if q.length() > 1e-9 else Vector3.UP); c.append(c0); var k := 1.25 if e * 2 + 1 == w else .9; a.append_array([c1.r * k, c1.g * k, c1.b * k, rough]); u2.append(Vector2.ZERO)
				if j + 1 < rows.size() and e + 1 < w: var i := b + j * w + e; ix.append_array([i, i + 1, i + w, i + 1, i + w + 1, i + w])
	func node(parent: Node3D, m: Material) -> MeshInstance3D:
		var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = n; ar[Mesh.ARRAY_COLOR] = c; ar[Mesh.ARRAY_CUSTOM0] = a; ar[Mesh.ARRAY_TEX_UV2] = u2; ar[Mesh.ARRAY_INDEX] = ix
		var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); var i := Kit.inst(me, m, parent); i.layers = Level.LAYER; return i

## Από συντεταγμένες ταινίας στον κόσμο.
static func F(x: float, y: float, z: float) -> Vector3: return Vector3(Z0 - z, y, MID - x)

func build(world: World) -> void:
	w = world; lit.resize(11); var m := mat(PROP); var two := mat(PROP, "cull_disabled")
	# η τζαμόπορτα
	var q := QuadMesh.new(); q.size = Vector2(1.96, 2.30); var d := Kit.inst(q, mat(DOOR), self, Vector3(1.325, 1.15, MID)); d.rotation.y = PI / 2; d.layers = Level.LAYER
	var b := Bit.new(); var wood := Color(.045, .035, .028); var wood1 := Color(.20, .10, .05)
	for s in [-1.0, 1.0]: b.box(Vector3(.09, 2.36, .10), Transform3D(Basis(), F(s * 1.02, 1.18, 15.56)), wood, wood1, .5)
	b.box(Vector3(.09, .10, 2.14), Transform3D(Basis(), F(0, 2.34, 15.56)), wood, wood1, .5)
	# ο φεγγίτης με τα κάγκελα, από όπου πέφτει το φως πάνω στο τηλέφωνο
	b.box(Vector3(1.02, .09, .05), Transform3D(Basis(), F(-1.28, 2.62, -.55)), wood, wood1, .5); b.box(Vector3(1.02, .09, .05), Transform3D(Basis(), F(-1.28, 1.96, -.55)), wood, wood1, .5)
	for s in [-1.0, 1.0]: b.box(Vector3(.09, .75, .05), Transform3D(Basis(), F(-1.28, 2.29, -.55 + s * .50)), wood, wood1, .5)
	b.box(Vector3(.92, .58, .01), Transform3D(Basis(), F(-1.292, 2.29, -.55)), Color.BLACK, Color.BLACK, .3, Vector2(2, 0))
	for k in [-.15, 0.0, .15]: b.box(Vector3(.022, .60, .022), Transform3D(Basis(), F(-1.27, 2.29, -.55 + k * 2)), Color(.02, .02, .02), Color(.05, .05, .05), .4)
	b.box(Vector3(.94, .022, .022), Transform3D(Basis(), F(-1.27, 2.29, -.55)), Color(.02, .02, .02), Color(.05, .05, .05), .4)
	# λάμπες: θήκη και δύο σωλήνες η καθεμία, εγκάρσιες. Δύο κρέμονται από τη μία άκρη.
	for i in LX.size():
		var n := Node3D.new(); add_child(n); n.position = Vector3(LX[i], 2.83, MID); var k := Bit.new(); var hang: float = {1: .36, 4: -.24, 8: .30}.get(i, 0.0); var px := .6 if hang > 0 else -.6
		k.box(Vector3(.17, .056, 1.28), Transform3D(Basis(), Vector3(0, 0, 0)), Color(.13, .11, .085), Color(.62, .58, .50), .5)
		for s in [-1.0, 1.0]: k.rod([Vector3(s * .04, -.046, -.60), Vector3(s * .04, -.046, .60)], [.0165, .0165], 8, Color.BLACK, Color.BLACK, .3, Vector2(1, i)); k.box(Vector3(.15, .07, .024), Transform3D(Basis(), Vector3(0, -.045, s * .625)), Color(.13, .11, .085), Color(.62, .58, .50), .5)
		k.node(n, m)
		if hang != 0.0: tilted.append([n, hang, px, LX[i]])
	# κάδρα
	for z in [3.9, 7.4, 11.0]:
		for s in [-1.0, 1.0]:
			if s > 0 and z < 5 or s < 0 and z > 10: continue
			var n := Node3D.new(); add_child(n); n.position = F(s * 1.285, 1.79, z); var k := Bit.new(); k.box(Vector3(.60, .43, .024), Transform3D(Basis(), Vector3(0, -.19, 0)), Color(.05, .035, .022), Color(.22, .10, .04), .35)
			k.box(Vector3(.50, .33, .004), Transform3D(Basis(), Vector3(0, -.19, .013)), Color(.10, .095, .075), Color(.50, .46, .37), .8); var f := .016
			k.face([Vector3(-.2, -.30, f), Vector3(-.2, -.17, f), Vector3(.2, -.17, f), Vector3(.2, -.30, f)], Color(.045, .05, .045), Color(.07, .14, .15), .3); k.face([Vector3(-.2, -.17, f), Vector3(-.2, -.07, f), Vector3(.2, -.07, f), Vector3(.2, -.17, f)], Color(.07, .07, .055), Color(.45, .36, .24), .3); k.face([Vector3(-.2, -.17, f + .001), Vector3(-.07, -.125, f + .001), Vector3(.06, -.15, f + .001), Vector3(.2, -.17, f + .001)], Color(.03, .03, .025), Color(.10, .09, .055), .3)
			k.node(n, m); n.rotation.y = 0.0 if s > 0 else PI; frames.append([n, .24 if int(z * 10 + s) % 2 else -.24, LX[0], Z0 - z])
	# καρέκλα
	chair = Node3D.new(); add_child(chair); chair.position = F(-.86, 0, 6.15); var ch := Bit.new(); var s0 := Color(.055, .036, .022); var s1 := Color(.27, .12, .045); var l0 := Color(.07, .04, .024); var l1 := Color(.26, .26, .24)
	ch.box(Vector3(.40, .026, .38), Transform3D(Basis(), Vector3(0, .45, 0)), s0, s1, .3); ch.box(Vector3(.38, .17, .018), Transform3D(Basis(Vector3.RIGHT, -.12), Vector3(0, .73, .215)), s0, s1, .3)
	for s in [-1.0, 1.0]:
		ch.rod([Vector3(s * .17, .44, -.15), Vector3(s * .19, .01, -.20)], [.0105, .0105], 6, l0, l1, .32); ch.rod([Vector3(s * .17, .80, .222), Vector3(s * .17, .44, .16), Vector3(s * .19, .01, .20)], [.0105, .0105, .0105], 6, l0, l1, .32); ch.rod([Vector3(s * .181, .2, -.18), Vector3(s * .181, .2, .18)], [.008, .008], 5, l0, l1, .32); ch.rod([Vector3(-.17, .415, s * .15), Vector3(.17, .415, s * .15)], [.008, .008], 5, l0, l1, .32)
	ch.node(chair, m)
	# φυτό: ένα ζωντανό κι ένα ξερό, στην ίδια γλάστρα
	var pot := Node3D.new(); add_child(pot); pot.position = F(.93, 0, 3.72); var pb := Bit.new(); pb.rod([Vector3.ZERO, Vector3(0, .25, 0), Vector3(0, .262, 0), Vector3(0, .31, 0)], [.115, .149, .170, .172], 20, Color(.065, .038, .025), Color(.33, .12, .055), .6); pb.rod([Vector3(0, .25, 0), Vector3(0, .312, 0)], [.14, .145], 16, Color(.02, .015, .01), Color(.05, .03, .02), .85); pb.node(pot, m)
	green = Node3D.new(); dry = Node3D.new(); pot.add_child(green); pot.add_child(dry); var rng := RandomNumberGenerator.new(); rng.seed = 9
	for g in [0, 1]:
		var k := Bit.new(); var stem := []; for i in 7: var y := i / 6.0 * (.84 if g else .74); stem.append(Vector3(.05 * sin(y * 4.0) + (0.0 if g else .12 * y * y), .28 + y, .03 * cos(y * 5.0)))
		var c0 := Color(.035, .022, .013); var c1 := Color(.05, .085, .025); k.rod(stem, [.015, .014, .013, .012, .010, .008, .005], 7, c0, c1, .6)
		for i in 13:
			var fr := .22 + i / 13.0 * .78; var base: Vector3 = stem[int(fr * 6)]; var an := i * 2.4; var dir := Vector3(cos(an), 0, sin(an)); var side := Vector3(-dir.z, 0, dir.x); var L := rng.randf_range(.30, .40) * (1.15 - fr * .35) * (1.0 if g else .55); var up := rng.randf_range(.5, .8) if g else -.5; var wd := .17 * L * 2.0 * (1.0 if g else .4)
			if not g and rng.randf() < .45: continue
			var rows := []; for j in 12: var u := j / 11.0; var p := base + dir * L * u * (1.0 if g else .6) + Vector3.UP * (up * u - u * u * (.85 if g else 1.0)) * L; var ww := wd * pow(sin(PI * clampf(u * .88 + .06, 0, 1)), .7); rows.append([p - side * ww + Vector3.UP * ww * .32, p - side * ww * .5 + Vector3.UP * ww * .2, p, p + side * ww * .5 + Vector3.UP * ww * .2, p + side * ww + Vector3.UP * ww * .32])
			k.sheet(rows, Color(.055, .032, .014), Color(.026, .078, .020) * rng.randf_range(.8, 1.2), .30)
		k.node(green if g else dry, two)
	# κατακόρυφος σωλήνας με βάνα
	var red0 := Color(.055, .028, .018); var red1 := Color(.24, .024, .018); b.rod([F(-1.19, 0, 3.42), F(-1.19, 2.66, 3.42)], [.045, .045], 12, red0, red1, .34)
	for y in [.42, 1.32, 2.22]: b.rod([F(-1.19, y - .02, 3.42), F(-1.19, y + .02, 3.42)], [.064, .064], 12, red0, red1, .34)
	var wh := []; for i in 17: wh.append(F(-1.06, 1.32 + .095 * sin(i * TAU / 16), 3.42 + .095 * cos(i * TAU / 16)))
	var wr := []; for i in 17: wr.append(.0095)
	b.rod(wh, wr, 7, red0, red1, .34); b.rod([F(-1.17, 1.32, 3.42), F(-1.045, 1.32, 3.42)], [.013, .013], 8, red0, red1, .34)
	for i in 5: b.rod([F(-1.06, 1.32, 3.42), F(-1.06, 1.32 + .093 * sin(i * TAU / 5), 3.42 + .093 * cos(i * TAU / 5))], [.006, .006], 5, red0, red1, .34)
	# κάσα γύρω από το τζάμι του κέντρου
	for fr: Array in [[0.0, 1.09, 1.80, .36], [0.0, 2.03, 1.76, .08], [-.84, 1.5, .08, 1.06], [.84, 1.5, .08, 1.06], [0.0, 1.5, .05, 1.0]]: b.box(Vector3(fr[2], fr[3], .17 if fr[3] == .36 else .09), Transform3D(Basis(), Vector3(11 * C + fr[0], fr[1], 13.5 * C + .02)), Color(.05, .038, .028), Color(.20, .10, .05), .5)
	b.node(self, m)
	# σκόνη στον αέρα, γύρω από τον παίκτη
	dust = CPUParticles3D.new(); var dm := QuadMesh.new(); dm.size = Vector2.ONE * .016; var du := Kit.glow(Color(.30, .36, .36)); du.albedo_texture = Kit.tex("halo"); du.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; du.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; du.disable_fog = true; du.vertex_color_use_as_albedo = true; dust.mesh = dm; dust.material_override = du
	dust.amount = 34 if Kit.small else 70; dust.lifetime = 9.0; dust.preprocess = 9.0; dust.local_coords = false; dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; dust.emission_box_extents = Vector3(3.2, 1.15, 1.15); dust.gravity = Vector3.ZERO; dust.direction = Vector3(1, .3, .2); dust.spread = 180; dust.initial_velocity_min = .01; dust.initial_velocity_max = .05; dust.scale_amount_min = .4; dust.scale_amount_max = 1.5
	var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 0)); gr.set_color(1, Color(1, 1, 1, 0)); gr.add_point(.25, Color.WHITE); gr.add_point(.75, Color.WHITE); dust.color_ramp = gr; dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; dust.emitting = false; add_child(dust)
	# κρύο φως για ό,τι κινείται εδώ μέσα (άνθρωποι, εκείνο), και το λαμπάκι
	cold = OmniLight3D.new(); cold.light_color = Color(.45, .85, 1.0); cold.omni_range = 19; cold.omni_attenuation = .7; cold.position = F(0, 1.6, 15.0); cold.light_cull_mask = 1; add_child(cold)
	amber = OmniLight3D.new(); amber.light_color = Color(1, .50, .16); amber.omni_range = 1.9; amber.omni_attenuation = 1.4; amber.position = F(1.10, 1.66, 1.12); amber.light_cull_mask = 1; add_child(amber)

	# χαρτί, λαμπάκι, και ό,τι υπήρχε ήδη εδώ παίρνει το ίδιο φως
	var pq := QuadMesh.new(); pq.size = Vector2(.185, .262); pq.subdivide_depth = 10; pq.subdivide_width = 6; var pm := ShaderMaterial.new(); pm.shader = Kit.shader(PAPER.replace("LIB", lib())); dress(pm); pm.set_shader_parameter("hl_text", Kit.pic("res://level/hall_text_d.webp")); Kit.inst(pq, pm, self, F(1.290, 1.446, .9325)).layers = Level.LAYER
	var ph: Dictionary = w.phones[PHONE]; adopt(ph.node, {"metal": Vector3(.30, .27, .24), "card": Vector3(.80, .78, .72), "paper": Vector3(.72, .70, .62)})
	var hm := Kit.glow(Color(1, .5, .15)); hm.albedo_texture = Kit.tex("halo"); hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; hm.disable_fog = true; var hq := QuadMesh.new(); hq.size = Vector2(.34, .34); halo = Kit.inst(hq, hm, ph.node, Vector3(.12, 1.645, .10)); halo.layers = Level.LAYER; halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for r in ["K", "E"]: adopt(w.doors[r].root, {"glass": Vector3(.7, .9, 1.0)})
	for n in w.signs: if absf(n.position.z - MID) < .5: adopt(n, {"metal": Vector3(.5, .5, .5)})

static var _things := {}
## Βάζει στα κομμάτια ενός αντικειμένου το φως του διαδρόμου. dim: πόσο σκουραίνει κάθε υλικό.
static func adopt(n: Node, dim := {}) -> void:
	for c in n.get_children(): adopt(c, dim)
	if not n is MeshInstance3D: return
	var old: Variant = n.material_override if n.material_override else n.mesh.surface_get_material(0) if n.mesh and n.mesh.get_surface_count() else null
	if old is StandardMaterial3D and old.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
		if not _things.has(old): var m := plain(old.albedo_color, old.roughness); _things[old] = m; m.set_shader_parameter("tex", old.albedo_texture if old.albedo_texture else null); m.set_shader_parameter("uvs", Vector2(old.uv1_scale.x, old.uv1_scale.y))
		n.material_override = _things[old]; return
	for k in Level._dyn:
		if Level._dyn[k] != old or not k in Level.DYNS: continue
		var id: String = k + str(dim.get(k, ""))
		if not _things.has(id):
			var m := ShaderMaterial.new(); m.shader = Kit.shader(THING.replace("LIB", lib()).replace("UNPACK", Level.UNPACK)); dress(m); _things[id] = m; m.set_shader_parameter("dim", dim.get(k, Vector3.ONE))
			for q in ["alb", "nm", "gloss", "bump", "masked"]: m.set_shader_parameter(q, old.get_shader_parameter(q))
		if n.material_override: n.material_override = _things[id]
		else: n.set_surface_override_material(0, _things[id])

static func plain(col: Color, rough: float) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = Kit.shader(PLAIN.replace("LIB", Mood.lib())); dress(m); Mood.dress(m); m.set_shader_parameter("col", col); m.set_shader_parameter("rough", rough); return m

## Καινούρια αρχή: ο διάδρομος όπως έμεινε.
func reset() -> void: life = -4.0; out_from = -4.0; ringing = false; since = 9.0; fall = 1.0; eaten = Vector2(-99, 0); blackout = 0.0; bulb = .34

## Πόσο ανάβει κάθε λάμπα από το κουδούνι, 0 ως 1. Ανάβει με δυο τρεμοπαίγματα, σβήνει με ουρά.
func _from_ring(i: int) -> float:
	var near: float = absf(LX[i] - F(0, 0, 1.28).x)
	return smoothstep(near - .6, near + .9, life)

## on: πόσο ανάβει κάθε λάμπα του ορόφου (World.step). it: εκείνο, που τρώει το φως γύρω του.
func step(d: float, player: Vector3, on: Array, it: Variant) -> void:
	t += d; var ph: Dictionary = w.phones[PHONE]; var r: bool = ph.ringing > 0.0
	if r != ringing: ringing = r; since = 0.0; out_from = maxf(life, -3.0)
	since += d
	if r: life = maxf(out_from, lerpf(-3.0, REACH, pow(clampf((since - .04) / 1.15, 0, 1), 1.25)))
	elif life > -3.9: var b := clampf((since - .55) / 1.25, 0, 1); life = lerpf(out_from, -4.0, 1.0 - pow(1.0 - b, 1.25)) if since > .55 else out_from
	here = smoothstep(33.2, 35.1, player.z) if player.z < 37.75 else 0.0
	visible = here > 0.0 or absf(player.x - C) < 1.4 or absf(player.x - 9 * C) < 1.4 or absf(player.x - 17 * C) < 1.4 or player.z > 30.0
	var far := Vector2(-99.0, 0.0)
	if it != null: far = Vector2(Z0 - it.x, clampf(4.5 - absf(it.z - MID) * .6, 0, 4.5))
	eaten = far if far.y > 0 and eaten.y <= 0 else Vector2(lerpf(eaten.x, far.x, minf(1, d * 6)), move_toward(eaten.y, far.y, d * 5))
	for i in 11: lit[i] = 0.0
	for k in on: lit[REAL[k[0]]] = k[1] * .45
	for i in 11:
		var a := _from_ring(i) * smoothstep(eaten.y, eaten.y + 2.5, absf(Z0 - LX[i] - eaten.x))
		if a > 0: a *= 1.65
		if a > 0 and not w.steady: a *= 1.0 + .035 * sin(t * 51 + i) - (.75 if r and a < .8 and fmod(t * 19 + i * .7, 1.0) < .4 else 0.0)
		lit[i] = maxf(lit[i], a)
	var beat: bool = r and fmod(ph.ringing, 2.0) > .8
	bulb = lerpf(bulb, (.55 + .45 * float(beat)) if r else .34, minf(1, d * (18 if r else 2.5))) * (1.0 + .05 * sin(t * 126) * float(beat) * float(not w.steady)); blackout = maxf(0, blackout - d)
	var al := smoothstep(-2.0, 12.0, life); var quiet := 1.0 - clampf((life + 3) / 12.0, 0, 1); var dead: bool = w.power != "on"; var end := (.42 + .58 * quiet) * (1.0 + .05 * sin(t * 2.3) * sin(t * .83)) * (.03 if blackout > 0 else 1.0)
	var S := RenderingServer
	for i in 11: src.set_pixel(i, 3, Color(lit[i], LZ[i], 0, 0))
	src_tex.update(src)
	S.global_shader_parameter_set("hl_a", Vector4(lit[0], lit[1], lit[2], lit[3])); S.global_shader_parameter_set("hl_b", Vector4(lit[4], lit[5], lit[6], lit[7])); S.global_shader_parameter_set("hl_c", Vector4(lit[8], lit[9], lit[10], bulb))
	S.global_shader_parameter_set("hl_f", Vector4(1.28, life, eaten.x, eaten.y - 1.0))
	S.global_shader_parameter_set("hl_k", Vector4(end, (.15 + .85 * quiet), expo * lerpf(1.72, 1.62, al), 1.0 / base)); S.global_shader_parameter_set("hl_m", Vector4(amb, mist, 1.0 if L10n.lang == "en" else 0.0, al))
	alive = al; glow = end; dust.emitting = here > .5; dust.visible = here > .5; dust.position = Vector3(player.x, 1.35, MID); (dust.material_override as StandardMaterial3D).albedo_color = Color(.30, .38, .38).lerp(Color(.55, .36, .18), al) * (.55 + .45 * end)
	halo.material_override.albedo_color = Color(1, .36, .09) * bulb * .8; halo.visible = visible; ph.led.albedo_color = Color(1, .46, .13) * (.35 + bulb * 1.3); cold.light_energy = end * 1.6; cold.visible = here > 0 or visible; amber.light_energy = bulb * 1.1; amber.visible = visible
	# ό,τι κινείται μαζί με το φως
	var near := func(x: float) -> float: return smoothstep(1.9, -1.9, absf(x - 15.6) - life)
	var cl: float = near.call(chair.position.x); fall = move_toward(fall, 0.0 if cl > .6 else 1.0, d / (.55 if cl > .6 else .42)); var fk := 1.0 - pow(1.0 - fall, 2.0) if cl > .6 else pow(fall, 2.1)
	chair.rotation = Vector3(0, PI / 2 + .35 + fk * 1.5, 0); chair.basis = chair.basis * Basis(Vector3.RIGHT, fk * PI / 2); chair.position.y = .20 * sin(fk * PI / 2) + .01
	var gl: float = near.call(F(0, 0, 3.72).x); green.visible = gl > .02; green.scale = Vector3.ONE * lerpf(.35, 1.0, smoothstep(0, 1, gl)); dry.visible = gl < .6
	for q in frames: q[0].rotation.z = q[1] * (1.0 - smoothstep(0, 1, near.call(q[3])))
	for q in tilted: var k: float = 1.0 - smoothstep(0, 1, near.call(q[3])); q[0].transform = Transform3D(Basis(), Vector3(q[3], 2.83, MID + q[2])) * Transform3D(Basis(Vector3.RIGHT, q[1] * k), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0, -q[2]))
var expo := 1.0
var base := 1.25                 # η έκθεση του Environment, για να βγαίνει ίδιο χρώμα σε κάθε οθόνη
var amb := .015
var mist := .044
