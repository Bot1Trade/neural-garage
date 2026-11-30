extends Control
## Hauptbildschirm. Die UI wird komplett im Code gebaut.
## Screenshot-Modus: godot --path . -- --shot=out.png [--days=N] [--tab=I] [--modal]

const Lab = preload("res://scripts/sim/lab.gd")
const D = preload("res://scripts/sim/data.gd")
const Bot = preload("res://scripts/sim/bot.gd")
const Office3D = preload("res://scripts/ui/office_3d.gd")
const Tutorial = preload("res://scripts/ui/tutorial.gd")
const Audio = preload("res://scripts/ui/audio.gd")
const Settings = preload("res://scripts/ui/settings.gd")
const Profile = preload("res://scripts/ui/profile.gd")
const NewGameDialog = preload("res://scripts/ui/new_game_dialog.gd")
const Gamepad = preload("res://scripts/ui/gamepad.gd")
const I18n = preload("res://scripts/i18n/i18n.gd")

const SAVE_PATH := "user://save.json"          # alter Einzel-Spielstand
const AUTOSAVE_PATH := "user://autosave.json"
const SPEEDS := [0.0, 0.5, 0.25, 0.1]      # Sekunden pro Spieltag: Pause, 1×, 2×, 5×
## Titel und Tipps werden erst bei der Anzeige übersetzt (tr); Texte stehen in scripts/i18n/en_ui.gd
# i18n-begin
const TOOLS := [
	{"icon": "icons/target", "title": "Modell", "tip": "Modell entwerfen & trainieren (Taste M)"},
	{"icon": "icons/multiplayer", "title": "Team", "tip": "Team & Bewerbungen"},
	{"icon": "icons/signal3", "title": "Compute", "tip": "GPUs mieten"},
	{"icon": "emotes/emote_idea", "title": "Forschung", "tip": "Forschung"},
	{"icon": "icons/shoppingCart", "title": "Produkte", "tip": "Modelle & Produkte"},
	{"icon": "icons/home", "title": "Ausbau", "tip": "Büros, Rechenzentren, Chips"},
	{"icon": "icons/trophy", "title": "Ziele", "tip": "Ziele"},
	{"icon": "icons/exclamation", "title": "Neuigkeiten", "tip": "Alle Neuigkeiten"},
	{"icon": "icons/barsVertical", "title": "Finanzen", "tip": "Wofür geht das Geld raus? (Taste F)"},
	{"icon": "icons/menuGrid", "title": "Firmen", "tip": "Firmenmarkt: Beteiligungen, Übernahmen, Investoren"},
	{"icon": "emotes/emote_question", "title": "Berater", "tip": "Tipps, wie du effektiver wirst (Taste B)"},
]
# i18n-end

const C_BG := Color("13151b")
const C_PANEL := Color("1c2029")
const C_PANEL2 := Color("272c38")
const C_ACCENT := Color("6fb6ff")
const C_TEXT := Color("e6e8ee")
const C_DIM := Color("8a90a0")
const C_GOOD := Color("7be08f")
const C_BAD := Color("ff7a7a")
const C_WARN := Color("ffc66b")
const C_GOLD := Color("ffd25a")
const TROPHY_IMG := "res://assets/kenney/icons/trophy.png"
## Ereignis-Art ("kind") → Emote in der Titelzeile des Ereignis-Fensters
const EVENT_ICONS := {"event": "emote_question", "info": "emote_idea", "report": "emote_bars", "regulation": "emote_alert",
	"scandal": "emote_faceAngry", "poach": "emote_faceSad", "rival": "emote_exclamation"}
## Seiten in der Reihenfolge der Werkzeugleiste (LB/RB am Controller blättern so)
const PAD_PAGES := [0, 1, 2, 3, 4, 5, 9, 6, 7, 8, 10]
## Hilfe „Steuerung“ im Menü Musik & Effekte: [Taste, Wirkung]; Zeilen mit leerer Wirkung sind Überschriften
## (beide Spalten werden bei der Anzeige mit tr() übersetzt)
# i18n-begin
const CONTROLS_HELP := [
	["Tastatur & Maus", ""],
	["Leertaste · 1 / 2 / 3", "Pause · Tempo"],
	["Tab · Esc", "Büro ↔ Weltansicht · Schließen"],
	["M · F · K · B", "Modell · Finanzen · Firmen · Berater"],
	["F5 · F11", "Schnell speichern · Vollbild"],
	["Mausrad · Ziehen", "Zoom · Karte verschieben"],
	["Rechte Maustaste", "Kamera drehen"],
	["WASD / Pfeile · Q / E · R", "Verschieben · Drehen · Ansicht zurücksetzen"],
	["Controller", ""],
	["Linker Stick", "Kamera verschieben"],
	["Steuerkreuz", "Auswahl in Seitenleiste, Fenstern und Menüs bewegen"],
	["Rechter Stick", "Drehen (links/rechts) · Zoom (hoch/runter)"],
	["LT / RT", "Heraus- / Hineinzoomen"],
	["A", "Auswählen · in 3D: Klick unter das Fadenkreuz"],
	["B", "Zurück / Schließen"],
	["X · Y", "Berater · Tempo wechseln"],
	["LB / RB", "Seiten der Seitenleiste blättern"],
	["Start · Back", "Pause · Büro ↔ Weltansicht"],
]
# i18n-end
## Monatsnamen für englische Datumsangaben in der UI (deutsch: D.MONTH_NAMES)
const MONTH_NAMES_EN := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

var lab
var speed := 1
var last_speed := 1
var acc := 0.0
var built_rev := -1
var design_key := ""
var design: Dictionary = {}
var design_model_id := -1
var modal_event = null
var news_seen := 0
var autosave_day := 0

var top := {}
var speed_btns := []
var tabs: TabContainer
var tab_model: VBoxContainer
var tab_team: VBoxContainer
var tab_compute: VBoxContainer
var tab_research: VBoxContainer
var tab_products: VBoxContainer
var tab_infra: VBoxContainer
var tab_finance: VBoxContainer
var tab_advisor: VBoxContainer
var tab_market: VBoxContainer
var market_day := -1
var finance_day := -1
var advisor_day := -1
var last_advice_toast := -1000
var last_advice_text := ""
var advice_checked_day := -1
var chip_bar: ProgressBar
var infra_type_sel := 0
var infra_loc_sel := 2
var goals_box: VBoxContainer
var news_box: RichTextLabel
var drawer: PanelContainer
var drawer_title: Label
var drawer_icon: TextureRect
var tool_btns := []
var tut_tool := -1
var view_btn: Button
var toast_box: VBoxContainer
var goal_pill: Label
var audio: Node
var ui_ready := false
var sound_popup: PopupPanel
var gfx_popup: PopupPanel
var save_popup: PopupPanel
var nego_popup: PopupPanel
var last_slot := 1
var plot_popup: PopupPanel
var focus_sliders := {}
var focus_info: Label
var focus_lock := false
var gfx: Dictionary = {"tilt_shift": true, "msaa": 2, "scale": 1, "shadows": 2, "fullscreen": false}
var office_view: Control
var tutorial: PanelContainer
var design_info: RichTextLabel
var design_error: Label
var train_bar: ProgressBar
var train_label: Label
var research_rp_label: Label
var research_btns := []
var research_sel := ""
var product_labels := []
var modal: Control
var modal_title: Label
var modal_text: RichTextLabel
var modal_buttons: VBoxContainer
var ending_actions: Array = []      # Aktion je Knopf im End-Dialog ("endless" | "new")
var new_game_dialog: Control
var dialog_prev_speed := 0
var profile: Dictionary = {}        # Zwischenspeicher von Profile.load_data() für die Ziele-Seite
var data_checks := {}               # Daten-ID → CheckBox im Modell-Entwurf (Kosten hängen von der Größe ab)
var design_info_day := -1
var design_info_rev := -1
var gfx_controls := {}              # gfx-Schlüssel → OptionButton/CheckButton im Grafik-Menü
var shot_mode := false              # Screenshot-Modus: nichts ins Spielerprofil schreiben
var agi_tip_day := -1               # Tag, für den der Tooltip des AGI-Rennens gebaut wurde
var license_box: VBoxContainer      # Hinweis + Knopf Compute-Lizenz im Modell-Entwurf
var license_btn: Button
var modal_icon: TextureRect         # Emote in der Titelzeile von Ereignissen (je nach Art)
var gamepad: Node                   # Controller-Steuerung (scripts/ui/gamepad.gd)
var focus_box: StyleBoxFlat         # Fokus-Rahmen aller Knöpfe; nur im Controller-Modus sichtbar (set_pad_focus_visible)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # Kamera bekommt Maus-Events über _unhandled_input
	# Sprache vor dem Aufbau der UI. Tests instanziieren main selbst (nicht die aktuelle Szene) → immer Deutsch.
	var real_game := _is_real_game()
	I18n.apply(Settings.lang() if real_game else "de")
	audio = Audio.new()
	add_child(audio)
	theme = _make_theme()
	profile = Profile.load_data()
	_build_ui()
	_load_gfx()
	gamepad = Gamepad.new()   # Controller: Aktionen, Fokus nur im Controller-Modus, Fadenkreuz
	gamepad.main = self
	add_child(gamepad)
	# Nach einem Sprachwechsel (Szene neu geladen) läuft das alte Spiel weiter – kein Startdialog
	var restored := false
	if real_game and not I18n.pending_state.is_empty():
		restored = _restore_pending()
	if not restored:
		_new_game()   # erstes Labor sofort mit Standardwerten, damit nichts null ist
	ui_ready = true
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--shot="):
			_screenshot_mode(args)
			return
	if not restored:
		_show_start_dialog.call_deferred()


## Echtes Spiel (main ist die aktuelle Szene) – Tests hängen main nur an root an
func _is_real_game() -> bool:
	return is_inside_tree() and get_tree().current_scene == self


## Zustand für den Sprachwechsel: Spielstand (wie beim Speichern über JSON) plus Ansicht unter "ui"
func _language_state() -> Dictionary:
	var parsed = JSON.parse_string(JSON.stringify(lab.to_dict()))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = parsed
	d["ui"] = {"speed": speed, "last_speed": last_speed, "slot": last_slot,
		"tab": tabs.current_tab if drawer.visible else -1, "world": office_view.mode == "world"}
	return d


## Laufendes Spiel nach dem Neuladen der Szene übernehmen (I18n.pending_state wird geleert). true = übernommen
func _restore_pending() -> bool:
	var d: Dictionary = I18n.pending_state
	I18n.pending_state = {}
	if d.is_empty():
		return false
	var ui: Dictionary = {}
	var raw_ui = d.get("ui", {})
	if typeof(raw_ui) == TYPE_DICTIONARY:
		ui = raw_ui
	d.erase("ui")
	lab = Lab.new()
	lab.from_dict(d)
	_reset_view()
	_merge_run_achievements()
	last_slot = clampi(int(ui.get("slot", 1)), 1, 3)
	_set_speed(clampi(int(ui.get("speed", 0)), 0, SPEEDS.size() - 1))
	last_speed = clampi(int(ui.get("last_speed", 1)), 1, SPEEDS.size() - 1)
	if bool(ui.get("world", false)):
		_toggle_world()
	var tab: int = int(ui.get("tab", -1))
	if tab >= 0 and tab < TOOLS.size():
		_open_tab(tab)
	return true


## Sprache im Grafik-Menü gewählt: speichern und die Szene mit dem laufenden Spiel neu aufbauen
func _on_language_selected(loc: String) -> void:
	_drop_focus.call_deferred()
	if loc == I18n.current() or not loc in I18n.LOCALES:
		return
	Settings.save_keys({"lang": loc})
	if not _is_real_game():
		return   # eingebettet (Tests): nur die Einstellung merken
	I18n.pending_state = _language_state()
	I18n.apply(loc)
	get_tree().reload_current_scene()


## Startdialog nur im echten Spiel (Tests instanziieren main selbst und dürfen ihn nicht sehen)
func _show_start_dialog() -> void:
	if is_inside_tree() and get_tree().current_scene == self:
		_open_new_game_dialog()


func _new_game(diff := "normal", founder := "balanced") -> void:
	lab = Lab.new()
	lab.setup(0, diff, founder)
	lab.flags["tut"] = 0
	_reset_view()
	_set_speed(0)


func _reset_view() -> void:
	design = lab.default_design()
	design_model_id = lab.next_model_id
	built_rev = -1
	design_key = ""
	modal_event = null
	modal.visible = false
	ending_actions = []
	news_box.clear()
	news_seen = maxi(0, lab.news_total - lab.news.size())
	autosave_day = lab.day
	# Zähler der alten Partie zurücksetzen (sonst bleiben Berater-Meldungen und Seiten hängen)
	last_advice_toast = -1000
	last_advice_text = ""
	advice_checked_day = -1
	advisor_day = -1
	market_day = -1
	finance_day = -1
	design_info_day = -1
	design_info_rev = -1
	agi_tip_day = -1
	research_sel = ""
	drawer.visible = false
	for p in [nego_popup, plot_popup]:
		if p != null:
			p.hide()
	office_view.set_lab(lab)   # setzt office_view.lab und die Zustände der alten Partie zurück
	tutorial.lab = lab
	tutorial.shown = -2   # Tutorial-Anzeige gehört zur neuen Partie
	highlight_tool(-2)


# ================================================================ Spielschleife

func _process(delta: float) -> void:
	if lab == null:
		return
	_check_modal()
	if not modal.visible and not _dialog_open() and lab.ending.is_empty() and speed > 0:
		acc += delta
		var spd: float = SPEEDS[speed]
		var steps := 0
		while acc >= spd and steps < 20:
			acc -= spd
			lab.step_day()
			steps += 1
			if not lab.event_queue.is_empty() or not lab.ending.is_empty():
				acc = 0.0
				break
		if lab.day - autosave_day >= 90:
			autosave_day = lab.day
			_save(true)
	_drain_unlocks()
	_refresh()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if _dialog_open():   # Dialog „Neues Spiel“: nur Esc (= Abbrechen), keine Spiel-Tasten
			if e.keycode == KEY_ESCAPE:
				_on_dialog_cancel()
			return
		match e.keycode:
			KEY_SPACE:
				_set_speed(0 if speed > 0 else last_speed)
			KEY_1:
				_set_speed(1)
			KEY_2:
				_set_speed(2)
			KEY_3:
				_set_speed(3)
			KEY_F5:
				_save(false)
			KEY_F11:
				gfx["fullscreen"] = not bool(gfx["fullscreen"])
				_apply_gfx()
			KEY_ESCAPE:
				drawer.visible = false
				highlight_tool(-2)
			KEY_TAB:
				_toggle_world()
			KEY_M:
				_open_tab(0)
			KEY_F:
				_open_tab(8)
			KEY_B:
				_open_tab(10)
			KEY_K:
				_open_tab(9)


func _set_speed(i: int) -> void:
	if ui_ready and i != speed:
		audio.play("speed")
	if i > 0:
		last_speed = i
	speed = i
	for j in range(speed_btns.size()):
		speed_btns[j].modulate = C_ACCENT if j == speed else Color(1, 1, 1, 0.6)


# ================================================================ Refresh

func _refresh() -> void:
	var net: float = lab.last_income - lab.last_cost
	top["date"].text = lab.date_string()
	top["era"].text = tr(String(lab.era()["name"]))
	goal_pill.text = _goal_pill_text()
	top["money"].text = "%s  %s%s" % [lab.fmt_money(lab.money), "+" if net >= 0.0 else "", lab.fmt_money(net)]
	top["money"].modulate = C_GOOD if net >= 0.0 else (C_BAD if lab.money < 0.0 else C_WARN)
	top["compute"].text = _short(lab.compute_power())
	top["rep"].text = "%.0f" % lab.reputation
	top["rp"].text = _short(lab.rp)
	top["risk"].text = ("%.1f" % lab.hidden_risk()) if lab.can_see_risk() else "?"
	top["risk"].modulate = C_BAD if lab.can_see_risk() and lab.hidden_risk() > 3.0 else Color.WHITE
	top["equity"].text = "%.0f%%" % lab.equity
	_update_agi_chip()

	if lab.news_total > news_seen:
		var new_count: int = mini(lab.news_total - news_seen, lab.news.size())
		for i in range(lab.news.size() - new_count, lab.news.size()):
			news_box.append_text(lab.news[i] + "\n")
			if new_count <= 6:
				_toast(lab.news[i])
		news_seen = lab.news_total

	# Nie neu aufbauen, solange eine Maustaste gedrückt ist: sonst verschwindet der Knopf
	# zwischen Drücken und Loslassen und der Klick geht verloren.
	var mouse_down := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	var rev_changed: bool = lab.revision != built_rev   # vor dem Aktualisieren von built_rev bestimmen
	if rev_changed and not mouse_down:
		built_rev = lab.revision
		_build_team()
		_build_compute()
		_build_research()
		_build_products()
		_build_infra()
		for tb in [tab_team, tab_compute, tab_research, tab_products, tab_infra]:
			_fit_texts(tb)
		_build_goals()
	var key := "%s|%d|%d|%d|%d" % [lab.training.is_empty(), lab.arch_list().size(), _available_data().size(), lab.next_model_id, int(lab.can_see_risk())]
	if key != design_key and not mouse_down:
		design_key = key
		_build_model_tab()
	elif design_info != null and drawer.visible and tabs.current_tab == 0 and (lab.day != design_info_day or lab.revision != design_info_rev):
		_update_design_info(false)   # Schätzung aktuell halten (neue GPUs, Leute, Marktniveau)

	if train_bar != null and not lab.training.is_empty():
		var trn: Dictionary = lab.training
		var days_left: float = lab.training_days_left()
		if trn["phase"] == "train":
			train_bar.value = 100.0 * float(trn["progress"]) / float(trn["gpu_days"])
			train_label.text = tr("Phase: Training  ·  noch ~%d Tage (+%d Tage Evaluierung)") % [ceili(days_left - int(trn["eval_left"])), int(trn["eval_left"])]
		else:
			train_bar.value = 100.0
			train_label.text = tr("Phase: Sicherheits-Evaluierung  ·  noch %d Tage") % int(trn["eval_left"])
	if research_rp_label != null:
		research_rp_label.text = tr("Forschungspunkte: %.0f  (+%.2f pro Tag)") % [lab.rp, lab.rp_per_day()]
	for rb in research_btns:
		if not rb.has("tree"):
			rb["btn"].disabled = lab.rp < rb["cost"]
	# Finanzen/Firmen höchstens alle 2 Spieltage neu (außer bei echten Änderungen), Berater alle 3
	if drawer.visible and not mouse_down:
		if tabs.current_tab == 8 and (rev_changed or _due(finance_day, 2)):
			_build_finance()
		elif tabs.current_tab == 9 and (rev_changed or _due(market_day, 2)):
			_build_market()
		elif tabs.current_tab == 10 and (rev_changed or _due(advisor_day, 3)):
			_build_advisor()
	_advisor_toast()
	if chip_bar != null and not lab.chip_project.is_empty():
		chip_bar.value = 100.0 * float(lab.chip_project["progress"])
	for pl in product_labels:
		var m: Dictionary = lab.get_model(pl["id"])
		if not m.is_empty() and m["status"] == "api":
			pl["label"].text = tr("%s Nutzer · Marktanteil %.1f %% · %s/Tag") % [_short(float(m.get("users", 0.0))), lab.popularity(m), lab.fmt_money(lab.model_revenue(m))]


