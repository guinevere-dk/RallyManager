extends Control

## 3가지 아트 & UI 스타일(A: retro_chibi, B: arcade_16bit, C: modern_tactical) 비교 전시장
## 상단 버튼 또는 키보드 1/2/3 키로 코트, 12명 도트 캐릭터, 공 궤적, 듀얼 말풍선, HUD를 즉시 전환합니다.

var director: MatchDirector = MatchDirector.new()
var court_renderer: CourtRenderer = CourtRenderer.new()
var current_theme_id: String = "retro_chibi"
var current_preset: Dictionary = ThemePreset.get_preset("retro_chibi")

var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)

# 상단 HUD
var _top_panel: PanelContainer = PanelContainer.new()
var _score_label: Label = Label.new()
var _set_label: Label = Label.new()
var _theme_buttons: Dictionary = {}
var _speed_buttons: Dictionary = {}
var _selected_theme_panel: PanelContainer = PanelContainer.new()
var _selected_theme_label: Label = Label.new()

# 하단 전술 HUD
var _bottom_panel: PanelContainer = PanelContainer.new()
var _ticker_label: Label = Label.new()
var _hint_label: Label = Label.new()
var _btn_serve: Button = Button.new()
var _btn_attack: Button = Button.new()
var _btn_block: Button = Button.new()
var _btn_ds: Button = Button.new()
var _btn_timeout: Button = Button.new()

# 터치라인 수석코치 조언 배너
var _coach_panel: PanelContainer = PanelContainer.new()
var _coach_badge_label: Label = Label.new()
var _coach_msg_label: Label = Label.new()
var _coach_progress: ProgressBar = ProgressBar.new()
var _coach_accept_btn: Button = Button.new()
var _coach_timer: float = 0.0
var _active_advice_action: String = ""

var _last_rally_reason: String = "실시간 랠리 대기 중... [1/2/3] 키로 화풍을 비교해 보세요!"
var _is_paused: bool = false
var _last_speed: float = 1.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	add_child(court_renderer)
	add_child(director)

	_build_ui_layout()
	_connect_engine_signals()

	director.start_demo_match(1.0)
	court_renderer.bind_engine(director.engine)
	_refresh_scoreboard()
	_refresh_tactic_buttons()
	apply_theme("retro_chibi")

	var capture_dir: String = _get_capture_dir_arg()
	if capture_dir != "":
		call_deferred("_run_screenshot_capture", capture_dir)


func _process(delta: float) -> void:
	if _coach_panel.visible and _coach_timer > 0.0:
		_coach_timer -= delta
		_coach_progress.value = maxf(0.0, _coach_timer)
		if _coach_timer <= 0.0:
			_coach_panel.visible = false
			_active_advice_action = ""


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_evt: InputEventKey = event as InputEventKey
	if not key_evt.pressed or key_evt.echo:
		return

	if key_evt.keycode == KEY_1:
		apply_theme("retro_chibi")
	elif key_evt.keycode == KEY_2:
		apply_theme("arcade_16bit")
	elif key_evt.keycode == KEY_3:
		apply_theme("modern_tactical")
	elif key_evt.keycode == KEY_SPACE:
		_toggle_pause()
	elif key_evt.keycode == KEY_Q:
		_cycle_tactic("serve")
	elif key_evt.keycode == KEY_W:
		_cycle_tactic("attack")
	elif key_evt.keycode == KEY_E:
		_cycle_tactic("block")
	elif key_evt.keycode == KEY_TAB and _coach_panel.visible:
		_on_accept_coach_advice()


