extends SceneTree
## Headless-Tests: godot --headless --path . -s tests/run_tests.gd

const Lab = preload("res://scripts/sim/lab.gd")
const D = preload("res://scripts/sim/data.gd")
const Rivals = preload("res://scripts/sim/rivals.gd")
const Events = preload("res://scripts/sim/events.gd")
const Regulation = preload("res://scripts/sim/regulation.gd")
const Bot = preload("res://scripts/sim/bot.gd")
const EnSim = preload("res://scripts/i18n/en_sim.gd")
const EN_UI_PATH := "res://scripts/i18n/en_ui.gd"

var failed := 0
var passed := 0

func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", msg)

func _init() -> void:
	test_setup()
	test_training_and_release()
	test_hire_and_gpus()
	test_research()
	test_save_load()
	test_bankrupt()
	test_offices()
	test_datacenter()
	test_chips()
	test_audio_files()
	test_focus_budget()
	test_advice_and_ledger()
	test_staff_system()
	test_popularity()
	test_hardware()
	test_market()
	test_ads_investors_plants()
	test_negotiation()
	test_difficulty_table()
	test_difficulty_normal_defaults()
	test_difficulty_setup()
	test_difficulty_save_load()
	test_control_and_takeover()
	test_share_cap()
	test_score_and_agi_goal()
	test_rescue_and_bankrupt_days()
	test_ending_final_same_day()
	test_person_ids()
	test_raise_and_poach_by_id()
	test_event_kind()
	test_rival_alias_and_migration()
	test_rival_release_schedule()
	test_rival_control_and_market()
	test_rival_agi_race()
	test_poach_event()
	test_headhunt()
	test_goal_list()
	test_endless_continue()
	test_endless_retired()
	test_endless_goals()
	test_achievements_once()
	test_achievements_not_saved()
	test_win_achievements_by_level()
	test_final_score_mult()
	test_laws_table()
	test_law_effects()
	test_lobbying()
	test_pressure_bounds()
	test_new_events_resolve()
	test_scandal_user_targets()
	test_events_one_per_day()
	test_bot_choices()
	test_i18n_tables()
	print("Tests: %d ok, %d fehlgeschlagen" % [passed, failed])
	quit(1 if failed > 0 else 0)

func new_lab() -> RefCounted:
	var lab := Lab.new()
	lab.setup(42)
	return lab

func lab_with(diff: String, founder_id: String = "balanced") -> RefCounted:
	var lab := Lab.new()
	lab.setup(42, diff, founder_id)
	return lab

func test_setup() -> void:
	var lab := new_lab()
	check(lab.money == 80000.0, "Startgeld")
	check(lab.staff.size() == 1, "Mitgründung da")
	check(lab.candidates.size() == 4, "4 Kandidaten")
	check(lab.date_string() == "1. Jan. 2016", "Datum: " + lab.date_string())

func test_training_and_release() -> void:
	var lab := new_lab()
	var d: Dictionary = lab.default_design()
	check(lab.start_training(d) == "", "Training startet")
	check(lab.start_training(d) != "", "Kein zweites Training")
	var guard := 0
	while lab.models.is_empty() and guard < 400:
		lab.step_day()
		while not lab.event_queue.is_empty() and lab.event_queue[0]["id"] != "model_ready":
			lab.resolve_event(0)
		guard += 1
	check(lab.models.size() == 1, "Modell fertig nach %d Tagen" % guard)
	check(lab.event_queue[0]["id"] == "model_ready", "Release-Dialog")
	lab.resolve_event(1)  # API
	check(lab.models[0]["status"] == "api", "API-Status")
	check(lab.models[0]["rating"] > 0.0, "Bewertung gesetzt")
	check(lab.event_queue[0]["title"].begins_with("Kritiken"), "Kritik-Popup")
	check(lab.api_revenue() > 0.0, "Umsatz > 0")

func test_hire_and_gpus() -> void:
	var lab := new_lab()
	check(lab.hire(0) == "", "Einstellen")
	check(lab.staff.size() == 2, "2 im Team")
	check(lab.rent_gpus(100) == "", "GPUs mieten (gekappt)")
	check(lab.gpu_count() == 8, "Garage max 8 GPUs, ist %d" % lab.gpu_count())
	lab.return_gpus(3)
	check(lab.gpu_count() == 5, "GPUs zurückgeben")
	check(lab.upgrade_office() != "", "Loft zu teuer am Start")

func test_research() -> void:
	var lab := new_lab()
	check(lab.tech_state("transformer") == "future", "Transformer erst 2017")
	lab.day = 400
	lab.rp = 50.0
	check(lab.research("transformer") == "", "Transformer erforschen")
	check(lab.techs.has("transformer"), "Transformer da")
	check(lab.rp == 10.0, "RP abgezogen")

func test_save_load() -> void:
	var lab := new_lab()
	for i in range(50):
		lab.step_day()
		while not lab.event_queue.is_empty():
			lab.resolve_event(0)
	var json := JSON.stringify(lab.to_dict())
	var lab2 := Lab.new()
	lab2.from_dict(JSON.parse_string(json))
	check(lab2.day == lab.day, "Tag geladen")
	check(absf(lab2.money - lab.money) < 0.01, "Geld geladen")
	check(lab2.staff.size() == lab.staff.size(), "Team geladen")
	lab2.step_day()
	check(lab2.day == lab.day + 1, "Weiterspielen nach Laden")

func test_offices() -> void:
	var lab := new_lab()
	lab.money = 10000000.0
	check(lab.buy_office(3) == "", "Büro-Sprung auf Stufe 3")
	check(lab.office == 3, "Büro ist Tech-Tower")
	check(lab.buy_office(2) != "", "Kein Rückschritt")
	var rp_before: float = lab.rp_per_day()
	check(lab.buy_office_upgrade("coffee") == "", "Kaffeebar kaufen")
	check(lab.rp_per_day() > rp_before, "Kaffeebar wirkt")
	check(lab.buy_office_upgrade("coffee") != "", "Kein Doppelkauf")
	check(lab.buy_office_upgrade("daycare") != "", "Kita braucht Campus")

func test_datacenter() -> void:
	var lab := new_lab()
	lab.money = 100000000.0
	check(lab.buy_plot("p6") != "", "Grundstück erst ab 2020")
	check(lab.build_datacenter("colo", "p3") != "", "Ohne Grundstück kein Bau")
	lab.day = 365 * 3
	check(lab.plot_state("p3") == "for_sale", "Grundstück p3 zu kaufen")
	check(lab.buy_plot("p3") == "", "Grundstück kaufen")
	check(lab.plot_state("p3") == "empty", "Grundstück gehört dir")
	check(lab.build_datacenter("colo", "p3") == "", "Colocation auf p3")
	check(lab.plot_state("p3") == "dc", "Grundstück bebaut")
	check(lab.build_datacenter("colo", "p3") != "", "Kein Doppelbau")
	var p0: float = lab.compute_power()
	check(lab.buy_hardware(0, "market", 100) == "", "100 GPUs kaufen")
	check(lab.dc_used(lab.datacenters[0]) == 100, "100 belegt")
	check(lab.compute_power() > p0, "Mehr Leistung")
	var c0: float = lab.daily_dc_cost()
	check(lab.buy_dc_upgrade(0, "cooling") == "", "Kühlung")
	check(lab.daily_dc_cost() < c0, "Kühlung senkt Strom")
	check(lab.buy_hardware(0, "market", 99999) == "", "Bis voll kaufen")
	check(lab.dc_used(lab.datacenters[0]) == lab.dc_slots(lab.datacenters[0]), "Voll")
	lab.scrap_hardware(0, 12)
	check(lab.dc_used(lab.datacenters[0]) == lab.dc_slots(lab.datacenters[0]) - 12, "Verschrotten")
	var json := JSON.stringify(lab.to_dict())
	var lab2 := Lab.new()
	lab2.from_dict(JSON.parse_string(json))
	check(absf(lab2.compute_power() - lab.compute_power()) < 0.01, "RZ gespeichert")

func test_chips() -> void:
	var lab := new_lab()
	lab.money = 5000000000.0
	check(lab.start_chip_project() != "", "Chip braucht Forschung")
	lab.day = 365 * 5
	lab.techs["chipdesign"] = true
	check(lab.start_chip_project() == "", "Chip-Projekt startet")
	lab.investor_stage = 99
	for i in range(400):
		lab.step_day()
		while not lab.event_queue.is_empty():
			lab.resolve_event(0)
	check(lab.chip_version == 1, "Chip NG-1 fertig")
	var chip: Dictionary = lab.hw_unit("custom")
	var market: Dictionary = lab.hw_unit("market")
	check(float(chip["power"]) > float(market["power"]), "Eigener Chip stärker")
	check(float(chip["price"]) < float(market["price"]) * 1.0, "Eigener Chip billiger")
	lab.techs["fab"] = true
	check(lab.build_fab("p1") != "", "Fabrik braucht eigenes Grundstück")
	lab.buy_plot("p1")
	check(lab.build_fab("p1") == "", "Fabrik bauen")
	check(lab.plot_state("p1") == "fab", "Fabrik steht auf p1")
	check(float(lab.hw_unit("custom")["price"]) < float(chip["price"]), "Fabrik senkt Preis")

func test_audio_files() -> void:
	var A = load("res://scripts/ui/audio.gd")
	for path in A.MUSIC:
		var st: AudioStream = load(path)
		check(st != null and st.get_length() > 20.0, "Musik lädt: %s (%.0f s)" % [path, st.get_length() if st else 0.0])
	for k in A.SFX:
		var st: AudioStream = load(A.S + A.SFX[k][0] + ".ogg")
		check(st != null and st.get_length() > 0.0, "Sound lädt: " + k)

func test_focus_budget() -> void:
	var lab := new_lab()
	var all_max := {"help": 10, "code": 10, "creative": 10, "safety": 10}
	check(lab.focus_spent(lab.clamp_focus(all_max)) == 10, "Alles auf 10 wird auf 10 Punkte gekürzt")
	var d: Dictionary = lab.default_design()
	d["focus"] = all_max
	var balanced: Dictionary = d.duplicate(true)
	balanced["focus"] = {"help": 3, "code": 2, "creative": 3, "safety": 2}
	check(absf(lab.evaluate_design(d)["q"] - lab.evaluate_design(balanced)["q"]) < 0.01, "Überbuchung bringt keinen Vorteil")
	var lazy: Dictionary = d.duplicate(true)
	lazy["focus"] = {"help": 1, "code": 0, "creative": 0, "safety": 0}
	check(lab.evaluate_design(lazy)["q"] < lab.evaluate_design(balanced)["q"], "Ungenutzte Punkte kosten Qualität")
	var sc: Dictionary = lab.scale_focus({"help": 1, "code": 1, "creative": 1, "safety": 0})
	check(lab.focus_spent(sc) == 10, "Skalieren ergibt genau 10")
	lab.start_training(d)
	check(lab.focus_spent(lab.training["design"]["focus"]) == 10, "Training speichert gekürzten Fokus")

func test_advice_and_ledger() -> void:
	var lab := new_lab()
	var tips: Array = lab.advice()
	var has_train := false
	for t in tips:
		if String(t["text"]).contains("kein Training"):
			has_train = true
	check(has_train, "Berater meldet: kein Training")
	check(tips.size() > 0 and int(tips[0]["prio"]) >= int(tips[tips.size() - 1]["prio"]), "Tipps sortiert")
	lab.money = 1000.0
	lab.last_cost = 5000.0
	lab.last_income = 0.0
	check(int(lab.advice()[0]["prio"]) >= 100, "Geldnot steht oben")
	var lab2 := new_lab()
	for i in range(40):
		lab2.step_day()
		while not lab2.event_queue.is_empty():
			lab2.resolve_event(0)
	var month: Dictionary = lab2.ledger_month()
	check(month.has("salary") and float(month["salary"]) < 0.0, "Kassenbuch: Gehälter gebucht")
	check(lab2.ledger_days.size() == 30, "Kassenbuch hält 30 Tage")
	var sum := 0.0
	for k in lab2.ledger_year:
		sum += float(lab2.ledger_year[k])
	check(absf((80000.0 + sum) - lab2.money) < 1.0, "Kassenbuch erklärt den Kontostand")

func test_staff_system() -> void:
	var lab := new_lab()
	lab.staff.append(lab._make_person("research", 3))
	var p: Dictionary = lab.staff[1]
	var sal0: float = p["salary"]
	check(float(p["energy"]) == 100.0 and int(p["vacation"]) == 0, "Neue Leute: volle Energie")
	for i in range(200):
		lab._step_staff()
		lab.day += 1
	check(float(p["energy"]) < 70.0, "Energie sinkt mit der Arbeit (%.0f)" % p["energy"])
	var before: float = lab.eff_skill(p)
	check(lab.send_vacation(1) == "", "Urlaub")
	check(lab.eff_skill(p) == 0.0, "Im Urlaub keine Leistung")
	for i in range(14):
		lab._step_staff()
		lab.day += 1
	check(int(p["vacation"]) == 0 and float(p["energy"]) > 90.0, "Erholt zurück")
	check(lab.eff_skill(p) > before, "Nach Urlaub mehr Leistung")
	lab._grow_staff()
	check(float(p["salary"]) == sal0, "Gehalt steigt nicht automatisch")
	p["next_raise"] = lab.day
	lab.event_queue.clear()
	lab._step_staff()
	check(not lab.event_queue.is_empty() and lab.event_queue[0]["id"] == "raise", "Gehaltswunsch als Ereignis")
	lab.resolve_event(0)
	check(float(p["salary"]) > sal0, "Gehaltserhöhung angenommen")
	# Manager übernimmt
	var lab2 := new_lab()
	lab2.staff.append(lab2._make_person("manager", 5))
	lab2.staff.append(lab2._make_person("research", 3))
	check(lab2.managed(), "Manager betreut das Team")
	lab2.staff[2]["energy"] = 20.0
	lab2.day = 7
	lab2._step_staff()
	check(int(lab2.staff[2]["vacation"]) > 0, "Manager schickt Erschöpfte in Urlaub")
	lab2.staff[2]["next_raise"] = lab2.day
	lab2.event_queue.clear()
	lab2._step_staff()
	check(lab2.event_queue.is_empty(), "Manager verhandelt Gehaltswunsch selbst")

