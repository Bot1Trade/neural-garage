extends RefCounted
## Statische Spieldaten. Balance-Werte hier ändern, nicht in lab.gd.

const START_YEAR := 2016
const END_YEAR := 2036
const AGI_Q := 180.0                # Fallback; die echte Schwelle liefert lab.agi_q() (Schwierigkeit)
const RIVAL_AGI_YEAR := 2030        # Fallback; frühestes Jahr für die Rivalen-AGI liefert lab.rival_agi_year()
## Marktniveau (erwartete Modellqualität) am 1. Januar jedes Jahres ab 2016. Kalibriert am Balance-Bot.
const EXPECTED_BY_YEAR := [12.0, 18.0, 38.0, 62.0, 78.0, 88.0, 100.0, 115.0, 140.0, 150.0, 158.0, 165.0, 172.0, 180.0, 188.0, 196.0, 205.0, 215.0, 225.0, 235.0, 245.0, 255.0]

## Schwierigkeitsgrade: jeder Regler wird an genau einer Stelle in lab.gd angewendet (lab.dm / lab.mult).
## "normal" entspricht dem ursprünglichen Spiel (bis auf Marktanteil-Deckel und teurere späte Techs).
const DIFFICULTY_ORDER := ["easy", "normal", "hard", "nightmare"]
const DIFFICULTIES := {
	"easy": {"name": "Entspannt", "desc": "Mehr Startkapital, ein großzügiger Markt und langsamere Rivalen. Zum Ausprobieren und Genießen.",
		"start_money": 120000.0, "expected_mult": 0.92, "arpu_mult": 1.15, "share_cap": 0.95, "other_appeal_mult": 0.85,
		"salary_mult": 0.9, "gpu_cost_mult": 0.9, "investor_money_mult": 1.2, "investor_rep_add": -5.0, "offer_mult": 1.1,
		"rescue_cooldown": 365.0, "bankrupt_days": 90.0, "tech_rp_mult": 0.9, "late_tech_mult": 0.9, "rp_mult": 1.1,
		"rival_agi_year": 2029.5, "rival_agi_ramp": 2.5, "rival_q_mult": 0.93, "rival_interval_mult": 1.15, "rival_appeal_mult": 0.9, "rival_catchup": 0.0,
		"control_pct": 51.0, "agi_q": 170.0, "agi_risk_model": 1.3, "agi_risk_hidden": 4.0, "incident_mult": 0.7,
		"catastrophe_hr": 10.0, "neg_event_mult": 0.7, "reg_mult": 0.7, "goal_reward_mult": 1.3, "score_mult": 0.75},
	"normal": {"name": "Normal", "desc": "Das Spiel, wie es gedacht ist: faire Startbedingungen, aber die Konkurrenz schläft nicht.",
		"start_money": 80000.0, "expected_mult": 1.0, "arpu_mult": 1.0, "share_cap": 0.9, "other_appeal_mult": 1.0,
		"salary_mult": 1.0, "gpu_cost_mult": 1.0, "investor_money_mult": 1.0, "investor_rep_add": 0.0, "offer_mult": 1.0,
		"rescue_cooldown": 365.0, "bankrupt_days": 60.0, "tech_rp_mult": 1.0, "late_tech_mult": 1.2, "rp_mult": 1.0,
		"rival_agi_year": 2026.7, "rival_agi_ramp": 3.0, "rival_q_mult": 1.0, "rival_interval_mult": 1.0, "rival_appeal_mult": 1.0, "rival_catchup": 0.0,
		"control_pct": 51.0, "agi_q": 180.0, "agi_risk_model": 1.0, "agi_risk_hidden": 3.0, "incident_mult": 1.0,
		"catastrophe_hr": 8.0, "neg_event_mult": 1.0, "reg_mult": 1.0, "goal_reward_mult": 1.0, "score_mult": 1.0},
	"hard": {"name": "Schwer", "desc": "Weniger Geld, ein anspruchsvoller Markt, aggressive Rivalen und strengere Regeln. Für Erfahrene.",
		"start_money": 60000.0, "expected_mult": 1.1, "arpu_mult": 0.85, "share_cap": 0.8, "other_appeal_mult": 1.2,
		"salary_mult": 1.1, "gpu_cost_mult": 1.1, "investor_money_mult": 0.75, "investor_rep_add": 5.0, "offer_mult": 0.8,
		"rescue_cooldown": 730.0, "bankrupt_days": 45.0, "tech_rp_mult": 1.15, "late_tech_mult": 1.4, "rp_mult": 0.92,
		"rival_agi_year": 2027.0, "rival_agi_ramp": 1.0, "rival_q_mult": 1.07, "rival_interval_mult": 0.85, "rival_appeal_mult": 1.2, "rival_catchup": 0.4,
		"control_pct": 75.0, "agi_q": 190.0, "agi_risk_model": 0.8, "agi_risk_hidden": 2.4, "incident_mult": 1.3,
		"catastrophe_hr": 7.0, "neg_event_mult": 1.3, "reg_mult": 1.25, "goal_reward_mult": 0.8, "score_mult": 1.5},
	"nightmare": {"name": "Albtraum", "desc": "Knappe Kassen, gnadenlose Rivalen, keine Notfinanzierung. Helix Dynamics lässt sich nicht kontrollieren.",
		"start_money": 55000.0, "expected_mult": 1.2, "arpu_mult": 0.8, "share_cap": 0.7, "other_appeal_mult": 1.4,
		"salary_mult": 1.2, "gpu_cost_mult": 1.2, "investor_money_mult": 0.55, "investor_rep_add": 10.0, "offer_mult": 0.6,
		"rescue_cooldown": 0.0, "bankrupt_days": 30.0, "tech_rp_mult": 1.2, "late_tech_mult": 1.45, "rp_mult": 0.85,
		"rival_agi_year": 2029.3, "rival_agi_ramp": 0.0, "rival_q_mult": 1.14, "rival_interval_mult": 0.75, "rival_appeal_mult": 1.4, "rival_catchup": 0.8,
		"control_pct": 101.0, "agi_q": 190.0, "agi_risk_model": 0.6, "agi_risk_hidden": 1.8, "incident_mult": 1.6,
		"catastrophe_hr": 6.0, "neg_event_mult": 1.6, "reg_mult": 1.5, "goal_reward_mult": 0.6, "score_mult": 2.0},
}
## Ab diesem Jahr gilt zusätzlich late_tech_mult für Forschungskosten
const LATE_TECH_YEAR := 2024