func apply_theme(theme_id: String) -> void:
	current_theme_id = theme_id
	current_preset = ThemePreset.get_preset(theme_id)

	court_renderer.apply_theme(current_preset)

	var text_col: Color = current_preset["hud_text"] as Color
	var muted_col: Color = current_preset["hud_text_muted"] as Color
	var accent_col: Color = current_preset["hud_accent"] as Color

	_top_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(current_preset))
	_bottom_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(current_preset))

	var badge_style: StyleBoxFlat = ThemePreset.make_panel_style(
		current_preset,
		current_preset["badge_bg"] as Color,
		current_preset["badge_border"] as Color
	)
	_selected_theme_panel.add_theme_stylebox_override("panel", badge_style)
	_selected_theme_label.text = str(current_preset["display_name"])
	_selected_theme_label.add_theme_color_override("font_color", current_preset["badge_text"] as Color)

	_score_label.add_theme_color_override("font_color", text_col)
	_set_label.add_theme_color_override("font_color", accent_col)
	_ticker_label.add_theme_color_override("font_color", text_col)
	_hint_label.add_theme_color_override("font_color", muted_col)

	for tid_var in _theme_buttons.keys():
		var tid: String = str(tid_var)
		var btn: Button = _theme_buttons[tid] as Button
		_style_button(btn, tid == current_theme_id)

	_refresh_speed_buttons()

	for b in [_btn_serve, _btn_attack, _btn_block, _btn_ds, _btn_timeout, _coach_accept_btn]:
		_style_button(b, false)

	var coach_style: StyleBoxFlat = ThemePreset.make_panel_style(
		current_preset,
		current_preset["coach_bg"] as Color,
		current_preset["coach_border"] as Color
	)
	_coach_panel.add_theme_stylebox_override("panel", coach_style)
	_coach_badge_label.add_theme_color_override("font_color", accent_col)
	_coach_msg_label.add_theme_color_override("font_color", text_col)


