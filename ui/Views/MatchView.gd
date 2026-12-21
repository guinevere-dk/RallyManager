extends Control

## 3-A단계 실전 매치 화면 (C안 모던 FM 택티컬 다크 슬레이트 UI + B안 우드 코트 + 1.5등신 SD 캐릭터)
## core/ 순수 로직은 수정하지 않고 MatchDirector·MatchEngine 시그널 및 메서드로만 상호작용합니다.

var director: MatchDirector = MatchDirector.new()
var court_renderer: CourtRenderer = CourtRenderer.new()
var input_handler: InputHandler = InputHandler.new()

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)
var _font_stat: Font = ThemePreset.create_stat_font(false)
var _font_broadcast: Font = ThemePreset.create_broadcast_font()
var _font_pixel: Font = ThemePreset.create_pixel_font(true)

# 상단 좌측 TV 중계 스코어버그 & 우측 제어 바
var _top_panel: PanelContainer = PanelContainer.new()
var _ctrl_panel: PanelContainer = PanelContainer.new()
var _home_name_lbl: Label = Label.new()
var _away_name_lbl: Label = Label.new()
var _home_sets_lbl: Label = Label.new()
var _away_sets_lbl: Label = Label.new()
var _home_meta_lbl: Label = Label.new()
var _away_meta_lbl: Label = Label.new()
var _home_score_lbl: Label = Label.new()
var _away_score_lbl: Label = Label.new()
var _home_serve_dot: Label = Label.new()
var _away_serve_dot: Label = Label.new()
var _set_label: Label = Label.new()
var _score_label: Label = Label.new()
var _serve_label: Label = Label.new()
var _buff_badge_lbl: Label = Label.new()
var _speed_buttons: Dictionary = {}
var _auto_pause_btn: Button = Button.new()
var _mute_btn: Button = Button.new()

# 세트 사이 인터미션 조정 패널
var _intermission_panel: PanelContainer = PanelContainer.new()
var _interm_title_lbl: Label = Label.new()
var _interm_stats_lbl: Label = Label.new()
var _interm_mvp_lbl: Label = Label.new()
var _interm_tip_lbl: Label = Label.new()
var _interm_serve_btn: Button = Button.new()
var _interm_atk_btn: Button = Button.new()
var _interm_blk_btn: Button = Button.new()
var _interm_next_btn: Button = Button.new()
var _return_to_intermission: bool = false

# 하단 유지형 전술 HUD
var _bottom_panel: PanelContainer = PanelContainer.new()
var _ticker_label: Label = Label.new()
var _hint_label: Label = Label.new()
var _btn_serve: Button = Button.new()
var _btn_attack: Button = Button.new()
var _btn_block: Button = Button.new()
var _btn_timeout: Button = Button.new()
var _btn_ds: Button = Button.new()
var _btn_sub: Button = Button.new()

# FM 비차단형 터치라인 수석코치 조언 배너
var _coach_panel: PanelContainer = PanelContainer.new()
var _coach_tween: Tween = null
var _coach_shown: bool = false
var _coach_portrait: SdPortrait = null
var _coach_badge_label: Label = Label.new()
var _coach_msg_label: Label = Label.new()
var _coach_progress: ProgressBar = ProgressBar.new()
var _coach_accept_btn: Button = Button.new()
var _coach_alt_btn: Button = Button.new()
var _coach_dismiss_btn: Button = Button.new()
var _coach_timer: float = 0.0
var _coach_max_timer: float = 7.5
var _active_advice_action: String = ""
var _active_advice_meta: Dictionary = {}
var _last_weak_advice_set: int = -1

# 작전타임 4대 긴급 지시 팝업 & 통합 연출 시퀀스 (홈 · 원정 공통)
var _timeout_popup: PanelContainer = PanelContainer.new()
var _timeout_hdr_panel: PanelContainer = PanelContainer.new()
var _timeout_title_lbl: Label = Label.new()
var _timeout_cancel_btn: Button = Button.new()
var _timeout_buttons: Array[Button] = []
var _to_seq_banner: PanelContainer = PanelContainer.new()
var _to_seq_banner_lbl: Label = Label.new()
var _to_seq_banner_sub: Label = Label.new()
var _to_seq_skip_btn: Button = Button.new()
var _to_seq_banner_tween: Tween = null
var _to_seq_active: bool = false
var _to_seq_stage: String = ""  # "" | "gather" | "modal" | "reset"
var _to_seq_timer: float = 0.0
var _to_seq_team: String = "home"
var _to_seq_saved_speed: float = 1.0
var _to_seq_away_msg: String = ""
var _pending_away_timeout: Dictionary = {}

# 1:1 벤치 선수 교체 서랍
var _sub_drawer: PanelContainer = PanelContainer.new()
var _sub_header_label: Label = Label.new()
var _sub_warning_label: Label = Label.new()
var _sub_starters_vbox: VBoxContainer = VBoxContainer.new()
var _sub_bench_vbox: VBoxContainer = VBoxContainer.new()
var _selected_sub_slot: int = 0
var _sub_locked_until_rally: bool = false  # 교체 연속 요청 금지(15.2): 다음 랠리 완료까지 잠금

# 선수 클릭 인스펙터 패널
var _inspector_panel: PanelContainer = PanelContainer.new()
var _insp_title_label: Label = Label.new()
var _insp_meta_label: Label = Label.new()
var _insp_traits_label: Label = Label.new()
var _insp_stats_grid: GridContainer = GridContainer.new()
var _inspected_pid: String = ""
var _detail_modal: PlayerDetailModal = PlayerDetailModal.new()

var _is_paused: bool = false
var _last_speed: float = 1.0
var _auto_pause_on_advice: bool = false
var _paused_by_advice: bool = false
var _was_paused_before_modal: bool = false

var _is_career_mode: bool = false
var _is_playoff_match: bool = false
var _playoff_round_key: String = ""
var _playoff_round_label: String = ""
var _home_club_name: String = "서울 썬더킥스"
var _away_club_name: String = "수원 스카이라인즈"
var _schedule_match: Dictionary = {}
var _opp_id: String = ""
var _skip_match_btn: Button = Button.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://ui/theme/rally_pixel_theme.tres"):
		var t_res: Resource = ResourceLoader.load("res://ui/theme/rally_pixel_theme.tres")
		if t_res is Theme:
			theme = t_res as Theme

	add_child(court_renderer)
	add_child(director)
	add_child(input_handler)
	director.rally_interval_sec = 0.48
	director.wait_check = func() -> bool:
		return court_renderer.is_choreography_busy()

	_build_ui_layout()
	_update_court_center()
	resized.connect(_update_court_center)
	_connect_signals()

	var gs: Object = get_node_or_null("/root/GameState")
	var init_speed: float = 1.0
	if gs != null:
		var us: Dictionary = gs.get("user_settings") as Dictionary
		init_speed = clampf(float(us.get("match_speed", 1.0)), 0.5, 4.0)

	var capture_dir: String = _get_capture_arg()
	if capture_dir == "" and gs != null and not (gs.get("current_state") as Dictionary).is_empty():
		_start_career_match(gs)
	else:
		director.start_demo_match(init_speed)

	court_renderer.apply_theme(preset)
	court_renderer.bind_engine(director.engine)
	_last_speed = init_speed
	director.set_speed(init_speed)
	court_renderer.set_playback_speed(init_speed)

	_refresh_scoreboard()
	_refresh_tactic_buttons()
	_refresh_speed_buttons()
	_refresh_mute_button()
	var snd_m: Object = get_node_or_null("/root/SoundManager")
	if snd_m != null and snd_m.has_method("play_bgm"):
		snd_m.call("play_bgm", "match")

	if capture_dir != "":
		call_deferred("_run_matchview_capture", capture_dir)
	else:
		var matchup_sub: String = "%s  vs  %s" % [_home_club_name, _away_club_name]
		court_renderer.start_opening_ready_beat(1.2, director.engine.set_num, matchup_sub, true)
		director._elapsed_timer = maxf(0.0, director.rally_interval_sec - 0.10)
		_ticker_label.text = "제 %d세트 개시 휘슬! 양 팀 첫 서브 준비..." % director.engine.set_num


func _update_court_center() -> void:
	var vp: Vector2 = size if (size.x > 0.0 and size.y > 0.0) else Vector2(640.0, 360.0)
	court_renderer.position = Vector2(floorf((vp.x - 640.0) * 0.5), floorf((vp.y - 360.0) * 0.5))


func _is_mobile_ui() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")


func _is_any_modal_open() -> bool:
	return _to_seq_active or _timeout_popup.visible or _sub_drawer.visible or _intermission_panel.visible or _detail_modal.visible


func _process(delta: float) -> void:
	if _to_seq_active:
		if _to_seq_stage == "gather":
			_to_seq_timer -= delta
			if _to_seq_timer <= 0.0:
				_open_timeout_instruction_modal()
		elif _to_seq_stage == "reset":
			_to_seq_timer -= delta
			if _to_seq_timer <= 0.0 and not court_renderer.is_choreography_busy():
				_finish_timeout_sequence()
		return
	if _coach_timer > 0.0:
		if not _is_active_advice_still_valid():
			_dismiss_coach_advice()
			return
		if _is_any_modal_open():
			if _coach_shown:
				_set_coach_panel_shown(false)
			return
		if not _coach_shown:
			_set_coach_panel_shown(true)
		if not _is_paused:
			var spd_mul: float = maxf(1.0, director.playback_speed)
			_coach_timer -= delta * spd_mul
			_coach_progress.value = maxf(0.0, _coach_timer)
			if _coach_timer <= 0.0:
				_dismiss_coach_advice()
	elif _coach_shown:
		_set_coach_panel_shown(false)