## Top-Leiste „AGI-Rennen“: stärkste Konkurrenz gegen dich. Führt sie: rot; kurz vor der AGI: rot pulsierend.
func _update_agi_chip() -> void:
	var l: Label = top["agi"]
	var race: Dictionary = lab.agi_race()
	var rq: float = float(race.get("rival_q", 0.0))
	var pq: float = float(race.get("player_q", 0.0))
	var danger: bool = bool(race.get("danger", false))
	if str(race.get("rival_name", "")) == "":
		l.text = tr("Kein Rivale · Du %.0f") % pq
		l.modulate = C_GOOD
	else:
		l.text = tr("Rivale %.0f · Du %.0f") % [rq, pq]
		if danger:
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 150.0)
			l.modulate = Color(1.0, 0.25 + 0.2 * pulse, 0.25 + 0.2 * pulse, 0.6 + 0.4 * pulse)
		else:
			l.modulate = C_BAD if rq > pq else C_GOOD
	if lab.day != agi_tip_day:   # Tooltip nur einmal pro Spieltag neu
		agi_tip_day = lab.day
		var ch: Control = top["agi_chip"]
		ch.tooltip_text = _agi_tooltip(race)


func _agi_tooltip(race: Dictionary) -> String:
	var lines := [tr("AGI-Rennen: Wer zuerst eine sichere AGI veröffentlicht, gewinnt.")]
	var today: int = lab.day
	var base_year: int = int(race.get("rival_agi_year", 0))
	var earliest := 0   # frühestes AGI-Jahr eines aktiven Labors (0 = keins mehr aktiv)
	for id in lab.rival_ids():
		var info: Dictionary = lab.rival_info(id)
		if info.is_empty():
			continue
		var st: String = lab.rival_status(id)
		var line: String = tr("%s: beste Qualität %.0f · %d Modelle · %s") % [str(info.get("name", id)), float(info.get("best_q", 0.0)),
			int(info.get("count", 0)), _rival_status_name(st)]
		var until: int = int(info.get("scandal_until", 0))
		if until > today:
			line += tr(" · Skandal (noch %d Tage)") % (until - today)
		if st == "active":
			var ay: int = int(info.get("agi_year", base_year))
			line += tr(" · AGI frühestens %d") % ay
			earliest = ay if earliest == 0 else mini(earliest, ay)
		lines.append(line)
	if earliest > 0:
		lines.append(tr("AGI-Schwelle: Qualität %.0f · Konkurrenz-AGI frühestens %d") % [float(race.get("agi_q", 0.0)), earliest])
	else:
		lines.append(tr("AGI-Schwelle: Qualität %.0f · keine aktive Konkurrenz mehr") % float(race.get("agi_q", 0.0)))
	if lab.endless():
		lines.append(tr("Endlosmodus: Eine AGI der Konkurrenz beendet dein Spiel nicht mehr."))
	elif bool(race.get("danger", false)):
		lines.append(tr("Achtung: Die Konkurrenz steht kurz vor der AGI!"))
	return "\n".join(lines)


func _rival_status_name(st: String) -> String:
	match st:
		"controlled":
			return tr("von dir kontrolliert")
		"absorbed":
			return tr("gehört dir")
	return tr("aktiv")


# ================================================================ Tabs

func _build_model_tab() -> void:
	_clear(tab_model)
	train_bar = null
	design_info = null
	license_box = null
	license_btn = null
	data_checks.clear()
	if not lab.training.is_empty():
		var trn: Dictionary = lab.training
		tab_model.add_child(_label(tr("Training: %s") % trn["design"]["name"], 22, C_ACCENT))
		train_label = _label("", 16)
		tab_model.add_child(train_label)
		train_bar = ProgressBar.new()
		train_bar.custom_minimum_size.y = 28
		tab_model.add_child(train_bar)
		var dz: Dictionary = trn["design"]
		var parts := []
		for k in D.FOCUS_KEYS:
			parts.append("%s %d" % [tr(D.FOCUS_NAMES[k]), int(dz["focus"][k])])
		var datas := []
		for did in dz["data"]:
			datas.append(tr(D.DATA[did]["name"]))
		var info := GridContainer.new()
		info.columns = 2
		info.add_theme_constant_override("h_separation", 16)
		info.add_theme_constant_override("v_separation", 6)
		for pair in [[tr("Architektur"), tr(lab.tech(dz["arch"])["name"])], [tr("Größe"), tr("%s Parameter") % _size_name(D.SIZES[int(dz["size_index"])])],
				[tr("Daten"), ", ".join(datas)], [tr("Fokus"), " · ".join(parts)], [tr("Evaluierung"), tr("%d Tage") % int(dz["eval_days"])],
				[tr("Leistung"), tr("%.2f× des heutigen Marktniveaus") % (float(trn["q"]) / lab.expected_quality())]]:
			info.add_child(_label(pair[0], 14, C_DIM))
			info.add_child(_wrap(pair[1], C_TEXT))
		tab_model.add_child(info)
		tab_model.add_child(_wrap(tr("Mehr GPUs oder Engineers beschleunigen das Training – neue GPUs zählen sofort. Währenddessen kannst du forschen, einstellen und ausbauen."), C_DIM))
		return
	if design_model_id != lab.next_model_id or not lab.techs.has(design["arch"]):
		var old_focus: Dictionary = design.get("focus", {})
		design = lab.default_design()
		if not old_focus.is_empty():
			design["focus"] = old_focus
		design_model_id = lab.next_model_id
	for id in design["data"].duplicate():
		if not lab.data_available(id):
			design["data"].erase(id)

	tab_model.add_child(_label(tr("Neues Modell entwerfen"), 22, C_ACCENT))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 10)
	tab_model.add_child(grid)

	grid.add_child(_label(tr("Name"), 15, C_DIM))
	var name_edit := LineEdit.new()
	name_edit.text = design["name"]
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_changed.connect(func(t): design["name"] = t if t.strip_edges() != "" else tr("Modell-%d") % lab.next_model_id)
	name_edit.text_submitted.connect(func(_t): _drop_focus())   # Enter: Tastenkürzel wieder frei
	grid.add_child(name_edit)

	grid.add_child(_label(tr("Architektur"), 15, C_DIM))
	var arch_opt := OptionButton.new()
	var archs: Array = lab.arch_list()
	for i in range(archs.size()):
		arch_opt.add_item(tr("%s  (Qualität ×%.2f, Effizienz ×%.2f)") % [tr(archs[i]["name"]), archs[i]["quality"], archs[i]["eff"]])
		arch_opt.set_item_tooltip(i, tr(archs[i]["desc"]))
		if archs[i]["id"] == design["arch"]:
			arch_opt.select(i)
	arch_opt.item_selected.connect(func(i): design["arch"] = archs[i]["id"]; _update_design_info(); _drop_focus.call_deferred())
	grid.add_child(arch_opt)

	grid.add_child(_label(tr("Größe"), 15, C_DIM))
	var size_opt := OptionButton.new()
	for i in range(D.SIZES.size()):
		size_opt.add_item(tr("%s Parameter") % _size_name(D.SIZES[i]))
	size_opt.select(int(design["size_index"]))
	size_opt.item_selected.connect(func(i): design["size_index"] = i; _update_design_info(); _drop_focus.call_deferred())
	grid.add_child(size_opt)

	grid.add_child(_label(tr("Daten"), 15, C_DIM))
	var data_box := VBoxContainer.new()
	data_checks.clear()
	for id in _available_data():
		var s: Dictionary = D.DATA[id]
		var cb := CheckBox.new()
		cb.text = _data_label(id)
		cb.tooltip_text = tr(s["desc"])
		data_checks[id] = cb
		cb.button_pressed = id in design["data"]
		cb.focus_mode = Control.FOCUS_NONE
		if id == "gray":
			cb.add_theme_color_override("font_color", C_BAD)
		cb.toggled.connect(func(on):
			if on and not id in design["data"]:
				design["data"].append(id)
			elif not on:
				design["data"].erase(id)
			_update_design_info())
		data_box.add_child(cb)
	grid.add_child(data_box)

	design["focus"] = lab.clamp_focus(design["focus"])
	grid.add_child(_label(tr("Fokus-Punkte"), 15, C_DIM))
	focus_info = _label("", 14, C_DIM)
	grid.add_child(focus_info)
	focus_sliders.clear()
	for k in D.FOCUS_KEYS:
		grid.add_child(_label(tr(D.FOCUS_NAMES[k]), 15, C_DIM))
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var s := HSlider.new()
		s.min_value = 0
		s.max_value = D.FOCUS_BUDGET
		s.step = 1
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.focus_mode = Control.FOCUS_NONE
		var l := _label("", 15)
		l.custom_minimum_size.x = 70
		row.add_child(s)
		row.add_child(l)
		grid.add_child(row)
		focus_sliders[k] = [s, l]
		s.value_changed.connect(_on_focus_slider.bind(k))
	_refresh_focus_ui()

	grid.add_child(_label(tr("Evaluierung"), 15, C_DIM))
	grid.add_child(_slider_row(0, 60, design["eval_days"], func(v): design["eval_days"] = int(v); _update_design_info(), tr(" Tage")))

	# Compute-Lizenz (Gesetz): einmal gebaut, _update_design_info blendet ein/aus und setzt den Preis
	license_box = VBoxContainer.new()
	license_box.add_theme_constant_override("separation", 6)
	license_box.visible = false
	license_box.add_child(_wrap(tr("Compute-Lizenz nötig: Ohne Lizenz dauert das Training so großer Modelle 25 % länger."), C_WARN))
	license_btn = _button("", _on_buy_license, tr("Einmalig – gilt danach für alle großen Trainingsläufe."))
	license_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	license_box.add_child(license_btn)
	tab_model.add_child(license_box)

	design_info = RichTextLabel.new()
	design_info.bbcode_enabled = true
	design_info.fit_content = true
	design_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_model.add_child(design_info)
	design_error = _label("", 15, C_BAD)
	tab_model.add_child(design_error)
	var start := _button(tr("Training starten"), _on_start_training, tr("Datenkosten werden sofort fällig. GPU-Miete läuft täglich."))
	start.custom_minimum_size = Vector2(220, 40)
	tab_model.add_child(start)
	_update_design_info()
	_fit_texts(tab_model)


func _update_design_info(clear_error := true) -> void:
	if design_info == null:
		return
	design_info_day = lab.day
	design_info_rev = lab.revision
	# Datenkosten hängen von der Modellgröße ab
	for id in data_checks:
		var cb = data_checks[id]   # untypisiert: is_instance_valid prüft erst, ob es noch lebt
		if is_instance_valid(cb):
			cb.text = _data_label(id)
	var ev: Dictionary = lab.evaluate_design(design)
	var t := ""
	var rel: float = ev["rel"]
	var rc := "#7be08f" if rel >= 1.2 else ("#ffc66b" if rel >= 0.9 else "#ff7a7a")
	t += tr("Leistung: [color=%s][b]%.2f×[/b][/color] des Marktniveaus  (Qualität %.0f, Markt erwartet %.0f)\n") % [rc, rel, ev["q"], lab.expected_quality()]
	if ev["train_days"] == INF:
		t += tr("[color=#ff7a7a]Keine GPUs – miete welche im Tab 'Compute'.[/color]\n")
	else:
		var tc := "#ff7a7a" if ev["train_days"] > 365.0 else "#e6e8ee"
		t += tr("Training: [color=%s]~%d Tage[/color] + %d Tage Evaluierung\n") % [tc, ceili(ev["train_days"]), int(design["eval_days"])]
	t += tr("Datenkosten: %s\n") % lab.fmt_money(ev["data_cost"])
	if lab.can_see_risk():
		t += tr("Risiko: [b]%.2f[/b]  (Ziel für eine sichere AGI: unter 1,0)\n") % ev["risk"]
	else:
		t += tr("Risiko: [color=#8a90a0]??? – stelle jemanden für Safety ein, um es zu sehen[/color]\n")
	if ev["legal"]:
		t += tr("[color=#ff7a7a]Achtung: Graue Daten können Klagen auslösen.[/color]\n")
	t += tr("[color=#8a90a0]Zeitgeist: %s. Welche Schwerpunkte gefragt sind, verraten dir die Kritiken.[/color]") % tr(String(lab.era()["name"]))
	if design["arch"] == "agents":
		t += tr("\n[color=#6fb6ff]AGI-Schwelle: Qualität %.0f mit Agenten-Architektur.[/color]") % lab.agi_q()
	design_info.text = t
	if license_box != null and is_instance_valid(license_box):
		var need: bool = lab.compute_license_needed(int(design["size_index"]))
		license_box.visible = need
		if need:
			var cost: float = lab.compute_license_cost()
			license_btn.text = tr("Compute-Lizenz kaufen (%s)") % lab.fmt_money(cost)
			license_btn.disabled = lab.money < cost
	if clear_error and design_error != null:
		design_error.text = ""


## Beschriftung einer Datenquelle mit den echten Kosten für die gewählte Größe
func _data_label(id: String) -> String:
	var c: float = lab.data_cost(id, int(design["size_index"]))
	return tr(String(D.DATA[id]["name"])) + ("  (%s)" % lab.fmt_money(c) if c > 0.0 else tr("  (gratis)"))


## Tastatur-Fokus abgeben (nach Auswahl in Listen / Enter im Namensfeld), damit Leertaste, Tab & Co. wieder wirken
func _drop_focus() -> void:
	if is_inside_tree():
		get_viewport().gui_release_focus()


## Mehr Punkte für einen Bereich nehmen automatisch vom stärksten anderen Bereich
func _on_focus_slider(v: float, k: String) -> void:
	if focus_lock:
		return
	design["focus"][k] = int(v)
	var over: int = lab.focus_spent(design["focus"]) - D.FOCUS_BUDGET
	while over > 0:
		var best := ""
		var best_v := 0
		for o in D.FOCUS_KEYS:
			if o != k and int(design["focus"][o]) > best_v:
				best = o
				best_v = int(design["focus"][o])
		if best == "":
			break
		design["focus"][best] = best_v - 1
		over -= 1
	_refresh_focus_ui()
	_update_design_info()


func _refresh_focus_ui() -> void:
	focus_lock = true
	for k in focus_sliders:
		var pair: Array = focus_sliders[k]
		pair[0].value = int(design["focus"][k])
		pair[1].text = "%d" % int(design["focus"][k])
	focus_lock = false
	var free: int = D.FOCUS_BUDGET - lab.focus_spent(design["focus"])
	if free == 0:
		focus_info.text = tr("Alle %d Punkte verteilt") % D.FOCUS_BUDGET
		focus_info.add_theme_color_override("font_color", C_GOOD)
	else:
		focus_info.text = tr("%d von %d Punkten frei – ungenutzte Punkte kosten Qualität") % [free, D.FOCUS_BUDGET]
		focus_info.add_theme_color_override("font_color", C_WARN)


func _on_buy_license() -> void:
	var err: String = lab.buy_compute_license()
	_show_error(err)
	if err == "":
		_update_design_info(false)


func _on_start_training() -> void:
	var err: String = lab.start_training(design)
	if err != "":
		design_error.text = err
		audio.play("error")
	else:
		audio.play("train")


