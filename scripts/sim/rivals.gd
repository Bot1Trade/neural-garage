extends RefCounted
## Rivalisierende KI-Labore (D.RIVALS): Veröffentlichungen, AGI-Rennen, Skandale, Marktgewicht,
## Abwerben (Rivale wirbt bei dir ab) und Headhunting (du wirbst beim Rivalen ab).
## Statisches Modul: `lab` ist untypisiert, jeder gelesene Wert wird beim Lesen typisiert.
## Zustand: lab.rivals = {id: {name, best_q, count, next_day, last_q, momentum, scandal_until}},
## lab.rival ist dasselbe Dictionary wie lab.rivals["helix"] (alte Aufrufer und Tests).

const D = preload("res://scripts/sim/data.gd")

const SCANDAL_TEXTS := {
	"giant": ["Interne Mails zeigen, dass Nutzerdaten ohne Erlaubnis ins Training flossen", "Ein Rechenzentrum hat heimlich die Stromgrenzen überschritten"],
	"startup": ["Ihr neues Modell gibt gefährliche Anleitungen heraus", "Ein Datenleck legt Millionen Chat-Verläufe offen"],
	"careful": ["Ein Sicherheitsbericht war geschönt", "Ehemalige Forschende werfen der Leitung Vertuschung vor"],
}


# ---------------------------------------------------------------- Stammdaten & Zustand

## Eintrag aus D.RIVALS ({} wenn unbekannt)
static func data(id: String) -> Dictionary:
	for r in D.RIVALS:
		if r["id"] == id:
			return r
	return {}

## Alle Rivalen-IDs in Anzeige-Reihenfolge
static func ids() -> Array:
	var out := []
	for r in D.RIVALS:
		out.append(str(r["id"]))
	return out

## Startzustand eines Labors
static func default_state(id: String) -> Dictionary:
	var r := data(id)
	return {"name": str(r.get("name", id)), "best_q": float(r.get("start_q", 8.0)), "count": 0,
		"next_day": int(r.get("first_day", 160)), "last_q": 0.0, "momentum": 0.0, "scandal_until": 0}

## Neues Spiel: alle Rivalen auf Start; lab.rival zeigt auf denselben Helix-Eintrag
static func init_state(lab) -> void:
	var rs := {}
	for id in ids():
		rs[id] = default_state(str(id))
	lab.rivals = rs
	lab.rival = rs["helix"]

## Spielstände: fehlende Labore und Schlüssel ergänzen. Alte Spielstände ohne "rivals" übernehmen
## den geladenen Helix-Eintrag (lab.rival). Danach gilt wieder lab.rival == lab.rivals["helix"] (dasselbe Objekt).
static func migrate(lab) -> void:
	var rs: Dictionary = lab.rivals
	if not rs.has("helix"):
		var old: Dictionary = lab.rival
		if not old.is_empty():
			rs["helix"] = old
	for id in ids():
		var rid := str(id)
		if not rs.has(rid) or typeof(rs[rid]) != TYPE_DICTIONARY:
			rs[rid] = default_state(rid)
		var st: Dictionary = rs[rid]
		var def := default_state(rid)
		for k in def:
			if not st.has(k):
				st[k] = def[k]
		st["count"] = int(st["count"])            # JSON liefert Zahlen als float
		st["next_day"] = int(st["next_day"])
		st["scandal_until"] = int(st["scandal_until"])
	lab.rivals = rs
	lab.rival = rs["helix"]

## "active" | "controlled" | "absorbed" (aus den Übernahme-Flags von lab)
static func status(lab, id: String) -> String:
	var flags: Dictionary = lab.flags
	if flags.get("absorbed_" + id, false):
		return "absorbed"
	var cf: String = lab._control_flag(id)
	if flags.get(cf, false):
		return "controlled"
	return "active"

static func _active_ids(lab) -> Array:
	var out := []
	for id in ids():
		if status(lab, str(id)) == "active":
			out.append(str(id))
	return out

## Jahr, ab dem dieses Labor die AGI verkünden kann
static func agi_year(lab, id: String) -> int:
	var r := data(id)
	return int(lab.rival_agi_year()) + int(r.get("agi_offset", 0))