## Gründer-Profile: Faktoren multiplizieren sich mit der Schwierigkeit (fehlender Schlüssel = 1,0).
## start_money_add / start_rep sind Zuschläge; cofounder_role / cofounder_skill bestimmen die Mitgründung.
const FOUNDER_ORDER := ["balanced", "researcher", "engineer", "seller", "ethicist", "networker"]
const FOUNDERS := {
	"balanced": {"name": "Allrounder", "desc": "Keine besonderen Stärken oder Schwächen.",
		"cofounder_role": "research", "cofounder_skill": 3},
	"researcher": {"name": "Forscherin", "desc": "+15 % Forschungspunkte. Die Mitgründung forscht mit Können 4.",
		"rp_mult": 1.15, "cofounder_role": "research", "cofounder_skill": 4},
	"engineer": {"name": "Ingenieur", "desc": "+15 % Trainingsleistung, GPUs 5 % günstiger. Die Mitgründung arbeitet im Engineering (Können 4).",
		"train_mult": 1.15, "gpu_cost_mult": 0.95, "cofounder_role": "engineer", "cofounder_skill": 4},
	"seller": {"name": "Verkaufstalent", "desc": "+10 % Umsatz pro Nutzer, +3 Reputation zum Start. Die Mitgründung kommt aus dem Vertrieb (Können 4).",
		"arpu_mult": 1.1, "start_rep": 3.0, "cofounder_role": "sales", "cofounder_skill": 4},
	"ethicist": {"name": "Ethikerin", "desc": "Neue Modelle 15 % sicherer, 20 % weniger Vorfälle, +5 Reputation zum Start. Die Mitgründung leitet Safety (Können 4).",
		"risk_mult": 0.85, "incident_mult": 0.8, "start_rep": 5.0, "cofounder_role": "safety", "cofounder_skill": 4},
	"networker": {"name": "Netzwerker", "desc": "+15 % Geld von Investoren, 10 % bessere Angebote und 20.000 $ mehr Startkapital.",
		"investor_money_mult": 1.15, "offer_mult": 1.1, "start_money_add": 20000.0, "cofounder_role": "research", "cofounder_skill": 3},
}

const MONTH_NAMES := ["Jan.", "Feb.", "März", "Apr.", "Mai", "Juni", "Juli", "Aug.", "Sep.", "Okt.", "Nov.", "Dez."]
const MONTH_DAYS_CUM := [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334]

const ROLE_ORDER := ["research", "engineer", "safety", "sales"]
const ROLES := {
	"research": {"name": "Forschung", "color": Color(0.35, 0.65, 1.0), "desc": "Erzeugt Forschungspunkte und hebt die Modellqualität."},
	"engineer": {"name": "Engineering", "color": Color(1.0, 0.7, 0.25), "desc": "Macht das Training schneller (mehr Rechenleistung pro GPU)."},
	"safety": {"name": "Safety", "color": Color(0.4, 0.9, 0.5), "desc": "Senkt das Risiko neuer Modelle. Ohne Safety-Team siehst du das Risiko nicht."},
	"sales": {"name": "Vertrieb", "color": Color(0.9, 0.45, 0.85), "desc": "Mehr Nutzer und Umsatz für deine API-Produkte."},
	"manager": {"name": "Management", "color": Color(0.95, 0.95, 0.95), "desc": "Kümmert sich ums Team: schickt Erschöpfte in Urlaub, verhandelt Gehaltswünsche, hebt die Stimmung. Betreut 6 + 1,5×Können Leute."},
}

## Personal
const VACATION_DAYS := 14
const ENERGY_DRAIN := 0.22            # Energieverlust pro Arbeitstag
const ENERGY_DRAIN_TRAINING := 0.12   # zusätzlich, solange ein Training läuft (Crunch)
const RAISE_MIN_DAYS := 300           # Abstand zwischen Gehaltswünschen
const RAISE_MAX_DAYS := 520
const SALARY_BASE := 30000.0
const SALARY_PER_SKILL := 9000.0

## Beliebtheit: Nutzer verteilen sich nach Attraktivität auf alle Anbieter
const MARKET_USERS := 40000.0     # Nutzerpotenzial 2016 (wächst mit dem Markt)
const ARPU := 0.36                # Umsatz pro Nutzer und Tag
const USER_GROWTH := 0.04         # Anteil der Lücke, der pro Tag aufgeholt wird
const USER_DECAY := 0.006         # Abwanderung pro Tag, wenn das Modell überholt ist
const OTHER_APPEAL := 0.4         # restliche Anbieter am Markt (Nova und Kestrel zählen jetzt einzeln, siehe RIVALS)