func _build_ui_layout() -> void:
	# 1. 좌상단 방송국 중계 스타일 스코어버그 (고정 컴팩트 2단 스코어박스)
	_top_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_top_panel.offset_left = 8.0
	_top_panel.offset_top = 4.0
	_top_panel.offset_right = 240.0
	_top_panel.offset_bottom = 44.0
	var bug_sb: StyleBoxFlat = ThemePreset.make_dark_hud_style(Color("#0A1326F5"), Color("#2B4268"), 5)
	bug_sb.border_width_bottom = 2
	bug_sb.border_color = Color("#06B6D4")
	bug_sb.content_margin_left = 6.0
	bug_sb.content_margin_right = 6.0
	bug_sb.content_margin_top = 3.0
	bug_sb.content_margin_bottom = 3.0
	_top_panel.add_theme_stylebox_override("panel", bug_sb)
	add_child(_top_panel)

	var bug_root: HBoxContainer = HBoxContainer.new()
	bug_root.add_theme_constant_override("separation", 5)
	_top_panel.add_child(bug_root)

	var set_col: VBoxContainer = VBoxContainer.new()
	set_col.custom_minimum_size = Vector2(34, 0)
	set_col.alignment = BoxContainer.ALIGNMENT_CENTER
	set_col.add_theme_constant_override("separation", 1)
	bug_root.add_child(set_col)

	_set_label.text = "SET 1"
	_set_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_label.add_theme_font_override("font", _font_bold)
	_set_label.add_theme_font_size_override("font_size", 8)
	_set_label.add_theme_color_override("font_color", Color("#38BDF8"))
	set_col.add_child(_set_label)

	var live_tag: Label = Label.new()
	live_tag.text = "● LIVE"
	live_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	live_tag.add_theme_font_override("font", _font_bold)
	live_tag.add_theme_font_size_override("font_size", 6)
	live_tag.add_theme_color_override("font_color", Color("#F87171"))
	set_col.add_child(live_tag)

	var v_div: ColorRect = ColorRect.new()
	v_div.custom_minimum_size = Vector2(1, 28)
	v_div.color = Color("#1E3354")
	v_div.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bug_root.add_child(v_div)

	var teams_vbox: VBoxContainer = VBoxContainer.new()
	teams_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	teams_vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	teams_vbox.add_theme_constant_override("separation", 2)
	bug_root.add_child(teams_vbox)

	var score_pill_sb: StyleBoxFlat = StyleBoxFlat.new()
	score_pill_sb.bg_color = Color("#172A4A")
	score_pill_sb.border_color = Color("#2D4A73")
	score_pill_sb.set_border_width_all(1)
	score_pill_sb.set_corner_radius_all(3)
	score_pill_sb.content_margin_left = 4.0
	score_pill_sb.content_margin_right = 4.0
	score_pill_sb.content_margin_top = 0.0
	score_pill_sb.content_margin_bottom = 0.0

	# 홈 팀 행
	var h_row: HBoxContainer = HBoxContainer.new()
	h_row.add_theme_constant_override("separation", 4)
	teams_vbox.add_child(h_row)

	var h_strip: ColorRect = ColorRect.new()
	h_strip.custom_minimum_size = Vector2(3, 13)
	h_strip.color = preset["home_highlight"] as Color
	h_strip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h_row.add_child(h_strip)

	_home_name_lbl.text = _home_club_name
	_home_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_name_lbl.clip_text = true
	_home_name_lbl.add_theme_font_override("font", _font_bold)
	_home_name_lbl.add_theme_font_size_override("font_size", 9)
	_home_name_lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
	h_row.add_child(_home_name_lbl)

	_home_sets_lbl.text = "○○○"
	_home_sets_lbl.add_theme_font_override("font", _font_bold)
	_home_sets_lbl.add_theme_font_size_override("font_size", 7)
	_home_sets_lbl.add_theme_color_override("font_color", Color("#38BDF8"))
	h_row.add_child(_home_sets_lbl)

	_home_meta_lbl.text = "TO●● S6"
	_home_meta_lbl.add_theme_font_override("font", _font_reg)
	_home_meta_lbl.add_theme_font_size_override("font_size", 6)
	_home_meta_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	h_row.add_child(_home_meta_lbl)

	_home_serve_dot.text = "●"
	_home_serve_dot.custom_minimum_size = Vector2(8, 0)
	_home_serve_dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_home_serve_dot.add_theme_font_override("font", _font_bold)
	_home_serve_dot.add_theme_font_size_override("font_size", 7)
	_home_serve_dot.add_theme_color_override("font_color", Color("#FACC15"))
	h_row.add_child(_home_serve_dot)

	_home_score_lbl.text = "00"
	_home_score_lbl.custom_minimum_size = Vector2(22, 0)
	_home_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_home_score_lbl.add_theme_font_override("font", _font_broadcast)
	_home_score_lbl.add_theme_font_size_override("font_size", 11)
	_home_score_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	_home_score_lbl.add_theme_stylebox_override("normal", score_pill_sb)
	h_row.add_child(_home_score_lbl)

	# 원정 팀 행
	var a_row: HBoxContainer = HBoxContainer.new()
	a_row.add_theme_constant_override("separation", 4)
	teams_vbox.add_child(a_row)

	var a_strip: ColorRect = ColorRect.new()
	a_strip.custom_minimum_size = Vector2(3, 13)
	a_strip.color = preset["away_highlight"] as Color
	a_strip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	a_row.add_child(a_strip)

	_away_name_lbl.text = _away_club_name
	_away_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_away_name_lbl.clip_text = true
	_away_name_lbl.add_theme_font_override("font", _font_bold)
	_away_name_lbl.add_theme_font_size_override("font_size", 9)
	_away_name_lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
	a_row.add_child(_away_name_lbl)

	_away_sets_lbl.text = "○○○"
	_away_sets_lbl.add_theme_font_override("font", _font_bold)
	_away_sets_lbl.add_theme_font_size_override("font_size", 7)
	_away_sets_lbl.add_theme_color_override("font_color", Color("#FB7185"))
	a_row.add_child(_away_sets_lbl)

	_away_meta_lbl.text = "TO●● S6"
	_away_meta_lbl.add_theme_font_override("font", _font_reg)
	_away_meta_lbl.add_theme_font_size_override("font_size", 6)
	_away_meta_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	a_row.add_child(_away_meta_lbl)

	_away_serve_dot.text = " "
	_away_serve_dot.custom_minimum_size = Vector2(8, 0)
	_away_serve_dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_away_serve_dot.add_theme_font_override("font", _font_bold)
	_away_serve_dot.add_theme_font_size_override("font_size", 7)
	_away_serve_dot.add_theme_color_override("font_color", Color("#FACC15"))
	a_row.add_child(_away_serve_dot)

	_away_score_lbl.text = "00"
	_away_score_lbl.custom_minimum_size = Vector2(22, 0)
	_away_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_away_score_lbl.add_theme_font_override("font", _font_broadcast)
	_away_score_lbl.add_theme_font_size_override("font_size", 11)
	_away_score_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	_away_score_lbl.add_theme_stylebox_override("normal", score_pill_sb)
	a_row.add_child(_away_score_lbl)

	# 작전타임 버프 배지 (스코어버그 하단 플로팅)
	_buff_badge_lbl.visible = false
	_buff_badge_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_buff_badge_lbl.offset_left = 8.0
	_buff_badge_lbl.offset_top = 48.0
	_buff_badge_lbl.add_theme_font_override("font", _font_bold)
	_buff_badge_lbl.add_theme_font_size_override("font_size", 8)
	_buff_badge_lbl.add_theme_color_override("font_color", Color("#FFFBEB"))
	_buff_badge_lbl.add_theme_stylebox_override("normal", ThemePreset.make_tag_style(Color("#9A3412"), Color("#FB923C"), 3))
	add_child(_buff_badge_lbl)

	# 1-B. 우상단 플로팅 배속·스킵·음소거 제어 바 (우측 12px = 1280x720 기준 24px 안전 여백)
	_ctrl_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_ctrl_panel.offset_left = -286.0
	_ctrl_panel.offset_top = 4.0
	_ctrl_panel.offset_right = -12.0
	_ctrl_panel.offset_bottom = 35.0
	var ctrl_sb: StyleBoxFlat = ThemePreset.make_dark_hud_style(Color("#0A1326EC"), Color("#263D63"), 5)
	ctrl_sb.content_margin_left = 4.0
	ctrl_sb.content_margin_right = 4.0
	ctrl_sb.content_margin_top = 3.0
	ctrl_sb.content_margin_bottom = 3.0
	_ctrl_panel.add_theme_stylebox_override("panel", ctrl_sb)
	add_child(_ctrl_panel)

	var ctrl_hbox: HBoxContainer = HBoxContainer.new()
	ctrl_hbox.add_theme_constant_override("separation", 3)
	ctrl_hbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ctrl_panel.add_child(ctrl_hbox)

	var speed_specs: Array[Dictionary] = [
		{"key": "pause", "label": "||", "spd": 0.0, "w": 26.0},
		{"key": "1x", "label": "1x", "spd": 1.0, "w": 26.0},
		{"key": "2x", "label": "2x", "spd": 2.0, "w": 26.0},
		{"key": "3x", "label": "3x", "spd": 3.0, "w": 26.0}
	]
	for sp in speed_specs:
		var sbtn: Button = Button.new()
		sbtn.text = str(sp["label"])
		InputHandler.ensure_touch_target(sbtn, float(sp["w"]), 24.0)
		sbtn.add_theme_font_override("font", _font_bold)
		sbtn.add_theme_font_size_override("font_size", 8)
		var spd_val: float = float(sp["spd"])
		sbtn.pressed.connect(func() -> void:
			_play_sfx("play_click")
			_set_match_speed(spd_val)
		)
		ctrl_hbox.add_child(sbtn)
		_speed_buttons[str(sp["key"])] = sbtn

	_auto_pause_btn.text = "자동정지:OFF"
	InputHandler.ensure_touch_target(_auto_pause_btn, 62.0, 24.0)
	_auto_pause_btn.add_theme_font_override("font", _font_bold)
	_auto_pause_btn.add_theme_font_size_override("font_size", 8)
	_auto_pause_btn.pressed.connect(_toggle_auto_pause)
	ThemePreset.apply_header_button_theme(_auto_pause_btn, preset, false)
	ctrl_hbox.add_child(_auto_pause_btn)

	_skip_match_btn.text = "스킵"
	InputHandler.ensure_touch_target(_skip_match_btn, 36.0, 24.0)
	_skip_match_btn.add_theme_font_override("font", _font_bold)
	_skip_match_btn.add_theme_font_size_override("font_size", 8)
	_skip_match_btn.pressed.connect(_on_skip_match_pressed)
	ThemePreset.apply_header_button_theme(_skip_match_btn, preset, false)
	ctrl_hbox.add_child(_skip_match_btn)

	_mute_btn.text = "소리"
	_mute_btn.tooltip_text = "효과음 음소거 토글"
	InputHandler.ensure_touch_target(_mute_btn, 36.0, 24.0)
	_mute_btn.add_theme_font_override("font", _font_bold)
	_mute_btn.add_theme_font_size_override("font_size", 8)
	_mute_btn.pressed.connect(_on_mute_toggled)
	ThemePreset.apply_header_button_theme(_mute_btn, preset, false)
	ctrl_hbox.add_child(_mute_btn)

	# 2. 대화형 수석코치 조언 배너 (2-C: 하단 컨트롤 바 바로 위 감독 영역 슬라이드 업 오버레이 — 엄지 접근성 복원)
	_coach_panel.name = "BottomCoachAdviceOverlay"
	_coach_panel.anchor_left = 0.5
	_coach_panel.anchor_right = 0.5
	_coach_panel.anchor_top = 1.0
	_coach_panel.anchor_bottom = 1.0
	_coach_panel.offset_left = -222.0
	_coach_panel.offset_right = 222.0
	_coach_panel.offset_top = -54.0
	_coach_panel.offset_bottom = -10.0
	_coach_panel.visible = false
	_coach_panel.z_index = 22
	_coach_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_coach_panel.theme_type_variation = &"HudPanel"
	var coach_sb: StyleBoxFlat = ThemePreset.make_dark_hud_style(Color("#0D182BF2"), Color("#22B8CF"), 3)
	coach_sb.border_width_left = 3
	coach_sb.content_margin_left = 7.0
	coach_sb.content_margin_right = 7.0
	coach_sb.content_margin_top = 3.0
	coach_sb.content_margin_bottom = 3.0
	_coach_panel.add_theme_stylebox_override("panel", coach_sb)
	add_child(_coach_panel)

	var coach_row: HBoxContainer = HBoxContainer.new()
	coach_row.add_theme_constant_override("separation", 8)
	_coach_panel.add_child(coach_row)

	_coach_portrait = SdPortrait.new(34.0)
	_coach_portrait.show_bg = false
	_coach_portrait.configure_coach({"id": "assistant_coach", "name": "수석코치"}, "head")
	_coach_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coach_row.add_child(_coach_portrait)

	var coach_vbox: VBoxContainer = VBoxContainer.new()
	coach_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coach_vbox.add_theme_constant_override("separation", 4)
	coach_row.add_child(coach_vbox)

	var coach_top: HBoxContainer = HBoxContainer.new()
	coach_top.add_theme_constant_override("separation", 6)
	coach_vbox.add_child(coach_top)

	_coach_badge_label.add_theme_font_override("font", _font_bold)
	_coach_badge_label.add_theme_font_size_override("font_size", 8)
	_coach_badge_label.add_theme_color_override("font_color", Color("#38BDF8"))
	coach_top.add_child(_coach_badge_label)

	_coach_msg_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coach_msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coach_msg_label.add_theme_font_override("font", _font_bold)
	_coach_msg_label.add_theme_font_size_override("font_size", 9)
	_coach_msg_label.add_theme_color_override("font_color", Color("#F8FAFC"))
	coach_top.add_child(_coach_msg_label)

	var coach_bot: HBoxContainer = HBoxContainer.new()
	coach_bot.add_theme_constant_override("separation", 6)
	coach_vbox.add_child(coach_bot)

	_coach_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coach_progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_coach_progress.custom_minimum_size = Vector2(0, 4)
	_coach_progress.max_value = 7.5
	_coach_progress.value = 7.5
	_coach_progress.show_percentage = false
	var cp_bg: StyleBoxFlat = StyleBoxFlat.new()
	cp_bg.bg_color = Color("#1E293B")
	cp_bg.set_corner_radius_all(2)
	var cp_fill: StyleBoxFlat = StyleBoxFlat.new()
	cp_fill.bg_color = Color("#38BDF8")
	cp_fill.set_corner_radius_all(2)
	_coach_progress.add_theme_stylebox_override("background", cp_bg)
	_coach_progress.add_theme_stylebox_override("fill", cp_fill)
	coach_bot.add_child(_coach_progress)

	_coach_accept_btn.text = "실행" if _is_mobile_ui() else "실행 [Tab]"
	_coach_accept_btn.theme_type_variation = &"PrimaryCTA"
	InputHandler.ensure_touch_target(_coach_accept_btn, 64.0, 22.0)
	_coach_accept_btn.add_theme_font_override("font", _font_bold)
	_coach_accept_btn.add_theme_font_size_override("font_size", 8)
	_coach_accept_btn.pressed.connect(_on_accept_coach_advice)
	coach_bot.add_child(_coach_accept_btn)

	_coach_alt_btn.text = "공격 전환"
	_coach_alt_btn.theme_type_variation = &"TabActive"
	_coach_alt_btn.visible = false
	InputHandler.ensure_touch_target(_coach_alt_btn, 72.0, 22.0)
	_coach_alt_btn.add_theme_font_override("font", _font_bold)
	_coach_alt_btn.add_theme_font_size_override("font_size", 8)
	_coach_alt_btn.pressed.connect(_on_alt_coach_advice)
	coach_bot.add_child(_coach_alt_btn)

	_coach_dismiss_btn.text = "보류"
	_coach_dismiss_btn.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(_coach_dismiss_btn, 42.0, 22.0)
	_coach_dismiss_btn.add_theme_font_override("font", _font_bold)
	_coach_dismiss_btn.add_theme_font_size_override("font_size", 8)
	_coach_dismiss_btn.pressed.connect(func() -> void:
		_play_sfx("play_click")
		var resume_after: bool = _paused_by_advice
		_dismiss_coach_advice()
		if resume_after and _is_paused and not _is_any_modal_open():
			_set_match_speed(_last_speed if _last_speed > 0.0 else 1.0)
	)
	coach_bot.add_child(_coach_dismiss_btn)

	# 3. 하단 전술 커맨드 덱 (우측 12px = 1280x720 기준 24px 안전 여백)
	_bottom_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_panel.offset_top = -62.0
	_bottom_panel.offset_bottom = 0.0
	var bot_sb: StyleBoxFlat = StyleBoxFlat.new()
	bot_sb.bg_color = Color("#0B1426F5")
	bot_sb.border_color = Color("#06B6D4")
	bot_sb.border_width_top = 2
	bot_sb.content_margin_left = 8.0
	bot_sb.content_margin_right = 12.0
	bot_sb.content_margin_top = 4.0
	bot_sb.content_margin_bottom = 5.0
	_bottom_panel.add_theme_stylebox_override("panel", bot_sb)
	add_child(_bottom_panel)

	var bot_vbox: VBoxContainer = VBoxContainer.new()
	bot_vbox.add_theme_constant_override("separation", 5)
	_bottom_panel.add_child(bot_vbox)

	var ticker_hbox: HBoxContainer = HBoxContainer.new()
	ticker_hbox.add_theme_constant_override("separation", 6)
	bot_vbox.add_child(ticker_hbox)

	var play_tag: Label = Label.new()
	play_tag.text = "PLAY"
	play_tag.add_theme_font_override("font", _font_bold)
	play_tag.add_theme_font_size_override("font_size", 7)
	play_tag.add_theme_color_override("font_color", Color("#E0F2FE"))
	play_tag.add_theme_stylebox_override("normal", ThemePreset.make_tag_style(Color("#0369A1"), Color("#38BDF8"), 3))
	ticker_hbox.add_child(play_tag)

	_ticker_label.text = "LIVE 중계! 선수 터치 시 오늘 기록 및 실효 스탯 확인 가능"
	_ticker_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ticker_label.clip_text = true
	_ticker_label.add_theme_font_override("font", _font_bold)
	_ticker_label.add_theme_font_size_override("font_size", 9)
	_ticker_label.add_theme_color_override("font_color", Color("#F8FAFC"))
	ticker_hbox.add_child(_ticker_label)

	_hint_label.visible = not _is_mobile_ui()
	_hint_label.text = "[Space] 정지  [1/2/3] 배속  [Q/W/E] 전술"
	_hint_label.add_theme_font_override("font", _font_reg)
	_hint_label.add_theme_font_size_override("font_size", 7)
	_hint_label.add_theme_color_override("font_color", Color("#94A3B8"))
	ticker_hbox.add_child(_hint_label)

	# 3-1: 하단 6버튼 이원화 (좌측 소형 전술 토글 3종 | VSeparator | 우측 굵은 개입 버튼 3종)
	var btn_hbox: HBoxContainer = HBoxContainer.new()
	btn_hbox.add_theme_constant_override("separation", 6)
	bot_vbox.add_child(btn_hbox)

	var tactic_group: HBoxContainer = HBoxContainer.new()
	tactic_group.name = "TacticToggleGroup"
	tactic_group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tactic_group.size_flags_stretch_ratio = 0.9
	tactic_group.add_theme_constant_override("separation", 4)
	btn_hbox.add_child(tactic_group)

	for b in [_btn_serve, _btn_attack, _btn_block]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.theme_type_variation = &"Button"
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		InputHandler.ensure_touch_target(b, 48.0, 22.0)
		b.add_theme_font_override("font", _font_bold)
		b.add_theme_font_size_override("font_size", 8)
		var led: Panel = Panel.new()
		led.name = "StatusLed"
		led.custom_minimum_size = Vector2(5.0, 5.0)
		led.size = Vector2(5.0, 5.0)
		led.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		led.offset_left = 4.0
		led.offset_right = 9.0
		led.offset_top = -2.5
		led.offset_bottom = 2.5
		led.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(led)
		tactic_group.add_child(b)

	var group_div: VSeparator = VSeparator.new()
	group_div.name = "GroupDivider"
	group_div.custom_minimum_size = Vector2(2.0, 22.0)
	group_div.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var div_sb: StyleBoxLine = StyleBoxLine.new()
	div_sb.color = Color("#354C70")
	div_sb.thickness = 2
	div_sb.vertical = true
	group_div.add_theme_stylebox_override("separator", div_sb)
	btn_hbox.add_child(group_div)

	var intervention_group: HBoxContainer = HBoxContainer.new()
	intervention_group.name = "InterventionGroup"
	intervention_group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intervention_group.size_flags_stretch_ratio = 1.3
	intervention_group.add_theme_constant_override("separation", 5)
	btn_hbox.add_child(intervention_group)

	for b in [_btn_timeout, _btn_ds, _btn_sub]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		InputHandler.ensure_touch_target(b, 56.0, 26.0)
		b.add_theme_font_override("font", _font_bold)
		b.add_theme_font_size_override("font_size", 9)
		intervention_group.add_child(b)

	_btn_serve.pressed.connect(func() -> void: _cycle_tactic("serve"))
	_btn_attack.pressed.connect(func() -> void: _cycle_tactic("attack"))
	_btn_block.pressed.connect(func() -> void: _cycle_tactic("block"))
	_btn_timeout.pressed.connect(_open_timeout_popup)
	_btn_ds.pressed.connect(_on_double_switch_pressed)
	_btn_sub.text = "1:1 교체"
	_btn_sub.pressed.connect(_open_sub_drawer)

	# 4. 작전타임 4대 긴급 지시 팝업
	_build_timeout_popup()

	# 5. 1:1 벤치 선수 교체 서랍
	_build_sub_drawer()

	# 5-B. 세트 사이 인터미션 조정 패널
	_build_intermission_panel()

	# 6. 우측 플로팅 선수 인스펙터 패널 & SD 상세 모달
	_build_inspector_panel()
	add_child(_detail_modal)
	_detail_modal.closed.connect(func() -> void:
		_inspected_pid = ""
		court_renderer.set_selected_player("")
	)