func test_popularity() -> void:
	var lab := new_lab()
	var d: Dictionary = lab.default_design()
	d["arch"] = "rnn"
	lab.start_training(d)
	var guard := 0
	while lab.models.is_empty() and guard < 400:
		lab.step_day()
		var eg := 0
		while not lab.event_queue.is_empty() and lab.event_queue[0]["id"] != "model_ready" and eg < 50:
			lab.resolve_event(0)
			eg += 1
		guard += 1
	check(not lab.models.is_empty(), "Popularität: Modell fertig (%d Tage)" % guard)
	if lab.models.is_empty():
		return
	lab.event_queue.clear()
	var id: int = lab.models[0]["id"]
	lab.release_model(id, "api")
	var m: Dictionary = lab.get_model(id)
	var u0: float = m["users"]
	check(u0 > 0.0, "Start-Hype: erste Nutzer")
	for i in range(60):
		lab._step_users()
	check(float(m["users"]) > u0 * 2.0, "Nutzer wachsen (%.0f → %.0f)" % [u0, m["users"]])
	var peak: float = m["users"]
	lab.day += 365 * 2
	for i in range(30):
		lab._step_users()
	check(float(m["users"]) < peak and float(m["users"]) > peak * 0.7, "Veraltetes Modell verliert Nutzer nur langsam")
	check(lab.model_revenue(m) > 0.0 and lab.popularity(m) > 0.0, "Umsatz und Beliebtheit")

func test_hardware() -> void:
	var lab := new_lab()
	lab.money = 1000000.0
	var p0: float = lab.compute_power()
	check(lab.buy_office_hw("market", 4) == "", "GPUs fürs Büro kaufen")
	check(lab.gpu_count() == 6, "Büro: 2 gemietet + 4 gekauft")
	check(lab.compute_power() > p0, "Mehr Leistung")
	check(lab.daily_office_power() > 0.0, "Gekaufte GPUs kosten Strom")
	var pw: float = lab.daily_office_power()
	lab.money = 1000000.0
	lab.office = 1
	lab.buy_office_upgrade("solar")
	check(lab.daily_office_power() < pw * 0.7, "Solaranlage senkt Strom")
	for i in range(300):
		lab._step_hw()
	check(lab.hw_avg_cond(lab.office_hw) < 75.0, "Hardware nutzt sich ab")
	var worn: float = lab.compute_power()
	check(lab.maintain_office() == "", "Wartung")
	check(lab.compute_power() > worn, "Wartung bringt Leistung zurück")
	var m0: float = lab.money
	lab.day += 365
	var v: float = lab.sell_office_hw(2)
	check(v > 0.0 and lab.money > m0 and lab.gpu_count() == 4, "Verkaufen bringt Geld")

func test_market() -> void:
	var lab := new_lab()
	lab.money = 500000000.0
	lab._init_companies()
	var rent0: float = lab.rent_price(1)
	var buy0: float = lab.hw_unit("market")["price"]
	check(lab.buy_stake("skycompute") == "" and lab.stake("skycompute") == 5.0, "5 % SkyCompute gekauft")
	check(lab.rent_price(1) < rent0, "Cloud-Beteiligung senkt Miete")
	for i in range(4):
		lab.buy_stake("siliconix")
	check(float(lab.hw_unit("market")["price"]) < buy0, "Chip-Beteiligung senkt Kaufpreis")
	var m0: float = lab.money
	lab._step_market()
	check(lab.daily_dividends() > 0.0 and lab.ledger_today.has("dividend"), "Dividenden fließen")
	check(lab.sell_stake("skycompute") == "" and lab.money > m0, "Anteile verkaufen")
	for i in range(11):
		lab.buy_stake("helix")
	check(lab.controls("helix") and lab.flags.get("helix_controlled", false), "Helix ab 51 % kontrolliert")
	var cnt: int = lab.rival["count"]
	lab.rival["next_day"] = 0
	lab._step_rival()
	check(int(lab.rival["count"]) == cnt, "Kontrollierte Helix veröffentlicht keine Konkurrenzmodelle")
	for i in range(20):
		lab.buy_stake("nova")
	check(lab.absorbed_labs() == 1, "Nova Minds übernommen")

func test_ads_investors_plants() -> void:
	var lab := new_lab()
	lab.money = 50000000.0
	var d: Dictionary = lab.default_design()
	lab.start_training(d)
	var guard := 0
	while lab.models.is_empty() and guard < 400:
		lab.step_day()
		lab.event_queue.clear()
		guard += 1
	check(not lab.models.is_empty(), "Werbung: Modell fertig (%d Tage)" % guard)
	if lab.models.is_empty():
		return
	var id: int = lab.models[0]["id"]
	lab.release_model(id, "api")
	var m: Dictionary = lab.get_model(id)
	var t0: float = lab.target_users(m)
	check(lab.start_campaign(id, "online") == "", "Werbung starten")
	check(lab.target_users(m) > t0 * 1.1, "Werbung erhöht Nutzer-Potenzial")
	check(lab.start_campaign(id, "big") != "", "Nur eine Kampagne gleichzeitig")
	check(lab.start_roadshow() == "", "Roadshow starten")
	lab.event_queue.clear()
	lab.day = int(lab.flags["roadshow_until"])
	lab._step_roadshow()
	check(not lab.event_queue.is_empty() and lab.event_queue[0]["id"] == "offer", "Roadshow bringt Angebot")
	var eq: float = lab.equity
	var mon: float = lab.money
	lab.resolve_event(0)
	check(lab.equity < eq and lab.money > mon, "Angebot angenommen")
	lab.day = 365 * 6
	lab.buy_plot("p3")
	check(lab.build_plant("solarpark", "p3") == "", "Solarpark bauen")
	check(lab.plot_state("p3") == "plant" and lab.energy_output() > 0.0, "Kraftwerk liefert Strom")
	check(lab._energy_credit(100.0) > 100.0, "Überschuss wird verkauft")

func test_negotiation() -> void:
	var lab := new_lab()
	lab.money = 50000000.0
	lab._init_companies()
	check(lab.start_negotiation("nova") == "", "Verhandlung starten")
	var reserve: float = lab.negotiation("nova")["reserve"]
	check(reserve > lab.remaining_value("nova"), "Mindestpreis über dem Restwert")
	var r: Dictionary = lab.make_offer("nova", reserve * 0.5, 0.0)
	check(r["result"] == "insulted" and int(lab.negotiation("nova")["patience"]) == 1, "Lowball verärgert (Geduld −2)")
	check(float(r["counter"]) >= reserve, "Gegenangebot mindestens Mindestpreis")
	var m0: float = lab.money
	r = lab.accept_counter("nova")
	check(r["result"] == "accept" and lab.stake("nova") == 100.0, "Gegenangebot angenommen → übernommen")
	check(lab.money < m0 and lab.absorbed_labs() == 1, "Bezahlt, Labor eingegliedert")
	# Bezahlung mit Aktien
	var eq0: float = lab.equity
	lab.start_negotiation("pixelfunk")
	var res2: float = lab.negotiation("pixelfunk")["reserve"]
	var stock: float = minf(lab.max_stock_offer(), 10.0)
	var cash: float = maxf(0.0, res2 - lab.offer_worth(0.0, stock)) * 1.01
	r = lab.make_offer("pixelfunk", cash, stock)
	check(r["result"] == "accept" and lab.equity < eq0, "Übernahme teils mit eigenen Anteilen")
	# Geduld aufbrauchen
	lab.start_negotiation("kestrel")
	var res3: float = lab.negotiation("kestrel")["reserve"]
	for i in range(3):
		r = lab.make_offer("kestrel", res3 * 0.85, 0.0)
	check(r["result"] == "walkaway", "Nach 3 zu niedrigen Angeboten Abbruch")
	check(lab.can_negotiate("kestrel") != "", "Danach ein Jahr Sperre")

func test_bankrupt() -> void:
	var lab := new_lab()
	lab.money = -1.0
	lab.investor_stage = 99
	for i in range(70):
		lab.step_day()
		while not lab.event_queue.is_empty():
			lab.resolve_event(1)
	check(lab.ending.get("id", "") == "bankrupt", "Pleite-Ende")

# ---------------------------------------------------------------- Schwierigkeit, Gründer, Fehlerkorrekturen

const KNOBS := ["start_money", "expected_mult", "arpu_mult", "share_cap", "other_appeal_mult", "salary_mult",
	"gpu_cost_mult", "investor_money_mult", "investor_rep_add", "offer_mult", "rescue_cooldown", "bankrupt_days",
	"tech_rp_mult", "late_tech_mult", "rp_mult", "rival_agi_year", "rival_q_mult", "rival_interval_mult",
	"rival_appeal_mult", "rival_catchup", "control_pct", "agi_q", "agi_risk_model", "agi_risk_hidden",
	"incident_mult", "catastrophe_hr", "neg_event_mult", "reg_mult", "goal_reward_mult", "score_mult"]

func test_difficulty_table() -> void:
	check(D.DIFFICULTY_ORDER.size() == 4, "4 Schwierigkeitsstufen")
	for lvl in D.DIFFICULTY_ORDER:
		check(D.DIFFICULTIES.has(lvl), "Stufe %s definiert" % lvl)
		var dd: Dictionary = D.DIFFICULTIES.get(lvl, {})
		check(dd.has("name") and dd.has("desc"), "Stufe %s hat Name und Beschreibung" % lvl)
		var missing := []
		for k in KNOBS:
			if not dd.has(k):
				missing.append(k)
		check(missing.is_empty(), "Stufe %s hat alle Regler (fehlt: %s)" % [lvl, str(missing)])
	for f in D.FOUNDER_ORDER:
		var fd: Dictionary = D.FOUNDERS.get(f, {})
		check(fd.has("name") and fd.has("desc"), "Gründer %s hat Name und Beschreibung" % f)

func test_difficulty_normal_defaults() -> void:
	var lab := new_lab()
	check(lab.difficulty == "normal" and lab.founder == "balanced", "Standard: Normal + Allrounder")
	check(lab.difficulty_name() == "Normal" and lab.founder_name() == "Allrounder", "Namen der Standard-Stufe")
	check(lab.money == 80000.0 and lab.reputation == 0.0, "Normal: Startgeld wie bisher")
	check(lab.tech_cost("transformer") == 40.0, "Normal: Transformer kostet 40 FP")
	check(lab.tech_cost("reasoning") == 3600.0, "Normal: späte Techs 20 %% teurer (%.0f)" % lab.tech_cost("reasoning"))
	check(lab.agi_q() == 180.0 and lab.rival_agi_year() == 2026 and lab.bankrupt_days() == 60, "Normal: AGI 180, Helix-AGI ab Ende 2026, Pleite nach 60 Tagen")
	check(lab.staff[0]["role"] == "research" and int(lab.staff[0]["skill"]) == 3, "Normal: Mitgründung Forschung 3")
	check(lab.control_threshold("helix") == 51.0, "Normal: Helix ab 51 %")
	check(lab.mult("expected_mult") == 1.0 and lab.mult("arpu_mult") == 1.0, "Normal: Faktoren 1,0")

func test_difficulty_setup() -> void:
	var lab := lab_with("hard", "seller")
	check(lab.difficulty == "hard" and lab.founder == "seller", "Stufe und Gründer gesetzt")
	check(lab.money == 60000.0 and lab.reputation == 3.0, "Schwer + Verkaufstalent: 60k, +3 Ruf")
	check(lab.staff[0]["role"] == "sales" and int(lab.staff[0]["skill"]) == 4, "Verkaufstalent: Mitgründung Vertrieb 4")
	check(absf(lab.mult("arpu_mult") - 0.85 * 1.1) < 0.0001, "Faktoren multiplizieren sich")
	check(lab.tech_cost("transformer") == 46.0, "Schwer: Transformer 46 FP")
	check(lab.agi_q() == 190.0 and lab.rival_agi_year() == 2027 and lab.control_threshold("helix") == 75.0, "Schwer: AGI 190, Helix-AGI 2027, Kontrolle ab 75 %")
	var ref := new_lab()
	check(absf(lab.expected_quality() - ref.expected_quality() * 1.1) < 0.001, "Schwer: Markt erwartet 10 % mehr")
	var easy := lab_with("easy", "networker")
	check(easy.money == 140000.0, "Entspannt + Netzwerker: 120k + 20k")
	var res := lab_with("normal", "researcher")
	check(absf(res.mult("rp_mult") - 1.15) < 0.0001 and int(res.staff[0]["skill"]) == 4, "Forscherin: +15 % FP, Mitgründung 4")
	var bad := lab_with("quatsch", "niemand")
	check(bad.difficulty == "normal" and bad.founder == "balanced" and bad.money == 80000.0, "Unbekannte IDs → Normal/Allrounder")