## Rivalisierende KI-Labore (Reihenfolge = Anzeige). q_lo/q_hi = Qualitätsband relativ zum Markt,
## interval_* = Tage zwischen Veröffentlichungen, first_day = erste Veröffentlichung, weight = Marktgewicht,
## agi_offset = Jahre nach lab.rival_agi_year(), ab denen das Labor die AGI schaffen kann,
## scandal = Skandal-Chance pro Tag, poach = Gewicht beim Abwerben, pos = [x, z] in der Weltansicht.
const RIVALS := [
	{"id": "helix", "name": "Helix Dynamics", "short": "Helix", "personality": "giant",
		"desc": "Der Gigant: viel Geld, viel Rechenleistung, wirbt gern ab.",
		"q_lo": 0.95, "q_hi": 1.3, "interval_min": 150, "interval_max": 260, "first_day": 160, "start_q": 9.0,
		"weight": 1.0, "agi_offset": 0, "scandal": 0.0004, "poach": 1.0, "pos": [-9.0, -9.0], "color": Color(0.95, 0.4, 0.4)},
	{"id": "nova", "name": "Nova Minds", "short": "Nova", "personality": "startup",
		"desc": "Das Start-up: schnell, billig, unvorsichtig.",
		"q_lo": 0.85, "q_hi": 1.2, "interval_min": 110, "interval_max": 190, "first_day": 120, "start_q": 7.0,
		"weight": 0.45, "agi_offset": 1, "scandal": 0.0009, "poach": 0.6, "pos": [-3.5, -9.5], "color": Color(0.55, 0.6, 1.0)},
	{"id": "kestrel", "name": "Kestrel AI", "short": "Kestrel", "personality": "careful",
		"desc": "Die Vorsichtigen: langsam, gründlich, kaum Skandale.",
		"q_lo": 0.9, "q_hi": 1.22, "interval_min": 200, "interval_max": 320, "first_day": 220, "start_q": 8.0,
		"weight": 0.4, "agi_offset": 2, "scandal": 0.0002, "poach": 0.5, "pos": [-12.5, 2.0], "color": Color(0.5, 0.9, 0.7)},
]
const RIVAL_MOMENTUM_CAP := 0.15   # Schwung durch abgeworbene Leute (±)
const HEADHUNT_COST := 60000.0     # Grundpreis fürs Abwerben bei einem Rivalen (× Inflation)
const HEADHUNT_COOLDOWN := 180     # Tage bis zum nächsten Abwerben beim selben Labor
const POACH_CHANCE := 0.002        # Abwerbeversuch pro Tag (Fitnessraum halbiert)
const POACH_COOLDOWN := 300

## Eigene Hardware
const WEAR_PER_DAY := 0.1         # Zustand sinkt pro Tag (Prozentpunkte)
const MAINT_SHARE := 0.08         # Wartung bei 0 % Zustand kostet 8 % des Kaufpreises
const OFFICE_POWER := 1.2         # Strompreis-Faktor im Büro (Stadtnetz)

## Firmenmarkt: Anteile kaufen (5-%-Schritte), Dividenden kassieren, Rabatte über Beteiligungen.
## value = Börsenwert 2016, yield = jährlicher Gewinn/Wert (Dividende), growth = Wachstum/Jahr,
## perk = Rabatt bei 100 % Anteil (anteilig), kind bestimmt worauf
const COMPANIES := [
	{"id": "helix", "name": "Helix Dynamics", "kind": "ai", "value": 30000000.0, "yield": 0.04, "growth": 0.22, "desc": "Dein großer Rivale. Ab 51 % kontrollierst du Helix – keine AGI-Gefahr mehr von dort."},
	{"id": "nova", "name": "Nova Minds", "kind": "ai", "value": 3000000.0, "yield": 0.05, "growth": 0.15, "desc": "Kleines KI-Labor. Bei 100 % übernimmst du es: weniger Konkurrenz, +Ruf, neue Leute."},
	{"id": "kestrel", "name": "Kestrel AI", "kind": "ai", "value": 7000000.0, "yield": 0.05, "growth": 0.17, "desc": "Mittelgroßes KI-Labor. Bei 100 % übernimmst du es: weniger Konkurrenz, +Ruf, neue Leute."},
	{"id": "siliconix", "name": "Siliconix", "kind": "chip", "value": 40000000.0, "yield": 0.06, "growth": 0.14, "perk": 0.3, "desc": "Großer Chip-Hersteller. Beteiligung senkt deine GPU-Kaufpreise (bis −30 %)."},
	{"id": "nordchip", "name": "Nordchip", "kind": "chip", "value": 8000000.0, "yield": 0.05, "growth": 0.10, "perk": 0.15, "desc": "Kleiner Chip-Hersteller. Beteiligung senkt GPU-Kaufpreise (bis −15 %)."},
	{"id": "skycompute", "name": "SkyCompute", "kind": "cloud", "value": 15000000.0, "yield": 0.06, "growth": 0.16, "perk": 0.3, "desc": "Cloud-Anbieter. Beteiligung senkt deine GPU-Miete (bis −30 %)."},
	{"id": "voltwerk", "name": "VoltWerk Energie", "kind": "energy", "value": 20000000.0, "yield": 0.07, "growth": 0.05, "perk": 0.35, "desc": "Energieversorger. Beteiligung senkt deine Stromkosten (bis −35 %)."},
	{"id": "pixelfunk", "name": "Pixelfunk Media", "kind": "media", "value": 4000000.0, "yield": 0.06, "growth": 0.08, "perk": 0.5, "desc": "Medienhaus. Beteiligung senkt deine Werbekosten (bis −50 %)."},
]
const STAKE_STEP := 5.0           # Prozent pro Kauf/Verkauf
const STAKE_PREMIUM := 1.08       # Aufpreis beim Kauf, Abschlag beim Verkauf 0,95

## Werbekampagnen für ein API-Modell: mehr Nutzer-Potenzial für eine Weile
const ADS := [
	{"id": "online", "name": "Online-Kampagne", "cost": 20000.0, "boost": 0.15, "days": 60},
	{"id": "big", "name": "Große Kampagne (TV, Messen)", "cost": 140000.0, "boost": 0.35, "days": 90},
]

