extends RefCounted
## Zufallsereignisse als Tabelle: Kandidaten in fester Reihenfolge, jeder würfelt mit eigenem lab.rng-Wurf –
## aber nur, wenn seine Bedingung erfüllt ist. Höchstens ein Ereignis pro Tag. Negative Ereignisse × mult("neg_event_mult").
## Die älteren Ereignisse löst weiterhin lab.resolve_event auf, die Skandale (NEW_IDS) resolve() hier.
## Zustand: lab.cooldowns (Ereignis-ID -> Tag), lab.flags: "ev_*" (einmalige Ereignisse), "scandals" (Zahl eigener Skandale),
## "scandal_until" (bis zu diesem Tag ×0,75 Nutzer, siehe lab._raw_target), "lobby_count" (Lobbyarbeit, regulation.gd).
## Statisches Modul: `lab` ist untypisiert, jeder gelesene Wert wird beim Lesen typisiert.

const D = preload("res://scripts/sim/data.gd")

## Kandidaten in fester Reihenfolge ("law" = monatliche Abstimmung, ohne Wurf)
const TABLE := ["law", "gray_offer", "journalist", "lawsuit", "poach", "bench_gaming", "hearing", "jailbreak", "gpu",
	"whistleblower", "data_leak", "lobby_scandal", "burnout_story"]
## Ereignisse, die resolve() auflöst (alle anderen: lab.resolve_event, "law": regulation.gd)
const NEW_IDS := ["whistleblower", "data_leak", "lobby_scandal", "burnout_story"]
## So lange schreckt ein eigener Skandal Nutzer ab
const SCANDAL_DAYS := 60
## Mindestabstand (Tage) zwischen zwei gleichen Ereignissen; Abwerben: D.POACH_COOLDOWN
const COOLDOWNS := {"lawsuit": 300, "jailbreak": 250, "gpu": 500, "whistleblower": 400, "data_leak": 500,
	"lobby_scandal": 600, "burnout_story": 365}


# ---------------------------------------------------------------- Tageslauf

## Zufälliger Teil von lab._step_events (läuft nur bei leerer Warteschlange)
static func step(lab) -> void:
	var rng: RandomNumberGenerator = lab.rng
	for id in TABLE:
		var eid := str(id)
		var p := chance(lab, eid)
		if p < 0.0:
			continue   # Bedingung nicht erfüllt → kein Wurf
		if p < 1.0 and rng.randf() >= p:
			continue
		if push(lab, eid):
			return   # höchstens ein Ereignis pro Tag

static func _cd_ok(lab, id: String) -> bool:
	var days: int = D.POACH_COOLDOWN if id == "poach" else int(COOLDOWNS.get(id, 0))
	var ok: bool = lab._cooldown_ok(id, days)
	return ok

static func _start_cd(lab, id: String) -> void:
	var cds: Dictionary = lab.cooldowns
	cds[id] = int(lab.day)

## Tageschance eines Kandidaten; -1 = Bedingung nicht erfüllt (dann wird nicht gewürfelt), 1 = ohne Wurf
static func chance(lab, id: String) -> float:
	var flags: Dictionary = lab.flags
	var neg: float = lab.mult("neg_event_mult")
	var day: int = lab.day
	match id:
		"law":
			return 1.0 if day % 30 == 0 else -1.0
		"gray_offer":
			var banned: bool = lab.law_active("transparency")
			if flags.has("ev_gray") or day <= 240 or banned:
				return -1.0
			return 0.01
		"journalist":
			var used: bool = flags.get("used_gray", false)
			var gray_n: int = lab._released_with_gray()
			if not used or flags.has("ev_journalist") or gray_n <= 0:
				return -1.0
			return 0.006 * neg
		"lawsuit":
			var gray_count: int = lab._released_with_gray()
			if gray_count <= 0 or not _cd_ok(lab, id):
				return -1.0
			return 0.0015 * gray_count * neg
		"poach":
			if not _cd_ok(lab, id):
				return -1.0
			var pc: float = lab._poach_chance()   # 0 = kein Ziel oder kein aktiver Rivale
			return pc if pc > 0.0 else -1.0
		"bench_gaming":
			var br: float = lab.best_rating
			if br <= 0.0 or flags.has("ev_bench"):
				return -1.0
			return 0.003
		"hearing":
			var rep: float = lab.reputation
			var eval_on: bool = lab.law_active("eval_duty")
			var blocked: Dictionary = flags.get("laws_blocked", {})
			if rep < 45.0 or flags.has("ev_hearing") or eval_on or blocked.has("eval_duty"):
				return -1.0
			return 0.01
		"jailbreak":
			var unsafe: int = lab._unsafe_api_model()
			if unsafe < 0 or not _cd_ok(lab, id):
				return -1.0
			return 0.003 * neg
		"gpu":
			var yr: int = lab.year()
			if yr < 2020 or not _cd_ok(lab, id):
				return -1.0
			return 0.0015 * neg
		"whistleblower":
			var hr: float = lab.hidden_risk()
			if hr < 3.0 or not _unhappy_staff(lab) or not _cd_ok(lab, id):
				return -1.0
			return 0.002 * neg
		"data_leak":
			var safety: float = lab.role_skill("safety")
			if not _has_api(lab) or safety >= 5.0 or not _cd_ok(lab, id):
				return -1.0
			return 0.0008 * neg
		"lobby_scandal":
			var lobby := int(flags.get("lobby_count", 0))
			var pr: float = lab.reg_pressure()
			if lobby < 1 or pr < 50.0 or not _cd_ok(lab, id):
				return -1.0
			return 0.002 * neg
		"burnout_story":
			if not _burnout(lab) or not _cd_ok(lab, id):
				return -1.0
			return 0.004 * neg
	return -1.0

