extends SceneTree
## Deterministic screenshot + pointer-hit driver for Compile Errors: One Space.
## Run with a real window:
##   OSP_SHOT_DIR=shots godot --path . --resolution 360x640 --script scripts/capture_shots.gd
## Also runs at 360x780 (tall) and 480x640 (wide/tablet).

const E = preload("res://scripts/engine.gd")

var main: Control
var out_dir := ""
var tag := ""
var pointer_ok := false


func _initialize() -> void:
	out_dir = OS.get_environment("OSP_SHOT_DIR")
	if out_dir == "":
		out_dir = "res://shots"
	tag = OS.get_environment("OSP_SHOT_TAG")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _shot(name: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_texture().get_image()
	var path := out_dir.path_join(name)
	var err := img.save_png(path)
	print("SHOT ", tag, " ", name, " ", img.get_width(), "x", img.get_height(), " err=", err)


func _token_center(li: int, ti: int) -> Vector2:
	for tr in main.token_rects:
		if int(tr["line"]) == li and int(tr["tok"]) == ti:
			return (tr["rect"] as Rect2).get_center()
	return Vector2(-1, -1)


func _tap_bad_token() -> bool:
	var p := _token_center(int(main.level["bad_line"]), int(main.level["bad_tok"]))
	if p.x < 0:
		return false
	main._pointer_down(p)
	return int(main.state["selected_line"]) == int(main.level["bad_line"]) and int(main.state["selected_tok"]) == int(main.level["bad_tok"])


func _tap_option(idx: int) -> bool:
	var id := "opt:" + str(idx)
	if not main.buttons.has(id):
		return false
	main._pointer_down((main.buttons[id] as Rect2).get_center())
	return true


func _solve_by_pointer() -> bool:
	var tapped := _tap_bad_token()
	if not tapped:
		return false
	_tap_option(int(main.level["answer"]))
	return bool(main.state.get("solved", false))


func _solve_shot() -> void:
	# direct rule path for states where the pointer path was already verified
	E.select_token(main.state, int(main.level["bad_line"]), int(main.level["bad_tok"]))
	E.choose_repair(main.level, main.state, int(main.level["answer"]))
	main._on_solved()


func _reset_progress(sound_on: bool = false) -> void:
	main.progress = {
		"solved": {}, "ratings": {}, "daily": {}, "seen": {},
		"settings": {"sound": sound_on}, "current": 0,
	}


func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn")
	main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)
	main.today_override = "2026-12-29"
	_reset_progress(false)
	main._normalize_progress()
	main._go_title()
	main.clock_t = 0.85
	await _frames(2)
	await _shot("01_title.png")

	# archive 1 fresh
	main._start_level(0)
	main.clock_t = 0.4
	await _frames(3)
	await _shot("02_archive_01_fresh.png")

	# pointer path: tap the real bad token through the hit map
	main._start_level(0)
	await _frames(2)
	var tapped := _tap_bad_token()
	pointer_ok = tapped and int(main.state["selected_line"]) == int(main.level["bad_line"])
	print("POINTER ", tag, " tap_token=", tapped, " selected=", main.state["selected_line"], ",", main.state["selected_tok"])
	await _frames(2)
	await _shot("03_archive_01_cursor.png")
	_tap_option(int(main.level["answer"]))
	var solved_by_pointer := bool(main.state.get("solved", false))
	print("POINTER ", tag, " solve=", solved_by_pointer, " rating=", main.state.get("applied", ""))
	if not solved_by_pointer:
		pointer_ok = false
	await _frames(2)
	await _shot("04_archive_01_solved.png")

	# archive 2: validator shows the first fault line, then restored
	main._start_level(1)
	await _frames(2)
	main._on_button("validator")
	main.clock_t = 1.1
	await _frames(2)
	await _shot("05_archive_02_validator.png")
	_solve_shot()
	await _frames(2)
	await _shot("06_archive_02_solved.png")

	# chapter 2 mid-archive: stray semicolon in a nested block
	main._start_level(14)
	await _frames(3)
	await _shot("07_archive_15_change_window.png")

	# chapter 3: misspelled key with cursor on it
	main._start_level(30)
	await _frames(2)
	_tap_bad_token()
	await _frames(2)
	await _shot("08_archive_31_cursor.png")

	# deep chapter 5 archive with wrong closing bracket
	main._start_level(55)
	await _frames(3)
	await _shot("09_archive_56_wrong_bracket.png")

	# six shifts with believable mid-game progress
	_reset_progress(false)
	var solved_ids := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10,
		12, 13, 14, 15, 16, 17,
		26, 27, 28, 29, 30, 31,
		44, 45,
		54]
	for i in solved_ids:
		main.progress["solved"][str(i)] = true
		main.progress["ratings"][str(i)] = "ONE-LINE FIX" if i % 3 == 0 else "RESTORED"
	for k in ["missing_quote", "extra_comma", "missing_comma", "wrong_bracket", "misspelled_key", "bad_literal", "missing_colon"]:
		main.progress["seen"][k] = true
	main._go_shifts()
	await _frames(2)
	await _shot("10_six_shifts.png")

	# codex: seven of eight faults logged; stray semicolon still unseen
	main._go_codex()
	await _frames(2)
	await _shot("11_error_codex.png")

	# daily alert for 29 Dec 2026
	main._start_daily()
	await _frames(3)
	await _shot("12_daily_alert.png")
	_solve_shot()
	await _frames(2)
	await _shot("13_daily_solved.png")

	# settings
	main._go_settings()
	await _frames(2)
	await _shot("14_settings.png")

	# clean demo save so the local profile has no demo marks
	main.progress = {
		"solved": {}, "ratings": {}, "daily": {}, "seen": {},
		"settings": {"sound": true}, "current": 0,
	}
	main._write_save()
	await _frames(1)
	print("CAPTURE DONE ", tag, " pointer_ok=", pointer_ok)
	quit(0 if pointer_ok else 2)