func test_difficulty_save_load() -> void:
	var lab := lab_with("hard", "engineer")
	var json := JSON.stringify(lab.to_dict())
	var d: Dictionary = JSON.parse_string(json)
	check(int(d.get("save_version", 0)) == 2, "Spielstand-Version 2")
	var lab2 := Lab.new()
	lab2.from_dict(JSON.parse_string(json))
	check(lab2.difficulty == "hard" and lab2.founder == "engineer", "Schwierigkeit und Gründer geladen")
	# alter Spielstand ohne die neuen Schlüssel → Normal/Allrounder, auch in einem vorher anders eingestellten Labor
	d.erase("difficulty")
	d.erase("founder")
	d.erase("next_person_id")
	d.erase("save_version")
	for p in d["staff"]:
		p.erase("id")
	for p in d["candidates"]:
		p.erase("id")
	var lab3 := lab_with("nightmare", "seller")
	lab3.from_dict(d)
	check(lab3.difficulty == "normal" and lab3.founder == "balanced", "Alter Spielstand: Normal/Allrounder")
	var ids := {}
	for p in lab3.staff + lab3.candidates:
		ids[int(p.get("id", 0))] = true
	check(not ids.has(0) and ids.size() == lab3.staff.size() + lab3.candidates.size(), "Alter Spielstand: Personen bekommen eindeutige IDs")

func test_control_and_takeover() -> void:
	var lab := new_lab()
	lab.money = 500000000.0
	lab._init_companies()
	for i in range(11):
		lab.buy_stake("helix")
	check(lab.controls("helix") and lab.flags.get("helix_controlled", false), "Helix ab 51 % kontrolliert")
	var rep0: float = lab.reputation
	var q0: int = lab.event_queue.size()
	check(lab.sell_stake("helix") == "", "Helix-Anteile bleiben verkaufbar")
	check(not lab.controls("helix") and not lab.flags.get("helix_controlled", false), "Unter 51 % verkauft → Kontrolle entzogen")
	lab.buy_stake("helix")
	check(lab.flags.get("helix_controlled", false), "Wieder 55 % → wieder kontrolliert")
	check(lab.reputation == rep0 and lab.event_queue.size() == q0, "Übernahme-Bonus nur einmal")
	for i in range(20):
		lab.buy_stake("nova")
	check(lab.absorbed_labs() == 1, "Nova Minds übernommen")
	check(lab.sell_stake("nova") != "" and lab.stake("nova") == 100.0, "Übernommenes Labor ist nicht verkaufbar")
	var hard := lab_with("hard")
	hard.money = 500000000.0
	for i in range(11):
		hard.buy_stake("helix")
	check(not hard.controls("helix") and not hard.flags.get("helix_controlled", false), "Schwer: 55 % reichen nicht")
	for i in range(4):
		hard.buy_stake("helix")
	check(hard.controls("helix") and hard.flags.get("helix_controlled", false), "Schwer: ab 75 % kontrolliert")
	var nm := lab_with("nightmare")
	nm.money = 5000000000.0
	for i in range(20):
		nm.buy_stake("helix")
	check(nm.stake("helix") == 100.0 and not nm.controls("helix") and not nm.flags.get("helix_controlled", false), "Albtraum: Helix nie kontrollierbar")
	check(nm.can_negotiate("helix") != "", "Albtraum: keine Helix-Übernahme per Verhandlung")

func test_share_cap() -> void:
	# ein einzelnes Modell verhält sich wie bisher
	var one := new_lab()
	var eq: float = one.expected_quality()
	one.models.append({"id": 50, "name": "Solo", "q": eq, "fit": 0.8, "status": "api", "users": 0.0, "risk": 0.0})
	var m: Dictionary = one.models[0]
	var total: float = one._total_appeal()
	var mu: float = one.market_users()
	var appeal: float = one.model_appeal(m)
	var sales: float = one.sales_mult()
	var expect := minf(mu * appeal / total * (0.55 + 0.0 / 110.0) * sales, mu * 0.9)
	check(absf(one.target_users(m) - expect) < 0.01, "Einzelnes Modell: Ziel-Nutzer wie bisher")
	# zwei starke Modelle mit Werbung: zusammen nie mehr als share_cap des Marktes
	for lvl in ["normal", "hard"]:
		var lab := lab_with(lvl)
		lab.reputation = 100.0
		var q: float = lab.expected_quality() * 3.0
		for i in range(2):
			lab.models.append({"id": 100 + i, "name": "Stark-%d" % i, "q": q, "fit": 1.0, "status": "api", "users": 0.0, "risk": 0.0, "ad_boost": 0.35, "ad_until": 999999})
		var targets: Dictionary = lab._user_targets()
		var sum := 0.0
		for k in targets:
			sum += float(targets[k])
		var cap: float = lab.market_users() * lab.mult("share_cap")
		check(targets.size() == 2 and sum <= cap * 1.0001, "%s: Ziel-Nutzer zusammen ≤ Deckel (%.0f ≤ %.0f)" % [lvl, sum, cap])
		check(sum >= cap * 0.99, "%s: Deckel greift bei zwei starken Modellen" % lvl)
		check(float(targets[100]) != float(targets[101]), "%s: zweites Modell zählt weniger (STACK_WEIGHTS)" % lvl)
		for i in range(400):
			lab._step_users()
		var pop := 0.0
		for mm in lab.models:
			pop += lab.popularity(mm)
		check(pop <= lab.mult("share_cap") * 100.0 + 0.01, "%s: Marktanteil zusammen ≤ %.0f %% (%.1f)" % [lvl, lab.mult("share_cap") * 100.0, pop])

func test_score_and_agi_goal() -> void:
	var a := new_lab()
	var b := new_lab()
	for lab in [a, b]:
		lab.reputation = 50.0
		lab.best_q = 100.0
	var raw: int = b.score()
	b._set_ending("misaligned", "Test", "Test")
	check(int(b.ending["score"]) == raw, "Endpunkte ohne AGI = Rohpunkte (Normal)")
	a._set_ending("aligned", "Test", "Test")
	check(int(a.ending["score"]) >= 2 * raw, "Sichere AGI verdoppelt die Punkte (%d ≥ 2×%d)" % [int(a.ending["score"]), raw])
	check(int(a.ending["score"]) == a.final_score(), "Ende speichert die Endpunktzahl")
	check(a.goal_reached("agi"), "Ziel 'agi' bei sicherer AGI erfasst")
	check(a.ledger_year.has("reward"), "Ziel-Prämie für die AGI gebucht")
	var h := lab_with("hard")
	h.reputation = 50.0
	h.best_q = 100.0
	check(h.final_score() == int(float(h.score()) * 1.5), "Schwer: Punkte ×1,5")

func test_rescue_and_bankrupt_days() -> void:
	var lab := new_lab()
	lab.money = -1000.0
	lab.last_cost = 100.0
	lab.last_income = 500.0   # Gewinn am Tag → alte Formel ergab einen negativen Betrag
	lab._check_endings()
	check(not lab.event_queue.is_empty() and lab.event_queue[0]["id"] == "rescue", "Notfinanzierung angeboten")
	if not lab.event_queue.is_empty():
		check(float(lab.event_queue[0]["data"].get("amount", 0.0)) > 0.0, "Rettungsbetrag positiv")
	check(lab.rescue_amount() > 0.0, "rescue_amount() positiv")
	var nm := lab_with("nightmare")
	nm.money = -1000.0
	nm._check_endings()
	check(nm.event_queue.is_empty(), "Albtraum: keine Notfinanzierung")
	check(nm.bankrupt_days() == 30 and lab_with("easy").bankrupt_days() == 90, "Pleite-Frist nach Stufe")

func test_ending_final_same_day() -> void:
	var labs := []
	for k in range(2):
		var lab := new_lab()
		lab.day = 365 * 20 - 1
		lab.reputation = 100.0
		lab.investor_next_day = 0
		lab.cooldowns["offer"] = lab.day   # keine zufälligen Investoren-Anfragen dazwischen
		for p in lab.staff:
			p["next_raise"] = 999999
		for rid in lab.rivals:   # nur Helix darf heute veröffentlichen (Nova/Kestrel wären 2036 auch AGI-fähig)
			lab.rivals[rid]["next_day"] = 999999
		lab.rival["next_day"] = 0 if k == 0 else 999999
		lab.step_day()
		labs.append(lab)
	var a: RefCounted = labs[0]
	var b: RefCounted = labs[1]
	check(a.ending.get("id", "") == "rival_agi", "Helix schafft die AGI (%s)" % a.ending.get("id", ""))
	var has_inv := false
	for ev in a.event_queue:
		if ev["id"] == "investor":
			has_inv = true
	check(not has_inv, "Nach dem Ende keine Ereignisse mehr am selben Tag")
	var b_inv := false
	for ev in b.event_queue:
		if ev["id"] == "investor":
			b_inv = true
	check(b_inv, "Gegenprobe: ohne Ende kommt das Investoren-Angebot")
	var d0: int = a.day
	a.step_day()
	check(a.day == d0, "Nach dem Ende läuft keine Zeit mehr")

func test_person_ids() -> void:
	var lab := new_lab()
	var ids := {}
	for p in lab.staff + lab.candidates:
		ids[int(p["id"])] = true
	check(ids.size() == lab.staff.size() + lab.candidates.size(), "Personen-IDs eindeutig")
	check(lab.hire(0) == "", "Einstellen für ID-Test")
	var hired_id := int(lab.staff[1]["id"])
	var json := JSON.stringify(lab.to_dict())
	var lab2 := Lab.new()
	lab2.from_dict(JSON.parse_string(json))
	check(int(lab2.staff[0]["id"]) == int(lab.staff[0]["id"]) and int(lab2.staff[1]["id"]) == hired_id, "Personen-IDs nach Laden stabil")
	var p2: Dictionary = lab2._make_person("research", 3)
	check(not ids.has(int(p2["id"])), "Neue Person nach Laden bekommt eine neue ID")

func test_raise_and_poach_by_id() -> void:
	var lab := new_lab()
	lab.staff.append(lab._make_person("research", 3))
	lab.staff.append(lab._make_person("engineer", 3))
	lab.staff[1]["name"] = "Mia Berg"
	lab.staff[2]["name"] = "Mia Berg"
	var s1: float = lab.staff[1]["salary"]
	var s2: float = lab.staff[2]["salary"]
	lab.staff[2]["next_raise"] = lab.day
	lab.event_queue.clear()
	lab._step_staff()
	check(not lab.event_queue.is_empty() and lab.event_queue[0]["id"] == "raise", "Gehaltswunsch der zweiten Mia")
	lab.resolve_event(0)
	check(float(lab.staff[1]["salary"]) == s1 and float(lab.staff[2]["salary"]) > s2, "Gehaltswunsch trifft trotz gleichem Namen die richtige Person")
	var pid := int(lab.staff[2]["id"])
	lab.event_queue.clear()
	lab._push_event("poach", "Test", "Test", [["Bleiben"], ["Gehen lassen"]], {"person": pid, "staff": 1}, "poach")
	lab.resolve_event(1)
	check(lab.staff.size() == 2 and lab._person_index(pid) < 0 and lab.staff[1]["role"] == "research", "Abwerben trifft die Person per ID, nicht per Index")

func test_event_kind() -> void:
	var lab := new_lab()
	lab._info("Test", "Text")
	check(lab.event_queue[0].get("kind", "") == "info", "Info-Ereignis hat kind 'info'")
	lab.push_report({"name": "M", "rating": 5.0, "quotes": [], "feedback": [], "q": 10.0, "rival_q": 9.0, "rep_gain": 0.0, "money_gain": 0.0, "fine": 0.0})
	check(lab.event_queue[0].get("kind", "") == "report", "Kritik hat kind 'report'")
	lab.event_queue.clear()
	lab.gpu_shortage_days = 2
	lab.gpu_price_mult = 1.8
	lab._info("Blockiert", "Warteschlange voll")
	lab._step_events()
	lab._step_events()
	check(lab.gpu_shortage_days == 0 and lab.gpu_price_mult == 1.0, "GPU-Knappheit läuft auch bei offenen Ereignissen ab")

# ---------------------------------------------------------------- Rivalen, Abwerben, Headhunting

func test_rival_alias_and_migration() -> void:
	var lab := new_lab()
	var ids: Array = lab.rival_ids()
	check(ids == ["helix", "nova", "kestrel"], "Drei Rivalen in Anzeige-Reihenfolge (%s)" % str(ids))
	check(lab.rivals.size() == 3, "Rivalen-Zustand nach setup angelegt")
	lab.rival["next_day"] = 4242
	check(int(lab.rivals["helix"]["next_day"]) == 4242 and is_same(lab.rival, lab.rivals["helix"]), "rival ist dasselbe Objekt wie rivals['helix'] (setup)")
	# Speichern/Laden
	var json := JSON.stringify(lab.to_dict())
	var lab2 := Lab.new()
	lab2.from_dict(JSON.parse_string(json))
	check(lab2.rivals.size() == 3 and int(lab2.rivals["helix"]["next_day"]) == 4242, "Rivalen geladen")
	lab2.rival["count"] = 7
	check(int(lab2.rivals["helix"]["count"]) == 7 and is_same(lab2.rival, lab2.rivals["helix"]), "Alias bleibt nach dem Laden erhalten")
	# alter Spielstand ohne "rivals" → aus Startwerten bauen, geladener Helix-Eintrag bleibt
	var d: Dictionary = JSON.parse_string(json)
	d.erase("rivals")
	d["rival"] = {"name": "Helix Dynamics", "best_q": 33.0, "count": 4.0, "next_day": 777.0}
	var lab3 := lab_with("hard")
	lab3.rivals["nova"]["count"] = 99   # darf nicht ins geladene Spiel durchsickern
	lab3.from_dict(d)
	check(lab3.rivals.size() == 3, "Alter Spielstand: alle Rivalen ergänzt")
	check(int(lab3.rivals["helix"]["count"]) == 4 and int(lab3.rivals["helix"]["next_day"]) == 777 and float(lab3.rivals["helix"]["best_q"]) == 33.0, "Alter Spielstand: geladener Helix-Eintrag übernommen")
	check(lab3.rivals["helix"].has("momentum") and lab3.rivals["helix"].has("scandal_until") and lab3.rivals["helix"].has("last_q"), "Alter Spielstand: fehlende Schlüssel ergänzt")
	check(int(lab3.rivals["nova"]["count"]) == 0 and int(lab3.rivals["nova"]["next_day"]) == 120, "Alter Spielstand: Nova startet mit Startwerten")
	lab3.rival["next_day"] = 1
	check(int(lab3.rivals["helix"]["next_day"]) == 1, "Alter Spielstand: Alias gesetzt")

