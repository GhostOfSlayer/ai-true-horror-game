extends SceneTree
## Γύρος σε όλο τον όροφο: godot --path . --rendering-driver opengl3 -s tools/tour.gd -- φάκελος [όνομα...] [pc|small] [web] [size=1920x1080] [ck=dark]
## ck: με τα χρώματα και το ρεύμα αυτού του κεφαλαίου.
var g: Node
var dir := ""
var only: Array = []
var ck := ""
func _init() -> void: run()
func go(n: String, x: float, y: float, yaw: float, pitch := 0.0, f := Callable()) -> void:
	if only.any(func(q): return not "=" in q and not q in ["pc", "small", "web"]) and not n in only: return
	RenderingServer.render_loop_enabled = false      # ζωγραφίζονται μόνο τα καρέ που σώζονται
	g.reset(); g.state = "view"; g.hud.screen = "play"; g.hud.show_stick = false; g.has_torch = true
	for d in Plan.DOORS: if d != "E": g.world.snap_door(d, true)
	g.pos = Vector3(x * Plan.C, 0, y * Plan.C); g.yaw = yaw; g.pitch = pitch; g.cam.fov = 70
	if ck != "" and "mood" in g.world: g.world.mood.chapter(ck, true)
	if ck in ["dark"]: g.world.power = "off"
	if ck in ["run", "choose"]: g.world.power = "red"
	if f.is_valid(): f.call()
	for i in 24: g.step(.05); g.sub.step(.05, g.pos, 0.0, 9.0)
	g.blink = -1; g.torch.visible = g.has_torch; RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir + "/" + n + ".png")
func run() -> void:
	var a := OS.get_cmdline_user_args(); dir = a[0]; only = Array(a.slice(1)); DirAccess.make_dir_recursive_absolute(dir); var z := PackedStringArray(["1600", "720"]); for q in only: if q.begins_with("size="): z = q.substr(5).split("x") 
	for q in only: if q.begins_with("ck="): ck = q.substr(3)
	for i in 3: await process_frame
	root.size = Vector2i(int(z[0]), int(z[1])); for i in 4: await process_frame
	g = load("res://main.tscn").instantiate(); root.add_child(g); await process_frame; g.auto = false; if "web" in OS.get_cmdline_user_args(): g.one_light(); g.opt.lang = "el"; g.opt.flash = false
	if "pc" in only: g.hud.big_screen = true; g.hud._desk(true); g.opt.gfx = 2
	g.apply_opt(); var W := PI / 2; var E := -PI / 2; var S := PI
	await go("north_w", 7.0, 4, W); await go("north_e", 6.2, 4, E); await go("phone41", 12.6, 4.15, E + .35); await go("west_s", 1, 6.9, S); await go("west_n", 1, 12.4, 0.0)
	await go("east_s", 17, 9.9, S); await go("east_n", 17, 8.0, 0.0); await go("mid_e", 7.6, 9, E); await go("mid_w", 6.6, 9, W); await go("cen_n", 9, 12.9, 0.0); await go("cen_s", 9, 5.4, S)
	await go("first", 12.25, 12.35, 0.0, 0.0, func(): g.has_torch = false); await go("office", 12.2, 12.9, 0.05, -.08); await go("desk", 12.2, 11.35, 0.0, -.45, func(): g.has_torch = false); await go("office2", 11.2, 11.5, -2.3, -.05); await go("pumps", 2.1, 12.5, -PI / 2 + .25); await go("laundry", 3.2, 3.4, .25); await go("laundry2", 1.6, 1.8, -1.25)
	await go("ward", 10.2, 7.9, -PI / 2 + .55); await go("dorms", 12.4, 3.1, .45); await go("dorms2", 10.2, 2.9, -1.1); await go("archive", 4.2, 8.3, .05); await go("gen", 16.3, 7.9, PI / 2 - .45)
	await go("lobby", 9, 12.9, PI)
	await go("hall", 11.4, 14, W); await go("lift", 9, 15.12, 0.0, .03, func(): g.world.snap_door("E", true))
	await go("mon_n", 9.4, 4, W, .02, func(): g.sub.place(Plan.pos(Vector2i(5, 4)), "stand", -W))
	await go("mon_m", 8.2, 9, E, .02, func(): g.sub.place(Plan.pos(Vector2i(11, 9)), "stand", W))
	await go("mon_e", 17, 9.2, S, .02, func(): g.sub.place(Plan.pos(Vector2i(17, 12)) + Vector3(0, 0, -.9), "stand", 0.0))
	await go("mon_near", 7.0, 9, E, .05, func(): g.sub.place(Plan.pos(Vector2i(8, 9)) + Vector3(.9, 0, 0), "stand", W))
	await go("window", 11.6, 14.1, .5)
	await go("people", 9, 10.9, 0.0, -.04, func():
		for i in 4: g.add_person(["manos", "sarri", "vergou", "maria"][i], false, Plan.pos(Vector2i(9, 10)) + Vector3(-.95 + i * .63, 0, .1), 0.0))
	await go("ring_n", 12.4, 4.1, E + .1, 0.0, func(): g.world.phones[1].ringing = 9.0)
	await go("ring_m", 8.2, 9, W, 0.0, func(): g.world.phones[5].ringing = 9.0)
	quit()