## Chance, dass eine starke Veröffentlichung die AGI ist: steigt ab dem Stichtag über rival_agi_ramp Jahre
## von 30 % auf 100 % (ohne Ramp sofort 100 %). So hat auch ein langsamerer Spieler noch eine Chance.
static func agi_chance(lab, id: String) -> float:
	var ramp: float = lab.dm("rival_agi_ramp")
	if ramp <= 0.0:
		return 1.0
	var start := float(lab.diff_data().get("rival_agi_year", D.RIVAL_AGI_YEAR)) + float(data(id).get("agi_offset", 0))
	var t := D.START_YEAR + float(lab.day) / 365.0
	return clampf(0.3 + 0.7 * (t - start) / ramp, 0.0, 1.0)

## Darf das Labor jetzt die AGI verkünden? Im Endlos-Modus nie.
static func _agi_possible(lab, id: String) -> bool:
	var flags: Dictionary = lab.flags
	if flags.get("endless", false):
		return false
	# Stichtag mit Nachkommastelle (z. B. 2026.9 = Ende Nov. 2026), damit das Rennen knapp ausgeht
	var start := float(lab.diff_data().get("rival_agi_year", D.RIVAL_AGI_YEAR)) + float(data(id).get("agi_offset", 0))
	return float(lab.day) >= (start - D.START_YEAR) * 365.0


# ---------------------------------------------------------------- Markt

## Marktgewicht eines Rivalen: übernommen 0, kontrolliert ×0,4, im Skandal ×0,5
static func appeal(lab, id: String) -> float:
	var st := status(lab, id)
	var r := data(id)
	var rs: Dictionary = lab.rivals
	if st == "absorbed" or r.is_empty() or not rs.has(id):
		return 0.0
	var s: Dictionary = rs[id]
	var eq: float = lab.expected_quality()
	var rel := float(s.get("best_q", 0.0)) / maxf(eq, 0.001)
	var a := pow(clampf(rel, 0.3, 2.0), 1.6) * float(r["weight"]) * float(lab.mult("rival_appeal_mult"))
	if st == "controlled":
		a *= 0.4
	if int(s.get("scandal_until", 0)) > int(lab.day):
		a *= 0.5
	return a

## Attraktivität aller Konkurrenten zusammen (Rivalen + restliche Anbieter)
static func competitor_appeal(lab) -> float:
	var total := 0.0
	for id in ids():
		total += appeal(lab, str(id))
	return total + D.OTHER_APPEAL * float(lab.mult("other_appeal_mult"))


# ---------------------------------------------------------------- Tageslauf

## Täglich: fällige Veröffentlichungen (mit AGI-Prüfung), danach je aktivem Labor ein Skandal-Wurf
static func step(lab) -> void:
	var rs: Dictionary = lab.rivals
	for id in ids():
		var rid := str(id)
		if not rs.has(rid) or status(lab, rid) != "active":
			continue
		var s: Dictionary = rs[rid]
		if int(lab.day) < int(s.get("next_day", 0)):
			continue
		_release(lab, rid, s)
		var ending: Dictionary = lab.ending
		if not ending.is_empty():
			return
	var rng: RandomNumberGenerator = lab.rng
	for id in ids():
		var rid := str(id)
		if not rs.has(rid) or status(lab, rid) != "active":
			continue
		var s: Dictionary = rs[rid]
		if int(s.get("scandal_until", 0)) > int(lab.day):
			continue
		var r := data(rid)
		if rng.randf() < float(r["scandal"]):
			_scandal(lab, rid, s)