func test_rival_release_schedule() -> void:
	var lab := new_lab()
	lab.day = 365 * 3
	var eq: float = lab.expected_quality()
	for r in D.RIVALS:
		var id: String = r["id"]
		for rid in lab.rivals:
			lab.rivals[rid]["next_day"] = 999999
		var st: Dictionary = lab.rivals[id]
		var c0: int = st["count"]
		st["next_day"] = lab.day + 1
		lab._step_rival()
		check(int(st["count"]) == c0, "%s: vor dem Termin keine Veröffentlichung" % id)
		var in_band := true
		var on_time := true
		for i in range(12):
			st["next_day"] = lab.day
			st["momentum"] = 0.0
			lab._step_rival()
			var q: float = st["last_q"]
			if q < eq * float(r["q_lo"]) - 0.001 or q > eq * float(r["q_hi"]) + 0.001:
				in_band = false
			var nd: int = st["next_day"]
			if nd < lab.day + int(r["interval_min"]) or nd > lab.day + int(r["interval_max"]):
				on_time = false
		check(int(st["count"]) == c0 + 12, "%s: veröffentlicht jedes Mal am Termin (%d von 12)" % [id, int(st["count"]) - c0])
		check(in_band, "%s: Qualität im Band %.2f–%.2f × Markt" % [id, r["q_lo"], r["q_hi"]])
		check(on_time, "%s: nächster Termin nach %d–%d Tagen" % [id, r["interval_min"], r["interval_max"]])
		check(lab.fx.has("rival:" + id), "%s: Effekt rival:<id> für die 3D-Ansicht" % id)
		check(float(st["best_q"]) >= eq * float(r["q_lo"]) - 0.001, "%s: Bestwert steigt mit" % id)
	check(lab.ending.is_empty(), "2019: keine Rivalen-AGI")

func test_rival_control_and_market() -> void:
	var lab := new_lab()
	lab.money = 5000000000.0
	lab._init_companies()
	lab.day = 365 * 3
	var full_k: float = lab.rival_info("kestrel")["appeal"]
	var total0: float = lab._total_appeal()
	check(full_k > 0.0 and lab.rival_status("kestrel") == "active", "Kestrel aktiv mit Marktgewicht")
	for i in range(11):
		lab.buy_stake("kestrel")
	check(lab.rival_status("kestrel") == "controlled" and lab.flags.get("controlled_kestrel", false), "Kestrel ab 55 % kontrolliert")
	var ctrl_k: float = lab.rival_info("kestrel")["appeal"]
	check(absf(ctrl_k - full_k * 0.4) < 0.0001, "Kontrolliertes Labor zählt am Markt nur 40 %")
	for i in range(20):
		lab.buy_stake("nova")
	check(lab.rival_status("nova") == "absorbed", "Nova übernommen")
	check(float(lab.rival_info("nova")["appeal"]) == 0.0, "Übernommenes Labor zählt am Markt nicht")
	check(lab._total_appeal() < total0, "Weniger Konkurrenz am Markt")
	for i in range(11):
		lab.buy_stake("helix")
	check(lab.rival_status("helix") == "controlled", "Helix kontrolliert")
	var counts := {}
	for rid in lab.rivals:
		lab.rivals[rid]["next_day"] = lab.day
		counts[rid] = int(lab.rivals[rid]["count"])
	lab._step_rival()
	var none := true
	for rid in lab.rivals:
		if int(lab.rivals[rid]["count"]) != int(counts[rid]):
			none = false
	check(none, "Kontrollierte und übernommene Labore veröffentlichen nichts")
	var lead: Dictionary = lab.rival_leader()
	check(lead.is_empty(), "Kein aktiver Rivale → kein Spitzenreiter")
	var race: Dictionary = lab.agi_race()
	check(not race["danger"] and str(race["rival_name"]) == "", "Ohne aktive Rivalen keine AGI-Gefahr")
	var unknown: Dictionary = lab.rival_info("quatsch")
	var nova: Dictionary = lab.rival_info("nova")
	check(unknown.is_empty() and nova.has("color") and nova.has("pos") and str(nova["status"]) == "absorbed", "rival_info: {} für Unbekannte, sonst Stammdaten + Zustand")
	check(lab.sell_stake("kestrel") == "" and lab.rival_status("kestrel") == "active", "Unter 51 % verkauft → Kestrel wieder aktiv")

func test_rival_agi_race() -> void:
	# Normal: Helix ab 2030, Nova ab 2031, Kestrel ab 2032 (agi_offset) – nie im Endlos-Modus
	var cases := [["helix", 2030, false, "rival_agi"], ["nova", 2030, false, ""], ["nova", 2031, false, "rival_agi"],
		["kestrel", 2031, false, ""], ["kestrel", 2032, false, "rival_agi"], ["helix", 2035, true, ""]]
	for c in cases:
		var lab := new_lab()
		var id: String = c[0]
		var yr: int = c[1]
		var endless: bool = c[2]
		var want: String = c[3]
		lab.day = (yr - D.START_YEAR) * 365 + 10
		if endless:
			lab.flags["endless"] = true
		for rid in lab.rivals:
			lab.rivals[rid]["next_day"] = 999999
		lab.rivals[id]["next_day"] = lab.day
		lab.rivals[id]["momentum"] = 0.15   # sicher über der AGI-Schwelle
		lab._step_rival()
		check(int(lab.rivals[id]["count"]) == 1 and float(lab.rivals[id]["last_q"]) >= lab.agi_q(), "%s %d: Veröffentlichung über der AGI-Schwelle" % [id, yr])
		var got := str(lab.ending.get("id", ""))
		check(got == want, "%s %d%s: Ende '%s' (ist '%s')" % [id, yr, " endlos" if endless else "", want, got])
		if want != "":
			var r: Dictionary = lab.rival_info(id)
			check(str(lab.ending["title"]).begins_with(str(r["short"])) and str(lab.ending["text"]).contains(str(r["name"])), "%s: Titel und Text nennen das Labor" % id)
	# Anzeige des Rennens
	var rl := new_lab()
	rl.day = (2029 - D.START_YEAR) * 365 + 10
	rl.rivals["helix"]["best_q"] = 175.0
	var race: Dictionary = rl.agi_race()
	check(race["danger"] and str(race["rival_name"]) == "Helix Dynamics" and int(race["rival_agi_year"]) == 2026, "AGI-Rennen: Helix kurz vor der AGI → Gefahr")
	check(float(race["agi_q"]) == rl.agi_q() and float(race["rival_q"]) == 175.0, "AGI-Rennen: Werte")
	var Rv = preload("res://scripts/sim/rivals.gd")
	var cl := new_lab()
	cl.day = int((2026.7 - D.START_YEAR) * 365.0) + 1
	var c0: float = Rv.agi_chance(cl, "helix")
	cl.day += 365 * 3
	check(c0 > 0.25 and c0 < 0.35 and is_equal_approx(Rv.agi_chance(cl, "helix"), 1.0), "Rivalen-AGI-Chance steigt ab Stichtag von 30 %% auf 100 %%")
	rl.flags["endless"] = true
	race = rl.agi_race()
	check(not race["danger"], "Endlos-Modus: keine Rivalen-AGI-Gefahr")

func test_poach_event() -> void:
	var lab := new_lab()
	lab.money = 1000000.0
	lab.staff[0]["skill"] = 10   # starke Mitgründung – darf trotzdem nie Ziel sein
	check(not Rivals.poach_ready(lab), "Nur die Mitgründung im Team → kein Abwerben")
	lab.staff.append(lab._make_person("engineer", 6))
	lab.staff.append(lab._make_person("research", 3))
	var founder_id := int(lab.staff[0]["id"])
	var target_id := int(lab.staff[1]["id"])
	check(Rivals.poach_ready(lab), "Abwerben möglich (Ziel mit Können ≥ 5)")
	var c0: float = Rivals.poach_chance(lab)
	lab.office_upgrades["gym"] = true
	check(absf(c0 - D.POACH_CHANCE) < 0.0000001 and absf(Rivals.poach_chance(lab) - c0 * 0.5) < 0.0000001, "Chance 0,2 %/Tag, Fitnessraum halbiert")
	var only_target := true
	var well_formed := true
	for i in range(30):
		lab.event_queue.clear()
		var pushed: bool = Rivals.push_poach(lab)
		if not pushed or lab.event_queue.is_empty():
			well_formed = false
			break
		var ev: Dictionary = lab.event_queue[0]
		var ed: Dictionary = ev["data"]
		var pid := int(ed.get("person", -1))
		if pid != target_id or pid == founder_id:
			only_target = false
		if str(ev.get("kind", "")) != "poach" or ev["choices"].size() != 3 or not lab.rivals.has(str(ed.get("rival", ""))):
			well_formed = false
	check(only_target, "Abwerben zielt nie auf die Mitgründung, nur auf Leute mit Können ≥ 5")
	check(well_formed, "Ereignis 'poach': kind poach, 3 Antworten, Rivalen-ID in data")
	# Gehen lassen: Person per ID, auch wenn sich die Indizes verschoben haben
	lab.event_queue.clear()
	Rivals.push_poach(lab)
	var data: Dictionary = lab.event_queue[0]["data"]
	var rid: String = data["rival"]
	var mom0: float = lab.rivals[rid]["momentum"]
	lab.staff.insert(1, lab._make_person("sales", 2))
	var n0: int = lab.staff.size()
	lab.resolve_event(2)
	check(lab._person_index(target_id) < 0 and lab.staff.size() == n0 - 1 and lab.staff[1]["role"] == "sales", "Gehen lassen: die richtige Person (per ID) geht")
	check(int(lab.staff[0]["id"]) == founder_id, "Mitgründung bleibt")
	check(absf(float(lab.rivals[rid]["momentum"]) - minf(mom0 + 0.03, D.RIVAL_MOMENTUM_CAP)) < 0.0001, "Abwerbendes Labor bekommt Schwung")
	check(lab.fx.has("poach"), "Effekt 'poach'")
	# Halteprämie und Gegenangebot
	var p2: Dictionary = lab._make_person("research", 7)
	p2["morale"] = 40.0
	lab.staff.append(p2)
	lab.event_queue.clear()
	Rivals.push_poach(lab)
	var d2: Dictionary = lab.event_queue[0]["data"]
	check(int(d2["person"]) == int(p2["id"]), "Einziges Ziel: die neue Forscherin")
	var bonus: float = d2["bonus"]
	check(absf(bonus - roundf(float(p2["salary"]) * 0.25)) < 0.01, "Halteprämie = 25 % des Jahresgehalts")
	var m0: float = lab.money
	var hire0: float = lab.ledger_today.get("hire", 0.0)
	lab.resolve_event(1)
	check(absf(lab.money - (m0 - bonus)) < 0.01 and absf(float(lab.ledger_today.get("hire", 0.0)) - (hire0 - bonus)) < 0.01, "Halteprämie als 'hire' gebucht")
	check(float(p2["morale"]) == 55.0 and lab._person_index(int(p2["id"])) >= 0, "Halteprämie: Stimmung +15, Person bleibt")
	lab.event_queue.clear()
	Rivals.push_poach(lab)
	var sal: float = p2["salary"]
	lab.resolve_event(0)
	check(float(p2["salary"]) == roundf(sal * 1.4) and lab._person_index(int(p2["id"])) >= 0, "Gegenangebot: +40 % Gehalt, Person bleibt")

func test_headhunt() -> void:
	var lab := new_lab()
	lab.money = 1000000.0
	lab.day = 400
	var cost: float = lab.headhunt_cost("helix")
	check(absf(cost - 60000.0 * lab.inflation()) < 0.01, "Headhunting kostet 60k × Inflation")
	check(lab.can_headhunt("helix") == "", "Headhunting bei Helix möglich")
	var m0: float = lab.money
	var hire0: float = lab.ledger_today.get("hire", 0.0)
	var mom0: float = lab.rivals["helix"]["momentum"]
	var n0: int = lab.candidates.size()
	check(lab.headhunt("helix") == "", "Headhunting klappt")
	var c: Dictionary = lab.candidates[0]
	check(lab.candidates.size() == n0 + 1 and str(c.get("from", "")) == "Helix Dynamics", "Kandidat mit 'from' vorn in den Bewerbungen")
	check(int(c["skill"]) >= 5 and int(c["skill"]) <= 8 and c["role"] in ["research", "engineer", "safety"], "Kandidat: Können 5–8, Forschung/Engineering/Safety")
	check(absf(lab.money - (m0 - cost)) < 0.01 and absf(float(lab.ledger_today.get("hire", 0.0)) - (hire0 - cost)) < 0.01, "Gebühr als 'hire' gebucht")
	check(absf(float(lab.rivals["helix"]["momentum"]) - (mom0 - 0.03)) < 0.0001, "Helix verliert Schwung")
	check(int(lab.flags.get("headhunted", 0)) == 1, "Zähler headhunted")
	check(lab.can_headhunt("helix") != "" and lab.headhunt("helix") != "", "Sperre: 180 Tage bei Helix")
	check(int(lab.flags.get("headhunted", 0)) == 1 and lab.candidates.size() == n0 + 1, "Gesperrter Versuch ändert nichts")
	check(lab.can_headhunt("nova") == "", "Andere Labore unabhängig von der Sperre")
	lab.day += 179
	check(lab.can_headhunt("helix") != "", "Nach 179 Tagen noch gesperrt")
	lab.day += 1
	check(lab.can_headhunt("helix") == "", "Nach 180 Tagen wieder möglich")
	check(lab.can_headhunt("quatsch") != "", "Unbekanntes Labor")
	lab.money = 1000.0
	check(lab.can_headhunt("kestrel") != "" and lab.headhunt("kestrel") != "", "Ohne Geld kein Headhunting")
	lab.money = 5000000000.0
	for i in range(20):
		lab.buy_stake("nova")
	check(lab.can_headhunt("nova") != "", "Übernommenes Labor: kein Headhunting")
	var cap: int = lab.office_data()["staff"]
	var guard := 0
	while lab.staff.size() < cap and guard < 50:
		lab.staff.append(lab._make_person("sales", 2))
		guard += 1
	check(lab.can_headhunt("kestrel") != "", "Volles Team: kein Headhunting")
	lab._refresh_candidates()
	var still := false
	for p in lab.candidates:
		if p.has("from"):
			still = true
	check(not still, "Monatliche Auffrischung entfernt den abgeworbenen Kandidaten")

