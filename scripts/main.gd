extends Control
## Compile Errors: One Space - a midnight syntax-repair puzzle.
## Screens: title, six shifts, editor/archive (campaign or daily), error codex, settings.
## All artwork is drawn in code; all audio is synthesized at runtime.

const E = preload("res://scripts/engine.gd")
const LEVELS_PATH := "res://data/levels.json"
const SAVE_PATH := "user://one_space_save.json"

const BG := Color("070b18")
const BG2 := Color("0d1428")
const GRID := Color("111c36")
const PANEL := Color("0f1930")
const PANEL_HI := Color("162341")
const LINE := Color("263a5f")
const LINE_HI := Color("36507d")
const CYAN := Color("67e8f9")
const TEAL := Color("5eead4")
const AMBER := Color("ffc857")
const RED := Color("ff4d5f")
const RED_SOFT := Color("ff8b96")
const VIOLET := Color("c4b5fd")
const PINK := Color("f472b6")
const TEXT := Color("e7eefb")
const MUTED := Color("8ea3c6")
const DIM := Color("566b90")

const CH_COLORS := [Color("67e8f9"), Color("5eead4"), Color("ffc857"),
	Color("c4b5fd"), Color("fb923c"), Color("fb7185")]

var data: Dictionary = {}
var chapters: Array = []
var error_types: Dictionary = {}
var levels: Array = []
var daily: Array = []
var daily_by_key: Dictionary = {}

var font_display: Font
var font_bold: Font
var font_body: Font
var font_mono: Font

var screen := "title"
var level_index := 0
var level: Dictionary = {}
var state: Dictionary = {}
var is_daily := false
var daily_date := ""

var progress: Dictionary = {}
var today_override := ""

var buttons: Dictionary = {}
var token_rects: Array = []
var clock_t := 0.0
var shake_t := 0.0
var wrong_flash_t := 0.0
var wrong_flash_line := -1
var wrong_flash_tok := -1
var reset_armed_t := 0.0
var solved_pulse_t := 0.0

var audio_player: AudioStreamPlayer
var streams: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_fonts()
	_load_levels()
	_load_save()
	_setup_audio()
	resized.connect(queue_redraw)
	set_process(true)
	_go_title()


func _load_fonts() -> void:
	font_display = ThemeDB.fallback_font
	font_bold = ThemeDB.fallback_font
	font_body = ThemeDB.fallback_font
	font_mono = ThemeDB.fallback_font
	var a = load("res://assets/fonts/Lato-Black.ttf")
	if a is Font:
		font_display = a
	var b = load("res://assets/fonts/Lato-Bold.ttf")
	if b is Font:
		font_bold = b
	var c = load("res://assets/fonts/Lato-Regular.ttf")
	if c is Font:
		font_body = c
	var d = load("res://assets/fonts/ShareTechMono-Regular.ttf")
	if d is Font:
		font_mono = d


func _load_levels() -> void:
	var f := FileAccess.open(LEVELS_PATH, FileAccess.READ)
	if f == null:
		push_error("levels.json missing")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		data = parsed
		chapters = data.get("chapters", [])
		error_types = data.get("error_types", {})
		levels = data.get("levels", [])
		daily = data.get("daily", [])
		for lv in daily:
			daily_by_key[str(lv.get("key", ""))] = lv


func _normalize_progress() -> void:
	if typeof(progress) != TYPE_DICTIONARY:
		progress = {}
	for k in ["solved", "ratings", "daily", "seen"]:
		if typeof(progress.get(k)) != TYPE_DICTIONARY:
			progress[k] = {}
	var st = progress.get("settings")
	if typeof(st) != TYPE_DICTIONARY:
		st = {}
		progress["settings"] = st
	if typeof(st.get("sound")) != TYPE_BOOL:
		st["sound"] = true
	if typeof(progress.get("current")) != TYPE_FLOAT and typeof(progress.get("current")) != TYPE_INT:
		progress["current"] = 0


func _load_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			progress = parsed
	_normalize_progress()


func _write_save() -> void:
	_normalize_progress()
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(progress))


func _sound_on() -> bool:
	var st: Dictionary = progress.get("settings", {})
	return bool(st.get("sound", true))


func _setup_audio() -> void:
	audio_player = AudioStreamPlayer.new()
	audio_player.name = "Tones"
	add_child(audio_player)
	streams["click"] = _make_wav([760.0], 0.035, 0.25)
	streams["select"] = _make_wav([520.0, 640.0], 0.03, 0.28)
	streams["error"] = _make_wav([220.0, 170.0], 0.11, 0.34)
	streams["alarm"] = _make_wav([980.0, 740.0], 0.09, 0.25)
	streams["success"] = _make_wav([523.25, 659.25, 783.99, 1046.5], 0.075, 0.3)