static func _release(lab, id: String, s: Dictionary) -> void:
	var r := data(id)
	var rng: RandomNumberGenerator = lab.rng
	var eq: float = lab.expected_quality()
	var momentum := float(s.get("momentum", 0.0))
	var q := eq * rng.randf_range(float(r["q_lo"]), float(r["q_hi"])) * float(lab.mult("rival_q_mult")) * (1.0 + momentum)
	var catchup: float = lab.dm("rival_catchup")   # Gummiband zum besten Modell des Spielers (nur schwere Stufen)
	var player_q: float = lab.best_q
	if catchup > 0.0 and player_q > q:
		q = lerpf(q, player_q * rng.randf_range(0.92, 1.04), catchup)
	s["count"] = int(s.get("count", 0)) + 1
	s["best_q"] = maxf(float(s.get("best_q", 0.0)), q)
	s["last_q"] = q
	s["momentum"] = momentum * 0.5
	var interval := rng.randi_range(int(r["interval_min"]), int(r["interval_max"]))
	s["next_day"] = int(lab.day) + int(interval * float(lab.mult("rival_interval_mult")))
	var col: Color = r["color"]
	lab._news(lab.tr("[color=#%s]%s[/color] veröffentlicht %s-%d (Qualität %.0f).") % [col.to_html(false), r["name"], r["short"], int(s["count"]), q])
	var fx: Array = lab.fx
	fx.append("rival:" + id)
	if _agi_possible(lab, id) and q >= float(lab.agi_q()) and rng.randf() < agi_chance(lab, id):
		lab._set_ending("rival_agi", lab.tr("%s war schneller") % r["short"],
			lab.tr("%s verkündet die erste AGI. Dein Labor wird über Nacht zur Fußnote der Geschichte.") % r["name"])

## Skandal bei einem Rivalen: 60 Tage weniger Marktgewicht, mehr öffentlicher Druck (falls Regulierung existiert)
static func _scandal(lab, id: String, s: Dictionary) -> void:
	var r := data(id)
	var rng: RandomNumberGenerator = lab.rng
	s["scandal_until"] = int(lab.day) + 60
	var flags: Dictionary = lab.flags
	flags["rival_scandals"] = int(flags.get("rival_scandals", 0)) + 1
	if flags.has("reg_pressure"):
		flags["reg_pressure"] = clampf(float(flags["reg_pressure"]) + 2.0, 0.0, 100.0)
	var texts: Array = SCANDAL_TEXTS.get(str(r.get("personality", "giant")), SCANDAL_TEXTS["giant"])
	var text: String = texts[rng.randi() % texts.size()]
	var col: Color = r["color"]
	lab._news(lab.tr("[color=#%s]Skandal bei %s:[/color] %s. Ihre Kundschaft ist verunsichert – gut für dich.") % [col.to_html(false), r["name"], lab.tr(text)])
	lab.revision += 1


# ---------------------------------------------------------------- Abfragen für UI und Berater

## D.RIVALS-Eintrag + Live-Zustand + status, appeal, agi_year, in_scandal, stake ({} für unbekannte IDs)
static func info(lab, id: String) -> Dictionary:
	var r := data(id)
	if r.is_empty():
		return {}
	var out := r.duplicate(true)
	var rs: Dictionary = lab.rivals
	var s: Dictionary = rs.get(id, default_state(id))
	for k in s:
		out[k] = s[k]
	out["name"] = r["name"]
	out["status"] = status(lab, id)
	out["appeal"] = appeal(lab, id)
	out["agi_year"] = agi_year(lab, id)
	out["in_scandal"] = int(s.get("scandal_until", 0)) > int(lab.day)
	out["stake"] = float(lab.stake(id))
	return out

## Aktives Labor mit dem höchsten Bestwert ({} wenn alle kontrolliert/übernommen)
static func leader(lab) -> Dictionary:
	var rs: Dictionary = lab.rivals
	var best := ""
	var best_q := -1.0
	for id in _active_ids(lab):
		var rid := str(id)
		if not rs.has(rid):
			continue
		var s: Dictionary = rs[rid]
		var q := float(s.get("best_q", 0.0))
		if q > best_q:
			best_q = q
			best = rid
	if best == "":
		return {}
	return info(lab, best)

## Stand im AGI-Rennen. rival_agi_year = Jahr, ab dem der Spitzenreiter die AGI verkünden kann.
static func agi_race(lab) -> Dictionary:
	var l := leader(lab)
	var aq: float = lab.agi_q()
	var yr: int = lab.rival_agi_year()
	var rq := 0.0
	var rname := ""
	if not l.is_empty():
		rq = float(l["best_q"])
		rname = str(l["name"])
		yr = int(l["agi_year"])
	var flags: Dictionary = lab.flags
	var danger: bool = not l.is_empty() and not flags.get("endless", false) and rq >= 0.9 * aq and int(lab.year()) >= yr - 1
	return {"player_q": float(lab.best_q), "rival_q": rq, "rival_name": rname, "agi_q": aq, "rival_agi_year": yr, "danger": danger}


