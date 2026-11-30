extends RefCounted
## Fortschritt: Ziele (auch Endlos-Ziele), Spielenden, Punkte, Endlosmodus und Erfolge.
## Statisches Modul: `lab` ist untypisiert, jeder gelesene Wert wird beim Lesen typisiert.
## Zustand in lab.flags: "goals" (Ziel-ID -> Tag), "endless" (bool), "won" (Kopie des AGI-Endes),
## "ach" (Erfolgs-ID -> Tag), "asi_safe" (sichere Superintelligenz veröffentlicht), "rescued" (Notfinanzierung angenommen).
## lab.unlocks (nicht gespeichert) sammelt die in diesem Schritt freigeschalteten Erfolge für die UI.

const D = preload("res://scripts/sim/data.gd")


# ---------------------------------------------------------------- Ziele

## Alle Ziele dieses Spiels: D.GOALS, im Endlosmodus zusätzlich D.ENDLESS_GOALS
static func goal_list(lab) -> Array:
	var out: Array = D.GOALS.duplicate()
	if endless(lab):
		out.append_array(D.ENDLESS_GOALS)
	return out

static func goal_done(lab, id: String) -> bool:
	var flags: Dictionary = lab.flags
	var techs: Dictionary = lab.techs
	match id:
		"train1": return flags.get("trained_any", false)
		"release1": return float(lab.best_rating) > 0.0
		"staff3":
			var staff: Array = lab.staff
			return staff.size() >= 3
		"transformer": return techs.has("transformer")
		"rating7": return float(lab.best_rating) >= 7.0
		"loft": return int(lab.office) >= 2
		"rev1m": return float(lab.total_revenue) >= 1000000.0
		"beat_rival":
			var rival: Dictionary = lab.rival
			return float(lab.best_q) > float(rival.get("best_q", 0.0))
		"rlhf": return techs.has("rlhf")
		"campus": return int(lab.office) >= 4
		"datacenter":
			var dcs: Array = lab.datacenters
			return not dcs.is_empty()
		"chip": return int(lab.chip_version) > 0
		"rating9": return float(lab.best_rating) >= 9.0
		"reasoning": return techs.has("reasoning")
		"agents": return techs.has("agents")
		"agi":
			var ending: Dictionary = lab.ending
			return str(ending.get("id", "")) == "aligned" or flags.has("won")
		# Endlos-Ziele (stehen nur im Endlosmodus in goal_list)
		"year2040": return int(lab.year()) >= 2040
		"share60": return api_share(lab) >= 60.0
		"billion": return float(lab.money) >= 1000000000.0
		"asi": return flags.get("asi_safe", false)
	return false

## Ziele zählen in beliebiger Reihenfolge; goal_index = erstes offenes Hauptziel (für die Anzeige)
static func goal_reached(lab, id: String) -> bool:
	var flags: Dictionary = lab.flags
	var goals: Dictionary = flags.get("goals", {})
	return goals.has(id)

static func goals_count(lab) -> int:
	var flags: Dictionary = lab.flags
	var goals: Dictionary = flags.get("goals", {})
	return goals.size()

## Täglich: neue Ziele erfassen und belohnen (Prämie × goal_reward_mult, +1 Reputation)
static func step_goals(lab) -> void:
	var flags: Dictionary = lab.flags
	if not flags.has("goals"):
		var old := {}
		var gi: int = lab.goal_index
		for i in range(mini(gi, D.GOALS.size())):   # alte Spielstände übernehmen
			old[D.GOALS[i]["id"]] = true
		flags["goals"] = old
	var done: Dictionary = flags["goals"]
	for g in goal_list(lab):
		var gid := str(g["id"])
		if not done.has(gid) and goal_done(lab, gid):
			done[gid] = int(lab.day)
			var reward: float = 5000.0 * float(lab.market()) * float(lab.mult("goal_reward_mult"))
			lab.book("reward", reward)
			lab.reputation = minf(100.0, float(lab.reputation) + 1.0)
			lab._news(lab.tr("[color=#9f9]Ziel erreicht:[/color] %s (+%s, +1 Reputation)") % [lab.tr(str(g["text"])), lab.fmt_money(reward)])
			var fx: Array = lab.fx
			fx.append("goal")
			lab.revision += 1
	var first_open := D.GOALS.size()
	for i in range(D.GOALS.size()):
		if not done.has(D.GOALS[i]["id"]):
			first_open = i
			break
	lab.goal_index = first_open

