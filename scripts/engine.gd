extends RefCounted
## Pure rules for Compile Errors: One Space.
## A level is solved only when the cursor is on the corrupted token AND the
## chosen replacement restores that exact token. Wrong attempts never alter
## the file; they are recorded for the restored rating.

static func initial_state(_level: Dictionary) -> Dictionary:
	return {
		"selected_line": -1,
		"selected_tok": -1,
		"wrong": 0,
		"solved": false,
		"validator_used": false,
		"validator_text": "",
		"applied": "",
	}


static func select_token(state: Dictionary, line_idx: int, tok_idx: int) -> void:
	if bool(state.get("solved", false)):
		return
	state["selected_line"] = line_idx
	state["selected_tok"] = tok_idx


static func clear_selection(state: Dictionary) -> void:
	state["selected_line"] = -1
	state["selected_tok"] = -1


static func use_validator(level: Dictionary, state: Dictionary) -> String:
	state["validator_used"] = true
	state["validator_text"] = str(level.get("validator", ""))
	return str(state["validator_text"])


static func choose_repair(level: Dictionary, state: Dictionary, opt_idx: int) -> int:
	# 1 = repaired and solved, 0 = rejected attempt, -1 = ignored
	if bool(state.get("solved", false)):
		return -1
	if int(state.get("selected_line", -1)) < 0 or int(state.get("selected_tok", -1)) < 0:
		return -1
	var opts: Array = level.get("options", [])
	if opt_idx < 0 or opt_idx >= opts.size():
		return -1
	var on_fault := int(state["selected_line"]) == int(level["bad_line"]) and int(state["selected_tok"]) == int(level["bad_tok"])
	if on_fault and opt_idx == int(level["answer"]):
		state["solved"] = true
		state["applied"] = str(opts[opt_idx])
		return 1
	state["wrong"] = int(state.get("wrong", 0)) + 1
	return 0


static func rating(state: Dictionary) -> String:
	if not bool(state.get("solved", false)):
		return ""
	if int(state.get("wrong", 0)) == 0 and not bool(state.get("validator_used", false)):
		return "ONE-LINE FIX"
	return "RESTORED"


static func active_lines(level: Dictionary, state: Dictionary) -> Array:
	# Returns the displayed tokens, with the accepted token substituted in.
	var out: Array = []
	var solved := bool(state.get("solved", false))
	var bad_line := int(level["bad_line"])
	var bad_tok := int(level["bad_tok"])
	for li in range((level["lines"] as Array).size()):
		var line: Dictionary = level["lines"][li]
		var toks: Array = []
		for ti in range((line["tokens"] as Array).size()):
			var tok := str(line["tokens"][ti])
			if solved and li == bad_line and ti == bad_tok:
				tok = str(state.get("applied", tok))
			toks.append(tok)
		out.append({"indent": int(line["indent"]), "tokens": toks})
	return out


static func chapter_stats(levels: Array, solved: Dictionary) -> Array:
	# [{id, total, restored}] for the six chapters.
	var stats: Array = []
	for ch in range(6):
		stats.append({"id": ch, "total": 0, "restored": 0})
	for i in range(levels.size()):
		var lv: Dictionary = levels[i]
		var ci := int(lv["chapter"])
		stats[ci]["total"] = int(stats[ci]["total"]) + 1
		if bool(solved.get(str(i), false)):
			stats[ci]["restored"] = int(stats[ci]["restored"]) + 1
	return stats


static func first_unsolved_in_chapter(levels: Array, solved: Dictionary, chapter: int) -> int:
	var first := -1
	for i in range(levels.size()):
		if int(levels[i]["chapter"]) != chapter:
			continue
		if first < 0:
			first = i
		if not bool(solved.get(str(i), false)):
			return i
	return first


static func first_unsolved(levels: Array, solved: Dictionary) -> int:
	for i in range(levels.size()):
		if not bool(solved.get(str(i), false)):
			return i
	return 0


static func rating_rank(r: String) -> int:
	# Lower is better. ONE-LINE FIX is the perfect solve.
	if r == "ONE-LINE FIX":
		return 2
	if r == "RESTORED":
		return 1
	return 0