# ---------------------------------------------------------------- Fortschritt: Ziele, Endlosmodus, Erfolge, Punkte

func test_goal_list() -> void:
	var lab := new_lab()
	var base: Array = lab.goal_list()
	check(base.size() == 16 and base.size() == D.GOALS.size(), "Ziel-Liste: 16 Hauptziele (%d)" % base.size())
	var endless_ids := []
	for eg in D.ENDLESS_GOALS:
		endless_ids.append(str(eg["id"]))
	var leaked := false
	for g in base:
		if endless_ids.has(str(g["id"])):
			leaked = true
	check(not leaked, "Ohne Endlosmodus keine Endlos-Ziele in der Liste")
	lab.flags["endless"] = true
	var full: Array = lab.goal_list()
	check(full.size() == D.GOALS.size() + D.ENDLESS_GOALS.size(), "Endlosmodus: Haupt- und Endlos-Ziele (%d)" % full.size())
	var ids := []
	for g in full:
		ids.append(str(g["id"]))
	check(ids[0] == "train1" and ids[D.GOALS.size() - 1] == "agi", "Hauptziele zuerst, in alter Reihenfolge")
	check(ids.has("asi") and ids.has("share60") and ids.has("year2040") and ids.has("billion"), "Endlos-Ziele asi, share60, year2040, billion")
	var has_text := true
	for g in full:
		if str(g.get("text", "")) == "":
			has_text = false
	check(has_text, "Jedes Ziel hat einen Text")
	check(D.GOALS.size() == 16 and D.GOALS[15]["id"] == "agi" and not str(D.GOALS[15]["text"]).contains("180"), "Ziel 'agi' nennt keine feste Qualität")
	base.append({"id": "test", "text": "Test"})
	full.append({"id": "test", "text": "Test"})
	check(D.GOALS.size() == 16 and D.ENDLESS_GOALS.size() == 4 and lab.goal_list().size() == 20, "goal_list() gibt eine Kopie zurück, D.GOALS bleibt unverändert")

func test_endless_continue() -> void:
	var lose := new_lab()
	check(not lose.can_continue_endless(), "Ohne Ende kein Endlosmodus")
	lose._set_ending("misaligned", "Test", "Test")
	check(not lose.can_continue_endless(), "Nach Misaligned AGI kein Endlosmodus")
	lose.continue_endless()
	check(not lose.endless() and str(lose.ending.get("id", "")) == "misaligned", "continue_endless ohne Sieg ändert nichts")
	var w := new_lab()
	w.money = 1000000.0
	w.reputation = 50.0
	w.best_q = 200.0
	w.day = (2030 - D.START_YEAR) * 365 + 10
	w._set_ending("aligned", "Sichere AGI", "Test")
	check(w.can_continue_endless() and not w.endless(), "Nach sicherer AGI weiterspielen möglich")
	var score0: int = w.ending["score"]
	w.continue_endless()
	check(w.ending.is_empty() and w.endless(), "Endlosmodus: Ende gelöscht, endless() an")
	var won: Dictionary = w.flags.get("won", {})
	check(str(won.get("id", "")) == "aligned" and int(won.get("score", 0)) == score0, "flags.won behält das Sieg-Ende samt Punkten")
	check(not w.can_continue_endless(), "Endlosmodus nur einmal")
	check(w.goal_reached("agi") and w.goal_done("agi"), "Ziel 'agi' bleibt im Endlosmodus erreicht")
	# kein Zeit-Ende im Jahr END_YEAR
	w.day = (D.END_YEAR - D.START_YEAR) * 365 + 5
	w._check_endings()
	check(w.ending.is_empty(), "Endlosmodus: keine Übernahme %d" % D.END_YEAR)
	# keine Rivalen-AGI, auch weit über der Schwelle
	for rid in w.rivals:
		w.rivals[rid]["next_day"] = 999999
	w.rivals["helix"]["next_day"] = w.day
	w.rivals["helix"]["momentum"] = 0.15
	w._step_rival()
	check(int(w.rivals["helix"]["count"]) == 1 and float(w.rivals["helix"]["last_q"]) >= w.agi_q(), "Endlosmodus: Helix veröffentlicht über der AGI-Schwelle")
	check(w.ending.is_empty(), "Endlosmodus: keine Rivalen-AGI")
	# eigene AGI-Veröffentlichung löst kein zweites Ende aus
	w._agi_ending({"name": "Nachfolger", "q": w.agi_q() + 5.0, "risk": 0.1})
	check(w.ending.is_empty(), "Endlosmodus: weitere AGI-Modelle beenden das Spiel nicht")
	var d0: int = w.day
	w.step_day()
	check(w.day == d0 + 1, "Endlosmodus: die Zeit läuft weiter")
	# Pleite bleibt möglich
	w.ending = {}
	w.money = -1000.0
	w.broke_days = w.bankrupt_days() - 1
	w._check_endings()
	check(str(w.ending.get("id", "")) == "bankrupt", "Endlosmodus: Pleite weiterhin möglich (%s)" % str(w.ending.get("id", "")))
	check(bool(w.ending.get("endless", false)) and int(w.ending.get("score", -1)) == w.final_score(), "Endlos-Ende: endless = true, Endpunktzahl")

func test_endless_retired() -> void:
	var lab := new_lab()
	lab.money = 1000000.0
	lab._set_ending("aligned", "Sichere AGI", "Test")
	lab.continue_endless()
	lab.day = (D.END_YEAR_ENDLESS - D.START_YEAR) * 365 - 1
	lab._check_endings()
	check(lab.ending.is_empty(), "%d: noch kein Ruhestand" % (D.END_YEAR_ENDLESS - 1))
	lab.day += 1
	lab._check_endings()
	check(str(lab.ending.get("id", "")) == "retired", "%d: Ende 'retired' (ist '%s')" % [D.END_YEAR_ENDLESS, str(lab.ending.get("id", ""))])
	var keys_ok := true
	for k in ["id", "title", "text", "score", "date", "difficulty", "founder", "year", "endless"]:
		if not lab.ending.has(k):
			keys_ok = false
	check(keys_ok, "Ende hat alle Schlüssel (id, title, text, score, date, difficulty, founder, year, endless)")
	check(str(lab.ending.get("title", "")) == "Ruhestand" and int(lab.ending.get("year", 0)) == D.END_YEAR_ENDLESS and bool(lab.ending.get("endless", false)), "Ruhestand: Titel, Jahr, endless")
	check(int(lab.ending["score"]) == lab.final_score() and lab.final_score() > 0, "Ruhestand mit Punkten")
	var won: Dictionary = lab.flags["won"]
	lab.flags.erase("won")
	var plain: int = lab.score()
	lab.flags["won"] = won
	check(lab.score() >= 2 * plain and plain > 0, "Nach der sicheren AGI zählen auch spätere Enden doppelt (%d / %d)" % [lab.score(), plain])
	# ohne Endlosmodus endet das Spiel wie bisher END_YEAR
	var t := new_lab()
	t.money = 1000000.0
	t.day = (D.END_YEAR - D.START_YEAR) * 365
	t._check_endings()
	check(str(t.ending.get("id", "")) == "time" and str(t.ending.get("text", "")).begins_with(str(D.END_YEAR)), "Ohne Endlosmodus: Übernahme %d" % D.END_YEAR)
	check(not bool(t.ending.get("endless", true)), "Normales Ende: endless = false")
	# Markt wächst nach dem Ende der Tabelle weiter (+EXPECTED_GROWTH_LATE pro Jahr)
	var last := D.EXPECTED_BY_YEAR.size() - 1
	var eq_last: float = lab.expected_quality(last * 365)
	var eq_late: float = lab.expected_quality((last + 2) * 365)
	var eq_before: float = lab.expected_quality(last * 365 - 1)
	check(absf(eq_late - eq_last - 2.0 * D.EXPECTED_GROWTH_LATE * lab.mult("expected_mult")) < 0.01, "Markterwartung +%.0f pro Jahr nach der Tabelle (%.1f → %.1f)" % [D.EXPECTED_GROWTH_LATE, eq_last, eq_late])
	check(eq_before <= eq_last and absf(eq_last - float(D.EXPECTED_BY_YEAR[last]) * lab.mult("expected_mult")) < 0.01, "Markterwartung stetig am Tabellenende")

func test_endless_goals() -> void:
	var lab := new_lab()
	lab.money = 2000000000.0
	lab.day = (2041 - D.START_YEAR) * 365
	lab._step_goals()
	check(not lab.goal_reached("billion") and not lab.goal_reached("year2040"), "Ohne Endlosmodus werden Endlos-Ziele nicht erfasst")
	lab.flags["endless"] = true
	var g0: int = lab.goals_count()
	var m0: float = lab.money
	lab._step_goals()
	check(lab.goal_reached("billion") and lab.goal_reached("year2040"), "Endlosmodus: Endlos-Ziele erfasst")
	check(not lab.goal_reached("asi") and not lab.goal_reached("share60"), "Offene Endlos-Ziele bleiben offen")
	check(lab.goals_count() == g0 + 2 and lab.money > m0, "Endlos-Ziele zählen und werden belohnt")
	var gi: int = lab.goal_index
	check(gi <= D.GOALS.size(), "goal_index zeigt weiter auf die Hauptziele")
	# Superintelligenz: Agenten-Modell mit Qualität ≥ 1,5 × AGI-Schwelle und niedrigem Risiko
	lab._agi_ending({"name": "Klein", "q": lab.agi_q() + 1.0, "risk": 0.1})
	check(lab.ending.is_empty() and not bool(lab.flags.get("asi_safe", false)), "Endlos: normale AGI ist keine Superintelligenz und kein Ende")
	lab._agi_ending({"name": "Riskant", "q": lab.agi_q() * 1.6, "risk": 5.0})
	check(lab.ending.is_empty() and not bool(lab.flags.get("asi_safe", false)), "Endlos: riskante Superintelligenz zählt nicht")
	lab._agi_ending({"name": "Omega", "q": lab.agi_q() * 1.5 + 1.0, "risk": 0.1})
	check(lab.ending.is_empty() and bool(lab.flags.get("asi_safe", false)), "Endlos: sichere Superintelligenz vermerkt, kein Ende")
	lab._step_goals()
	check(lab.goal_reached("asi"), "Endlos-Ziel 'asi' erfasst")
	lab._step_achievements()
	var ach: Dictionary = lab.flags.get("ach", {})
	check(ach.has("asi") and ach.has("endless_2040") and ach.has("billionaire"), "Erfolge asi, endless_2040 und billionaire")

func test_achievements_once() -> void:
	# Katalog: eindeutige IDs, alle Schlüssel, mindestens die geforderten Erfolge
	var ids := {}
	var keys_ok := true
	for a in D.ACHIEVEMENTS:
		if not (a.has("id") and a.has("name") and a.has("desc") and a.has("hidden")):
			keys_ok = false
		ids[str(a["id"])] = true
	check(keys_ok and ids.size() == D.ACHIEVEMENTS.size(), "Erfolge: eindeutige IDs, Schlüssel id/name/desc/hidden")
	var missing := []
	for req in ["first_release", "rating10", "unicorn", "billionaire", "megacampus", "own_fab", "green_power", "team50",
			"market_leader", "helix_control", "all_goals", "win_any", "win_normal", "win_hard", "win_nightmare", "speedrun",
			"clean_hands", "safety_first", "bootstrapper", "survivor", "endless_2040", "asi"]:
		if not ids.has(req):
			missing.append(req)
	check(missing.is_empty(), "Alle geforderten Erfolge definiert (fehlen: %s)" % str(missing))
	# einmal freischalten
	var lab := new_lab()
	lab.unlocks.clear()
	lab.fx.clear()
	check(not lab.flags.get("ach", {}).has("first_release"), "Start: 'first_release' noch nicht freigeschaltet")
	lab.best_rating = 6.0
	lab._step_achievements()
	check(lab.unlocks.count("first_release") == 1, "Erfolg 'first_release' in unlocks")
	check(int(lab.flags["ach"].get("first_release", -1)) == lab.day, "flags.ach speichert den Tag")
	check(lab.fx.has("achievement"), "Effekt 'achievement'")
	lab._step_achievements()
	lab.day += 10
	lab._step_achievements()
	check(lab.unlocks.count("first_release") == 1, "Erfolg erscheint nur einmal in unlocks")
	check(int(lab.flags["ach"]["first_release"]) == 0, "Tag der Freischaltung bleibt")
	lab.unlocks.clear()
	lab._step_achievements()
	check(not lab.unlocks.has("first_release"), "Bereits freigeschaltet → kein zweites Mal")
	# täglich über step_day
	var s := new_lab()
	s.unlocks.clear()
	s.best_rating = 10.0
	s.step_day()
	check(s.unlocks.has("rating10") and s.unlocks.has("first_release"), "step_day prüft Erfolge täglich")
	# Sieg-Erfolg beim Setzen des Endes, nur einmal
	var w := new_lab()
	w.unlocks.clear()
	w._set_ending("aligned", "Sichere AGI", "Test")
	check(w.unlocks.count("win_any") == 1, "Erfolg 'win_any' beim Ende")
	w._step_achievements()
	check(w.unlocks.count("win_any") == 1, "win_any nur einmal")