func _build_team() -> void:
	_clear(tab_team)
	var o: Dictionary = lab.office_data()
	var full: bool = lab.staff.size() >= int(o["staff"])
	tab_team.add_child(_label(tr("%s  ·  %d/%d Plätze belegt") % [tr(o["name"]), lab.staff.size(), o["staff"]], 20, C_WARN if full else C_ACCENT))
	# Rollen-Übersicht
	var roles := HFlowContainer.new()
	roles.add_theme_constant_override("h_separation", 18)
	for r in D.ROLE_ORDER:
		var n := 0
		for p in lab.staff:
			if p["role"] == r:
				n += 1
		var rl := _label("%s: %d" % [tr(D.ROLES[r]["name"]), n], 15, D.ROLES[r]["color"])
		rl.tooltip_text = tr(D.ROLES[r]["desc"])
		rl.mouse_filter = Control.MOUSE_FILTER_STOP
		roles.add_child(rl)
	tab_team.add_child(roles)
	if lab.managed():
		tab_team.add_child(_label(tr("Management betreut das Team (%d Plätze): Urlaub und Gehaltswünsche laufen automatisch.") % lab.manager_capacity(), 14, C_GOOD))
	elif lab.managers().is_empty():
		tab_team.add_child(_label(tr("Kein Management: Urlaub und Gehaltswünsche regelst du selbst. Ab ~6 Leuten lohnt sich ein Manager."), 14, C_WARN))
	else:
		tab_team.add_child(_label(tr("Management überlastet (%d Plätze für %d Leute) – weiteren Manager einstellen.") % [lab.manager_capacity(), lab.staff.size()], 14, C_WARN))
	tab_team.add_child(_wrap(tr("Wirkung: Qualität ×%.2f · Training ×%.2f · Risiko −%d %% · Umsatz ×%.2f · %.1f FP/Tag · Gehälter %s/Tag") % [
		lab.team_quality(), lab.engineer_mult(), int(lab.safety_reduction() * 100), lab.sales_mult(), lab.rp_per_day(), lab.fmt_money(lab.daily_salaries())], C_DIM))
	if full and lab.office < D.OFFICES.size() - 1:
		var n2: Dictionary = D.OFFICES[lab.office + 1]
		tab_team.add_child(_label(tr("Büro voll – für mehr Leute umziehen: %s für %s (Haus-Symbol)") % [tr(n2["name"]), lab.fmt_money(n2["cost"])], 14, C_WARN))
	# Bewerbungen zuerst
	tab_team.add_child(HSeparator.new())
	tab_team.add_child(_label(tr("Bewerbungen"), 18))
	tab_team.add_child(_label(tr("Jeden Monat neu – bei höherem Ruf bessere Leute."), 13, C_DIM))
	for i in range(lab.candidates.size()):
		var c: Dictionary = lab.candidates[i]
		var row := _person_row(c)
		var b := _button(tr("Einstellen"), func(): _show_error(lab.hire(i)), tr("Einstellungsbonus: %s") % lab.fmt_money(float(c["salary"]) * 0.1))
		b.disabled = full
		row.add_child(b)
		tab_team.add_child(row)
	# Team
	tab_team.add_child(HSeparator.new())
	tab_team.add_child(_label(tr("Dein Team (%d)") % lab.staff.size(), 18))
	for i in range(lab.staff.size()):
		tab_team.add_child(_staff_row(i))


