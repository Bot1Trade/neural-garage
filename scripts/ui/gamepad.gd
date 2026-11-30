extends Node
## Controller-Steuerung (Gamepad). main.gd legt den Knoten in _ready an (gamepad.main = self vor add_child).
## - legt die Eingabe-Aktionen an (pad_*, cam_*), falls sie fehlen; Tastatur- und Maus-Belegungen bleiben unberührt
## - „Controller-Modus“: an bei jeder Controller-Taste / jedem Stick-Ausschlag, aus bei Maus oder Tastatur
## - nur im Controller-Modus sind Knöpfe, Häkchen, Listen und Regler fokussierbar (Seitenleiste, Ereignis-Fenster,
##   Popups, Dialog „Neues Spiel“, Tutorial); danach wird alles zurückgestellt → Maus-Nutzer merken nichts
## - Fokus springt beim Öffnen einer Seite/eines Fensters auf den ersten Knopf und wird nach dem Neuaufbau
##   einer Seite (passiert oft) über Text + Position wiedergefunden
## - A ohne Fokus = Klick auf den Boden unter dem Fadenkreuz (Bildmitte der 3D-Ansicht)

const GROUP := "pad_focus"            # Knoten, deren Fokus-Modus (oder follow_focus) wir verändert haben
const AXIS_DEADZONE := 0.25           # Totzone der Kamera-Aktionen (Sticks, Trigger)
const WAKE_AXIS := 0.5                # so weit muss ein Stick ausschlagen, um in den Controller-Modus zu wechseln
const MOUSE_WAKE_PX := 2.0            # Mausbewegung ab so vielen Pixeln beendet den Controller-Modus
const REGRAB_EVERY := 0.15            # Sekunden zwischen zwei Versuchen, einen verlorenen Fokus wiederzufinden

## Aktion → Controller-Taste
const PAD_BUTTONS := {
	"pad_pause": JOY_BUTTON_START,
	"pad_world": JOY_BUTTON_BACK,
	"pad_tab_prev": JOY_BUTTON_LEFT_SHOULDER,
	"pad_tab_next": JOY_BUTTON_RIGHT_SHOULDER,
	"pad_speed": JOY_BUTTON_Y,
	"pad_advisor": JOY_BUTTON_X,
	"pad_back": JOY_BUTTON_B,
	"pad_select": JOY_BUTTON_A,
}
## Aktion → [[Achse, Richtung], …]: linker Stick verschiebt, rechter Stick dreht (X) und zoomt (Y), Trigger zoomen
const PAD_AXES := {
	"cam_pan_left": [[JOY_AXIS_LEFT_X, -1.0]],
	"cam_pan_right": [[JOY_AXIS_LEFT_X, 1.0]],
	"cam_pan_up": [[JOY_AXIS_LEFT_Y, -1.0]],
	"cam_pan_down": [[JOY_AXIS_LEFT_Y, 1.0]],
	"cam_rotate_left": [[JOY_AXIS_RIGHT_X, -1.0]],
	"cam_rotate_right": [[JOY_AXIS_RIGHT_X, 1.0]],
	"cam_zoom_in": [[JOY_AXIS_TRIGGER_RIGHT, 1.0], [JOY_AXIS_RIGHT_Y, -1.0]],
	"cam_zoom_out": [[JOY_AXIS_TRIGGER_LEFT, 1.0], [JOY_AXIS_RIGHT_Y, 1.0]],
}
## Aktion → Befehl für main.pad_action. A („select“) läuft über _unhandled_input: ein fokussierter Knopf hat Vorrang.
const COMMANDS := {
	"pad_pause": "pause",
	"pad_world": "world",
	"pad_tab_prev": "tab_prev",
	"pad_tab_next": "tab_next",
	"pad_speed": "speed",
	"pad_advisor": "advisor",
	"pad_back": "back",
}

var main                       # Hauptbildschirm (main.gd), untypisiert wie lab
var pad_mode := false
var events_seen := 0           # Controller-Ereignisse, die hier angekommen sind (für tests/controller_test.gd)
var ctx_key := ""              # aktueller Bereich (Seite, Fenster, Popup) – Wechsel → Fokus auf den ersten Knopf
var mem_text := ""             # zuletzt fokussiertes Element: Text, wievieltes mit diesem Text, Position in der Liste
var mem_nth := 0
var mem_idx := 0
var last_focus_id := 0
var regrab_timer := 0.0
var reticle: Panel
var status_box: PanelContainer
var status_label: Label


func _ready() -> void:
	ensure_actions()
	get_tree().node_added.connect(_on_node_added)
	_build_status()
	_build_reticle()


# ================================================================ Eingabe-Aktionen