func _build_timeout_popup() -> void:
	# 우측(어웨이) 영역에 작전타임 지시 패널을 배치하고, 좌측 코트의 홈 허들·밀대 스태프 연출이 선명하게 보이도록 어두운 딤머를 제거
	_timeout_popup.anchor_left = 1.0
	_timeout_popup.anchor_right = 1.0
	_timeout_popup.anchor_top = 0.5
	_timeout_popup.anchor_bottom = 0.5
	_timeout_popup.offset_left = -296.0
	_timeout_popup.offset_right = -10.0
	_timeout_popup.offset_top = -114.0
	_timeout_popup.offset_bottom = 114.0
	_timeout_popup.visible = false
	_timeout_popup.z_index = 66
	add_child(_timeout_popup)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 5)
	_timeout_popup.add_child(root_v)

	_timeout_hdr_panel.theme_type_variation = &"HudPanel"
	root_v.add_child(_timeout_hdr_panel)

	_timeout_title_lbl.text = "작전타임 · 6랠리 전술 지시"
	_timeout_title_lbl.theme_type_variation = &"SectionHeader"
	_timeout_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timeout_title_lbl.add_theme_font_size_override("font_size", 9)
	_timeout_hdr_panel.add_child(_timeout_title_lbl)

	var body_card: PanelContainer = PanelContainer.new()
	body_card.theme_type_variation = &"CardPanel"
	body_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(body_card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	body_card.add_child(vbox)

	var specs: Array[Dictionary] = [
		{"id": "receive_defense", "label": "1. 리시브·수비 재정비 (리시브·디그 +18%)"},
		{"id": "wing_ace", "label": "2. 윙 에이스 집중 돌파 (파워·테크닉 +17%)"},
		{"id": "block_wall", "label": "3. 블로킹 벽 재구축 (전위 블로킹 +22%)"},
		{"id": "mental_care", "label": "4. 체력 회복 & 멘탈 케어 (체력 +10% · 평정심↑)"}
	]
	for sp in specs:
		var btn: Button = Button.new()
		btn.text = str(sp["label"])
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.theme_type_variation = &"Button"
		InputHandler.ensure_touch_target(btn, 256.0, 26.0)
		btn.add_theme_font_override("font", _font_bold)
		btn.add_theme_font_size_override("font_size", 8)
		var instr_id: String = str(sp["id"])
		btn.pressed.connect(func() -> void: _execute_timeout_instruction(instr_id))
		vbox.add_child(btn)
		_timeout_buttons.append(btn)

	_timeout_cancel_btn.text = "취소" if _is_mobile_ui() else "취소 [Esc]"
	_timeout_cancel_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_timeout_cancel_btn.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(_timeout_cancel_btn, 108.0, 24.0)
	_timeout_cancel_btn.add_theme_font_override("font", _font_bold)
	_timeout_cancel_btn.add_theme_font_size_override("font_size", 8)
	_timeout_cancel_btn.pressed.connect(_on_timeout_cancel_pressed)
	root_v.add_child(_timeout_cancel_btn)

	# 작전타임 0.0~1.0초 화면 터치 스킵 캐처 & 정중앙 굵은 픽셀 배너
	_to_seq_skip_btn.name = "TimeoutGatherSkipButton"
	_to_seq_skip_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	_to_seq_skip_btn.focus_mode = Control.FOCUS_NONE
	_to_seq_skip_btn.flat = true
	_to_seq_skip_btn.visible = false
	_to_seq_skip_btn.z_index = 69
	_to_seq_skip_btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_to_seq_skip_btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	_to_seq_skip_btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	_to_seq_skip_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_to_seq_skip_btn.pressed.connect(_skip_timeout_gather_to_modal)
	add_child(_to_seq_skip_btn)

	_to_seq_banner.name = "TimeoutCenterBanner"
	_to_seq_banner.set_anchors_preset(Control.PRESET_CENTER)
	_to_seq_banner.offset_left = -168.0
	_to_seq_banner.offset_right = 168.0
	_to_seq_banner.offset_top = -42.0
	_to_seq_banner.offset_bottom = 42.0
	_to_seq_banner.pivot_offset = Vector2(168.0, 42.0)
	_to_seq_banner.visible = false
	_to_seq_banner.z_index = 70
	_to_seq_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_to_seq_banner)

	var b_vbox: VBoxContainer = VBoxContainer.new()
	b_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	b_vbox.add_theme_constant_override("separation", 3)
	b_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_to_seq_banner.add_child(b_vbox)

	_to_seq_banner_lbl.text = "⏱ 작전타임!"
	_to_seq_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_to_seq_banner_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_to_seq_banner_lbl.add_theme_font_override("font", _font_bold)
	_to_seq_banner_lbl.add_theme_font_size_override("font_size", 18)
	_to_seq_banner_lbl.add_theme_color_override("font_color", Color("#F1F5F9"))
	_to_seq_banner_lbl.add_theme_color_override("font_outline_color", Color("#1E1624"))
	_to_seq_banner_lbl.add_theme_constant_override("outline_size", 2)
	b_vbox.add_child(_to_seq_banner_lbl)

	_to_seq_banner_sub.text = ""
	_to_seq_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_to_seq_banner_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_to_seq_banner_sub.add_theme_font_override("font", _font_bold)
	_to_seq_banner_sub.add_theme_font_size_override("font_size", 10)
	_to_seq_banner_sub.add_theme_color_override("font_color", Color("#22B8CF"))
	_to_seq_banner_sub.add_theme_color_override("font_outline_color", Color("#1E1624"))
	_to_seq_banner_sub.add_theme_constant_override("outline_size", 1)
	b_vbox.add_child(_to_seq_banner_sub)

	var skip_hint: Label = Label.new()
	skip_hint.text = "화면 터치 시 지시 선택으로 즉시 이동"
	skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skip_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skip_hint.add_theme_font_override("font", _font_reg)
	skip_hint.add_theme_font_size_override("font_size", 7)
	skip_hint.add_theme_color_override("font_color", Color("#94A3B8"))
	b_vbox.add_child(skip_hint)


func _build_sub_drawer() -> void:
	_sub_drawer.set_anchors_preset(Control.PRESET_CENTER)
	_sub_drawer.offset_left = -298.0
	_sub_drawer.offset_right = 298.0
	_sub_drawer.offset_top = -142.0
	_sub_drawer.offset_bottom = 122.0
	_sub_drawer.visible = false
	_sub_drawer.z_index = 68
	_sub_drawer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_sub_drawer)
	ThemePreset.attach_modal_dimmer(_sub_drawer, 0.78)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 5)
	_sub_drawer.add_child(root_v)

	var hdr_bar: PanelContainer = PanelContainer.new()
	hdr_bar.theme_type_variation = &"HudPanel"
	root_v.add_child(hdr_bar)

	var head_row: HBoxContainer = HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 6)
	hdr_bar.add_child(head_row)

	_sub_header_label.text = "1:1 벤치 선수 교체 (0 / 6회)"
	_sub_header_label.theme_type_variation = &"SectionHeader"
	_sub_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub_header_label.add_theme_font_size_override("font_size", 9)
	head_row.add_child(_sub_header_label)

	var close_btn: Button = Button.new()
	close_btn.text = "닫기" if _is_mobile_ui() else "닫기 [Esc]"
	close_btn.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(close_btn, 64.0, 22.0)
	close_btn.add_theme_font_override("font", _font_bold)
	close_btn.add_theme_font_size_override("font_size", 8)
	close_btn.pressed.connect(_close_overlays)
	head_row.add_child(close_btn)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 4)
	root_v.add_child(vbox)

	_sub_warning_label.visible = false
	_sub_warning_label.add_theme_font_override("font", _font_bold)
	_sub_warning_label.add_theme_font_size_override("font_size", 8)
	_sub_warning_label.add_theme_color_override("font_color", LockerHubFormatter.COL_GOLD)
	vbox.add_child(_sub_warning_label)

	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 6)
	vbox.add_child(cols)

	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.theme_type_variation = &"CardPanel"
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left_panel)

	var left_box: VBoxContainer = VBoxContainer.new()
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.add_theme_constant_override("separation", 3)
	left_panel.add_child(left_box)

	var l_title: Label = Label.new()
	l_title.text = "① 아웃할 코트 주전 (전위/후위 · 체력 · 오늘 기록)"
	l_title.theme_type_variation = &"MutedLabel"
	l_title.add_theme_font_override("font", _font_bold)
	l_title.add_theme_font_size_override("font_size", 8)
	l_title.add_theme_color_override("font_color", LockerHubFormatter.COL_CYAN)
	left_box.add_child(l_title)

	var l_scroll: ScrollContainer = ScrollContainer.new()
	l_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_box.add_child(l_scroll)

	_sub_starters_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub_starters_vbox.add_theme_constant_override("separation", 3)
	l_scroll.add_child(_sub_starters_vbox)

	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.theme_type_variation = &"CardPanel"
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right_panel)

	var right_box: VBoxContainer = VBoxContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.add_theme_constant_override("separation", 3)
	right_panel.add_child(right_box)

	var r_title: Label = Label.new()
	r_title.text = "② 투입할 벤치 선수 (선택 주전 대비 능력치 비교)"
	r_title.theme_type_variation = &"MutedLabel"
	r_title.add_theme_font_override("font", _font_bold)
	r_title.add_theme_font_size_override("font_size", 8)
	r_title.add_theme_color_override("font_color", LockerHubFormatter.COL_GREEN)
	right_box.add_child(r_title)

	var r_scroll: ScrollContainer = ScrollContainer.new()
	r_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_box.add_child(r_scroll)

	_sub_bench_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub_bench_vbox.add_theme_constant_override("separation", 3)
	r_scroll.add_child(_sub_bench_vbox)


func _build_inspector_panel() -> void:
	_inspector_panel.anchor_left = 1.0
	_inspector_panel.anchor_right = 1.0
	_inspector_panel.anchor_top = 0.0
	_inspector_panel.anchor_bottom = 0.0
	_inspector_panel.offset_left = -204.0
	_inspector_panel.offset_right = -6.0
	_inspector_panel.offset_top = 46.0
	_inspector_panel.offset_bottom = 254.0
	_inspector_panel.visible = false
	add_child(_inspector_panel)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 4)
	_inspector_panel.add_child(root_v)

	var hdr_bar: PanelContainer = PanelContainer.new()
	hdr_bar.theme_type_variation = &"HudPanel"
	root_v.add_child(hdr_bar)

	var top_r: HBoxContainer = HBoxContainer.new()
	top_r.add_theme_constant_override("separation", 4)
	hdr_bar.add_child(top_r)

	_insp_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_title_label.clip_text = true
	_insp_title_label.theme_type_variation = &"SectionHeader"
	_insp_title_label.add_theme_font_size_override("font_size", 8)
	top_r.add_child(_insp_title_label)

	var x_btn: Button = Button.new()
	x_btn.text = "X"
	x_btn.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(x_btn, 22.0, 20.0)
	x_btn.add_theme_font_override("font", _font_bold)
	x_btn.add_theme_font_size_override("font_size", 8)
	x_btn.pressed.connect(func() -> void:
		_inspector_panel.visible = false
		_inspected_pid = ""
		court_renderer.set_selected_player("")
	)
	top_r.add_child(x_btn)

	var body_card: PanelContainer = PanelContainer.new()
	body_card.theme_type_variation = &"CardPanel"
	body_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(body_card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	body_card.add_child(vbox)

	_insp_meta_label.add_theme_font_override("font", _font_bold)
	_insp_meta_label.add_theme_font_size_override("font_size", 8)
	_insp_meta_label.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
	vbox.add_child(_insp_meta_label)

	_insp_traits_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_traits_label.add_theme_font_override("font", _font_reg)
	_insp_traits_label.add_theme_font_size_override("font_size", 8)
	_insp_traits_label.add_theme_color_override("font_color", LockerHubFormatter.COL_GOLD)
	vbox.add_child(_insp_traits_label)

	_insp_stats_grid.columns = 2
	_insp_stats_grid.add_theme_constant_override("h_separation", 8)
	_insp_stats_grid.add_theme_constant_override("v_separation", 2)
	vbox.add_child(_insp_stats_grid)


func _build_intermission_panel() -> void:
	_intermission_panel.set_anchors_preset(Control.PRESET_CENTER)
	_intermission_panel.offset_left = -252.0
	_intermission_panel.offset_right = 252.0
	_intermission_panel.offset_top = -132.0
	_intermission_panel.offset_bottom = 128.0
	_intermission_panel.visible = false
	_intermission_panel.z_index = 60
	add_child(_intermission_panel)
	ThemePreset.attach_modal_dimmer(_intermission_panel, 0.78)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 6)
	_intermission_panel.add_child(root_v)

	var hdr: PanelContainer = PanelContainer.new()
	hdr.theme_type_variation = &"HudPanel"
	root_v.add_child(hdr)

	_interm_title_lbl.text = "제 1세트 종료 — 세트 사이 작전 조정"
	_interm_title_lbl.theme_type_variation = &"SectionHeader"
	_interm_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interm_title_lbl.add_theme_font_size_override("font_size", 10)
	hdr.add_child(_interm_title_lbl)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 6)
	root_v.add_child(vbox)

	var sum_card: PanelContainer = PanelContainer.new()
	sum_card.theme_type_variation = &"CardPanel"
	vbox.add_child(sum_card)

	var sum_v: VBoxContainer = VBoxContainer.new()
	sum_v.add_theme_constant_override("separation", 4)
	sum_card.add_child(sum_v)

	_interm_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interm_stats_lbl.add_theme_font_override("font", _font_stat)
	_interm_stats_lbl.add_theme_font_size_override("font_size", 9)
	_interm_stats_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
	sum_v.add_child(_interm_stats_lbl)

	_interm_mvp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interm_mvp_lbl.add_theme_font_override("font", _font_bold)
	_interm_mvp_lbl.add_theme_font_size_override("font_size", 9)
	_interm_mvp_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_GOLD)
	sum_v.add_child(_interm_mvp_lbl)

	_interm_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interm_tip_lbl.add_theme_font_override("font", _font_bold)
	_interm_tip_lbl.add_theme_font_size_override("font_size", 8)
	_interm_tip_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_CYAN)
	sum_v.add_child(_interm_tip_lbl)

	var tac_lbl: Label = Label.new()
	tac_lbl.text = "다음 세트 기본 전술 기조 & 선수단 재정비"
	tac_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tac_lbl.add_theme_font_override("font", _font_bold)
	tac_lbl.add_theme_font_size_override("font_size", 8)
	tac_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_MUTED)
	vbox.add_child(tac_lbl)

	var tac_row: HBoxContainer = HBoxContainer.new()
	tac_row.add_theme_constant_override("separation", 6)
	vbox.add_child(tac_row)

	for pair in [
		{"btn": _interm_serve_btn, "key": "serve"},
		{"btn": _interm_atk_btn, "key": "attack"},
		{"btn": _interm_blk_btn, "key": "block"}
	]:
		var tb: Button = pair["btn"] as Button
		var tkey: String = str(pair["key"])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.theme_type_variation = &"Button"
		InputHandler.ensure_touch_target(tb, 120.0, 26.0)
		tb.add_theme_font_override("font", _font_bold)
		tb.add_theme_font_size_override("font_size", 8)
		tb.pressed.connect(func() -> void:
			_cycle_tactic(tkey)
			_refresh_intermission_tactics()
		)
		tac_row.add_child(tb)

	var bot_row: HBoxContainer = HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 8)
	bot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(bot_row)

	var sub_btn: Button = Button.new()
	sub_btn.text = "벤치 선수 교체"
	sub_btn.theme_type_variation = &"Button"
	InputHandler.ensure_touch_target(sub_btn, 140.0, 28.0)
	sub_btn.add_theme_font_override("font", _font_bold)
	sub_btn.add_theme_font_size_override("font_size", 9)
	sub_btn.pressed.connect(func() -> void:
		_return_to_intermission = true
		_intermission_panel.visible = false
		_open_sub_drawer()
	)
	bot_row.add_child(sub_btn)

	_interm_next_btn.text = "제 2세트 시작 ▶"
	_interm_next_btn.theme_type_variation = &"PrimaryCTA"
	InputHandler.ensure_touch_target(_interm_next_btn, 210.0, 28.0)
	_interm_next_btn.add_theme_font_override("font", _font_bold)
	_interm_next_btn.add_theme_font_size_override("font_size", 9)
	_interm_next_btn.pressed.connect(_on_intermission_resume)
	bot_row.add_child(_interm_next_btn)


