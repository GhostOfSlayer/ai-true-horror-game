class_name App
extends Node
## Ό,τι δεν είναι παιχνίδι: ρυθμίσεις, αντίγραφο προόδου, ενημέρωση, σχόλια, μέτρηση.
const VERSION := "4.0.1"
const CODE := 21
const REPO := "https://github.com/GhostOfSlayer/ai-true-horror-game"
const PLAY := "https://ghostofslayer.github.io/ai-true-horror-game/play/"
const UPDATE_URL := "https://raw.githubusercontent.com/GhostOfSlayer/ai-true-horror-game/main/version.json"
## Google Form με δύο ερωτήσεις «Παράγραφος». Όσο είναι άδεια, η αναφορά αντιγράφεται στο πρόχειρο.
const FORM_URL := ""           # https://docs.google.com/forms/d/e/<ID>/formResponse
const FORM_COMMENT := ""       # entry.NNN της ερώτησης «Σχόλια»
const FORM_DETAILS := ""       # entry.NNN της ερώτησης «Στοιχεία»
## Κωδικός site στο GoatCounter. Άδειος: καμία μέτρηση.
const STATS := ""
const BACKUP := "SYN1."
## Δοκιμαστικό build που τελειώνει μετά το 5ο κεφάλαιο (tools/build_test.sh). Στα bots: όρισμα part5.
## Δοκιμαστικό build με όλα τα κεφάλαια ανοιχτά στο μενού «Κεφάλαια».
static func all_open() -> bool: return OS.has_feature("chapters") or "chapters" in OS.get_cmdline_user_args()
static func part() -> int: return 5 if OS.has_feature("part5") or "part5" in OS.get_cmdline_user_args() else 0

var m: Node
var update_msg := ""
var update_ready := false
var update_done := false      # κατέβηκε, μένει η επανεκκίνηση
var busy := false
var latest: Dictionary = {}
const DIR := "user://update/"
var moves: Array = []
var errors: Catch

class Catch extends Logger:
	var list: Array = []
	var lock := Mutex.new()
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor: bool, _type: int, _trace: Array) -> void:
		lock.lock()
		list.append("%s @ %s:%d %s" % [(rationale if rationale != "" else code).left(160), file.get_file(), line, function])
		if list.size() > 10: list.pop_front()
		lock.unlock()

func _ready() -> void: errors = Catch.new(); OS.add_logger(errors)
func _exit_tree() -> void: OS.remove_logger(errors)

func note(s: String) -> void:
	moves.append("%s %s" % [Time.get_time_string_from_system(), s])
	if moves.size() > 10: moves.pop_front()

func details() -> String:
	var w := DisplayServer.window_get_size()
	return "\n".join(PackedStringArray([
		"Version: %s (%d)" % [VERSION, CODE],
		"Device: %s %s · %s" % [OS.get_name(), OS.get_version(), OS.get_model_name()],
		"Window: %dx%d | Language: %s" % [w.x, w.y, L10n.lang],
		"Chapter: %s | Caught: %s" % [str(m.g.get("ck", "-")), str(m.g.get("deaths", 0))],
		"Errors: " + ("none" if errors.list.is_empty() else "\n" + "\n".join(PackedStringArray(errors.list))),
		"Last moves: " + ("none" if moves.is_empty() else "\n" + "\n".join(PackedStringArray(moves)))]))

func _http(done: Callable) -> HTTPRequest:
	var h := HTTPRequest.new(); h.timeout = 10; add_child(h)
	h.request_completed.connect(func(result: int, code: int, _hd: PackedStringArray, body: PackedByteArray): done.call(result == HTTPRequest.RESULT_SUCCESS, code, body); h.queue_free())
	return h

## Στον browser (Safari) το πρόχειρο δεν δουλεύει από το παιχνίδι, οπότε ανοίγει παράθυρο του browser με το κείμενο.
func copy_out(text: String, ok: String) -> String:
	if not OS.has_feature("web"): DisplayServer.clipboard_set(text); return ok
	JavaScriptBridge.eval("window.prompt(%s, %s)" % [JSON.stringify(L10n.t("Κράτα πατημένο, «Επιλογή όλων» και «Αντιγραφή».")), JSON.stringify(text)])
	return ""

func paste_in() -> String:
	if not OS.has_feature("web"): return DisplayServer.clipboard_get()
	var r: Variant = JavaScriptBridge.eval("window.prompt(%s) || ''" % JSON.stringify(L10n.t("Κάνε επικόλληση τον κωδικό εδώ.")))
	return r if r is String else ""

