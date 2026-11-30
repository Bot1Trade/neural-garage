extends SceneTree
## Balance-Bot: spielt N Runs automatisch und misst das Pacing.
## godot --headless --path . -s tests/balance.gd -- [runs] [v] [easy|normal|hard|nightmare|all]
## Argumente in beliebiger Reihenfolge; ohne Stufe wird "normal" gespielt.

const Lab = preload("res://scripts/sim/lab.gd")
const D = preload("res://scripts/sim/data.gd")
const Bot = preload("res://scripts/sim/bot.gd")

## Echtzeit bei 1x-Tempo (muss zu SPEEDS[1] in scripts/ui/main.gd passen)
const SEC_PER_DAY := 0.5

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var runs := 20
	var verbose := false
	var levels := []
	for a in args:
		var s := String(a).strip_edges().to_lower()
		if s.is_valid_int():
			runs = maxi(1, s.to_int())
		elif s == "v" or s == "verbose":
			verbose = true
		elif s == "all":
			levels = D.DIFFICULTY_ORDER.duplicate()
		elif D.DIFFICULTIES.has(s) and not levels.has(s):
			levels.append(s)
	if levels.is_empty():
		levels = ["normal"]
	for lvl in levels:
		run_level(String(lvl), runs, verbose)
	quit()

## Höchstens bis zum Spielende-Jahr (+1 Tag, damit das 'time'-Ende greift)
func max_days() -> int:
	return 365 * (D.END_YEAR - D.START_YEAR) + 1

func run_level(lvl: String, runs: int, verbose: bool) -> void:
	var goal_days := {}
	var endings := {}
	var end_years := []
	var wins := 0
	var rival_agi := []        # "Jahr (Labor)" je Run mit Rivalen-AGI
	var laws_total := 0        # verabschiedete Gesetze über alle Runs
	var law_runs := {}         # Gesetz-ID -> Runs, in denen es galt
	var scandals_total := 0    # eigene Skandale
	var rival_scandals_total := 0
	var info: Dictionary = D.DIFFICULTIES.get(lvl, {})
	print("")
	print("=== Stufe: %s (%s), %d Runs ===" % [String(info.get("name", lvl)), lvl, runs])
	for r in range(runs):
		var lab := play(1000 + r, lvl)
		var e: String = lab.ending.get("id", "none")
		endings[e] = int(endings.get(e, 0)) + 1
		if e == "aligned":
			wins += 1
		end_years.append(lab.year())
		if e == "rival_agi":
			var title: String = lab.ending.get("title", "")
			rival_agi.append("%d (%s)" % [lab.year(), title.get_slice(" ", 0)])
		var fl: Dictionary = lab.flags
		var active: Array = lab.laws()
		laws_total += active.size()
		for lid in active:
			law_runs[lid] = int(law_runs.get(lid, 0)) + 1
		scandals_total += int(fl.get("scandals", 0))
		rival_scandals_total += int(fl.get("rival_scandals", 0))
		if verbose and r < 3:
			print("Run %d: %s %s | Geld %s | Rep %.0f | Anteile %.0f%% | bestQ %.0f" % [r, e, lab.date_string(), lab.fmt_money(lab.money), lab.reputation, lab.equity, lab.best_q])
			for y in lab.get_meta("snap", []):
				print("   ", y)
		var gd: Dictionary = lab.get_meta("goal_days", {})
		for g in gd:
			if not goal_days.has(g):
				goal_days[g] = []
			goal_days[g].append(gd[g])
	print("Enden: ", endings)
	if not end_years.is_empty():
		end_years.sort()
		print("End-Jahr Median: ", end_years[end_years.size() / 2])
	print("Siegquote (sichere AGI): %d/%d (%.0f %%)" % [wins, runs, 100.0 * wins / maxf(1.0, float(runs))])
	if rival_agi.is_empty():
		print("Rivalen-AGI: keine")
	else:
		rival_agi.sort()
		print("Rivalen-AGI: %d Runs, Jahre: %s" % [rival_agi.size(), ", ".join(PackedStringArray(rival_agi))])
	var per_law := []
	for l in D.LAWS:
		per_law.append("%s %d" % [String(l["id"]), int(law_runs.get(l["id"], 0))])
	print("Gesetze verabschiedet: Ø %.1f pro Run (Runs je Gesetz: %s)" % [float(laws_total) / maxf(1.0, float(runs)), ", ".join(PackedStringArray(per_law))])
	print("Skandale: Ø %.2f eigene, Ø %.2f bei Rivalen pro Run" % [float(scandals_total) / maxf(1.0, float(runs)), float(rival_scandals_total) / maxf(1.0, float(runs))])
	print("Ziel                                  | erreicht | Median-Jahr | Median-Min (1x)")
	for g in D.GOALS:
		var arr: Array = goal_days.get(g["id"], [])
		if arr.is_empty():
			print("%-38s |   0/%d" % [String(g["text"]).left(38), runs])
			continue
		arr.sort()
		var med: int = arr[arr.size() / 2]
		print("%-38s | %3d/%d   | %.1f      | %.0f" % [String(g["text"]).left(38), arr.size(), runs, D.START_YEAR + med / 365.0, med * SEC_PER_DAY / 60.0])

func play(seed_value: int, lvl: String = "normal") -> RefCounted:
	var lab := Lab.new()
	lab.setup(seed_value, lvl)
	var goal_days := {}
	var snaps := []
	var limit := max_days()
	while lab.ending.is_empty() and lab.day < limit:
		lab.step_day()
		var guard := 0
		while not lab.event_queue.is_empty() and guard < 50:
			lab.resolve_event(Bot.choose(lab))
			guard += 1
		if lab.day % 7 == 0:
			Bot.manage(lab)
		if lab.day % 365 == 0:
			snaps.append("%d: Geld %s, +%s/-%s pro Tag, Rep %.0f, bestQ %.0f/erw %.0f, Büro %d, Team %d, GPUs %d" % [lab.year(), lab.fmt_money(lab.money), lab.fmt_money(lab.last_income), lab.fmt_money(lab.last_cost), lab.reputation, lab.best_q, lab.expected_quality(), lab.office, lab.staff.size(), lab.gpu_count()])
		for gid in lab.flags.get("goals", {}):
			if not goal_days.has(gid):
				goal_days[gid] = lab.day
	if lab.ending.get("id", "") == "aligned" and not goal_days.has("agi"):
		goal_days["agi"] = lab.day
	lab.set_meta("goal_days", goal_days)
	lab.set_meta("snap", snaps)
	return lab