## Eigene Kraftwerke auf Grundstücken: Strom deckt eigene Kosten, Überschuss wird zu 40 % verkauft
const PLANTS := [
	{"id": "solarpark", "name": "Solarpark", "cost": 2000000.0, "output": 1800.0, "year": 2018, "desc": "Sonnenstrom für deine GPUs. Günstig, mittlere Leistung."},
	{"id": "windpark", "name": "Windpark", "cost": 5000000.0, "output": 5200.0, "year": 2021, "desc": "Viel Strom, auch nachts. Teurer im Bau."},
]

const ROADSHOW_COST := 25000.0
const ROADSHOW_DAYS := 30

const OFFICES := [
	{"name": "Garage", "staff": 4, "gpus": 8, "cost": 0.0, "desc": "Wo alles anfängt. Das WLAN reicht bis zur Hälfte."},
	{"name": "Hinterhof-Büro", "staff": 7, "gpus": 24, "cost": 80000.0, "desc": "Zwei Räume, ein Drucker, viel Hoffnung."},
	{"name": "Loft", "staff": 12, "gpus": 64, "cost": 250000.0, "desc": "Backsteinwände und ein Tischkicker. Investoren lieben es."},
	{"name": "Tech-Tower-Etage", "staff": 20, "gpus": 256, "cost": 1200000.0, "desc": "Eine ganze Etage mit Blick über die Stadt."},
	{"name": "Campus", "staff": 35, "gpus": 1024, "cost": 5000000.0, "desc": "Eigene Gebäude, eigene Kantine, eigener Ruf."},
	{"name": "Mega-Campus", "staff": 60, "gpus": 2048, "cost": 25000000.0, "desc": "Eine kleine Stadt nur für dein Labor."},
]

## Büro-Upgrades: einmal kaufen, gelten dauerhaft (auch nach Umzug)
const OFFICE_UPGRADES := [
	{"id": "solar", "name": "Solaranlage", "cost": 60000.0, "min_office": 1, "desc": "Strom für eigene GPUs im Büro −40 %."},
	{"id": "battery", "name": "Batteriespeicher", "cost": 250000.0, "min_office": 2, "desc": "Sonnenstrom auch nachts: Strom im Büro nochmals −20 %."},
	{"id": "coffee", "name": "Kaffeebar", "cost": 25000.0, "min_office": 1, "desc": "+10 % Forschungspunkte. Koffein ist auch eine Architektur."},
	{"id": "meeting", "name": "Konferenzräume", "cost": 150000.0, "min_office": 2, "desc": "+0,04 Modellqualität-Faktor durch bessere Abstimmung."},
	{"id": "gym", "name": "Fitness & Ruheraum", "cost": 500000.0, "min_office": 3, "desc": "Gehaltswünsche fallen nur halb so hoch aus, Abwerben wird seltener."},
	{"id": "hwlab", "name": "Hardware-Labor", "cost": 1500000.0, "min_office": 3, "desc": "+10 % Trainingsleistung auf alle GPUs."},
	{"id": "daycare", "name": "Kita", "cost": 3000000.0, "min_office": 4, "desc": "Bewerbungen sind im Schnitt eine Stufe besser."},
]

## Eigene Rechenzentren: Hardware kaufen statt mieten → nur Strom zahlen
const BUY_DAYS := 250.0          # Kaufpreis = so viele Tage Miete
const UPKEEP_SHARE := 0.12       # Strom/Wartung pro Tag = Anteil der Tagesmiete
const DATACENTERS := [
	{"id": "colo", "name": "Server-Raum (Colocation)", "slots": 512, "cost": 600000.0, "base": 600.0, "year": 2018, "desc": "Ein gemieteter Käfig in einem fremden Rechenzentrum."},
	{"id": "dc", "name": "Rechenzentrum", "slots": 8192, "cost": 6000000.0, "base": 5000.0, "year": 2020, "desc": "Dein eigenes Gebäude voller Server."},
	{"id": "hyper", "name": "Hyperscale-Campus", "slots": 131072, "cost": 50000000.0, "base": 30000.0, "year": 2023, "desc": "Strombedarf einer Kleinstadt. Eigener Netzanschluss."},
]
const LOCATIONS := [
	{"id": "fra", "name": "Innenstadt", "power": 1.3, "build": 1.0, "desc": "Teurer Strom, aber kurze Wege."},
	{"id": "tex", "name": "Industriegebiet", "power": 0.85, "build": 0.9, "desc": "Günstiger Strom und günstiges Bauen."},
	{"id": "isl", "name": "Grüne Energie", "power": 0.55, "build": 1.3, "desc": "Wind- und Solarstrom: Bau teurer, Betrieb sehr günstig."},
]

## Grundstücke auf der Weltkarte: kaufen, dann Rechenzentrum oder Chipfabrik darauf bauen.
## pos = [x, z] in der Weltansicht, loc = Gegend (Strompreis/Baukosten aus LOCATIONS)
const PLOTS := [
	{"id": "p1", "name": "Gewerbehof Mitte", "loc": "fra", "pos": [3.5, -3.0], "price": 200000.0, "year": 2018},
	{"id": "p2", "name": "Altes Postgelände", "loc": "fra", "pos": [7.0, -3.0], "price": 260000.0, "year": 2018},
	{"id": "p3", "name": "Industriegebiet Nord", "loc": "tex", "pos": [3.5, -7.0], "price": 160000.0, "year": 2018},
	{"id": "p4", "name": "Hafenspeicher", "loc": "tex", "pos": [7.0, -7.0], "price": 220000.0, "year": 2019},
	{"id": "p5", "name": "Logistikpark Ost", "loc": "tex", "pos": [10.5, -3.0], "price": 280000.0, "year": 2020},
	{"id": "p6", "name": "Windpark-Gelände", "loc": "isl", "pos": [10.5, -7.0], "price": 450000.0, "year": 2020},
	{"id": "p7", "name": "Solarfeld Süd", "loc": "isl", "pos": [10.5, -10.5], "price": 600000.0, "year": 2021},
	{"id": "p8", "name": "Brache am Fluss", "loc": "tex", "pos": [7.0, -10.5], "price": 350000.0, "year": 2021},
	{"id": "p9", "name": "Technologiepark", "loc": "fra", "pos": [3.5, -10.5], "price": 900000.0, "year": 2022},
	{"id": "p10", "name": "Werksgelände Süd", "loc": "tex", "pos": [5.0, 6.0], "price": 1500000.0, "year": 2022},
	{"id": "p11", "name": "Bahngelände West", "loc": "isl", "pos": [-8.0, -3.5], "price": 2500000.0, "year": 2023},
]
const PLOT_SIZE := 2.8