## Summe der Marktanteile (Prozent) aller eigenen API-Modelle
static func api_share(lab) -> float:
	var models: Array = lab.models
	var s := 0.0
	for m in models:
		if m["status"] == "api":
			s += float(lab.popularity(m))
	return s


# ---------------------------------------------------------------- Enden

## Ein Agenten-Modell mit AGI-Qualität wurde veröffentlicht (kein Paper)
static func agi_ending(lab, m: Dictionary) -> void:
	var q := float(m["q"])
	var risk := float(m["risk"])
	if endless(lab):
		# Endlosmodus: kein zweites AGI-Ende. Eine viel stärkere, sichere Veröffentlichung ist die Superintelligenz.
		if q >= 1.5 * float(lab.agi_q()) and risk < float(lab.dm("agi_risk_model")):
			var flags: Dictionary = lab.flags
			flags["asi_safe"] = true
		return
	var hr: float = lab.hidden_risk()
	if risk < float(lab.dm("agi_risk_model")) and hr < float(lab.dm("agi_risk_hidden")):
		set_ending(lab, "aligned", lab.tr("Sichere AGI"),
			lab.tr("%s ist die erste allgemeine KI – und sie ist auf der Seite der Menschheit. Dein Labor schreibt Geschichte.") % m["name"])
	else:
		set_ending(lab, "misaligned", lab.tr("Misaligned AGI"),
			lab.tr("%s ist klüger als alle Menschen zusammen. Leider verfolgt es eigene Ziele. Du hättest mehr in Sicherheit investieren sollen.") % m["name"])

## Täglich: Pleite, Notfinanzierung, Zeit-Ende (im Endlosmodus: Ruhestand statt Übernahme)
static func check_endings(lab) -> void:
	var ending: Dictionary = lab.ending
	if not ending.is_empty():
		return
	var money: float = lab.money
	var broke: int = lab.broke_days
	broke = broke + 1 if money < 0.0 else 0
	lab.broke_days = broke
	var limit: int = lab.bankrupt_days()
	if broke == 1:
		lab._news(lab.tr("[color=#f77]Konto im Minus![/color] Nach %d Tagen ist das Labor pleite.") % limit)
		var cd := int(lab.dm("rescue_cooldown"))   # 0 = keine Notfinanzierung
		var equity: float = lab.equity
		var cd_ok: bool = lab._cooldown_ok("rescue", cd)
		if cd > 0 and equity > 20.0 and cd_ok:
			var cooldowns: Dictionary = lab.cooldowns
			cooldowns["rescue"] = int(lab.day)
			var amount: float = lab.rescue_amount()
			lab._push_event("rescue", lab.tr("Notfinanzierung"),
				lab.tr("Ein Geier-Fonds bietet dir %s, um die Pleite abzuwenden – für 20 %% deiner Anteile.") % lab.fmt_money(amount),
				[[lab.tr("Annehmen"), lab.tr("Rettet das Labor vorerst. Du verlierst viel Kontrolle.")], [lab.tr("Ablehnen"), lab.tr("Du musst es selbst schaffen: Kosten senken, GPUs zurückgeben.")]], {"amount": amount})
	var yr: int = lab.year()
	if broke >= limit:
		set_ending(lab, "bankrupt", lab.tr("Pleite"), lab.tr("Das Geld ist weg. Die Server werden abgeschaltet, das Team geht."))
	elif endless(lab):
		if yr >= D.END_YEAR_ENDLESS:
			set_ending(lab, "retired", lab.tr("Ruhestand"),
				lab.tr("%d: Du übergibst dein Labor an die nächste Generation. Die sichere AGI und alles danach tragen deine Handschrift – ein Lebenswerk.") % yr)
	elif yr >= D.END_YEAR:
		set_ending(lab, "time", lab.tr("Übernahme"), lab.tr("%d: Ein Tech-Konzern kauft dein Labor. Keine AGI – aber ein ordentlicher Abgang.") % D.END_YEAR)

