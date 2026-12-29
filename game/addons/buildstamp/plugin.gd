@tool
extends EditorPlugin
## Κάθε export παίρνει το res://build.txt. Στο Web γράφεται δίπλα και το version.json, που διαβάζει το κουμπί ενημέρωσης.
class Stamp extends EditorExportPlugin:
	var build := 0
	var web_dir := ""
	func _get_name() -> String: return "buildstamp"
	func _export_begin(features: PackedStringArray, _debug: bool, path: String, _flags: int) -> void:
		build = int(Time.get_unix_time_from_system())
		web_dir = "" if not features.has("web") else (path if path.is_absolute_path() else ProjectSettings.globalize_path("res://").path_join(path)).get_base_dir()
		add_file("res://build.txt", str(build).to_utf8_buffer(), false)
	func _export_end() -> void:
		if web_dir == "": return
		var pck := web_dir.path_join("index.pck")
		var f := FileAccess.open(web_dir.path_join("version.json"), FileAccess.WRITE)
		var v := Engine.get_version_info()
		f.store_string(JSON.stringify({"build": build, "size": FileAccess.get_size(pck), "sha256": FileAccess.get_sha256(pck), "engine": "%d.%d" % [v.major, v.minor]}) + "\n")

var stamp: Stamp
func _enter_tree() -> void: stamp = Stamp.new(); add_export_plugin(stamp)
func _exit_tree() -> void: remove_export_plugin(stamp)