# ---------------------------------------------------------------- Abwerbeversuche der Rivalen (Ereignis "poach")

## Chance pro Tag (Fitnessraum halbiert, Schwierigkeit über neg_event_mult)
static func poach_chance(lab) -> float:
	var upgrades: Dictionary = lab.office_upgrades
	var c := D.POACH_CHANCE * float(lab.mult("neg_event_mult"))
	if upgrades.has("gym"):
		c *= 0.5
	return c

## Gibt es überhaupt ein Ziel und einen aktiven Rivalen?
static func poach_ready(lab) -> bool:
	return not _poach_targets(lab).is_empty() and not _active_ids(lab).is_empty()

## Mögliche Ziele [[Index, Gewicht], ...]: Können >= 5, nie die Mitgründung (Index 0); Unzufriedene doppelt
static func _poach_targets(lab) -> Array:
	var out := []
	var staff: Array = lab.staff
	for i in range(1, staff.size()):
		var p: Dictionary = staff[i]
		var skill := int(p.get("skill", 0))
		if skill >= 5:
			var w := float(skill) * (2.0 if float(p.get("morale", 70.0)) < 50.0 else 1.0)
			out.append([i, w])
	return out

## Gewichtete Zufallswahl über lab.rng (-1 = nichts wählbar)
static func _pick(lab, weights: Array) -> int:
	var sum := 0.0
	for w in weights:
		sum += float(w)
	if sum <= 0.0:
		return -1
	var rng: RandomNumberGenerator = lab.rng
	var x := rng.randf() * sum
	for i in range(weights.size()):
		x -= float(weights[i])
		if x < 0.0:
			return i
	return weights.size() - 1

## Abwerbeversuch als Ereignis (kind "poach"); data speichert Personen-ID und Rivalen-ID. false = kein Ziel.
static func push_poach(lab) -> bool:
	var targets := _poach_targets(lab)
	var active := _active_ids(lab)
	if targets.is_empty() or active.is_empty():
		return false
	var tw := []
	for t in targets:
		tw.append(float(t[1]))
	var aw := []
	for aid in active:
		aw.append(float(data(str(aid)).get("poach", 1.0)))
	var ti := _pick(lab, tw)
	var ri := _pick(lab, aw)
	if ti < 0 or ri < 0:
		return false
	var idx: int = targets[ti][0]
	var rid: String = active[ri]
	var staff: Array = lab.staff
	var p: Dictionary = staff[idx]
	var r := data(rid)
	var bonus := roundf(float(p["salary"]) * 0.25)
	var role_name: String = lab.tr(D.ROLES[p["role"]]["name"])
	lab._push_event("poach", lab.tr("Abwerbeversuch!"),
		lab.tr("%s will %s (%s, Können %d) abwerben und bietet deutlich mehr Gehalt.") % [r["name"], p["name"], role_name, int(p["skill"])],
		[[lab.tr("Gegenangebot (+40 % Gehalt)"), lab.tr("Die Person bleibt – dauerhaft teurer.")],
		[lab.tr("Halteprämie (%s)") % lab.fmt_money(bonus), lab.tr("Einmalig 25 % des Jahresgehalts, Stimmung +15. Die Person bleibt.")],
		[lab.tr("Gehen lassen"), lab.tr("Spart Geld, kostet Können. %s bekommt Rückenwind.") % r["short"]]],
		{"person": int(p.get("id", -1)), "staff": idx, "rival": rid, "bonus": bonus}, "poach")
	return true