func _person_row(p: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var role: Dictionary = D.ROLES[p["role"]]
	var rl := _label(tr(role["name"]), 15, role["color"])
	rl.custom_minimum_size.x = 96
	rl.tooltip_text = tr(role["desc"])
	rl.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(rl)
	var nl := _label(p["name"], 15)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nl.clip_text = true
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nl.custom_minimum_size.x = 60
	nl.tooltip_text = p["name"]
	nl.mouse_filter = Control.MOUSE_FILTER_STOP
	var from_lab := str(p.get("from", ""))
	if from_lab == "":
		row.add_child(nl)
	else:
		# Abgeworben: kleines Abzeichen „von <Labor>“ unter dem Namen (gleiche Zeilenbreite)
		var nbox := VBoxContainer.new()
		nbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nbox.add_theme_constant_override("separation", 0)
		nbox.add_child(nl)
		var badge := PanelContainer.new()
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(C_GOLD, 0.16)
		bsb.border_color = C_GOLD
		bsb.set_border_width_all(1)
		bsb.set_corner_radius_all(4)
		bsb.content_margin_left = 5
		bsb.content_margin_right = 5
		badge.add_theme_stylebox_override("panel", bsb)
		badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		badge.tooltip_text = tr("Von %s abgeworben") % from_lab
		badge.mouse_filter = Control.MOUSE_FILTER_STOP
		badge.add_child(_label(tr("von %s") % from_lab, 11, C_GOLD))
		nbox.add_child(badge)
		row.add_child(nbox)
	var sk := ProgressBar.new()
	sk.max_value = 10
	sk.value = int(p["skill"])
	sk.show_percentage = false
	sk.custom_minimum_size = Vector2(64, 12)
	sk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sk.tooltip_text = tr("Können %d/10") % int(p["skill"])
	row.add_child(sk)
	var lv := _label("%d" % int(p["skill"]), 13, C_DIM)
	lv.custom_minimum_size.x = 18
	row.add_child(lv)
	var sl := _label(tr("%s/J.") % lab.fmt_money(p["salary"]), 15, C_DIM)
	sl.custom_minimum_size.x = 84
	sl.tooltip_text = tr("Jahresgehalt")
	sl.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(sl)
	return row


## Zeile für ein Teammitglied: Rolle · Name · Können · Energie · Stimmung · Gehalt · Urlaub · Entlassen
func _staff_row(i: int) -> HBoxContainer:
	var p: Dictionary = lab.staff[i]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var role: Dictionary = D.ROLES[p["role"]]
	var rl := _label(tr(role["name"]), 14, role["color"])
	rl.custom_minimum_size.x = 92
	rl.tooltip_text = tr(role["desc"])
	rl.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(rl)
	var nl := _label(p["name"], 14)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nl.clip_text = true
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nl.custom_minimum_size.x = 60
	nl.tooltip_text = p["name"]
	nl.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(nl)
	var sk := _label(tr("K%d") % int(p["skill"]), 13, C_DIM)
	sk.tooltip_text = tr("Können %d/10") % int(p["skill"])
	sk.mouse_filter = Control.MOUSE_FILTER_STOP
	sk.custom_minimum_size.x = 26
	row.add_child(sk)
	var vac := int(p.get("vacation", 0))
	var energy := float(p.get("energy", 100.0))
	var morale := float(p.get("morale", 70.0))
	if vac > 0:
		var vl := _label(tr("Urlaub · %d T.") % vac, 13, C_ACCENT)
		vl.custom_minimum_size.x = 78
		row.add_child(vl)
	else:
		var eb := ProgressBar.new()
		eb.max_value = 100
		eb.value = energy
		eb.show_percentage = false
		eb.custom_minimum_size = Vector2(54, 10)
		eb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		eb.tooltip_text = tr("Energie %d %%%s") % [int(energy), tr(" – braucht Urlaub!") if energy < 35.0 else ""]
		var fill := StyleBoxFlat.new()
		fill.bg_color = C_GOOD if energy >= 60.0 else (C_WARN if energy >= 35.0 else C_BAD)
		fill.set_corner_radius_all(3)
		eb.add_theme_stylebox_override("fill", fill)
		row.add_child(eb)
		var face := _icon_rect("emotes/" + ("emote_faceHappy" if morale >= 60.0 else ("emote_faceSad" if morale >= 35.0 else "emote_faceAngry")), 20)
		face.tooltip_text = tr("Stimmung %d %%%s") % [int(morale), tr(" – Kündigungsgefahr!") if morale < 25.0 else ""]
		face.mouse_filter = Control.MOUSE_FILTER_STOP
		row.add_child(face)
	var sl := _label(tr("%s/J.") % lab.fmt_money(p["salary"]), 13, C_DIM)
	sl.custom_minimum_size.x = 70
	sl.tooltip_text = tr("Jahresgehalt")
	sl.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(sl)
	var vb := _button(tr("Urlaub"), func(): _show_error(lab.send_vacation(i)), tr("In Urlaub schicken (%d Tage): Energie wieder voll, so lange keine Arbeit") % D.VACATION_DAYS)
	vb.add_theme_font_size_override("font_size", 12)
	vb.disabled = vac > 0
	if energy < 35.0 and vac == 0:
		vb.modulate = C_WARN
	vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(vb)
	if i > 0:
		var x := _icon_button("icons/cross", func(): lab.fire(i), tr("Entlassen – Abfindung: %s") % lab.fmt_money(float(p["salary"]) / 12.0), 22)
		x.modulate = Color(1, 1, 1, 0.45)
		x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(x)
	else:
		var sp := Control.new()
		sp.custom_minimum_size.x = 22
		row.add_child(sp)
	return row


func _build_compute() -> void:
	_clear(tab_compute)
	var gen: int = lab.gpu_gen_now()
	var cap: int = lab.office_data()["gpus"]
	var free: int = cap - lab.gpu_count()
	tab_compute.add_child(_label(tr("Rechenleistung: %s") % _short(lab.compute_power()), 22, C_ACCENT))
	if not lab.training.is_empty():
		tab_compute.add_child(_label(tr("Laufendes Training: noch ~%d Tage – mehr Leistung macht es schneller.") % ceili(lab.training_days_left()), 14, C_WARN))
	tab_compute.add_child(_label(tr("Büro-Plätze: %d/%d  (gemietet %d · gekauft %d)") % [lab.gpu_count(), cap, lab.rented_count(), lab.hw_count(lab.office_hw)], 15))
	tab_compute.add_child(_label(tr("Im Handel: GPU Gen %d mit Leistung %.0f – neue Generation alle 2 Jahre (doppelte Leistung).") % [gen, lab.gpu_power(gen)], 14, C_DIM))
	if lab.gpu_price_mult > 1.0:
		tab_compute.add_child(_label(tr("GPU-Knappheit! Miete und Kauf +80 %%  (noch %d Tage)") % lab.gpu_shortage_days, 15, C_BAD))
	# Mieten
	tab_compute.add_child(HSeparator.new())
	tab_compute.add_child(_label(tr("Mieten  ·  %s pro GPU und Tag") % lab.fmt_money(lab.gpu_cost(gen)), 17))
	tab_compute.add_child(_label(tr("Flexibel, kein Kapital nötig – auf Dauer aber teuer. Aktuell: %s/Tag") % lab.fmt_money(lab.daily_gpu_cost()), 13, C_DIM))
	tab_compute.add_child(_amount_row(tr("Mieten:"), [1, 5, 25, 100, 500], cap, free, func(n): _show_error(lab.rent_gpus(n)), "+"))
	if lab.rented_count() > 0:
		tab_compute.add_child(_amount_row(tr("Zurückgeben:"), [1, 5, 25, 100, 500], cap, lab.rented_count(), func(n): lab.return_gpus(n), "−"))
	# Kaufen
	tab_compute.add_child(HSeparator.new())
	var u: Dictionary = lab.hw_unit("market")
	tab_compute.add_child(_label(tr("Kaufen  ·  %s pro GPU, danach nur Strom (%s/Tag)") % [lab.fmt_money(u["price"]), lab.fmt_money(float(u["upkeep"]) * lab.office_power_mult())], 17))
	tab_compute.add_child(_label(tr("Lohnt sich nach ~%d Tagen gegenüber Miete. Nutzt sich ab – ab und zu warten.") % int(float(u["price"]) / maxf(1.0, lab.gpu_cost(gen) - float(u["upkeep"]) * lab.office_power_mult())), 13, C_DIM))
	tab_compute.add_child(_amount_row(tr("Kaufen:"), [1, 5, 25, 100, 500], cap, free, func(n): _show_error(lab.buy_office_hw("market", n)), "+"))
	if not lab.custom_chip.is_empty():
		var cu: Dictionary = lab.hw_unit("custom")
		tab_compute.add_child(_label(tr("Eigener Chip %s: Leistung %.0f für %s") % [cu["name"], cu["power"], lab.fmt_money(cu["price"])], 14, C_GOOD))
		tab_compute.add_child(_amount_row(tr("Kaufen:"), [1, 5, 25, 100, 500], cap, free, func(n): _show_error(lab.buy_office_hw("custom", n)), "+"))
	if lab.hw_count(lab.office_hw) > 0:
		var cond: float = lab.hw_avg_cond(lab.office_hw)
		tab_compute.add_child(_label(tr("Eigene Büro-GPUs: %d Stück · Zustand %d %%%s") % [lab.hw_count(lab.office_hw), int(cond), tr(" – Leistung sinkt!") if cond < 60.0 else ""], 15, C_BAD if cond < 60.0 else C_TEXT))
		for h in lab.office_hw:
			tab_compute.add_child(_label(tr("   %s: %d Stück · %d %% · Wiederverkauf je %s") % [h["name"], int(h["count"]), int(float(h.get("cond", 100.0))), lab.fmt_money(lab.hw_resale(h))], 13, C_DIM))
		var mrow := HFlowContainer.new()
		mrow.add_theme_constant_override("h_separation", 8)
		var mc: float = lab.hw_maint_cost(lab.office_hw)
		var mb := _button(tr("Warten: %s") % lab.fmt_money(mc), func(): _show_error(lab.maintain_office()), tr("Stellt den vollen Zustand wieder her. Mit Hardware-Labor automatisch und halb so teuer."))
		mb.disabled = mc < 1.0
		mrow.add_child(mb)
		tab_compute.add_child(mrow)
		tab_compute.add_child(_amount_row(tr("Verkaufen:"), [1, 5, 25, 100], cap, lab.hw_count(lab.office_hw), func(n): lab.sell_office_hw(n), "−"))
	# Strom
	tab_compute.add_child(HSeparator.new())
	tab_compute.add_child(_label(tr("Strom für eigene GPUs: %s/Tag  (Faktor ×%.2f)") % [lab.fmt_money(lab.daily_office_power()), lab.office_power_mult()], 17))
	var srow := HFlowContainer.new()
	srow.add_theme_constant_override("h_separation", 8)
	for uid in ["solar", "battery"]:
		var up: Dictionary = lab._find(D.OFFICE_UPGRADES, uid)
		if lab.office_upgrades.has(uid):
			srow.add_child(_label("✔ " + tr(up["name"]), 14, C_GOOD))
		elif lab.office >= int(up["min_office"]):
			var id: String = uid
			srow.add_child(_button("%s: %s" % [tr(up["name"]), lab.fmt_money(up["cost"])], func(): _show_error(lab.buy_office_upgrade(id)), tr(up["desc"])))
		else:
			srow.add_child(_label(tr("%s ab %s") % [tr(up["name"]), tr(D.OFFICES[int(up["min_office"])]["name"])], 14, C_DIM))
	tab_compute.add_child(srow)
	if not lab.datacenters.is_empty():
		tab_compute.add_child(_label(tr("Rechenzentren: Leistung %s, Kosten %s/Tag (verwalten unter „Ausbau“)") % [_short(lab.dc_total_power()), lab.fmt_money(lab.daily_dc_cost())], 14, C_ACCENT))
	else:
		tab_compute.add_child(_wrap(tr("Ab 2018: eigene Rechenzentren auf Grundstücken (Weltansicht oder „Ausbau“)."), C_DIM))


func _amount_row(title: String, amounts: Array, cap: int, avail: int, cb: Callable, sign: String) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_child(_label(title, 14))
	for n in amounts:
		if n <= cap:
			var nn: int = n
			var b := _button("%s%d" % [sign, n], func(): cb.call(nn))
			b.disabled = avail <= 0
			row.add_child(b)
	return row


func _build_research() -> void:
	_clear(tab_research)
	research_btns.clear()
	research_rp_label = _label("", 16)
	tab_research.add_child(research_rp_label)
	tab_research.add_child(_wrap(tr("Forschende erzeugen Punkte; Open-Weights-Modelle bringen Punkte aus der Community. Klick auf einen Knoten für Details."), C_DIM))
	# Spalten-Köpfe
	var cols := ["arch", "safety", "infra"]
	var col_names := {"arch": tr("Architektur"), "safety": tr("Sicherheit"), "infra": tr("Infrastruktur")}
	var col_colors := {"arch": C_ACCENT, "safety": C_GOOD, "infra": C_WARN}
	var head := HBoxContainer.new()
	for c in cols:
		var l := _label(col_names[c], 14, col_colors[c])
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		head.add_child(l)
	tab_research.add_child(head)
	# Zeilen nach Jahr
	var years := []
	for t in D.TECHS:
		if not int(t["year"]) in years:
			years.append(int(t["year"]))
	years.sort()
	var row_h := 74.0
	var tree := Control.new()
	tree.custom_minimum_size = Vector2(0, years.size() * row_h + 10)
	tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_research.add_child(tree)
	var nodes := {}   # id -> Button
	for t in D.TECHS:
		var id: String = t["id"]
		var state: String = lab.tech_state(id)
		var cost: float = lab.tech_cost(id)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.text = "%s\n%s" % [tr(t["name"]), tr("erforscht") if state == "done" else (tr("%d FP · ab %d") % [int(cost), t["year"]] if state == "future" else tr("%d FP") % int(cost))]
		b.add_theme_font_size_override("font_size", 13)
		b.tooltip_text = tr(t["desc"])
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(4)
		sb.set_border_width_all(2)
		var col: Color = col_colors[t["kind"]]
		match state:
			"done":
				sb.bg_color = col.darkened(0.6)
				sb.border_color = col
			"available":
				sb.bg_color = C_PANEL2
				sb.border_color = col if lab.rp >= cost else col.darkened(0.5)
			_:
				sb.bg_color = Color("15181e")
				sb.border_color = Color(1, 1, 1, 0.08)
				b.modulate = Color(1, 1, 1, 0.55)
		if research_sel == id:
			sb.border_color = Color.WHITE
			sb.set_border_width_all(3)
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(func(): research_sel = id; _build_research(); audio.play("click"))
		tree.add_child(b)
		nodes[id] = b
		if state == "available":
			research_btns.append({"btn": b, "cost": cost, "tree": true})
	var layout := func():
		var w := tree.size.x / 3.0
		for t in D.TECHS:
			var b: Button = nodes[t["id"]]
			var ci := cols.find(t["kind"])
			var ri := years.find(int(t["year"]))
			b.size = Vector2(w - 16.0, row_h - 18.0)
			b.position = Vector2(ci * w + 8.0, ri * row_h + 6.0)
		tree.queue_redraw()
	tree.resized.connect(layout)
	tree.draw.connect(func():
		for t in D.TECHS:
			if t["req"] == "" or not nodes.has(t["req"]):
				continue
			var a: Button = nodes[t["req"]]
			var b: Button = nodes[t["id"]]
			var done: bool = lab.techs.has(t["req"])
			var c := Color(1, 1, 1, 0.35) if done else Color(1, 1, 1, 0.12)
			var p0 := a.position + Vector2(a.size.x / 2.0, a.size.y)
			var p1 := b.position + Vector2(b.size.x / 2.0, 0)
			var mid := (p0.y + p1.y) / 2.0
			tree.draw_polyline(PackedVector2Array([p0, Vector2(p0.x, mid), Vector2(p1.x, mid), p1]), c, 2.0, true))
	layout.call_deferred()
	# Details zum gewählten Knoten
	if research_sel == "" or lab.tech(research_sel).is_empty():
		for t in D.TECHS:
			if lab.tech_state(t["id"]) == "available":
				research_sel = t["id"]
				break
	if research_sel != "":
		var t: Dictionary = lab.tech(research_sel)
		var st: String = lab.tech_state(research_sel)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", _hud_style(Color("15181e"), 8))
		var v := VBoxContainer.new()
		p.add_child(v)
		v.add_child(_label("%s  ·  %s" % [tr(t["name"]), col_names[t["kind"]]], 18, col_colors[t["kind"]]))
		v.add_child(_wrap(tr(t["desc"]), C_TEXT))
		if t["kind"] == "arch":
			v.add_child(_label(tr("Qualität ×%.2f · Trainings-Effizienz ×%.2f") % [t["quality"], t["eff"]], 14, C_DIM))
		match st:
			"done":
				v.add_child(_label(tr("Bereits erforscht."), 14, C_GOOD))
			"future":
				v.add_child(_label(tr("Verfügbar ab %d.") % t["year"], 14, C_DIM))
			"locked":
				v.add_child(_label(tr("Braucht zuerst: %s") % tr(lab.tech(t["req"])["name"]), 14, C_WARN))
			_:
				var rid: String = research_sel
				var rcost: float = lab.tech_cost(rid)
				var b := _button(tr("Erforschen: %d FP") % int(rcost), func(): _show_error(lab.research(rid)))
				research_btns.append({"btn": b, "cost": rcost})
				v.add_child(b)
		tab_research.add_child(p)
	_fit_texts(tab_research)


func _build_products() -> void:
	_clear(tab_products)
	product_labels.clear()
	tab_products.add_child(_label(tr("Modelle & Produkte"), 22, C_ACCENT))
	var risk_text: String = (tr("Gesamtrisiko deiner veröffentlichten Modelle: %.2f  (Open Weights zählen doppelt)") % lab.hidden_risk()) if lab.can_see_risk() else tr("Gesamtrisiko: ???  (Safety-Team nötig)")
	tab_products.add_child(_label(risk_text, 15, C_DIM))
	var race: Dictionary = lab.agi_race()
	var leader_txt := tr("keine aktive Konkurrenz mehr")
	if str(race.get("rival_name", "")) != "":
		leader_txt = tr("Bestwert der Konkurrenz (%s): Qualität %.0f") % [str(race.get("rival_name", "")), float(race.get("rival_q", 0.0))]
	tab_products.add_child(_label(tr("API-Umsatz gesamt: %s/Tag  ·  %s") % [lab.fmt_money(lab.api_revenue()), leader_txt], 15, C_DIM))
	if lab.models.is_empty():
		tab_products.add_child(_label(tr("Noch keine Modelle. Entwirf dein erstes über die Zielscheibe (Modell)."), 15, C_DIM))
	var status_names := {"ready": tr("bereit"), "paper": tr("Paper"), "api": tr("API"), "open": tr("Open Weights"), "withdrawn": tr("zurückgezogen")}
	var withdrawn_shown := 0
	var withdrawn_hidden := 0
	for i in range(lab.models.size() - 1, -1, -1):
		var m: Dictionary = lab.models[i]
		if m["status"] == "withdrawn":
			withdrawn_shown += 1
			if withdrawn_shown > 3:
				withdrawn_hidden += 1
				continue
		tab_products.add_child(_model_card(m, status_names))
	if withdrawn_hidden > 0:
		tab_products.add_child(_label(tr("+ %d ältere zurückgezogene Modelle") % withdrawn_hidden, 14, C_DIM))


## Karte für ein Modell: Kopfzeile, Kennzahlen, Aktionen (brechen um, passt immer in die Leiste)
func _model_card(m: Dictionary, status_names: Dictionary) -> PanelContainer:
	var active: bool = m["status"] in ["ready", "api", "open"]
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("15181e")
	sb.border_color = C_ACCENT.darkened(0.3) if m["status"] == "api" else (C_WARN if m["status"] == "ready" else C_PANEL2)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(8)
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var nl := _label(m["name"], 16, C_TEXT if active else C_DIM)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nl.clip_text = true
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(nl)
	h.add_child(_label(status_names.get(m["status"], m["status"]), 14, C_ACCENT if active else C_DIM))
	var r := float(m["rating"])
	h.add_child(_label(("%.1f/10" % r) if r > 0.0 else "–", 15, C_GOOD if r >= 7.0 else (C_WARN if r >= 4.0 else (C_BAD if r > 0.0 else C_DIM))))
	v.add_child(h)
	var facts := "%s · %s" % [tr(lab.tech(m["arch"])["name"]), _size_name(D.SIZES[int(m["size_index"])])]
	if lab.can_see_risk():
		facts += tr(" · Risiko %.2f") % m["risk"]
	v.add_child(_label(facts, 13, C_BAD if lab.can_see_risk() and float(m["risk"]) >= 1.0 else C_DIM))
	var id: int = int(m["id"])
	if m["status"] == "api":
		var rev := _label("", 14, C_GOOD)
		product_labels.append({"label": rev, "id": id})
		v.add_child(rev)
	var act := HFlowContainer.new()
	act.add_theme_constant_override("h_separation", 6)
	act.add_theme_constant_override("v_separation", 4)
	match m["status"]:
		"ready":
			act.add_child(_button(tr("Paper"), func(): _release(id, "paper"), tr("Ruf + Forschungszuschuss, kein Umsatz")))
			act.add_child(_button(tr("API"), func(): _release(id, "api"), tr("Täglicher Umsatz über Nutzer")))
			act.add_child(_button(tr("Open Weights"), func(): _release(id, "open"), tr("Viel Ruf und FP, doppeltes Risiko")))
		"api":
			if int(m.get("ad_until", 0)) > lab.day:
				act.add_child(_label(tr("Werbung läuft noch %d Tage") % (int(m["ad_until"]) - lab.day), 13, C_WARN))
			else:
				for ad in D.ADS:
					var adid: String = ad["id"]
					act.add_child(_button("%s · %s" % [tr("Online-Werbung") if adid == "online" else tr("Kampagne"), lab.fmt_money(lab.ad_cost(adid))], func(): _show_error(lab.start_campaign(id, adid)),
						tr("%s: +%d %% Nutzer-Potenzial für %d Tage") % [tr(ad["name"]), int(float(ad["boost"]) * 100), ad["days"]]))
			act.add_child(_button(tr("Zurückziehen"), func(): lab.withdraw_model(id), tr("Kein Umsatz mehr, aber auch kein Risiko mehr.")))
	if act.get_child_count() > 0:
		v.add_child(act)
	else:
		act.free()
	return p


func _release(id: int, kind: String) -> void:
	# Release-Dialog dieses Modells aus der Warteschlange entfernen, falls offen
	for ev in lab.event_queue.duplicate():
		if ev["id"] == "model_ready" and int(ev["data"]["model"]) == id:
			lab.event_queue.erase(ev)
	var rep: Dictionary = lab.release_model(id, kind)
	if not rep.is_empty():
		lab.push_report(rep)


func _build_infra() -> void:
	_clear(tab_infra)
	chip_bar = null
	# ---- Büros
	tab_infra.add_child(_label(tr("Büros"), 22, C_ACCENT))
	tab_infra.add_child(_wrap(tr("Größere Büros bieten Platz für mehr Personen und gemietete GPUs. Du kannst Stufen überspringen."), C_DIM))
	for i in range(D.OFFICES.size()):
		var o: Dictionary = D.OFFICES[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var col := C_GOOD if i == lab.office else (C_DIM if i < lab.office else C_TEXT)
		v.add_child(_label(tr("%s  ·  %d Personen  ·  %d GPUs") % [tr(o["name"]), o["staff"], o["gpus"]], 16, col))
		v.add_child(_wrap(tr(o["desc"]), C_DIM))
		row.add_child(v)
		if i == lab.office:
			row.add_child(_label(tr("aktuell"), 15, C_GOOD))
		elif i < lab.office:
			row.add_child(_label("—", 15, C_DIM))
		else:
			var idx := i
			row.add_child(_button(tr("Kaufen: %s") % lab.fmt_money(o["cost"]), func(): _show_error(lab.buy_office(idx))))
		tab_infra.add_child(row)

	# ---- Büro-Upgrades
	tab_infra.add_child(HSeparator.new())
	tab_infra.add_child(_label(tr("Büro-Ausstattung"), 22, C_ACCENT))
	for u in D.OFFICE_UPGRADES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var owned: bool = lab.office_upgrades.has(u["id"])
		v.add_child(_label(tr(u["name"]), 16, C_GOOD if owned else C_TEXT))
		v.add_child(_wrap(tr(u["desc"]), C_DIM))
		row.add_child(v)
		if owned:
			row.add_child(_label(tr("vorhanden"), 15, C_GOOD))
		elif lab.office < int(u["min_office"]):
			row.add_child(_label(tr("ab %s") % tr(D.OFFICES[int(u["min_office"])]["name"]), 15, C_DIM))
		else:
			var id: String = u["id"]
			row.add_child(_button(tr("Kaufen: %s") % lab.fmt_money(u["cost"]), func(): _show_error(lab.buy_office_upgrade(id))))
		tab_infra.add_child(row)

	# ---- Grundstücke & Rechenzentren
	tab_infra.add_child(HSeparator.new())
	tab_infra.add_child(_label(tr("Grundstücke & Rechenzentren"), 22, C_ACCENT))
	tab_infra.add_child(_wrap(tr("Kaufe ein Grundstück (auch per Klick in der Weltansicht) und baue darauf ein Rechenzentrum oder die Chipfabrik. Die Gegend bestimmt Strompreis und Baukosten. Hardware im Rechenzentrum kostet einmalig ~%d Tage Miete, danach nur Strom (%d %% der Miete × Gegend).") % [int(D.BUY_DAYS), int(D.UPKEEP_SHARE * 100)], C_DIM))
	for pl in D.PLOTS:
		if lab.plot_state(pl["id"]) != "dc":
			tab_infra.add_child(_plot_box(pl["id"], false))
	for i in range(lab.datacenters.size()):
		tab_infra.add_child(_dc_panel(i))

	# ---- Chips
	tab_infra.add_child(HSeparator.new())
	tab_infra.add_child(_label(tr("Eigene Chips"), 22, C_ACCENT))
	if not lab.techs.has("chipdesign"):
		tab_infra.add_child(_wrap(tr("Erforsche 'Eigenes Chip-Design' (ab %d), um eigene KI-Beschleuniger zu entwickeln. Sie sind %.1f× so stark wie die aktuelle Markt-GPU und kosten nur %d %% davon.") % [_tech_year("chipdesign"), D.CHIP_POWER, int(D.CHIP_PRICE * 100)], C_DIM))
	else:
		if lab.custom_chip.is_empty():
			tab_infra.add_child(_label(tr("Noch kein eigener Chip."), 15, C_DIM))
		else:
			var u: Dictionary = lab.hw_unit("custom")
			tab_infra.add_child(_label(tr("Aktueller Chip: %s  ·  Leistung %.0f  ·  Preis %s  (Markt-GPU: Leistung %.0f, %s)") % [
				u["name"], u["power"], lab.fmt_money(u["price"]), lab.gpu_power(lab.gpu_gen_now()), lab.fmt_money(lab.hw_unit("market")["price"])], 15))
		if lab.chip_project.is_empty():
			tab_infra.add_child(_button(tr("Chip-Projekt NG-%d starten: %s  (~%d Tage)") % [lab.chip_version + 1, lab.fmt_money(lab.chip_project_cost()), ceili(lab.chip_project_days())],
				func(): _show_error(lab.start_chip_project()), tr("Engineering beschleunigt die Entwicklung. Der Chip basiert auf der GPU-Generation bei Fertigstellung.")))
		else:
			tab_infra.add_child(_label(tr("Entwicklung NG-%d läuft …") % int(lab.chip_project["version"]), 15))
			chip_bar = ProgressBar.new()
			chip_bar.custom_minimum_size.y = 22
			tab_infra.add_child(chip_bar)
		if lab.has_fab:
			tab_infra.add_child(_label(tr("Eigene Chipfabrik in Betrieb: Chips halb so teuer, keine Lieferengpässe."), 15, C_GOOD))
		elif lab.techs.has("fab"):
			tab_infra.add_child(_label(tr("Chipfabrik (%s): auf einem eigenen leeren Grundstück bauen – oben unter „Grundstücke“ oder per Klick in der Weltansicht.") % lab.fmt_money(D.FAB_COST * lab.inflation()), 15, C_WARN))
		else:
			tab_infra.add_child(_label(tr("Erforsche 'Chip-Fertigung' (ab %d) für eine eigene Fabrik.") % _tech_year("fab"), 15, C_DIM))


## Jahr, ab dem eine Technik erforschbar ist (aus data.gd statt fest im Text)
func _tech_year(id: String) -> int:
	var t: Dictionary = lab.tech(id)
	return int(t.get("year", D.START_YEAR))


## Grundstück mit allen passenden Aktionen (für Ausbau-Tab und Klick-Popup)
func _plot_box(id: String, big: bool) -> Control:
	var pl: Dictionary = lab.plot(id)
	var loc: Dictionary = lab._find(D.LOCATIONS, pl["loc"])
	var st: String = lab.plot_state(id)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	var state_txt: String = {"locked": tr("ab %d im Angebot") % pl["year"], "for_sale": tr("zu verkaufen"), "empty": tr("dein Grundstück (leer)"), "dc": tr("Rechenzentrum"), "fab": tr("Chipfabrik"), "plant": tr("Kraftwerk")}[st]
	v.add_child(_label("%s  ·  %s" % [tr(pl["name"]), state_txt], 20 if big else 16, C_ACCENT if st in ["empty", "dc", "fab"] else C_TEXT))
	v.add_child(_label(tr("%s  ·  Strom ×%.2f  ·  Baukosten ×%.1f") % [tr(loc["name"]), loc["power"], loc["build"]], 14, C_DIM))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	match st:
		"for_sale":
			row.add_child(_button(tr("Kaufen: %s") % lab.fmt_money(lab.plot_price(id)), func(): _plot_action(lab.buy_plot(id))))
		"empty":
			for t in D.DATACENTERS:
				if lab.year() >= int(t["year"]):
					var tid: String = t["id"]
					row.add_child(_button(tr("%s bauen: %s") % [tr(t["name"]), lab.fmt_money(lab.dc_build_cost(tid, id))], func(): _plot_action(lab.build_datacenter(tid, id)), tr("%s · %d Plätze") % [tr(t["desc"]), t["slots"]]))
			for pt in D.PLANTS:
				if lab.year() >= int(pt["year"]):
					var ptid: String = pt["id"]
					row.add_child(_button(tr("%s bauen: %s") % [tr(pt["name"]), lab.fmt_money(float(pt["cost"]) * lab.inflation())], func(): _plot_action(lab.build_plant(ptid, id)),
						tr("%s Liefert Strom im Wert von ~%s/Tag.") % [tr(pt["desc"]), lab.fmt_money(float(pt["output"]) * lab.inflation())]))
			if lab.techs.has("fab") and not lab.has_fab:
				row.add_child(_button(tr("Chipfabrik bauen: %s") % lab.fmt_money(D.FAB_COST * lab.inflation()), func(): _plot_action(lab.build_fab(id))))
			if row.get_child_count() == 0:
				row.add_child(_label(tr("Bauen ab 2018 (Rechenzentrum) bzw. mit Forschung „Chip-Fertigung“ (Fabrik)."), 14, C_DIM))
		"dc":
			row.add_child(_button(tr("Rechenzentrum verwalten"), func(): _close_plot_popup(); _open_tab(5)))
		"fab":
			row.add_child(_label(tr("Chips halb so teuer, keine Lieferengpässe."), 14, C_GOOD))
		"plant":
			row.add_child(_label(tr("Liefert Strom – eigene Kraftwerke gesamt: %s/Tag.") % lab.fmt_money(lab.energy_output()), 14, C_GOOD))
	if row.get_child_count() > 0:
		v.add_child(row)
	else:
		row.free()
	if big:
		return v
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("15181e")
	sb.border_color = C_PANEL2
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(v)
	return p


func _plot_action(err: String) -> void:
	_show_error(err)
	if err == "":
		_close_plot_popup()


func _close_plot_popup() -> void:
	if plot_popup != null:
		plot_popup.hide()


## Klick auf den Boden: Grundstück → Menü, eigenes Labor → ins Büro, Konkurrenz-Turm → Firmen
func _on_ground_click(pos: Vector3) -> void:
	if office_view.mode != "world" or modal.visible:
		return
	var id: String = office_view.plot_at(pos)
	if id != "":
		audio.play("open")
		if plot_popup == null:
			plot_popup = PopupPanel.new()
			plot_popup.add_theme_stylebox_override("panel", _hud_style(Color(0.09, 0.1, 0.13, 0.97), 10))
			add_child(plot_popup)
		for c in plot_popup.get_children():
			plot_popup.remove_child(c)
			c.queue_free()
		var box := _plot_box(id, true)
		box.custom_minimum_size.x = 460
		plot_popup.add_child(box)
		var mp: Vector2 = get_viewport().get_mouse_position()
		if gamepad != null and gamepad.pad_mode:   # Controller: Menü am Fadenkreuz statt am (ruhenden) Mauszeiger
			mp = office_view.reticle_pos()
		plot_popup.popup(Rect2i(Vector2i(mp + Vector2(16, 16)), Vector2i(480, 10)))
	elif pos.distance_to(office_view.LAB_POS) < 2.2:
		_toggle_world()
	elif office_view.rival_at(pos) != "":
		# Konkurrenz-Turm → Firmen-Seite (ist sie schon offen: nur auffrischen statt schließen)
		if drawer.visible and tabs.current_tab == 9:
			_build_market()
		else:
			_open_tab(9)


func _dc_panel(i: int) -> PanelContainer:
	var dc: Dictionary = lab.datacenters[i]
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("15181e")
	sb.border_color = C_PANEL2
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var plot_name: String = tr(str(lab.plot(String(dc.get("plot", ""))).get("name", "")))
	v.add_child(_label("%s  ·  %s%s" % [tr(lab.dc_type(dc)["name"]), tr(lab.dc_loc(dc)["name"]), ("  ·  " + plot_name) if plot_name != "" else ""], 17, C_ACCENT))
	v.add_child(_label(tr("Belegt %d/%d  ·  Leistung %.0f  ·  Kosten %s/Tag") % [lab.dc_used(dc), lab.dc_slots(dc), lab.dc_power(dc), lab.fmt_money(lab.dc_daily_cost(dc))], 15))
	for h in dc["hw"]:
		v.add_child(_label(tr("   %s: %d Stück (je %.0f Leistung)") % [h["name"], int(h["count"]), h["power"]], 14, C_DIM))
	var kinds := ["market"]
	if not lab.custom_chip.is_empty():
		kinds.append("custom")
	for kind in kinds:
		var u: Dictionary = lab.hw_unit(kind)
		var row := HFlowContainer.new()
		row.add_child(_label(tr("Kaufen %s (%s/Stück):") % [u["name"], lab.fmt_money(u["price"])], 15))
		for n in [10, 100, 1000, 10000]:
			if n <= lab.dc_slots(dc):
				var k: String = kind
				var nn: int = n
				row.add_child(_button("+%d" % n, func(): _show_error(lab.buy_hardware(i, k, nn)), tr("Kostet %s") % lab.fmt_money(float(u["price"]) * n)))
		v.add_child(row)
	var scrap := HFlowContainer.new()
	scrap.add_child(_label(tr("Verschrotten (schwächste zuerst):"), 15))
	for n in [10, 100, 1000]:
		var nn: int = n
		scrap.add_child(_button("−%d" % n, func(): lab.scrap_hardware(i, nn)))
	v.add_child(scrap)
	var ups := HFlowContainer.new()
	ups.add_theme_constant_override("h_separation", 8)
	ups.add_theme_constant_override("v_separation", 6)
	for u in D.DC_UPGRADES:
		if dc["upgrades"].has(u["id"]):
			ups.add_child(_label("✔ " + tr(u["name"]), 14, C_GOOD))
		else:
			var id: String = u["id"]
			ups.add_child(_button("%s: %s" % [tr(u["name"]), lab.fmt_money(lab.dc_upgrade_cost(dc, id))], func(): _show_error(lab.buy_dc_upgrade(i, id)), tr(u["desc"])))
	v.add_child(ups)
	return p


func _build_market() -> void:
	_clear(tab_market)
	market_day = lab.day
	lab._init_companies()
	tab_market.add_child(_label(tr("Dein Labor: ~%s wert · du hältst %.1f %%") % [lab.fmt_money(lab.valuation()), lab.equity], 20, C_ACCENT))
	var ir := HFlowContainer.new()
	ir.add_theme_constant_override("h_separation", 8)
	if int(lab.flags.get("roadshow_until", 0)) > lab.day:
		ir.add_child(_label(tr("Roadshow läuft – Angebot in %d Tagen.") % (int(lab.flags["roadshow_until"]) - lab.day), 14, C_WARN))
	else:
		ir.add_child(_button(tr("Investoren suchen (Roadshow): %s") % lab.fmt_money(D.ROADSHOW_COST * lab.inflation()), func(): _show_error(lab.start_roadshow()),
			tr("%d Tage Präsentationen, danach ein Angebot je nach Firmenwert und Ruf (10 %% Anteile).") % D.ROADSHOW_DAYS))
	tab_market.add_child(ir)
	var div: float = lab.daily_dividends()
	tab_market.add_child(_label(tr("Dividenden: %s/Tag · Rabatte: GPU-Kauf −%d %% · Miete −%d %% · Strom −%d %% · Werbung −%d %%") % [
		lab.fmt_money(div), int(lab.chip_discount() * 100), int(lab.cloud_discount() * 100), int(lab.energy_discount() * 100), int(lab.media_discount() * 100)], 14, C_DIM))
	tab_market.add_child(HSeparator.new())
	var kinds := {"ai": tr("KI-Labor"), "chip": tr("Chips"), "cloud": tr("Cloud"), "energy": tr("Energie"), "media": tr("Medien")}
	var kind_col := {"ai": C_BAD, "chip": C_WARN, "cloud": C_ACCENT, "energy": C_GOOD, "media": Color("d58cf0")}
	for c in D.COMPANIES:
		var id: String = c["id"]
		var st: float = lab.stake(id)
		var p := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("15181e")
		sb.border_color = kind_col[c["kind"]] if st > 0.0 else C_PANEL2
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(8)
		p.add_theme_stylebox_override("panel", sb)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 3)
		p.add_child(v)
		var h := HBoxContainer.new()
		var nl := _label(c["name"], 16)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nl)
		h.add_child(_label(kinds[c["kind"]], 13, kind_col[c["kind"]]))
		v.add_child(h)
		v.add_child(_wrap(tr(c["desc"]), C_DIM))
		# KI-Labore: live aus dem Konkurrenz-Rennen (Charakter, bestes Modell, Status, Skandal)
		var rinfo: Dictionary = {}
		if c["kind"] == "ai":
			rinfo = lab.rival_info(id)
		if not rinfo.is_empty():
			var rcol: Color = rinfo.get("color", C_BAD)
			var rst: String = lab.rival_status(id)
			v.add_child(_wrap(tr(str(rinfo.get("desc", ""))), rcol))
			var until: int = int(rinfo.get("scandal_until", 0))
			var rline: String = tr("Bestes Modell: Qualität %.0f · %d Modelle · %s") % [float(rinfo.get("best_q", 0.0)), int(rinfo.get("count", 0)), _rival_status_name(rst)]
			if until > lab.day:
				rline += tr(" · Skandal (noch %d Tage)") % (until - int(lab.day))
			v.add_child(_label(rline, 14, C_WARN if until > lab.day else C_TEXT))
		var info := tr("Wert %s · dein Anteil %d %%") % [lab.fmt_money(lab.company_value(id)), int(st)]
		if st > 0.0:
			info += tr(" · Dividende %s/Tag") % lab.fmt_money(lab.company_value(id) * float(c["yield"]) / 365.0 * st / 100.0)
		if c["kind"] == "ai" and lab.controls(id):
			info += " · " + (tr("kontrolliert") if id == "helix" else tr("übernommen"))
		v.add_child(_label(info, 14, C_GOOD if st > 0.0 else C_TEXT))
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 8)
		var bb := _button("+%d %%: %s" % [int(D.STAKE_STEP), lab.fmt_money(lab.stake_buy_price(id))], func(): _show_error(lab.buy_stake(id)))
		bb.disabled = st >= 100.0
		row.add_child(bb)
		if st > 0.0:
			row.add_child(_button("−%d %%: +%s" % [int(D.STAKE_STEP), lab.fmt_money(lab.stake_sell_price(id))], func(): _show_error(lab.sell_stake(id))))
		if st < 100.0:
			var nb := _button(tr("Übernahme verhandeln") if lab.negotiation(id).get("reserve", 0.0) == 0.0 else tr("Verhandlung fortsetzen"), func(): _open_negotiation(id),
				tr("Komplett kaufen – Preis verhandeln, mit Bargeld und/oder eigenen Anteilen."))
			if lab.can_negotiate(id) != "":
				nb.disabled = true
				nb.tooltip_text = lab.can_negotiate(id)
			nb.modulate = C_WARN
			row.add_child(nb)
		if not rinfo.is_empty():
			var hh_err: String = lab.can_headhunt(id)
			var hb := _button(tr("Talent abwerben (%s)") % lab.fmt_money(lab.headhunt_cost(id)), func(): _on_headhunt(id),
				tr("Ein Spitzentalent dieses Labors bewirbt sich bei dir (erste Bewerbung im Team, höheres Gehalt). Bremst die Konkurrenz etwas."))
			if hh_err != "":
				hb.disabled = true
				hb.tooltip_text = hh_err
			row.add_child(hb)
		v.add_child(row)
		tab_market.add_child(p)


	_fit_texts(tab_market)