## Kategorien im Kassenbuch (Finanz-Übersicht)
const LEDGER_NAMES := {
	"api": "API-Umsatz", "grant": "Forschungszuschüsse", "invest": "Investoren", "reward": "Ziel-Prämien",
	"salary": "Gehälter", "rent": "GPU-Miete", "dc": "Rechenzentren (Strom)", "data": "Trainingsdaten",
	"hire": "Einstellungen & Abfindungen", "hardware": "Hardware-Kauf", "building": "Büros, Grundstücke & Bau",
	"chips": "Chip-Entwicklung", "fines": "Strafen, Klagen, Lobby", "other": "Sonstiges",
	"power": "Strom (Büro-GPUs)", "maint": "Wartung", "hw_sale": "Hardware-Verkauf",
	"dividend": "Dividenden", "stake": "Firmenbeteiligungen (Kauf/Verkauf)", "ads": "Werbung", "energy": "Eigene Kraftwerke",
	"license": "Lizenzen & Auflagen",
}

## KI-Gesetze (Reihenfolge = Abstimmungs-Reihenfolge). Ein Gesetz kommt monatlich zur Abstimmung, sobald
## das Jahr erreicht ist und der öffentliche Druck (0–100) mindestens `pressure` beträgt. Logik: regulation.gd
const LAWS := [
	{"id": "eval_duty", "name": "Evaluierungspflicht", "year": 2019, "pressure": 0.0,
		"desc": "API- und Open-Weights-Modelle brauchen mindestens 14 Tage Sicherheits-Evaluierung, sonst gibt es eine Strafe."},
	{"id": "transparency", "name": "Transparenzgesetz", "year": 2021, "pressure": 30.0,
		"desc": "Trainingsdaten müssen offengelegt werden: Graue Daten sind verboten, und wer ein Modell mit grauen Daten veröffentlicht, zahlt eine Strafe und verliert 5 Reputation."},
	{"id": "compute_license", "name": "Compute-Lizenz", "year": 2024, "pressure": 40.0,
		"desc": "Modelle ab 175 Mrd. Parametern brauchen eine teure Lizenz. Ohne Lizenz dauert ihr Training 25 % länger."},
	{"id": "ai_act", "name": "KI-Gesetz", "year": 2025, "pressure": 50.0,
		"desc": "Hochrisiko-Modelle (Risiko über 1,5) kosten beim API-Start eine hohe Strafe und 8 Reputation. Strafen für Sicherheitsvorfälle verdoppeln sich."},
	{"id": "safety_board", "name": "Sicherheitsrat-Pflicht", "year": 2027, "pressure": 60.0,
		"desc": "Ab 10 Leuten müssen mindestens 10 % im Safety-Team arbeiten, sonst wird jede Woche eine Strafe fällig."},
]
const REG_PRESSURE_START := 10.0     # öffentlicher Druck zum Spielstart
const REG_TARGET_PER_YEAR := 6.0     # Zielwert des Drucks: +6 pro Jahr seit START_YEAR (× reg_mult) → 2021 ≈ 40, 2025 ≈ 64
const REG_TARGET_MAX := 90.0         # höchster Zielwert (Ausschläge durch Vorfälle gehen bis 100)
const REG_ADAPT := 0.003             # Anteil der Lücke zum Zielwert, der pro Tag ausgeglichen wird (Ausschläge klingen ab)
const REG_INCIDENT := 6.0            # +Druck pro eigenem Sicherheitsvorfall (Rivalen-Skandal: +2, siehe rivals.gd)
const REG_LOBBY_SCANDAL := 10.0      # +Druck, wenn deine Lobbyarbeit auffliegt
const LAW_RETRY_DAYS := 730          # abgelehntes Gesetz kommt frühestens nach so vielen Tagen wieder
const LOBBY_COST := 250000.0         # Lobbyarbeit gegen ein Gesetz (× Inflation × reg_mult)
const COMPUTE_LICENSE_COST := 2000000.0   # × Inflation × reg_mult
const COMPUTE_LICENSE_SIZE := 10     # ab diesem Größen-Index (175 Mrd.) gilt die Lizenzpflicht
const COMPUTE_LICENSE_SLOWDOWN := 1.25    # ohne Lizenz: Training dauert so viel länger
const AI_ACT_RISK := 1.5             # ab diesem Modellrisiko gilt ein Modell als Hochrisiko
const SAFETY_BOARD_MIN_STAFF := 10   # ab so vielen Leuten gilt die Sicherheitsrat-Pflicht (10 % Safety)
const DC_UPGRADES := [
	{"id": "cooling", "name": "Flüssigkühlung", "cost": 0.25, "power": 0.7, "desc": "Strom −30 %"},
	{"id": "solar", "name": "Solarpark", "cost": 0.4, "power": 0.6, "rep": 3.0, "desc": "Strom −40 %, +3 Reputation"},
	{"id": "network", "name": "Hochgeschwindigkeits-Netz", "cost": 0.3, "perf": 1.15, "desc": "+15 % Leistung in diesem Rechenzentrum"},
	{"id": "expand", "name": "Erweiterung", "cost": 0.6, "slots": 1.5, "desc": "+50 % Stellplätze"},
]