## Jemand im Team mit Stimmung unter 40
static func _unhappy_staff(lab) -> bool:
	var staff: Array = lab.staff
	for p in staff:
		if float(p.get("morale", 70.0)) < 40.0:
			return true
	return false

static func _has_api(lab) -> bool:
	var models: Array = lab.models
	for m in models:
		if m["status"] == "api":
			return true
	return false

## Mindestens 8 Leute und mindestens 30 % davon mit Energie unter 20
static func _burnout(lab) -> bool:
	var staff: Array = lab.staff
	if staff.size() < 8:
		return false
	var tired := 0
	for p in staff:
		if float(p.get("energy", 100.0)) < 20.0:
			tired += 1
	return tired * 10 >= staff.size() * 3


# ---------------------------------------------------------------- Ereignisse auslösen

## Ereignis der Tabelle in die Warteschlange (setzt Cooldown bzw. Einmal-Flag). false = ging nicht.
## Ohne Bedingungs- und Würfelprüfung – step() prüft vorher chance(); Tests rufen push() direkt.
static func push(lab, id: String) -> bool:
	var flags: Dictionary = lab.flags
	match id:
		"law":
			var ok_law: bool = lab._push_law()
			return ok_law
		"gray_offer":
			flags["ev_gray"] = true
			lab._push_event("gray_offer", lab.tr("Ein zwielichtiges Angebot"),
				lab.tr("Ein anonymer Händler bietet dir 40 TB „Bücher und Foren-Daten“. Woher sie kommen, will er nicht sagen."),
				[[lab.tr("Kaufen"), lab.tr("Schaltet 'Graue Daten' frei: +30 % Datenqualität, aber rechtlich und ethisch heikel.")], [lab.tr("Ablehnen"), lab.tr("+1 Reputation")]])
			return true
		"journalist":
			flags["ev_journalist"] = true
			lab._push_event("journalist", lab.tr("Eine Journalistin fragt nach"),
				lab.tr("„Stimmt es, dass Ihr Modell mit raubkopierten Büchern trainiert wurde?“"),
				[[lab.tr("Abstreiten"), lab.tr("Keine Folgen – vorerst. Spätere Prozesse werden schwerer zu gewinnen.")], [lab.tr("Offenlegen"), lab.tr("−8 Reputation sofort, dafür ehrlich.")]])
			return true
		"lawsuit":
			_start_cd(lab, id)
			var cost := 40000.0 * float(lab.market())
			lab._push_event("lawsuit", lab.tr("Klage wegen Urheberrecht"),
				lab.tr("Ein Verlagsverband verklagt dein Labor. Vergleichskosten: %s.") % lab.fmt_money(cost),
				[[lab.tr("Vergleich zahlen"), lab.tr("Sicher, aber teuer.")], [lab.tr("Vor Gericht ziehen"), lab.tr("Gewinnen: +3 Reputation. Verlieren: dreifache Kosten, −10 Reputation.")]], {"cost": cost})
			return true
		"poach":
			# Abwerbeversuch eines Rivalen (Auswahl und Auflösung in rivals.gd)
			_start_cd(lab, id)
			var ok_poach: bool = lab._push_poach()
			return ok_poach
		"bench_gaming":
			flags["ev_bench"] = true
			lab._push_event("bench_gaming", lab.tr("Ein kleiner Trick"),
				lab.tr("Dein Team hat die Testfragen der wichtigsten Benchmarks gefunden. Man könnte sie … mittrainieren."),
				[[lab.tr("Machen"), lab.tr("Nächstes Modell +1,5 Bewertung. Fliegt es auf, kostet es viel Reputation.")], [lab.tr("Ablehnen"), lab.tr("+2 Reputation, das Team ist stolz.")]])
			return true
		"hearing":
			flags["ev_hearing"] = true
			lab._push_event("hearing", lab.tr("Anhörung im Parlament"),
				lab.tr("Abgeordnete wollen wissen, wie gefährlich deine Modelle sind."),
				[[lab.tr("Offen aussagen"), lab.tr("+6 Reputation. Ein Gesetz verlangt danach 14 Tage Evaluierung für API-Modelle.")], [lab.tr("Lobbyisten bezahlen"), lab.tr("Kostet Geld, keine Regulierung.")]])
			return true
		"jailbreak":
			var mid: int = lab._unsafe_api_model()
			if mid < 0:
				return false
			_start_cd(lab, id)
			var m: Dictionary = lab.get_model(mid)
			var patch := 15000.0 * float(lab.market())
			lab._push_event("jailbreak", lab.tr("Jailbreak geht viral"),
				lab.tr("Nutzer bringen %s dazu, gefährliche Anleitungen zu schreiben. Screenshots überall.") % m["name"],
				[[lab.tr("Modell zurückziehen"), lab.tr("Kein Umsatz mehr aus diesem Modell, Risiko weg.")], [lab.tr("Notfall-Patch (%s)") % lab.fmt_money(patch), lab.tr("Risiko des Modells −40 %.")], [lab.tr("Ignorieren"), lab.tr("−5 Reputation, Risiko steigt.")]],
				{"model": m["id"], "cost": patch})
			return true
		"gpu":
			_start_cd(lab, id)
			lab.gpu_price_mult = 1.8
			lab.gpu_shortage_days = 90
			lab._info(lab.tr("GPU-Knappheit"), lab.tr("Die Nachfrage nach Chips explodiert. Für 90 Tage kosten Markt-GPUs 80 % mehr (Miete und Kauf). Eine eigene Chipfabrik macht dich unabhängig."))
			return true
		"whistleblower":
			_start_cd(lab, id)
			var fix := 50000.0 * float(lab.market())
			lab._push_event("whistleblower", lab.tr("Eine Whistleblowerin packt aus"),
				lab.tr("Eine unzufriedene Mitarbeiterin hat interne Sicherheitsberichte an die Presse gegeben: Deine Modelle seien gefährlicher, als du öffentlich zugibst."),
				[[lab.tr("Offenlegen und beheben (%s)") % lab.fmt_money(fix), lab.tr("Risiko aller API-Modelle −30 %, −3 Reputation.")],
				[lab.tr("Abstreiten"), lab.tr("Vielleicht glaubt man dir. Wenn nicht: −12 Reputation und ein Skandal.")]],
				{"cost": fix}, "scandal")
			return true
		"data_leak":
			_start_cd(lab, id)
			var fine := 20000.0 * float(lab.market())
			lab._push_event("data_leak", lab.tr("Datenleck!"),
				lab.tr("Unbekannte haben Chat-Verläufe deiner API-Kundschaft erbeutet. Noch weiß es niemand außer dir und deinem Team."),
				[[lab.tr("Offen informieren"), lab.tr("−4 Reputation und %s Bußgeld.") % lab.fmt_money(fine)],
				[lab.tr("Vertuschen"), lab.tr("Mit etwas Glück erfährt es niemand. Sonst: −15 Reputation und ein Skandal.")]],
				{"fine": fine}, "scandal")
			return true
		"lobby_scandal":
			# Die Folgen treten sofort ein; das Ereignis informiert nur
			_start_cd(lab, id)
			lab.reputation = maxf(0.0, float(lab.reputation) - 10.0)
			lab._add_pressure(D.REG_LOBBY_SCANDAL)
			scandal(lab, lab.tr("Deine Lobbyarbeit gegen KI-Gesetze ist aufgeflogen."))
			lab._push_event("lobby_scandal", lab.tr("Lobby-Skandal"),
				lab.tr("Interne Unterlagen zeigen, wie viel Geld dein Labor ausgegeben hat, um KI-Gesetze zu verhindern.\n\nReputation −10, der öffentliche Druck steigt um 10, und die Kundschaft meidet dich eine Weile."),
				[["OK"]], {}, "scandal")
			return true
		"burnout_story":
			_start_cd(lab, id)
			var staff: Array = lab.staff
			var wellness := 3000.0 * float(staff.size()) * float(lab.inflation())
			lab._push_event("burnout_story", lab.tr("Burnout-Reportage"),
				lab.tr("Ein großes Magazin berichtet über erschöpfte Leute in deinem Labor: Nächte im Büro, kaum Urlaub, leere Blicke."),
				[[lab.tr("Wellness-Programm (%s)") % lab.fmt_money(wellness), lab.tr("Stimmung +15 und Energie +20 für alle.")],
				[lab.tr("Ignorieren"), lab.tr("−5 Reputation, Stimmung −5 im ganzen Team.")]],
				{"cost": wellness}, "scandal")
			return true
	return false