func test_achievements_not_saved() -> void:
	var lab := new_lab()
	lab.best_rating = 6.0
	lab._step_achievements()
	check(lab.unlocks.has("first_release"), "Erfolg freigeschaltet vor dem Speichern")
	var d: Dictionary = lab.to_dict()
	check(not d.has("unlocks") and not Lab.SAVE_KEYS.has("unlocks"), "unlocks wird nicht gespeichert")
	check(d.has("flags") and d["flags"].has("ach"), "flags.ach wird gespeichert")
	var lab2 := Lab.new()
	lab2.unlocks.append("quatsch")
	lab2.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(lab2.unlocks.is_empty(), "Nach dem Laden ist unlocks leer")
	var ach: Dictionary = lab2.flags.get("ach", {})
	check(ach.has("first_release"), "Geladener Spielstand kennt seine Erfolge")
	lab2._step_achievements()
	check(not lab2.unlocks.has("first_release"), "Geladene Erfolge werden nicht erneut gemeldet")

func test_win_achievements_by_level() -> void:
	var want := {"easy": [true, false, false, false], "normal": [true, true, false, false],
		"hard": [true, true, true, false], "nightmare": [true, true, true, true]}
	for lvl in D.DIFFICULTY_ORDER:
		var lab := lab_with(lvl)
		lab._set_ending("aligned", "Sichere AGI", "Test")
		var ach: Dictionary = lab.flags.get("ach", {})
		var got := [ach.has("win_any"), ach.has("win_normal"), ach.has("win_hard"), ach.has("win_nightmare")]
		var w: Array = want[lvl]
		check(got == w, "%s: Sieg-Erfolge any/normal/hard/nightmare %s (ist %s)" % [lvl, str(w), str(got)])
	var lose := lab_with("nightmare")
	lose._set_ending("misaligned", "Test", "Test")
	var la: Dictionary = lose.flags.get("ach", {})
	check(not la.has("win_any") and not la.has("win_hard") and not la.has("win_nightmare"), "Misaligned AGI: keine Sieg-Erfolge")
	# früh, sauber, ohne Vorfälle, mit allen Anteilen – nach einer Notfinanzierung
	var r := new_lab()
	r.money = -1000.0
	r._check_endings()
	if not r.event_queue.is_empty() and r.event_queue[0]["id"] == "rescue":
		r.resolve_event(0)
	check(bool(r.flags.get("rescued", false)), "Notfinanzierung angenommen → flags.rescued")
	r.equity = 100.0
	r.flags["used_gray"] = true
	r._set_ending("aligned", "Sichere AGI", "Test")
	var ra: Dictionary = r.flags.get("ach", {})
	check(ra.has("speedrun") and ra.has("bootstrapper") and ra.has("safety_first") and ra.has("survivor"), "Erfolge speedrun, bootstrapper, safety_first, survivor")
	check(not ra.has("clean_hands"), "Graue Daten → keine sauberen Hände")
	var b := new_lab()
	b.day = (2028 - D.START_YEAR) * 365
	b.equity = 50.0
	b.flags["incidents"] = 1
	b._set_ending("aligned", "Sichere AGI", "Test")
	var ba: Dictionary = b.flags.get("ach", {})
	check(ba.has("clean_hands") and not ba.has("speedrun") and not ba.has("bootstrapper") and not ba.has("safety_first") and not ba.has("survivor"), "2028, 50 % Anteile, ein Vorfall: nur clean_hands")

func test_final_score_mult() -> void:
	for lvl in D.DIFFICULTY_ORDER:
		var lab := lab_with(lvl)
		lab.reputation = 40.0
		lab.best_q = 120.0
		var raw: int = lab.score()
		var sm: float = D.DIFFICULTIES[lvl]["score_mult"]
		check(lab.final_score() == int(float(raw) * sm), "%s: final_score = Rohpunkte × %.2f" % [lvl, sm])
		lab._set_ending("time", "Übernahme", "Test")
		check(int(lab.ending["score"]) == int(float(raw) * sm), "%s: Ende speichert Rohpunkte × %.2f" % [lvl, sm])
		check(str(lab.ending.get("difficulty", "")) == lvl and str(lab.ending.get("founder", "")) == "balanced", "%s: Ende nennt Schwierigkeit und Gründer" % lvl)
	var nm := lab_with("nightmare")
	nm.reputation = 40.0
	nm.best_q = 120.0
	nm._set_ending("aligned", "Sichere AGI", "Test")
	check(int(nm.ending["score"]) == int(float(nm.score()) * 2.0) and nm.score() > 0, "Albtraum: sichere AGI × Faktor 2,0")

# ---------------------------------------------------------------- Ereignisse, Gesetze, Skandale

## Fertiges (noch nicht veröffentlichtes) Modell direkt anlegen; Rückgabe: Modell-ID
func add_ready_model(lab, q: float, risk: float, eval_days: int, legal: bool, size_index: int = 4) -> int:
	var id: int = lab.next_model_id
	lab.next_model_id = id + 1
	lab.models.append({"id": id, "name": "Test-%d" % id, "arch": "transformer", "size_index": size_index, "data": ["web"],
		"focus": {"help": 3, "code": 2, "creative": 3, "safety": 2}, "eval_days": eval_days, "q": q, "risk": risk, "legal": legal,
		"status": "ready", "rating": 0.0, "fit": 0.0, "release_day": -1, "gamed": false})
	return id

## Labor 2028, in dem jede Bedingung der Ereignis-Tabelle erfüllt ist (graues, unsicheres API-Modell,
## erschöpftes und unzufriedenes Team ohne Safety, Lobby-Vergangenheit, hoher Druck)
func rich_lab() -> RefCounted:
	var lab := new_lab()
	lab.day = 365 * 12 + 1
	lab.money = 100000000.0
	lab.reputation = 60.0
	lab.best_rating = 6.0
	lab.investor_stage = 99
	lab.era_index = D.ERAS.size() - 1
	lab.flags["used_gray"] = true
	lab.flags["lobby_count"] = 1
	lab.flags["reg_pressure"] = 80.0
	for i in range(9):
		var p: Dictionary = lab._make_person("research" if i % 2 == 0 else "engineer", 6)
		p["morale"] = 30.0
		p["energy"] = 10.0
		lab.staff.append(p)
	var id := add_ready_model(lab, 150.0, 5.0, 0, true)
	var m: Dictionary = lab.get_model(id)
	m["status"] = "api"
	m["fit"] = 1.0
	m["users"] = 0.0
	m["focus"] = {"help": 5, "code": 5, "creative": 0, "safety": 0}
	return lab

## Gesetz `id` per Abstimmung und „Unterstützen“ beschließen (alle früheren Gesetze gelten als entschieden)
func enact_by_support(lab, id: String) -> bool:
	for l in D.LAWS:
		if str(l["id"]) == id:
			break
		lab.flags["laws"][str(l["id"])] = 0
	lab.event_queue.clear()
	var pushed: bool = lab._push_law()
	if not pushed or lab.event_queue.is_empty():
		return false
	var ev: Dictionary = lab.event_queue[0]
	var ed: Dictionary = ev["data"]
	if str(ev["id"]) != "law" or str(ev.get("kind", "")) != "regulation" or ev["choices"].size() != 3 or str(ed.get("law", "")) != id:
		return false
	var sup0 := int(lab.flags.get("laws_supported", 0))
	var rep0: float = lab.reputation
	lab.resolve_event(0)
	var active: bool = lab.law_active(id)
	var laws: Array = lab.laws()
	return active and laws.has(id) and int(lab.flags.get("laws_supported", 0)) == sup0 + 1 and absf(float(lab.reputation) - minf(100.0, rep0 + 3.0)) < 0.001 and lab.fx.has("regulation")

func test_laws_table() -> void:
	var ids := []
	for l in D.LAWS:
		ids.append(str(l["id"]))
		check(l.has("name") and l.has("desc") and l.has("year") and l.has("pressure"), "Gesetz %s hat name, desc, year, pressure" % str(l["id"]))
	check(ids == ["eval_duty", "transparency", "compute_license", "ai_act", "safety_board"], "Fünf Gesetze in Reihenfolge (%s)" % str(ids))
	check(D.LEDGER_NAMES.has("license") and D.LEDGER_NAMES.has("fines"), "Kassenbuch kennt 'license' und 'fines'")
	var lab := new_lab()
	check(absf(lab.reg_pressure() - D.REG_PRESSURE_START) < 0.001 and lab.laws().is_empty(), "Start: Druck 10, keine Gesetze")
	var old := new_lab()
	old.flags["regulation"] = true
	check(old.law_active("eval_duty") and old.laws() == ["eval_duty"], "Altes Flag 'regulation' = Evaluierungspflicht")
	# Anhörung: Offen aussagen beschließt die Evaluierungspflicht
	var h := new_lab()
	check(Events.push(h, "hearing"), "Anhörung auslösen")
	h.resolve_event(0)
	check(h.law_active("eval_duty") and h.flags["laws"].has("eval_duty"), "Anhörung beschließt die Evaluierungspflicht")
	# Ohne Anhörung kommt die Evaluierungspflicht 2019 noch nicht, ab 2021 regulär
	var w := new_lab()
	w.day = 365 * 3 + 30
	check(Regulation.due_law(w) == "", "2019 ohne Anhörung: noch keine Abstimmung")
	w.day = 365 * 5 + 30
	check(Regulation.due_law(w) == "eval_duty", "2021: Evaluierungspflicht steht zur Abstimmung")
	# Speichern/Laden
	var json := JSON.stringify(h.to_dict())
	var h2 := Lab.new()
	h2.from_dict(JSON.parse_string(json))
	check(h2.law_active("eval_duty") and absf(h2.reg_pressure() - h.reg_pressure()) < 0.001, "Gesetze und Druck geladen")
	# alter Spielstand ohne Druck, mit Lobby bei der Anhörung
	var d: Dictionary = JSON.parse_string(JSON.stringify(new_lab().to_dict()))
	var fl: Dictionary = d["flags"]
	fl.erase("reg_pressure")
	fl.erase("laws")
	fl.erase("laws_blocked")
	fl["lobby"] = true
	fl["ev_hearing"] = true
	fl["incidents"] = 2
	var o2 := Lab.new()
	o2.from_dict(d)
	check(absf(o2.reg_pressure() - (D.REG_PRESSURE_START + 2.0 * D.REG_INCIDENT)) < 0.001, "Alter Spielstand: Druck aus Vorfällen")
	check(int(o2.flags.get("lobby_count", 0)) == 1 and o2.flags["laws_blocked"].has("eval_duty") and not o2.law_active("eval_duty"), "Alter Spielstand: Lobby der Anhörung blockiert die Evaluierungspflicht")

