extends RefCounted
## Regulierung: KI-Gesetze (D.LAWS), öffentlicher Druck, Compliance und ihre Folgen.
## Statisches Modul: `lab` ist untypisiert, jeder gelesene Wert wird beim Lesen typisiert.
## Zustand in lab.flags: "reg_pressure" (0–100), "laws" (Gesetz-ID -> Tag), "laws_blocked" (Gesetz-ID -> Tag),
## "laws_supported" (Zahl), "lobby_count" (Zahl), "compute_license" (bool).
## Das alte Flag "regulation" (Anhörung im Parlament) zählt als aktive Evaluierungspflicht.

const D = preload("res://scripts/sim/data.gd")

## Ohne Anhörung kommt die Evaluierungspflicht spätestens in diesem Jahr regulär zur Abstimmung
const EVAL_DUTY_FALLBACK_YEAR := 2021


# ---------------------------------------------------------------- Stammdaten & Zustand

## Eintrag aus D.LAWS ({} wenn unbekannt)
static func law(id: String) -> Dictionary:
	for l in D.LAWS:
		if str(l["id"]) == id:
			return l
	return {}

## Dictionary in lab.flags (legt es an, falls es fehlt oder kaputt ist)
static func _dict(lab, key: String) -> Dictionary:
	var flags: Dictionary = lab.flags
	if not flags.has(key) or typeof(flags[key]) != TYPE_DICTIONARY:
		flags[key] = {}
	var d: Dictionary = flags[key]
	return d

## Neues Spiel: Startdruck, leere Gesetzeslisten
static func init_state(lab) -> void:
	var flags: Dictionary = lab.flags
	if not flags.has("reg_pressure"):
		flags["reg_pressure"] = D.REG_PRESSURE_START
	_dict(lab, "laws")
	_dict(lab, "laws_blocked")

## Alte Spielstände (darf mehrfach laufen): Druck aus den bisherigen Vorfällen, Lobby der Anhörung übernehmen
static func migrate(lab) -> void:
	var flags: Dictionary = lab.flags
	if not flags.has("reg_pressure"):
		flags["reg_pressure"] = clampf(D.REG_PRESSURE_START + D.REG_INCIDENT * float(flags.get("incidents", 0)), 0.0, 100.0)
	init_state(lab)
	var lobbied: bool = flags.get("lobby", false)
	if lobbied:
		flags["lobby_count"] = maxi(int(flags.get("lobby_count", 0)), 1)
		var blocked := _dict(lab, "laws_blocked")
		if not law_active(lab, "eval_duty") and not blocked.has("eval_duty"):
			blocked["eval_duty"] = int(lab.day)


# ---------------------------------------------------------------- Öffentlicher Druck

static func pressure(lab) -> float:
	var flags: Dictionary = lab.flags
	return clampf(float(flags.get("reg_pressure", D.REG_PRESSURE_START)), 0.0, 100.0)

## Druck ändern (bleibt immer in 0..100)
static func add_pressure(lab, amount: float) -> void:
	var flags: Dictionary = lab.flags
	flags["reg_pressure"] = clampf(pressure(lab) + amount, 0.0, 100.0)

## Zielwert des öffentlichen Drucks: steigt mit den Jahren (× reg_mult), höchstens REG_TARGET_MAX
static func target(lab) -> float:
	var years := float(int(lab.year()) - D.START_YEAR)
	return clampf(D.REG_PRESSURE_START + D.REG_TARGET_PER_YEAR * years * float(lab.mult("reg_mult")), 0.0, D.REG_TARGET_MAX)

## Täglich: Druck nähert sich langsam dem Zielwert (Ausschläge durch Vorfälle klingen ab); wöchentlich der Sicherheitsrat
static func step(lab) -> void:
	add_pressure(lab, (target(lab) - pressure(lab)) * D.REG_ADAPT)
	if int(lab.day) % 7 == 0:
		_safety_board_check(lab)


# ---------------------------------------------------------------- Gesetze

static func law_active(lab, id: String) -> bool:
	var flags: Dictionary = lab.flags
	if id == "eval_duty" and flags.get("regulation", false):
		return true   # alte Anhörung
	var laws: Dictionary = flags.get("laws", {})
	return laws.has(id)

## Aktive Gesetze in D.LAWS-Reihenfolge
static func active_laws(lab) -> Array:
	var out := []
	for l in D.LAWS:
		var id := str(l["id"])
		if law_active(lab, id):
			out.append(id)
	return out

## Kann das Gesetz (wieder) zur Abstimmung kommen? Nicht aktiv und nicht frisch abgelehnt.
static func _open(lab, id: String) -> bool:
	if law_active(lab, id):
		return false
	var blocked := _dict(lab, "laws_blocked")
	return not blocked.has(id) or int(lab.day) - int(blocked[id]) >= D.LAW_RETRY_DAYS