## Talent bei der Konkurrenz abwerben: erscheint als erste Bewerbung im Team-Bereich
## (die Simulation meldet es als Neuigkeit → Toast kommt von dort)
func _on_headhunt(id: String) -> void:
	_show_error(lab.headhunt(id))


## Verhandlungsfenster für eine Komplettübernahme
func _open_negotiation(id: String, reply := {}) -> void:
	var final: bool = not reply.is_empty() and reply.get("result", "") in ["accept", "walkaway"]
	if not final:
		var err: String = lab.start_negotiation(id)
		if err != "":
			_show_error(err)
			return
	if nego_popup == null:
		nego_popup = PopupPanel.new()
		nego_popup.add_theme_stylebox_override("panel", _hud_style(Color(0.09, 0.1, 0.13, 0.98), 10))
		add_child(nego_popup)
	for c in nego_popup.get_children():
		nego_popup.remove_child(c)
		c.queue_free()
	var c: Dictionary = lab.company(id)
	var n: Dictionary = lab.negotiation(id)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size.x = 560
	nego_popup.add_child(v)
	v.add_child(_label(tr("Übernahme: %s") % c["name"], 22, C_ACCENT))
	v.add_child(_label(tr("Firmenwert %s · du hältst %d %% · offener Rest %s") % [lab.fmt_money(lab.company_value(id)), int(lab.stake(id)), lab.fmt_money(lab.remaining_value(id))], 14, C_DIM))
	# Geduld als Symbole
	var ph := HBoxContainer.new()
	ph.add_child(_label(tr("Geduld der Gegenseite:"), 14))
	for i in range(3):
		var ic := _icon_rect("emotes/emote_heart", 22)
		if i >= int(n.get("patience", 0)):
			ic.modulate = Color(1, 1, 1, 0.25)
		ph.add_child(ic)
	v.add_child(ph)
	if not reply.is_empty():
		var col: Color = {"accept": C_GOOD, "counter": C_WARN, "insulted": C_BAD, "walkaway": C_BAD}.get(reply["result"], C_TEXT)
		v.add_child(_wrap(reply["text"], col))
		if reply["result"] in ["accept", "walkaway"]:
			var cl := _button(tr("Schließen"), func(): nego_popup.hide(); built_rev = -1; _build_market())
			cl.custom_minimum_size.y = 40
			v.add_child(cl)
			_popup_center(nego_popup)
			return
	else:
		v.add_child(_wrap(tr("Mach ein Angebot. Zu wenig verärgert die Gegenseite (−2 Geduld), knapp daneben bringt ein Gegenangebot (−1 Geduld). Eigene Anteile werden mit Abschlag bewertet."), C_DIM))
	# Angebot zusammenstellen
	# Vorschlag: knapp unter dem Gegenangebot – gibt es noch keins (counter 0), den offenen Rest + 10 %
	var counter: float = float(n.get("counter", 0.0))
	var rest: float = lab.remaining_value(id)
	var base_cash: float = counter * 0.92 if counter > 0.0 else rest * 1.1
	var start_cash: float = clampf(base_cash, 0.0, maxf(0.0, float(lab.money)))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	v.add_child(g)
	g.add_child(_label(tr("Bargeld"), 14, C_DIM))
	var cs := HSlider.new()
	cs.min_value = 0
	cs.max_value = maxf(1.0, lab.money)
	cs.step = maxf(1.0, lab.money / 200.0)
	cs.value = start_cash
	cs.custom_minimum_size.x = 300
	g.add_child(cs)
	var cl := _label("", 14)
	cl.custom_minimum_size.x = 120
	g.add_child(cl)
	g.add_child(_label(tr("Eigene Anteile"), 14, C_DIM))
	var ss := HSlider.new()
	ss.min_value = 0
	ss.max_value = maxf(0.0, lab.max_stock_offer())
	ss.step = 0.5
	ss.editable = lab.max_stock_offer() > 0.0
	ss.custom_minimum_size.x = 300
	g.add_child(ss)
	var sl := _label("", 14)
	g.add_child(sl)
	var total := _label("", 16, C_ACCENT)
	v.add_child(total)
	var upd := func(_x = 0.0):
		cl.text = lab.fmt_money(cs.value)
		sl.text = "%.1f %% (~%s)" % [ss.value, lab.fmt_money(lab.valuation() * ss.value / 100.0 * 0.85)]
		total.text = tr("Angebot gesamt: %s") % lab.fmt_money(lab.offer_worth(cs.value, ss.value))
	cs.value_changed.connect(upd)
	ss.value_changed.connect(upd)
	upd.call()
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_child(_button(tr("Angebot senden"), func():
		var r: Dictionary = lab.make_offer(id, cs.value, ss.value)
		audio.play("confirm" if r["result"] == "accept" else ("error" if r["result"] in ["insulted", "walkaway", "error"] else "click"))
		if r["result"] == "error":
			_show_error(r["text"])
			return
		_open_negotiation(id, r)))
	if float(n.get("counter", 0.0)) > 0.0:
		var cb := _button(tr("Gegenangebot annehmen: %s") % lab.fmt_money(n["counter"]), func():
			var r: Dictionary = lab.accept_counter(id)
			if r["result"] == "error":
				_show_error(r["text"])
				return
			audio.play("confirm")
			_open_negotiation(id, r))
		cb.disabled = lab.money < float(n["counter"])
		row.add_child(cb)
	row.add_child(_button(tr("Abbrechen"), func(): lab.cancel_negotiation(id); nego_popup.hide(); built_rev = -1, tr("Gespräche beenden (60 Tage Pause)")))
	v.add_child(row)
	_popup_center(nego_popup)


func _popup_center(p: PopupPanel) -> void:
	var vs := get_viewport().get_visible_rect().size
	p.popup(Rect2i(Vector2i(vs / 2.0 - Vector2(300, 220)), Vector2i(600, 10)))


func _build_finance() -> void:
	_clear(tab_finance)
	finance_day = lab.day
	var net: float = lab.last_income - lab.last_cost
	tab_finance.add_child(_label(tr("Kontostand: %s") % lab.fmt_money(lab.money), 22, C_GOOD if lab.money >= 0.0 else C_BAD))
	tab_finance.add_child(_label(tr("Heute: %s Einnahmen  ·  %s Kosten  ·  Bilanz %s%s") % [lab.fmt_money(lab.last_income), lab.fmt_money(lab.last_cost), "+" if net >= 0.0 else "", lab.fmt_money(net)], 15, C_GOOD if net >= 0.0 else C_WARN))
	# Verlauf
	tab_finance.add_child(_label(tr("Kontostand der letzten 2 Jahre"), 16, C_ACCENT))
	var chart := Control.new()
	chart.custom_minimum_size = Vector2(0, 150)
	chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hist: Array = lab.money_hist.duplicate()
	hist.append(lab.money)
	chart.draw.connect(func():
		var sz := chart.size
		chart.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, 0.25))
		if hist.size() < 2:
			return
		var lo: float = minf(0.0, hist.min())
		var hi: float = maxf(1.0, hist.max())
		var pts := PackedVector2Array()
		for i in range(hist.size()):
			var x := sz.x * i / float(hist.size() - 1)
			var y := sz.y - (float(hist[i]) - lo) / (hi - lo) * (sz.y - 10.0) - 5.0
			pts.append(Vector2(x, y))
		var zero_y := sz.y - (0.0 - lo) / (hi - lo) * (sz.y - 10.0) - 5.0
		chart.draw_line(Vector2(0, zero_y), Vector2(sz.x, zero_y), Color(1, 1, 1, 0.15), 1.0)
		chart.draw_polyline(pts, C_ACCENT, 2.5, true)
		var f := chart.get_theme_default_font()
		chart.draw_string(f, Vector2(6, 16), lab.fmt_money(hi), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_DIM)
		chart.draw_string(f, Vector2(6, sz.y - 6), lab.fmt_money(lo), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_DIM))
	tab_finance.add_child(chart)
	# Letzte 30 Tage nach Kategorie
	var month: Dictionary = lab.ledger_month()
	var inc := 0.0
	var exp := 0.0
	for k in month:
		if float(month[k]) >= 0.0:
			inc += float(month[k])
		else:
			exp += float(month[k])
	tab_finance.add_child(_label(tr("Letzte 30 Tage: %s rein · %s raus · Saldo %s") % [lab.fmt_money(inc), lab.fmt_money(-exp), lab.fmt_money(inc + exp)], 16, C_ACCENT))
	var keys := month.keys()
	keys.sort_custom(func(a, b): return float(month[a]) > float(month[b]))
	var max_abs := 1.0
	for k in keys:
		max_abs = maxf(max_abs, absf(float(month[k])))
	for k in keys:
		var val := float(month[k])
		if absf(val) < 1.0:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var nl := _label(tr(str(D.LEDGER_NAMES.get(k, k))), 14)
		nl.custom_minimum_size.x = 200
		row.add_child(nl)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = max_abs
		bar.value = absf(val)
		bar.custom_minimum_size = Vector2(120, 14)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var fill := StyleBoxFlat.new()
		fill.bg_color = C_GOOD.darkened(0.2) if val >= 0.0 else C_BAD.darkened(0.15)
		fill.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("fill", fill)
		row.add_child(bar)
		var vl := _label("%s%s" % ["+" if val >= 0.0 else "−", lab.fmt_money(absf(val))], 14, C_GOOD if val >= 0.0 else C_BAD)
		vl.custom_minimum_size.x = 100
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(vl)
		tab_finance.add_child(row)
	if keys.is_empty():
		tab_finance.add_child(_label(tr("Noch keine Buchungen."), 14, C_DIM))
	# Laufende Kosten pro Tag
	tab_finance.add_child(HSeparator.new())
	tab_finance.add_child(_label(tr("Laufende Kosten pro Tag"), 16, C_ACCENT))
	for item in [[tr("Gehälter (%d Personen)") % lab.staff.size(), lab.daily_salaries()], [tr("GPU-Miete (%d GPUs)") % lab.gpu_count(), lab.daily_gpu_cost()],
			[tr("Strom für eigene Büro-GPUs"), lab.daily_office_power()], [tr("Rechenzentren: Strom & Wartung"), lab.daily_dc_cost()]]:
		var share: float = float(item[1]) / maxf(1.0, lab.last_cost) * 100.0
		tab_finance.add_child(_label("%s:  %s  (%d %%)" % [item[0], lab.fmt_money(item[1]), int(share)], 14))
	# Jahresbilanz
	tab_finance.add_child(HSeparator.new())
	for pair in [[tr("Dieses Jahr"), lab.ledger_year], [tr("Letztes Jahr"), lab.ledger_last_year]]:
		var dct: Dictionary = pair[1]
		if dct.is_empty():
			continue
		var a := 0.0
		var b := 0.0
		for k in dct:
			if float(dct[k]) >= 0.0:
				a += float(dct[k])
			else:
				b += float(dct[k])
		tab_finance.add_child(_label(tr("%s: %s Einnahmen · %s Ausgaben · Saldo %s") % [pair[0], lab.fmt_money(a), lab.fmt_money(-b), lab.fmt_money(a + b)], 14, C_DIM))


	_fit_texts(tab_finance)