func _connect_signals() -> void:
	var sm: Object = get_node_or_null("/root/SoundManager")
	if sm != null and sm.has_signal("mute_changed"):
		sm.connect("mute_changed", func(_m: bool) -> void: _refresh_mute_button())

	court_renderer.choreography_beat.connect(func(beat_type: String, _team: String, winner_team: String) -> void:
		var spd: float = maxf(1.0, court_renderer.playback_speed)
		if beat_type == "serve":
			_play_sfx("play_serve", spd)
		elif beat_type == "receive":
			_play_sfx("play_receive", spd)
		elif beat_type == "spike":
			_play_sfx("play_spike", spd)
		elif beat_type == "block":
			_play_sfx("play_block", spd)
		elif beat_type == "score":
			_play_sfx("play_score", winner_team == "home")
			_refresh_scoreboard(true)
	)
	court_renderer.rally_visual_finished.connect(func() -> void:
		if _to_seq_active and _to_seq_stage == "reset":
			if _to_seq_timer <= 0.0:
				_finish_timeout_sequence()
			return
		if not director.engine.is_match_over:
			_refresh_scoreboard()
			_refresh_tactic_buttons()
			if not _pending_away_timeout.is_empty() and not _to_seq_active and _get_capture_arg() == "":
				var to_req: Dictionary = _pending_away_timeout.duplicate(true)
				_pending_away_timeout.clear()
				_start_timeout_sequence("away", str(to_req.get("message", "")))
				return
			if _coach_timer > 0.0 and not _is_active_advice_still_valid():
				_dismiss_coach_advice()
			if _inspector_panel.visible and _inspected_pid != "":
				_populate_inspector(_inspected_pid, "")
	)
	director.engine.rally_scored.connect(func(_winner: String, _h: int, _a: int, reason: String) -> void:
		_sub_locked_until_rally = false
		_ticker_label.text = reason
		_check_opponent_weak_blocker_advice()
		if _coach_timer > 0.0 and not _is_active_advice_still_valid():
			_dismiss_coach_advice()
		if not court_renderer.is_choreography_busy():
			_refresh_scoreboard()
			_refresh_tactic_buttons()
			if _inspector_panel.visible and _inspected_pid != "":
				_populate_inspector(_inspected_pid, "")
	)
	director.engine.set_finished.connect(func(s_num: int, winner: String, _hs: int, _as: int) -> void:
		_sub_locked_until_rally = false
		_dismiss_coach_advice()
		_ticker_label.text = "제 %d세트 종료! (%s 승리)" % [s_num, _home_club_name if winner == "home" else _away_club_name]
		_play_sfx("play_whistle")
		if winner == "home":
			_play_sfx("play_cheer")
		_refresh_scoreboard()
		_refresh_tactic_buttons()
		if not director.engine.is_match_over and _get_capture_arg() == "":
			_open_set_intermission(s_num, winner)
	)
	director.engine.match_finished.connect(func(winner: String, hs: int, as_val: int) -> void:
		_dismiss_coach_advice()
		_ticker_label.text = "경기 종료! %s 승리 (%d : %d)" % [
			_home_club_name if winner == "home" else _away_club_name, hs, as_val
		]
		_play_sfx("play_whistle")
		_set_match_speed(0.0)
		if _is_career_mode:
			_record_career_match_result_and_exit(hs, as_val, winner == "home")
	)
	director.coach_advice_triggered.connect(func(badge: String, msg: String, action_id: String) -> void:
		_show_coach_advice(badge, msg, action_id, director.last_advice_meta.duplicate(true))
	)
	if director.engine.has_signal("ai_tactical_event"):
		director.engine.ai_tactical_event.connect(func(team: String, action: String, message: String) -> void:
			if team == "away":
				_ticker_label.text = message
				_refresh_scoreboard()
				_refresh_tactic_buttons()
				if action == "timeout" and _get_capture_arg() == "" and not director.engine.is_match_over:
					if court_renderer.is_choreography_busy():
						_pending_away_timeout = {"team": "away", "message": message}
					elif not _to_seq_active:
						_start_timeout_sequence("away", message)
		)

	input_handler.toggle_pause_requested.connect(_toggle_pause)
	input_handler.speed_selected.connect(func(spd: float) -> void:
		_play_sfx("play_click")
		_set_match_speed(spd)
	)
	input_handler.tactic_cycle_requested.connect(_cycle_tactic)
	input_handler.coach_advice_accept_requested.connect(func() -> void:
		if _coach_panel.visible and not _is_any_modal_open():
			_on_accept_coach_advice()
	)
	input_handler.cancel_overlay_requested.connect(_close_overlays)
	input_handler.court_clicked.connect(_on_court_clicked)


func _on_court_clicked(screen_pos: Vector2) -> void:
	if _coach_panel.visible and _coach_panel.get_global_rect().has_point(screen_pos):
		return
	var local_pos: Vector2 = court_renderer.to_local(screen_pos)
	var hit: Dictionary = court_renderer.get_player_at_point(local_pos)
	if hit.is_empty():
		_inspector_panel.visible = false
		_detail_modal.close()
		_inspected_pid = ""
		court_renderer.set_selected_player("")
		return
	var pid: String = str(hit["pid"])
	var team: String = str(hit["team"])
	_inspected_pid = pid
	court_renderer.set_selected_player(pid)
	var e: MatchEngine = director.engine
	var p: Dictionary = e.players_db.get(pid, {}) as Dictionary
	if not p.is_empty():
		_set_coach_panel_shown(false)
		var eff: Dictionary = {}
		for sk in ["pwr", "tec", "rcv", "dig", "set", "srv", "blk"]:
			eff[sk] = e.get_effective_stat(pid, sk)
		_detail_modal.open_player(p, team == "away", eff, false, e.format_player_live_stat_line(pid))
	_inspector_panel.visible = false


func _populate_inspector(pid: String, team_hint: String) -> void:
	var e: MatchEngine = director.engine
	var p: Dictionary = e.players_db.get(pid, {}) as Dictionary
	if p.is_empty():
		return

	var team_tag: String = team_hint.to_upper() if team_hint != "" else ("HOME" if pid.begins_with("h") else "AWAY")
	_insp_title_label.text = "[%s/%s] %s" % [team_tag, str(p.get("pos", "OH")), str(p.get("name", pid))]

	var stam: float = float(p.get("stamina", 100.0))
	var shake: int = int(p.get("shake_gauge", 0))
	var stats: Dictionary = p.get("stats", {}) as Dictionary
	var base_pwr: float = float(stats.get("pwr", 50))
	var eff_pwr: float = e.get_effective_stat(pid, "pwr")
	var eff_pct: int = roundi((eff_pwr / maxf(1.0, base_pwr)) * 100.0)
	var shake_note: String = " [흔들림!]" if shake >= e.shake_threshold else ""
	var floor_note: String = " (0.72 하한)" if eff_pct == 72 else ""
	_insp_meta_label.text = "체력 %.0f%% | 흔들림 %d/100%s\n실효 배율: %d%%%s\n오늘: %s" % [stam, shake, shake_note, eff_pct, floor_note, e.format_player_live_stat_line(pid)]

	var trait_names: Array[String] = []
	var dm: Object = get_node_or_null("/root/DataManager")
	for t_var in (p.get("traits", []) as Array):
		var tid: String = str(t_var)
		var t_name: String = tid
		if dm != null and dm.has_method("get_trait"):
			var td: Dictionary = dm.call("get_trait", tid) as Dictionary
			if not td.is_empty():
				t_name = str(td.get("name", tid))
		trait_names.append(t_name)
	_insp_traits_label.text = "특성: %s" % (", ".join(trait_names) if not trait_names.is_empty() else "없음")

	for child in _insp_stats_grid.get_children():
		child.queue_free()

	var stat_labels: Array[Array] = [
		["srv", "서브"], ["pwr", "파워"],
		["tec", "테크닉"], ["set", "토스"],
		["rcv", "리시브"], ["blk", "블록"],
		["dig", "디그"], ["jmp", "점프"],
		["spd", "스피드"], ["cmp", "평정"]
	]
	for pair in stat_labels:
		var sk: String = str(pair[0])
		var lbl_name: String = str(pair[1])
		var base_v: int = int(stats.get(sk, 50))
		var eff_v: int = roundi(e.get_effective_stat(pid, sk))
		var lbl: Label = Label.new()
		lbl.text = "%s %d (%d)" % [lbl_name, eff_v, base_v]
		lbl.add_theme_font_override("font", _font_reg)
		lbl.add_theme_font_size_override("font_size", 8)
		var col: Color = LockerHubFormatter.COL_GREEN if eff_v > base_v else (LockerHubFormatter.COL_RED if eff_v < base_v else LockerHubFormatter.COL_TEXT)
		lbl.add_theme_color_override("font_color", col)
		_insp_stats_grid.add_child(lbl)


func _check_opponent_weak_blocker_advice() -> void:
	var e: MatchEngine = director.engine
	if e.set_num == _last_weak_advice_set or str(e.tactics.get("attack", "auto")) == "straight":
		return
	var a_court: Array[String] = e.away_rot.get_active_court_ids(e.players_db, e.serving_team == "away")
	if a_court.size() < 6:
		return
	for f_idx in [1, 2, 3]:
		var pid: String = a_court[f_idx]
		if e.get_effective_stat(pid, "blk") < 55.0:
			_last_weak_advice_set = e.set_num
			var pname: String = str((e.players_db.get(pid, {}) as Dictionary).get("name", pid))
			_show_coach_advice(
				"💡 수석코치 조언",
				"감독님, 상대 %s 블로킹이 낮아요! 스트레이트로 공략할까요?" % pname,
				"attack_straight",
				{"kind": "attack_straight", "set_num": e.set_num, "target_pid": pid}
			)
			return


func _set_coach_panel_shown(show_flag: bool) -> void:
	if _coach_shown == show_flag and (_coach_panel.visible == show_flag):
		return
	_coach_shown = show_flag
	if _coach_tween != null and _coach_tween.is_valid():
		_coach_tween.kill()
	if show_flag:
		_coach_panel.visible = true
		_coach_tween = create_tween()
		_coach_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_coach_tween.set_parallel(true)
		_coach_tween.tween_property(_coach_panel, "offset_top", -108.0, 0.22)
		_coach_tween.tween_property(_coach_panel, "offset_bottom", -64.0, 0.22)
	else:
		_coach_tween = create_tween()
		_coach_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_coach_tween.set_parallel(true)
		_coach_tween.tween_property(_coach_panel, "offset_top", -54.0, 0.16)
		_coach_tween.tween_property(_coach_panel, "offset_bottom", -10.0, 0.16)
		_coach_tween.chain().tween_callback(func() -> void:
			if not _coach_shown:
				_coach_panel.visible = false
		)


func _dismiss_coach_advice() -> void:
	_coach_timer = 0.0
	_set_coach_panel_shown(false)
	_active_advice_action = ""
	_active_advice_meta = {}
	_coach_alt_btn.visible = false
	_paused_by_advice = false


func _is_active_advice_still_valid() -> bool:
	if _active_advice_action == "" or director == null or director.engine == null:
		return false
	var e: MatchEngine = director.engine
	if e.is_match_over:
		return false
	var advice_set: int = int(_active_advice_meta.get("set_num", e.set_num))
	if advice_set != e.set_num:
		return false

	if _active_advice_action == "double_switch":
		var ds_eval: Dictionary = e.home_rot.evaluate_double_switch_state(e.players_db)
		if not bool(ds_eval.get("enabled", false)) or not bool(ds_eval.get("recommend_now", false)):
			return false
		var expect_mode: String = str(_active_advice_meta.get("ds_mode", ""))
		if expect_mode != "" and str(ds_eval.get("mode", "")) != expect_mode:
			return false
		return true

	if _active_advice_action == "open_sub":
		if e.home_rot.subs_used_this_set >= e.home_rot.max_subs_per_set:
			return false
		var t_pid: String = str(_active_advice_meta.get("target_pid", ""))
		if t_pid != "":
			var h_court: Array[String] = e.home_rot.get_active_court_ids(e.players_db, e.serving_team == "home")
			if not h_court.has(t_pid):
				return false
		return true

	if _active_advice_action == "timeout_or_straight":
		return e.away_streak >= 3

	if _active_advice_action == "attack_straight":
		if str(e.tactics.get("attack", "auto")) == "straight":
			return false
		var w_pid: String = str(_active_advice_meta.get("target_pid", ""))
		if w_pid != "":
			var a_court: Array[String] = e.away_rot.get_active_court_ids(e.players_db, e.serving_team == "away")
			if a_court.size() >= 4:
				var in_front: bool = (a_court[1] == w_pid or a_court[2] == w_pid or a_court[3] == w_pid)
				if not in_front:
					return false
		return true

	if _active_advice_action == "tactic_stable_receive":
		return str(e.tactics.get("receive", "auto")) != "stable"

	if _active_advice_action == "tactic_target_serve":
		return str(e.tactics.get("serve", "auto")) != "target"

	if _active_advice_action == "tactic_commit_block":
		return str(e.tactics.get("block", "auto")) != "commit"

	if _active_advice_action == "tactic_read_block":
		return str(e.tactics.get("block", "auto")) != "delay"

	return true