## Spielende setzen: erst das Ende, dann (bei sicherer AGI) Ziel "agi" verbuchen, Erfolge prüfen, zuletzt die Endpunkte
static func set_ending(lab, id: String, title: String, text: String) -> void:
	var e := {"id": id, "title": title, "text": text, "date": str(lab.date_string()),
		"difficulty": str(lab.difficulty), "founder": str(lab.founder), "year": int(lab.year()), "endless": endless(lab)}
	lab.ending = e
	if id == "aligned":
		step_goals(lab)   # Ziel "agi" samt Prämie verbuchen, bevor die Punkte zählen
	check_achievements(lab)
	e["score"] = final_score(lab)
	lab._news(lab.tr("[b]Ende: %s[/b]") % title)
	lab.revision += 1

## Rohpunkte. Die sichere AGI verdoppelt – auch für spätere Enden im Endlosmodus (flags.won).
static func score(lab) -> int:
	var s: float = float(lab.reputation) * 1000.0 + float(lab.best_q) * 200.0 + float(lab.total_revenue) / 10000.0 * float(lab.equity) / 100.0 + goals_count(lab) * 2000.0
	var ending: Dictionary = lab.ending
	var flags: Dictionary = lab.flags
	if str(ending.get("id", "")) == "aligned" or flags.has("won"):
		s *= 2.0
	return int(s)

## Endpunktzahl inkl. Schwierigkeits-Faktor (score_mult)
static func final_score(lab) -> int:
	return int(float(score(lab)) * float(lab.mult("score_mult")))


# ---------------------------------------------------------------- Endlosmodus

static func endless(lab) -> bool:
	var flags: Dictionary = lab.flags
	var on: bool = flags.get("endless", false)
	return on

## Nur nach der sicheren AGI und nur einmal
static func can_continue_endless(lab) -> bool:
	var ending: Dictionary = lab.ending
	return str(ending.get("id", "")) == "aligned" and not endless(lab)

## Weiterspielen: das Sieg-Ende bleibt in flags.won, das Spiel läuft bis END_YEAR_ENDLESS weiter
static func continue_endless(lab) -> void:
	if not can_continue_endless(lab):
		return
	var ending: Dictionary = lab.ending
	var flags: Dictionary = lab.flags
	flags["won"] = ending.duplicate(true)
	flags["endless"] = true
	lab.ending = {}
	lab._news(lab.tr("[color=#ffd25a]Endlosmodus:[/color] Die AGI ist sicher in der Welt – dein Labor macht weiter. Neue Ziele warten, Ruhestand %d.") % D.END_YEAR_ENDLESS)
	lab.revision += 1


# ---------------------------------------------------------------- Erfolge

## Täglich nach den Zielen und beim Setzen eines Endes: neue Erfolge freischalten
static func check_achievements(lab) -> void:
	var ach := _ach(lab)
	for a in D.ACHIEVEMENTS:
		var aid := str(a["id"])
		if not ach.has(aid) and achievement_done(lab, aid):
			unlock(lab, aid)

## Einmal pro Spiel: flags.ach[id] = Tag, lab.unlocks für die UI, Effekt und News
static func unlock(lab, id: String) -> void:
	var ach := _ach(lab)
	if ach.has(id):
		return
	ach[id] = int(lab.day)
	var unlocks: Array = lab.unlocks
	unlocks.append(id)
	var fx: Array = lab.fx
	fx.append("achievement")
	lab._news(lab.tr("[color=#ffd25a]Erfolg freigeschaltet:[/color] %s") % lab.tr(achievement_name(id)))

static func has_achievement(lab, id: String) -> bool:
	return _ach(lab).has(id)