func _make_wav(freqs: Array, step: float, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var total := int(float(freqs.size()) * step * rate)
	var bytes := PackedByteArray()
	bytes.resize(total * 2)
	for i in range(total):
		var t := float(i) / float(rate)
		var idx: int = min(int(t / step), freqs.size() - 1)
		var f := float(freqs[idx])
		var local := fmod(t, step) / step
		var env := (1.0 - local) * 0.75 + 0.08
		var s := sin(TAU * f * t) * vol * env
		var v := int(clamp(s, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	return wav


func _play(kind: String) -> void:
	if not _sound_on() or audio_player == null:
		return
	var s = streams.get(kind)
	if s is AudioStreamWAV:
		audio_player.stream = s
		audio_player.play()


func _today() -> String:
	if today_override != "":
		return today_override
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


func _today_md() -> String:
	var t := _today()
	if t.length() >= 5:
		return t.substr(t.length() - 5)
	return "12-29"


func _process(delta: float) -> void:
	clock_t += delta
	shake_t = maxf(0.0, shake_t - delta)
	wrong_flash_t = maxf(0.0, wrong_flash_t - delta)
	solved_pulse_t = maxf(0.0, solved_pulse_t - delta)
	if reset_armed_t > 0.0:
		reset_armed_t = maxf(0.0, reset_armed_t - delta)
	queue_redraw()


# ------------------------------------------------------------------ navigation
func _go_title() -> void:
	screen = "title"
	state = {}
	level = {}
	is_daily = false
	queue_redraw()


func _go_shifts() -> void:
	screen = "shifts"
	is_daily = false
	queue_redraw()


func _go_codex() -> void:
	screen = "codex"
	queue_redraw()


func _go_settings() -> void:
	screen = "settings"
	reset_armed_t = 0.0
	queue_redraw()


func _start_level(idx: int) -> void:
	if idx < 0 or idx >= levels.size():
		return
	level_index = idx
	level = levels[idx]
	state = E.initial_state(level)
	is_daily = false
	screen = "game"
	shake_t = 0.0
	wrong_flash_t = 0.0
	solved_pulse_t = 0.0
	progress["current"] = idx
	_write_save()
	_play("select")
	queue_redraw()


func _start_daily() -> void:
	daily_date = _today()
	var key := _today_md()
	var lvl = daily_by_key.get(key)
	if lvl == null and daily.size() > 0:
		lvl = daily[0]
	if lvl == null:
		return
	level = lvl
	is_daily = true
	state = E.initial_state(level)
	var done = progress.get("daily", {}).get(daily_date)
	if typeof(done) == TYPE_STRING or typeof(done) == TYPE_BOOL:
		if typeof(done) == TYPE_STRING:
			state["solved"] = true
			state["applied"] = str(level["options"][int(level["answer"])])
			state["stored_rating"] = str(done)
		elif bool(done):
			state["solved"] = true
			state["applied"] = str(level["options"][int(level["answer"])])
			state["stored_rating"] = "RESTORED"
	screen = "game"
	shake_t = 0.0
	wrong_flash_t = 0.0
	_play("select")
	queue_redraw()


func _on_solved() -> void:
	var r: String = E.rating(state)
	var etype := str(level.get("etype", ""))
	if etype != "":
		progress["seen"][etype] = true
	if is_daily:
		progress["daily"][daily_date] = r
	else:
		var key := str(level_index)
		progress["solved"][key] = true
		var old := str(progress["ratings"].get(key, ""))
		if E.rating_rank(r) >= E.rating_rank(old):
			progress["ratings"][key] = r
	_write_save()
	solved_pulse_t = 0.6
	_play("success")


func _tap_token(li: int, ti: int) -> void:
	if state.is_empty() or bool(state.get("solved", false)):
		return
	E.select_token(state, li, ti)
	wrong_flash_t = 0.0
	_play("click")


func _choose_option(idx: int) -> void:
	var res: int = E.choose_repair(level, state, idx)
	if res == 1:
		_on_solved()
	elif res == 0:
		wrong_flash_line = int(state.get("selected_line", -1))
		wrong_flash_tok = int(state.get("selected_tok", -1))
		E.clear_selection(state)
		shake_t = 0.24
		wrong_flash_t = 0.36
		_play("error")


func _on_button(id: String) -> void:
	if id == "begin":
		_start_level(E.first_unsolved(levels, progress["solved"]))
	elif id == "shifts":
		_go_shifts()
	elif id == "title":
		_go_title()
	elif id == "daily":
		_start_daily()
	elif id == "codex":
		_go_codex()
	elif id == "settings":
		_go_settings()
	elif id.begins_with("shift:"):
		var ch := int(id.substr(6))
		_start_level(E.first_unsolved_in_chapter(levels, progress["solved"], ch))
	elif id == "validator":
		if not bool(state.get("solved", false)):
			E.use_validator(level, state)
			_play("alarm")
	elif id.begins_with("opt:"):
		_choose_option(int(id.substr(4)))
	elif id == "next":
		if level_index + 1 < levels.size():
			_start_level(level_index + 1)
		else:
			_go_shifts()
	elif id == "sound":
		progress["settings"]["sound"] = not _sound_on()
		_write_save()
		if _sound_on():
			_play("click")
	elif id == "erase":
		if reset_armed_t > 0.0:
			progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {},
				"settings": {"sound": true}, "current": 0}
			_write_save()
			reset_armed_t = 0.0
			_go_title()
		else:
			reset_armed_t = 3.0
			_play("alarm")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer_down(event.position)
		accept_event()
	elif event is InputEventScreenTouch and event.pressed:
		_pointer_down(event.position)
		accept_event()


func _pointer_down(pos: Vector2) -> void:
	for id in buttons.keys():
		var r: Rect2 = buttons[id]
		if r.has_point(pos):
			_on_button(str(id))
			return
	if screen == "game" and not state.is_empty() and not bool(state.get("solved", false)):
		for i in range(token_rects.size() - 1, -1, -1):
			var tr: Dictionary = token_rects[i]
			if (tr["rect"] as Rect2).has_point(pos):
				_tap_token(int(tr["line"]), int(tr["tok"]))
				return


# ------------------------------------------------------------------ drawing helpers
func _panel(rect: Rect2, fill: Color = PANEL, border: Color = LINE, border_w: float = 1.0) -> void:
	draw_rect(rect, fill, true)
	if border_w > 0.0:
		draw_rect(rect, border, false, border_w)


func _button(id: String, rect: Rect2, label: String, style: String = "secondary", fsize: int = 11, mono: bool = true) -> void:
	buttons[id] = rect
	var f: Font = font_mono if mono else font_bold
	var fill := PANEL_HI
	var border := LINE_HI
	var fg := TEXT
	if style == "primary":
		fill = TEAL
		border = TEAL
		fg = BG
	elif style == "amber":
		fill = AMBER
		border = AMBER
		fg = BG
	elif style == "danger":
		fill = RED
		border = RED
		fg = BG
	elif style == "ghost":
		fill = Color(PANEL, 0.55)
		border = LINE
		fg = MUTED
	elif style == "option":
		fill = Color(PANEL_HI, 0.95)
		border = CYAN
		fg = AMBER
	draw_rect(rect, fill, true)
	if style != "primary" and style != "amber" and style != "danger":
		draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 1), border, true)
		draw_rect(Rect2(rect.position.x, rect.position.y + rect.size.y - 1, rect.size.x, 1), Color(border, 0.55), true)
	draw_rect(rect, border, false, 1.0)
	var baseline := rect.position.y + rect.size.y * 0.5 + float(fsize) * 0.34
	draw_string(f, Vector2(rect.position.x, baseline), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fsize, fg)