func _show_coach_advice(badge: String, msg: String, action_id: String, meta: Dictionary = {}) -> void:
	var e: MatchEngine = director.engine
	_coach_badge_label.text = badge
	_coach_msg_label.text = msg
	_active_advice_action = action_id
	_active_advice_meta = meta if not meta.is_empty() else {"kind": action_id, "set_num": e.set_num}
	_coach_max_timer = 7.5
	_coach_timer = _coach_max_timer
	_coach_progress.max_value = _coach_max_timer
	_coach_progress.value = _coach_max_timer

	_coach_accept_btn.disabled = false
	_coach_accept_btn.visible = true
	_coach_alt_btn.disabled = false
	_coach_alt_btn.visible = false

	if action_id == "timeout_or_straight":
		var cur_atk: String = str(e.tactics.get("attack", "auto"))
		var alt_lbl: String = "크로스 전환" if cur_atk == "straight" else "스트레이트 전환"
		if e.home_timeouts > 0:
			_coach_accept_btn.text = "작전타임(%d)" % e.home_timeouts
			_coach_alt_btn.text = alt_lbl
			_coach_alt_btn.visible = true
		else:
			_coach_accept_btn.text = alt_lbl
			_coach_alt_btn.visible = false
	elif action_id == "double_switch":
		var ds_mode: String = str(_active_advice_meta.get("ds_mode", "ACTIVATE"))
		_coach_accept_btn.text = "주전 복귀" if ds_mode == "REVERSE" else "더블 스위치"
	elif action_id == "open_sub":
		_coach_accept_btn.text = "교체창"
	elif action_id == "attack_straight":
		_coach_accept_btn.text = "실행"
	elif action_id == "tactic_stable_receive":
		_coach_accept_btn.text = "안정 리시브"
	elif action_id == "tactic_switch_attack":
		var t_atk: String = str(_active_advice_meta.get("target_attack", "straight"))
		_coach_accept_btn.text = "크로스 전환" if t_atk == "cross" else "스트레이트 전환"
	elif action_id == "tactic_target_serve":
		_coach_accept_btn.text = "목적타 서브"
	elif action_id == "tactic_commit_block":
		_coach_accept_btn.text = "선점 블로킹"
	elif action_id == "tactic_read_block":
		_coach_accept_btn.text = "리딩 블로킹"
	else:
		_coach_accept_btn.text = "실행"

	if not _is_any_modal_open():
		_set_coach_panel_shown(true)
	if _auto_pause_on_advice and not _is_paused and not _is_any_modal_open():
		_paused_by_advice = true
		_set_match_speed(0.0)


func _switch_attack_course_by_advice() -> void:
	var e: MatchEngine = director.engine
	var cur_atk: String = str(e.tactics.get("attack", "auto"))
	var next_atk: String = "cross" if cur_atk == "straight" else "straight"
	var next_kor: String = "크로스" if next_atk == "cross" else "스트레이트"
	e.tactics["attack"] = next_atk
	_ticker_label.text = "수석코치 조언 수락! 공격 코스를 [%s]로 전환했습니다." % next_kor
	court_renderer.trigger_coach_callout("좋아! %s 집중 공략해!" % next_kor, "shout", 1.7)
	_refresh_tactic_buttons()


func _on_accept_coach_advice() -> void:
	_play_sfx("play_click")
	var action_taken: String = _active_advice_action
	var meta_taken: Dictionary = _active_advice_meta.duplicate(true)
	var was_paused_by_adv: bool = _paused_by_advice
	_dismiss_coach_advice()
	var opened_modal: bool = false
	if action_taken == "double_switch":
		_on_double_switch_pressed()
	elif action_taken == "open_sub":
		var t_pid: String = str(meta_taken.get("target_pid", ""))
		if t_pid != "":
			var s_idx: int = director.engine.home_rot.starter_ids.find(t_pid)
			if s_idx != -1:
				_selected_sub_slot = s_idx
		_open_sub_drawer()
		if was_paused_by_adv:
			_was_paused_before_modal = false
		opened_modal = true
	elif action_taken == "timeout_or_straight":
		if director.engine.home_timeouts > 0:
			_open_timeout_popup()
			if was_paused_by_adv:
				_was_paused_before_modal = false
			opened_modal = true
		else:
			_switch_attack_course_by_advice()
	elif action_taken == "attack_straight":
		director.engine.tactics["attack"] = "straight"
		_ticker_label.text = "수석코치 조언 수락! 공격 코스를 [스트레이트]로 전환했습니다."
		court_renderer.trigger_coach_callout("좋아! 스트레이트 집중 공략해!", "shout", 1.7)
		_refresh_tactic_buttons()
	elif action_taken == "tactic_stable_receive":
		director.engine.tactics["receive"] = "stable"
		director.engine.tactics["block"] = "delay"
		_ticker_label.text = "수석코치 조언 수락! [안정 리시브 + 리딩 블로킹] 수비 집중 전환!"
		court_renderer.trigger_coach_callout("리시브 자세 낮춰! 안정 연결!", "shout", 1.8)
		_refresh_tactic_buttons()
	elif action_taken == "tactic_switch_attack":
		_switch_attack_course_by_advice()
	elif action_taken == "tactic_target_serve":
		director.engine.tactics["serve"] = "target"
		_ticker_label.text = "수석코치 조언 수락! 서브를 [목적타]로 전환했습니다."
		court_renderer.trigger_coach_callout("약점 리시버 노려! 목적타 서브!", "shout", 1.8)
		_refresh_tactic_buttons()
	elif action_taken == "tactic_commit_block":
		director.engine.tactics["block"] = "commit"
		_ticker_label.text = "수석코치 조언 수락! 블로킹을 [선점]으로 전환했습니다."
		court_renderer.trigger_coach_callout("상대 속공 먼저 따라붙어!", "shout", 1.8)
		_refresh_tactic_buttons()
	elif action_taken == "tactic_read_block":
		director.engine.tactics["block"] = "delay"
		_ticker_label.text = "수석코치 조언 수락! 블로킹을 [리딩(지연)]으로 전환했습니다."
		court_renderer.trigger_coach_callout("공 보고 뛰어! 리딩 블로킹!", "shout", 1.8)
		_refresh_tactic_buttons()

	if was_paused_by_adv and not opened_modal and _is_paused and not _is_any_modal_open():
		_set_match_speed(_last_speed if _last_speed > 0.0 else 1.0)


func _on_alt_coach_advice() -> void:
	_play_sfx("play_click")
	var action_taken: String = _active_advice_action
	var was_paused_by_adv: bool = _paused_by_advice
	_dismiss_coach_advice()
	if action_taken == "timeout_or_straight":
		_switch_attack_course_by_advice()
	if was_paused_by_adv and _is_paused and not _is_any_modal_open():
		_set_match_speed(_last_speed if _last_speed > 0.0 else 1.0)


func _open_timeout_popup() -> void:
	if _to_seq_active:
		return
	if director.engine.home_timeouts <= 0:
		_ticker_label.text = "이번 세트 작전타임(2회)을 모두 소진했습니다."
		return
	_start_timeout_sequence("home")


## 홈 · 원정 공통 작전타임 연출 시퀀스 (0.0s 부저·휘슬·배너 -> 0~1.0s 양팀 집합 -> 1.0s 모달 -> 0.6s RESET_WALK)
func _start_timeout_sequence(requesting_team: String, away_msg: String = "") -> void:
	if _to_seq_active or director.engine.is_match_over:
		return
	_pending_away_timeout.clear()
	_to_seq_active = true
	_to_seq_stage = "gather"
	_to_seq_timer = 1.0
	_to_seq_team = "away" if requesting_team == "away" else "home"
	_to_seq_away_msg = away_msg
	_was_paused_before_modal = _is_paused
	_to_seq_saved_speed = _last_speed if _last_speed > 0.0 else 1.0

	_set_coach_panel_shown(false)
	_sub_drawer.visible = false
	_timeout_popup.visible = false
	_inspector_panel.visible = false
	if _detail_modal.visible:
		_detail_modal.close()
	# 연출 도중 다음 랠리가 시작되지 않도록 엔진 정지, 연출 배속은 2x/3x 중에도 무조건 1x
	director.set_speed(0.0)
	court_renderer.set_playback_speed(1.0)
	if court_renderer.is_choreography_busy():
		court_renderer.flush_choreography()
	input_handler.overlay_open = true

	var req_name: String = _home_club_name if _to_seq_team == "home" else _away_club_name
	var req_col: Color = Color("#22B8CF") if _to_seq_team == "home" else Color("#E04848")
	var banner_sb: StyleBoxFlat = ThemePreset.make_dark_hud_style(Color("#0D182BF5"), req_col, 2)
	banner_sb.border_width_left = 6
	banner_sb.border_width_top = 2
	banner_sb.border_width_right = 2
	banner_sb.border_width_bottom = 2
	banner_sb.content_margin_left = 14.0
	banner_sb.content_margin_right = 14.0
	banner_sb.content_margin_top = 10.0
	banner_sb.content_margin_bottom = 10.0
	_to_seq_banner.add_theme_stylebox_override("panel", banner_sb)
	_to_seq_banner_lbl.text = "⏱ 작전타임!"
	_to_seq_banner_sub.text = "%s 요청" % req_name
	_to_seq_banner_sub.add_theme_color_override("font_color", req_col.lightened(0.25))
	_to_seq_banner.scale = Vector2(0.82, 0.82)
	_to_seq_banner.visible = true
	_to_seq_skip_btn.visible = true
	if _to_seq_banner_tween != null and _to_seq_banner_tween.is_valid():
		_to_seq_banner_tween.kill()
	_to_seq_banner_tween = create_tween()
	_to_seq_banner_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_to_seq_banner_tween.tween_property(_to_seq_banner, "scale", Vector2.ONE, 0.16)

	_play_sfx("play_timeout_buzzer")
	_play_sfx("play_whistle")
	court_renderer.set_timeout_mode(true, _to_seq_team, req_name, req_col)
	_ticker_label.text = away_msg if (_to_seq_team == "away" and away_msg != "") else ("⏱ %s 작전타임 요청! 감독 앞 집합 중..." % req_name)
	_refresh_scoreboard()


func _skip_timeout_gather_to_modal() -> void:
	if not _to_seq_active or _to_seq_stage != "gather":
		return
	_play_sfx("play_click")
	_open_timeout_instruction_modal()


func _open_timeout_instruction_modal() -> void:
	if not _to_seq_active:
		return
	_to_seq_stage = "modal"
	_to_seq_timer = 0.0
	if _to_seq_banner_tween != null and _to_seq_banner_tween.is_valid():
		_to_seq_banner_tween.kill()
	_to_seq_banner.visible = false
	_to_seq_skip_btn.visible = false
	court_renderer.snap_timeout_huddle()

	# 요청 팀 허들이 잘 보이도록 모달을 반대쪽에 배치
	if _to_seq_team == "away":
		_timeout_popup.anchor_left = 0.0
		_timeout_popup.anchor_right = 0.0
		_timeout_popup.offset_left = 10.0
		_timeout_popup.offset_right = 296.0
		_timeout_title_lbl.text = "상대팀 작전타임 요청 · 우리 팀 대응 지시"
		_timeout_title_lbl.add_theme_color_override("font_color", Color("#F5B731"))
		_timeout_cancel_btn.text = "기본 대응 유지" if _is_mobile_ui() else "기본 대응 유지 [Esc]"
	else:
		_timeout_popup.anchor_left = 1.0
		_timeout_popup.anchor_right = 1.0
		_timeout_popup.offset_left = -296.0
		_timeout_popup.offset_right = -10.0
		_timeout_title_lbl.text = "작전타임 · 6랠리 전술 지시"
		_timeout_title_lbl.add_theme_color_override("font_color", Color("#22B8CF"))
		_timeout_cancel_btn.text = "취소" if _is_mobile_ui() else "취소 [Esc]"
	_timeout_popup.visible = true


func _execute_timeout_instruction(instr_id: String) -> void:
	_dismiss_coach_advice()
	var shout_map: Dictionary = {
		"receive_defense": "모두 자세 낮춰! 리시브부터 잡는다!",
		"wing_ace": "에이스에게 올려! 과감하게 뚫어!",
		"block_wall": "손 모아! 중앙 블로킹 벽 세워!",
		"mental_care": "숨 고르고 집중! 우리 페이스야!"
	}
	var label_map: Dictionary = {
		"receive_defense": "리시브·수비 재정비",
		"wing_ace": "윙 에이스 집중 돌파",
		"block_wall": "블로킹 벽 재구축",
		"mental_care": "체력 회복 & 멘탈 케어"
	}
	if _to_seq_team == "away":
		director.engine.apply_timeout_response("home", instr_id)
		_ticker_label.text = "대응 지시 완료 [%s] · 아군 흔들림 0 초기화 (작전타임 미차감)" % str(label_map.get(instr_id, instr_id))
		court_renderer.trigger_coach_callout(str(shout_map.get(instr_id, "대응 지시! 집중!")), "shout", 1.8)
	else:
		if director.engine.call_timeout("home", instr_id):
			_ticker_label.text = "작전타임 발동! [%s] 아군 흔들림 0 초기화 & 6랠리 전술 버프" % str(label_map.get(instr_id, instr_id))
			court_renderer.trigger_coach_callout(str(shout_map.get(instr_id, "작전 타임! 흔들림 회복!")), "shout", 1.8)
	_refresh_tactic_buttons()
	_refresh_scoreboard()
	_begin_timeout_reset_walk()


func _on_timeout_cancel_pressed() -> void:
	if _to_seq_team == "away":
		_execute_timeout_instruction("mental_care")
		return
	_play_sfx("play_click")
	_begin_timeout_reset_walk()


func _begin_timeout_reset_walk() -> void:
	_timeout_popup.visible = false
	_to_seq_banner.visible = false
	_to_seq_skip_btn.visible = false
	_play_sfx("play_whistle")
	court_renderer.set_timeout_mode(false)
	court_renderer.start_reset_walk(CourtRenderer.RESET_WALK_DURATION_SEC)
	_to_seq_stage = "reset"
	_to_seq_timer = CourtRenderer.RESET_WALK_DURATION_SEC
	director.set_speed(0.0)
	court_renderer.set_playback_speed(1.0)


func _finish_timeout_sequence() -> void:
	_to_seq_active = false
	_to_seq_stage = ""
	_to_seq_timer = 0.0
	_to_seq_away_msg = ""
	_to_seq_banner.visible = false
	_to_seq_skip_btn.visible = false
	_timeout_popup.visible = false
	input_handler.overlay_open = false
	director._elapsed_timer = maxf(0.0, director.rally_interval_sec - 0.05)
	if not _was_paused_before_modal:
		_set_match_speed(_to_seq_saved_speed)
	else:
		_set_match_speed(0.0)
	_refresh_scoreboard()
	_refresh_tactic_buttons()


func _abort_timeout_sequence() -> void:
	if _to_seq_banner_tween != null and _to_seq_banner_tween.is_valid():
		_to_seq_banner_tween.kill()
	_pending_away_timeout.clear()
	_to_seq_active = false
	_to_seq_stage = ""
	_to_seq_timer = 0.0
	_to_seq_banner.visible = false
	_to_seq_skip_btn.visible = false
	_timeout_popup.visible = false
	court_renderer.set_timeout_mode(false)
	input_handler.overlay_open = false


func _open_sub_drawer() -> void:
	if _sub_locked_until_rally and not _return_to_intermission:
		_ticker_label.text = "교체 요청은 다음 랠리가 끝난 뒤에 다시 할 수 있습니다. (규칙 15.2)"
		return
	_set_coach_panel_shown(false)
	_was_paused_before_modal = _is_paused
	_set_match_speed(0.0)
	input_handler.overlay_open = true
	_timeout_popup.visible = false
	_refresh_sub_drawer()
	_sub_drawer.visible = true


