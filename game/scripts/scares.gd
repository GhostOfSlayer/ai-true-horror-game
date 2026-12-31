class_name Scares
extends Node
## Τυχαίες τρομάρες από το περιβάλλον. Δεν τις ακούει το τέρας και δεν αλλάζουν τίποτα στο παιχνίδι.
const KINDS := ["pipe", "lamp", "figure"]     # οι δυνατές, με τυχαία σειρά· η πόρτα μόνο μία φορά, ως τρίτη
const MOST := 4                 # ανά βάρδια
var m: Node
var wait := 15.0                # μετράει μόνο όσο περπατάς ήσυχα στους διαδρόμους
var deck: Array = []
var kind := ""                  # ποια παίζει τώρα
var t := 0.0
var jolt := 0.0
var prop: Node3D                # ο σωλήνας ή οι σπίθες· μένει ως την επόμενη αρχή
var vel := 0.0
var bounces := 0
var lamp := {}
var flash: OmniLight3D
var door := ""
var ghost: Subscriber

func _ready() -> void:
	ghost = Subscriber.new(m.plan); ghost.kill = false; add_child(ghost)

## Σε κάθε νέα αρχή ή συνέχεια.
func reset() -> void:
	stop(); wait = randf_range(8.0, 15.0)
	if prop: prop.queue_free(); prop = null
	if not lamp.is_empty(): lamp.dead = 0.0; lamp = {}

## Κόβει ό,τι παίζει (π.χ. σε έπιασε).
func stop() -> void:
	if door != "": m.world._pose_door(door); door = ""
	if flash: flash.queue_free(); flash = null
	if ghost: ghost.hide_away()
	kind = ""; jolt = 0.0; m.cam.h_offset = 0; m.cam.v_offset = 0

func step(d: float) -> void:
	if jolt > 0:
		jolt -= d; var k := maxf(0.0, jolt) * .09
		m.cam.h_offset = randf_range(-k, k); m.cam.v_offset = randf_range(-k, k)
	if kind != "": _run(d); return
	if m.opt.calm or int(m.g.get("scares", 0)) >= MOST or not _quiet(): return
	wait -= d
	if wait > 0: return
	var n := int(m.g.get("scares", 0))
	if n == 2 and play("door"): _count(n); return
	if deck.is_empty(): deck = KINDS.duplicate(); deck.shuffle()
	for i in deck.size():
		if play(deck[i]): deck.remove_at(i); _count(n); return
	wait = 1.0                    # δεν υπάρχει χώρος εδώ, ξαναδοκιμάζει

func _count(n: int) -> void: m.g.scares = n + 1; wait = randf_range(20.0, 40.0)

## Ποτέ πάνω σε κουβέντα ή όσο το τέρας είναι κοντά.
func _quiet() -> bool:
	if m.state != "play" or m.hud.screen != "play" or m.frozen or m.hud.line != "" or not m.hud.choices.is_empty() or m.hud.rec: return false
	if m.plan.room(m.pos) != "." or m.fear > .35: return false
	return m.sub.mode == "off" or m.sub.position.distance_to(m.pos) > 9.0

## Ως πόσα μέτρα μπροστά σου είναι ανοιχτός διάδρομος.
func _ahead(most: float) -> float:
	var fw := Vector3(-sin(m.yaw), 0, -cos(m.yaw)); var best := 0.0
	for i in range(1, int(most / .25) + 1):
		var q: Vector3 = m.pos + fw * i * .25
		if m.plan.collide(q, .3).distance_to(q) > .01 or not m.plan.sees(m.pos, q) or m.plan.room(q) != ".": break
		best = i * .25
	return best