## Fehlende Aktionen anlegen und Controller-Eingaben ergänzen (vorhandene Belegungen bleiben, nichts doppelt)
static func ensure_actions() -> void:
	for act in PAD_BUTTONS:
		var a := str(act)
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.5)
		_add_joy_button(a, PAD_BUTTONS[act])
	for act in PAD_AXES:
		var a := str(act)
		if not InputMap.has_action(a):
			InputMap.add_action(a, AXIS_DEADZONE)
		for pair in PAD_AXES[act]:
			_add_joy_axis(a, pair[0], pair[1])
	# Menü-Navigation: Godots Standard-Aktionen um Controller-Knöpfe ergänzen, falls sie fehlen
	# (nur Knöpfe: Stick-Achsen würden bei jedem kleinen Ausschlag erneut weiterspringen)
	_add_joy_button("ui_accept", JOY_BUTTON_A)
	_add_joy_button("ui_cancel", JOY_BUTTON_B)
	_add_joy_button("ui_up", JOY_BUTTON_DPAD_UP)
	_add_joy_button("ui_down", JOY_BUTTON_DPAD_DOWN)
	_add_joy_button("ui_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy_button("ui_right", JOY_BUTTON_DPAD_RIGHT)


static func _add_joy_button(act: String, btn: JoyButton) -> void:
	if not InputMap.has_action(act):
		return
	for e in InputMap.action_get_events(act):
		if e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index == btn:
			return
	var ev := InputEventJoypadButton.new()
	ev.device = -1   # alle Controller
	ev.button_index = btn
	InputMap.action_add_event(act, ev)


static func _add_joy_axis(act: String, axis: JoyAxis, dir: float) -> void:
	if not InputMap.has_action(act):
		return
	for e in InputMap.action_get_events(act):
		if e is InputEventJoypadMotion:
			var m := e as InputEventJoypadMotion
			if m.axis == axis and signf(m.axis_value) == signf(dir):
				return
	var ev := InputEventJoypadMotion.new()
	ev.device = -1
	ev.axis = axis
	ev.axis_value = dir
	InputMap.action_add_event(act, ev)


# ================================================================ Moduswechsel & Knöpfe

func _input(ev: InputEvent) -> void:
	if ev is InputEventJoypadButton:
		events_seen += 1
		var jb := ev as InputEventJoypadButton
		if not jb.pressed:
			return
		var woke := not pad_mode
		_set_pad_mode(true)
		if woke and jb.button_index == JOY_BUTTON_A:
			get_viewport().set_input_as_handled()   # erster Druck weckt nur den Controller-Modus (kein Klick ins Blaue)
			return
		for act in COMMANDS:
			if ev.is_action_pressed(str(act)):
				get_viewport().set_input_as_handled()
				main.pad_action(str(COMMANDS[act]))
				return
	elif ev is InputEventJoypadMotion:
		events_seen += 1
		if absf((ev as InputEventJoypadMotion).axis_value) > WAKE_AXIS:
			_set_pad_mode(true)
	elif pad_mode:
		if ev is InputEventMouseMotion:
			if (ev as InputEventMouseMotion).relative.length() > MOUSE_WAKE_PX:
				_set_pad_mode(false)
		elif (ev is InputEventMouseButton or ev is InputEventKey) and ev.is_pressed():
			_set_pad_mode(false)


func _unhandled_input(ev: InputEvent) -> void:
	# A ohne fokussierten Knopf: Klick auf den Boden unter dem Fadenkreuz
	if ev is InputEventJoypadButton and ev.is_action_pressed("pad_select"):
		if get_viewport().gui_get_focus_owner() == null:
			get_viewport().set_input_as_handled()
			main.pad_action("select")


func _set_pad_mode(on: bool) -> void:
	if on == pad_mode:
		return
	pad_mode = on
	ctx_key = ""
	mem_text = ""
	mem_nth = 0
	mem_idx = 0
	last_focus_id = 0
	regrab_timer = 0.0
	if main == null:
		return
	main.set_pad_focus_visible(on)
	if on:
		for r in _roots():
			_scan(r)
		return
	# Zurück zur Maus: Fokus abgeben und alle Fokus-Modi wie vorher
	_release_managed(get_viewport())
	for p in _popups():
		_release_managed(p)
	for n in get_tree().get_nodes_in_group(GROUP):
		_restore(n)
	reticle.visible = false
	status_box.visible = false
	main.office_view.pad_blocked = false


# ================================================================ Fokus

func _process(delta: float) -> void:
	if main == null or main.lab == null:
		return
	if not pad_mode:
		# Ereignisse an ein offenes Popup erreichen _input nicht → Controller-Tasten auch direkt abfragen
		for act in PAD_BUTTONS:
			if Input.is_action_pressed(str(act)):
				_set_pad_mode(true)
				break
		return
	var vp := get_viewport()
	var ctx := _context()
	var key := _ctx_key(ctx)
	main.office_view.pad_blocked = _overlay_open()
	var fvp: Viewport = vp
	if ctx is Window:
		fvp = ctx as Window
	var fo := fvp.gui_get_focus_owner()
	if ctx == null:
		_release_managed(vp)   # 3D-Ansicht: Kamera und A-Klick brauchen freien Fokus
	elif key != ctx_key:
		_scan(ctx)
		_grab_first(ctx, fvp)
		regrab_timer = REGRAB_EVERY
	elif fo == null or not ctx.is_ancestor_of(fo) or not fo.is_visible_in_tree():
		# Seite neu gebaut (Knopf weg) oder Fokus aus dem Bereich gewandert → wiederfinden
		regrab_timer -= delta
		if regrab_timer <= 0.0:
			regrab_timer = REGRAB_EVERY
			_scan(_page(ctx))
			_regrab(ctx, fvp)
	else:
		regrab_timer = 0.0
		if fo.get_instance_id() != last_focus_id:
			_remember(ctx, fo)
	ctx_key = key
	fo = fvp.gui_get_focus_owner()
	_update_status(fo)
	_update_reticle(fo == null and vp.gui_get_focus_owner() == null)


## Bereich, in dem der Fokus gerade liegen soll (null = 3D-Ansicht). Popups > Dialog > Ereignis > Seitenleiste > Tutorial
func _context() -> Node:
	for p in _popups():
		if p.visible:
			return p
	if main._dialog_open():
		return main.new_game_dialog
	if main.modal.visible:
		return main.modal
	if main.drawer.visible:
		return main.drawer
	if main.tutorial.visible and main.tutorial.next_b.visible:
		return main.tutorial
	return null


func _ctx_key(ctx: Node) -> String:
	if ctx == null:
		return ""
	if ctx == main.drawer:
		return "page%d" % int(main.tabs.current_tab)
	if ctx == main.modal:
		return "modal:" + str(main.modal_title.text)   # neues Ereignis → wieder beim ersten Knopf anfangen
	return str(ctx.get_instance_id())


## Teil des Bereichs, in dem der erste Knopf gesucht wird (Seitenleiste: nur die offene Seite)
func _page(ctx: Node) -> Node:
	if ctx == main.drawer:
		var page: Node = main.tabs.get_current_tab_control()
		return page
	return ctx


## Ein Fenster liegt über der 3D-Ansicht → Sticks und A gehören nicht der Kamera
func _overlay_open() -> bool:
	for p in _popups():
		if p.visible:
			return true
	return main._dialog_open() or main.modal.visible


func _popups() -> Array[Window]:
	var out: Array[Window] = []
	for p in [main.save_popup, main.gfx_popup, main.sound_popup, main.nego_popup, main.plot_popup]:
		if is_instance_valid(p):
			out.append(p)
	return out


func _roots() -> Array[Node]:
	var out: Array[Node] = []
	for r in [main.drawer, main.modal, main.tutorial, main.new_game_dialog]:
		if is_instance_valid(r):
			out.append(r)
	for p in _popups():
		out.append(p)
	return out


func _is_focus_type(n: Node) -> bool:
	return n is BaseButton or n is HSlider


## Alles Bedienbare unter r fokussierbar machen (alter Modus wird gemerkt); Scroll-Bereiche folgen dem Fokus
func _scan(r: Node) -> void:
	if r == null:
		return
	for n in r.find_children("*", "", true, false):
		if _is_focus_type(n):
			_enable(n as Control)
		elif n is ScrollContainer:
			var sc := n as ScrollContainer
			if not sc.has_meta("pad_ff"):
				sc.set_meta("pad_ff", sc.follow_focus)
				sc.add_to_group(GROUP)
			sc.follow_focus = true


func _enable(c: Control) -> void:
	if not c.has_meta("pad_fm"):
		c.set_meta("pad_fm", c.focus_mode)
		c.add_to_group(GROUP)
	c.focus_mode = Control.FOCUS_ALL


func _restore(n: Node) -> void:
	if n is ScrollContainer and n.has_meta("pad_ff"):
		var sc := n as ScrollContainer
		sc.follow_focus = bool(sc.get_meta("pad_ff"))
		sc.remove_meta("pad_ff")
	elif n is Control and n.has_meta("pad_fm"):
		var c := n as Control
		c.focus_mode = c.get_meta("pad_fm")
		c.remove_meta("pad_fm")
	n.remove_from_group(GROUP)


## Neue Knöpfe (Seiten werden oft neu gebaut) sofort fokussierbar machen
func _on_node_added(n: Node) -> void:
	if not pad_mode or main == null or not _is_focus_type(n):
		return
	for r in _roots():
		if r.is_ancestor_of(n):
			_enable(n as Control)
			return


func _release_managed(vp: Viewport) -> void:
	var fo := vp.gui_get_focus_owner()
	if fo != null and fo.has_meta("pad_fm"):
		vp.gui_release_focus()


## Sichtbare, fokussierbare Bedienelemente in Baum-Reihenfolge
func _focusables(r: Node) -> Array[Control]:
	var out: Array[Control] = []
	if r == null:
		return out
	for n in r.find_children("*", "", true, false):
		if _is_focus_type(n):
			var c := n as Control
			if c.is_visible_in_tree() and c.focus_mode != Control.FOCUS_NONE:
				out.append(c)
	return out


func _usable(c: Control) -> bool:
	return not (c is BaseButton and (c as BaseButton).disabled)


func _text_of(c: Control) -> String:
	if c is Button:
		return (c as Button).text + "|" + c.tooltip_text
	return c.get_class() + "|" + c.tooltip_text


## Erster benutzbarer Knopf (bevorzugt einer mit Meta „pad_default“, z. B. „Weiter“ im Tutorial)
func _grab_first(ctx: Node, fvp: Viewport) -> void:
	var list := _focusables(_page(ctx))
	for c in list:
		if c.has_meta("pad_default") and _usable(c):
			c.grab_focus()
			return
	for c in list:
		if _usable(c):
			c.grab_focus()
			return
	_release_managed(fvp)   # nichts Bedienbares (z. B. Neuigkeiten): kein Fokus auf versteckten Knöpfen lassen


## Nach einem Neuaufbau: gleichen Knopf (Text, wievielter) suchen, sonst dieselbe Position, sonst den ersten
func _regrab(ctx: Node, fvp: Viewport) -> void:
	var list := _focusables(_page(ctx))
	if mem_text != "" and not list.is_empty():
		var nth := 0
		for c in list:
			if _text_of(c) == mem_text:
				if nth == mem_nth:
					c.grab_focus()
					return
				nth += 1
		var near: Control = list[clampi(mem_idx, 0, list.size() - 1)]
		near.grab_focus()
		return
	_grab_first(ctx, fvp)


func _remember(ctx: Node, fo: Control) -> void:
	last_focus_id = fo.get_instance_id()
	if not _is_focus_type(fo):
		return
	var list := _focusables(_page(ctx))
	var idx := list.find(fo)
	if idx < 0:
		return   # z. B. Schließen-Knopf im Kopf der Seitenleiste: Position auf der Seite bleibt
	mem_idx = idx
	mem_text = _text_of(fo)
	mem_nth = 0
	for i in range(idx):
		if _text_of(list[i]) == mem_text:
			mem_nth += 1


# ================================================================ Anzeige: Tooltip-Zeile, Fadenkreuz

func _build_status() -> void:
	var wrap := CenterContainer.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	wrap.offset_top = -142
	wrap.offset_bottom = -104
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.z_index = 5   # auch über Dialogen lesbar
	add_child(wrap)
	status_box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.12, 0.88)
	sb.border_color = Color("ffd25a")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	status_box.add_theme_stylebox_override("panel", sb)
	status_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_box.visible = false
	wrap.add_child(status_box)
	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 14)
	status_label.add_theme_color_override("font_color", Color("e6e8ee"))
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_box.add_child(status_label)