func _draw_bg(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), BG, true)
	var gs := 36.0
	var gx := fmod(w, gs)
	while gx < w:
		draw_line(Vector2(gx, 0), Vector2(gx, h), GRID, 1.0)
		gx += gs
	var gy := 0.0
	while gy < h:
		draw_line(Vector2(0, gy), Vector2(w, gy), GRID, 1.0)
		gy += gs
	draw_circle(Vector2(w * 0.92, 88.0), 170.0, Color(CYAN, 0.035))
	draw_circle(Vector2(w * 0.06, h - 70.0), 180.0, Color(RED, 0.035))


func _draw_heartbeat(y: float, w: float, col: Color, amp: float = 8.0) -> void:
	var pts := PackedVector2Array()
	var period := 94.0
	var phase := fmod(clock_t * 52.0, period)
	var x := 0.0
	while x <= w + 0.1:
		var q := fmod(x + phase, period)
		var dy := 0.0
		if q >= 30.0 and q < 36.0:
			dy = -0.25 * amp * (q - 30.0) / 6.0
		elif q >= 36.0 and q < 42.0:
			dy = -0.25 * amp + 1.25 * amp * (q - 36.0) / 6.0
		elif q >= 42.0 and q < 50.0:
			dy = 1.0 * amp - 1.6 * amp * (q - 42.0) / 8.0
		elif q >= 50.0 and q < 56.0:
			dy = -0.6 * amp + 0.6 * amp * (q - 50.0) / 6.0
		elif q >= 70.0 and q < 78.0:
			dy = -0.35 * amp * sin((q - 70.0) / 8.0 * PI)
		pts.append(Vector2(x, y + dy))
		x += 4.0
	draw_polyline(pts, col, 1.5, true)