## Nächstes offenes Gesetz, dessen Jahr und Druck erreicht sind ("" = keins).
## margin: so viel Druck darf noch fehlen (Vorschau für den Berater).
static func due_law(lab, margin: float = 0.0) -> String:
	var flags: Dictionary = lab.flags
	var yr: int = lab.year()
	var p := pressure(lab)
	for l in D.LAWS:
		var id := str(l["id"])
		if not _open(lab, id):
			continue
		if id == "eval_duty" and not flags.has("ev_hearing") and yr < EVAL_DUTY_FALLBACK_YEAR:
			continue   # zuerst darf die Anhörung im Parlament kommen
		if yr >= int(l["year"]) and p + margin >= float(l["pressure"]):
			return id
	return ""

static func lobby_cost(lab) -> float:
	return D.LOBBY_COST * float(lab.inflation()) * float(lab.mult("reg_mult"))

## Chance, dass ein Gesetz beim Abwarten trotzdem kommt
static func wait_chance(lab) -> float:
	return clampf(pressure(lab) / 100.0 + 0.3, 0.0, 0.95)

## Abstimmung als Ereignis "law" (kind "regulation"). false = kein Gesetz fällig.
static func push_law(lab) -> bool:
	var id := due_law(lab)
	if id == "":
		return false
	var l := law(id)
	var cost := lobby_cost(lab)
	lab._push_event("law", lab.tr("Abstimmung: %s") % lab.tr(l["name"]),
		lab.tr("Das Parlament stimmt über ein neues Gesetz ab.\n\n[b]%s:[/b] %s\n\nÖffentlicher Druck: %.0f/100. Wie verhält sich dein Labor?") % [lab.tr(l["name"]), lab.tr(l["desc"]), pressure(lab)],
		[[lab.tr("Unterstützen"), lab.tr("+3 Reputation. Das Gesetz kommt.")],
		[lab.tr("Abwarten"), lab.tr("Das Gesetz kommt mit %d %% Wahrscheinlichkeit.") % roundi(wait_chance(lab) * 100.0)],
		[lab.tr("Lobbyieren (%s)") % lab.fmt_money(cost), lab.tr("Blockiert das Gesetz mit 80 % Wahrscheinlichkeit. Lobbyarbeit kann später als Skandal auffliegen.")]],
		{"law": id}, "regulation")
	return true

## Antwort auf "law": 0 Unterstützen, 2 Lobbyieren, sonst Abwarten
static func resolve_law(lab, data: Dictionary, choice: int) -> void:
	var id := str(data.get("law", ""))
	if law(id).is_empty() or law_active(lab, id):
		return
	var flags: Dictionary = lab.flags
	var rng: RandomNumberGenerator = lab.rng
	if choice == 0:
		lab.reputation = minf(100.0, float(lab.reputation) + 3.0)
		flags["laws_supported"] = int(flags.get("laws_supported", 0)) + 1
		enact(lab, id)
	elif choice == 2:
		var cost := lobby_cost(lab)
		lab.book("fines", -cost)
		flags["lobby_count"] = int(flags.get("lobby_count", 0)) + 1
		if rng.randf() < 0.8:
			block(lab, id)
		else:
			lab._news(lab.tr("Die Lobbyarbeit (%s) war vergeblich.") % lab.fmt_money(cost))
			enact(lab, id)
	elif rng.randf() < wait_chance(lab):
		enact(lab, id)
	else:
		block(lab, id)

## Gesetz tritt in Kraft (flags.laws[id] = Tag, News, Effekt "regulation")
static func enact(lab, id: String, announce: bool = true) -> void:
	var laws := _dict(lab, "laws")
	laws[id] = int(lab.day)
	var blocked := _dict(lab, "laws_blocked")
	blocked.erase(id)
	var flags: Dictionary = lab.flags
	if id == "eval_duty":
		flags["regulation"] = true   # bisherige Prüfungen und alte Spielstände
	var fx: Array = lab.fx
	fx.append("regulation")
	if announce:
		var l := law(id)
		lab._news(lab.tr("[color=#f9c74f]Neues Gesetz:[/color] %s – %s") % [lab.tr(l["name"]), lab.tr(l["desc"])])
	lab.revision += 1

## Gesetz abgelehnt (flags.laws_blocked[id] = Tag); frühestens nach LAW_RETRY_DAYS wieder
static func block(lab, id: String, announce: bool = true) -> void:
	var blocked := _dict(lab, "laws_blocked")
	blocked[id] = int(lab.day)
	if announce:
		var l := law(id)
		lab._news(lab.tr("[color=#9f9]Gesetz gestoppt:[/color] %s kommt vorerst nicht – frühestens in zwei Jahren wieder.") % lab.tr(l["name"]))
	lab.revision += 1


