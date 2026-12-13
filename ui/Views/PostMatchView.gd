extends Control

## ux_step 1 (경기 종료) -> ux_step 2 (경기 결과·수당/주급 정산 & 긴급지원) -> ux_step 3 (뉴스·경기 후 이벤트) -> ux_step 4 복귀 또는 비시즌 드래프트

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)

var _result_banner_lbl: Label = Label.new()
var _set_scores_lbl: Label = Label.new()
var _finance_lbl: Label = Label.new()
var _bailout_panel: PanelContainer = PanelContainer.new()
var _bailout_lbl: Label = Label.new()
var _news_lbl: Label = Label.new()
var _ai_matches_lbl: Label = Label.new()
var _next_btn: Button = Button.new()

var _event_modal: PanelContainer = PanelContainer.new()
var _event_title_lbl: Label = Label.new()
var _event_desc_lbl: Label = Label.new()
var _event_choices_vbox: VBoxContainer = VBoxContainer.new()
var _confetti: _ConfettiCanvas = null

var _settlement: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_active_career()
	_build_ui()
	_process_settlement_and_render()


func _ensure_active_career() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null and (gs.get("current_state") as Dictionary).is_empty():
		gs.call("new_career", "rebuild_dynasty", 1, "블루 스톰 VC")


func _build_ui() -> void:
	var stage: Control = ThemePreset.attach_responsive_stage(self, Color("#EAF4FF"))

	# 상단 브로드캐스트 결과 배너 (y: 8..68)
	var top_panel: PanelContainer = PanelContainer.new()
	top_panel.position = Vector2(8, 8)
	top_panel.size = Vector2(624, 60)
	top_panel.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#06B6D4")))
	stage.add_child(top_panel)

	var tv: VBoxContainer = VBoxContainer.new()
	tv.add_theme_constant_override("separation", 2)
	top_panel.add_child(tv)

	_result_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_banner_lbl.add_theme_font_override("font", ThemePreset.create_pixel_font(true))
	_result_banner_lbl.add_theme_font_size_override("font_size", 14)
	_result_banner_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	tv.add_child(_result_banner_lbl)

	_set_scores_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_scores_lbl.add_theme_font_override("font", _font_bold)
	_set_scores_lbl.add_theme_font_size_override("font_size", 9)
	_set_scores_lbl.add_theme_color_override("font_color", Color("#38BDF8"))
	tv.add_child(_set_scores_lbl)

	# 본문 2컬럼 (y: 74..306)
	var cols: HBoxContainer = HBoxContainer.new()
	cols.position = Vector2(8, 74)
	cols.size = Vector2(624, 232)
	cols.add_theme_constant_override("separation", 8)
	stage.add_child(cols)

	# 좌측: 수당·주급 정산 & 긴급 지원 알림
	var left_vbox: VBoxContainer = VBoxContainer.new()
	left_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vbox.add_theme_constant_override("separation", 6)
	cols.add_child(left_vbox)

	var fin_panel: PanelContainer = PanelContainer.new()
	fin_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fin_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	left_vbox.add_child(fin_panel)

	var fv: VBoxContainer = VBoxContainer.new()
	fv.add_theme_constant_override("separation", 4)
	fin_panel.add_child(fv)

	var f_title: Label = Label.new()
	f_title.text = "구단 재정 및 주급 정산 (Step 2)"
	f_title.add_theme_font_override("font", ThemePreset.create_pixel_font(true))
	f_title.add_theme_font_size_override("font_size", 10)
	f_title.add_theme_color_override("font_color", Color("#0284C7"))
	fv.add_child(f_title)

	_finance_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_finance_lbl.add_theme_font_override("font", _font_reg)
	_finance_lbl.add_theme_font_size_override("font_size", 9)
	_finance_lbl.add_theme_color_override("font_color", Color("#1E293B"))
	fv.add_child(_finance_lbl)

	_bailout_panel.visible = false
	_bailout_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset, Color("#FFF7EDF5"), Color("#F97316")))
	left_vbox.add_child(_bailout_panel)

	_bailout_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bailout_lbl.add_theme_font_override("font", _font_bold)
	_bailout_lbl.add_theme_font_size_override("font_size", 9)
	_bailout_lbl.add_theme_color_override("font_color", Color("#9A3412"))
	_bailout_panel.add_child(_bailout_lbl)

	# 우측: 1줄 스포츠 뉴스 + 타 구장 3경기 결과
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	cols.add_child(right_panel)

	var rv: VBoxContainer = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	right_panel.add_child(rv)

	var n_title: Label = Label.new()
	n_title.text = "1줄 스포츠 뉴스 & 타 구장 결과 (Step 3)"
	n_title.add_theme_font_override("font", ThemePreset.create_pixel_font(true))
	n_title.add_theme_font_size_override("font_size", 10)
	n_title.add_theme_color_override("font_color", Color("#B45309"))
	rv.add_child(n_title)

	_news_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_news_lbl.add_theme_font_override("font", _font_bold)
	_news_lbl.add_theme_font_size_override("font_size", 9)
	_news_lbl.add_theme_color_override("font_color", Color("#1E293B"))
	rv.add_child(_news_lbl)

	_ai_matches_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ai_matches_lbl.add_theme_font_override("font", _font_reg)
	_ai_matches_lbl.add_theme_font_size_override("font_size", 8)
	_ai_matches_lbl.add_theme_color_override("font_color", Color("#475569"))
	rv.add_child(_ai_matches_lbl)

	# 하단 다음 주차 CTA (y: 314..352)
	_next_btn.position = Vector2(180, 314)
	_next_btn.size = Vector2(280, 38)
	_next_btn.text = "다음 주차 진행 (Step 4)"
	InputHandler.ensure_touch_target(_next_btn, 280.0, 34.0)
	_next_btn.add_theme_font_override("font", ThemePreset.create_pixel_font(true))
	_next_btn.add_theme_font_size_override("font_size", 11)
	_style_button(_next_btn, true)
	_next_btn.pressed.connect(_on_next_week_pressed)
	stage.add_child(_next_btn)

	# 경기 후 이벤트 모달 (Step 3)
	_event_modal.position = Vector2(90, 74)
	_event_modal.size = Vector2(460, 212)
	_event_modal.visible = false
	_event_modal.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset, Color("#FFFDF7"), Color("#F97316")))
	stage.add_child(_event_modal)

	_confetti = _ConfettiCanvas.new()
	_confetti.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confetti.z_index = 60
	stage.add_child(_confetti)

	var ev: VBoxContainer = VBoxContainer.new()
	ev.add_theme_constant_override("separation", 8)
	_event_modal.add_child(ev)

	_event_title_lbl.add_theme_font_override("font", ThemePreset.create_pixel_font(true))
	_event_title_lbl.add_theme_font_size_override("font_size", 12)
	_event_title_lbl.add_theme_color_override("font_color", Color("#B45309"))
	ev.add_child(_event_title_lbl)

	_event_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_event_desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_event_desc_lbl.add_theme_font_override("font", _font_reg)
	_event_desc_lbl.add_theme_font_size_override("font_size", 9)
	_event_desc_lbl.add_theme_color_override("font_color", Color("#1E293B"))
	ev.add_child(_event_desc_lbl)

	_event_choices_vbox.add_theme_constant_override("separation", 6)
	ev.add_child(_event_choices_vbox)


