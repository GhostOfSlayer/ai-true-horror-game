extends SceneTree
## Βγάζει κάθε φράση που μπορεί να ειπωθεί, και στις δύο γλώσσες: godot --headless --path . -s tools/lines.gd -- /tmp/lines.json
## Νέα φράση του τέρατος που δεν είναι στο Data.L μπαίνει στο IT. Το bots.gd δείχνει όποια λείπει (NOVOICE).
const IT := ["Νίκη.", "Έλα.", "Νίκη. Έλα σε μένα.", "Εδώ κέντρο. Σας ακούω.", "Με έστειλε η Χρύσα.", "Πεινάω.", "Η Χρύσα πίνει τον καφέ της σκέτο.", "Όχι από το τηλέφωνο.",
	"Πείτε μου κάτι που δεν έχει ακουστεί.", "Τι έχετε γύρω σας;", "Τι βλέπεις στην κάμερα;", "Πώς σε λένε;", "Ποιον ξέρεις εδώ κάτω;", "Τι σου έδωσε το πρωί η γιατρός;", "Πώς είσαι;",
	"Η Χρύσα με οδηγεί από την αρχή.", "Ίσως να μην ήταν η Χρύσα.", "Πώς ξέρω ότι είσαι άνθρωπος;", "Έρχομαι.", "Ξέρω πώς πίνεις τον καφέ σου.", "Ξέρω τι έδωσε η γιατρός στη Βέργου.",
	"Ο Μάνος μετράει τα βήματά του.", "Τι δεν έχεις πει σε κανέναν;", "Τι μου είπες να θυμάμαι;", "Πώς πίνεις τον καφέ σου;", "Τι μου είπες όταν με είδες;", "Ποια είναι η λέξη μας;", "Λέω τη λέξη.", "Όχι στο τηλέφωνο."]
func _init() -> void:
	var out := {}; var said := []; for k in Data.ASK: for q in Data.ASK[k]: said.append(q[0])
	for lang in ["el", "en"]:
		L10n.lang = lang; var seen := {}
		for id in Data.L:
			for p in 3: for w in 3: seen[Data.L[id][0] + "|" + Data.fill(Data.L[id][1], {"p": p, "w": w})] = true
		for s in IT + Data.P + Data.ECHO.values() + Data.SIGNS.values() + said + [Data.ORANGE, "Το πορτοκάλι της γιατρού.", "Σου άρεσε το πορτοκάλι της γιατρού;", "Φοβάμαι.", Data.L.s3t[1]]: seen["it|" + L10n.t(s)] = true
		for s in Data.WORDS: seen["it|" + L10n.t(s + ".")] = true; seen["it|" + L10n.t(s) + "."] = true
		out[lang] = seen.keys()
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(out))
	quit()