func _build_advisor() -> void:
	_clear(tab_advisor)
	advisor_day = lab.day
	var tips: Array = lab.advice()
	if tips.is_empty():
		tab_advisor.add_child(_label(tr("Alles im grünen Bereich – weiter so!"), 16, C_GOOD))
	else:
		tab_advisor.add_child(_wrap(tr("Die wichtigsten Hinweise zuerst. Der Knopf öffnet den passenden Bereich."), C_DIM))
	for tip in tips.slice(0, 7):
		var p := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("15181e")
		sb.border_color = C_BAD if int(tip["prio"]) >= 85 else (C_WARN if int(tip["prio"]) >= 60 else C_PANEL2)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(10)
		p.add_theme_stylebox_override("panel", sb)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		p.add_child(h)
		h.add_child(_icon_rect("emotes/" + String(tip["icon"]), 34))
		var l := _wrap(tip["text"], C_TEXT)
		l.add_theme_font_size_override("font_size", 15)
		h.add_child(l)
		var tab_i: int = tip["tab"]
		var b := _button(tr(String(TOOLS[tab_i]["title"])), func(): _open_tab(tab_i))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
		tab_advisor.add_child(p)
	_build_laws_section()
	_fit_texts(tab_advisor)


## Berater: Gesetze & öffentlicher Druck (Druck-Balken, Status jedes Gesetzes, offene Compliance-Probleme)
func _build_laws_section() -> void:
	tab_advisor.add_child(HSeparator.new())
	tab_advisor.add_child(_label(tr("Gesetze & öffentlicher Druck"), 18, C_ACCENT))
	var pressure: float = clampf(float(lab.reg_pressure()), 0.0, 100.0)
	var pr := HBoxContainer.new()
	pr.add_theme_constant_override("separation", 10)
	var pl := _label(tr("Öffentlicher Druck"), 14, C_DIM)
	pl.tooltip_text = tr("Steigt mit den Jahren, mit Zwischenfällen und Skandalen. Hoher Druck bringt strengere Gesetze schneller.")
	pl.mouse_filter = Control.MOUSE_FILTER_STOP
	pr.add_child(pl)
	var bar := ProgressBar.new()
	bar.max_value = 100
	bar.value = pressure
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(160, 14)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = C_GOOD if pressure < 40.0 else (C_WARN if pressure < 70.0 else C_BAD)
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fill)
	pr.add_child(bar)
	pr.add_child(_label("%.0f / 100" % pressure, 14))
	tab_advisor.add_child(pr)
	var passed: Dictionary = lab.flags.get("laws", {})
	var blocked: Dictionary = lab.flags.get("laws_blocked", {})
	for law in D.LAWS:
		var id: String = law["id"]
		var status := ""
		var col := C_DIM
		if lab.law_active(id):
			col = C_WARN
			status = (tr("aktiv seit %s") % _day_date(int(passed[id]))) if passed.has(id) else tr("aktiv")
		elif blocked.has(id):
			col = C_GOOD
			status = tr("abgelehnt (%s)") % _day_date(int(blocked[id]))
		else:
			var yr: int = int(law["year"])
			var need: float = float(law["pressure"])
			if lab.year() >= yr and pressure >= need:
				col = C_ACCENT
				status = tr("steht bald zur Abstimmung")
			else:
				status = tr("möglich ab %d (Druck ≥ %.0f)") % [yr, need]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var nl := _label(tr(str(law["name"])), 14, col)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.tooltip_text = tr(str(law["desc"]))
		nl.mouse_filter = Control.MOUSE_FILTER_STOP
		row.add_child(nl)
		var sl := _label(status, 13, col)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(sl)
		tab_advisor.add_child(row)
		tab_advisor.add_child(_wrap(tr(str(law["desc"])), C_DIM))
	var issues: Array = lab.compliance_issues()
	if issues.is_empty():
		tab_advisor.add_child(_label(tr("Keine offenen Compliance-Probleme."), 14, C_GOOD))
	else:
		tab_advisor.add_child(_label(tr("Offene Compliance-Probleme"), 15, C_BAD))
		for s in issues:
			var ir := HBoxContainer.new()
			ir.add_theme_constant_override("separation", 8)
			ir.add_child(_icon_rect("emotes/emote_alert", 22))
			ir.add_child(_wrap(str(s), C_BAD))
			tab_advisor.add_child(ir)


## Spieltag → „Monat Jahr“ (für Daten in der Vergangenheit, z. B. Gesetze)
func _day_date(d: int) -> String:
	var doy := posmod(d, 365)
	var m := 0
	while m < 11 and doy >= int(D.MONTH_DAYS_CUM[m + 1]):
		m += 1
	return "%s %d" % [MONTH_NAMES_EN[m] if I18n.current() == "en" else D.MONTH_NAMES[m], D.START_YEAR + floori(d / 365.0)]


## Wichtige Warnung ab und zu als Meldung
func _advisor_toast() -> void:
	if lab.day - last_advice_toast < 45 or lab.day == advice_checked_day:
		return
	advice_checked_day = lab.day
	var tips: Array = lab.advice()
	if tips.is_empty() or int(tips[0]["prio"]) < 80:
		return
	var txt: String = tips[0]["text"]
	if txt == last_advice_text:
		return
	last_advice_toast = lab.day
	last_advice_text = txt
	_toast(tr("[color=#ffc66b]Berater:[/color] %s") % txt)


