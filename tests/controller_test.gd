extends SceneTree
## Controller: Eingabe-Aktionen, Wechsel Maus ↔ Controller (Fokus nur im Controller-Modus), Knöpfe und Kamera.
## godot --headless --path . -s tests/controller_test.gd

const Profile = preload("res://scripts/ui/profile.gd")
const ACTIONS := ["pad_pause", "pad_world", "pad_tab_prev", "pad_tab_next", "pad_speed", "pad_advisor", "pad_back", "pad_select",
	"cam_pan_left", "cam_pan_right", "cam_pan_up", "cam_pan_down", "cam_rotate_left", "cam_rotate_right", "cam_zoom_in", "cam_zoom_out"]

var failed := 0
var main: Control
var pad
var dispatched := false   # stellt Input.parse_input_event die Ereignisse auch den Knoten zu? (headless meist nicht)


func check(cond: bool, msg: String) -> void:
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		failed += 1


func _init() -> void:
	Profile.path = "user://test_profile.json"   # echtes Spielerprofil nicht anfassen
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	pad = main.gamepad
	check(pad != null, "Controller-Knoten ist angelegt")
	if pad == null:
		quit(1)
		return
	for a in ACTIONS:
		check(InputMap.has_action(a) and _has_joy_event(a), "Aktion %s hat eine Controller-Eingabe" % a)
	main.lab.flags["tut"] = -1   # Tutorial aus: „Weiter“ bekäme sonst den Fokus
	main._set_speed(0)
	main._open_tab(1)            # Team: Bewerbungen mit Knöpfen
	await process_frame
	await process_frame
	var before := _drawer_buttons()
	check(not before.is_empty(), "Seitenleiste hat Knöpfe (%d)" % before.size())
	var none_before := true
	for b in before:
		if b.focus_mode != Control.FOCUS_NONE:
			none_before = false
	check(none_before, "Maus-Modus: Knöpfe sind nicht fokussierbar")
	check(not pad.pad_mode, "Start im Maus-Modus")
	check(root.gui_get_focus_owner() == null, "Maus-Modus: kein Fokus")

	# Controller-Taste ohne eigene Funktion (linken Stick drücken) → Controller-Modus
	var seen0: int = pad.events_seen
	var wake := _joy_button_event(JOY_BUTTON_LEFT_STICK, true)
	Input.parse_input_event(wake)
	await process_frame
	await process_frame
	dispatched = int(pad.events_seen) > seen0
	if not dispatched:
		root.push_input(wake)
	_send(_joy_button_event(JOY_BUTTON_LEFT_STICK, false))
	await process_frame
	await process_frame
	check(pad.pad_mode, "Controller-Taste schaltet in den Controller-Modus")
	var all_focus := true
	for b in before:
		if is_instance_valid(b) and b.focus_mode != Control.FOCUS_ALL:
			all_focus = false
	check(all_focus, "Controller-Modus: Knöpfe der Seitenleiste sind fokussierbar")
	var fo := root.gui_get_focus_owner()
	check(fo != null and main.drawer.is_ancestor_of(fo), "Fokus liegt auf einem Knopf der Seitenleiste")

	# RB/LB blättern (Reihenfolge der Werkzeugleiste: Team → Compute)
	_press(JOY_BUTTON_RIGHT_SHOULDER)
	await process_frame
	await process_frame
	check(main.drawer.visible and main.tabs.current_tab == 2, "RB blättert zur nächsten Seite")
	fo = root.gui_get_focus_owner()
	check(fo != null and main.tabs.get_current_tab_control().is_ancestor_of(fo), "Fokus wandert auf die neue Seite")
	_press(JOY_BUTTON_LEFT_SHOULDER)
	await process_frame
	await process_frame
	check(main.drawer.visible and main.tabs.current_tab == 1, "LB blättert zurück")

	# Start = Pause umschalten, Y = Tempo
	var sp0: int = main.speed
	_press(JOY_BUTTON_START)
	await process_frame
	check(int(main.speed) != sp0, "Start schaltet die Pause um")
	_press(JOY_BUTTON_START)
	await process_frame
	check(int(main.speed) == sp0, "Start ein zweites Mal: wieder wie vorher")
	_press(JOY_BUTTON_Y)
	await process_frame
	check(int(main.speed) == 1, "Y wechselt das Tempo (aus der Pause: 1×)")
	main._set_speed(0)
	main.lab.event_queue.clear()   # falls in den paar gelaufenen Tagen ein Ereignis kam: Fenster würde den Fokus bekommen
	await process_frame

	# B schließt die Seitenleiste → 3D-Ansicht ohne Fokus, Fadenkreuz sichtbar
	_press(JOY_BUTTON_B)
	await process_frame
	await process_frame
	check(not main.drawer.visible, "B schließt die Seitenleiste")
	check(root.gui_get_focus_owner() == null, "ohne Seitenleiste hat kein Knopf den Fokus")
	check(pad.reticle.visible, "Fadenkreuz im Controller-Modus sichtbar")

	# A ohne Fokus: Klick auf den Boden unter dem Fadenkreuz
	var hits := []
	main.office_view.clicked_ground.connect(func(p): hits.append(p))
	_press(JOY_BUTTON_A)
	await process_frame
	await process_frame
	check(hits.size() == 1 and absf(hits[0].y) < 0.01, "A klickt auf den Boden unter dem Fadenkreuz")

	# Linker Stick verschiebt die Kamera analog (Aktion direkt setzen: unabhängig von der Eingabe-Pufferung)
	var p0: Vector3 = main.office_view.pan_t
	Input.action_press("cam_pan_right", 0.9)
	var moved := false
	for i in range(240):
		await process_frame
		if main.office_view.pan_t.distance_to(p0) > 0.05:
			moved = true
			break
	Input.action_release("cam_pan_right")
	check(moved, "Linker Stick verschiebt die Kamera")

	# Seite öffnen: Fokus springt auf den ersten Knopf
	main._open_tab(1)
	await process_frame
	await process_frame
	fo = root.gui_get_focus_owner()
	check(fo != null and main.drawer.is_ancestor_of(fo), "Seite öffnen: Fokus auf dem ersten Knopf")

	# Maus bewegen → zurück in den Maus-Modus, alles wie vorher
	var center := root.get_visible_rect().size / 2.0
	_motion(center, Vector2(30, 0))
	await process_frame
	await process_frame
	check(not pad.pad_mode, "Mausbewegung beendet den Controller-Modus")
	var restored := true
	for n in main.drawer.find_children("*", "", true, false):
		if n.has_meta("pad_fm"):
			restored = false
		if n is Button and not (n is OptionButton) and (n as Button).focus_mode != Control.FOCUS_NONE:
			restored = false
	check(restored, "Maus-Modus: Knöpfe der Seitenleiste wieder ohne Fokus-Modus")
	check(root.gui_get_focus_owner() == null, "Maus-Modus: Fokus abgegeben")
	check(not pad.reticle.visible, "Maus-Modus: Fadenkreuz versteckt")

	print("Controller-Test: %d fehlgeschlagen" % failed)
	quit(1 if failed > 0 else 0)


func _has_joy_event(act: String) -> bool:
	for e in InputMap.action_get_events(act):
		if e is InputEventJoypadButton or e is InputEventJoypadMotion:
			return true
	return false


## Sichtbare Knöpfe der Seitenleiste (Listen ausgenommen: die sind von Haus aus fokussierbar)
func _drawer_buttons() -> Array:
	var out := []
	for n in main.drawer.find_children("*", "Button", true, false):
		if not (n is OptionButton) and n.is_visible_in_tree():
			out.append(n)
	return out


func _joy_button_event(btn: JoyButton, pressed: bool) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = btn
	e.pressed = pressed
	return e


## Ereignis wie vom Controller: Input-Zustand + Zustellung an die Knoten (headless ggf. per push_input)
func _send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	if not dispatched:
		root.push_input(e)


func _press(btn: JoyButton) -> void:
	_send(_joy_button_event(btn, true))
	_send(_joy_button_event(btn, false))


func _motion(pos: Vector2, rel: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.relative = rel
	root.push_input(e)