func _wrapped(font: Font, text: String, pos: Vector2, max_w: float, size: int, col: Color, line_h: float, max_lines: int = 3) -> int:
	var words := text.split(" ")
	var lines: Array = []
	var cur := ""
	for word in words:
		var trial := word if cur == "" else cur + " " + word
		if font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w and cur != "":
			lines.append(cur)
			cur = word
		else:
			cur = trial
	if cur != "":
		lines.append(cur)
	for i in range(min(lines.size(), max_lines)):
		draw_string(font, Vector2(pos.x, pos.y + float(i) * line_h), str(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, max_w, size, col)
	return min(lines.size(), max_lines)


func _small_back(id: String, rect: Rect2, label: String) -> void:
	buttons[id] = rect
	draw_rect(rect, Color(PANEL, 0.9), true)
	draw_rect(rect, LINE, false, 1.0)
	draw_string(font_mono, Vector2(rect.position.x + 10.0, rect.position.y + 20.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)


# ------------------------------------------------------------------ draw dispatch
func _draw() -> void:
	buttons = {}
	token_rects = []
	var w := size.x
	var h := size.y
	_draw_bg(w, h)
	if screen == "title":
		_draw_title(w, h)
	elif screen == "shifts":
		_draw_shifts(w, h)
	elif screen == "game":
		_draw_game(w, h)
	elif screen == "codex":
		_draw_codex(w, h)
	elif screen == "settings":
		_draw_settings(w, h)


# ------------------------------------------------------------------ title
func _draw_title(w: float, h: float) -> void:
	var cx := w * 0.5
	var base := maxf(0.0, (h - 640.0) * 0.42)
	_draw_heartbeat(28.0, w, Color(RED, 0.8), 7.0)
	draw_string(font_mono, Vector2(0, 62.0 + base), "A MIDNIGHT SYNTAX PUZZLE", HORIZONTAL_ALIGNMENT_CENTER, w, 11, MUTED)
	draw_string(font_display, Vector2(0, 142.0 + base), "ONE", HORIZONTAL_ALIGNMENT_CENTER, w, 78, TEXT)
	draw_string(font_display, Vector2(0, 208.0 + base), "SPACE", HORIZONTAL_ALIGNMENT_CENTER, w, 78, CYAN)
	# Blinking alert tag
	if fmod(clock_t, 1.4) < 0.95:
		draw_circle(Vector2(cx - 71.0, 227.0 + base), 3.2, RED)
	draw_string(font_mono, Vector2(cx - 61.0, 231.0 + base), "02:17  PAGER ALERT", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, RED_SOFT)
	draw_string(font_bold, Vector2(0, 256.0 + base), "EIGHTY BROKEN FILES. ONE WRONG CHARACTER EACH.", HORIZONTAL_ALIGNMENT_CENTER, w, 11, MUTED)

	# Terminal card
	var cw := minf(336.0, w - 32.0)
	var card := Rect2(cx - cw * 0.5, 274.0 + base, cw, 154.0)
	_panel(card, PANEL, LINE_HI, 1.0)
	draw_rect(Rect2(card.position.x, card.position.y, cw, 26.0), PANEL_HI, true)
	draw_circle(Vector2(card.position.x + 14.0, card.position.y + 13.0), 3.2, RED)
	draw_circle(Vector2(card.position.x + 26.0, card.position.y + 13.0), 3.2, AMBER)
	draw_circle(Vector2(card.position.x + 38.0, card.position.y + 13.0), 3.2, TEAL)
	draw_string(font_mono, Vector2(card.position.x + 54.0, card.position.y + 17.0), "master.json", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MUTED)
	draw_string(font_mono, Vector2(card.position.x + cw - 68.0, card.position.y + 17.0), "READ ONLY", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, DIM)
	var fs := 11.5
	var lh := 17.5
	var code_x := card.position.x + 16.0
	var code_y := card.position.y + 43.0
	var table := [
		[0.0, 0, "{", TEXT],
		[12.0, 1, "\"service\":", CYAN], [86.0, 1, "\"ledger-sync\",", AMBER],
		[12.0, 2, "\"mode\":", CYAN], [68.0, 2, "\"fixed,", AMBER],
		[0.0, 3, "}", TEXT],
	]
	for row in table:
		var tx: float = code_x + float(row[0])
		var ty: float = code_y + float(int(row[1])) * lh
		draw_string(font_mono, Vector2(tx, ty), str(row[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, row[3])
	# Highlight the broken token on line 2
	var bad_x := code_x + 68.0
	var bad_w := font_mono.get_string_size("\"fixed,", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var bad_y := code_y + 2.0 * lh
	draw_rect(Rect2(bad_x - 2.0, bad_y - 12.5, bad_w + 4.0, 16.0), Color(RED, 0.16), true)
	draw_line(Vector2(bad_x, bad_y + 3.0), Vector2(bad_x + bad_w, bad_y + 3.0), RED, 1.5)
	draw_string(font_mono, Vector2(bad_x + bad_w + 8.0, bad_y), "< expected \"", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, RED_SOFT)
	draw_string(font_mono, Vector2(code_x, code_y + 4.0 * lh + 4.0), "line 03  col 11  parser stopped here", HORIZONTAL_ALIGNMENT_LEFT, -1, 8.5, DIM)

	# Actions
	var bw := minf(296.0, w - 44.0)
	var bx := cx - bw * 0.5
	_button("begin", Rect2(bx, 448.0 + base, bw, 50.0), "START SHIFT", "primary", 15)
	var gap := 8.0
	var half := (bw - gap) * 0.5
	_button("daily", Rect2(bx, 510.0 + base, half, 40.0), "DAILY ALERT", "secondary", 11)
	_button("codex", Rect2(bx + half + gap, 510.0 + base, half, 40.0), "ERROR CODEX", "secondary", 11)
	draw_string(font_mono, Vector2(0, 574.0 + base), "v1.0  |  OFFLINE  |  NO ADS  |  NO ACCOUNT", HORIZONTAL_ALIGNMENT_CENTER, w, 8.5, DIM)
	buttons["settings"] = Rect2(cx - 60.0, 584.0 + base, 120.0, 26.0)
	draw_string(font_mono, Vector2(0, 602.0 + base), "SETTINGS", HORIZONTAL_ALIGNMENT_CENTER, w, 9.5, MUTED)
	_draw_heartbeat(h - 14.0, w, Color(CYAN, 0.35), 5.0)


# ------------------------------------------------------------------ shifts
func _draw_shifts(w: float, h: float) -> void:
	_small_back("title", Rect2(12.0, 12.0, 88.0, 30.0), "< TITLE")
	draw_string(font_display, Vector2(16.0, 74.0), "THE SIX SHIFTS", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, TEXT)
	var solved: Dictionary = progress.get("solved", {})
	var restored := solved.size()
	draw_string(font_mono, Vector2(16.0, 93.0), "%02d / 80 RESTORED" % restored, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, CYAN)
	draw_string(font_mono, Vector2(0, 93.0), "ONE BAD TOKEN EACH", HORIZONTAL_ALIGNMENT_RIGHT, w - 16.0, 9, DIM)
	# overall bar
	var bar := Rect2(16.0, 102.0, w - 32.0, 4.0)
	draw_rect(bar, PANEL_HI, true)
	draw_rect(Rect2(bar.position.x, bar.position.y, bar.size.x * float(restored) / 80.0, 4.0), CYAN, true)

	var stats: Array = E.chapter_stats(levels, solved)
	var top := 120.0
	var gap := 7.0
	var row_h: float = floorf((h - top - 16.0 - 5.0 * gap) / 6.0)
	for i in range(chapters.size()):
		var ch: Dictionary = chapters[i]
		var col: Color = CH_COLORS[i]
		var r := Rect2(12.0, top + float(i) * (row_h + gap), w - 24.0, row_h)
		buttons["shift:" + str(i)] = r
		_panel(r, PANEL, LINE, 1.0)
		draw_rect(Rect2(r.position.x, r.position.y, 4.0, row_h), col, true)
		draw_string(font_mono, Vector2(r.position.x + 16.0, r.position.y + row_h * 0.5 + 8.0), "%02d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, col)
		draw_string(font_bold, Vector2(r.position.x + 60.0, r.position.y + 28.0), str(ch["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TEXT)
		var total := int(stats[i]["total"])
		var got := int(stats[i]["restored"])
		draw_string(font_mono, Vector2(r.position.x + 60.0, r.position.y + 45.0), "%s  |  %d / %d" % [str(ch["code"]), got, total], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, MUTED)
		# mini progress bar
		var mb := Rect2(r.position.x + 60.0, r.position.y + row_h - 14.0, r.size.x - 150.0, 3.0)
		draw_rect(mb, PANEL_HI, true)
		if total > 0 and got > 0:
			draw_rect(Rect2(mb.position.x, mb.position.y, mb.size.x * float(got) / float(total), 3.0), col, true)
		var badge := "OPEN"
		var badge_col := col
		if got >= total and total > 0:
			badge = "CLOSED"
			badge_col = TEAL
		draw_string(font_mono, Vector2(r.position.x + r.size.x - 84.0, r.position.y + row_h * 0.5 + 4.0), badge, HORIZONTAL_ALIGNMENT_RIGHT, 68.0, 10, badge_col)
		draw_string(font_mono, Vector2(r.position.x + r.size.x - 12.0, r.position.y + row_h * 0.5 + 4.0), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, badge_col)


# ------------------------------------------------------------------ token coloring
func _token_color(tok: String) -> Color:
	if tok == "{" or tok == "}" or tok == "}," or tok == "[" or tok == "]" or tok == "],":
		return TEXT
	if tok.ends_with(":") and tok.begins_with("\""):
		return CYAN
	if tok.begins_with("\""):
		return AMBER
	var base := tok.rstrip(",")
	if base == "true" or base == "false":
		return PINK
	if base == "null":
		return VIOLET
	if base.is_valid_int():
		return VIOLET
	return TEXT


# ------------------------------------------------------------------ game/editor
func _rating_label() -> String:
	if state.has("stored_rating"):
		return str(state["stored_rating"])
	return E.rating(state)


func _draw_game(w: float, h: float) -> void:
	if level.is_empty():
		return
	var solved := bool(state.get("solved", false))
	var validator_used := bool(state.get("validator_used", false))
	var etype := str(level.get("etype", ""))
	var etype_info: Dictionary = error_types.get(etype, {})
	var ch_i := int(level.get("chapter", 0))
	var col: Color = CH_COLORS[ch_i % CH_COLORS.size()]
	var cx := w * 0.5

	_small_back("title" if is_daily else "shifts", Rect2(12.0, 12.0, 88.0, 30.0), "< TITLE" if is_daily else "< SHIFTS")
	if is_daily:
		draw_string(font_mono, Vector2(0, 32.0), "DAILY ALERT", HORIZONTAL_ALIGNMENT_CENTER, w, 12, AMBER)
	else:
		draw_string(font_mono, Vector2(0, 32.0), "ARCHIVE %02d / 80" % int(level.get("num", 0)), HORIZONTAL_ALIGNMENT_CENTER, w, 12, TEXT)
	if is_daily:
		draw_string(font_mono, Vector2(w - 104.0, 32.0), _today_md(), HORIZONTAL_ALIGNMENT_RIGHT, 88.0, 10, MUTED)
	else:
		draw_string(font_mono, Vector2(w - 112.0, 32.0), "SHIFT %02d" % (ch_i + 1), HORIZONTAL_ALIGNMENT_RIGHT, 96.0, 9, col)

	draw_string(font_mono, Vector2(16.0, 60.0), str(level.get("file", "config.json")), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TEXT)
	var pill := "UNPATCHED"
	var pill_col := RED_SOFT
	if solved:
		pill = "RESTORED"
		pill_col = TEAL
	var pill_r := Rect2(w - 112.0, 45.0, 96.0, 20.0)
	draw_rect(pill_r, Color(pill_col, 0.12), true)
	draw_rect(pill_r, pill_col, false, 1.0)
	draw_string(font_mono, Vector2(pill_r.position.x, pill_r.position.y + 14.0), pill, HORIZONTAL_ALIGNMENT_CENTER, pill_r.size.x, 9.5, pill_col)

	var bottom_y := h - 204.0
	var shake_x := 0.0
	if shake_t > 0.0:
		shake_x = sin(shake_t * 78.0) * 4.0 * (shake_t / 0.24)
	var panel := Rect2(12.0 + shake_x, 76.0, w - 24.0, bottom_y - 76.0)
	var border_col := LINE_HI
	if wrong_flash_t > 0.0:
		border_col = RED
	_panel(panel, PANEL, border_col, 1.0)
	draw_rect(Rect2(panel.position.x, panel.position.y, panel.size.x, 26.0), PANEL_HI, true)
	draw_circle(Vector2(panel.position.x + 14.0, panel.position.y + 13.0), 3.0, RED)
	draw_circle(Vector2(panel.position.x + 25.0, panel.position.y + 13.0), 3.0, AMBER)
	draw_circle(Vector2(panel.position.x + 36.0, panel.position.y + 13.0), 3.0, TEAL)
	draw_string(font_mono, Vector2(panel.position.x + 50.0, panel.position.y + 17.0), str(level.get("file", "config.json")) + "  -  /srv/conf", HORIZONTAL_ALIGNMENT_LEFT, -1, 9.5, MUTED)
	draw_string(font_mono, Vector2(panel.position.x + panel.size.x - 58.0, panel.position.y + 17.0), "LF  UTF-8", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, DIM)

	var lines: Array = E.active_lines(level, state)
	var code_font: Font = font_mono
	var fs := 13
	var lh := 20.0
	var code_x := panel.position.x + 8.0
	var code_top := panel.position.y + 39.0
	var bad_line := int(level.get("bad_line", -1))
	var bad_tok := int(level.get("bad_tok", -1))
	var sel_line := int(state.get("selected_line", -1))
	var sel_tok := int(state.get("selected_tok", -1))
	if validator_used and not solved and bad_line >= 0:
		var hy := code_top + float(bad_line) * lh - 3.0
		draw_rect(Rect2(panel.position.x + 2.0, hy, panel.size.x - 4.0, lh), Color(RED, 0.11), true)
		draw_rect(Rect2(panel.position.x + 2.0, hy, 3.0, lh), RED, true)
	for li in range(lines.size()):
		var line: Dictionary = lines[li]
		var base_y := code_top + float(li) * lh
		var line_col := DIM
		if li == sel_line:
			line_col = AMBER
		elif li == bad_line and validator_used and not solved:
			line_col = RED_SOFT
		draw_string(code_font, Vector2(code_x, base_y + 13.0), "%02d" % (li + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 9.5, line_col)
		var x := code_x + 28.0 + float(int(line["indent"])) * 12.0
		var toks: Array = line["tokens"]
		for ti in range(toks.size()):
			var tok := str(toks[ti])
			var tcol := _token_color(tok)
			var is_bad_token := li == bad_line and ti == bad_tok
			if solved and is_bad_token:
				tcol = TEAL
				draw_rect(Rect2(x - 2.0, base_y - 2.0, code_font.get_string_size(tok, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 4.0, lh - 1.0), Color(TEAL, 0.16), true)
			if wrong_flash_t > 0.0 and li == wrong_flash_line and ti == wrong_flash_tok:
				tcol = RED_SOFT
				draw_rect(Rect2(x - 2.0, base_y - 2.0, code_font.get_string_size(tok, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 4.0, lh - 1.0), Color(RED, 0.25), true)
			if li == sel_line and ti == sel_tok and not solved:
				var sw: float = code_font.get_string_size(tok, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				draw_rect(Rect2(x - 3.0, base_y - 2.0, sw + 6.0, lh - 1.0), Color(AMBER, 0.18), true)
				draw_rect(Rect2(x - 3.0, base_y - 2.0, sw + 6.0, lh - 1.0), AMBER, false, 1.0)
				tcol = AMBER
			var tw: float = code_font.get_string_size(tok, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(code_font, Vector2(x, base_y + 13.0), tok, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tcol)
			token_rects.append({"line": li, "tok": ti, "rect": Rect2(x - 3.0, base_y - 3.0, tw + 6.0, lh)})
			x += tw + 5.0
	if solved and solved_pulse_t > 0.0:
		var a := solved_pulse_t / 0.6
		draw_rect(Rect2(panel.position.x, panel.position.y, panel.size.x, panel.size.y), Color(TEAL, 0.20 * a), false, 3.0)

	# ---------------- bottom dock
	var by := bottom_y + 8.0
	var diag := Rect2(12.0, by, w - 24.0, 32.0)
	if solved:
		_panel(diag, Color(TEAL, 0.09), TEAL, 1.0)
		draw_string(code_font, Vector2(diag.position.x + 10.0, diag.position.y + 20.0), "PATCH ACCEPTED  -  FILE PARSES CLEAN", HORIZONTAL_ALIGNMENT_LEFT, -1, 10.5, TEAL)
		var rating := _rating_label()
		var rc := TEAL if rating == "ONE-LINE FIX" else AMBER
		draw_string(code_font, Vector2(0, by + 64.0), rating, HORIZONTAL_ALIGNMENT_CENTER, w, 21, rc)
		var line1 := "%s  -  %s" % [str(etype_info.get("name", etype.to_upper())), str(etype_info.get("fix", "Restore the token."))]
		draw_string(font_bold, Vector2(0, by + 84.0), line1, HORIZONTAL_ALIGNMENT_CENTER, w, 10, TEXT)
		var detail := "MISSES %d  |  VALIDATOR %s" % [int(state.get("wrong", 0)), "USED" if validator_used else "UNUSED"]
		draw_string(font_mono, Vector2(0, by + 99.0), detail, HORIZONTAL_ALIGNMENT_CENTER, w, 8.5, MUTED)
		if is_daily:
			_button("title", Rect2(12.0, by + 116.0, w - 24.0, 42.0), "BACK TO TITLE", "primary", 13)
		elif level_index + 1 < levels.size():
			var nw := w - 24.0 - 112.0 - 8.0
			_button("next", Rect2(12.0, by + 116.0, nw, 42.0), "NEXT ARCHIVE", "primary", 13)
			_button("shifts", Rect2(12.0 + nw + 8.0, by + 116.0, 104.0, 42.0), "SHIFTS", "ghost", 12)
		else:
			_button("shifts", Rect2(12.0, by + 116.0, w - 24.0, 42.0), "BACK TO SHIFTS", "primary", 13)
		draw_string(font_body, Vector2(0, by + 174.0), "One line changed. Everything else left alone.", HORIZONTAL_ALIGNMENT_CENTER, w, 9, MUTED)
		return

	# unsolved dock
	if validator_used:
		_panel(diag, Color(RED, 0.10), RED, 1.0)
		draw_string(code_font, Vector2(diag.position.x + 9.0, diag.position.y + 20.0), "! " + str(state.get("validator_text", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, RED_SOFT)
	else:
		_panel(diag, PANEL, LINE, 1.0)
		draw_string(code_font, Vector2(diag.position.x + 9.0, diag.position.y + 20.0), "VALIDATOR IDLE  -  first fault hidden", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, DIM)

	var vlabel := "VALIDATOR USED" if validator_used else "RUN VALIDATOR"
	_button("validator", Rect2(12.0, by + 42.0, 134.0, 36.0), vlabel, "ghost" if validator_used else "secondary", 10.5)
	var misses := int(state.get("wrong", 0))
	draw_string(code_font, Vector2(w - 116.0, by + 65.0), "MISSES  %d" % misses, HORIZONTAL_ALIGNMENT_RIGHT, 100.0, 10, RED_SOFT if misses > 0 else MUTED)

	var dock_sel_line := int(state.get("selected_line", -1))
	var dock_sel_tok := int(state.get("selected_tok", -1))
	var has_sel := dock_sel_line >= 0 and dock_sel_tok >= 0
	draw_string(code_font, Vector2(14.0, by + 96.0), "PATCH CURSOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 9.5, CYAN if has_sel else DIM)
	if has_sel:
		draw_string(code_font, Vector2(0, by + 96.0), "LINE %02d | TOKEN %d" % [dock_sel_line + 1, dock_sel_tok + 1], HORIZONTAL_ALIGNMENT_RIGHT, w - 14.0, 9, AMBER)
	else:
		draw_string(code_font, Vector2(0, by + 96.0), "NO TOKEN SELECTED", HORIZONTAL_ALIGNMENT_RIGHT, w - 14.0, 8.5, DIM)

	var opt_y := by + 102.0
	var gap_o := 6.0
	var ow := (w - 24.0 - 2.0 * gap_o) / 3.0
	if has_sel:
		var opts: Array = level.get("options", [])
		for i in range(min(opts.size(), 3)):
			var orr := Rect2(12.0 + float(i) * (ow + gap_o), opt_y, ow, 46.0)
			_button("opt:" + str(i), orr, str(opts[i]), "option", 10)
		draw_string(font_body, Vector2(0, by + 168.0), "Pick the repair for the selected token.", HORIZONTAL_ALIGNMENT_CENTER, w, 9, MUTED)
	else:
		for i in range(3):
			var gr := Rect2(12.0 + float(i) * (ow + gap_o), opt_y, ow, 46.0)
			draw_rect(gr, Color(PANEL, 0.5), true)
			draw_rect(gr, Color(LINE, 0.7), false, 1.0)
			draw_string(font_mono, Vector2(gr.position.x, gr.position.y + 28.0), "_", HORIZONTAL_ALIGNMENT_CENTER, gr.size.x, 16, DIM)
		draw_string(font_body, Vector2(0, by + 168.0), "Tap the broken token, then choose its repair.", HORIZONTAL_ALIGNMENT_CENTER, w, 9, MUTED)


# ------------------------------------------------------------------ error codex
func _draw_codex(w: float, h: float) -> void:
	_small_back("title", Rect2(12.0, 12.0, 88.0, 30.0), "< TITLE")
	draw_string(font_display, Vector2(16.0, 74.0), "ERROR CODEX", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, TEXT)
	var seen: Dictionary = progress.get("seen", {})
	draw_string(font_mono, Vector2(16.0, 93.0), "%d / 8 FAULTS LOGGED" % seen.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, AMBER)
	draw_string(font_mono, Vector2(0, 93.0), "EVERY ONE IS ONE TOKEN", HORIZONTAL_ALIGNMENT_RIGHT, w - 16.0, 8.5, DIM)
	var keys: Array = error_types.keys()
	var top := 106.0
	var gap := 8.0
	var col_w := (w - 24.0 - gap) * 0.5
	var row_h: float = floorf((h - top - 16.0 - 3.0 * gap) / 4.0)
	for i in range(keys.size()):
		var key := str(keys[i])
		var info: Dictionary = error_types[key]
		var r := Rect2(12.0 + float(i % 2) * (col_w + gap), top + float(int(i / 2)) * (row_h + gap), col_w, row_h)
		_panel(r, PANEL, LINE, 1.0)
		var logged := bool(seen.get(key, false))
		var accent := TEAL if logged else DIM
		draw_rect(Rect2(r.position.x, r.position.y, col_w, 2.0), accent, true)
		draw_string(font_mono, Vector2(r.position.x + 10.0, r.position.y + 20.0), "%02d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, accent)
		draw_string(font_mono, Vector2(r.position.x + r.size.x - 68.0, r.position.y + 20.0), "LOGGED" if logged else "UNSEEN", HORIZONTAL_ALIGNMENT_RIGHT, 58.0, 8.5, accent)
		draw_string(font_mono, Vector2(r.position.x + 10.0, r.position.y + 40.0), str(info["name"]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20.0, 11, TEXT if logged else MUTED)
		draw_line(Vector2(r.position.x + 10.0, r.position.y + 48.0), Vector2(r.position.x + r.size.x - 10.0, r.position.y + 48.0), LINE, 1.0)
		var y0 := r.position.y + 64.0
		var n1 := _wrapped(font_body, str(info["symptom"]), Vector2(r.position.x + 10.0, y0), r.size.x - 20.0, 9, MUTED, 12.0, 2)
		draw_string(font_mono, Vector2(r.position.x + 10.0, y0 + 28.0), "FIX", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, accent if logged else DIM)
		_wrapped(font_body, str(info["fix"]), Vector2(r.position.x + 10.0, y0 + 40.0), r.size.x - 20.0, 9, TEXT if logged else MUTED, 12.0, 2)


# ------------------------------------------------------------------ settings
func _draw_settings(w: float, h: float) -> void:
	_small_back("title", Rect2(12.0, 12.0, 88.0, 30.0), "< TITLE")
	draw_string(font_display, Vector2(16.0, 74.0), "SETTINGS", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, TEXT)
	draw_string(font_mono, Vector2(16.0, 93.0), "ON-CALL TERMINAL  |  LOCAL ONLY", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, DIM)

	# Sound card
	var c1 := Rect2(12.0, 108.0, w - 24.0, 64.0)
	_panel(c1, PANEL, LINE, 1.0)
	draw_string(font_mono, Vector2(c1.position.x + 12.0, c1.position.y + 26.0), "SOUND", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, CYAN)
	draw_string(font_body, Vector2(c1.position.x + 12.0, c1.position.y + 44.0), "Synthesized key clicks, alarms, and restore tones.", HORIZONTAL_ALIGNMENT_LEFT, c1.size.x - 90.0, 9, MUTED)
	_button("sound", Rect2(c1.position.x + c1.size.x - 76.0, c1.position.y + 17.0, 64.0, 30.0), "ON" if _sound_on() else "OFF", "primary" if _sound_on() else "ghost", 11)

	# Progress card
	var solved_n: int = progress.get("solved", {}).size()
	var c2 := Rect2(12.0, 182.0, w - 24.0, 104.0)
	_panel(c2, PANEL, LINE, 1.0)
	draw_string(font_mono, Vector2(c2.position.x + 12.0, c2.position.y + 24.0), "SHIFT PROGRESS", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, DIM)
	draw_string(font_mono, Vector2(c2.position.x + 12.0, c2.position.y + 48.0), "%02d / 80 RESTORED" % solved_n, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TEXT)
	var one_liners := 0
	for k in progress.get("ratings", {}).keys():
		if str(progress["ratings"][k]) == "ONE-LINE FIX":
			one_liners += 1
	draw_string(font_mono, Vector2(c2.position.x + 12.0, c2.position.y + 64.0), "%d ONE-LINE FIXES  |  %d DAILY ALERTS" % [one_liners, progress.get("daily", {}).size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 8.5, MUTED)
	var erase_label := "TAP AGAIN TO ERASE" if reset_armed_t > 0.0 else "ERASE PROGRESS"
	_button("erase", Rect2(c2.position.x + 12.0, c2.position.y + 72.0, 190.0, 26.0), erase_label, "danger" if reset_armed_t > 0.0 else "ghost", 9.5)

	# About card
	var c3 := Rect2(12.0, 298.0, w - 24.0, 164.0)
	_panel(c3, Color(PANEL, 0.85), LINE, 1.0)
	draw_string(font_display, Vector2(c3.position.x + 14.0, c3.position.y + 36.0), "ONE SPACE", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, CYAN)
	draw_string(font_mono, Vector2(c3.position.x + 14.0, c3.position.y + 53.0), "VERSION 1.0  |  COMPILE ERRORS", HORIZONTAL_ALIGNMENT_LEFT, -1, 8.5, DIM)
	_wrapped(font_body, "A midnight syntax-repair puzzle. Every configuration, service, and pager alert in this game is original fiction.", Vector2(c3.position.x + 14.0, c3.position.y + 78.0), c3.size.x - 28.0, 10.5, MUTED, 15.0, 3)
	_wrapped(font_bold, "Offline. No ads. No account. No purchases.", Vector2(c3.position.x + 14.0, c3.position.y + 130.0), c3.size.x - 28.0, 10, TEAL, 15.0, 1)
	# Steps card
	var c4 := Rect2(12.0, 474.0, w - 24.0, 108.0)
	_panel(c4, Color(PANEL, 0.85), LINE, 1.0)
	draw_string(font_mono, Vector2(c4.position.x + 14.0, c4.position.y + 23.0), "HOW A PAGE COMES BACK", HORIZONTAL_ALIGNMENT_LEFT, -1, 9.5, AMBER)
	draw_string(font_mono, Vector2(c4.position.x + 14.0, c4.position.y + 46.0), "01  Tap the one broken token.", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, TEXT)
	draw_string(font_mono, Vector2(c4.position.x + 14.0, c4.position.y + 64.0), "02  Choose its exact repair.", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, TEXT)
	draw_string(font_mono, Vector2(c4.position.x + 14.0, c4.position.y + 82.0), "03  Validator reveals only the line.", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MUTED)
	draw_string(font_body, Vector2(c4.position.x + 14.0, c4.position.y + 99.0), "No timer. No lives. One token at a time.", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, DIM)
	draw_string(font_mono, Vector2(0, h - 30.0), "ONE CHARACTER AT A TIME", HORIZONTAL_ALIGNMENT_CENTER, w, 9, DIM)
	_draw_heartbeat(h - 14.0, w, Color(CYAN, 0.35), 5.0)