## false αν από εδώ δεν γίνεται.
func play(k: String) -> bool:
	var fw := Vector3(-sin(m.yaw), 0, -cos(m.yaw))
	match k:
		"pipe":
			var far := _ahead(3.4)
			if far < 2.5: return false
			if prop: prop.queue_free()
			prop = Node3D.new(); m.add_child(prop); prop.position = m.pos + fw * far + Vector3(0, 2.75, 0); prop.rotation = Vector3(0, m.yaw + randf_range(-.4, .4), .12)
			var rust := Kit.mat("", .5, Color("6a3a22"), .5)
			Kit.cyl(.085, 1.7, Vector3.ZERO, rust, prop, Vector3(0, 0, PI / 2), 12)
			for x in [-.83, .83]: Kit.cyl(.12, .07, Vector3(x, 0, 0), rust, prop, Vector3(0, 0, PI / 2), 12)
			vel = 0.0; bounces = 0; m.sfx.at("metal1", prop.position, 1.6, 1.5)
		"lamp":
			if m.world.power != "on": return false
			lamp = {}; var best := 1e9
			for L in m.world.lamps:
				var far: float = Vector2(L.pos.x - m.pos.x, L.pos.z - m.pos.z).length()
				if far < 2.5 or far > 8.0 or L.dead > 0 or far >= best or not m.plan.sees(m.pos, L.pos) or fw.dot((L.pos - m.pos).normalized()) < .8: continue
				lamp = L; best = far
			if lamp.is_empty(): return false
			var at: Vector3 = lamp.pos + Vector3(0, Plan.H - .15, 0); lamp.dead = 1.0
			if prop: prop.queue_free()
			var p := CPUParticles3D.new(); p.amount = 90; p.lifetime = 1.1; p.one_shot = true; p.explosiveness = .95; p.direction = Vector3.DOWN; p.spread = 70.0
			p.initial_velocity_min = 1.0; p.initial_velocity_max = 4.5; p.gravity = Vector3(0, -9.0, 0)
			var qm := QuadMesh.new(); qm.size = Vector2(.035, .035); var sm := Kit.glow(Color(1, .78, .35)); sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; qm.material = sm; p.mesh = qm
			prop = p; m.add_child(p); p.position = at; p.emitting = true
			flash = OmniLight3D.new(); flash.light_color = Color(1, .9, .7); flash.omni_range = 9.0; flash.light_energy = 6.0; flash.position = at + Vector3(0, -.2, 0); m.add_child(flash)
			m.sfx.at("burst", at, 3.0); _hit(150)
		"door":
			door = ""; var best := 7.0
			for d in Plan.DOORS:
				if d == "E" or m.world.doors[d].open > .01: continue
				var s: Vector3 = m.world._side(d)[0]; var far: float = s.distance_to(m.pos)
				if far < best and far > 1.2 and m.plan.sees(m.pos, s.lerp(m.pos, .15)): door = d; best = far
			var at: Vector3 = (m.world._side(door)[0] if door != "" else m.pos - fw * 3.0) + Vector3(0, 1.2, 0)
			m.sfx.at("bang", at, 3.5); _hit(250)
		"figure":
			var far := _ahead(8.0)
			if far < 4.5: return false
			ghost.place(m.pos + fw * far, "stand", atan2(-fw.x, -fw.z)); ghost.step(.05, m.pos, 0.0, 9.0)
			m.sfx.play("sting", .9, 1.6); m.buzz(80)
		_: return false
	kind = k; t = 0.0; return true

func _hit(ms: int) -> void: jolt = .35; m.buzz(ms); m.heart = 0.0

func _run(d: float) -> void:
	t += d
	match kind:
		"pipe":
			vel += 9.8 * d; prop.position.y -= vel * d; prop.rotation.z = move_toward(prop.rotation.z, 0.0, d * .25); prop.rotation.x += d * 4.0
			if prop.position.y <= .09 and vel > 0:
				prop.position.y = .09; bounces += 1
				if bounces == 1: m.sfx.at("crash", prop.position, 3.5); _hit(250)
				vel = -vel * .28 if bounces < 3 else 0.0
				if bounces >= 3: kind = ""
		"lamp":
			if flash: flash.light_energy = 6.0 * maxf(0.0, 1.0 - t / .25) * (.35 if not m.opt.flash else 1.0 if fmod(t, .09) < .06 else .2)
			if t > 1.3: flash.queue_free(); flash = null; kind = ""
		"door":
			if door != "" and t < .7: m.world.doors[door].pivot.rotation.y = absf(sin(t * 34.0)) * .09 * (1.0 - t / .7)
			elif t >= .7: stop()
		"figure":
			ghost.step(d, m.pos, 0.0, 9.0)
			if t > 1.1 or ghost.position.distance_to(m.pos) < 3.2: m.blink = .3 if m.opt.flash else 0.0; m.sfx.play("off", .9); ghost.hide_away(); kind = ""
