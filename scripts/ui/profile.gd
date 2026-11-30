extends RefCounted
## Spielerprofil über alle Spiele hinweg (getrennt vom Spielstand): Erfolge, Ruhmeshalle, Statistik.
## Datei: {"achievements": {id: {"date", "difficulty"}}, "hall": [bis zu 10 Einträge], "stats": {"games", "wins"}}
## Tests leiten die Datei um: Profile.path = "user://test_profile.json"

const HALL_MAX := 10

static var path := "user://profile.json"


static func _empty() -> Dictionary:
	return {"achievements": {}, "hall": [], "stats": {"games": 0, "wins": 0}}


## Liest das Profil; fehlende oder kaputte Teile werden durch leere Werte ersetzt
static func load_data() -> Dictionary:
	var d := _empty()
	if not FileAccess.file_exists(path):
		return d
	var raw = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(raw) != TYPE_DICTIONARY:
		return d
	var ach = raw.get("achievements", {})
	if typeof(ach) == TYPE_DICTIONARY:
		var out: Dictionary = d["achievements"]
		for id in ach:
			var e = ach[id]
			if typeof(e) == TYPE_DICTIONARY:
				out[str(id)] = {"date": str(e.get("date", "")), "difficulty": str(e.get("difficulty", ""))}
			else:
				out[str(id)] = {"date": "", "difficulty": ""}
	var hall_raw = raw.get("hall", [])
	if typeof(hall_raw) == TYPE_ARRAY:
		var list: Array = d["hall"]
		for e in hall_raw:
			if typeof(e) == TYPE_DICTIONARY:
				list.append(_clean_entry(e))
		_sort_hall(list)
	var st = raw.get("stats", {})
	if typeof(st) == TYPE_DICTIONARY:
		d["stats"] = {"games": _to_int(st.get("games", 0)), "wins": _to_int(st.get("wins", 0))}
	return d


static func save_data(d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d, "\t"))
		f.close()


## Schaltet einen Erfolg frei. true = neu (vorher in keinem Spiel erreicht)
static func unlock(id: String, difficulty: String) -> bool:
	return not unlock_many([id], difficulty).is_empty()


## Mehrere Erfolge auf einmal (eine Dateioperation). Liefert die neu freigeschalteten IDs.
static func unlock_many(ids: Array, difficulty: String) -> Array:
	var d := load_data()
	var ach: Dictionary = d["achievements"]
	var fresh := []
	for id in ids:
		var key := str(id)
		if key == "" or ach.has(key):
			continue
		ach[key] = {"date": Time.get_date_string_from_system(), "difficulty": difficulty}
		fresh.append(key)
	if not fresh.is_empty():
		save_data(d)
	return fresh


static func is_unlocked(id: String) -> bool:
	var ach: Dictionary = load_data()["achievements"]
	return ach.has(id)


static func unlocked_count() -> int:
	var ach: Dictionary = load_data()["achievements"]
	return ach.size()


## Eintrag in die Ruhmeshalle (sortiert nach Punkten, höchstens 10)
static func add_hall(entry: Dictionary) -> void:
	var d := load_data()
	var list: Array = d["hall"]
	list.append(_clean_entry(entry))
	_sort_hall(list)
	while list.size() > HALL_MAX:
		list.pop_back()
	save_data(d)


static func hall() -> Array:
	return load_data()["hall"]


## Ein abgeschlossenes Spiel zählen (Statistik)
static func add_game(won: bool) -> void:
	var d := load_data()
	var st: Dictionary = d["stats"]
	st["games"] = _to_int(st.get("games", 0)) + 1
	if won:
		st["wins"] = _to_int(st.get("wins", 0)) + 1
	save_data(d)


static func stats() -> Dictionary:
	return load_data()["stats"]


static func _clean_entry(e: Dictionary) -> Dictionary:
	return {
		"score": _to_int(e.get("score", 0)),
		"ending": str(e.get("ending", "")),
		"title": str(e.get("title", "")),
		"date": str(e.get("date", "")),
		"year": _to_int(e.get("year", 0)),
		"difficulty": str(e.get("difficulty", "")),
		"founder": str(e.get("founder", "")),
	}


## Absteigend nach Punkten (Einfügesortierung, stabil; Listen sind klein)
static func _sort_hall(list: Array) -> void:
	for i in range(1, list.size()):
		var cur: Dictionary = list[i]
		var j := i - 1
		while j >= 0 and int(list[j]["score"]) < int(cur["score"]):
			list[j + 1] = list[j]
			j -= 1
		list[j + 1] = cur


static func _to_int(v) -> int:
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		return int(v)
	if typeof(v) == TYPE_STRING and String(v).is_valid_int():
		return String(v).to_int()
	return 0