## Eigene Chips
const CHIP_BASE_COST := 4000000.0   # erstes Chip-Projekt, jedes weitere ×1,5
const CHIP_DAYS := 300.0             # Entwicklungsdauer (Engineering beschleunigt)
const CHIP_POWER := 2.2              # Leistung relativ zur Markt-GPU bei Fertigstellung (schlägt auch die nächste Generation); jede weitere Version +15 %
const CHIP_PRICE := 0.6              # Preis relativ zur Markt-GPU (mit Fabrik: ×0,5 zusätzlich)
const FAB_COST := 120000000.0

const FOCUS_KEYS := ["help", "code", "creative", "safety"]
## Fokus-Punkte pro Modell. Mehr in einen Bereich = weniger in die anderen. Ungenutzte Punkte kosten Qualität.
const FOCUS_BUDGET := 10
const FOCUS_NAMES := {"help": "Hilfsbereitschaft", "code": "Coding", "creative": "Kreativität", "safety": "Sicherheit"}

## Was der Markt gerade will. Der Spieler sieht nur Name + Hinweis und lernt den Rest aus den Kritiken.
const ERAS := [
	{"from": 2016, "name": "Forschungs-Ära", "ideal": {"help": 2, "code": 1, "creative": 5, "safety": 1}, "hint": "Fachleute staunen vor allem über Modelle, die überraschende Texte schreiben."},
	{"from": 2019, "name": "Text-Boom", "ideal": {"help": 4, "code": 2, "creative": 4, "safety": 1}, "hint": "Erste Firmen wollen Modelle, die wirklich bei Aufgaben helfen."},
	{"from": 2022, "name": "Chat-Ära", "ideal": {"help": 6, "code": 2, "creative": 2, "safety": 3}, "hint": "Millionen Menschen chatten mit KI. Sie wollen Hilfe – und keine Skandale."},
	{"from": 2024, "name": "Coding-Ära", "ideal": {"help": 3, "code": 6, "creative": 1, "safety": 2}, "hint": "Entwickler sind die zahlungskräftigste Kundschaft."},
	{"from": 2026, "name": "Agenten-Ära", "ideal": {"help": 3, "code": 4, "creative": 1, "safety": 5}, "hint": "Modelle handeln selbstständig. Vertrauen wird zum wichtigsten Verkaufsargument."},
]

## Modellgröße in Milliarden Parametern
const SIZES := [0.01, 0.03, 0.1, 0.3, 1.0, 3.0, 7.0, 13.0, 30.0, 70.0, 175.0, 400.0, 1000.0]

const DATA := {
	"web": {"name": "Web-Crawl", "quality": 0.0, "cost": 0.0, "risk": 1.25, "year": 2016, "desc": "Riesig und gratis – aber voller Müll und Toxizität (+Risiko)."},
	"code": {"name": "Open-Source-Code", "quality": 0.05, "cost": 0.0, "risk": 1.0, "year": 2016, "desc": "Kleiner Qualitätsbonus, stärker je höher dein Coding-Fokus."},
	"books": {"name": "Lizenzierte Bücher", "quality": 0.15, "cost": 6000.0, "risk": 0.9, "year": 2016, "desc": "Sauber und hochwertig. Kostet Lizenzgebühren."},
	"curated": {"name": "Kuratierte Daten", "quality": 0.2, "cost": 30000.0, "risk": 0.7, "year": 2019, "desc": "Von Menschen geprüft. Teuer, aber senkt das Risiko deutlich."},
	"synthetic": {"name": "Synthetische Daten", "quality": 0.15, "cost": 0.0, "risk": 1.0, "year": 2023, "needs_rating": 7.0, "desc": "Dein bestes Modell erzeugt Trainingsdaten. Braucht ein Modell mit Bewertung 7+."},
	"gray": {"name": "Graue Daten", "quality": 0.3, "cost": 0.0, "risk": 1.3, "year": 2016, "legal": true, "desc": "Raubkopierte Bücher und gescrapte Privatdaten. Stark – und illegal."},
}