func test_law_effects() -> void:
	# Evaluierungspflicht: Strafe für API ohne 14 Tage Evaluierung
	var e := new_lab()
	e.day = 365 * 5 + 30
	check(enact_by_support(e, "eval_duty"), "Evaluierungspflicht per Unterstützung beschlossen (+3 Ruf, Zähler, Effekt)")
	var id1 := add_ready_model(e, 30.0, 0.2, 0, false)
	var r1: Dictionary = e.release_model(id1, "api")
	check(float(r1.get("fine", 0.0)) > 0.0 and absf(float(r1["fine"]) - 20000.0 * e.market()) < 0.01, "Evaluierungspflicht: Strafe ohne Evaluierung")
	var id2 := add_ready_model(e, 30.0, 0.2, 14, false)
	var r2: Dictionary = e.release_model(id2, "api")
	check(float(r2.get("fine", 1.0)) == 0.0, "Mit 14 Tagen Evaluierung keine Strafe")
	# Transparenzgesetz: graue Daten gesperrt, Veröffentlichung mit grauen Daten kostet
	var t := new_lab()
	t.day = 365 * 5 + 30
	t.flags["reg_pressure"] = 35.0
	t.data_unlocked["gray"] = true
	check(t.data_available("gray"), "Vorher: graue Daten verfügbar")
	check(enact_by_support(t, "transparency"), "Transparenzgesetz per Unterstützung beschlossen")
	check(not t.data_available("gray"), "Transparenzgesetz: graue Daten gesperrt")
	var dg: Dictionary = t.default_design()
	dg["data"] = ["web", "gray"]
	check(t.start_training(dg) != "" and t.training.is_empty(), "Training mit grauen Daten verweigert")
	check(Events.chance(t, "gray_offer") < 0.0, "Kein Angebot grauer Daten mehr")
	var gid := add_ready_model(t, 40.0, 0.2, 20, true)
	check(not t.compliance_issues().is_empty(), "Compliance: Modell mit grauen Daten gemeldet")
	var f0: float = t.ledger_today.get("fines", 0.0)
	var tf: float = Regulation.transparency_fine(t)
	var rt: Dictionary = t.release_model(gid, "paper")
	check(absf(float(rt.get("law_fine", 0.0)) - tf) < 0.01 and absf(float(t.ledger_today.get("fines", 0.0)) - (f0 - tf)) < 0.01, "Transparenzgesetz: Strafe beim Veröffentlichen grauer Modelle")
	# Compute-Lizenz: große Modelle 25 % langsamer, Lizenz kaufen hilft (auch dem laufenden Training)
	var c := new_lab()
	c.day = 365 * 8 + 30
	c.flags["reg_pressure"] = 45.0
	c.techs["transformer"] = true
	var big: Dictionary = c.default_design()
	big["size_index"] = D.COMPUTE_LICENSE_SIZE
	var gd0: float = c.evaluate_design(big)["gpu_days"]
	check(not c.compute_license_needed(D.COMPUTE_LICENSE_SIZE), "Vor dem Gesetz keine Lizenz nötig")
	check(c.buy_compute_license() != "", "Ohne Gesetz kein Lizenzkauf")
	check(enact_by_support(c, "compute_license"), "Compute-Lizenz-Gesetz per Unterstützung beschlossen")
	check(c.compute_license_needed(D.COMPUTE_LICENSE_SIZE) and not c.compute_license_needed(D.COMPUTE_LICENSE_SIZE - 1), "Lizenz nur für große Modelle nötig")
	var gd1: float = c.evaluate_design(big)["gpu_days"]
	check(absf(gd1 - gd0 * D.COMPUTE_LICENSE_SLOWDOWN) < 0.001 * gd0, "Ohne Lizenz 25 %% mehr GPU-Tage (%.0f → %.0f)" % [gd0, gd1])
	c.training = {"design": big.duplicate(true), "q": 10.0, "risk": 0.1, "legal": false, "gpu_days": gd1, "progress": 0.0,
		"phase": "train", "eval_left": 0, "start_day": c.day, "license_slow": true}
	c.money = 1000000000.0
	var cost: float = c.compute_license_cost()
	check(absf(cost - D.COMPUTE_LICENSE_COST * c.inflation()) < 0.01, "Lizenz kostet 2 Mio. × Inflation (Normal)")
	var m0: float = c.money
	check(c.buy_compute_license() == "", "Lizenz kaufen")
	check(absf(c.money - (m0 - cost)) < 0.01 and absf(float(c.ledger_today.get("license", 0.0)) + cost) < 0.01, "Lizenz als 'license' gebucht")
	check(not c.compute_license_needed(D.COMPUTE_LICENSE_SIZE) and absf(float(c.evaluate_design(big)["gpu_days"]) - gd0) < 0.001 * gd0, "Mit Lizenz normale Trainingsdauer")
	check(absf(float(c.training["gpu_days"]) - gd0) < 0.001 * gd0 and not c.training.has("license_slow"), "Laufendes Training wird mit Lizenz wieder schnell")
	check(c.buy_compute_license() != "", "Keine zweite Lizenz")
	# KI-Gesetz: Hochrisiko-API kostet, Vorfallstrafen doppelt
	var a := new_lab()
	a.day = 365 * 9 + 30
	a.flags["reg_pressure"] = 55.0
	check(Regulation.incident_fine_mult(a) == 1.0, "Vor dem KI-Gesetz normale Vorfallstrafen")
	check(enact_by_support(a, "ai_act"), "KI-Gesetz per Unterstützung beschlossen")
	check(Regulation.incident_fine_mult(a) == 2.0, "KI-Gesetz: Vorfallstrafen ×2")
	var risky := add_ready_model(a, 40.0, 2.0, 20, false)
	var af0: float = a.ledger_today.get("fines", 0.0)
	var af: float = Regulation.ai_act_fine(a)
	var ra: Dictionary = a.release_model(risky, "api")
	check(absf(float(ra.get("law_fine", 0.0)) - af) < 0.01 and absf(float(a.ledger_today.get("fines", 0.0)) - (af0 - af)) < 0.01, "KI-Gesetz: Strafe für Hochrisiko-API")
	var safe := add_ready_model(a, 40.0, 0.5, 20, false)
	var rs: Dictionary = a.release_model(safe, "api")
	check(float(rs.get("law_fine", 1.0)) == 0.0, "KI-Gesetz: sicheres Modell ohne Strafe")
	var paper := add_ready_model(a, 40.0, 2.0, 20, false)
	var rp: Dictionary = a.release_model(paper, "paper")
	check(float(rp.get("law_fine", 1.0)) == 0.0, "KI-Gesetz: Paper ist keine API")
	# Sicherheitsrat: wöchentliche Strafe ohne genug Safety-Leute
	var s := new_lab()
	s.day = 365 * 11 + 7 - (365 * 11) % 7
	s.flags["reg_pressure"] = 65.0
	check(enact_by_support(s, "safety_board"), "Sicherheitsrat-Pflicht per Unterstützung beschlossen")
	for i in range(9):
		s.staff.append(s._make_person("research", 3))
	check(Regulation.safety_needed(s) == 1 and Regulation.safety_count(s) == 0, "10 Leute: 1 Safety nötig, 0 da")
	var sf0: float = s.ledger_today.get("fines", 0.0)
	Regulation.step(s)
	check(absf(float(s.ledger_today.get("fines", 0.0)) - (sf0 - Regulation.safety_board_fine(s))) < 0.01, "Sicherheitsrat: Wochenstrafe")
	check(not s.compliance_issues().is_empty(), "Compliance: zu kleines Safety-Team gemeldet")
	var sf1: float = s.ledger_today.get("fines", 0.0)
	s.day += 1
	Regulation.step(s)
	check(absf(float(s.ledger_today.get("fines", 0.0)) - sf1) < 0.01, "Strafe nur einmal pro Woche")
	s.day += 6
	s.staff[1]["role"] = "safety"
	Regulation.step(s)
	check(absf(float(s.ledger_today.get("fines", 0.0)) - sf1) < 0.01, "Mit genug Safety keine Strafe")
	for i in range(20):
		s.staff.append(s._make_person("research", 3))
	check(Regulation.safety_needed(s) == 3, "30 Leute: 3 Safety nötig")

func test_lobbying() -> void:
	var lab := new_lab()
	lab.day = 365 * 5 + 30
	lab.money = 100000000.0
	lab.flags["reg_pressure"] = 35.0
	lab.flags["laws"]["eval_duty"] = 0
	check(lab._push_law() and str(lab.event_queue[0]["data"]["law"]) == "transparency", "Abstimmung über das Transparenzgesetz")
	var cost: float = Regulation.lobby_cost(lab)
	check(absf(cost - D.LOBBY_COST * lab.inflation()) < 0.01, "Lobbyieren kostet 250k × Inflation (Normal)")
	var m0: float = lab.money
	var f0: float = lab.ledger_today.get("fines", 0.0)
	lab.resolve_event(2)
	check(absf(lab.money - (m0 - cost)) < 0.01 and absf(float(lab.ledger_today.get("fines", 0.0)) - (f0 - cost)) < 0.01, "Lobbyieren als 'fines' gebucht")
	check(int(lab.flags.get("lobby_count", 0)) == 1, "lobby_count = 1")
	var active: bool = lab.law_active("transparency")
	var blocked: bool = lab.flags["laws_blocked"].has("transparency")
	check(active != blocked, "Nach dem Lobbyieren: Gesetz entweder blockiert oder beschlossen")
	if blocked:
		check(Regulation.due_law(lab) != "transparency", "Blockiertes Gesetz kommt nicht sofort wieder")
		lab.day += D.LAW_RETRY_DAYS
		check(Regulation.due_law(lab) == "transparency", "Nach 730 Tagen kommt es wieder")
	# Blockade-Quote ~80 %
	var n_block := 0
	for i in range(200):
		lab.flags["laws"].erase("transparency")
		lab.flags["laws_blocked"].erase("transparency")
		lab.event_queue.clear()
		lab._push_law()
		lab.resolve_event(2)
		if lab.flags["laws_blocked"].has("transparency"):
			n_block += 1
	check(n_block >= 140 and n_block <= 185, "Lobbyieren blockiert in ~80 %% der Fälle (%d/200)" % n_block)
	check(int(lab.flags.get("lobby_count", 0)) == 201, "Jede Lobbyarbeit zählt")
	# Anhörung: Lobbyisten zählen mit und blockieren die Evaluierungspflicht
	var h := new_lab()
	Events.push(h, "hearing")
	h.resolve_event(1)
	check(int(h.flags.get("lobby_count", 0)) == 1 and h.flags["laws_blocked"].has("eval_duty") and not h.law_active("eval_duty"), "Anhörung: Lobby zählt und blockiert")
	# Abwarten: kommt mit Chance Druck/100 + 0,3
	var w := new_lab()
	w.day = 365 * 5 + 30
	w.flags["reg_pressure"] = 100.0
	check(absf(Regulation.wait_chance(w) - 0.95) < 0.0001, "Abwarten: höchstens 95 %")
	w.flags["reg_pressure"] = 0.0
	check(absf(Regulation.wait_chance(w) - 0.3) < 0.0001, "Abwarten: mindestens 30 %")

func test_pressure_bounds() -> void:
	var lab := new_lab()
	var in_range := true
	lab.day = 1
	check(absf(Regulation.target(lab) - D.REG_PRESSURE_START) < 0.001, "Zielwert 2016 = Startdruck")
	lab.flags["reg_pressure"] = 60.0
	for i in range(1500):   # Anfangsjahre: ein Ausschlag klingt zum Zielwert ab
		Regulation.step(lab)
		var p: float = lab.reg_pressure()
		var raw := float(lab.flags["reg_pressure"])
		if p < 0.0 or p > 100.0 or raw < 0.0 or raw > 100.0:
			in_range = false
	check(absf(lab.reg_pressure() - D.REG_PRESSURE_START) < 1.0, "Druck klingt in den Anfangsjahren zum Zielwert ab: %.2f" % lab.reg_pressure())
	lab.day = 365 * 5 + 1
	check(absf(Regulation.target(lab) - (D.REG_PRESSURE_START + 5.0 * D.REG_TARGET_PER_YEAR)) < 0.001, "Zielwert 2021 = 10 + 5 × 6")
	lab.day = 365 * 19
	for i in range(5000):   # späte Jahre: Druck wächst bis zum höchsten Zielwert
		Regulation.step(lab)
		var p2: float = lab.reg_pressure()
		var raw2 := float(lab.flags["reg_pressure"])
		if p2 < 0.0 or p2 > 100.0 or raw2 < 0.0 or raw2 > 100.0:
			in_range = false
	check(in_range, "Druck bleibt immer in 0..100")
	check(absf(lab.reg_pressure() - D.REG_TARGET_MAX) < 0.5, "Druck wächst in späten Jahren bis zum Höchstwert: %.2f" % lab.reg_pressure())
	lab._add_pressure(-1000.0)
	check(lab.reg_pressure() == 0.0 and float(lab.flags["reg_pressure"]) == 0.0, "Untergrenze 0")
	lab._add_pressure(1000.0)
	check(lab.reg_pressure() == 100.0 and float(lab.flags["reg_pressure"]) == 100.0, "Obergrenze 100")
	# Treiber: Vorfall +6, Rivalen-Skandal +2, Lobby-Skandal +10
	var v := new_lab()
	var vid := add_ready_model(v, 30.0, 2000.0, 0, false)
	var vm: Dictionary = v.get_model(vid)
	vm["status"] = "api"
	var p0: float = v.reg_pressure()
	v._step_risk()
	check(int(v.flags.get("incidents", 0)) == 1 and absf(v.reg_pressure() - minf(100.0, p0 + D.REG_INCIDENT)) < 0.001, "Vorfall: Druck +6")
	var r := new_lab()
	var rp0: float = r.reg_pressure()
	Rivals._scandal(r, "nova", r.rivals["nova"])
	check(absf(r.reg_pressure() - (rp0 + 2.0)) < 0.001, "Rivalen-Skandal: Druck +2")
	var ls := rich_lab()
	var lp0: float = ls.reg_pressure()
	Events.push(ls, "lobby_scandal")
	check(absf(ls.reg_pressure() - minf(100.0, lp0 + D.REG_LOBBY_SCANDAL)) < 0.001, "Lobby-Skandal: Druck +10")
	# Hohe Schwierigkeit: Druck wächst schneller
	var e := lab_with("easy")
	var n := lab_with("nightmare")
	e.day = 365 * 10
	n.day = 365 * 10
	e.flags["reg_pressure"] = 50.0
	n.flags["reg_pressure"] = 50.0
	Regulation.step(e)
	Regulation.step(n)
	check(n.reg_pressure() > e.reg_pressure(), "Albtraum: Druck wächst schneller als auf Entspannt")

