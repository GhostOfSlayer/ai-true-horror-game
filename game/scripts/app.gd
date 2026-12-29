class_name App
extends Node
## Ό,τι δεν είναι παιχνίδι: ρυθμίσεις, αντίγραφο προόδου, ενημέρωση, σχόλια, μέτρηση.
const VERSION := "2.10"
const CODE := 13
const REPO := "https://github.com/GhostOfSlayer/ai-true-horror-game"
const UPDATE_URL := "https://raw.githubusercontent.com/GhostOfSlayer/ai-true-horror-game/main/version.json"
## Google Form με δύο ερωτήσεις «Παράγραφος». Όσο είναι άδεια, η αναφορά αντιγράφεται στο πρόχειρο.
const FORM_URL := ""           # https://docs.google.com/forms/d/e/<ID>/formResponse
const FORM_COMMENT := ""       # entry.NNN της ερώτησης «Σχόλια»
const FORM_DETAILS := ""       # entry.NNN της ερώτησης «Στοιχεία»
## Κωδικός site στο GoatCounter. Άδειος: καμία μέτρηση.
const STATS := ""
const BACKUP := "SYN1."

var m: Node
var update_msg := ""
var update_ready := false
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

func check_update() -> void:
	update_msg = "Ψάχνω…"; update_ready = false
	var h := _http(func(ok: bool, code: int, body: PackedByteArray):
		var o: Variant = JSON.parse_string(body.get_string_from_utf8()) if ok and code == 200 else null
		if not o is Dictionary: update_msg = "Δεν μπόρεσα να ελέγξω."
		elif int(o.get("code", 0)) > CODE: update_ready = true; update_msg = "Υπάρχει νέα έκδοση."
		else: update_msg = "Έχεις την τελευταία έκδοση.")
	if h.request(UPDATE_URL) != OK: h.queue_free(); update_msg = "Δεν μπόρεσα να ελέγξω."

func download() -> void: OS.shell_open(REPO + "/raw/main/download/syndromitis" + ("-windows.zip" if OS.has_feature("windows") else ".apk"))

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