const TECHS := [
	{"id": "rnn", "kind": "arch", "name": "RNN", "quality": 0.6, "eff": 1.0, "rp": 0, "year": 2016, "req": "", "desc": "Alte Schule. Vergisst nach ein paar Sätzen, worum es ging."},
	{"id": "transformer", "kind": "arch", "name": "Transformer", "quality": 1.0, "eff": 1.0, "rp": 40, "year": 2017, "req": "rnn", "desc": "Attention ist alles, was du brauchst. Großer Qualitätssprung."},
	{"id": "scaling", "kind": "arch", "name": "Skaliertes Pretraining", "quality": 1.15, "eff": 1.25, "rp": 200, "year": 2018, "req": "transformer", "desc": "Mehr Daten, mehr Parameter, effizienteres Training."},
	{"id": "interp", "kind": "safety", "name": "Interpretierbarkeit", "risk": 0.7, "rp": 200, "year": 2018, "req": "transformer", "desc": "Du verstehst, was im Modell passiert. Risiko neuer Modelle −30 %."},
	{"id": "rlhf", "kind": "arch", "name": "RLHF-Chat", "quality": 1.25, "eff": 1.25, "rp": 600, "year": 2020, "req": "scaling", "desc": "Menschliches Feedback macht Modelle hilfreich und gesprächig."},
	{"id": "moe", "kind": "arch", "name": "Mixture of Experts", "quality": 1.35, "eff": 2.0, "rp": 1400, "year": 2022, "req": "rlhf", "desc": "Nur ein Teil des Modells rechnet pro Wort. Training doppelt so effizient."},
	{"id": "constitution", "kind": "safety", "name": "Verfassungs-Training", "risk": 0.6, "rp": 1000, "year": 2022, "req": "rlhf", "desc": "Das Modell lernt Regeln statt nur Beispiele. Risiko neuer Modelle −40 %."},
	{"id": "reasoning", "kind": "arch", "name": "Reasoning", "quality": 1.55, "eff": 1.6, "rp": 3000, "year": 2024, "req": "moe", "desc": "Das Modell denkt nach, bevor es antwortet."},
	{"id": "evals", "kind": "safety", "name": "Automatische Evals", "risk": 0.7, "rp": 2000, "year": 2024, "req": "constitution", "desc": "Tausende Tests pro Nacht. Risiko neuer Modelle −30 %."},
	{"id": "chipdesign", "kind": "infra", "name": "Eigenes Chip-Design", "rp": 1500, "year": 2021, "req": "scaling", "desc": "Schaltet Chip-Projekte frei: eigene KI-Beschleuniger, stärker und günstiger als Markt-GPUs."},
	{"id": "fab", "kind": "infra", "name": "Chip-Fertigung", "rp": 4000, "year": 2025, "req": "chipdesign", "desc": "Erlaubt den Bau einer eigenen Chipfabrik: Chips noch billiger, keine Lieferengpässe."},
	{"id": "agents", "kind": "arch", "name": "Agenten", "quality": 1.75, "eff": 1.5, "rp": 6000, "year": 2027, "req": "reasoning", "desc": "Modelle planen und handeln selbst. Der Weg zur AGI."},
]

## Investoren-Runden: Reputation nötig, Geld gegen Anteile
const INVESTORS := [
	{"name": "Angel-Investorin", "rep": 0.0, "year": 2016, "money": 150000.0, "equity": 8.0},
	{"name": "Seed-Runde", "rep": 12.0, "year": 2017, "money": 600000.0, "equity": 10.0},
	{"name": "Series A", "rep": 28.0, "year": 2018, "money": 3000000.0, "equity": 15.0},
	{"name": "Series B", "rep": 45.0, "year": 2020, "money": 12000000.0, "equity": 15.0},
	{"name": "Series C", "rep": 62.0, "year": 2022, "money": 40000000.0, "equity": 12.0},
	{"name": "Series D", "rep": 78.0, "year": 2024, "money": 120000000.0, "equity": 10.0},
]

## Gewichtung, wenn mehrere API-Modelle parallel laufen (sie kannibalisieren sich)
const STACK_WEIGHTS := [1.0, 0.35, 0.12, 0.05]

const GOALS := [
	{"id": "train1", "text": "Trainiere dein erstes Modell"},
	{"id": "release1", "text": "Veröffentliche ein Modell"},
	{"id": "staff3", "text": "Hab 3 Leute im Team"},
	{"id": "transformer", "text": "Erforsche den Transformer"},
	{"id": "rating7", "text": "Erreiche eine Bewertung von 7+"},
	{"id": "loft", "text": "Zieh in den Loft um"},
	{"id": "rev1m", "text": "Mach insgesamt 1 Mio. $ Umsatz"},
	{"id": "beat_rival", "text": "Übertriff das beste Modell von Helix Dynamics"},
	{"id": "rlhf", "text": "Erforsche RLHF-Chat"},
	{"id": "campus", "text": "Zieh auf den Campus"},
	{"id": "datacenter", "text": "Baue dein erstes eigenes Rechenzentrum"},
	{"id": "rating9", "text": "Erreiche eine Bewertung von 9+"},
	{"id": "reasoning", "text": "Erforsche Reasoning"},
	{"id": "chip", "text": "Entwickle deinen ersten eigenen Chip"},
	{"id": "agents", "text": "Erforsche Agenten"},
	{"id": "agi", "text": "Veröffentliche eine sichere AGI (Agenten, Qualität ≥ AGI-Schwelle)"},
]

## Endlosmodus (nach der sicheren AGI weiterspielen): Ruhestand-Ende in diesem Jahr statt der Übernahme 2036
const END_YEAR_ENDLESS := 2050
## Marktniveau nach dem Ende von EXPECTED_BY_YEAR: so viel mehr pro Jahr (nur im Endlosmodus erreichbar)
const EXPECTED_GROWTH_LATE := 10.0
## Zusätzliche Ziele nur im Endlosmodus (werden auch in flags.goals erfasst und belohnt)
const ENDLESS_GOALS := [
	{"id": "year2040", "text": "Führe dein Labor bis ins Jahr 2040"},
	{"id": "share60", "text": "Erreiche mit deinen API-Modellen zusammen 60 % Marktanteil"},
	{"id": "billion", "text": "Hab 1 Mrd. $ auf dem Konto"},
	{"id": "asi", "text": "Veröffentliche eine sichere Superintelligenz (Agenten, Qualität ≥ 1,5 × AGI-Schwelle)"},
]