func _build_goals() -> void:
	_clear(goals_box)
	for i in range(D.GOALS.size()):
		var g: Dictionary = D.GOALS[i]
		var l: Label
		if lab.goal_reached(g["id"]):
			l = _label("✔ " + tr(g["text"]), 14, C_GOOD)
		elif i == lab.goal_index:
			l = _label("► " + tr(g["text"]), 15, C_ACCENT)
		else:
			l = _label("   " + tr(g["text"]), 14, C_DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		goals_box.add_child(l)
	# Endlos-Ziele (nur nach dem Weiterspielen)
	if lab.endless():
		goals_box.add_child(HSeparator.new())
		goals_box.add_child(_label(tr("Endlosmodus"), 18, C_GOLD))
		var base_ids := {}
		for g in D.GOALS:
			base_ids[g["id"]] = true
		for g in lab.goal_list():
			var gid := str(g.get("id", ""))
			if base_ids.has(gid):
				continue
			var gtext: String = tr(str(g.get("text", gid)))
			var done: bool = lab.goal_reached(gid)
			var el := _label(("✔ " if done else "► ") + gtext, 14, C_GOOD if done else C_ACCENT)
			el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			goals_box.add_child(el)
	# Erfolge über alle Spiele (Profil)
	goals_box.add_child(HSeparator.new())
	var unlocked: Dictionary = profile.get("achievements", {})
	var have_n := 0
	for a in D.ACHIEVEMENTS:
		if unlocked.has(str(a.get("id", ""))):
			have_n += 1
	goals_box.add_child(_label(tr("Erfolge (%d/%d)") % [have_n, D.ACHIEVEMENTS.size()], 18, C_GOLD))
	for a in D.ACHIEVEMENTS:
		var aid := str(a.get("id", ""))
		var have: bool = unlocked.has(aid)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var ic := _icon_rect("icons/trophy", 20)
		ic.modulate = C_GOLD if have else Color(1, 1, 1, 0.2)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if have:
			var info: Dictionary = unlocked[aid]
			ic.tooltip_text = tr("Freigeschaltet am %s (%s)") % [str(info.get("date", "?")), _diff_name(str(info.get("difficulty", "")))]
			ic.mouse_filter = Control.MOUSE_FILTER_STOP
		row.add_child(ic)
		var txt: String = tr("???  –  geheimer Erfolg")
		if have or not bool(a.get("hidden", false)):
			txt = "%s  –  %s" % [tr(str(a.get("name", aid))), tr(str(a.get("desc", "")))]
		row.add_child(_wrap(txt, C_TEXT if have else C_DIM))
		goals_box.add_child(row)
	# Ruhmeshalle (Top 10 aller beendeten Spiele)
	goals_box.add_child(HSeparator.new())
	goals_box.add_child(_label(tr("Ruhmeshalle"), 18, C_GOLD))
	var hall: Array = profile.get("hall", [])
	if hall.is_empty():
		goals_box.add_child(_wrap(tr("Noch keine beendeten Spiele. Jedes Spielende landet hier mit seiner Punktzahl."), C_DIM))
	for i in range(hall.size()):
		var h: Dictionary = hall[i]
		goals_box.add_child(_wrap(tr("%d.  %d Punkte  ·  %s (%d)  ·  %s, %s  ·  %s") % [i + 1, int(h.get("score", 0)), tr(str(h.get("title", ""))),
			int(h.get("year", 0)), _diff_name(str(h.get("difficulty", ""))), _founder_name(str(h.get("founder", ""))), str(h.get("date", ""))], C_GOLD if i == 0 else C_TEXT))
	var st: Dictionary = profile.get("stats", {})
	goals_box.add_child(_label(tr("Beendete Spiele: %d  ·  davon gewonnen: %d") % [int(st.get("games", 0)), int(st.get("wins", 0))], 13, C_DIM))
	_fit_texts(goals_box)


## Text der Ziel-Pille oben: nächstes offenes Ziel (im Endlosmodus das nächste Endlos-Ziel)
func _goal_pill_text() -> String:
	if lab.endless():
		for g in D.ENDLESS_GOALS:
			var gid := str(g.get("id", ""))
			if not lab.goal_reached(gid):
				return tr("Endlos: %s") % tr(str(g.get("text", gid)))
		return tr("Endlosmodus – alle Ziele erreicht!")
	if lab.goal_index < D.GOALS.size():
		return tr(str(D.GOALS[lab.goal_index]["text"]))
	return tr("Alle Ziele erreicht!")


func _diff_name(id: String) -> String:
	var dd: Dictionary = D.DIFFICULTIES.get(id, {})
	return tr(str(dd.get("name", id)))


func _founder_name(id: String) -> String:
	var fd: Dictionary = D.FOUNDERS.get(id, {})
	return tr(str(fd.get("name", id)))


## Erfolge, die die Simulation in diesem Schritt gemeldet hat, ins Profil übernehmen (neue mit Meldung)
func _drain_unlocks() -> void:
	if lab.unlocks.is_empty():
		return
	var ids: Array = lab.unlocks.duplicate()
	lab.unlocks.clear()
	var fresh: Array = Profile.unlock_many(ids, str(lab.difficulty))
	if fresh.is_empty():
		return
	for id in fresh:
		_toast(tr("[img=22x22]%s[/img] [color=#ffd25a][b]Erfolg freigeschaltet:[/b] %s[/color]") % [TROPHY_IMG, _ach_name(str(id))], true)
	audio.play("goal")
	profile = Profile.load_data()
	_build_goals()


## Erfolge eines geladenen Spielstands still ins Profil übernehmen
func _merge_run_achievements() -> void:
	lab.unlocks.clear()
	var ach = lab.flags.get("ach", {})
	if typeof(ach) == TYPE_DICTIONARY and not ach.is_empty():
		Profile.unlock_many(ach.keys(), str(lab.difficulty))
	profile = Profile.load_data()


func _ach_name(id: String) -> String:
	for a in D.ACHIEVEMENTS:
		if str(a.get("id", "")) == id:
			return tr(str(a.get("name", id)))
	return id


func _available_data() -> Array:
	var a := []
	for id in D.DATA:
		if lab.data_available(id):
			a.append(id)
	return a


# ================================================================ Popups

## „Neues Spiel“ (Knopf oben): öffnet den Dialog mit Schwierigkeit und Gründerprofil
func _confirm_new_game() -> void:
	_open_new_game_dialog()


func _open_new_game_dialog() -> void:
	if new_game_dialog == null:
		new_game_dialog = NewGameDialog.new()
		add_child(new_game_dialog)
		new_game_dialog.start_requested.connect(_on_dialog_start)
		new_game_dialog.load_requested.connect(_on_dialog_load)
		new_game_dialog.cancelled.connect(_on_dialog_cancel)
	else:
		move_child(new_game_dialog, get_child_count() - 1)   # über allem anderen (auch dem End-Dialog)
	if not new_game_dialog.visible:
		dialog_prev_speed = speed
	_set_speed(0)
	for p in [save_popup, gfx_popup, sound_popup, nego_popup, plot_popup]:
		if p != null:
			p.hide()
	var s := Settings.load_all()
	var last := _latest_save()
	var info := ""
	if last != "":
		info = tr("Zuletzt gespeichert: %s") % _slot_info(last)
	new_game_dialog.open(str(s.get("last_difficulty", "normal")), str(s.get("last_founder", "balanced")), info)


func _dialog_open() -> bool:
	return new_game_dialog != null and new_game_dialog.visible


func _on_dialog_start(diff: String, founder: String) -> void:
	audio.play("confirm")
	Settings.save_keys({"last_difficulty": diff, "last_founder": founder})
	new_game_dialog.close()
	_new_game(diff, founder)


func _on_dialog_load() -> void:
	new_game_dialog.close()
	var path := _latest_save()
	if path == "":
		_show_error(tr("Kein Spielstand vorhanden."))
		return
	_load_slot(path)


func _on_dialog_cancel() -> void:
	audio.play("close")
	new_game_dialog.close()
	_set_speed(dialog_prev_speed)


## Neuester vorhandener Spielstand (Autosave oder Platz 1–3), "" wenn keiner
func _latest_save() -> String:
	var best := ""
	var best_t := -1
	for slot in [0, 1, 2, 3]:
		var p := _slot_path(slot)
		if FileAccess.file_exists(p):
			var mt := int(FileAccess.get_modified_time(p))
			if mt > best_t:
				best_t = mt
				best = p
	return best


func _check_modal() -> void:
	if not lab.ending.is_empty():
		if not (modal_event is String and modal_event == "ending"):
			modal_event = "ending"
			var e: Dictionary = lab.ending
			audio.play("win" if str(e.get("id", "")) == "aligned" else "lose")
			_record_ending()
			var choices := []
			ending_actions = []
			if lab.can_continue_endless():
				choices.append({"label": tr("Weiterspielen (Endlos)"), "tip": tr("Nach der AGI geht es weiter – neue Ziele und Erfolge im Endlosmodus")})
				ending_actions.append("endless")
			choices.append({"label": tr("Neues Spiel"), "tip": ""})
			ending_actions.append("new")
			_show_modal(str(e.get("title", tr("Spielende"))), tr("%s\n\n[b]Punkte: %d[/b]  ·  Schwierigkeit: %s\nDatum: %s · Reputation %.0f · Bestes Modell: Qualität %.0f · Ziele: %d/%d") % [
				str(e.get("text", "")), int(e.get("score", 0)), lab.difficulty_name(), str(e.get("date", lab.date_string())), lab.reputation, lab.best_q,
				lab.goals_count(), lab.goal_list().size()], choices)
		return
	if lab.event_queue.is_empty():
		if modal.visible:
			modal.visible = false
		modal_event = null
		return
	var ev: Dictionary = lab.event_queue[0]
	if modal_event is Dictionary and is_same(modal_event, ev):
		return
	modal_event = ev
	# Art des Ereignisses → Emote in der Titelzeile und passender Sound (Kritiken bringen ihren eigenen Sound mit)
	var kind := str(ev.get("kind", ""))
	_show_modal(ev["title"], ev["text"], ev["choices"], EVENT_ICONS.get(kind, ""))
	if kind in ["regulation", "scandal", "poach", "rival"]:
		audio.play(kind)
	elif kind != "report":
		audio.play("event")


func _show_modal(title: String, text: String, choices: Array, icon := "") -> void:
	modal_title.text = title
	modal_icon.visible = icon != ""
	if icon != "":
		modal_icon.texture = _tex("emotes/" + icon)
	modal_text.text = text
	_clear(modal_buttons)
	for i in range(choices.size()):
		var c: Dictionary = choices[i]
		var b := _button(c["label"], _on_modal_choice.bind(i), c.get("tip", ""))
		b.custom_minimum_size.y = 38
		if c.get("tip", "") != "":
			b.text = "%s   —   %s" % [c["label"], c["tip"]]
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		modal_buttons.add_child(b)
	modal.visible = true


func _on_modal_choice(i: int) -> void:
	audio.play("click")
	if modal_event is String and modal_event == "ending":
		var act: String = ending_actions[i] if i < ending_actions.size() else "new"
		if act == "endless":
			lab.continue_endless()
			ending_actions = []
			modal_event = null
			modal.visible = false
			built_rev = -1
			_toast(tr("[color=#ffd25a]Endlosmodus:[/color] Das Spiel geht weiter – neue Ziele unter dem Pokal."), true)
		else:
			_open_new_game_dialog()   # End-Dialog bleibt darunter, falls abgebrochen wird
		return
	lab.resolve_event(i)
	modal_event = null
	modal.visible = false


## Spielende einmal ins Profil schreiben (Ruhmeshalle + Statistik). Merker im Labor verhindert Doppelungen,
## auch wenn ein Spielstand nach dem Ende gespeichert und wieder geladen wird.
func _record_ending() -> void:
	var e: Dictionary = lab.ending
	var mark := "%s|%s" % [str(e.get("id", "")), str(e.get("date", ""))]
	if shot_mode or str(lab.flags.get("hall_recorded", "")) == mark:
		return
	lab.flags["hall_recorded"] = mark
	Profile.add_hall({"score": int(e.get("score", 0)), "ending": str(e.get("id", "")), "title": str(e.get("title", "")),
		"date": Time.get_date_string_from_system(), "year": int(e.get("year", lab.year())),
		"difficulty": str(e.get("difficulty", lab.difficulty)), "founder": str(e.get("founder", lab.founder))})
	if not bool(e.get("endless", false)):   # Ende im Endlosmodus zählt nicht als weiteres Spiel
		Profile.add_game(str(e.get("id", "")) == "aligned")
	profile = Profile.load_data()
	_build_goals()


func _show_error(err: String) -> void:
	audio.play("error" if err != "" else "confirm")
	if err != "":
		_toast("[color=#ff7a7a]%s[/color]" % err)


# ================================================================ Speichern

## Spielstände: 3 Plätze + Autosave (+ alter Einzel-Spielstand, falls vorhanden)
func _slot_path(slot: int) -> String:
	return AUTOSAVE_PATH if slot == 0 else ("user://slot_%d.json" % slot)


func _save(auto := false, slot := -1) -> void:
	if slot < 0:
		slot = 0 if auto else last_slot
	var d: Dictionary = lab.to_dict()
	d["meta"] = {"date": lab.date_string(), "money": lab.fmt_money(lab.money), "office": lab.office_data()["name"],
		"difficulty": lab.difficulty_name(), "difficulty_id": lab.difficulty, "founder": lab.founder_name(),
		"saved": Time.get_datetime_string_from_system(false, true)}
	var f := FileAccess.open(_slot_path(slot), FileAccess.WRITE)
	if f == null:
		_show_error(tr("Speichern fehlgeschlagen."))
		return
	f.store_string(JSON.stringify(d))
	f.close()
	if not auto:
		last_slot = slot
		_toast(tr("[color=#8a90a0]Gespeichert in Platz %d.[/color]") % slot)


func _load_slot(path: String) -> void:
	if not FileAccess.file_exists(path):
		_show_error(tr("Kein Spielstand vorhanden."))
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(d) != TYPE_DICTIONARY:
		_show_error(tr("Spielstand ist beschädigt."))
		return
	lab = Lab.new()
	lab.from_dict(d)
	_reset_view()
	_merge_run_achievements()
	_set_speed(0)
	# F5 speichert danach in den geladenen Platz (Autosave und alter Spielstand ändern nichts)
	for s in [1, 2, 3]:
		if path == _slot_path(s):
			last_slot = s
	if save_popup != null:
		save_popup.hide()
	_toast(tr("[color=#8a90a0]Spielstand geladen – pausiert.[/color]"))


func _slot_info(path: String) -> String:
	if not FileAccess.file_exists(path):
		return tr("leer")
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(d) != TYPE_DICTIONARY:
		return tr("beschädigt")
	var m: Dictionary = d.get("meta", {})
	if m.is_empty():
		return tr("alter Spielstand")
	var diff_txt := ""
	if str(m.get("difficulty", "")) != "":
		diff_txt = " · " + (_diff_name(str(m["difficulty_id"])) if m.has("difficulty_id") else str(m.get("difficulty", "")))
	return tr("%s · %s · %s%s  (gespeichert %s)") % [m.get("date", "?"), m.get("money", "?"), tr(str(m.get("office", "?"))), diff_txt, String(m.get("saved", "")).left(16)]


func _open_save_popup(anchor: Control) -> void:
	if save_popup == null:
		save_popup = PopupPanel.new()
		save_popup.add_theme_stylebox_override("panel", _hud_style(Color(0.09, 0.1, 0.13, 0.97), 10))
		add_child(save_popup)
	for c in save_popup.get_children():
		save_popup.remove_child(c)
		c.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	save_popup.add_child(v)
	v.add_child(_label(tr("Spielstände"), 18, C_ACCENT))
	var rows := [[1, tr("Platz %d") % 1], [2, tr("Platz %d") % 2], [3, tr("Platz %d") % 3], [0, tr("Autosave")]]
	if FileAccess.file_exists(SAVE_PATH):
		rows.append([-1, tr("Alter Spielstand")])
	for r in rows:
		var slot: int = r[0]
		var path: String = SAVE_PATH if slot == -1 else _slot_path(slot)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", -3)
		info.add_child(_label(r[1], 15))
		info.add_child(_label(_slot_info(path), 12, C_DIM))
		row.add_child(info)
		if slot > 0:
			row.add_child(_button(tr("Speichern"), func(): _save(false, slot); _open_save_popup(anchor)))
		var lb := _button(tr("Laden"), func(): _load_slot(path))
		lb.disabled = not FileAccess.file_exists(path)
		row.add_child(lb)
		v.add_child(row)
	v.add_child(_label(tr("F5 = schnell speichern (Platz %d) · Autosave alle 90 Tage") % last_slot, 12, C_DIM))
	var pos := anchor.get_global_rect().position + Vector2(-420, anchor.size.y + 8)
	save_popup.popup(Rect2i(Vector2i(pos), Vector2i(520, 10)))



# ================================================================ UI-Aufbau

func _build_ui() -> void:
	# 3D füllt den ganzen Bildschirm (direkt im Hauptfenster → native Auflösung)
	office_view = Office3D.new()
	office_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(office_view)
	office_view.fx_event.connect(func(f): audio.play(f))
	office_view.clicked_ground.connect(_on_ground_click)

	# Obere Leiste
	var topm := MarginContainer.new()
	topm.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	topm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top"]:
		topm.add_theme_constant_override("margin_" + side, 10)
	add_child(topm)
	topm.add_child(_build_topbar())

	# Aktuelles Ziel als Pille oben mittig
	var gp_wrap := CenterContainer.new()
	gp_wrap.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	gp_wrap.offset_top = 72
	gp_wrap.offset_bottom = 110
	gp_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gp_wrap)
	var gp := PanelContainer.new()
	gp.add_theme_stylebox_override("panel", _hud_style(Color(0.08, 0.09, 0.12, 0.8), 18))
	gp.tooltip_text = tr("Aktuelles Ziel – alle Ziele über den Pokal unten")
	gp_wrap.add_child(gp)
	var gph := HBoxContainer.new()
	gph.add_theme_constant_override("separation", 8)
	gp.add_child(gph)
	gph.add_child(_icon_rect("icons/trophy", 22))
	goal_pill = _label("", 15, C_WARN)
	gph.add_child(goal_pill)

	# Seitenleiste rechts (Details nur bei Bedarf)
	drawer = PanelContainer.new()
	drawer.anchor_left = 1.0
	drawer.anchor_right = 1.0
	drawer.anchor_bottom = 1.0
	drawer.offset_left = -620
	drawer.offset_right = -10
	drawer.offset_top = 70
	drawer.offset_bottom = -104
	drawer.add_theme_stylebox_override("panel", _hud_style(Color(0.09, 0.1, 0.13, 0.94), 10))
	drawer.visible = false
	drawer.clip_contents = true
	add_child(drawer)
	var dv := VBoxContainer.new()
	drawer.add_child(dv)
	var dh := HBoxContainer.new()
	dv.add_child(dh)
	drawer_icon = TextureRect.new()
	drawer_icon.custom_minimum_size = Vector2(30, 30)
	drawer_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	drawer_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dh.add_child(drawer_icon)
	drawer_title = _label("", 20, C_ACCENT)
	drawer_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dh.add_child(drawer_title)
	dh.add_child(_icon_button("icons/cross", func(): drawer.visible = false; highlight_tool(-2), tr("Schließen (Esc)"), 32))
	tabs = TabContainer.new()
	tabs.tabs_visible = false
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(tabs)
	tab_model = _add_tab("Modell")
	tab_team = _add_tab("Team")
	tab_compute = _add_tab("Compute")
	tab_research = _add_tab("Forschung")
	tab_products = _add_tab("Produkte")
	tab_infra = _add_tab("Ausbau")
	goals_box = _add_tab("Ziele")
	news_box = RichTextLabel.new()
	news_box.name = "Neuigkeiten"
	news_box.bbcode_enabled = true
	news_box.scroll_following = true
	news_box.add_theme_font_size_override("normal_font_size", 14)
	news_box.add_theme_font_size_override("bold_font_size", 14)
	tabs.add_child(news_box)
	tab_finance = _add_tab("Finanzen")
	tab_market = _add_tab("Firmen")
	tab_advisor = _add_tab("Berater")

	# Werkzeugleiste unten
	var bar_wrap := CenterContainer.new()
	bar_wrap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar_wrap.offset_top = -96
	bar_wrap.offset_bottom = -10
	bar_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar_wrap)
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _hud_style(Color(0.08, 0.09, 0.12, 0.85), 14))
	bar_wrap.add_child(bar)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 8)
	bar.add_child(bh)
	tool_btns.resize(TOOLS.size())
	for i in [0, 1, 2, 3, -1, 4, 5, 9, -1, 6, 7, 8, 10]:
		if i < 0:
			bh.add_child(VSeparator.new())   # Gruppen: Labor | Geschäft | Überblick
			continue
		var t: Dictionary = TOOLS[i]
		var b := _tool_button(t["icon"], tr(String({7: "News"}.get(i, t["title"]))), tr(String(t["tip"])))
		b.pressed.connect(_open_tab.bind(i))
		tool_btns[i] = b
		bh.add_child(b)
	bh.add_child(VSeparator.new())
	view_btn = _tool_button("icons/zoomOut", tr("Welt"), tr("Weltansicht: Labor, Grundstücke, Konkurrenz (Tab)"))
	view_btn.pressed.connect(_toggle_world)
	bh.add_child(view_btn)

	# Tutorial über der Werkzeugleiste
	tutorial = Tutorial.new()
	tutorial.position = Vector2(10, 122)
	tutorial.custom_minimum_size.x = 520
	tutorial.size = Vector2(520, 0)
	add_child(tutorial)
	tutorial.setup(self, tabs)

	# Meldungen unten links
	toast_box = VBoxContainer.new()
	toast_box.anchor_top = 1.0
	toast_box.anchor_bottom = 1.0
	toast_box.offset_left = 12
	toast_box.offset_right = 440
	toast_box.offset_top = -330
	toast_box.offset_bottom = -104
	toast_box.alignment = BoxContainer.ALIGNMENT_END
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.add_theme_constant_override("separation", 4)
	add_child(toast_box)
	_build_modal()


func _build_topbar() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _hud_style(Color(0.08, 0.09, 0.12, 0.85), 10))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	p.add_child(h)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", -4)
	top["date"] = _label("", 16)
	top["era"] = _label("", 12, C_DIM)
	top["era"].tooltip_text = tr("Markt-Ära: Was Nutzer wollen, ändert sich mit der Zeit.")
	top["era"].mouse_filter = Control.MOUSE_FILTER_STOP
	dv.add_child(top["date"])
	dv.add_child(top["era"])
	h.add_child(dv)
	var chips := [
		["money", "emotes/emote_cash", tr("Geld und Tagesbilanz (Umsatz − Gehälter − Hardware)"), tr("Geld · pro Tag")],
		["compute", "icons/signal3", tr("Rechenleistung (gemietet + eigene Rechenzentren)"), tr("Rechenleistung")],
		["rep", "emotes/emote_star", tr("Ruf (0–100): lockt Investoren, Talente und Kundschaft an"), tr("Ruf")],
		["rp", "emotes/emote_idea", tr("Forschungspunkte"), tr("Forschungspunkte")],
		["risk", "emotes/emote_alert", tr("Risiko deiner veröffentlichten Modelle (nur mit Safety-Team sichtbar)"), tr("Risiko")],
		["agi", "emotes/emote_anger", tr("AGI-Rennen: bestes Modell der stärksten Konkurrenz gegen deins"), tr("AGI-Rennen")],
		["equity", "icons/leaderboardsSimple", tr("Deine Firmenanteile"), tr("deine Anteile")],
	]
	for c in chips:
		var ch := HBoxContainer.new()
		ch.add_theme_constant_override("separation", 6)
		ch.tooltip_text = c[2]
		ch.mouse_filter = Control.MOUSE_FILTER_STOP
		var ic := _icon_rect(c[1], 28)
		ic.mouse_filter = Control.MOUSE_FILTER_PASS
		ch.add_child(ic)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", -5)
		vb.mouse_filter = Control.MOUSE_FILTER_PASS
		var l := _label("", 17)
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		top[c[0]] = l
		top[c[0] + "_chip"] = ch   # für Tooltips, die sich mit dem Spiel ändern (AGI-Rennen)
		vb.add_child(l)
		var cap := _label(c[3], 11, C_DIM)
		cap.mouse_filter = Control.MOUSE_FILTER_PASS
		vb.add_child(cap)
		ch.add_child(vb)
		h.add_child(ch)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	for i in range(4):
		var tips := [tr("Pause (Leertaste)"), tr("Normal: 1 Tag = 0,5 s (Taste 1)"), tr("Schnell: 2× (Taste 2)"), tr("Sehr schnell: 5× (Taste 3) – pausiert bei Ereignissen")]
		var b: Button
		if i == 0:
			b = _icon_button("icons/pause", _set_speed.bind(i), tips[i], 38)
		else:
			b = _button(["", "1×", "2×", "5×"][i], _set_speed.bind(i), tips[i])
			b.custom_minimum_size = Vector2(42, 38)
			b.add_theme_font_size_override("font_size", 15)
		speed_btns.append(b)
		h.add_child(b)
	h.add_child(VSeparator.new())
	var snd := _icon_button("icons/musicOn", func(): pass, tr("Musik & Effekte · Steuerung (Tastatur, Maus, Controller)"), 38)
	snd.pressed.connect(func(): _open_sound_popup(snd))
	h.add_child(snd)
	var gb := _icon_button("icons/gear", func(): pass, tr("Grafik & Sprache (F11 = Vollbild)"), 38)
	gb.pressed.connect(func(): _open_gfx_popup(gb))
	h.add_child(gb)
	var sv := _icon_button("icons/save", func(): pass, tr("Spielstände: speichern & laden (F5 = schnell speichern)"), 38)
	sv.pressed.connect(func(): _open_save_popup(sv))
	h.add_child(sv)
	h.add_child(_icon_button("icons/information", func(): lab.flags["tut"] = 0, tr("Tutorial neu starten"), 38))
	h.add_child(_icon_button("icons/return", _confirm_new_game, tr("Neues Spiel"), 38))
	return p


# ---------------------------------------------------------------- HUD-Helfer

## Lange Texte in der Seitenleiste umbrechen, damit nichts über den Rand ragt
func _fit_texts(root_node: Node) -> void:
	for n in root_node.find_children("*", "Label", true, false):
		var l := n as Label
		if l.autowrap_mode == TextServer.AUTOWRAP_OFF and l.text.length() > 28:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.custom_minimum_size.x = maxf(l.custom_minimum_size.x, 140.0)
	for n in root_node.find_children("*", "Button", true, false):
		var b := n as Button
		if b.text.length() > 26 and not (b is CheckBox) and not (b is OptionButton):
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size.x = maxf(b.custom_minimum_size.x, 160.0)


func _load_gfx() -> void:
	var d := Settings.load_all()
	for k in gfx.keys():
		if d.has("gfx_" + k):
			gfx[k] = d["gfx_" + k]
	_apply_gfx()


func _apply_gfx() -> void:
	office_view.apply_graphics(gfx)
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if bool(gfx["fullscreen"]) else DisplayServer.WINDOW_MODE_MAXIMIZED
	if DisplayServer.get_name() != "headless" and DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)
	var out := {}
	for k in gfx.keys():
		out["gfx_" + k] = gfx[k]
	Settings.save_keys(out)


