extends SceneTree
## Μετρήσεις: χρόνος φόρτωσης, μνήμη, εικόνα ανά χώρο. xvfb-run godot --path . --rendering-driver opengl3 -s tools/measure.gd -- [full]
## Τα καρέ εδώ βγαίνουν χωρίς κάρτα γραφικών: χρήσιμα μόνο για σύγκριση πριν και μετά, όχι ως καρέ κινητού.
func _init() -> void: run()
func mb(x: float) -> float: return snappedf(x / 1048576.0, .1)
func run() -> void:
	for i in 3: await process_frame
	root.size = Vector2i(1600, 720); var t0 := Time.get_ticks_msec(); var m0 := Performance.get_monitor(Performance.MEMORY_STATIC)
	var s: PackedScene = load("res://main.tscn"); var g: Node = s.instantiate(); var t1 := Time.get_ticks_msec(); root.add_child(g); var t2 := Time.get_ticks_msec(); await process_frame; await process_frame; var t3 := Time.get_ticks_msec()
	print("φόρτωση ms: σκηνή %d, στήσιμο %d, πρώτα καρέ %d, σύνολο %d" % [t1 - t0, t2 - t1, t3 - t2, t3 - t0]); g.auto = false; g.opt.gfx = 1; g.hud.big_screen = false; g.gfx = -1; g.apply_opt()
	print("μνήμη MB: στατική %s (αιχμή %s), κάρτας %s, υφές %s, πλέγματα %s, αρχή %s" % [mb(Performance.get_monitor(Performance.MEMORY_STATIC)), mb(Performance.get_monitor(Performance.MEMORY_STATIC_MAX)), mb(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)), mb(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)), mb(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)), mb(m0)])
	for v in [["νότια", 9, 13.6, 0.0], ["βόρεια", 5.6, 4, -PI / 2], ["ανατολικά", 17, 13.9, 0.0], ["Πλυντήρια", 3.2, 3.3, .3], ["τέρας κοντά", 9, 9.35, .02], ["διάδρομος 40", 9.2, 14, PI / 2], ["κουδούνι", 6.7, 14, PI / 2 - .24]]:
		if Array(OS.get_cmdline_user_args()).any(func(q): return q.begins_with("only=") and not v[0] in q): continue      # only=νότια,βόρεια
		g.reset(); g.state = "view"; g.hud.screen = "play"; g.has_torch = true
		for d in Plan.DOORS: if d != "E": g.world.snap_door(d, true)
		g.pos = Vector3(v[1] * Plan.C, 0, v[2] * Plan.C); g.yaw = v[3]
		if v[0] == "κουδούνι": g.world.ring(4, 30.0); for i in 30: g.step(.05)
		if v[0].begins_with("τέρας"): g.sub.place(Plan.pos(Vector2i(9, 8)), "stand", 0.0)
		for i in 6: g.step(.05)
		for i in 3: await process_frame
		var n := 12; var a := Time.get_ticks_usec(); for i in n: g.step(.016); await process_frame
		var ms := (Time.get_ticks_usec() - a) / 1000.0 / n; a = Time.get_ticks_usec(); for i in 20: g.step(.016)
		print("%-14s κλήσεις %4d  τρίγωνα %7d  αντικείμενα %4d  λογική %.2f ms  καρέ χωρίς κάρτα %.0f ms" % [v[0], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), (Time.get_ticks_usec() - a) / 20000.0, ms])
	if "full" in OS.get_cmdline_user_args():
		var L := []; var sum := 0.0
		for d in DirAccess.get_directories_at("res://"):
			for f in DirAccess.get_files_at("res://" + d):
				var p := "res://%s/%s" % [d, f.trim_suffix(".import")]
				if f.ends_with(".import") and ResourceLoader.has_cached(p) and load(p) is Texture2D: var im: Image = load(p).get_image(); if im: L.append([im.get_data_size(), im.get_width(), im.get_height(), im.get_format(), p]); sum += im.get_data_size()
		print("υφές στη μνήμη: %d, %s MB" % [L.size(), mb(sum)]); L.sort_custom(func(a, b): return a[0] > b[0]); for q in L.slice(0, 34): print("%6.2f MB %4dx%-4d μορφή %d %s" % [q[0] / 1048576.0, q[1], q[2], q[3], q[4]])
	quit()