func _process_settlement_and_render() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var last_res: Dictionary = gs.get("last_match_result") as Dictionary

	if last_res.is_empty():
		last_res = sim.run_player_match_headless(state)
		last_res["settled"] = false
		gs.set("last_match_result", last_res)

	if not bool(last_res.get("settled", false)):
		_settlement = sim.settle_week_matches_and_finances(state, last_res)
		last_res["settled"] = true
		gs.set("last_match_result", last_res)
		gs.call("advance_ux_step", 2)
		gs.call("advance_ux_step", 3)

		var post_evt: Dictionary = sim.roll_season_event(state, 3, bool(last_res.get("was_five_set", false)), false)
		if not post_evt.is_empty():
			_show_post_event_modal(post_evt)

	# 상단 결과 배너 렌더링
	var won: bool = bool(last_res.get("player_won", false))
	var p_sets: int = int(last_res.get("player_sets", last_res.get("home_sets", 0)))
	var o_sets: int = int(last_res.get("opp_sets", last_res.get("away_sets", 0)))
	var opp_name: String = str(last_res.get("opp_name", "상대 구단"))
	_result_banner_lbl.text = "%s!  %s  %d : %d  %s" % [
		"VICTORY (승리)" if won else "DEFEAT (패배)",
		str(club.get("club_name", "블루 스톰 VC")),
		p_sets,
		o_sets,
		opp_name
	]
	_result_banner_lbl.add_theme_color_override("font_color", Color("#16A34A") if won else Color("#DC2626"))
	if won and _confetti != null:
		_confetti.start_confetti()

	var set_parts: Array[String] = []
	for sh_var in (last_res.get("set_history", []) as Array):
		var sh: Dictionary = sh_var as Dictionary
		set_parts.append("%d세트(%d:%d)" % [int(sh.get("set_num", 1)), int(sh.get("home_score", 0)), int(sh.get("away_score", 0))])
	_set_scores_lbl.text = "세트별 스코어: %s" % (" | ".join(set_parts) if not set_parts.is_empty() else "경기 완료")

	# 재정 정산
	if not _settlement.is_empty():
		_finance_lbl.text = "• 입장·경기 수당: +%d만 원\n• 선수·코치 주급 지출: -%d만 원\n• 주간 순손익: %+d만 원\n• 현재 보유 자금: %d만 원 (구단주 신뢰도 %d)" % [
			int(_settlement.get("income", 0)),
			int(_settlement.get("wages", 0)),
			int(_settlement.get("net_delta", 0)),
			int(_settlement.get("funds_after", int(club.get("funds", 0)))),
			int(club.get("owner_trust", 75))
		]
		var bailout: Dictionary = _settlement.get("bailout", {}) as Dictionary
		if bool(bailout.get("triggered", false)):
			_bailout_panel.visible = true
			_bailout_lbl.text = "⚠️ 구단주 긴급 운영자금 지원 발동! (+%d만 원)\n구단주 신뢰도 -25, 다음 1주간 FA 영입 제한 적용" % int(bailout.get("grant", 3000))
	else:
		_finance_lbl.text = "• 현재 보유 자금: %d만 원 (구단주 신뢰도 %d)" % [
			int(club.get("funds", 0)),
			int(club.get("owner_trust", 75))
		]

	# 뉴스 & AI 3경기 결과
	var feed: Array = (state.get("narrative_and_analytics", {}) as Dictionary).get("recent_news_feed", []) as Array
	var news_lines: Array[String] = []
	for i in range(mini(2, feed.size())):
		news_lines.append(str(feed[i]))
	_news_lbl.text = "\n".join(news_lines)

	var ai_clubs: Dictionary = (state.get("league_state", {}) as Dictionary).get("ai_clubs", {}) as Dictionary
	var ai_lines: Array[String] = ["[타 구장 경기 결과]"]
	for ar_var in (_settlement.get("ai_results", []) as Array):
		var ar: Dictionary = ar_var as Dictionary
		var hid: String = str(ar["home_id"])
		var aid: String = str(ar["away_id"])
		var hn: String = str(club.get("club_name", "홈 구단")) if hid == "home" else str((ai_clubs.get(hid, {}) as Dictionary).get("name", hid))
		var an: String = str(club.get("club_name", "홈 구단")) if aid == "home" else str((ai_clubs.get(aid, {}) as Dictionary).get("name", aid))
		ai_lines.append("• %s %d : %d %s" % [hn, int(ar["home_sets"]), int(ar["away_sets"]), an])
	_ai_matches_lbl.text = "\n".join(ai_lines)

	if int((state.get("save_meta", {}) as Dictionary).get("week", 1)) >= 7:
		_next_btn.text = "정규시즌 종료 — 비시즌 드래프트로 이동"


