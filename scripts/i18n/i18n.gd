extends RefCounted
## Sprachumschaltung (statisch). Deutsch ist Quellsprache und Schlüssel: tr("Deutscher Text") liefert bei
## Locale "en" den englischen Text, sonst den Schlüssel selbst (für "de" wird keine Übersetzung registriert).
## Übersetzungen: scripts/i18n/en_ui.gd (UI) und scripts/i18n/en_sim.gd (Simulation, data.gd) – je `const T := {...}`.
## Sprachwechsel im Spiel: main.gd legt den Spielstand in pending_state, ruft apply() und lädt die Szene neu.

const EnUi = preload("res://scripts/i18n/en_ui.gd")
const EN_SIM_PATH := "res://scripts/i18n/en_sim.gd"
const LOCALES := ["de", "en"]
const NAMES := {"de": "Deutsch", "en": "English"}

static var _en: Translation = null
## Laufendes Spiel über das Neuladen der Szene hinweg (lab.to_dict() + "ui"); main._ready übernimmt und leert es
static var pending_state: Dictionary = {}


## Sprache setzen ("de" | "en"; Unbekanntes → "de"). Die englische Übersetzung wird einmal gebaut und nur bei "en"
## registriert – sonst würde Godots Fallback-Locale ("en") deutsche Texte nach einem Wechsel weiter übersetzen.
static func apply(locale: String) -> void:
	var loc: String = locale if locale in LOCALES else "de"
	if _en != null:
		TranslationServer.remove_translation(_en)
	if loc == "en":
		if _en == null:
			_en = _build_en()
		TranslationServer.add_translation(_en)
	TranslationServer.set_locale(loc)


## Aktuelle Sprache der UI: "en" oder "de"
static func current() -> String:
	return "en" if TranslationServer.get_locale().begins_with("en") else "de"


## Übersetzung aus beiden Tabellen; en_sim.gd (falls vorhanden) nach en_ui.gd, gleiche Schlüssel haben gleiche Texte
static func _build_en() -> Translation:
	var t := Translation.new()
	t.locale = "en"
	_add_all(t, EnUi.T)
	if ResourceLoader.exists(EN_SIM_PATH):
		var s = load(EN_SIM_PATH)
		if s is Script:
			var consts: Dictionary = (s as Script).get_script_constant_map()
			var sim = consts.get("T", {})
			if typeof(sim) == TYPE_DICTIONARY:
				_add_all(t, sim)
	return t


static func _add_all(t: Translation, d: Dictionary) -> void:
	for k in d:
		var v := str(d[k])
		if v != "":
			t.add_message(str(k), v)
