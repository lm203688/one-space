extends SceneTree
## Headless full-flow UI test for Compile Errors: One Space.
## Run: Godot --headless --path app -s res://tests/smoke_ui.gd

const E = preload("res://scripts/engine.gd")

var main: Control
var fails := 0
var checks := 0


func _ck(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", msg)


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _reset(sound: bool = false) -> void:
	main.progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {},
		"settings": {"sound": sound}, "current": 0}
	main._normalize_progress()


func _solve_current() -> void:
	main._tap_token(int(main.level["bad_line"]), int(main.level["bad_tok"]))
	_ck(main.state["selected_line"] == int(main.level["bad_line"]) and main.state["selected_tok"] == int(main.level["bad_tok"]), "token selection registers")
	main._on_button("opt:" + str(int(main.level["answer"])))
	_ck(bool(main.state.get("solved", false)), "repair solves archive " + str(main.level.get("num", "")))


func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn")
	main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)

	main.today_override = "2026-12-29"
	_reset(false)
	_ck(main.screen == "title", "boot to title")
	_ck(main.font_display != null and main.font_body != null and main.font_mono != null, "fonts loaded")
	_ck(main.levels.size() == 80 and main.daily.size() == 366 and main.daily_by_key.size() == 366, "data loaded")
	_ck(main.chapters.size() == 6 and main.error_types.size() == 8, "chapters and codex loaded")

	# Begin starts archive 1.
	main._on_button("begin")
	await _frames(1)
	_ck(main.screen == "game" and not main.is_daily and main.level_index == 0, "begin starts archive 1")
	_ck(not bool(main.state["solved"]) and int(main.state["wrong"]) == 0, "initial state clean")

	# Wrong token + right option: rejected, miss counted, selection cleared.
	var wrong_tok := 0 if int(main.level["bad_tok"]) > 0 else 1
	main._tap_token(int(main.level["bad_line"]), wrong_tok)
	main._on_button("opt:" + str(int(main.level["answer"])))
	_ck(int(main.state["wrong"]) == 1, "wrong token counts a miss")
	_ck(not bool(main.state["solved"]), "wrong token does not solve")
	_ck(int(main.state["selected_line"]) == -1 and main.shake_t > 0.0, "wrong attempt shakes and clears cursor")
	_ck(main.wrong_flash_line == int(main.level["bad_line"]) and main.wrong_flash_tok == wrong_tok, "wrong flash remembers token")

	# Correct token + wrong option: rejected again.
	main._tap_token(int(main.level["bad_line"]), int(main.level["bad_tok"]))
	main._on_button("opt:" + str((int(main.level["answer"]) + 1) % 3))
	_ck(int(main.state["wrong"]) == 2 and not bool(main.state["solved"]), "wrong repair counts a miss")

	# Validator reveals only the line text.
	main._on_button("validator")
	_ck(bool(main.state["validator_used"]) and str(main.state["validator_text"]) == str(main.level["validator"]), "validator reveals first fault")
	main._on_button("validator")
	_ck(int(main.state["wrong"]) == 2, "validator is read-only and never adds misses")

	# Correct token + correct repair after misses -> RESTORED.
	main._tap_token(int(main.level["bad_line"]), int(main.level["bad_tok"]))
	main._on_button("opt:" + str(int(main.level["answer"])))
	_ck(bool(main.state["solved"]), "archive 1 solved")
	_ck(main._rating_label() == "RESTORED", "assisted solve is RESTORED")
	_ck(bool(main.progress["solved"].get("0", false)), "archive 0 saved solved")
	_ck(str(main.progress["ratings"].get("0", "")) == "RESTORED", "archive 0 rating saved")
	_ck(main.progress["seen"].has(str(main.level["etype"])), "error type logged in codex")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(main.SAVE_PATH))
	_ck(typeof(saved) == TYPE_DICTIONARY and saved["solved"].has("0"), "save file contains archive 0")
	# Input locked after solve.
	var wrong_before := int(main.state["wrong"])
	main._tap_token(0, 0)
	main._on_button("opt:" + str(int(main.level["answer"])))
	_ck(int(main.state["wrong"]) == wrong_before and bool(main.state["solved"]), "solved archive ignores further input")

	# Next archive via button; solve cleanly -> ONE-LINE FIX.
	main._on_button("next")
	await _frames(1)
	_ck(main.level_index == 1, "next advances to archive 2")
	_solve_current()
	_ck(main._rating_label() == "ONE-LINE FIX", "first-try solve is ONE-LINE FIX")
	_ck(str(main.progress["ratings"].get("1", "")) == "ONE-LINE FIX", "one-line rating saved")

	# Back to shifts; all six cards available and chapter 2 begins at archive 13.
	main._on_button("shifts")
	_ck(main.screen == "shifts", "back to shifts")
	main._on_button("shift:1")
	await _frames(1)
	_ck(main.screen == "game" and not main.is_daily and main.level_index == 12, "shift 2 starts at archive 13")
	_ck(int(main.levels[12]["chapter"]) == 1, "archive 13 belongs to chapter 2")

	# Replaying a RESTORED archive with a clean solve upgrades to ONE-LINE FIX.
	main._start_level(0)
	await _frames(1)
	_solve_current()
	_ck(str(main.progress["ratings"].get("0", "")) == "ONE-LINE FIX", "perfect replay upgrades rating")

	# Codex and settings navigation.
	main._go_title()
	main._on_button("codex")
	_ck(main.screen == "codex", "codex opens")
	_ck(main.progress["seen"].size() >= 1, "codex has logged faults")
	main._on_button("title")
	main._on_button("settings")
	_ck(main.screen == "settings", "settings opens")
	_ck(not main._sound_on(), "sound starts off in test state")
	main._on_button("sound")
	_ck(main._sound_on(), "sound toggles on")
	_ck(bool(main.progress["settings"]["sound"]), "sound preference saved")
	main._on_button("sound")
	_ck(not main._sound_on(), "sound toggles off")

	# Erase requires a second tap inside the arm window.
	main._on_button("erase")
	_ck(main.reset_armed_t > 0.0 and main.progress["solved"].size() >= 2, "first erase tap only arms")
	main._on_button("erase")
	await _frames(1)
	_ck(main.screen == "title" and main.progress["solved"].size() == 0, "second erase tap clears progress")

	# Daily alert: fresh, solvable, persisted, replay shows stored result.
	main._on_button("daily")
	await _frames(2)
	_ck(main.screen == "game" and main.is_daily, "daily opens in game screen")
	_ck(str(main.level["key"]) == "12-29", "daily uses today's key 12-29")
	_ck(not bool(main.state["solved"]), "daily starts unsolved")
	_solve_current()
	_ck(main._rating_label() == "ONE-LINE FIX", "daily one-line solve")
	_ck(str(main.progress["daily"].get("2026-12-29", "")) == "ONE-LINE FIX", "daily result saved")
	main._on_button("title")
	main._on_button("daily")
	await _frames(1)
	_ck(bool(main.state["solved"]) and main._rating_label() == "ONE-LINE FIX", "reopened daily shows stored result")

	# Every archive can be opened, accepts the pointer-equivalent click path,
	# and solves with the canonical answer.
	_reset(false)
	for i in range(main.levels.size()):
		main._start_level(i)
		await _frames(1)
		_solve_current()
		_ck(bool(main.progress["solved"].get(str(i), false)), "all-80 save archive %d" % i)
	# Progress helpers after full sweep.
	_ck(main.progress["solved"].size() == 80, "all 80 archives marked solved")
	main._go_shifts()
	await _frames(1)
	_ck(main.screen == "shifts", "shifts opens after full sweep")
	var all_stats: Array = E.chapter_stats(main.levels, main.progress["solved"])
	for s in all_stats:
		_ck(int(s["restored"]) == int(s["total"]), "chapter %d fully restored" % int(s["id"]))

	# Leave a clean profile.
	_reset(true)
	main._write_save()
	print("SMOKE RESULT checks=%d fails=%d" % [checks, fails])
	quit(0 if fails == 0 else 1)