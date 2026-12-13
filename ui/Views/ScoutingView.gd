extends Control

## ux_step 5 (전략 분석 히트맵) -> ux_step 6 (1.5초 SD 팀 연습 애니메이션, 클릭 스킵) -> ux_step 7 (연습 결과) -> ux_step 8 복귀

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)

var _heatmap: HeatmapDrawer = HeatmapDrawer.new()
var _briefing_label: Label = Label.new()

var _anim_overlay: Control = _TrainingAnimCanvas.new()
var _anim_active: bool = false
var _anim_elapsed: float = 0.0
var _selected_focus: String = ""
var _training_buttons: Dictionary = {}
var _btn_confirm_training: Button = Button.new()

var _result_modal: PanelContainer = PanelContainer.new()
var _result_label: Label = Label.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_active_career()
	_build_ui()
	_load_opponent_scouting()


func _ensure_active_career() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null and (gs.get("current_state") as Dictionary).is_empty():
		gs.call("new_career", "rebuild_dynasty", 1, "블루 스톰 VC")


func _process(delta: float) -> void:
	if not _anim_active:
		return
	_anim_elapsed += delta
	_anim_overlay.queue_redraw()
	if _anim_elapsed >= 1.5:
		_finish_training_animation()


func _unhandled_input(event: InputEvent) -> void:
	if not _anim_active:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_finish_training_animation()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_finish_training_animation()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed:
		_finish_training_animation()
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var stage: Control = ThemePreset.attach_responsive_stage(self, Color("#EAF4FF"))

	# 상단 브로드캐스트 헤더 (y: 0..40)
	var top_panel: PanelContainer = PanelContainer.new()
	top_panel.position = Vector2(0, 0)
	top_panel.size = Vector2(640, 40)
	top_panel.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#06B6D4")))
	stage.add_child(top_panel)

	var top_hbox: HBoxContainer = HBoxContainer.new()
	top_panel.add_child(top_hbox)

	var title_lbl: Label = Label.new()
	title_lbl.text = "전력 분석실 & 주간 맞춤 훈련 (Step 5~7)"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_override("font", ThemePreset.create_pixel_font(true))
	title_lbl.add_theme_font_size_override("font_size", 11)
	title_lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
	top_hbox.add_child(title_lbl)

	var back_btn: Button = Button.new()
	back_btn.text = "허브로 돌아가기"
	InputHandler.ensure_touch_target(back_btn, 100.0, 24.0)
	back_btn.add_theme_font_override("font", _font_bold)
	back_btn.add_theme_font_size_override("font_size", 9)
	_style_button(back_btn, false)
	back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://ui/Views/HubView.tscn"))
	top_hbox.add_child(back_btn)

	# 좌측 코트 히트맵 (x: 8..354, y: 46..352)
	_heatmap.position = Vector2(8, 46)
	_heatmap.size = Vector2(346, 306)
	stage.add_child(_heatmap)

	# 우측 3줄 브리핑 + 3종 맞춤 훈련 버튼 (x: 362..632, y: 46..352)
	var right_vbox: VBoxContainer = VBoxContainer.new()
	right_vbox.position = Vector2(362, 46)
	right_vbox.size = Vector2(270, 306)
	right_vbox.add_theme_constant_override("separation", 6)
	stage.add_child(right_vbox)

	var brief_panel: PanelContainer = PanelContainer.new()
	brief_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	brief_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	right_vbox.add_child(brief_panel)

	var bv: VBoxContainer = VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	brief_panel.add_child(bv)

	var b_title: Label = Label.new()
	b_title.text = "수석코치 3줄 전력 브리핑"
	b_title.add_theme_font_override("font", ThemePreset.create_pixel_font(true))
	b_title.add_theme_font_size_override("font_size", 10)
	b_title.add_theme_color_override("font_color", Color("#B45309"))
	bv.add_child(b_title)

	_briefing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_briefing_label.add_theme_font_override("font", _font_reg)
	_briefing_label.add_theme_font_size_override("font_size", 9)
	_briefing_label.add_theme_color_override("font_color", Color("#1E293B"))
	bv.add_child(_briefing_label)

	var train_title: Label = Label.new()
	train_title.text = "맞춤 훈련 선택 (스탯 성장 + 다음 경기 버프)"
	train_title.add_theme_font_override("font", ThemePreset.create_pixel_font(true))
	train_title.add_theme_font_size_override("font_size", 9)
	train_title.add_theme_color_override("font_color", Color("#0284C7"))
	right_vbox.add_child(train_title)

	var trainings: Array[Dictionary] = [
		{"focus": "offense", "label": "1. 스트레이트 공략 훈련 (파워·테크닉·토스↑)"},
		{"focus": "defense", "label": "2. 리시브·수비 재정비 (리시브·블록·디그↑)"},
		{"focus": "serve_target", "label": "3. 목적타·블로킹 훈련 (서브·집중·시야↑)"}
	]
	for tr in trainings:
		var btn: Button = Button.new()
		btn.text = str(tr["label"])
		InputHandler.ensure_touch_target(btn, 270.0, 30.0)
		btn.add_theme_font_override("font", _font_bold)
		btn.add_theme_font_size_override("font_size", 9)
		_style_button(btn, false)
		var focus_key: String = str(tr["focus"])
		btn.pressed.connect(func() -> void: _select_training(focus_key))
		right_vbox.add_child(btn)
		_training_buttons[focus_key] = btn

	_btn_confirm_training.custom_minimum_size = Vector2(270, 30)
	_btn_confirm_training.add_theme_font_override("font", _font_bold)
	_btn_confirm_training.add_theme_font_size_override("font_size", 10)
	_btn_confirm_training.pressed.connect(func() -> void:
		if _selected_focus != "":
			_start_training_animation(_selected_focus)
	)
	right_vbox.add_child(_btn_confirm_training)
	_refresh_training_selection()

	# 1.5초 SD 팀 연습 애니메이션 오버레이
	_anim_overlay.position = Vector2(0, 0)
	_anim_overlay.size = Vector2(640, 360)
	_anim_overlay.visible = false
	stage.add_child(_anim_overlay)

	# 훈련 결과 확인 팝업 (Step 7)
	_result_modal.position = Vector2(130, 86)
	_result_modal.size = Vector2(380, 184)
	_result_modal.visible = false
	_result_modal.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(
		preset, Color("#FFFDF7"), Color("#16A34A")
	))
	stage.add_child(_result_modal)

	var rv: VBoxContainer = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	_result_modal.add_child(rv)

	var r_head: Label = Label.new()
	r_head.text = "주간 맞춤 훈련 완료! (Step 7)"
	r_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_head.add_theme_font_override("font", ThemePreset.create_pixel_font(true))
	r_head.add_theme_font_size_override("font_size", 12)
	r_head.add_theme_color_override("font_color", Color("#16A34A"))
	rv.add_child(r_head)

	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_result_label.add_theme_font_override("font", _font_reg)
	_result_label.add_theme_font_size_override("font_size", 10)
	_result_label.add_theme_color_override("font_color", Color("#1E293B"))
	rv.add_child(_result_label)

	var ok_btn: Button = Button.new()
	ok_btn.text = "메인 홈으로 복귀 (Step 8: 출전 준비 완료)"
	InputHandler.ensure_touch_target(ok_btn, 300.0, 32.0)
	ok_btn.add_theme_font_override("font", _font_bold)
	ok_btn.add_theme_font_size_override("font_size", 10)
	_style_button(ok_btn, true)
	ok_btn.pressed.connect(_on_confirm_training_result)
	rv.add_child(ok_btn)