## Antwort auf "poach". Neue Ereignisse (mit "rival" in data): 0 Gegenangebot, 1 Halteprämie, 2 Gehen lassen.
## Alte Ereignisse (zwei Knöpfe, ohne "rival"): 0 Gegenangebot, 1 Gehen lassen. Die Person wird per ID gefunden.
static func resolve_poach(lab, ev_data: Dictionary, choice: int) -> void:
	var staff: Array = lab.staff
	var idx := -1
	if ev_data.has("person"):
		idx = int(lab._person_index(int(ev_data["person"])))
	else:
		idx = int(ev_data.get("staff", -1))
	if idx <= 0 or idx >= staff.size():
		return   # schon weg – oder die Mitgründung, die nie geht
	var p: Dictionary = staff[idx]
	var rid := str(ev_data.get("rival", "helix"))
	var r := data(rid)
	var leave_choice := 2 if ev_data.has("rival") else 1
	if choice == 0:
		p["salary"] = roundf(float(p["salary"]) * 1.4)
	elif choice == leave_choice:
		lab._news(lab.tr("%s wechselt zu %s.") % [p["name"], str(r.get("name", "Helix Dynamics"))])
		staff.remove_at(idx)
		var rs: Dictionary = lab.rivals
		if rs.has(rid):
			var s: Dictionary = rs[rid]
			s["momentum"] = minf(float(s.get("momentum", 0.0)) + 0.03, D.RIVAL_MOMENTUM_CAP)
		var fx: Array = lab.fx
		fx.append("poach")
	else:
		var bonus := float(ev_data.get("bonus", roundf(float(p["salary"]) * 0.25)))
		lab.book("hire", -bonus)
		p["morale"] = minf(100.0, float(p.get("morale", 70.0)) + 15.0)
		lab._news(lab.tr("%s bleibt dank Halteprämie (%s).") % [p["name"], lab.fmt_money(bonus)])


# ---------------------------------------------------------------- Headhunting (du wirbst beim Rivalen ab)

static func headhunt_cost(lab, _id: String) -> float:
	return D.HEADHUNT_COST * float(lab.inflation())

## "" = möglich, sonst der Grund
static func can_headhunt(lab, id: String) -> String:
	var r := data(id)
	if r.is_empty():
		return lab.tr("Unbekanntes Labor.")
	if status(lab, id) != "active":
		return lab.tr("%s gehört zu dir – dort wirbst du niemanden ab.") % r["name"]
	var flags: Dictionary = lab.flags
	var key := "hh_" + id
	if flags.has(key) and int(lab.day) - int(flags[key]) < D.HEADHUNT_COOLDOWN:
		return lab.tr("Bei %s hast du gerade erst abgeworben. Wieder ab %s.") % [r["short"], lab._date_of(int(flags[key]) + D.HEADHUNT_COOLDOWN)]
	var money: float = lab.money
	if money < headhunt_cost(lab, id):
		return lab.tr("Nicht genug Geld.")
	var staff: Array = lab.staff
	var office: Dictionary = lab.office_data()
	if staff.size() >= int(office["staff"]):
		return lab.tr("Dein Team ist voll. Zieh in ein größeres Büro.")
	return ""

## Bezahlt die Vermittlung ("hire") und legt eine starke Bewerbung (Schlüssel "from") vorn in die Bewerbungen.
## Sie verschwindet bei der nächsten Monats-Auffrischung wie alle anderen.
static func headhunt(lab, id: String) -> String:
	var err := can_headhunt(lab, id)
	if err != "":
		return err
	var r := data(id)
	lab.book("hire", -headhunt_cost(lab, id))
	var rng: RandomNumberGenerator = lab.rng
	var roles := ["research", "engineer", "safety"]
	var role: String = roles[rng.randi() % roles.size()]
	var skill := clampi(5 + rng.randi_range(0, 3), 5, 10)
	var p: Dictionary = lab._make_person(role, skill, 1.5)
	p["from"] = str(r["name"])
	var cands: Array = lab.candidates
	cands.insert(0, p)
	var rs: Dictionary = lab.rivals
	if rs.has(id):
		var s: Dictionary = rs[id]
		s["momentum"] = maxf(float(s.get("momentum", 0.0)) - 0.03, -D.RIVAL_MOMENTUM_CAP)
	var flags: Dictionary = lab.flags
	flags["hh_" + id] = int(lab.day)
	flags["headhunted"] = int(flags.get("headhunted", 0)) + 1
	var role_name: String = lab.tr(D.ROLES[role]["name"])
	lab._news(lab.tr("Abgeworben: [b]%s[/b] (%s, Können %d) von %s wartet bei den Bewerbungen.") % [p["name"], role_name, skill, r["name"]])
	lab.revision += 1
	return ""