func _make_sub_card_style(is_selected: bool, border_col: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var bg_col: Color = Color("#163954") if is_selected else LockerHubFormatter.COL_ELEVATED
	var bd_col: Color = LockerHubFormatter.COL_CYAN if is_selected else (border_col if border_col.a > 0.01 else LockerHubFormatter.COL_OUTLINE)
	var sb: StyleBoxFlat = LockerHubFormatter.make_dark_row_style(bg_col, bd_col, 2 if is_selected else 1)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	return sb


func _make_stamina_bar(stam: float) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = clampf(stam, 0.0, 100.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0.0, 5.0)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st_pair: Dictionary = LockerHubFormatter.make_stamina_bar_style(LockerHubFormatter.get_stamina_color(stam))
	bar.add_theme_stylebox_override("background", st_pair["bg"] as StyleBoxFlat)
	bar.add_theme_stylebox_override("fill", st_pair["fill"] as StyleBoxFlat)
	return bar


func _fmt_stat_delta(delta: int) -> String:
	if delta > 0:
		return "+%d" % delta
	if delta < 0:
		return "%d" % delta
	return "0"


func _open_sub_detail(pid: String, p: Dictionary, e: MatchEngine) -> void:
	var eff: Dictionary = {}
	for sk in ["pwr", "tec", "rcv", "dig", "set", "srv", "blk"]:
		eff[sk] = e.get_effective_stat(pid, sk)
	_detail_modal.open_player(p, false, eff, false, e.format_player_live_stat_line(pid))


func _lv_cond_text(p: Dictionary) -> String:
	var gr: Dictionary = GrowthSystem.ensure_growth(p.duplicate(true))
	var stam: float = float(p.get("stamina", 100.0))
	var cond: String = "최상" if stam >= 85.0 else ("양호" if stam >= 65.0 else ("주의" if stam >= 40.0 else "위험"))
	return "Lv.%d %s · 컨디션 %s(%.0f%%)" % [int(gr.get("level", 1)), GrowthSystem.trend_arrow(p), cond, stam]


func _refresh_sub_drawer() -> void:
	var e: MatchEngine = director.engine
	var rot: RotationManager = e.home_rot
	_sub_header_label.text = "1:1 벤치 선수 교체 (사용 %d / %d회)" % [rot.subs_used_this_set, rot.max_subs_per_set]

	var warn_txt: String = rot.get_sub_warning_text()
	_sub_warning_label.visible = (warn_txt != "")
	_sub_warning_label.text = warn_txt

	for c in _sub_starters_vbox.get_children():
		c.queue_free()
	for c in _sub_bench_vbox.get_children():
		c.queue_free()

	if not rot.starter_ids.is_empty():
		_selected_sub_slot = clampi(_selected_sub_slot, 0, rot.starter_ids.size() - 1)
	var sel_pid: String = rot.starter_ids[_selected_sub_slot] if _selected_sub_slot < rot.starter_ids.size() else ""
	var sel_p: Dictionary = e.players_db.get(sel_pid, {}) as Dictionary
	var sel_pos: String = str(sel_p.get("pos", "OH"))
	var sel_stam: float = float(sel_p.get("stamina", 100.0))
	var sel_pwr: int = roundi(e.get_effective_stat(sel_pid, "pwr")) if sel_pid != "" else 70
	var sel_rcv: int = roundi(e.get_effective_stat(sel_pid, "rcv")) if sel_pid != "" else 70
	var sel_srv: int = roundi(e.get_effective_stat(sel_pid, "srv")) if sel_pid != "" else 70
	var sel_blk: int = roundi(e.get_effective_stat(sel_pid, "blk")) if sel_pid != "" else 70
	var sel_set: int = roundi(e.get_effective_stat(sel_pid, "set")) if sel_pid != "" else 70

	for i in range(rot.starter_ids.size()):
		var pid: String = rot.starter_ids[i]
		var p: Dictionary = e.players_db.get(pid, {}) as Dictionary
		var stam: float = float(p.get("stamina", 100.0))
		var shake_v: int = int(p.get("shake_gauge", 0))
		var live_line: String = e.format_player_live_stat_line(pid)
		var is_sel: bool = (i == _selected_sub_slot)

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _make_sub_card_style(is_sel))
		_sub_starters_vbox.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		card.add_child(row)

		var portrait: SdPortrait = SdPortrait.new(24.0)
		portrait.configure_player(p, false, "idle")
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var click_pid: String = pid
		portrait.portrait_clicked.connect(func(d: Dictionary) -> void: _open_sub_detail(click_pid, d, e))
		row.add_child(portrait)

		var mid_v: VBoxContainer = VBoxContainer.new()
		mid_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid_v.add_theme_constant_override("separation", 0)
		row.add_child(mid_v)

		var top_r: HBoxContainer = HBoxContainer.new()
		top_r.add_theme_constant_override("separation", 4)
		mid_v.add_child(top_r)

		var zone_name: String = "1서브" if i == 0 else ("전위" if i in [1, 2, 3] else "후위")
		var zone_col: Color = LockerHubFormatter.COL_GOLD if i == 0 else (LockerHubFormatter.COL_CYAN if i in [1, 2, 3] else LockerHubFormatter.COL_MUTED)
		var z_lbl: Label = Label.new()
		z_lbl.text = "[%s%d·%s]" % [zone_name, i + 1, str(p.get("pos", "OH"))]
		z_lbl.add_theme_font_override("font", _font_stat)
		z_lbl.add_theme_font_size_override("font_size", 7)
		z_lbl.add_theme_color_override("font_color", zone_col)
		top_r.add_child(z_lbl)

		var n_lbl: Label = Label.new()
		n_lbl.text = str(p.get("name", pid))
		n_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n_lbl.clip_text = true
		n_lbl.add_theme_font_override("font", _font_bold)
		n_lbl.add_theme_font_size_override("font_size", 8)
		n_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
		top_r.add_child(n_lbl)

		if shake_v >= 50:
			var w_lbl: Label = Label.new()
			w_lbl.text = "⚠흔들림%d" % shake_v
			w_lbl.add_theme_font_override("font", _font_stat)
			w_lbl.add_theme_font_size_override("font_size", 7)
			w_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_RED)
			top_r.add_child(w_lbl)

		var info_lbl: Label = Label.new()
		info_lbl.text = "%s · %s" % [live_line, _lv_cond_text(p)]
		info_lbl.clip_text = true
		info_lbl.add_theme_font_override("font", _font_stat)
		info_lbl.add_theme_font_size_override("font_size", 7)
		info_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_MUTED)
		mid_v.add_child(info_lbl)

		mid_v.add_child(_make_stamina_bar(stam))

		var sel_btn: Button = Button.new()
		sel_btn.text = "선택됨" if is_sel else "선택"
		sel_btn.theme_type_variation = &"TabActive" if is_sel else &"Button"
		InputHandler.ensure_touch_target(sel_btn, 44.0, 24.0)
		sel_btn.add_theme_font_override("font", _font_bold)
		sel_btn.add_theme_font_size_override("font_size", 8)
		var slot_idx: int = i
		sel_btn.pressed.connect(func() -> void:
			_selected_sub_slot = slot_idx
			_refresh_sub_drawer()
		)
		row.add_child(sel_btn)

	for bid in rot.bench_ids:
		var bp: Dictionary = e.players_db.get(bid, {}) as Dictionary
		var pos_str: String = str(bp.get("pos", "OH"))
		var is_lib: bool = (bid == rot.libero_id)  # 무제한 교체는 지정 리베로만 (19.3.2)
		var lib_front_blocked: bool = (pos_str == "L" and _selected_sub_slot in [0, 1, 2, 3])  # 리베로 서브·전위 금지
		var is_same_pos: bool = (pos_str == sel_pos and sel_pos != "")
		var b_stam: float = float(bp.get("stamina", 100.0))
		var b_traits: Array = bp.get("traits", []) as Array
		var has_op: bool = ("onepoint_server" in b_traits) or ("trait_onepoint_server" in b_traits)
		var reentry_check: Dictionary = {"ok": true, "reason": "", "tag": "", "is_reentry": false}
		if not _return_to_intermission:
			reentry_check = rot.can_substitute_one_to_one(e.players_db, _selected_sub_slot, bid)
		var reentry_blocked: bool = not bool(reentry_check.get("ok", true))
		var reentry_tag: String = str(reentry_check.get("tag", ""))
		var is_reentry_ok: bool = bool(reentry_check.get("is_reentry", false))
		var blocked: bool = lib_front_blocked or reentry_blocked or (not _return_to_intermission and not is_lib and rot.subs_used_this_set >= rot.max_subs_per_set)

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var card_bd: Color = LockerHubFormatter.COL_GREEN if is_same_pos else LockerHubFormatter.COL_OUTLINE
		card.add_theme_stylebox_override("panel", _make_sub_card_style(false, card_bd))
		_sub_bench_vbox.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		card.add_child(row)

		var b_portrait: SdPortrait = SdPortrait.new(24.0)
		b_portrait.show_bg = false
		b_portrait.configure_player(bp, false, "idle")
		b_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var click_bid: String = bid
		b_portrait.portrait_clicked.connect(func(d: Dictionary) -> void: _open_sub_detail(click_bid, d, e))
		row.add_child(b_portrait)

		var mid_v: VBoxContainer = VBoxContainer.new()
		mid_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid_v.add_theme_constant_override("separation", 0)
		row.add_child(mid_v)

		var top_r: HBoxContainer = HBoxContainer.new()
		top_r.add_theme_constant_override("separation", 4)
		mid_v.add_child(top_r)

		var n_lbl: Label = Label.new()
		n_lbl.text = "[%s] %s" % [pos_str, str(bp.get("name", bid))]
		n_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n_lbl.clip_text = true
		n_lbl.add_theme_font_override("font", _font_bold)
		n_lbl.add_theme_font_size_override("font_size", 8)
		n_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
		top_r.add_child(n_lbl)

		if is_same_pos:
			var sp_lbl: Label = Label.new()
			sp_lbl.text = "✓동일"
			sp_lbl.add_theme_font_override("font", _font_bold)
			sp_lbl.add_theme_font_size_override("font_size", 7)
			sp_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_GREEN)
			top_r.add_child(sp_lbl)
		if lib_front_blocked:
			var lib_lbl: Label = Label.new()
			lib_lbl.text = "후위만"
			lib_lbl.add_theme_font_override("font", _font_bold)
			lib_lbl.add_theme_font_size_override("font_size", 7)
			lib_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_RED)
			top_r.add_child(lib_lbl)
		if is_lib:
			var lib_lbl: Label = Label.new()
			lib_lbl.text = "∞무제한"
			lib_lbl.add_theme_font_override("font", _font_bold)
			lib_lbl.add_theme_font_size_override("font_size", 7)
			lib_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_CYAN)
			top_r.add_child(lib_lbl)
		if has_op:
			var op_lbl: Label = Label.new()
			op_lbl.text = "⚡원포인트"
			op_lbl.add_theme_font_override("font", _font_bold)
			op_lbl.add_theme_font_size_override("font_size", 7)
			op_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_GOLD)
			top_r.add_child(op_lbl)
		if is_reentry_ok:
			var re_ok_lbl: Label = Label.new()
			re_ok_lbl.text = "↩복귀"
			re_ok_lbl.add_theme_font_override("font", _font_bold)
			re_ok_lbl.add_theme_font_size_override("font_size", 7)
			re_ok_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_CYAN)
			top_r.add_child(re_ok_lbl)
		elif reentry_blocked and reentry_tag != "" and reentry_tag != "한도초과":
			var re_blk_lbl: Label = Label.new()
			re_blk_lbl.text = "⛔%s" % reentry_tag
			re_blk_lbl.add_theme_font_override("font", _font_bold)
			re_blk_lbl.add_theme_font_size_override("font_size", 7)
			re_blk_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_RED)
			top_r.add_child(re_blk_lbl)

		var d_stam: int = roundi(b_stam - sel_stam)
		var key_lbl: String = "공격"
		var b_key_val: int = roundi(e.get_effective_stat(bid, "pwr"))
		var d_key_val: int = b_key_val - sel_pwr
		if sel_pos == "S":
			key_lbl = "토스"
			b_key_val = roundi(e.get_effective_stat(bid, "set"))
			d_key_val = b_key_val - sel_set
		elif sel_pos == "MB":
			key_lbl = "블록"
			b_key_val = roundi(e.get_effective_stat(bid, "blk"))
			d_key_val = b_key_val - sel_blk
		elif sel_pos == "L":
			key_lbl = "수비"
			b_key_val = roundi(e.get_effective_stat(bid, "rcv"))
			d_key_val = b_key_val - sel_rcv

		var cmp_row: HBoxContainer = HBoxContainer.new()
		cmp_row.add_theme_constant_override("separation", 8)
		mid_v.add_child(cmp_row)

		var stam_cmp: Label = Label.new()
		stam_cmp.text = "%s (%s)" % [_lv_cond_text(bp), _fmt_stat_delta(d_stam)]
		stam_cmp.add_theme_font_override("font", _font_bold)
		stam_cmp.add_theme_font_size_override("font_size", 8)
		stam_cmp.add_theme_color_override("font_color", LockerHubFormatter.COL_GREEN if d_stam > 0 else (LockerHubFormatter.COL_RED if d_stam < 0 else LockerHubFormatter.COL_MUTED))
		cmp_row.add_child(stam_cmp)

		var key_cmp: Label = Label.new()
		key_cmp.text = "%s %d (%s)" % [key_lbl, b_key_val, _fmt_stat_delta(d_key_val)]
		key_cmp.add_theme_font_override("font", _font_bold)
		key_cmp.add_theme_font_size_override("font_size", 8)
		key_cmp.add_theme_color_override("font_color", LockerHubFormatter.COL_GREEN if d_key_val > 0 else (LockerHubFormatter.COL_RED if d_key_val < 0 else LockerHubFormatter.COL_MUTED))
		cmp_row.add_child(key_cmp)

		mid_v.add_child(_make_stamina_bar(b_stam))

		var in_btn: Button = Button.new()
		in_btn.text = "복귀" if is_reentry_ok else "투입"
		in_btn.theme_type_variation = &"ConfirmButton" if not blocked else &"SubtleButton"
		if reentry_blocked:
			in_btn.tooltip_text = str(reentry_check.get("reason", ""))
		InputHandler.ensure_touch_target(in_btn, 44.0, 24.0)
		in_btn.add_theme_font_override("font", _font_bold)
		in_btn.add_theme_font_size_override("font_size", 8)
		in_btn.disabled = blocked
		var bench_pid: String = bid
		var bench_is_designated_libero: bool = is_lib
		in_btn.pressed.connect(func() -> void:
			var subs_before: int = rot.subs_used_this_set
			var res: Dictionary = (
				rot.swap_intermission_lineup(e.players_db, _selected_sub_slot, bench_pid)
				if _return_to_intermission
				else rot.substitute_one_to_one(e.players_db, _selected_sub_slot, bench_pid)
			)
			var msg_txt: String = str(res.get("message", ""))
			_ticker_label.text = msg_txt
			if bool(res.get("ok", false)):
				if not _return_to_intermission and not bench_is_designated_libero and rot.subs_used_this_set == subs_before:
					rot.subs_used_this_set = subs_before + 1  # 벤치 L 등 미차감된 일반 교체 보정
				_play_sfx("play_click")
				court_renderer.trigger_cutin("SUBSTITUTION!", msg_txt, Color("#10B981"), 0.85)
				court_renderer.trigger_coach_callout("선수 교체 투입! 분위기 바꿔보자!", "shout", 1.7)
			_refresh_tactic_buttons()
			_refresh_sub_drawer()
			court_renderer.queue_redraw()
			if bool(res.get("ok", false)) and not _return_to_intermission:
				_sub_locked_until_rally = true  # 교체 연속 요청 금지(15.2)
				_close_overlays()
		)
		row.add_child(in_btn)