func _build_ui_layout() -> void:
	# 1. 상단 HUD (y: 0..44)
	_top_panel.position = Vector2(0, 0)
	_top_panel.size = Vector2(640, 44)
	add_child(_top_panel)

	var top_hbox: HBoxContainer = HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 6)
	_top_panel.add_child(top_hbox)

	# 좌측 스코어보드
	var score_box: VBoxContainer = VBoxContainer.new()
	score_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_box.add_theme_constant_override("separation", 0)
	top_hbox.add_child(score_box)

	_set_label.text = "SET 1 (와일드카드 vs 레드 피닉스)"
	_set_label.add_theme_font_override("font", _font_bold)
	_set_label.add_theme_font_size_override("font_size", 8)
	score_box.add_child(_set_label)

	_score_label.text = "블루 [0] 00 : 00 [0] 레드"
	_score_label.add_theme_font_override("font", _font_bold)
	_score_label.add_theme_font_size_override("font_size", 11)
	score_box.add_child(_score_label)

	# 중앙: 테마 버튼 1/2/3 + 배속 버튼
	var mid_vbox: VBoxContainer = VBoxContainer.new()
	mid_vbox.add_theme_constant_override("separation", 2)
	top_hbox.add_child(mid_vbox)

	var theme_row: HBoxContainer = HBoxContainer.new()
	theme_row.add_theme_constant_override("separation", 3)
	mid_vbox.add_child(theme_row)

	var theme_labels: Dictionary = {
		"retro_chibi": "[1] A 레트로",
		"arcade_16bit": "[2] B 아케이드",
		"modern_tactical": "[3] C 택티컬"
	}
	for tid in ThemePreset.THEME_ORDER:
		var btn: Button = Button.new()
		btn.text = str(theme_labels[tid])
		btn.custom_minimum_size = Vector2(66, 17)
		btn.add_theme_font_override("font", _font_bold)
		btn.add_theme_font_size_override("font_size", 8)
		btn.pressed.connect(func() -> void: apply_theme(tid))
		theme_row.add_child(btn)
		_theme_buttons[tid] = btn

	var spd_row: HBoxContainer = HBoxContainer.new()
	spd_row.add_theme_constant_override("separation", 3)
	spd_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_vbox.add_child(spd_row)

	var speed_specs: Array[Dictionary] = [
		{"key": "pause", "label": "⏸ 정지", "spd": 0.0},
		{"key": "1x", "label": "1x", "spd": 1.0},
		{"key": "2x", "label": "2x", "spd": 2.0},
		{"key": "3x", "label": "3x", "spd": 3.0}
	]
	for sp in speed_specs:
		var sbtn: Button = Button.new()
		sbtn.text = str(sp["label"])
		sbtn.custom_minimum_size = Vector2(36, 15)
		sbtn.add_theme_font_override("font", _font_bold)
		sbtn.add_theme_font_size_override("font_size", 8)
		var spd_val: float = float(sp["spd"])
		sbtn.pressed.connect(func() -> void: _set_match_speed(spd_val))
		spd_row.add_child(sbtn)
		_speed_buttons[str(sp["key"])] = sbtn

	# 우측 상단: 현재 선택된 테마 대형 배지
	_selected_theme_panel.custom_minimum_size = Vector2(182, 34)
	_selected_theme_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_hbox.add_child(_selected_theme_panel)

	_selected_theme_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_selected_theme_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_selected_theme_label.add_theme_font_override("font", _font_bold)
	_selected_theme_label.add_theme_font_size_override("font_size", 11)
	_selected_theme_panel.add_child(_selected_theme_label)

	# 2. 터치라인 수석코치 조언 배너 (코트 하단 플로팅 y: 262..292)
	_coach_panel.position = Vector2(88, 260)
	_coach_panel.size = Vector2(464, 31)
	_coach_panel.visible = false
	add_child(_coach_panel)

	var coach_vbox: VBoxContainer = VBoxContainer.new()
	coach_vbox.add_theme_constant_override("separation", 2)
	_coach_panel.add_child(coach_vbox)

	var coach_hbox: HBoxContainer = HBoxContainer.new()
	coach_hbox.add_theme_constant_override("separation", 6)
	coach_vbox.add_child(coach_hbox)

	_coach_badge_label.text = "🔄 교체 타이밍"
	_coach_badge_label.add_theme_font_override("font", _font_bold)
	_coach_badge_label.add_theme_font_size_override("font_size", 9)
	coach_hbox.add_child(_coach_badge_label)

	_coach_msg_label.text = "주전 세터 전위 진입! 더블 스위치를 가동할까요?"
	_coach_msg_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coach_msg_label.add_theme_font_override("font", _font_reg)
	_coach_msg_label.add_theme_font_size_override("font_size", 9)
	coach_hbox.add_child(_coach_msg_label)

	_coach_accept_btn.text = "[Tab] 적용"
	_coach_accept_btn.custom_minimum_size = Vector2(64, 16)
	_coach_accept_btn.add_theme_font_override("font", _font_bold)
	_coach_accept_btn.add_theme_font_size_override("font_size", 8)
	_coach_accept_btn.pressed.connect(_on_accept_coach_advice)
	coach_hbox.add_child(_coach_accept_btn)

	_coach_progress.custom_minimum_size = Vector2(0, 3)
	_coach_progress.max_value = 7.5
	_coach_progress.value = 7.5
	_coach_progress.show_percentage = false
	coach_vbox.add_child(_coach_progress)

	# 3. 하단 전술 HUD (y: 294..360)
	_bottom_panel.position = Vector2(0, 294)
	_bottom_panel.size = Vector2(640, 66)
	add_child(_bottom_panel)

	var bot_vbox: VBoxContainer = VBoxContainer.new()
	bot_vbox.add_theme_constant_override("separation", 4)
	_bottom_panel.add_child(bot_vbox)

	var ticker_row: HBoxContainer = HBoxContainer.new()
	bot_vbox.add_child(ticker_row)

	_ticker_label.text = _last_rally_reason
	_ticker_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ticker_label.add_theme_font_override("font", _font_bold)
	_ticker_label.add_theme_font_size_override("font_size", 10)
	ticker_row.add_child(_ticker_label)

	_hint_label.text = "[1/2/3] 테마 | [Space] 정지 | [Q/W/E] 전술"
	_hint_label.add_theme_font_override("font", _font_reg)
	_hint_label.add_theme_font_size_override("font_size", 8)
	ticker_row.add_child(_hint_label)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)
	bot_vbox.add_child(btn_row)

	for b in [_btn_serve, _btn_attack, _btn_block, _btn_ds, _btn_timeout]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 26)
		b.add_theme_font_override("font", _font_bold)
		b.add_theme_font_size_override("font_size", 9)
		btn_row.add_child(b)

	_btn_serve.pressed.connect(func() -> void: _cycle_tactic("serve"))
	_btn_attack.pressed.connect(func() -> void: _cycle_tactic("attack"))
	_btn_block.pressed.connect(func() -> void: _cycle_tactic("block"))
	_btn_ds.pressed.connect(_on_double_switch_pressed)
	_btn_timeout.pressed.connect(_on_timeout_pressed)