func _load_opponent_scouting() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var opp_id: String = str(gs.call("get_current_week_opponent_id"))
	var opp: Dictionary = gs.call("get_opponent_club_dict", opp_id) as Dictionary
	_heatmap.set_opponent_club(opp)
	_briefing_label.text = "\n\n".join(_heatmap.briefing_lines)


func _select_training(focus_key: String) -> void:
	var sm: Object = get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.call("play_click")
	_selected_focus = focus_key
	_refresh_training_selection()


func _refresh_training_selection() -> void:
	for k_var in _training_buttons.keys():
		var k: String = str(k_var)
		ThemePreset.apply_button_theme(_training_buttons[k] as Button, preset, k == _selected_focus, true)
	var has_sel: bool = (_selected_focus != "")
	_btn_confirm_training.disabled = not has_sel
	_btn_confirm_training.text = "선택 완료 / 맞춤 훈련 시작" if has_sel else "훈련을 먼저 선택하세요"
	ThemePreset.apply_button_theme(_btn_confirm_training, preset, has_sel, true)


func _start_training_animation(focus_key: String) -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null:
		gs.call("advance_ux_step", 6)
	_selected_focus = focus_key
	_anim_elapsed = 0.0
	_anim_active = true
	_anim_overlay.visible = true


func _finish_training_animation() -> void:
	if not _anim_active:
		return
	_anim_active = false
	_anim_overlay.visible = false

	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	var state: Dictionary = gs.get("current_state") as Dictionary
	var res: Dictionary = sim.run_weekly_training(state, _selected_focus)
	gs.call("advance_ux_step", 7)

	var buff_names: Dictionary = {
		"offense": "다음 경기 공격력(+2 파워) 버프 획득!",
		"defense": "다음 경기 리시브 안정(+2 리시브) 버프 획득!",
		"serve_target": "다음 경기 강서브(+2 서브) 버프 획득!"
	}
	_result_label.text = "선수단 핵심 스탯 총 +%d 상승!\n%s" % [
		int(res.get("total_stat_gains", 0)),
		str(buff_names.get(_selected_focus, "전술 버프 획득!"))
	]
	_result_modal.visible = true