## Erfolge (pro Spiel in flags.ach, dauerhaft im Profil der UI). hidden = Beschreibung erst nach dem Freischalten sichtbar.
const ACHIEVEMENTS := [
	{"id": "first_release", "name": "Erste Schritte", "desc": "Veröffentliche dein erstes Modell.", "hidden": false},
	{"id": "rating10", "name": "Perfekte Zehn", "desc": "Erreiche mit einem Modell die Bewertung 10/10.", "hidden": false},
	{"id": "unicorn", "name": "Einhorn", "desc": "Dein Labor ist mindestens 1 Mrd. $ wert.", "hidden": false},
	{"id": "billionaire", "name": "Geldspeicher", "desc": "Hab 1 Mrd. $ auf dem Konto.", "hidden": false},
	{"id": "megacampus", "name": "Eine kleine Stadt", "desc": "Zieh auf den Mega-Campus.", "hidden": false},
	{"id": "own_fab", "name": "Eigene Fertigung", "desc": "Baue deine eigene Chipfabrik.", "hidden": false},
	{"id": "green_power", "name": "Grüner Strom", "desc": "Deine Kraftwerke decken an einem Tag den ganzen Strombedarf von Büro und Rechenzentren.", "hidden": false},
	{"id": "team50", "name": "Großfamilie", "desc": "Hab 50 Leute im Team.", "hidden": false},
	{"id": "market_leader", "name": "Marktführer", "desc": "Deine API-Modelle haben zusammen mindestens 50 % Marktanteil.", "hidden": false},
	{"id": "helix_control", "name": "Feindliche Übernahme", "desc": "Kontrolliere Helix Dynamics über deine Anteile.", "hidden": false},
	{"id": "all_goals", "name": "Alles erledigt", "desc": "Erreiche alle 16 Hauptziele in einem Spiel.", "hidden": false},
	{"id": "win_any", "name": "Geschichte geschrieben", "desc": "Veröffentliche eine sichere AGI.", "hidden": false},
	{"id": "win_normal", "name": "Kein Zufall", "desc": "Gewinne auf „Normal“ oder schwerer.", "hidden": false},
	{"id": "win_hard", "name": "Harter Brocken", "desc": "Gewinne auf „Schwer“ oder „Albtraum“.", "hidden": false},
	{"id": "win_nightmare", "name": "Albtraum besiegt", "desc": "Gewinne auf „Albtraum“.", "hidden": false},
	{"id": "speedrun", "name": "Überholspur", "desc": "Veröffentliche die sichere AGI vor 2028.", "hidden": false},
	{"id": "clean_hands", "name": "Saubere Hände", "desc": "Gewinne, ohne je graue Daten oder Benchmark-Tricks zu nutzen.", "hidden": false},
	{"id": "safety_first", "name": "Sicherheit zuerst", "desc": "Gewinne ohne einen einzigen Sicherheitsvorfall.", "hidden": false},
	{"id": "bootstrapper", "name": "Eigenes Geld", "desc": "Gewinne und halte dabei noch mindestens 80 % der Anteile.", "hidden": false},
	{"id": "survivor", "name": "Comeback", "desc": "Gewinne, nachdem dich eine Notfinanzierung vor der Pleite gerettet hat.", "hidden": true},
	{"id": "endless_2040", "name": "Langer Atem", "desc": "Führe dein Labor im Endlosmodus bis 2040.", "hidden": true},
	{"id": "asi", "name": "Superintelligenz", "desc": "Veröffentliche im Endlosmodus eine sichere Superintelligenz.", "hidden": true},
	{"id": "takeover_all", "name": "Monopol", "desc": "Kontrolliere oder übernimm alle rivalisierenden Labore.", "hidden": false},
	{"id": "negotiator", "name": "Verhandlungsgeschick", "desc": "Übernimm eine Firma am Verhandlungstisch.", "hidden": false},
	{"id": "headhunter", "name": "Kopfjagd", "desc": "Wirb dreimal Leute bei rivalisierenden Laboren ab.", "hidden": false},
	{"id": "lawmaker", "name": "Mit am Tisch", "desc": "Unterstütze drei Gesetze zur KI-Regulierung.", "hidden": false},
	{"id": "scandal_free", "name": "Weiße Weste", "desc": "Erreiche 2026 ohne einen Skandal und ohne Sicherheitsvorfall.", "hidden": false},
	{"id": "rival_beater", "name": "An der Spitze", "desc": "Hab ab 2025 ein besseres Modell als alle Rivalen.", "hidden": false},
]

const OUTLETS := ["TechBlick", "Byte-Rundschau", "Der Prompt", "Netzpuls", "Silicon Sentinel", "Code & Kultur"]
const QUOTES := [
	["Ein teurer Zufallsgenerator.", "Wir haben es dreimal getestet. Es wurde nicht besser.", "Die Demo stürzte ab. Vielleicht war das gnädig."],
	["Bemüht, aber klar hinter der Konkurrenz.", "Hat Momente – sehr kurze Momente.", "Für Bastler okay, für alle anderen nicht."],
	["Solide Arbeit ohne Überraschungen.", "Macht, was es soll. Meistens.", "Kein Durchbruch, aber ein ehrlicher Schritt."],
	["Beeindruckend! Das Labor sollte man im Auge behalten.", "Wir haben die Abgabe verpasst, weil wir damit gespielt haben.", "Ein echter Konkurrent für die Großen."],
	["Ein Meilenstein. Die Branche wird darüber reden.", "So fühlt sich die Zukunft an.", "Wir mussten unsere Benchmark-Tabelle neu skalieren."],
]

const FIRST_NAMES := ["Mia", "Jonas", "Aylin", "Mateo", "Priya", "Kenji", "Lena", "Omar", "Sofia", "Lukas", "Zara", "Elif", "Noah", "Amara", "Felix", "Yuki", "Ines", "Tariq", "Nora", "Emil", "Leila", "Hugo", "Mei", "Darius", "Ronja", "Kofi", "Ana", "Viktor"]
const LAST_NAMES := ["Berg", "Okafor", "Nakamura", "Petrov", "Silva", "Kaya", "Novak", "Haddad", "Lindqvist", "Mensah", "Rossi", "Schmidt", "Chen", "Duarte", "Varga", "Ito", "Bauer", "Adeyemi", "Moreau", "Kowalski", "Ivanova", "Sato"]