# ---------------------------------------------------------------- Folgen der Gesetze

## Compute-Lizenz: Größe ab COMPUTE_LICENSE_SIZE, Gesetz aktiv, noch keine Lizenz
static func compute_license_needed(lab, size_index: int) -> bool:
	var flags: Dictionary = lab.flags
	var has_license: bool = flags.get("compute_license", false)
	if size_index < D.COMPUTE_LICENSE_SIZE or has_license:
		return false
	return law_active(lab, "compute_license")

static func compute_license_cost(lab) -> float:
	return D.COMPUTE_LICENSE_COST * float(lab.inflation()) * float(lab.mult("reg_mult"))

## Lizenz kaufen ("" = gekauft). Ein laufendes, gebremstes Training wird sofort wieder schnell.
static func buy_compute_license(lab) -> String:
	var flags: Dictionary = lab.flags
	if not law_active(lab, "compute_license"):
		return lab.tr("Noch gibt es keine Lizenzpflicht.")
	var has_license: bool = flags.get("compute_license", false)
	if has_license:
		return lab.tr("Du hast schon eine Compute-Lizenz.")
	var cost := compute_license_cost(lab)
	var money: float = lab.money
	if money < cost:
		return lab.tr("Nicht genug Geld.")
	lab.book("license", -cost)
	flags["compute_license"] = true
	var training: Dictionary = lab.training
	var slow: bool = training.get("license_slow", false)
	if slow:
		training["gpu_days"] = float(training["gpu_days"]) / D.COMPUTE_LICENSE_SLOWDOWN
		training.erase("license_slow")
	lab._news(lab.tr("Compute-Lizenz gekauft (%s): Große Modelle trainieren wieder mit voller Geschwindigkeit.") % lab.fmt_money(cost))
	lab.revision += 1
	return ""

static func transparency_fine(lab) -> float:
	return 60000.0 * float(lab.market()) * float(lab.mult("reg_mult"))

static func ai_act_fine(lab) -> float:
	return 100000.0 * float(lab.market()) * float(lab.mult("reg_mult"))

## Strafen bei einer Veröffentlichung (Transparenzgesetz, KI-Gesetz). Bucht "fines", senkt den Ruf; Rückgabe: Summe.
static func release_penalty(lab, m: Dictionary, kind: String) -> float:
	var total := 0.0
	var legal: bool = m.get("legal", false)
	if legal and law_active(lab, "transparency"):
		var f := transparency_fine(lab)
		lab.book("fines", -f)
		lab.reputation = maxf(0.0, float(lab.reputation) - 5.0)
		total += f
		lab._news(lab.tr("[color=#f77]Transparenzgesetz:[/color] %s enthält graue Daten – Strafe %s, −5 Reputation.") % [m["name"], lab.fmt_money(f)])
	if kind == "api" and float(m.get("risk", 0.0)) > D.AI_ACT_RISK and law_active(lab, "ai_act"):
		var f2 := ai_act_fine(lab)
		lab.book("fines", -f2)
		lab.reputation = maxf(0.0, float(lab.reputation) - 8.0)
		total += f2
		lab._news(lab.tr("[color=#f77]KI-Gesetz:[/color] %s ist ein Hochrisiko-Modell – Strafe %s, −8 Reputation.") % [m["name"], lab.fmt_money(f2)])
	return total

## Faktor für Strafen bei Sicherheitsvorfällen (KI-Gesetz verdoppelt)
static func incident_fine_mult(lab) -> float:
	return 2.0 if law_active(lab, "ai_act") else 1.0

## Sicherheitsrat: so viele Safety-Leute sind nötig (0 = Pflicht greift noch nicht)
static func safety_needed(lab) -> int:
	var staff: Array = lab.staff
	if staff.size() < D.SAFETY_BOARD_MIN_STAFF:
		return 0
	return ceili(float(staff.size()) / 10.0)

static func safety_count(lab) -> int:
	var staff: Array = lab.staff
	var n := 0
	for p in staff:
		if p["role"] == "safety":
			n += 1
	return n

static func safety_board_fine(lab) -> float:
	return 14000.0 * float(lab.market()) * float(lab.mult("reg_mult"))

## Wöchentlich: zu kleines Safety-Team kostet eine Strafe
static func _safety_board_check(lab) -> void:
	if not law_active(lab, "safety_board"):
		return
	var need := safety_needed(lab)
	var have := safety_count(lab)
	if need <= 0 or have >= need:
		return
	var fine := safety_board_fine(lab)
	lab.book("fines", -fine)
	lab._news(lab.tr("[color=#f77]Sicherheitsrat:[/color] Nur %d statt %d Leute im Safety-Team – Strafe %s.") % [have, need, lab.fmt_money(fine)])