func _show_post_event_modal(evt: Dictionary) -> void:
	_event_title_lbl.text = "[경기 후 팀 이벤트] %s" % str(evt.get("title", ""))
	_event_desc_lbl.text = str(evt.get("description", ""))
	for c in _event_choices_vbox.get_children():
		c.queue_free()

	var gs: Object = get_node_or_null("/root/GameState")
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	var state: Dictionary = gs.get("current_state") as Dictionary
	var choices: Array = evt.get("choices", []) as Array

	for i in range(choices.size()):
		var ch: Dictionary = choices[i] as Dictionary
		var btn: Button = Button.new()
		btn.text = str(ch.get("label", "확인"))
		InputHandler.ensure_touch_target(btn, 400.0, 28.0)
		btn.add_theme_font_override("font", _font_bold)
		btn.add_theme_font_size_override("font_size", 9)
		_style_button(btn, i == 0)
		var c_idx: int = i
		btn.pressed.connect(func() -> void:
			sim.apply_event_choice(state, evt, c_idx)
			gs.call("save_current")
			_event_modal.visible = false
		)
		_event_choices_vbox.add_child(btn)

	_event_modal.visible = true


func _on_next_week_pressed() -> void:
	if _event_modal.visible:
		return
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	gs.set("last_match_result", {})

	var adv_res: Dictionary = sim.advance_to_next_week(state)
	if bool(adv_res.get("season_ended", false)):
		gs.set("market_initial_tab", "draft")
		gs.call("save_current")
		get_tree().change_scene_to_file("res://ui/Views/MarketView.tscn")
	else:
		gs.call("advance_ux_step", 4)
		get_tree().change_scene_to_file("res://ui/Views/HubView.tscn")