func _close_overlays() -> void:
	if _to_seq_active:
		if _to_seq_stage == "gather":
			_skip_timeout_gather_to_modal()
		elif _to_seq_stage == "modal":
			_on_timeout_cancel_pressed()
		return
	if _sub_drawer.visible and _return_to_intermission:
		_sub_drawer.visible = false
		_return_to_intermission = false
		_intermission_panel.visible = true
		return
	var was_any_open: bool = _timeout_popup.visible or _sub_drawer.visible or _intermission_panel.visible
	_timeout_popup.visible = false
	court_renderer.set_timeout_mode(false)
	_sub_drawer.visible = false
	_intermission_panel.visible = false
	_return_to_intermission = false
	if _detail_modal.visible:
		_detail_modal.close()
	input_handler.overlay_open = false
	if was_any_open and not _was_paused_before_modal:
		_set_match_speed(_last_speed)


func _open_set_intermission(finished_set_num: int, winner: String) -> void:
	_dismiss_coach_advice()
	_was_paused_before_modal = false
	_set_match_speed(0.0)
	input_handler.overlay_open = true
	_timeout_popup.visible = false
	_sub_drawer.visible = false

	var sum: Dictionary = director.engine.get_last_set_summary()
	var win_name: String = _home_club_name if winner == "home" else _away_club_name
	_interm_title_lbl.text = "제 %d세트 종료 — %s 세트 승리 (%d : %d)" % [
		finished_set_num, win_name, int(sum.get("home_score", 0)), int(sum.get("away_score", 0))
	]
	_interm_stats_lbl.text = "공격성공률  %s %d%%  vs  %d%% %s\n리시브효율  %d%% vs %d%%  |  블로킹  %d vs %d" % [
		_home_club_name, int(sum.get("home_atk_pct", 0)), int(sum.get("away_atk_pct", 0)), _away_club_name,
		int(sum.get("home_rcv_pct", 0)), int(sum.get("away_rcv_pct", 0)),
		int(sum.get("home_blk", 0)), int(sum.get("away_blk", 0))
	]
	_interm_mvp_lbl.text = "★ 세트 수훈 선수(홈): %s (%d득점)" % [str(sum.get("mvp_name", "-")), int(sum.get("mvp_pts", 0))]
	var a_rcv: int = int(sum.get("away_rcv_pct", 0))
	var h_rcv: int = int(sum.get("home_rcv_pct", 0))
	var a_blk: int = int(sum.get("away_blk", 0))
	var h_blk: int = int(sum.get("home_blk", 0))
	if a_rcv < 60:
		_interm_tip_lbl.text = "💡 전술 팁: 상대 리시브(%d%%) 흔들림 → [강서브/목적타] 유지 유효" % a_rcv
	elif h_rcv < 55:
		_interm_tip_lbl.text = "💡 전술 팁: 아군 리시브(%d%%) 불안 → 수비형 교체·리시브 보강 권장" % h_rcv
	elif a_blk >= h_blk + 2:
		_interm_tip_lbl.text = "💡 전술 팁: 상대 블로킹(%d개) 우세 → 공격 코스 변경 권장" % a_blk
	else:
		_interm_tip_lbl.text = "💡 전술 팁: 접전 양상 → 주전 체력 확인 후 원포인트 서버/더블스위치 활용"
	_interm_next_btn.text = "제 %d세트 시작 ▶" % (finished_set_num + 1)
	_refresh_intermission_tactics()
	_intermission_panel.visible = true


func _refresh_intermission_tactics() -> void:
	var t: Dictionary = director.engine.tactics
	var labels: Dictionary = {
		"auto": "자동", "power": "강서브", "target": "목적타",
		"cross": "크로스", "straight": "스트레이트",
		"commit": "선점", "delay": "지연"
	}
	var srv_k: String = str(t.get("serve", "auto"))
	var atk_k: String = str(t.get("attack", "auto"))
	var blk_k: String = str(t.get("block", "auto"))
	_interm_serve_btn.text = "서브: %s" % str(labels.get(srv_k, "자동"))
	_interm_atk_btn.text = "공격: %s" % str(labels.get(atk_k, "자동"))
	_interm_blk_btn.text = "블록: %s" % str(labels.get(blk_k, "자동"))
	_interm_serve_btn.theme_type_variation = &"TabActive" if srv_k != "auto" else &"Button"
	_interm_atk_btn.theme_type_variation = &"TabActive" if atk_k != "auto" else &"Button"
	_interm_blk_btn.theme_type_variation = &"TabActive" if blk_k != "auto" else &"Button"


func _on_intermission_resume() -> void:
	_play_sfx("play_whistle")
	_intermission_panel.visible = false
	_return_to_intermission = false
	input_handler.overlay_open = false
	var next_sub: String = "%s  vs  %s" % [_home_club_name, _away_club_name]
	court_renderer.start_opening_ready_beat(0.9, director.engine.set_num, next_sub, false)
	director._elapsed_timer = maxf(0.0, director.rally_interval_sec - 0.10)
	_ticker_label.text = "제 %d세트 개시! 양 팀 서브 대기..." % director.engine.set_num
	_set_match_speed(_last_speed if _last_speed > 0.0 else 1.0)


func _set_match_speed(spd: float) -> void:
	if _to_seq_active:
		if spd <= 0.0:
			_was_paused_before_modal = true
		else:
			_was_paused_before_modal = false
			_to_seq_saved_speed = spd
			_last_speed = spd
		return
	if spd <= 0.0:
		_is_paused = true
		director.set_speed(0.0)
		court_renderer.set_playback_speed(0.0)
	else:
		_is_paused = false
		_paused_by_advice = false
		_last_speed = spd
		director.set_speed(spd)
		court_renderer.set_playback_speed(spd)
	_refresh_speed_buttons()


func _toggle_pause() -> void:
	if _is_paused:
		_paused_by_advice = false
		_set_match_speed(_last_speed)
	else:
		_paused_by_advice = false
		_set_match_speed(0.0)


func _toggle_auto_pause() -> void:
	_play_sfx("play_click")
	_auto_pause_on_advice = not _auto_pause_on_advice
	_auto_pause_btn.text = "자동정지:%s" % ("ON" if _auto_pause_on_advice else "OFF")
	ThemePreset.apply_header_button_theme(_auto_pause_btn, preset, _auto_pause_on_advice, Color("#0284C7"))


func _on_mute_toggled() -> void:
	var sm: Object = get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.call("toggle_mute")
		if not bool(sm.call("is_muted")):
			sm.call("play_click")
	_refresh_mute_button()


func _refresh_mute_button() -> void:
	var sm: Object = get_node_or_null("/root/SoundManager")
	var is_m: bool = bool(sm.call("is_muted")) if sm != null else false
	_mute_btn.text = "음소거" if is_m else "소리"
	ThemePreset.apply_header_button_theme(_mute_btn, preset, is_m, Color("#DC2626"))


func _play_sfx(method_name: String, arg: Variant = null) -> void:
	var sm: Object = get_node_or_null("/root/SoundManager")
	if sm == null or not sm.has_method(method_name):
		return
	if arg != null:
		sm.call(method_name, arg)
	else:
		sm.call(method_name)


func _cycle_tactic(key: String) -> void:
	_play_sfx("play_click")
	var options: Dictionary = {
		"serve": ["auto", "target", "power"],
		"attack": ["auto", "cross", "straight"],
		"block": ["auto", "commit", "delay"]
	}
	var list: Array = options.get(key, ["auto"]) as Array
	var cur: String = str(director.engine.tactics.get(key, "auto"))
	var idx: int = list.find(cur)
	var next_val: String = str(list[(idx + 1) % list.size()])
	director.engine.tactics[key] = next_val
	var shout_labels: Dictionary = {
		"serve": {
			"auto": "서브 자율 배분! 코스 섞어!",
			"target": "리시버 빈틈 노려! 목적타 서브!",
			"power": "풀스윙 강서브로 흔들어!"
		},
		"attack": {
			"auto": "세터 판단대로 자유롭게!",
			"cross": "수비 빈자리! 크로스 강타!",
			"straight": "블로킹 옆 뚫어! 스트레이트!"
		},
		"block": {
			"auto": "표준 2인 블로킹 맞춰!",
			"commit": "상대 속공 먼저 따라붙어!",
			"delay": "공 보고 뛰어! 리딩 블로킹!"
		}
	}
	var shout_txt: String = str((shout_labels.get(key, {}) as Dictionary).get(next_val, "전술 변경!"))
	court_renderer.trigger_coach_callout(shout_txt, "shout", 1.7)
	_refresh_tactic_buttons()
	court_renderer.queue_redraw()


func _on_double_switch_pressed() -> void:
	_play_sfx("play_click")
	var res: Dictionary = director.engine.home_rot.toggle_double_switch(director.engine.players_db)
	var msg_txt: String = str(res.get("message", ""))
	_ticker_label.text = msg_txt
	if bool(res.get("ok", false)):
		court_renderer.trigger_cutin("DOUBLE SWITCH!", msg_txt, Color("#38BDF8"), 0.85)
		court_renderer.trigger_coach_callout("더블 스위치 가동! 전위 공격 강화!", "shout", 1.8)
	_refresh_tactic_buttons()
	court_renderer.queue_redraw()


func _refresh_scoreboard(use_renderer_display: bool = false) -> void:
	var e: MatchEngine = director.engine
	var h_sc: int = court_renderer._disp_home_score if use_renderer_display else e.home_score
	var a_sc: int = court_renderer._disp_away_score if use_renderer_display else e.away_score
	var h_sets: int = court_renderer._disp_home_sets if use_renderer_display else e.home_sets
	var a_sets: int = court_renderer._disp_away_sets if use_renderer_display else e.away_sets
	var s_num: int = court_renderer._disp_set_num if use_renderer_display else e.set_num
	if not use_renderer_display:
		court_renderer.sync_scoreboard(h_sc, a_sc, h_sets, a_sets, s_num)
	_home_name_lbl.text = _home_club_name
	_away_name_lbl.text = _away_club_name
	_home_sets_lbl.text = _make_set_dots(h_sets)
	_away_sets_lbl.text = _make_set_dots(a_sets)
	_home_score_lbl.text = "%02d" % h_sc
	_away_score_lbl.text = "%02d" % a_sc
	_home_serve_dot.text = "●" if e.serving_team == "home" else " "
	_away_serve_dot.text = "●" if e.serving_team == "away" else " "
	_set_label.text = "SET %d" % s_num
	_serve_label.text = "◀ 서브" if e.serving_team == "home" else "서브 ▶"
	_score_label.text = "%02d : %02d" % [h_sc, a_sc]
	var r_left: int = int(e.home_timeout_buff.get("rallies_left", 0))
	var a_r_left: int = int(e.away_timeout_buff.get("rallies_left", 0))
	var h_used: int = 6 - e.home_rot.get_remaining_subs()
	var a_used: int = 6 - e.away_rot.get_remaining_subs()
	_home_meta_lbl.text = "T%s %d/6" % [_make_to_dots(e.home_timeouts), h_used]
	_away_meta_lbl.text = "T%s %d/6%s" % [_make_to_dots(e.away_timeouts), a_used, " ★" if a_r_left > 0 else ""]
	_buff_badge_lbl.visible = r_left > 0
	if r_left > 0:
		_buff_badge_lbl.text = "버프 %dR" % r_left


func _make_to_dots(left: int) -> String:
	var out: String = ""
	for i in range(2):
		out += "●" if i < left else "○"
	return out


func _make_set_dots(won: int) -> String:
	var out: String = ""
	for i in range(3):
		out += "●" if i < won else "○"
	return out


func _start_career_match(gs: Object) -> void:
	_is_career_mode = true
	var state: Dictionary = gs.get("current_state") as Dictionary
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator

	_home_club_name = str(club.get("club_name", "와일드카드 VC"))
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	if str(meta.get("phase", "regular")) == "playoff":
		var po_m: Dictionary = sim.get_active_playoff_player_match(state)
		if not po_m.is_empty():
			_is_playoff_match = true
			_playoff_round_key = str(po_m.get("round_key", ""))
			_playoff_round_label = str(po_m.get("round_label", "포스트시즌"))
			_schedule_match = po_m
			_opp_id = str(po_m.get("opp_id", ""))
			_ticker_label.text = "🏆 %s — 단판 승부!" % _playoff_round_label
	if not _is_playoff_match:
		_schedule_match = gs.call("get_current_week_match") as Dictionary
		_opp_id = str(gs.call("get_current_week_opponent_id"))
	var opp: Dictionary = gs.call("get_opponent_club_dict", _opp_id) as Dictionary
	_away_club_name = str(opp.get("name", "상대 구단"))

	while sim.get_available_roster_count(state) < 7:
		sim.call_up_youth_trainee(state, "OH")

	var p_players: Dictionary = roster.get("players", {}) as Dictionary
	var starters: Array = (roster.get("starter_ids", []) as Array).duplicate()
	var libero_id: String = str(roster.get("libero_id", ""))
	var bench: Array = (roster.get("bench_ids", []) as Array).duplicate()
	var healthy_bench: Array[String] = []
	for b_var in bench:
		var bid: String = str(b_var)
		if int((p_players.get(bid, {}) as Dictionary).get("unavailable_matches", 0)) <= 0:
			healthy_bench.append(bid)
	for i in range(starters.size()):
		var sid: String = str(starters[i])
		if int((p_players.get(sid, {}) as Dictionary).get("unavailable_matches", 0)) > 0 and not healthy_bench.is_empty():
			var rep_id: String = str(healthy_bench.pop_front())
			starters[i] = rep_id
			bench.erase(rep_id)
			bench.append(sid)
	if libero_id != "" and int((p_players.get(libero_id, {}) as Dictionary).get("unavailable_matches", 0)) > 0:
		libero_id = ""

	var combined_db: Dictionary = {}
	for k in p_players.keys():
		combined_db[k] = (p_players[k] as Dictionary).duplicate(true)
	var o_players: Dictionary = opp.get("players", {}) as Dictionary
	for k in o_players.keys():
		combined_db[k] = (o_players[k] as Dictionary).duplicate(true)

	var buff_id: String = str(club.get("active_match_buff_id", ""))
	if buff_id != "":
		for pid_var in p_players.keys():
			var st: Dictionary = (combined_db[pid_var] as Dictionary).get("stats", {}) as Dictionary
			if buff_id == "buff_offense":
				st["pwr"] = int(st.get("pwr", 70)) + 2
			elif buff_id == "buff_defense":
				st["rcv"] = int(st.get("rcv", 70)) + 2
			elif buff_id == "buff_serve_target":
				st["srv"] = int(st.get("srv", 70)) + 2

	# P1 #5: 해금 플레이북 및 수석코치 등급을 MatchEngine에 전달
	var tactics_cfg: Dictionary = state.get("tactics_and_playbook", {}) as Dictionary
	var unlocked_pbs: Array = (tactics_cfg.get("unlocked_playbooks", ["pb_quick_a", "pb_open_basic"]) as Array).duplicate()
	var coaches_d: Dictionary = state.get("coaches", (state.get("club_status", {}) as Dictionary).get("coaches", {})) as Dictionary
	if coaches_d.is_empty():
		coaches_d = (roster.get("coaches", {}) as Dictionary)
	var head_coach_obj: Variant = coaches_d.get("head", null)
	var head_grade: String = str((head_coach_obj as Dictionary).get("grade", "")) if head_coach_obj is Dictionary else ""
	var off_coach_obj: Variant = coaches_d.get("offense", null)
	if off_coach_obj is Dictionary:
		var ul_pb: String = str((off_coach_obj as Dictionary).get("unlock_playbook_id", ""))
		if ul_pb != "" and not unlocked_pbs.has(ul_pb):
			unlocked_pbs.append(ul_pb)
	director.engine.unlocked_playbooks["home"] = unlocked_pbs
	director.engine.head_coach_grade["home"] = head_grade

	director.engine.setup_match(
		combined_db,
		starters, libero_id, bench,
		opp.get("starter_ids", []), str(opp.get("libero_id", "")), opp.get("bench_ids", []),
		"random"
	)
	var opp_tier: String = str(opp.get("ai_tier", "mid"))
	var opp_style: String = str(opp.get("coach_style", ""))
	director.engine.set_team_profile("home", "mid", "balanced", _home_club_name)
	director.engine.set_team_profile("away", opp_tier, opp_style, _away_club_name)
	director.reset_advice_state()
	var us_spd: float = clampf(float((gs.get("user_settings") as Dictionary).get("match_speed", 1.0)), 0.5, 4.0)
	_last_speed = us_spd
	director.set_speed(us_spd)
	court_renderer.set_playback_speed(us_spd)
	_refresh_speed_buttons()