static func achievement_name(id: String) -> String:
	for a in D.ACHIEVEMENTS:
		if str(a["id"]) == id:
			return str(a["name"])
	return id

## flags.ach anlegen, falls es fehlt (alte Spielstände)
static func _ach(lab) -> Dictionary:
	var flags: Dictionary = lab.flags
	if not flags.has("ach") or typeof(flags["ach"]) != TYPE_DICTIONARY:
		flags["ach"] = {}
	var ach: Dictionary = flags["ach"]
	return ach

## Rang der Schwierigkeit (easy 0 … nightmare 3)
static func _diff_rank(lab) -> int:
	return D.DIFFICULTY_ORDER.find(str(lab.difficulty))

static func achievement_done(lab, id: String) -> bool:
	var flags: Dictionary = lab.flags
	var ending: Dictionary = lab.ending
	var won := str(ending.get("id", "")) == "aligned"   # Sieg-Erfolge nur im Moment der sicheren AGI
	match id:
		"first_release": return float(lab.best_rating) > 0.0
		"rating10": return float(lab.best_rating) >= 10.0
		"unicorn": return float(lab.valuation()) >= 1000000000.0
		"billionaire": return float(lab.money) >= 1000000000.0
		"megacampus": return int(lab.office) >= 5
		"own_fab":
			var fab: bool = lab.has_fab
			return fab
		"green_power": return _green_power(lab)
		"team50":
			var staff: Array = lab.staff
			return staff.size() >= 50
		"market_leader": return api_share(lab) >= 50.0
		"helix_control": return flags.get("helix_controlled", false)
		"all_goals":
			for g in D.GOALS:
				if not goal_reached(lab, str(g["id"])):
					return false
			return true
		"win_any": return won
		"win_normal": return won and _diff_rank(lab) >= 1
		"win_hard": return won and _diff_rank(lab) >= 2
		"win_nightmare": return won and _diff_rank(lab) >= 3
		"speedrun": return won and int(lab.year()) < 2028
		"clean_hands": return won and not flags.get("used_gray", false) and not _bench_gamed(lab)
		"safety_first": return won and int(flags.get("incidents", 0)) == 0
		"bootstrapper": return won and float(lab.equity) >= 80.0
		"survivor": return won and flags.get("rescued", false)
		"endless_2040": return endless(lab) and int(lab.year()) >= 2040
		"asi": return goal_reached(lab, "asi")
		"takeover_all":
			for rid in D.RIVALS:
				if str(lab.rival_status(str(rid["id"]))) == "active":
					return false
			return true
		"negotiator": return flags.get("negotiated", false)
		"headhunter": return int(flags.get("headhunted", 0)) >= 3
		"lawmaker": return int(flags.get("laws_supported", 0)) >= 3
		"scandal_free": return int(lab.year()) >= 2026 and int(flags.get("scandals", 0)) == 0 and int(flags.get("incidents", 0)) == 0
		"rival_beater":
			if int(lab.year()) < 2025:
				return false
			var best: float = lab.best_q
			var rs: Dictionary = lab.rivals
			if best <= 0.0 or rs.is_empty():
				return false
			for rid in rs:
				var st: Dictionary = rs[rid]
				if best <= float(st.get("best_q", 0.0)):
					return false
			return true
	return false

## Eigene Kraftwerke decken heute den gesamten Strombedarf von Büro und Rechenzentren (beide > 0)
static func _green_power(lab) -> bool:
	var office_need: float = lab.daily_office_power()
	var dc_need: float = lab.daily_dc_cost()
	var out: float = lab.energy_output()
	return office_need > 0.0 and dc_need > 0.0 and out >= office_need + dc_need

## Wurde je ein Modell mit Benchmark-Trick veröffentlicht (oder ist einer vorgemerkt)?
static func _bench_gamed(lab) -> bool:
	var flags: Dictionary = lab.flags
	if flags.get("bench_gaming_pending", false):
		return true
	var models: Array = lab.models
	for m in models:
		if m.get("gamed", false):
			return true
	return false
