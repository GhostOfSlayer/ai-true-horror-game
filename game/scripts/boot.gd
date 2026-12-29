extends Node
## Πρώτη σκηνή. Στον υπολογιστή φορτώνει την ενημέρωση που έχει κατέβει, πριν ανοίξει οτιδήποτε άλλο από το παιχνίδι.
## Δεν πρέπει να αναφέρεται σε καμία κλάση του παιχνιδιού: θα φορτωνόταν η παλιά.
const DIR := "user://update/"

func _ready() -> void:
	if OS.has_feature("pc") and not OS.has_feature("editor"): _load_update()
	get_tree().change_scene_to_file.call_deferred("res://main.tscn")

func _load_update() -> void:
	# το «trying» έμεινε από την προηγούμενη φορά: η ενημέρωση δεν άνοιξε, πίσω στην έκδοση του exe
	if FileAccess.file_exists(DIR + "trying"):
		DirAccess.remove_absolute(DIR + "current.json"); DirAccess.remove_absolute(DIR + "trying"); return
	if not FileAccess.file_exists(DIR + "current.json"): return
	var o: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "current.json"))
	if not o is Dictionary or int(o.get("build", 0)) <= int(FileAccess.get_file_as_string("res://build.txt")): return
	var pack := DIR + str(o.get("file", "")).get_file()
	if not FileAccess.file_exists(pack) or FileAccess.get_size(pack) != int(o.get("size", -1)): return
	var f := FileAccess.open(DIR + "trying", FileAccess.WRITE)
	if f: f.close()
	if not ProjectSettings.load_resource_pack(pack):
		DirAccess.remove_absolute(DIR + "trying"); DirAccess.remove_absolute(DIR + "current.json")
