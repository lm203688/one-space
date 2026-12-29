extends SceneTree
## Rules test for Compile Errors: One Space.
## Run: Godot --headless --path app -s res://tests/test_rules.gd

const E = preload("res://scripts/engine.gd")

var checks := 0
var fails := 0


func _ok(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", msg)


func _init() -> void:
	var f := FileAccess.open("res://data/levels.json", FileAccess.READ)
	_ok(f != null, "levels.json readable")
	if f == null:
		print("RESULT checks=%d fails=%d" % [checks, fails])
		quit(1)
		return
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	var levels: Array = data["levels"]
	var daily: Array = data["daily"]
	var etypes: Dictionary = data["error_types"]
	_ok(levels.size() == 80, "80 campaign archives")
	_ok(daily.size() == 366, "366 daily alerts")
	_ok(etypes.size() == 8, "8 error types")
	_ok((data["chapters"] as Array).size() == 6, "6 chapters")
	var counts := []
	for ch in data["chapters"]:
		counts.append(int(ch["count"]))
	_ok(counts == [12, 14, 14, 14, 14, 12], "chapter counts 12/14/14/14/14/12")
	var sum := 0
	for c in counts:
		sum += int(c)
	_ok(sum == 80, "chapter counts sum to 80")

	var seen_types := {}
	var ids := {}
	var texts := {}
	for lv in levels:
		var num := int(lv["num"])
		var opts: Array = lv["options"]
		_ok(opts.size() == 3, "archive %d has three options" % num)
		_ok(opts[0] != opts[1] and opts[1] != opts[2] and opts[0] != opts[2], "archive %d options distinct" % num)
		_ok(int(lv["answer"]) >= 0 and int(lv["answer"]) < 3, "archive %d answer index" % num)
		_ok(int(lv["bad_line"]) >= 0 and int(lv["bad_line"]) < (lv["lines"] as Array).size(), "archive %d bad line" % num)
		var ln: Dictionary = lv["lines"][int(lv["bad_line"])]
		_ok(int(lv["bad_tok"]) >= 0 and int(lv["bad_tok"]) < (ln["tokens"] as Array).size(), "archive %d bad token" % num)
		_ok(seen_types.has(lv["etype"]) or etypes.has(lv["etype"]), "archive %d known type" % num)
		seen_types[lv["etype"]] = true
		ids[lv["id"]] = true
		# The accepted repair must parse as strict JSON and differ from the broken token.
		var fixed = opts[int(lv["answer"])]
		_ok(typeof(fixed) == TYPE_STRING and str(fixed) != str(ln["tokens"][int(lv["bad_tok"])]), "archive %d broken differs from fixed" % num)
		var raw_lines := []
		for li in range((lv["lines"] as Array).size()):
			var row: Dictionary = lv["lines"][li]
			var toks: Array = []
			for ti in range((row["tokens"] as Array).size()):
				var t: String = str(row["tokens"][ti])
				if li == int(lv["bad_line"]) and ti == int(lv["bad_tok"]):
					t = str(fixed)
				toks.append(t)
			raw_lines.append("  ".repeat(int(row["indent"])) + " ".join(toks))
		var joined := "\n".join(raw_lines)
		_ok(not texts.has(joined), "archive %d unique repaired config" % num)
		texts[joined] = true
		_ok(str(lv["validator"]).begins_with("line %02d, col" % (int(lv["bad_line"]) + 1)), "archive %d validator points at bad line" % num)

		# 1. Wrong token, correct-looking option -> rejected and counted.
		var st: Dictionary = E.initial_state(lv)
		_ok(not bool(st["solved"]) and E.rating(st) == "", "archive %d initial unsolved" % num)
		var wrong_tok := 0 if int(lv["bad_tok"]) > 0 else 1
		E.select_token(st, int(lv["bad_line"]), wrong_tok)
		_ok(E.choose_repair(lv, st, int(lv["answer"])) == 0, "archive %d wrong token rejected" % num)
		_ok(int(st["wrong"]) == 1 and not bool(st["solved"]), "archive %d wrong token increments miss" % num)

		# 2. Correct token, wrong repair -> rejected and counted.
		E.select_token(st, int(lv["bad_line"]), int(lv["bad_tok"]))
		var wrong_opt := (int(lv["answer"]) + 1) % 3
		_ok(E.choose_repair(lv, st, wrong_opt) == 0, "archive %d wrong option rejected" % num)
		_ok(int(st["wrong"]) == 2 and not bool(st["solved"]), "archive %d wrong option increments miss" % num)

		# 3. Correct token + correct repair -> solved, RESTORED (not perfect).
		_ok(E.choose_repair(lv, st, int(lv["answer"])) == 1, "archive %d correct repair accepted" % num)
		_ok(bool(st["solved"]), "archive %d solved flag" % num)
		_ok(E.rating(st) == "RESTORED", "archive %d rating RESTORED after miss" % num)
		var active: Array = E.active_lines(lv, st)
		var line_a: Dictionary = active[int(lv["bad_line"])]
		_ok(str(line_a["tokens"][int(lv["bad_tok"])]) == str(fixed), "archive %d applied token shown" % num)
		# Trying anything after solving is ignored.
		_ok(E.choose_repair(lv, st, int(lv["answer"])) == -1, "archive %d solved ignores input" % num)
		_ok(int(st["wrong"]) == 2, "archive %d miss count frozen after solve" % num)

		# 4. Fresh one-tap solve -> ONE-LINE FIX.
		var st2: Dictionary = E.initial_state(lv)
		_ok(E.choose_repair(lv, st2, int(lv["answer"])) == -1, "archive %d needs a selected token" % num)
		E.select_token(st2, int(lv["bad_line"]), int(lv["bad_tok"]))
		_ok(E.choose_repair(lv, st2, int(lv["answer"])) == 1, "archive %d fresh solve" % num)
		_ok(E.rating(st2) == "ONE-LINE FIX", "archive %d one-line rating" % num)

		# 5. Validator used -> RESTORED even with zero misses.
		var st3: Dictionary = E.initial_state(lv)
		E.use_validator(lv, st3)
		_ok(bool(st3["validator_used"]) and str(st3["validator_text"]) == str(lv["validator"]), "archive %d validator text" % num)
		E.select_token(st3, int(lv["bad_line"]), int(lv["bad_tok"]))
		_ok(E.choose_repair(lv, st3, int(lv["answer"])) == 1, "archive %d solved after validator" % num)
		_ok(E.rating(st3) == "RESTORED", "archive %d validator costs perfect rating" % num)

	_ok(seen_types.size() == 8, "campaign uses all eight error types")
	_ok(ids.size() == 80, "80 unique archive ids")

	var keys := {}
	for d in daily:
		var key := str(d["key"])
		_ok(not keys.has(key), "daily key %s unique" % key)
		keys[key] = true
		_ok(keys.size() <= 366, "daily key count bounded")
		_ok(int(d["answer"]) >= 0 and int(d["answer"]) < 3, "daily %s answer index" % key)
		_ok(etypes.has(d["etype"]), "daily %s known type" % key)
	_ok(keys.has("02-29"), "leap day present")
	_ok(keys.has("01-01") and keys.has("12-31"), "year boundaries present")
	_ok(keys.has("12-29"), "today key present")

	# Progress helpers.
	var solved := {"0": true, "1": true, "12": true}
	var stats: Array = E.chapter_stats(levels, solved)
	_ok(int(stats[0]["restored"]) == 2, "chapter 1 restored count")
	_ok(int(stats[1]["restored"]) == 1, "chapter 2 restored count")
	_ok(int(stats[0]["total"]) == 12 and int(stats[1]["total"]) == 14 and int(stats[5]["total"]) == 12, "chapter total counts")
	_ok(E.first_unsolved(levels, solved) == 2, "first unsolved overall")
	_ok(E.first_unsolved_in_chapter(levels, solved, 1) == 13, "first unsolved in chapter 2")
	_ok(E.first_unsolved_in_chapter(levels, {}, 3) == 40, "chapter 4 starts at archive 41")
	_ok(E.rating_rank("ONE-LINE FIX") > E.rating_rank("RESTORED"), "one-line outranks restored")
	_ok(E.rating_rank("RESTORED") > E.rating_rank(""), "restored outranks empty")

	print("RESULT checks=%d fails=%d" % [checks, fails])
	quit(0 if fails == 0 else 1)