## Στέλνει μόνο όταν το πατήσει ο παίκτης. done(μήνυμα)
func send_feedback(comment: String, done: Callable) -> void:
	var text := comment.strip_edges().left(1000)
	if FORM_URL == "":
		done.call(copy_out(text + "\n\n" + details(), "Αντιγράφηκε. Κάνε επικόλληση όπου θέλεις να το στείλεις.")); return
	var body := "%s=%s&%s=%s" % [FORM_COMMENT, text.uri_encode(), FORM_DETAILS, details().uri_encode()]
	var h := _http(func(ok: bool, code: int, _b: PackedByteArray):
		if ok and code < 400: count("feedback"); done.call("Στάλθηκε. Ευχαριστώ!")
		else: done.call("Δεν στάλθηκε. Έχεις internet;"))
	if h.request(FORM_URL, ["Content-Type: application/x-www-form-urlencoded"], HTTPClient.METHOD_POST, body) != OK: h.queue_free(); done.call("Δεν στάλθηκε. Έχεις internet;")

## Πότε χτίστηκε αυτό που τρέχει τώρα (το γράφει το addons/buildstamp).
static func build() -> int: return int(FileAccess.get_file_as_string("res://build.txt"))

## Η σελίδα του παιχνιδιού. Στον browser, ο φάκελος από τον οποίο άνοιξε.
func page() -> String:
	if OS.has_feature("web"): return str(JavaScriptBridge.eval("new URL('.', location.href).href"))
	return PLAY

func _engine_fits() -> bool:
	var v := Engine.get_version_info()
	return OS.has_feature("web") or str(latest.get("engine", "")) == "%d.%d" % [v.major, v.minor]

## Υπολογιστής και online: σύγκριση με το version.json δίπλα στο παιχνίδι.
func _check_page() -> void:
	update_msg = "Ψάχνω…"; update_ready = false; busy = true
	var h := _http(func(ok: bool, code: int, body: PackedByteArray):
		busy = false
		var o: Variant = JSON.parse_string(body.get_string_from_utf8()) if ok and code == 200 else null
		if not o is Dictionary or not o.has("build"): update_msg = "Δεν μπόρεσα να ελέγξω."
		elif int(o.build) > build():
			latest = o; update_ready = true
			update_msg = "Υπάρχει νέα έκδοση." if _engine_fits() else "Η νέα έκδοση θέλει νέο exe."
		else: update_msg = "Έχεις την τελευταία έκδοση.")
	if h.request(page() + "version.json?t=%d" % Time.get_unix_time_from_system()) != OK: h.queue_free(); busy = false; update_msg = "Δεν μπόρεσα να ελέγξω."

const FAILED := "Η ενημέρωση απέτυχε. Έμεινε η προηγούμενη έκδοση."

## Κατεβάζει σε προσωρινό αρχείο. Η τρέχουσα έκδοση αλλάζει μόνο αφού ελεγχθεί ολόκληρο. Η πρόοδος δεν αγγίζεται.
func _download_pack() -> void:
	DirAccess.make_dir_recursive_absolute(DIR); busy = true; update_msg = "Κατεβαίνει…"
	var tmp := DIR + "download.tmp"
	var want := latest.duplicate()
	var h := _http(func(ok: bool, code: int, _b: PackedByteArray):
		busy = false
		if not ok or code != 200 or FileAccess.get_size(tmp) != int(want.size) or FileAccess.get_sha256(tmp) != str(want.sha256):
			DirAccess.remove_absolute(tmp); update_msg = FAILED; return
		var name := "pack-%d.pck" % int(want.build)
		if DirAccess.rename_absolute(tmp, DIR + name) != OK: update_msg = FAILED; return
		m.write_safe(DIR + "current.json", JSON.stringify({"file": name, "build": int(want.build), "size": int(want.size)}))
		for old in DirAccess.get_files_at(DIR):
			if old.ends_with(".pck") and old != name: DirAccess.remove_absolute(DIR + old)
		update_done = true; update_msg = "Κατέβηκε. Η πρόοδός σου μένει.")
	h.timeout = 300; h.download_file = tmp
	if h.request(page() + "index.pck?v=%d" % int(want.build)) != OK: h.queue_free(); busy = false; update_msg = FAILED

## Online: κατεβάζει πρώτα όλα τα νέα αρχεία, μετά τα βάζει στην cache του browser και ξαναφορτώνει.
func _update_web() -> void:
	busy = true; update_msg = "Κατεβαίνει…"
	JavaScriptBridge.eval(WEB_UPDATE % JSON.stringify({"index.pck": str(latest.sha256), "mobile.pck": str(latest.get("mobile_sha256", ""))}))

func _process(_d: float) -> void:
	if busy and OS.has_feature("web") and str(JavaScriptBridge.eval("window.synUpd || ''")) == "fail":
		busy = false; update_msg = FAILED; JavaScriptBridge.eval("window.synUpd = ''")