func _on_confirm_training_result() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null:
		gs.call("advance_ux_step", 8)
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


class _TrainingAnimCanvas extends Control:
	var _font_b: Font = ThemePreset.create_korean_font(true)

	func _draw() -> void:
		draw_rect(Rect2(0, 0, size.x, size.y), Color("#EAF4FFF2"))
		# 밝은 우드 체육관 바닥
		draw_rect(Rect2(40, 56, 560, 248), Color("#E87A5D"))
		draw_rect(Rect2(56, 70, 528, 220), Color("#E2A45E"))
		for i in range(6):
			if i % 2 == 1:
				draw_rect(Rect2(56, 70 + float(i) * 36.6, 528, 36.6), Color("#DA9952"))
		draw_rect(Rect2(56, 70, 528, 220), Color("#FFFDF8"), false, 2.0)

		var t: float = float(Time.get_ticks_msec()) * 0.006
		var acc_list: Array[int] = [1, 0, 2, 0, 0, 1]
		for i in range(6):
			var px: float = 115.0 + float(i) * 82.0
			var jump: float = maxf(0.0, sin(t + float(i) * 0.9) * 18.0)
			var pose: String = "spike" if jump > 7.0 else "receive"
			var skin_c: Color = CourtRenderer.SKIN_TONES[i % CourtRenderer.SKIN_TONES.size()]
			var hair_c: Color = CourtRenderer.HAIR_TONES[i % CourtRenderer.HAIR_TONES.size()]
			CourtRenderer.draw_sd_character_sprite(
				self, Vector2(px, 214.0 - jump),
				Color("#2563EB"), Color("#1E3A8A"), Color("#FFFFFF"), Color("#131E33"),
				skin_c, hair_c, 1.0, pose, 1.5,
				i, acc_list[i], t * 0.25 + float(i) * 0.7
			)
			# 연습용 배구공 바운스
			var ball_y: float = 135.0 + absf(cos(t + float(i) * 0.9)) * 28.0
			draw_circle(Vector2(px + 12.0, ball_y), 5.0, Color("#0F172A"))
			draw_circle(Vector2(px + 12.0, ball_y), 4.0, Color("#FACC15"))

		draw_string(_font_b, Vector2(168, 42), "팀 맞춤 훈련 진행 중... (화면 클릭 시 즉시 스킵)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#0284C7"))