func test_new_events_resolve() -> void:
	for id in ["law", "whistleblower", "data_leak", "lobby_scandal", "burnout_story"]:
		var eid: String = id
		var probe := rich_lab()
		probe.event_queue.clear()
		check(Events.push(probe, eid), "%s: lässt sich auslösen" % eid)
		if probe.event_queue.is_empty():
			continue
		var n: int = probe.event_queue[0]["choices"].size()
		check(n >= 1, "%s: mindestens eine Antwort" % eid)
		for c in range(n):
			var lab := rich_lab()
			lab.event_queue.clear()
			Events.push(lab, eid)
			var ev: Dictionary = lab.event_queue[0]
			var want := "regulation" if eid == "law" else "scandal"
			check(str(ev["id"]) == eid and str(ev.get("kind", "")) == want, "%s: id und kind '%s'" % [eid, want])
			var bc: int = Bot.choose(lab)
			check(bc >= 0 and bc < n, "%s: Bot wählt eine gültige Antwort (%d)" % [eid, bc])
			var api_id: int = lab.models[0]["id"]
			var risk0: float = lab.get_model(api_id)["risk"]
			var morale0: float = lab.staff[1]["morale"]
			var other0: float = lab.ledger_today.get("other", 0.0)
			var fines0: float = lab.ledger_today.get("fines", 0.0)
			var sc0 := int(lab.flags.get("scandals", 0))
			lab.resolve_event(c)
			check(lab.event_queue.is_empty(), "%s/%d: aufgelöst" % [eid, c])
			check(lab.reputation >= 0.0 and lab.reputation <= 100.0 and lab.money == lab.money, "%s/%d: Werte gültig" % [eid, c])
			var sc1 := int(lab.flags.get("scandals", 0))
			check(sc1 >= sc0 and sc1 <= sc0 + 1, "%s/%d: höchstens ein Skandal" % [eid, c])
			if sc1 > sc0:
				check(int(lab.flags.get("scandal_until", 0)) == lab.day + Events.SCANDAL_DAYS and lab.fx.has("scandal"), "%s/%d: Skandal setzt scandal_until und Effekt" % [eid, c])
			if c == 0:
				match eid:
					"law":
						check(lab.law_active("eval_duty"), "law/0: Gesetz beschlossen")
					"whistleblower":
						check(absf(float(lab.get_model(api_id)["risk"]) - risk0 * 0.7) < 0.0001 and float(lab.ledger_today.get("other", 0.0)) < other0, "whistleblower/0: Risiko ×0,7, Kosten gebucht")
					"data_leak":
						check(float(lab.ledger_today.get("fines", 0.0)) < fines0 and sc1 == sc0, "data_leak/0: Bußgeld, kein Skandal")
					"burnout_story":
						check(float(lab.staff[1]["morale"]) == minf(100.0, morale0 + 15.0) and float(lab.ledger_today.get("other", 0.0)) < other0, "burnout_story/0: Stimmung +15, Kosten gebucht")
	# Lobby-Skandal wirkt schon beim Auslösen
	var ls := rich_lab()
	var rep0: float = ls.reputation
	Events.push(ls, "lobby_scandal")
	check(int(ls.flags.get("scandals", 0)) == 1 and absf(ls.reputation - (rep0 - 10.0)) < 0.001 and ls.fx.has("scandal"), "Lobby-Skandal: −10 Ruf, Skandal gezählt")

func test_scandal_user_targets() -> void:
	var lab := new_lab()
	var id := add_ready_model(lab, 20.0, 0.1, 0, false)
	var m: Dictionary = lab.get_model(id)
	m["status"] = "api"
	m["fit"] = 1.0
	m["users"] = 0.0
	var t0d: Dictionary = lab._user_targets()
	var t0: float = t0d[id]
	check(t0 > 0.0, "Modell hat ein Nutzer-Ziel")
	check(not Events.in_scandal(lab), "Anfangs kein Skandal")
	Events.scandal(lab, "Test.")
	check(int(lab.flags.get("scandals", 0)) == 1 and int(lab.flags.get("scandal_until", 0)) == lab.day + 60 and lab.fx.has("scandal"), "Skandal: Zähler, 60 Tage, Effekt")
	check(Events.in_scandal(lab), "Skandal läuft")
	var t1d: Dictionary = lab._user_targets()
	var t1: float = t1d[id]
	check(absf(t1 - t0 * 0.75) < 0.0001 * t0, "Skandal senkt das Nutzer-Ziel auf 75 %% (%.0f → %.0f)" % [t0, t1])
	var has_tip := false
	for tip in lab.advice():
		if String(tip["text"]).contains("Skandal"):
			has_tip = true
	check(has_tip, "Berater meldet den laufenden Skandal")
	lab.flags["scandal_until"] = lab.day
	var t2d: Dictionary = lab._user_targets()
	var t2: float = t2d[id]
	check(absf(t2 - t0) < 0.0001 * t0 and not Events.in_scandal(lab), "Nach dem Skandal wieder volles Nutzer-Ziel")

func test_events_one_per_day() -> void:
	# Ohne erfüllte Bedingung wird gar nicht gewürfelt (auch nicht am Abstimmungstag)
	var quiet := new_lab()
	for d in [1, 30]:
		quiet.day = d
		quiet.event_queue.clear()
		var st0: int = quiet.rng.state
		Events.step(quiet)
		check(quiet.rng.state == st0 and quiet.event_queue.is_empty(), "Tag %d: keine Bedingung erfüllt → kein Wurf, kein Ereignis" % d)
	# Alle Bedingungen erfüllt: trotzdem höchstens ein Ereignis pro Tag
	var lab := rich_lab()
	var ok := true
	var fired := 0
	var ids := {}
	for i in range(3000):
		lab.event_queue.clear()
		lab.day += 1
		lab._step_events()
		if lab.event_queue.size() > 1:
			ok = false
		if lab.event_queue.size() == 1:
			fired += 1
			ids[str(lab.event_queue[0]["id"])] = true
	check(ok, "Höchstens ein Ereignis pro Tag")
	check(fired > 20 and ids.size() >= 5, "Die Tabelle löst über die Zeit viele verschiedene Ereignisse aus (%d Tage, %d Arten)" % [fired, ids.size()])
	check(ids.has("law"), "Monatliche Abstimmungen kommen über die Tabelle")
	var lab2 := rich_lab()
	var ok2 := true
	for i in range(400):
		lab2.event_queue.clear()
		lab2.day += 1
		Events.step(lab2)
		if lab2.event_queue.size() > 1:
			ok2 = false
	check(ok2, "Events.step: höchstens ein Ereignis pro Aufruf")

func test_bot_choices() -> void:
	# Jede Tabellen-ID
	for id in Events.TABLE:
		var eid: String = id
		var lab := rich_lab()
		lab.event_queue.clear()
		check(Events.push(lab, eid), "%s: lässt sich auslösen" % eid)
		check(bot_answers_all(lab), "%s: Bot antwortet gültig" % eid)
	# Übrige Ereignisse aus lab.gd
	var mr := new_lab()
	mr.training = {"design": mr.default_design(), "q": 10.0, "risk": 0.1, "legal": false, "gpu_days": 1.0, "progress": 1.0,
		"phase": "eval", "eval_left": 0, "start_day": 0}
	mr._finish_training()
	check(not mr.event_queue.is_empty() and mr.event_queue[0]["id"] == "model_ready" and bot_answers_all(mr), "model_ready (+ Kritik): Bot antwortet gültig")
	var inv := new_lab()
	inv.investor_next_day = 0
	inv._step_events()
	check(not inv.event_queue.is_empty() and inv.event_queue[0]["id"] == "investor" and bot_answers_all(inv), "investor: Bot antwortet gültig")
	var res := new_lab()
	res.money = -1000.0
	res._check_endings()
	check(not res.event_queue.is_empty() and res.event_queue[0]["id"] == "rescue" and bot_answers_all(res), "rescue: Bot antwortet gültig")
	var ra := new_lab()
	ra.staff[0]["next_raise"] = ra.day
	ra._step_staff()
	check(not ra.event_queue.is_empty() and ra.event_queue[0]["id"] == "raise" and bot_answers_all(ra), "raise: Bot antwortet gültig")
	var of := new_lab()
	of.flags["roadshow_until"] = of.day
	of._step_roadshow()
	check(not of.event_queue.is_empty() and of.event_queue[0]["id"] == "offer" and bot_answers_all(of), "offer: Bot antwortet gültig")
	var bo := new_lab()
	bo._push_event("buyout", "Übernahmeangebot", "Test", [["Verkaufen (Spielende)"], ["Ablehnen"]], {"price": 1000000.0})
	check(bot_answers_all(bo) and bo.ending.is_empty(), "buyout: Bot lehnt ab")
	var info := new_lab()
	info._info("Test", "Text")
	check(bot_answers_all(info), "info: Bot antwortet gültig")

## Alle Ereignisse der Warteschlange mit der Bot-Antwort auflösen; false, wenn eine Antwort ungültig ist
func bot_answers_all(lab) -> bool:
	if lab.event_queue.is_empty():
		return false
	var guard := 0
	while not lab.event_queue.is_empty() and guard < 20:
		var ev: Dictionary = lab.event_queue[0]
		var n: int = ev["choices"].size()
		var c: int = Bot.choose(lab)
		if c < 0 or c >= n:
			print("  ungültige Bot-Antwort %d für '%s' (%d Antworten)" % [c, str(ev["id"]), n])
			return false
		lab.resolve_event(c)
		guard += 1
	return lab.event_queue.is_empty()

## Übersetzungstabellen (en_sim.gd, en_ui.gd falls vorhanden): jeder Wert ein nicht leerer String, gleiche
## Platzhalter-Folge und gleich viele "[" und "]" wie der deutsche Schlüssel; gleiche Schlüssel in beiden Tabellen
## haben denselben Text. Ohne registrierte Übersetzung bleiben Formate deutsch.
func test_i18n_tables() -> void:
	var rx := RegEx.new()
	rx.compile("%[-+ 0-9.*]*[sdifxXoc%]")
	var sim_t: Dictionary = EnSim.T
	check(not sim_t.is_empty(), "en_sim.gd: Tabelle T ist nicht leer")
	check(_i18n_table_errors("en_sim.gd", sim_t, rx) == 0, "en_sim.gd: Werte, Platzhalter und Klammern stimmen")
	# lab.is_english() erkennt die aktive englische Übersetzung an "Jan."
	check(sim_t.has("Jan.") and str(sim_t["Jan."]) != "Jan.", "en_sim.gd: Erkennungsschlüssel 'Jan.' übersetzt")
	# Stichproben: Anzeigetexte aus data.gd stehen in der Tabelle (die UI übersetzt sie beim Anzeigen)
	var missing := 0
	var samples: Array = []
	samples.append_array(D.MONTH_NAMES)
	for list in [D.OFFICES, D.OFFICE_UPGRADES, D.DATACENTERS, D.LOCATIONS, D.PLOTS, D.TECHS, D.INVESTORS, D.ACHIEVEMENTS, D.LAWS, D.ERAS, D.DC_UPGRADES, D.ADS, D.PLANTS]:
		for e in list:
			samples.append(str(e["name"]))
	for id in D.DIFFICULTY_ORDER:
		samples.append(str(D.DIFFICULTIES[id]["name"]))
		samples.append(str(D.DIFFICULTIES[id]["desc"]))
	for id in D.FOUNDER_ORDER:
		samples.append(str(D.FOUNDERS[id]["name"]))
		samples.append(str(D.FOUNDERS[id]["desc"]))
	for id in D.ROLES:
		samples.append(str(D.ROLES[id]["name"]))
	for g in D.GOALS + D.ENDLESS_GOALS:
		samples.append(str(g["text"]))
	for k in D.LEDGER_NAMES:
		samples.append(str(D.LEDGER_NAMES[k]))
	for k in D.FOCUS_NAMES:
		samples.append(str(D.FOCUS_NAMES[k]))
	for s in samples:
		if not sim_t.has(s):
			missing += 1
			print("  en_sim.gd: fehlt '%s'" % s)
	check(missing == 0, "en_sim.gd: alle Anzeigetexte aus data.gd übersetzt")
	# UI-Tabelle (eigener Agent) nur prüfen, wenn es sie schon gibt
	if ResourceLoader.exists(EN_UI_PATH):
		var ui_script: Script = load(EN_UI_PATH)
		var consts: Dictionary = ui_script.get_script_constant_map() if ui_script != null else {}
		var ui_t: Dictionary = consts.get("T", {})
		check(not ui_t.is_empty(), "en_ui.gd: Tabelle T ist nicht leer")
		check(_i18n_table_errors("en_ui.gd", ui_t, rx) == 0, "en_ui.gd: Werte, Platzhalter und Klammern stimmen")
		var clash := 0
		for k in ui_t:
			if sim_t.has(k) and str(sim_t[k]) != str(ui_t[k]):
				clash += 1
				print("  en_sim/en_ui: unterschiedliche Texte für '%s'" % str(k))
		check(clash == 0, "en_sim.gd und en_ui.gd: gleiche Schlüssel, gleiche Texte")
	# Ohne registrierte Übersetzung (Tests) bleiben Geld- und Datumsformat deutsch
	check(not Lab.is_english(), "Ohne Übersetzung kein englisches Format")
	check(Lab.fmt_money(1200000.0) == "1.20 Mio. $" and Lab.fmt_money(-350000.0) == "-350k $", "fmt_money deutsch: " + Lab.fmt_money(1200000.0))

## Fehler einer Übersetzungstabelle zählen (und ausgeben)
func _i18n_table_errors(table: String, t: Dictionary, rx: RegEx) -> int:
	var bad := 0
	for k in t:
		var key := str(k)
		var val = t[k]
		if typeof(val) != TYPE_STRING or str(val).strip_edges() == "":
			bad += 1
			print("  %s: leerer oder ungültiger Wert für '%s'" % [table, key])
			continue
		var text := str(val)
		if _placeholders(rx, key) != _placeholders(rx, text):
			bad += 1
			print("  %s: Platzhalter verschieden für '%s'" % [table, key])
		if key.count("[") != text.count("[") or key.count("]") != text.count("]"):
			bad += 1
			print("  %s: Klammern verschieden für '%s'" % [table, key])
	return bad

## Platzhalter-Folge nach der Spezifikations-Regex. Treffer mit Leerzeichen ("25 % des", "5 % cheaper") sind
## Prozentzeichen im Fließtext, keine Platzhalter (Godots Format kennt kein Leerzeichen-Flag), und zählen nicht.
func _placeholders(rx: RegEx, s: String) -> String:
	var out := PackedStringArray()
	for m in rx.search_all(s):
		var v: String = m.get_string()
		if not v.contains(" "):
			out.append(v)
	return " ".join(out)
