extends RefCounted
## Gemeinsame Einstellungsdatei (Audio, Grafik, Sprache "lang", zuletzt gewählte Schwierigkeit/Gründer: last_difficulty, last_founder).
## Jeder Teil schreibt nur seine Schlüssel.

const PATH := "user://settings.json"


static func load_all() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return d if typeof(d) == TYPE_DICTIONARY else {}


## Sprache der UI (Schlüssel "lang"): "de" | "en"; ohne Eintrag Deutsch bei deutschem System, sonst Englisch
static func lang() -> String:
	var v := str(load_all().get("lang", ""))
	if v == "de" or v == "en":
		return v
	return "de" if OS.get_locale_language() == "de" else "en"


static func save_keys(values: Dictionary) -> void:
	var d := load_all()
	d.merge(values, true)
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d, "\t"))