func _open_gfx_popup(anchor: Control) -> void:
	if gfx_popup == null:
		gfx_popup = PopupPanel.new()
		gfx_popup.add_theme_stylebox_override("panel", _hud_style(Color(0.09, 0.1, 0.13, 0.97), 10))
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 14)
		g.add_theme_constant_override("v_separation", 10)
		gfx_popup.add_child(g)
		g.add_child(_label(tr("Kantenglättung"), 15, C_DIM))
		g.add_child(_gfx_option("msaa", [tr("Aus"), "2×", "4×", "8×"]))
		g.add_child(_label(tr("Render-Auflösung"), 15, C_DIM))
		g.add_child(_gfx_option("scale", ["75 %", "100 %", tr("150 % (schärfer)"), tr("200 % (max.)")]))
		g.add_child(_label(tr("Schatten"), 15, C_DIM))
		g.add_child(_gfx_option("shadows", [tr("Mittel"), tr("Hoch"), tr("Ultra")]))
		g.add_child(_label(tr("Tilt-Shift"), 15, C_DIM))
		g.add_child(_gfx_check("tilt_shift"))
		g.add_child(_label(tr("Vollbild (F11)"), 15, C_DIM))
		g.add_child(_gfx_check("fullscreen"))
		# Sprache: Wechsel lädt die Szene neu, das laufende Spiel bleibt erhalten (_on_language_selected)
		g.add_child(_label(tr("Sprache / Language"), 15, C_DIM))
		var lang_opt := OptionButton.new()
		for i in range(I18n.LOCALES.size()):
			lang_opt.add_item(String(I18n.NAMES[I18n.LOCALES[i]]))
		lang_opt.select(maxi(0, I18n.LOCALES.find(I18n.current())))
		lang_opt.item_selected.connect(func(i): audio.play("click"); _on_language_selected(String(I18n.LOCALES[i])))
		g.add_child(lang_opt)
		add_child(gfx_popup)
	# Menü wird nur einmal gebaut: Anzeige an den aktuellen Stand angleichen (z. B. nach F11)
	for k in gfx_controls:
		var ctl = gfx_controls[k]
		if ctl is OptionButton:
			ctl.select(clampi(int(gfx[k]), 0, ctl.item_count - 1))
		elif ctl is CheckButton:
			ctl.set_pressed_no_signal(bool(gfx[k]))
	var pos := anchor.get_global_rect().position + Vector2(-300, anchor.size.y + 8)
	gfx_popup.popup(Rect2i(Vector2i(pos), Vector2i(360, 270)))


func _gfx_option(key: String, items: Array) -> OptionButton:
	var o := OptionButton.new()
	for it in items:
		o.add_item(it)
	o.select(clampi(int(gfx[key]), 0, items.size() - 1))
	o.item_selected.connect(func(i): gfx[key] = i; _apply_gfx(); audio.play("click"); _drop_focus.call_deferred())
	gfx_controls[key] = o
	return o


func _gfx_check(key: String) -> CheckButton:
	var c := CheckButton.new()
	c.button_pressed = bool(gfx[key])
	c.toggled.connect(func(on): gfx[key] = on; _apply_gfx(); audio.play("click"))
	gfx_controls[key] = c
	return c


func _open_sound_popup(anchor: Control) -> void:
	if sound_popup == null:
		sound_popup = PopupPanel.new()
		sound_popup.add_theme_stylebox_override("panel", _hud_style(Color(0.09, 0.1, 0.13, 0.97), 10))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 10)
		sound_popup.add_child(v)
		v.add_child(_volume_row("icons/musicOn", audio.music_volume, func(x): audio.set_music(true, x)))
		v.add_child(_volume_row("icons/audioOn", audio.sfx_volume, func(x): audio.set_sfx(true, x); audio.play("click")))
		# Steuerung: Tastatur, Maus und Controller auf einen Blick
		v.add_child(HSeparator.new())
		v.add_child(_label(tr("Steuerung"), 17, C_ACCENT))
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 14)
		g.add_theme_constant_override("v_separation", 2)
		v.add_child(g)
		for row in CONTROLS_HELP:
			var what: String = row[1]
			if what == "":   # Überschrift
				g.add_child(_label(tr(row[0]), 14, C_WARN))
				g.add_child(Control.new())
			else:
				g.add_child(_label(tr(row[0]), 13, C_DIM))
				g.add_child(_label(tr(what), 13))
		add_child(sound_popup)
	var w := 640.0
	var pos := anchor.get_global_rect().position + Vector2(-220, anchor.size.y + 8)
	pos.x = clampf(pos.x, 8.0, maxf(8.0, get_viewport().get_visible_rect().size.x - w - 8.0))
	sound_popup.popup(Rect2i(Vector2i(pos), Vector2i(int(w), 100)))


func _volume_row(icon: String, value: float, cb: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_icon_rect(icon, 28))
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size.x = 200
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(cb)
	row.add_child(s)
	return row


func _open_tab(i: int) -> void:
	if drawer.visible and tabs.current_tab == i:
		drawer.visible = false
		highlight_tool(-2)
		audio.play("close")
		return
	audio.play("open")
	tabs.current_tab = i
	drawer_title.text = tr(String(TOOLS[i]["title"]))
	drawer_icon.texture = _tex(TOOLS[i]["icon"])
	drawer.visible = true
	highlight_tool(-2)
	if i == 8:
		_build_finance()
	elif i == 9:
		_build_market()
	elif i == 10:
		_build_advisor()


## Tutorial markiert ein Werkzeug (-1 = keins). -2 = nur aktiven Zustand neu setzen.
func highlight_tool(idx: int) -> void:
	if idx != -2:
		tut_tool = idx
	office_view.set_screen_shift(drawer.size.x + 10.0 if drawer.visible else 0.0)
	for i in range(tool_btns.size()):
		var active := drawer.visible and tabs.current_tab == i
		tool_btns[i].modulate = C_WARN if i == tut_tool else (C_ACCENT if active else Color.WHITE)


func _toggle_world() -> void:
	office_view.set_mode("office" if office_view.mode == "world" else "world")
	view_btn.icon = _tex("icons/zoomIn" if office_view.mode == "world" else "icons/zoomOut")
	view_btn.text = tr("Büro") if office_view.mode == "world" else tr("Welt")
	view_btn.tooltip_text = tr("Zurück ins Büro (Tab)") if office_view.mode == "world" else tr("Weltansicht: Labor, Rechenzentren, Konkurrenz (Tab)")


# ---------------------------------------------------------------- Controller (Befehle aus gamepad.gd)

## Controller-Tasten: dieselben Wege wie die Tastatur (Start = Leertaste, Back = Tab, B = Esc …)
func pad_action(act: String) -> void:
	if _dialog_open():   # Dialog „Neues Spiel“: nur B (= Abbrechen), A bedient die fokussierten Knöpfe
		if act == "back":
			_on_dialog_cancel()
		return
	match act:
		"pause":
			_set_speed(0 if speed > 0 else last_speed)
		"world":
			_toggle_world()
		"speed":
			_set_speed(speed % 3 + 1)   # 1× → 2× → 5× → 1× (aus der Pause: 1×)
		"advisor":
			_open_tab(10)
		"tab_prev":
			_cycle_tab(-1)
		"tab_next":
			_cycle_tab(1)
		"back":
			if not _close_popups() and drawer.visible:
				drawer.visible = false
				highlight_tool(-2)
		"select":
			if not modal.visible:
				office_view.clicked_ground.emit(office_view.ground_at_reticle())


## Nächste/vorige Seite der Seitenleiste (geschlossen: zuletzt gewählte Seite öffnen)
func _cycle_tab(dir: int) -> void:
	if not drawer.visible:
		_open_tab(tabs.current_tab)
		return
	var idx: int = PAD_PAGES.find(tabs.current_tab)
	_open_tab(int(PAD_PAGES[posmod(idx + dir, PAD_PAGES.size())]))


## Offene Popups schließen; true, wenn eines offen war
func _close_popups() -> bool:
	var closed := false
	for p in [save_popup, gfx_popup, sound_popup, nego_popup, plot_popup]:
		if p != null and p.visible:
			p.hide()
			closed = true
	return closed


## Fokus-Rahmen nur im Controller-Modus zeigen (Maus-Nutzer sehen keinen Unterschied)
func set_pad_focus_visible(on: bool) -> void:
	if focus_box != null:
		focus_box.border_color = Color(C_GOLD, 1.0 if on else 0.0)


func _toast(text: String, gold := false) -> void:
	var p := PanelContainer.new()
	var sb := _hud_style(Color(0.08, 0.09, 0.12, 0.8), 8)
	if gold:   # Erfolge: goldener Rahmen
		sb.border_color = C_GOLD
		sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.custom_minimum_size.x = 400
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", 14)
	r.add_theme_font_size_override("bold_font_size", 14)
	r.text = text
	p.add_child(r)
	toast_box.add_child(p)
	while toast_box.get_child_count() > 4:
		var old := toast_box.get_child(0)
		toast_box.remove_child(old)
		old.queue_free()
	var tw := p.create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(p, "modulate:a", 0.0, 1.0)
	tw.tween_callback(p.queue_free)


func _tex(path: String) -> Texture2D:
	return load("res://assets/kenney/%s.png" % path)


## Werkzeug-Knopf: Symbol oben, kurze Beschriftung darunter
func _tool_button(icon: String, caption: String, tip: String) -> Button:
	var b := Button.new()
	b.icon = _tex(icon)
	b.text = caption
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_font_size_override("font_size", 12)
	b.custom_minimum_size = Vector2(70, 66)
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_entered.connect(func(): b.scale = Vector2(1.06, 1.06))
	b.mouse_exited.connect(func(): b.scale = Vector2.ONE)
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	return b


func _icon_rect(path: String, px: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = _tex(path)
	t.custom_minimum_size = Vector2(px, px)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return t


func _icon_button(path: String, cb: Callable, tip: String, px: int) -> Button:
	var b := Button.new()
	b.icon = _tex(path)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(px, px)
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	b.mouse_entered.connect(func(): b.scale = Vector2(1.06, 1.06))
	b.mouse_exited.connect(func(): b.scale = Vector2.ONE)
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	return b


func _hud_style(col: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(10)
	sb.border_color = Color(1, 1, 1, 0.08)
	sb.set_border_width_all(1)
	return sb


func _build_modal() -> void:
	modal = Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	modal.visible = false
	add_child(modal)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(center)
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_PANEL
	sb.border_color = C_ACCENT.darkened(0.3)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(20)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(680, 0)
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 10)
	v.add_child(th)
	modal_icon = TextureRect.new()
	modal_icon.custom_minimum_size = Vector2(36, 36)
	modal_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	modal_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	modal_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	modal_icon.visible = false
	th.add_child(modal_icon)
	modal_title = _label("", 24, C_ACCENT)
	modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	th.add_child(modal_title)
	modal_text = RichTextLabel.new()
	modal_text.bbcode_enabled = true
	modal_text.fit_content = true
	modal_text.custom_minimum_size = Vector2(640, 0)
	v.add_child(modal_text)
	modal_buttons = VBoxContainer.new()
	modal_buttons.add_theme_constant_override("separation", 8)
	v.add_child(modal_buttons)


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 15
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_PANEL
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	t.set_stylebox("panel", "PanelContainer", sb)
	var bn := StyleBoxFlat.new()
	bn.bg_color = C_PANEL2
	bn.set_corner_radius_all(4)
	bn.content_margin_left = 10
	bn.content_margin_right = 10
	bn.content_margin_top = 5
	bn.content_margin_bottom = 5
	var bh: StyleBoxFlat = bn.duplicate()
	bh.bg_color = C_PANEL2.lightened(0.15)
	var bp: StyleBoxFlat = bn.duplicate()
	bp.bg_color = C_ACCENT.darkened(0.45)
	var bd: StyleBoxFlat = bn.duplicate()
	bd.bg_color = C_PANEL2.darkened(0.35)
	# Fokus-Rahmen (gold) für Controller-Bedienung: ein gemeinsamer Rahmen, unsichtbar bis zum Controller-Modus
	focus_box = StyleBoxFlat.new()
	focus_box.draw_center = false
	focus_box.set_border_width_all(2)
	focus_box.set_corner_radius_all(5)
	focus_box.set_expand_margin_all(2)
	focus_box.border_color = Color(C_GOLD, 0.0)
	for cls in ["Button", "OptionButton"]:
		t.set_stylebox("normal", cls, bn)
		t.set_stylebox("hover", cls, bh)
		t.set_stylebox("pressed", cls, bp)
		t.set_stylebox("hover_pressed", cls, bp)
		t.set_stylebox("disabled", cls, bd)
		t.set_stylebox("focus", cls, focus_box)
		t.set_color("font_color", cls, C_TEXT)
		t.set_color("font_disabled_color", cls, C_DIM)
	for st in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
		t.set_stylebox(st, "CheckBox", StyleBoxEmpty.new())
	for cls in ["CheckBox", "CheckButton", "HSlider"]:
		t.set_stylebox("focus", cls, focus_box)
	t.set_color("font_color", "CheckBox", C_TEXT)
	t.set_color("font_pressed_color", "CheckBox", C_TEXT)
	t.set_color("font_hover_color", "CheckBox", C_ACCENT)
	t.set_color("font_hover_pressed_color", "CheckBox", C_ACCENT)
	t.set_color("font_color", "Label", C_TEXT)
	t.set_color("default_color", "RichTextLabel", C_TEXT)
	var tp := StyleBoxFlat.new()
	tp.bg_color = C_PANEL
	tp.set_corner_radius_all(6)
	t.set_stylebox("panel", "TabContainer", tp)
	var ts: StyleBoxFlat = bn.duplicate()
	ts.bg_color = C_PANEL
	ts.content_margin_left = 16
	ts.content_margin_right = 16
	ts.content_margin_top = 8
	ts.content_margin_bottom = 8
	var tu: StyleBoxFlat = ts.duplicate()
	tu.bg_color = C_BG
	var th: StyleBoxFlat = ts.duplicate()
	th.bg_color = C_PANEL2
	t.set_stylebox("tab_selected", "TabContainer", ts)
	t.set_stylebox("tab_unselected", "TabContainer", tu)
	t.set_stylebox("tab_hovered", "TabContainer", th)
	t.set_color("font_selected_color", "TabContainer", C_ACCENT)
	t.set_color("font_unselected_color", "TabContainer", C_DIM)
	t.set_font_size("font_size", "TabContainer", 16)
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = C_BG
	pb_bg.set_corner_radius_all(4)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = C_ACCENT.darkened(0.1)
	pb_fill.set_corner_radius_all(4)
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)
	return t


# ================================================================ Helfer

func _add_tab(title: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = title
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(sc)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 14)
	sc.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_child(v)
	return v

func _panel() -> PanelContainer:
	return PanelContainer.new()

func _label(text: String, font_size := 15, color := C_TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l

func _wrap(text: String, color := C_TEXT) -> Label:
	var l := _label(text, 14, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 200
	return l

func _button(text: String, cb: Callable, tip := "") -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b

func _slider_row(lo: int, hi: int, value, cb: Callable, suffix: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 1
	s.value = float(value)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_NONE
	var l := _label("%d%s" % [int(value), suffix], 15)
	l.custom_minimum_size.x = 70
	s.value_changed.connect(func(v): l.text = "%d%s" % [int(v), suffix]; cb.call(v))
	row.add_child(s)
	row.add_child(l)
	return row

## Seite wieder fällig? (nie gebaut, Spielstand gewechselt oder mindestens `every` Spieltage alt)
func _due(built_day: int, every: int) -> bool:
	var today: int = lab.day
	return built_day < 0 or today < built_day or today - built_day >= every

## Kurzzahlen und Modellgrößen: Einheiten k/M/B/T sind sprachneutral (keine deutschen „Mio.“/„Mrd.“) → gleich in DE und EN
func _short(v: float) -> String:
	if v >= 1e6:
		return "%.1fM" % (v / 1e6)
	if v >= 1e4:
		return "%.0fk" % (v / 1e3)
	return "%.0f" % v

func _size_name(p: float) -> String:
	if p < 1.0:
		return "%dM" % int(round(p * 1000.0))
	if p >= 1000.0:
		return "%dT" % int(p / 1000.0)
	return "%dB" % int(p)

func _clear(c: Node) -> void:
	for ch in c.get_children():
		c.remove_child(ch)
		ch.queue_free()


# ================================================================ Screenshot-Modus

func _screenshot_mode(args: PackedStringArray) -> void:
	var path := "user://shot.png"
	var days := 0
	var tab := -1
	var world := false
	var show_modal := false
	var office_only := false
	var tut := -1
	var scroll := 0
	var wait := 0.0
	for a in args:
		if a.begins_with("--shot="):
			path = a.substr(7)
		elif a.begins_with("--days="):
			days = int(a.substr(7))
		elif a.begins_with("--tab="):
			tab = int(a.substr(6))
		elif a == "--modal":
			show_modal = true
		elif a.begins_with("--tut="):
			tut = int(a.substr(6))
		elif a.begins_with("--scroll="):
			scroll = int(a.substr(9))
		elif a.begins_with("--wait="):
			wait = float(a.substr(7))
		elif a == "--world":
			world = true
		elif a == "--office":
			office_only = true
	shot_mode = true
	set_process(false)
	lab = Lab.new()
	lab.setup(7)
	lab.flags["tut"] = tut
	_reset_view()
	for i in range(days):
		lab.step_day()
		if i < days - 1 or not show_modal:
			while not lab.event_queue.is_empty():
				lab.resolve_event(Bot.choose(lab))
		if i % 7 == 0:
			Bot.manage(lab)
	if show_modal and lab.event_queue.is_empty():
		lab._info(tr("Beispiel-Ereignis"), tr("So sehen Ereignisse aus."))
	if tab >= 0:
		_open_tab(tab)
	if world:
		_toggle_world()
	_refresh()
	if scroll > 0 and tab >= 0:
		await get_tree().process_frame
		var sc := tabs.get_child(tab) as ScrollContainer
		if sc != null:
			sc.scroll_vertical = scroll
		elif tab == 7:   # Neuigkeiten sind ein RichTextLabel mit eigener Leiste
			news_box.scroll_following = false
			news_box.get_v_scroll_bar().value = scroll
	if show_modal:
		_check_modal()
	else:
		modal.visible = false
	for i in range(4):
		await get_tree().process_frame
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
	if office_only:
		for ch in get_children():
			if ch != office_view and ch is CanvasItem:
				ch.visible = false
		office_view.info_label.visible = false
		for i in range(3):
			await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(path)
	print("Screenshot: ", path)
	get_tree().quit()