func _connect_engine_signals() -> void:
	director.engine.rally_scored.connect(func(_winner: String, _h: int, _a: int, reason: String) -> void:
		_last_rally_reason = reason
		_ticker_label.text = reason
		_refresh_scoreboard()
		_refresh_tactic_buttons()
	)
	director.engine.set_finished.connect(func(s_num: int, winner: String, _hs: int, _as: int) -> void:
		_ticker_label.text = "제 %d세트 종료! (%s 승리)" % [s_num, "와일드카드" if winner == "home" else "레드 피닉스"]
		_refresh_scoreboard()
	)
	director.engine.match_finished.connect(func(winner: String, _hs: int, _as: int) -> void:
		_ticker_label.text = "경기 종료! %s 최종 승리 — 데모 재시작 중..." % ("와일드카드" if winner == "home" else "레드 피닉스")
		director.start_demo_match(director.playback_speed)
		court_renderer.bind_engine(director.engine)
		_refresh_scoreboard()
	)
	director.coach_advice_triggered.connect(func(badge: String, msg: String, action_id: String) -> void:
		_show_coach_advice(badge, msg, action_id)
	)


func _show_coach_advice(badge: String, msg: String, action_id: String) -> void:
	_coach_badge_label.text = badge
	_coach_msg_label.text = msg
	_active_advice_action = action_id
	_coach_timer = 7.5
	_coach_progress.value = 7.5
	_coach_panel.visible = true


func _on_accept_coach_advice() -> void:
	if _active_advice_action == "double_switch":
		_on_double_switch_pressed()
	elif _active_advice_action == "timeout_or_straight":
		director.engine.tactics["attack"] = "straight"
		_refresh_tactic_buttons()
	_coach_panel.visible = false
	_active_advice_action = ""


func _set_match_speed(spd: float) -> void:
	if spd <= 0.0:
		_is_paused = true
		director.set_speed(0.0)
	else:
		_is_paused = false
		_last_speed = spd
		director.set_speed(spd)
	_refresh_speed_buttons()


func _toggle_pause() -> void:
	if _is_paused:
		_set_match_speed(_last_speed)
	else:
		_set_match_speed(0.0)


func _cycle_tactic(key: String) -> void:
	var options: Dictionary = {
		"serve": ["auto", "target", "power"],
		"attack": ["auto", "cross", "straight"],
		"block": ["auto", "commit", "delay"]
	}
	var list: Array = options.get(key, ["auto"]) as Array
	var cur: String = str(director.engine.tactics.get(key, "auto"))
	var idx: int = list.find(cur)
	director.engine.tactics[key] = list[(idx + 1) % list.size()]
	_refresh_tactic_buttons()


func _on_double_switch_pressed() -> void:
	var res: Dictionary = director.engine.home_rot.toggle_double_switch(director.engine.players_db)
	_ticker_label.text = str(res.get("message", ""))
	_refresh_tactic_buttons()


func _on_timeout_pressed() -> void:
	if director.engine.call_timeout("home", "mental_care"):
		_ticker_label.text = "작전타임! 팀 전체 흔들림 초기화 및 체력 +10% 회복"
	else:
		_ticker_label.text = "이번 세트 작전타임을 모두 사용했습니다."
	_refresh_tactic_buttons()


