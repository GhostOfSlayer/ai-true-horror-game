extends SceneTree
## Εικόνες του νότιου διαδρόμου: -- outdir [pc] [size=WxH] [όνομα...]
var g: Node
var dir := ""
var only: Array = []
func _init() -> void: run()
func shot(n: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir + "/" + n + ".png")
func go(n: String, x: float, y: float, yaw: float, pitch := 0.0, f := Callable()) -> void:
	if only.any(func(q): return not "=" in q and not q in ["pc", "small"]) and not n in only: return
	g.reset(); g.state = "view"; g.hud.screen = "play"; g.hud.show_stick = false; g.has_torch = false
	g.pos = Vector3(x * Plan.C, 0, y * Plan.C); g.yaw = yaw; g.pitch = pitch; g.cam.fov = 70
	if f.is_valid(): f.call()
	for i in 14: g.step(.05); g.sub.step(.05, g.pos, 0.0, 9.0)
	if n.begins_with("f_"): g.cam.fov = rad_to_deg(.74); g.cam.position.y = 1.5
	g.blink = -1; g.torch.visible = g.has_torch; await shot(n)
func run() -> void:
	var a := OS.get_cmdline_user_args(); dir = a[0]; only = Array(a.slice(1)); var z := PackedStringArray(["1600", "720"]); for q in only: if q.begins_with("size="): z = q.substr(5).split("x")
	for i in 3: await process_frame
	root.size = Vector2i(int(z[0]), int(z[1])); for i in 4: await process_frame
	g = load("res://main.tscn").instantiate(); root.add_child(g); await process_frame; g.auto = false; g.opt.stats = false; g.opt.lang = "el"
	if "pc" in only: g.hud.big_screen = true; g.hud._desk(true); g.opt.gfx = 2
	g.apply_opt()
	for i in 5: g.step(.05)
	if only.any(func(q): return not "=" in q and not q in ["pc", "small"]) == false or "title" in only:
		for q in [["title", 5.2], ["title_ring", 9.05], ["title_alive", 11.5], ["title_it", 14.3], ["title_menu", 5.2]]:
			if "film" in g and g.film: g.film.t = 0.0; for i in 50: g.step(.05); g.film.t = q[1]; g.step(.01)
			if q[0] == "title_menu": g.hud.screen = "settings"; g.hud.queue_redraw()
			await shot(q[0])
		g.hud.screen = "title"
	var dark := func(): for L in g.world.lamps: if L.pos.z > 13 * Plan.C: L.dead = .8
	await go("f_dark", 17.48 / Plan.C, 14 - .21 / Plan.C, PI / 2 - .237, -.018, dark)
	await go("f_lamps", 17.48 / Plan.C, 14 - .21 / Plan.C, PI / 2 - .237, -.018)
	await go("f_ring", 17.38 / Plan.C, 14 - .25 / Plan.C, PI / 2 - .245, -.018, func(): dark.call(); g.world.phones[4].ringing = 9.0; for i in 30: g.step(.05))
	await go("f_end", 16.7 / Plan.C, 14 - .37 / Plan.C, PI / 2 - .43, .03, dark)
	await go("ring", 9.2, 14, PI / 2, 0.0, func(): dark.call(); g.world.phones[4].ringing = 9.0; for i in 30: g.step(.05))
	await go("box", 8.75, 14.1, 1.05, .03, func(): dark.call(); g.world.phones[4].ringing = 9.0; for i in 30: g.step(.05))
	await go("walk", 10.5, 14, PI / 2); await go("film", 6.35, 14.08, PI / 2 - .2, -.02); await go("filmdark", 6.35, 14.08, PI / 2 - .2, -.02, dark); await go("filme", 5.7, 13.92, -PI / 2 - .2, -.02)
	await go("end", 3.4, 14, PI / 2); await go("torch", 8, 14, PI / 2, -.1, func(): g.has_torch = true; dark.call()); await go("corner", 1, 13.0, PI); await go("lift", 9, 12.6, PI, -.03); await go("south", 9.4, 14, 1.0); await go("east", 7, 14, -PI / 2)
	var it := func(x: float): g.sub.place(Vector3(x, 0, 14 * Plan.C), "script", PI / 2)
	await go("f_sub", 17.48 / Plan.C, 14 - .21 / Plan.C, PI / 2 - .237, -.018, func(): dark.call(); it.call(11.6))
	await go("sub", 9, 14, PI / 2, 0, func(): it.call(17.5); g.has_torch = true)
	# η σκηνή με το κουδούνι όπως παίζεται: ο παίκτης περπατά προς τα δυτικά
	if "story" in only:
		g.reset(); g.g = g.fresh(); g.hud.screen = "play"; g.state = "play"; g.hud.show_stick = false; g.pos = Vector3(9.0 * Plan.C, 0, 14 * Plan.C); g.yaw = PI / 2 - .06; g.pitch = -.02; g.has_torch = true; g.cam.fov = 70; g.story = load("res://scripts/story.gd").new(); g.story.m = g; g.add_child(g.story); g.story.set_process(false); g.story._corridor()
		for i in 170:
			if g.pos.x > 6.9 * Plan.C: g.pos.x -= 1.5 * .066
			g.step(.066)
			if i % 9 == 0: g.blink = -1; await shot("story%03d" % i)
	quit()