# ---------------------------------------------------------------- Compliance & Berater

## Offene Probleme mit aktiven Gesetzen (deutsche Sätze für UI und Berater)
static func compliance_issues(lab) -> Array:
	var out := []
	var flags: Dictionary = lab.flags
	var models: Array = lab.models
	var training: Dictionary = lab.training
	var design: Dictionary = training.get("design", {})
	if law_active(lab, "eval_duty"):
		for m in models:
			if m["status"] == "ready" and int(m["eval_days"]) < 14:
				out.append(lab.tr("Evaluierungspflicht: „%s“ hat nur %d Tage Evaluierung – als API oder Open Weights kostet das eine Strafe (Paper ist erlaubt).") % [m["name"], int(m["eval_days"])])
		if not design.is_empty() and int(design.get("eval_days", 0)) < 14:
			out.append(lab.tr("Evaluierungspflicht: Das laufende Training „%s“ plant weniger als 14 Tage Evaluierung.") % design.get("name", ""))
	if law_active(lab, "transparency"):
		for m in models:
			var legal: bool = m.get("legal", false)
			if m["status"] == "ready" and legal:
				out.append(lab.tr("Transparenzgesetz: „%s“ enthält graue Daten – die Veröffentlichung kostet %s und 5 Reputation.") % [m["name"], lab.fmt_money(transparency_fine(lab))])
		var t_legal: bool = training.get("legal", false)
		if t_legal:
			out.append(lab.tr("Transparenzgesetz: Das laufende Training nutzt graue Daten – die Veröffentlichung wird teuer."))
	var has_license: bool = flags.get("compute_license", false)
	if law_active(lab, "compute_license") and not has_license:
		var slow: bool = training.get("license_slow", false)
		var big := false
		for m in models:
			if int(m["size_index"]) >= D.COMPUTE_LICENSE_SIZE - 1:
				big = true
		if slow:
			out.append(lab.tr("Compute-Lizenz fehlt: Das laufende Training dauert 25 %% länger. Lizenz: %s.") % lab.fmt_money(compute_license_cost(lab)))
		elif big:
			out.append(lab.tr("Compute-Lizenz fehlt: Modelle ab 175 Mrd. Parametern trainieren 25 %% länger. Lizenz: %s.") % lab.fmt_money(compute_license_cost(lab)))
	if law_active(lab, "ai_act"):
		var see_risk: bool = lab.can_see_risk()
		var any_ready := false
		for m in models:
			if m["status"] != "ready":
				continue
			any_ready = true
			if see_risk and float(m["risk"]) > D.AI_ACT_RISK:
				out.append(lab.tr("KI-Gesetz: „%s“ gilt als Hochrisiko-Modell (Risiko %.1f) – ein API-Start kostet %s und 8 Reputation.") % [m["name"], float(m["risk"]), lab.fmt_money(ai_act_fine(lab))])
		if any_ready and not see_risk:
			out.append(lab.tr("KI-Gesetz: Ohne Safety-Team erkennst du Hochrisiko-Modelle nicht – ein riskanter API-Start kostet %s und 8 Reputation.") % lab.fmt_money(ai_act_fine(lab)))
	if law_active(lab, "safety_board"):
		var need := safety_needed(lab)
		var have := safety_count(lab)
		var staff: Array = lab.staff
		if need > 0 and have < need:
			out.append(lab.tr("Sicherheitsrat: Bei %d Leuten brauchst du mindestens %d im Safety-Team (jetzt %d) – sonst jede Woche %s Strafe.") % [staff.size(), need, have, lab.fmt_money(safety_board_fine(lab))])
	return out

## Berater-Tipps zu Compliance und anstehenden Gesetzen ({prio, icon, tab, text}; tab 10 = Berater)
static func advice_tips(lab) -> Array:
	var tips := []
	var issues := compliance_issues(lab)
	if not issues.is_empty():
		var text := str(issues[0])
		if issues.size() > 1:
			text += lab.tr(" (+%d weitere unter „Gesetze & öffentlicher Druck“)") % (issues.size() - 1)
		tips.append({"prio": 75, "icon": "emote_alert", "tab": 10, "text": text})
	var soon := due_law(lab, 10.0)
	if soon != "":
		var l := law(soon)
		tips.append({"prio": 42, "icon": "emote_exclamation", "tab": 10,
			"text": lab.tr("Öffentlicher Druck %.0f/100: Bald stimmt das Parlament über „%s“ ab. %s Unterstützen bringt Ruf, Lobbyieren kostet Geld und kann auffliegen.") % [pressure(lab), lab.tr(l["name"]), lab.tr(l["desc"])]})
	return tips