func _refresh_scoreboard() -> void:
	var e: MatchEngine = director.engine
	var srv_h: String = "● " if e.serving_team == "home" else ""
	var srv_a: String = " ●" if e.serving_team == "away" else ""
	_set_label.text = "SET %d  |  와일드카드 VC vs 레드 피닉스" % e.set_num
	_score_label.text = "%s블루 [%d] %02d : %02d [%d] 레드%s" % [
		srv_h, e.home_sets, e.home_score, e.away_score, e.away_sets, srv_a
	]


func _refresh_tactic_buttons() -> void:
	var t: Dictionary = director.engine.tactics
	var labels: Dictionary = {
		"auto": "자동", "power": "강서브", "target": "목적타",
		"cross": "크로스", "straight": "스트레이트",
		"commit": "선점", "delay": "지연"
	}
	_btn_serve.text = "[Q] 서브: %s" % str(labels.get(str(t.get("serve", "auto")), "자동"))
	_btn_attack.text = "[W] 공격: %s" % str(labels.get(str(t.get("attack", "auto")), "자동"))
	_btn_block.text = "[E] 블록: %s" % str(labels.get(str(t.get("block", "auto")), "자동"))

	var rot: RotationManager = director.engine.home_rot
	var ds_tag: String = "복귀" if rot.is_double_switched else "더블스위치"
	_btn_ds.text = "%s (%d/6)" % [ds_tag, rot.subs_used_this_set]
	_btn_timeout.text = "작전타임 (%d)" % director.engine.home_timeouts


func _refresh_speed_buttons() -> void:
	var active_key: String = "pause" if _is_paused else ("%dx" % int(_last_speed))
	for k_var in _speed_buttons.keys():
		var k: String = str(k_var)
		_style_button(_speed_buttons[k] as Button, k == active_key)


func _style_button(btn: Button, is_active: bool) -> void:
	btn.add_theme_stylebox_override("normal", ThemePreset.make_button_style(current_preset, is_active, false))
	btn.add_theme_stylebox_override("hover", ThemePreset.make_button_style(current_preset, is_active, true))
	btn.add_theme_stylebox_override("pressed", ThemePreset.make_button_style(current_preset, true, false))
	var col: Color = (current_preset["btn_active_text"] as Color) if is_active else (current_preset["hud_text"] as Color)
	btn.add_theme_color_override("font_color", col)
	btn.add_theme_color_override("font_hover_color", col)
	btn.add_theme_color_override("font_pressed_color", col)


func _get_capture_dir_arg() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			return arg.trim_prefix("--capture-dir=")
	return ""


## --capture-dir=... 실행 시 동일한 하이라이트 프레임에서 A/B/C 3가지 테마 PNG 자동 저장
func _run_screenshot_capture(capture_dir: String) -> void:
	seed(20261128)
	director.set_speed(0.0)
	for _i in range(24):
		director.engine.simulate_single_rally()

	_refresh_scoreboard()
	_refresh_tactic_buttons()
	_ticker_label.text = "강태풍 스파이크 공략! (듀얼 채널 말풍선 & 터치라인 조언 동시 표시)"
	_show_coach_advice("🔄 교체 타이밍", "주전 세터가 전위에 진입했습니다. 더블 스위치를 가동할까요?", "double_switch")
	court_renderer.setup_showcase_freeze_frame()

	var filenames: Dictionary = {
		"retro_chibi": "style_a_retro_chibi.png",
		"arcade_16bit": "style_b_arcade_16bit.png",
		"modern_tactical": "style_c_modern_tactical.png"
	}

	for tid in ThemePreset.THEME_ORDER:
		apply_theme(tid)
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		var out_path: String = capture_dir.path_join(str(filenames[tid]))
		var err: Error = img.save_png(out_path)
		print("[StyleShowcase] Captured %s -> %s (err=%d)" % [tid, out_path, int(err)])

	get_tree().quit(0)