# ---------------------------------------------------------------- Skandale

## Eigener Skandal: Zähler, 60 Tage weniger Nutzer (lab._raw_target), Effekt und News
static func scandal(lab, text: String) -> void:
	var flags: Dictionary = lab.flags
	flags["scandals"] = int(flags.get("scandals", 0)) + 1
	flags["scandal_until"] = int(lab.day) + SCANDAL_DAYS
	var fx: Array = lab.fx
	fx.append("scandal")
	lab._news(lab.tr("[color=#f77]Skandal:[/color] %s Für %d Tage meiden dich viele Nutzer.") % [text, SCANDAL_DAYS])
	lab.revision += 1

## Läuft gerade ein eigener Skandal?
static func in_scandal(lab) -> bool:
	var flags: Dictionary = lab.flags
	return int(flags.get("scandal_until", 0)) > int(lab.day)

## Antworten auf die neuen Ereignisse (lab.resolve_event ruft das im letzten match-Zweig auf)
static func resolve(lab, ev: Dictionary, choice: int) -> void:
	var data: Dictionary = ev.get("data", {})
	var rng: RandomNumberGenerator = lab.rng
	match str(ev.get("id", "")):
		"whistleblower":
			if choice == 0:
				var cost := float(data.get("cost", 50000.0 * float(lab.market())))
				lab.book("other", -cost)
				var models: Array = lab.models
				for m in models:
					if m["status"] == "api":
						m["risk"] = float(m["risk"]) * 0.7
				lab.reputation = maxf(0.0, float(lab.reputation) - 3.0)
				lab._news(lab.tr("Du legst die Sicherheitsberichte offen und lässt nachbessern (%s). Die Presse lobt die Ehrlichkeit – ein wenig.") % lab.fmt_money(cost))
			elif rng.randf() < 0.5:
				lab.reputation = maxf(0.0, float(lab.reputation) - 12.0)
				scandal(lab, lab.tr("Die Whistleblowerin legt Beweise nach – dein Dementi war gelogen."))
			else:
				lab._news(lab.tr("Die Geschichte der Whistleblowerin verläuft im Sande."))
		"data_leak":
			if choice == 0:
				var fine := float(data.get("fine", 20000.0 * float(lab.market())))
				lab.book("fines", -fine)
				lab.reputation = maxf(0.0, float(lab.reputation) - 4.0)
				lab._news(lab.tr("Du informierst die Betroffenen über das Datenleck und zahlst %s Bußgeld.") % lab.fmt_money(fine))
			elif rng.randf() < 0.5:
				lab.reputation = maxf(0.0, float(lab.reputation) - 15.0)
				scandal(lab, lab.tr("Das vertuschte Datenleck ist aufgeflogen."))
			else:
				lab._news(lab.tr("Vom Datenleck erfährt niemand. Vorerst."))
		"lobby_scandal":
			pass   # Folgen sind schon beim Auslösen eingetreten
		"burnout_story":
			var staff: Array = lab.staff
			if choice == 0:
				var wellness := float(data.get("cost", 3000.0 * float(staff.size()) * float(lab.inflation())))
				lab.book("other", -wellness)
				for p in staff:
					p["morale"] = minf(100.0, float(p.get("morale", 70.0)) + 15.0)
					p["energy"] = minf(100.0, float(p.get("energy", 100.0)) + 20.0)
				lab._news(lab.tr("Wellness-Programm gestartet (%s): Das Team atmet auf.") % lab.fmt_money(wellness))
			else:
				lab.reputation = maxf(0.0, float(lab.reputation) - 5.0)
				for p in staff:
					p["morale"] = maxf(0.0, float(p.get("morale", 70.0)) - 5.0)
				lab._news(lab.tr("Du ignorierst die Burnout-Reportage. Im Team wächst der Frust."))