const WEB_UPDATE := """(async () => { window.synUpd = 'busy'; try {
	const now = () => '?u=' + Date.now(), get = async f => { const r = await fetch(f + now(), {cache: 'reload'}); if (!r.ok) throw f; return r; };
	const sw = await (await get('index.service.worker.js')).text();
	const name = /CACHE_PREFIX = '([^']*)'/.exec(sw)[1] + /CACHE_VERSION = '([^']*)'/.exec(sw)[1];
	const files = ['CACHED_FILES', 'CACHEABLE_FILES'].flatMap(k => JSON.parse(new RegExp(k + ' = (\\\\[.*?\\\\])').exec(sw)[1]));
	const sha = %s, mine = !matchMedia('(pointer: fine)').matches && files.includes('mobile.pck') ? 'mobile.pck' : 'index.pck';
	const got = [];
	for (const f of files) {
		if (f.endsWith('.pck') && f !== mine) continue;
		const r = await get(f), body = await r.arrayBuffer();
		if (f === mine) { const h = new Uint8Array(await crypto.subtle.digest('SHA-256', body)); if (Array.from(h, b => b.toString(16).padStart(2, '0')).join('') !== sha[mine]) throw 'sha'; }
		got.push([f, new Response(body, {status: 200, headers: r.headers})]);
	}
	const cache = await caches.open(name);
	for (const [f, r] of got) { if (f === 'index.html') await cache.put('./', r.clone()); await cache.put(f, r); }
	const reg = await navigator.serviceWorker.getRegistration();
	if (!reg) { location.reload(); return; }
	await reg.update();
	const next = reg.installing;
	if (next) await new Promise((ok, no) => next.addEventListener('statechange', () => { if (next.state === 'installed') ok(); if (next.state === 'redundant') no('sw'); }));
	if (reg.waiting) reg.waiting.postMessage('update'); else location.reload();
} catch (e) { console.warn('update', e); window.synUpd = 'fail'; } })()"""

func _check_apk() -> void:
	update_msg = "Ψάχνω…"; update_ready = false
	var h := _http(func(ok: bool, code: int, body: PackedByteArray):
		var o: Variant = JSON.parse_string(body.get_string_from_utf8()) if ok and code == 200 else null
		if not o is Dictionary: update_msg = "Δεν μπόρεσα να ελέγξω."
		elif int(o.get("code", 0)) > CODE: update_ready = true; update_msg = "Υπάρχει νέα έκδοση."
		else: update_msg = "Έχεις την τελευταία έκδοση.")
	if h.request(UPDATE_URL) != OK: h.queue_free(); update_msg = "Δεν μπόρεσα να ελέγξω."

func check_update() -> void:
	if busy or update_done: return
	if OS.has_feature("android"): _check_apk()
	else: _check_page()

func download() -> void:
	if busy: return
	if update_done: OS.set_restart_on_exit(true); get_tree().quit()
	elif OS.has_feature("android"): OS.shell_open(REPO + "/raw/main/download/syndromitis.apk")
	elif OS.has_feature("web"): _update_web()
	elif _engine_fits(): _download_pack()
	else: OS.shell_open(REPO + "/raw/main/download/syndromitis-windows.zip")

## Ανώνυμη μέτρηση: μόνο το όνομα του γεγονότος. Ποτέ από τον υπολογιστή όπου φτιάχνεται.
func count(event: String) -> void:
	if STATS == "" or not m.opt.stats or not OS.has_feature("android"): return
	var h := _http(func(_ok: bool, _c: int, _b: PackedByteArray): pass)
	if h.request("https://%s.goatcounter.com/count?p=event-%s&t=%s&e=true" % [STATS, event, event], ["User-Agent: Mozilla/5.0 (Linux; Android) Syndromitis/" + VERSION]) != OK: h.queue_free()

func export_code() -> String:
	var save: Variant = JSON.parse_string(FileAccess.get_file_as_string(m.SAVE)) if FileAccess.file_exists(m.SAVE) else null
	return BACKUP + Marshalls.utf8_to_base64(JSON.stringify({"opt": m.opt, "save": save}))

## Επιστρέφει {} αν ο κωδικός δεν είναι σωστός.
func read_code(code: String) -> Dictionary:
	code = code.strip_edges()
	if not code.begins_with(BACKUP) or code.length() > 8000: return {}
	var raw := code.substr(BACKUP.length())
	var re := RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$")
	if raw.length() % 4 != 0 or re.search(raw) == null: return {}
	var o: Variant = JSON.parse_string(Marshalls.base64_to_utf8(raw))
	return o if o is Dictionary and o.get("opt") is Dictionary else {}