func _build_reticle() -> void:
	reticle = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = Color(1, 1, 1, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(11)
	reticle.add_theme_stylebox_override("panel", sb)
	reticle.size = Vector2(22, 22)
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle.visible = false
	main.office_view.add_child(reticle)   # über dem 3D-Bild, unter Leisten und Seitenleiste


## Tooltip des fokussierten Elements als kleine Zeile über der Werkzeugleiste
func _update_status(fo: Control) -> void:
	var tip := ""
	if fo != null:
		tip = fo.tooltip_text
		if tip == "" and fo is OptionButton:
			var ob := fo as OptionButton
			if ob.selected >= 0:
				tip = ob.get_item_tooltip(ob.selected)
	tip = tip.replace("\n", " · ").strip_edges()
	if tip.length() > 160:
		tip = tip.left(157) + "…"
	status_label.text = tip
	status_box.visible = tip != ""


## Fadenkreuz in der Mitte des sichtbaren 3D-Bereichs (nur im Controller-Modus und ohne Fokus/Fenster)
func _update_reticle(no_focus: bool) -> void:
	var on: bool = no_focus and not _overlay_open()
	reticle.visible = on
	if on:
		var p: Vector2 = main.office_view.reticle_pos()
		reticle.position = p - reticle.size / 2.0