func _on_skip_match_pressed() -> void:
	if director.engine.is_match_over:
		return
	if _to_seq_active:
		_abort_timeout_sequence()
	_pending_away_timeout.clear()
	director.set_speed(0.0)
	court_renderer.set_playback_speed(0.0)
	court_renderer.flush_choreography()
	director.engine.simulate_full_match_headless()


func _record_career_match_result_and_exit(player_sets: int, opp_sets: int, player_won: bool) -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var sched_home: String = str(_schedule_match.get("home_id", "home"))
	var sched_away: String = str(_schedule_match.get("away_id", _opp_id))
	var h_sets_val: int = player_sets if sched_home == "home" else opp_sets
	var a_sets_val: int = opp_sets if sched_home == "home" else player_sets

	var e: MatchEngine = director.engine
	var box_home: Array[Dictionary] = []
	var box_away: Array[Dictionary] = []
	var best_away: Dictionary = {}
	var best_away_score: float = -1.0
	var team_h: Dictionary = {"pts": 0, "atk_att": 0, "atk_kill": 0, "atk_err": 0, "rcv_att": 0, "rcv_good": 0, "rcv_err": 0, "blk": 0, "srv_ace": 0, "srv_err": 0, "dig_ok": 0}
	var team_a: Dictionary = {"pts": 0, "atk_att": 0, "atk_kill": 0, "atk_err": 0, "rcv_att": 0, "rcv_good": 0, "rcv_err": 0, "blk": 0, "srv_ace": 0, "srv_err": 0, "dig_ok": 0}
	for pid_var in e.player_match_stats.keys():
		var pid: String = str(pid_var)
		var pd: Dictionary = e.players_db.get(pid, {}) as Dictionary
		var row_raw: Dictionary = e.player_match_stats[pid_var] as Dictionary
		var pts: int = int(row_raw.get("pts", 0))
		var atk_att: int = int(row_raw.get("atk_att", 0))
		var atk_kill: int = int(row_raw.get("atk_kill", 0))
		var atk_err: int = int(row_raw.get("atk_err", 0))
		var rcv_att: int = int(row_raw.get("rcv_att", 0))
		var rcv_good: int = int(row_raw.get("rcv_good", 0))
		var rcv_err: int = int(row_raw.get("rcv_err", 0))
		var blk_v: int = int(row_raw.get("blk", 0))
		var ace_v: int = int(row_raw.get("srv_ace", 0))
		var srv_err: int = int(row_raw.get("srv_err", 0))
		var dig_v: int = int(row_raw.get("dig_ok", 0))
		var ast_v: int = int(row_raw.get("ast", 0))
		var is_away_p: bool = not (e.home_rot.starter_ids.has(pid) or e.home_rot.libero_id == pid or e.home_rot.bench_ids.has(pid))
		var t_acc: Dictionary = team_a if is_away_p else team_h
		t_acc["pts"] = int(t_acc["pts"]) + pts
		t_acc["atk_att"] = int(t_acc["atk_att"]) + atk_att
		t_acc["atk_kill"] = int(t_acc["atk_kill"]) + atk_kill
		t_acc["atk_err"] = int(t_acc["atk_err"]) + atk_err
		t_acc["rcv_att"] = int(t_acc["rcv_att"]) + rcv_att
		t_acc["rcv_good"] = int(t_acc["rcv_good"]) + rcv_good
		t_acc["rcv_err"] = int(t_acc["rcv_err"]) + rcv_err
		t_acc["blk"] = int(t_acc["blk"]) + blk_v
		t_acc["srv_ace"] = int(t_acc["srv_ace"]) + ace_v
		t_acc["srv_err"] = int(t_acc["srv_err"]) + srv_err
		t_acc["dig_ok"] = int(t_acc["dig_ok"]) + dig_v
		var entry: Dictionary = {
			"id": pid,
			"name": str(pd.get("name", pid)),
			"pos": str(pd.get("pos", "OH")),
			"pts": pts,
			"atk_att": atk_att,
			"atk_kill": atk_kill,
			"atk_err": atk_err,
			"atk_pct": roundi(float(atk_kill) / float(maxi(1, atk_att)) * 100.0) if atk_att > 0 else 0,
			"rcv_att": rcv_att,
			"rcv_good": rcv_good,
			"rcv_err": rcv_err,
			"rcv_pct": roundi(float(rcv_good) / float(maxi(1, rcv_att)) * 100.0) if rcv_att > 0 else 0,
			"blk": blk_v,
			"srv_ace": ace_v,
			"srv_err": srv_err,
			"err": atk_err + rcv_err + srv_err,
			"dig_ok": dig_v,
			"ast": ast_v,
			"is_away": is_away_p,
			"player_data": pd.duplicate(true)
		}
		if not is_away_p:
			box_home.append(entry)
		else:
			box_away.append(entry)
			var a_sc: float = float(pts) + float(blk_v + ace_v) * 0.5
			if a_sc > best_away_score:
				best_away_score = a_sc
				best_away = entry

	for t_dict in [team_h, team_a]:
		var aa: int = int(t_dict["atk_att"])
		var ra: int = int(t_dict["rcv_att"])
		t_dict["atk_pct"] = roundi(float(int(t_dict["atk_kill"])) / float(maxi(1, aa)) * 100.0) if aa > 0 else 0
		t_dict["rcv_pct"] = roundi(float(int(t_dict["rcv_good"])) / float(maxi(1, ra)) * 100.0) if ra > 0 else 0
		t_dict["total_err"] = int(t_dict["atk_err"]) + int(t_dict["rcv_err"]) + int(t_dict["srv_err"])

	box_home.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa: int = int(a.get("pts", 0)) * 10 + int(a.get("blk", 0)) + int(a.get("srv_ace", 0)) + int(a.get("dig_ok", 0))
		var sb: int = int(b.get("pts", 0)) * 10 + int(b.get("blk", 0)) + int(b.get("srv_ace", 0)) + int(b.get("dig_ok", 0))
		return sa > sb
	)
	var mvp_p: Dictionary = box_home[0] if (player_won and not box_home.is_empty()) else (best_away if not best_away.is_empty() else (box_home[0] if not box_home.is_empty() else {}))

	# 실전 경기 후 선수 체력(stamina)을 로스터에 반영 (소프트락 방지: 최저 55.0)
	var st_cur: Dictionary = gs.get("current_state") as Dictionary
	var r_cur: Dictionary = st_cur.get("roster_management", {}) as Dictionary
	var p_cur: Dictionary = r_cur.get("players", {}) as Dictionary
	for pid_st_var in p_cur.keys():
		var pid_st: String = str(pid_st_var)
		if director.engine.players_db.has(pid_st):
			var p_dst: Dictionary = p_cur[pid_st_var] as Dictionary
			var p_src: Dictionary = director.engine.players_db[pid_st] as Dictionary
			if p_src.has("stamina"):
				p_dst["stamina"] = clampf(float(p_src.get("stamina", p_dst.get("stamina", 100.0))), 55.0, 100.0)
			if p_src.has("traits"):
				p_dst["traits"] = (p_src.get("traits", []) as Array).duplicate()
			if p_src.has("clutch_plays_accum"):
				p_dst["clutch_plays_accum"] = int(p_src.get("clutch_plays_accum", 0))
			p_cur[pid_st_var] = p_dst

	gs.set("last_match_result", {
		"ok": true,
		"round": int(gs.call("get_week")),
		"home_id": sched_home,
		"away_id": sched_away,
		"home_sets": h_sets_val,
		"away_sets": a_sets_val,
		"player_sets": player_sets,
		"opp_sets": opp_sets,
		"opp_name": _away_club_name,
		"winner_club_id": "home" if player_won else _opp_id,
		"player_won": player_won,
		"was_five_set": (player_sets + opp_sets == 5),
		"set_history": director.engine.set_history.duplicate(true),
		"boxscore_home": box_home,
		"boxscore_away": box_away,
		"opp_id": _opp_id,
		"team_stats_home": team_h,
		"team_stats_away": team_a,
		"mvp_player": mvp_p,
		"growth_signals_player": director.engine.get_growth_signals().get("home", {}),
		"growth_signals_opp": director.engine.get_growth_signals().get("away", {}),
		"is_playoff": _is_playoff_match,
		"playoff_round_key": _playoff_round_key,
		"playoff_round_label": _playoff_round_label,
		"settled": false
	})
	gs.call("advance_ux_step", 1)
	get_tree().call_deferred("change_scene_to_file", "res://ui/Views/PostMatchView.tscn")


func _refresh_tactic_buttons() -> void:
	var t: Dictionary = director.engine.tactics
	var labels: Dictionary = {
		"auto": "자동", "power": "강서브", "target": "목적타",
		"cross": "크로스", "straight": "스트레이트",
		"commit": "선점", "delay": "지연"
	}
	var mob: bool = _is_mobile_ui()
	var srv_k: String = str(t.get("serve", "auto"))
	var atk_k: String = str(t.get("attack", "auto"))
	var blk_k: String = str(t.get("block", "auto"))
	_btn_serve.text = ("  %s:%s" % ["서브" if mob else "[Q]서브", str(labels.get(srv_k, "자동"))])
	_btn_attack.text = ("  %s:%s" % ["공격" if mob else "[W]공격", str(labels.get(atk_k, "자동"))])
	_btn_block.text = ("  %s:%s" % ["블록" if mob else "[E]블록", str(labels.get(blk_k, "자동"))])
	_btn_serve.theme_type_variation = &"TabActive" if srv_k != "auto" else &"Button"
	_btn_attack.theme_type_variation = &"TabActive" if atk_k != "auto" else &"Button"
	_btn_block.theme_type_variation = &"TabActive" if blk_k != "auto" else &"Button"
	_update_tactic_led(_btn_serve, srv_k == "auto")
	_update_tactic_led(_btn_attack, atk_k == "auto")
	_update_tactic_led(_btn_block, blk_k == "auto")

	_btn_timeout.text = "작전타임(%d)" % director.engine.home_timeouts
	_btn_timeout.disabled = (director.engine.home_timeouts <= 0)
	var urgent_to: bool = (director.engine.home_timeouts > 0 and director.engine.away_streak >= 3)
	_btn_timeout.theme_type_variation = &"TabActive" if urgent_to else &"Button"

	var rot: RotationManager = director.engine.home_rot
	var ds_eval: Dictionary = rot.evaluate_double_switch_state(director.engine.players_db)
	var ds_mode: String = str(ds_eval.get("mode", "ACTIVATE"))
	var ds_tag: String = "주전복귀" if ds_mode == "REVERSE" else "더블스위치"
	_btn_ds.text = "%s(%d/6)" % [ds_tag, rot.subs_used_this_set]
	_btn_ds.disabled = not bool(ds_eval.get("enabled", false))
	_btn_ds.tooltip_text = str(ds_eval.get("tooltip", ""))
	var ds_smart_highlight: bool = (
		bool(ds_eval.get("recommend_now", false))
		and maxi(director.engine.home_score, director.engine.away_score) >= 14
		and absi(director.engine.home_score - director.engine.away_score) <= 3
		and rot.get_remaining_subs() >= 4
	)
	var ds_highlight: bool = rot.is_double_switched or ds_smart_highlight
	_btn_ds.theme_type_variation = &"PrimaryCTA" if ds_highlight else &"Button"
	_btn_sub.theme_type_variation = &"Button"


func _update_tactic_led(btn: Button, is_auto: bool) -> void:
	var led: Panel = btn.get_node_or_null("StatusLed") as Panel
	if led == null:
		return
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = LockerHubFormatter.COL_GREEN if is_auto else Color("#F9691A")
	sb.border_color = LockerHubFormatter.COL_OUTLINE
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	led.add_theme_stylebox_override("panel", sb)


func _refresh_speed_buttons() -> void:
	var active_key: String = "pause" if _is_paused else ("%dx" % int(_last_speed))
	for k_var in _speed_buttons.keys():
		var k: String = str(k_var)
		ThemePreset.apply_segment_button_theme(_speed_buttons[k] as Button, preset, k == active_key, Color("#0284C7"), true)


func _style_button(btn: Button, is_active: bool, use_pixel: bool = false) -> void:
	ThemePreset.apply_button_theme(btn, preset, is_active, false, use_pixel)


func _get_capture_arg() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-matchview="):
			return arg.trim_prefix("--capture-matchview=")
	return ""


func _run_matchview_capture(capture_dir: String) -> void:
	seed(20261128)
	_set_match_speed(0.0)
	for _i in range(24):
		director.engine.simulate_single_rally()

	court_renderer.setup_showcase_freeze_frame(true)
	_refresh_scoreboard()
	_refresh_tactic_buttons()
	_ticker_label.text = "카밀라·나리사 쌍포 스파이크! (서울 썬더킥스 vs 수원 스카이라인즈)"
	_show_coach_advice("🛡️ 블로킹 약점", "상대 전위에 윤다인 세터가 진입했습니다! [스트레이트]로 전환할까요?", "attack_straight")

	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img1: Image = get_viewport().get_texture().get_image()
	var p1: String = capture_dir.path_join("matchview_live.png")
	img1.save_png(p1)
	print("[MatchView] Captured -> %s" % p1)

	# 선수 클릭 인스펙터 열림 상태 캡처 (0.72 하한선 체감 확인)
	var a_court: Array[String] = director.engine.away_rot.get_active_court_ids(director.engine.players_db, false)
	if a_court.size() >= 5:
		var insp_pid: String = a_court[4]
		_inspected_pid = insp_pid
		court_renderer.set_selected_player(insp_pid)
		_populate_inspector(insp_pid, "away")
		_inspector_panel.visible = true

	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img2: Image = get_viewport().get_texture().get_image()
	var p2: String = capture_dir.path_join("matchview_inspector.png")
	img2.save_png(p2)
	print("[MatchView] Captured -> %s" % p2)

	get_tree().quit(0)
