extends Control
## Dialog „Neues Spiel“: Schwierigkeit und Gründerprofil wählen (im Code gebaut wie die übrige UI).
## main.gd verbindet die Signale, pausiert das Spiel solange er offen ist und merkt sich die Wahl.

const D = preload("res://scripts/sim/data.gd")
const Lab = preload("res://scripts/sim/lab.gd")

signal start_requested(diff: String, founder: String)
signal load_requested()
signal cancelled()

const C_PANEL := Color("1c2029")
const C_ACCENT := Color("6fb6ff")
const C_TEXT := Color("e6e8ee")
const C_DIM := Color("8a90a0")
const C_WARN := Color("ffc66b")

var diff_id := "normal"
var founder_id := "balanced"
var diff_btns := {}
var founder_btns := {}
var diff_desc: Label
var diff_facts: Label
var founder_desc: Label
var load_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # nichts dahinter (3D, Leisten) bekommt Klicks
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_PANEL
	sb.border_color = C_ACCENT.darkened(0.3)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(20)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(720, 0)
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(_label(tr("Neues Spiel"), 24, C_ACCENT))

	# ---- Schwierigkeit
	v.add_child(_label(tr("Schwierigkeit"), 17, C_TEXT))
	var drow := HBoxContainer.new()
	drow.add_theme_constant_override("separation", 8)
	v.add_child(drow)
	for id in D.DIFFICULTY_ORDER:
		var did := str(id)
		var dd: Dictionary = D.DIFFICULTIES.get(did, {})
		var b := _choice_button(tr(str(dd.get("name", did))))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): _select_diff(did))
		drow.add_child(b)
		diff_btns[did] = b
	diff_desc = _wrap_label("", 15, C_TEXT)
	v.add_child(diff_desc)
	diff_facts = _wrap_label("", 14, C_DIM)
	v.add_child(diff_facts)
	v.add_child(HSeparator.new())

	# ---- Gründerprofil
	v.add_child(_label(tr("Gründerprofil"), 17, C_TEXT))
	var fgrid := GridContainer.new()
	fgrid.columns = 3
	fgrid.add_theme_constant_override("h_separation", 8)
	fgrid.add_theme_constant_override("v_separation", 8)
	v.add_child(fgrid)
	for id in D.FOUNDER_ORDER:
		var fid := str(id)
		var fd: Dictionary = D.FOUNDERS.get(fid, {})
		var b := _choice_button(tr(str(fd.get("name", fid))))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): _select_founder(fid))
		fgrid.add_child(b)
		founder_btns[fid] = b
	founder_desc = _wrap_label("", 15, C_TEXT)
	v.add_child(founder_desc)
	v.add_child(HSeparator.new())

	# ---- Knöpfe
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var start := _action_button(tr("Spiel starten"), func(): start_requested.emit(diff_id, founder_id))
	start.modulate = C_WARN
	start.set_meta("pad_default", true)   # Controller: Fokus startet hier (gamepad.gd)
	row.add_child(start)
	load_btn = _action_button(tr("Letzten Spielstand laden"), func(): load_requested.emit())
	row.add_child(load_btn)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	row.add_child(_action_button(tr("Abbrechen"), func(): cancelled.emit()))
	_select_diff(diff_id)
	_select_founder(founder_id)


## Dialog zeigen; diff/founder = zuletzt gewählte Werte, save_info = Tooltip zum letzten Spielstand ("" = keiner)
func open(diff: String, founder: String, save_info: String) -> void:
	_select_diff(diff if D.DIFFICULTIES.has(diff) else "normal")
	_select_founder(founder if D.FOUNDERS.has(founder) else "balanced")
	load_btn.visible = save_info != ""
	load_btn.tooltip_text = save_info
	visible = true


func close() -> void:
	visible = false


func _select_diff(id: String) -> void:
	diff_id = id
	for k in diff_btns:
		var b: Button = diff_btns[k]
		b.set_pressed_no_signal(k == id)
	var dd: Dictionary = D.DIFFICULTIES.get(id, {})
	diff_desc.text = tr(str(dd.get("desc", "")))
	diff_facts.text = _facts(dd)


func _select_founder(id: String) -> void:
	founder_id = id
	for k in founder_btns:
		var b: Button = founder_btns[k]
		b.set_pressed_no_signal(k == id)
	var fd: Dictionary = D.FOUNDERS.get(id, {})
	founder_desc.text = tr(str(fd.get("desc", "")))


## Eckdaten einer Stufe direkt aus den Stellschrauben in data.gd
func _facts(dd: Dictionary) -> String:
	var parts := []
	parts.append(tr("Startkapital %s") % Lab.fmt_money(float(dd.get("start_money", 80000.0))))
	parts.append(tr("Konkurrenz kann ab %d eine AGI bauen") % int(dd.get("rival_agi_year", 2030)))
	parts.append(tr("AGI-Schwelle: Qualität %d") % int(dd.get("agi_q", 180.0)))
	parts.append(tr("Pleite nach %d Tagen im Minus") % int(dd.get("bankrupt_days", 60)))
	var pts: String = tr("Punkte ×%.2f") % float(dd.get("score_mult", 1.0))
	if not TranslationServer.get_locale().begins_with("en"):
		pts = pts.replace(".", ",")   # deutsches Dezimalkomma
	parts.append(pts)
	return " · ".join(parts)


func _choice_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 38
	return b


func _action_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(150, 40)
	b.pressed.connect(cb)
	return b


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _wrap_label(text: String, font_size: int, color: Color) -> Label:
	var l := _label(text, font_size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 400
	return l