func _style_button(btn: Button, is_active: bool) -> void:
	btn.add_theme_stylebox_override("normal", ThemePreset.make_button_style(preset, is_active, false))
	btn.add_theme_stylebox_override("hover", ThemePreset.make_button_style(preset, is_active, true))
	btn.add_theme_stylebox_override("pressed", ThemePreset.make_button_style(preset, true, false))
	var col: Color = (preset["btn_active_text"] as Color) if is_active else (preset["hud_text"] as Color)
	btn.add_theme_color_override("font_color", col)
	btn.add_theme_color_override("font_hover_color", col)
	btn.add_theme_stylebox_override("disabled", ThemePreset.make_disabled_button_style(preset))
	btn.add_theme_color_override("font_disabled_color", preset["hud_text_muted"] as Color)


class _ConfettiCanvas extends Control:
	var _pieces: Array[Dictionary] = []
	var _active: bool = false

	func start_confetti() -> void:
		_pieces.clear()
		var cols: Array[Color] = [Color("#FACC15"), Color("#38BDF8"), Color("#EA580C"), Color("#10B981"), Color("#FB7185")]
		for i in range(48):
			_pieces.append({
				"pos": Vector2(randf_range(16.0, 624.0), randf_range(-40.0, 20.0)),
				"vel": Vector2(randf_range(-24.0, 24.0), randf_range(38.0, 76.0)),
				"phase": randf_range(0.0, TAU),
				"w": 3.0 if (i % 2 == 0) else 2.0,
				"h": 2.0 if (i % 3 == 0) else 3.0,
				"color": cols[i % cols.size()]
			})
		_active = true
		queue_redraw()

	func _process(delta: float) -> void:
		if not _active:
			return
		var still_any: bool = false
		for p_var in _pieces:
			var p: Dictionary = p_var as Dictionary
			var pos: Vector2 = p["pos"] as Vector2
			if pos.y < 370.0:
				var ph: float = float(p["phase"]) + delta * 6.0
				p["phase"] = ph
				var vel: Vector2 = p["vel"] as Vector2
				pos += Vector2(vel.x + sin(ph) * 18.0, vel.y) * delta
				p["pos"] = pos
				still_any = true
		if not still_any:
			_active = false
		queue_redraw()

	func _draw() -> void:
		if not _active:
			return
		for p_var in _pieces:
			var p: Dictionary = p_var as Dictionary
			var pos: Vector2 = p["pos"] as Vector2
			if pos.y < -8.0 or pos.y > 365.0:
				continue
			draw_rect(Rect2(roundf(pos.x), roundf(pos.y), float(p["w"]), float(p["h"])), p["color"] as Color)
