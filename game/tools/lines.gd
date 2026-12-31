extends SceneTree
## Κάθε φράση που μπορεί να ειπωθεί, και στις δύο γλώσσες: godot --headless --path . -s tools/lines.gd -- /tmp/lines.json
## Βγάζει [{f: όνομα αρχείου, id, role, el, en, copy: 0 άνθρωπος, 1 αντίγραφο, 2 και τα δύο}].
## Νέα φράση του τέρατος που δεν είναι στο Data.L μπαίνει στο τέλος του IT (τα ονόματα it_01… δεν αλλάζουν σειρά). Το bots.gd δείχνει όποια λείπει (NOVOICE).
const IT := ["Θα έρθω και για σένα.", "Εσένα ποιος θα σε βγάλει;", "Πόσοι είναι κάτω;", "Εδώ κέντρο. Σας ακούω.", "Νίκη.", "Έλα.", "Νίκη. Έλα σε μένα.", "Με έστειλε η Χρύσα.", "Πεινάω.", "Η Χρύσα πίνει τον καφέ της σκέτο.", "Όχι από το τηλέφωνο.",
	"Πείτε μου κάτι που δεν έχει ακουστεί.", "Τι έχετε γύρω σας;", "Τι βλέπεις στην κάμερα;", "Πώς σε λένε;", "Ποιον ξέρεις εδώ κάτω;", "Τι σου έδωσε το πρωί η γιατρός;", "Πώς είσαι;",
	"Η Χρύσα με οδηγεί από την αρχή.", "Ίσως να μην ήταν η Χρύσα.", "Πώς ξέρω ότι είσαι άνθρωπος;", "Έρχομαι.", "Ξέρω πώς πίνεις τον καφέ σου.", "Ξέρω τι έδωσε η γιατρός στη Βέργου.",
	"Ο Μάνος μετράει τα βήματά του.", "Τι δεν έχεις πει σε κανέναν;", "Τι μου είπες να θυμάμαι;", "Πώς πίνεις τον καφέ σου;", "Τι μου είπες όταν με είδες;", "Ποια είναι η λέξη μας;", "Λέω τη λέξη.", "Όχι στο τηλέφωνο.",
	"Το πορτοκάλι της γιατρού.", "Σου άρεσε το πορτοκάλι της γιατρού;", "Φοβάμαι.", "Ένα πορτοκάλι.", "Σκέτο. Σκέτο.", "Ένα μήλο.", "Δώδεκα. Δεκατρία."]
var out: Array = []
func put(f: String, id: String, role: String, g: Dictionary, src: String, copy: int) -> void:
	var e := {"f": f, "id": id, "role": role, "copy": copy}
	for lang in ["el", "en"]: L10n.lang = lang; e[lang] = Data.fill(src, g)
	for o in out: if o.role == role and o.el == e.el and o.en == e.en: o.copy = maxi(o.copy, copy) if o.copy == copy else 2; return
	out.append(e)
func _init() -> void:
	for id: String in Data.L:
		var L: Array = Data.L[id]; if L[0] == "it": continue
		var c := 1 if id in Data.FAKE else 2 if id in Data.EITHER else 0; var n: int = 3 if "{" in L[1] else 1
		for i in n: put(id if n == 1 else "%s_%d" % [id, i + 1], id, L[0], {"p": i, "w": i}, L[1], c)
	var said: Array = IT.duplicate(); for k in Data.ASK: for q in Data.ASK[k]: if not q[0] in said: said.append(q[0])
	for s in Data.WORDS: said.append(s + ".")
	for i in said.size(): put("it_%02d" % (i + 1), "it", "it", {}, said[i], 1)
	put("it_s3t", "it", "it_sarri", {}, Data.L.s3t[1], 1); put("it_a5", "it", "it_line", {}, "Ένα μήλο.", 1); put("it_r15t", "it", "it_maria", {}, "Φοβάμαι.", 1)
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(out, "", false)); quit()
