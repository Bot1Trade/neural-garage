extends SceneTree
## UI-Test: Spielstände speichern/laden, Tempo, Bereiche öffnen, neues Spiel, Profil/Ruhmeshalle.
## godot --headless --path . -s tests/ui_test.gd
## Echte Spielerdaten (Platz 3, Autosave, Profil) werden vorher gesichert und danach wiederhergestellt.

const Profile = preload("res://scripts/ui/profile.gd")
const D = preload("res://scripts/sim/data.gd")
const I18n = preload("res://scripts/i18n/i18n.gd")
const PLAYER_FILES := ["user://slot_3.json", "user://autosave.json", "user://profile.json"]
const TEST_PROFILE := "user://test_profile.json"

var failed := 0
var backup := {}

func check(cond: bool, msg: String) -> void:
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		failed += 1

func _init() -> void:
	_backup_files()
	Profile.path = TEST_PROFILE   # Erfolge/Ruhmeshalle des Tests nicht ins echte Profil schreiben
	_remove(TEST_PROFILE)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	check(main.new_game_dialog == null or not main.new_game_dialog.visible, "Kein Startdialog im Test")
	# Spiel laufen lassen, speichern, weiterlaufen, laden
	for i in range(40):
		main.lab.step_day()
		main.lab.event_queue.clear()
	var saved_day: int = main.lab.day
	var saved_money: float = main.lab.money
	main._save(false, 3)
	check(FileAccess.file_exists("user://slot_3.json"), "Platz 3 gespeichert")
	check(main._slot_info("user://slot_3.json").contains(main.lab.date_string()), "Platz-Info zeigt Datum")
	check(main._slot_info("user://slot_3.json").contains(main.lab.difficulty_name()), "Platz-Info zeigt Schwierigkeit")
	for i in range(30):
		main.lab.step_day()
		main.lab.event_queue.clear()
	main.last_slot = 1
	main._load_slot("user://slot_3.json")
	check(main.lab.day == saved_day and absf(main.lab.money - saved_money) < 0.5, "Laden stellt Stand wieder her")
	check(main.speed == 0, "Nach dem Laden pausiert")
	check(main.last_slot == 3, "F5 speichert danach in den geladenen Platz")
	main._save(true)
	check(FileAccess.file_exists("user://autosave.json"), "Autosave")
	# Tempo
	main._set_speed(3)
	check(main.speed == 3 and main.SPEEDS[3] < main.SPEEDS[1], "5× schneller als 1×")
	main._set_speed(0)
	# Alle Bereiche öffnen ohne Fehler
	for t in range(main.TOOLS.size()):
		main._open_tab(t)
		await process_frame
	check(main.drawer.visible, "Seitenleiste offen")
	# Weltansicht: ein Turm je Konkurrenz-Labor, Klick darauf öffnet die Firmen-Seite
	main.lab.event_queue.clear()
	main._toggle_world()
	await process_frame
	await process_frame
	check(main.office_view.rival_nodes.size() == D.RIVALS.size(), "Weltansicht: ein Turm je Konkurrenz-Labor")
	var r0: Dictionary = D.RIVALS[0]
	var rpos := Vector3(float(r0["pos"][0]), 0, float(r0["pos"][1]))
	check(main.office_view.rival_at(rpos) == String(r0["id"]), "rival_at findet den Turm")
	check(main.office_view.rival_at(Vector3(14, 0, 14)) == "", "rival_at: freie Fläche ist kein Turm")
	main.drawer.visible = false
	main._on_ground_click(rpos)
	check(main.drawer.visible and main.tabs.current_tab == 9, "Klick auf einen Konkurrenz-Turm öffnet Firmen")
	for f in ["rival:" + String(r0["id"]), "poach", "scandal", "regulation", "achievement"]:
		main.office_view._play_fx(f)
	await process_frame
	check(String(main.top["agi"].text) != "", "AGI-Rennen in der oberen Leiste")
	main._toggle_world()
	await process_frame
	# Verhandlung: nach Abschluss Ergebnis zeigen, "Schließen" schließt
	main.lab.money = 50000000.0
	main.lab._init_companies()
	main._open_negotiation("nova")
	await process_frame
	check(main.nego_popup != null and main.nego_popup.visible, "Verhandlungsfenster offen")
	var reserve: float = float(main.lab.negotiation("nova").get("reserve", 0.0))
	if reserve <= 0.0:
		check(false, "Verhandlung mit Nova hat einen Mindestpreis")
		await _finish(main)
		return
	var r: Dictionary = main.lab.make_offer("nova", reserve * 1.01, 0.0)
	main._open_negotiation("nova", r)
	await process_frame
	var texts := []
	for n in main.nego_popup.find_children("*", "Label", true, false):
		texts.append((n as Label).text)
	check(" ".join(texts).contains("gehört jetzt dir"), "Ergebnis wird angezeigt")
	var close_btn: Button = null
	for n in main.nego_popup.find_children("*", "Button", true, false):
		if (n as Button).text == "Schließen":
			close_btn = n
	check(close_btn != null, "Knopf Schließen vorhanden")
	if close_btn:
		close_btn.pressed.emit()
	await process_frame
	check(not main.nego_popup.visible, "Fenster geht nach Abschluss zu")
	# Abbruch durch Gegenseite
	main.lab.start_negotiation("kestrel")
	var res: float = float(main.lab.negotiation("kestrel").get("reserve", 0.0))
	if res <= 0.0:
		check(false, "Verhandlung mit Kestrel hat einen Mindestpreis")
		await _finish(main)
		return
	main._open_negotiation("kestrel")
	for i in range(3):
		r = main.lab.make_offer("kestrel", res * 0.85, 0.0)
	main._open_negotiation("kestrel", r)
	await process_frame
	check(main.nego_popup.visible and r["result"] == "walkaway", "Abbruch wird angezeigt")
	main.nego_popup.hide()
	# Profil: Erfolge und Ruhmeshalle (Testdatei, vorher leeren – die Simulation kann schon Erfolge gemeldet haben)
	await process_frame
	_remove(TEST_PROFILE)
	check(Profile.unlock("first_release", "normal"), "Erfolg wird neu freigeschaltet")
	check(not Profile.unlock("first_release", "hard"), "Erfolg nur einmal neu")
	check(Profile.is_unlocked("first_release") and Profile.unlocked_count() == 1, "Erfolg im Profil gespeichert")
	for i in range(12):
		Profile.add_hall({"score": i * 100, "ending": "time", "title": "Test", "date": "", "year": 2030, "difficulty": "normal", "founder": "balanced"})
	var hall: Array = Profile.hall()
	check(hall.size() == 10 and int(hall[0]["score"]) == 1100 and int(hall[9]["score"]) == 200, "Ruhmeshalle: Top 10, sortiert")
	_remove(TEST_PROFILE)
	# Spielende: Dialog zeigt Punkte, Eintrag in der Ruhmeshalle genau einmal
	main.lab.ending = {"id": "bankrupt", "title": "Pleite", "text": "Test-Ende", "score": 4321, "date": main.lab.date_string(),
		"difficulty": main.lab.difficulty, "founder": main.lab.founder, "year": main.lab.year(), "endless": false}
	await process_frame
	await process_frame
	check(main.modal.visible and main.modal_text.text.contains("4321"), "End-Dialog zeigt die Punkte")
	hall = Profile.hall()
	check(hall.size() == 1 and int(hall[0]["score"]) == 4321, "Spielende landet einmal in der Ruhmeshalle")
	check(int(Profile.stats()["games"]) == 1, "Spiel wird gezählt")
	main._open_tab(6)
	await process_frame
	# Neues Spiel mit Schwierigkeit und Gründerprofil
	main._new_game("hard", "engineer")
	await process_frame
	check(main.lab.difficulty == "hard" and main.lab.founder == "engineer", "Neues Spiel übernimmt Schwierigkeit und Gründer")
	check(not main.modal.visible and main.lab.ending.is_empty(), "Neues Spiel schließt den End-Dialog")
	main._open_new_game_dialog()
	await process_frame
	check(main._dialog_open(), "Dialog „Neues Spiel“ öffnet")
	main._on_dialog_cancel()
	check(not main._dialog_open(), "Abbrechen schließt den Dialog")
	# Sprache: Tests laufen auf Deutsch; Englisch an und wieder aus (danach kein englischer Fallback)
	check(I18n.current() == "de", "Tests laufen auf Deutsch")
	I18n.apply("en")
	check(String(TranslationServer.translate("Neues Spiel")) == "New Game", "Englisch: UI-Text wird übersetzt")
	I18n.apply("de")
	check(String(TranslationServer.translate("Neues Spiel")) == "Neues Spiel", "Zurück auf Deutsch: Text wieder deutsch")
	# Sprachwechsel behält das laufende Spiel (pending_state → _restore_pending, wie nach dem Neuladen der Szene)
	main.lab.event_queue.clear()
	main.lab.step_day()
	main.lab.event_queue.clear()
	var lang_day: int = main.lab.day
	var lang_money: float = main.lab.money
	main._set_speed(2)
	I18n.pending_state = main._language_state()
	main._new_game()
	var restored: bool = main._restore_pending()
	check(restored and main.lab.day == lang_day and absf(main.lab.money - lang_money) < 0.5 and main.lab.difficulty == "hard", "Sprachwechsel: Spielstand bleibt erhalten")
	check(main.speed == 2 and I18n.pending_state.is_empty(), "Sprachwechsel: Tempo bleibt, pending_state geleert")
	main._set_speed(0)
	await _finish(main)


## Aufräumen: Fenster schließen, Spielerdateien wiederherstellen, Ergebnis melden
func _finish(main: Control) -> void:
	main.queue_free()
	await process_frame
	await process_frame
	_remove(TEST_PROFILE)
	_restore_files()
	print("UI-Test: %d fehlgeschlagen" % failed)
	quit(1 if failed > 0 else 0)


func _backup_files() -> void:
	for p in PLAYER_FILES:
		if FileAccess.file_exists(p):
			backup[p] = FileAccess.get_file_as_string(p)
		else:
			backup[p] = null


func _restore_files() -> void:
	for p in backup:
		var content = backup[p]
		if content == null:
			_remove(p)
		else:
			var f := FileAccess.open(p, FileAccess.WRITE)
			if f != null:
				f.store_string(content)
				f.close()


func _remove(p: String) -> void:
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
