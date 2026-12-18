extends Control

## ux_step 5 (전략 분석 히트맵) -> ux_step 6 (1.5초 SD 팀 연습 애니메이션, 클릭 스킵) -> ux_step 7 (연습 결과) -> ux_step 8 복귀

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)

var _heatmap: HeatmapDrawer = HeatmapDrawer.new()
var _briefing_label: Label = Label.new()

var _anim_overlay: _TrainingAnimCanvas = _TrainingAnimCanvas.new()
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
		gs.call("new_career", "rebuild_dynasty", 1, "와일드카드 VC")


func _process(delta: float) -> void:
	if not _anim_active:
		return
	_anim_elapsed += delta
	_anim_overlay.elapsed = _anim_elapsed
	_anim_overlay.queue_redraw()
	if _anim_elapsed >= 2.2:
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
	title_lbl.text = "전력 분석실 & 주간 맞춤 훈련"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_override("font", _font_bold)
	title_lbl.add_theme_font_size_override("font_size", 11)
	title_lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
	top_hbox.add_child(title_lbl)

	var back_btn: Button = Button.new()
	back_btn.text = "허브로"
	InputHandler.ensure_touch_target(back_btn, 68.0, 24.0)
	back_btn.add_theme_font_size_override("font_size", 8)
	ThemePreset.apply_header_button_theme(back_btn, preset, false)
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
	bv.add_theme_constant_override("separation", 6)
	brief_panel.add_child(bv)

	var b_ribbon: PanelContainer = PanelContainer.new()
	b_ribbon.add_theme_stylebox_override("panel", ThemePreset.make_ribbon_style(Color("#0F1B30"), Color("#F59E0B")))
	bv.add_child(b_ribbon)

	var b_title: Label = Label.new()
	b_title.text = "수석코치 3줄 전력 브리핑"
	ThemePreset.apply_font_token(b_title, "section", 9)
	b_title.add_theme_color_override("font_color", Color("#FFFFFF"))
	b_ribbon.add_child(b_title)

	_briefing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_briefing_label.add_theme_font_override("font", _font_reg)
	_briefing_label.add_theme_font_size_override("font_size", 8)
	_briefing_label.add_theme_constant_override("line_spacing", 2)
	_briefing_label.add_theme_color_override("font_color", Color("#1E293B"))
	bv.add_child(_briefing_label)

	var train_title: Label = Label.new()
	train_title.text = "맞춤 훈련 선택 (스탯 성장 + 다음 경기 버프)"
	train_title.add_theme_font_override("font", _font_bold)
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
	_result_modal.set_anchors_preset(Control.PRESET_CENTER)
	_result_modal.offset_left = -164.0
	_result_modal.offset_right = 164.0
	_result_modal.offset_top = -94.0
	_result_modal.offset_bottom = 94.0
	_result_modal.visible = false
	_result_modal.z_index = 66
	_result_modal.add_theme_stylebox_override("panel", ThemePreset.make_flush_modal_style(Color("#FAFBFD"), Color("#1E293B")))
	ThemePreset.attach_modal_dimmer(_result_modal, 0.74)
	stage.add_child(_result_modal)

	var rv: VBoxContainer = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 0)
	_result_modal.add_child(rv)

	var r_hdr: PanelContainer = PanelContainer.new()
	r_hdr.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#10B981"), true))
	rv.add_child(r_hdr)

	var r_head: Label = Label.new()
	r_head.text = "주간 맞춤 훈련 완료"
	r_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(r_head, "heading", 11)
	r_head.add_theme_color_override("font_color", Color("#FFFFFF"))
	r_hdr.add_child(r_head)

	var r_body_m: MarginContainer = MarginContainer.new()
	r_body_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_body_m.add_theme_constant_override("margin_left", 14)
	r_body_m.add_theme_constant_override("margin_right", 14)
	r_body_m.add_theme_constant_override("margin_top", 12)
	r_body_m.add_theme_constant_override("margin_bottom", 12)
	rv.add_child(r_body_m)

	var r_body_v: VBoxContainer = VBoxContainer.new()
	r_body_v.add_theme_constant_override("separation", 10)
	r_body_m.add_child(r_body_v)

	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(_result_label, "body", 9)
	_result_label.add_theme_color_override("font_color", Color("#1E293B"))
	r_body_v.add_child(_result_label)

	var ok_btn: Button = Button.new()
	ok_btn.text = "메인 홈으로 복귀 (출전 준비) ▶"
	ok_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	InputHandler.ensure_touch_target(ok_btn, 224.0, 30.0)
	ok_btn.add_theme_font_size_override("font_size", 9)
	ThemePreset.apply_button_theme(ok_btn, preset, true, true, false)
	ok_btn.pressed.connect(_on_confirm_training_result)
	r_body_v.add_child(ok_btn)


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
		ThemePreset.apply_segment_button_theme(_training_buttons[k] as Button, preset, k == _selected_focus, Color("#2563EB"))
	var has_sel: bool = (_selected_focus != "")
	_btn_confirm_training.disabled = not has_sel
	_btn_confirm_training.text = "맞춤 훈련 시작 ▶" if has_sel else "훈련을 먼저 선택하세요"
	ThemePreset.apply_button_theme(_btn_confirm_training, preset, has_sel, true, false)


func _start_training_animation(focus_key: String) -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	var squad_list: Array[Dictionary] = []
	if gs != null:
		gs.call("advance_ux_step", 6)
		var state: Dictionary = gs.get("current_state") as Dictionary
		var roster: Dictionary = state.get("roster_management", {}) as Dictionary
		var players: Dictionary = roster.get("players", {}) as Dictionary
		var lineup: Array = roster.get("starting_lineup", []) as Array
		for pid_var in lineup:
			if players.has(pid_var):
				squad_list.append(players[pid_var] as Dictionary)
		var lib_id: String = str(roster.get("libero_id", ""))
		if lib_id != "" and players.has(lib_id):
			squad_list.append(players[lib_id] as Dictionary)
		if squad_list.size() < 6:
			for pv in players.values():
				if squad_list.size() >= 7:
					break
				squad_list.append(pv as Dictionary)
	_selected_focus = focus_key
	_anim_elapsed = 0.0
	_anim_overlay.configure(focus_key, squad_list)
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
	ThemePreset.apply_button_theme(btn, preset, is_active, false, false)


class _TrainingAnimCanvas extends Control:
	var _font_b: Font = ThemePreset.create_korean_font(true)
	var _font_r: Font = ThemePreset.create_korean_font(false)
	var focus_key: String = "offense"
	var elapsed: float = 0.0
	var _vis_list: Array[Dictionary] = []

	func configure(p_focus: String, players: Array[Dictionary]) -> void:
		focus_key = p_focus
		elapsed = 0.0
		_vis_list.clear()
		for i in range(6):
			if i < players.size():
				var p: Dictionary = players[i]
				var v: Dictionary = CourtRenderer.resolve_player_visual(p)
				v["pos"] = str(p.get("pos", "OH"))
				v["name"] = str(p.get("name", ""))
				_vis_list.append(v)
			else:
				_vis_list.append({
					"skin_col": CourtRenderer.SKIN_TONES[i % CourtRenderer.SKIN_TONES.size()],
					"hair_col": CourtRenderer.HAIR_TONES[i % CourtRenderer.HAIR_TONES.size()],
					"hair_style": i % 4,
					"accessory": 1 if (i % 3 == 0) else 0,
					"pos": "OH",
					"name": ""
				})
		queue_redraw()

	func _get_vis(idx: int) -> Dictionary:
		if idx >= 0 and idx < _vis_list.size():
			return _vis_list[idx]
		return {
			"skin_col": CourtRenderer.SKIN_TONES[idx % CourtRenderer.SKIN_TONES.size()],
			"hair_col": CourtRenderer.HAIR_TONES[idx % CourtRenderer.HAIR_TONES.size()],
			"hair_style": idx % 4,
			"accessory": 0,
			"pos": "OH",
			"name": ""
		}

	func _draw_gym_base(title_txt: String, sub_txt: String, accent_col: Color) -> void:
		draw_rect(Rect2(0, 0, size.x, size.y), Color("#0F172AE8"))
		# 상단 브로드캐스트 훈련 배너
		draw_rect(Rect2(24, 14, 592, 34), Color("#132038"))
		draw_rect(Rect2(24, 14, 592, 34), accent_col, false, 2.0)
		draw_rect(Rect2(24, 14, 6, 34), accent_col)
		draw_string(_font_b, Vector2(40, 30), title_txt, HORIZONTAL_ALIGNMENT_LEFT, 420.0, 11, Color("#FFFFFF"))
		draw_string(_font_r, Vector2(40, 42), sub_txt, HORIZONTAL_ALIGNMENT_LEFT, 420.0, 8, Color("#CBD5E1"))
		draw_string(_font_b, Vector2(468, 35), "클릭/터치 시 즉시 스킵 ▶", HORIZONTAL_ALIGNMENT_RIGHT, 138.0, 8, Color("#FACC15"))

		# 밝은 우드 체육관 바닥
		draw_rect(Rect2(36, 56, 568, 256), Color("#1E3A5F"))
		draw_rect(Rect2(50, 68, 540, 232), Color("#E2A45E"))
		for i in range(6):
			if i % 2 == 1:
				draw_rect(Rect2(50, 68.0 + float(i) * 38.6, 540, 38.6), Color("#DA9952"))
		draw_rect(Rect2(50, 68, 540, 232), Color("#FFFDF8"), false, 2.0)

		# 하단 진행 바
		var prog: float = clampf(elapsed / 2.2, 0.0, 1.0)
		draw_rect(Rect2(50, 322, 540, 10), Color("#1E293B"))
		draw_rect(Rect2(52, 324, roundf(536.0 * prog), 6), accent_col)
		draw_rect(Rect2(50, 322, 540, 10), Color("#64748B"), false, 1.0)

	func _draw_net_vertical(nx: float, top_y: float, bot_y: float) -> void:
		draw_rect(Rect2(nx - 2.0, top_y, 4.0, bot_y - top_y), Color("#F8FAFCAA"))
		for ny in range(int(top_y), int(bot_y), 10):
			draw_line(Vector2(nx - 2.0, float(ny)), Vector2(nx + 2.0, float(ny)), Color("#CBD5E1"), 1.0)
		draw_rect(Rect2(nx - 3.0, top_y - 6.0, 6.0, 8.0), Color("#DC2626"))
		draw_rect(Rect2(nx - 3.0, bot_y - 2.0, 6.0, 8.0), Color("#DC2626"))

	func _draw_volleyball(pos: Vector2, r: float = 5.0) -> void:
		var px: float = roundf(pos.x)
		var py: float = roundf(pos.y)
		draw_circle(Vector2(px, py), r + 1.0, Color("#0F172A"))
		draw_circle(Vector2(px, py), r, Color("#FACC15"))
		draw_arc(Vector2(px, py), r - 1.5, 0.2, 2.5, 6, Color("#2563EB"), 1.5)

	func _draw_callout(pos: Vector2, txt: String, bg: Color, border: Color) -> void:
		var w_box: float = float(txt.length()) * 9.5 + 16.0
		var rx: float = roundf(pos.x - w_box * 0.5)
		var ry: float = roundf(pos.y)
		draw_rect(Rect2(rx, ry, w_box, 18.0), bg)
		draw_rect(Rect2(rx, ry, w_box, 18.0), border, false, 1.5)
		draw_string(_font_b, Vector2(rx + 6.0, ry + 13.0), txt, HORIZONTAL_ALIGNMENT_LEFT, w_box - 10.0, 8, Color("#FFFFFF"))

	func _draw_player_slot(idx: int, foot: Vector2, dir_x: float, pose: String, scale_f: float = 1.55, is_lib: bool = false, is_coach: bool = false) -> void:
		var v: Dictionary = _get_vis(idx)
		var jp: Color = Color("#10B981") if is_lib else Color("#2563EB")
		var js: Color = Color("#047857") if is_lib else Color("#1E3A8A")
		var jt: Color = Color("#FFFFFF")
		if is_coach:
			jp = Color("#EA580C")
			js = Color("#9A3412")
			jt = Color("#FDE047")
		draw_circle(Vector2(roundf(foot.x), roundf(foot.y + 2.0)), 9.0, Color(0.08, 0.10, 0.16, 0.26))
		CourtRenderer.draw_sd_character_sprite(
			self, foot, jp, js, jt, Color("#131E33"),
			v["skin_col"] as Color, v["hair_col"] as Color, dir_x, pose, scale_f,
			int(v["hair_style"]), int(v["accessory"]), elapsed * 1.4 + float(idx) * 0.5, true, -1, 1.0, v
		)

	func _draw_offense_drill() -> void:
		_draw_gym_base(
			"1. 스트레이트 공략 훈련 (OFFENSE DRILL)",
			"세터 토스 -> 윙 스파이커 조주 점프 -> 사이드라인 스트레이트 타겟 강타!",
			Color("#F97316")
		)
		# 어택라인 & 우측 네트
		draw_line(Vector2(290, 68), Vector2(290, 300), Color("#FFFDF8CC"), 2.0)
		_draw_net_vertical(428.0, 66.0, 302.0)

		# 스트레이트 타겟 라인 (상단/하단 사이드라인 과녁 콘)
		draw_rect(Rect2(436, 86, 146, 32), Color("#F973162E"))
		draw_rect(Rect2(436, 86, 146, 32), Color("#F97316"), false, 1.5)
		draw_rect(Rect2(436, 242, 146, 32), Color("#F973162E"))
		draw_rect(Rect2(436, 242, 146, 32), Color("#F97316"), false, 1.5)

		for cone_y in [102.0, 258.0]:
			draw_colored_polygon(
				PackedVector2Array([Vector2(544.0, cone_y - 9.0), Vector2(536.0, cone_y + 7.0), Vector2(552.0, cone_y + 7.0)]),
				Color("#EA580C")
			)
			draw_line(Vector2(538.0, cone_y + 1.0), Vector2(550.0, cone_y + 1.0), Color("#FFFFFF"), 2.0)

		# 사이클 (0.0..1.0 반복): 0~0.38 세터 토스, 0.38~0.68 스파이크 점프, 0.68~1.0 직선 강타 + 임팩트
		var cyc: float = fmod(elapsed * 0.95, 1.0)
		var use_bottom: bool = int(floorf(elapsed * 0.95)) % 2 == 1
		var target_y: float = 258.0 if use_bottom else 102.0
		var spiker_base_y: float = 252.0 if use_bottom else 128.0

		# 세터 (중앙 전위)
		var set_pose: String = "set" if cyc < 0.45 else "idle"
		var set_y_off: float = -5.0 if (cyc > 0.08 and cyc < 0.32) else 0.0
		_draw_player_slot(0, Vector2(360.0, 188.0 + set_y_off), -1.0, set_pose, 1.55)

		# 대기/보조 공격수들
		_draw_player_slot(3, Vector2(148.0, 186.0), 1.0, "receive", 1.45)
		_draw_player_slot(4, Vector2(226.0, 132.0 if use_bottom else 248.0), 1.0, "idle", 1.5)

		# 활성 윙 스파이커 (조주 -> 점프 -> 스트레이트 스파이크)
		var approach: float = clampf(cyc / 0.45, 0.0, 1.0)
		var sp_x: float = lerpf(245.0, 382.0, approach)
		var jump_t: float = clampf((cyc - 0.32) / 0.42, 0.0, 1.0)
		var jump_h: float = sin(jump_t * PI) * 32.0 if (cyc >= 0.32 and cyc <= 0.76) else 0.0
		var sp_pose: String = "spike" if (cyc >= 0.36 and cyc <= 0.74) else "idle"
		var sp_idx: int = 2 if use_bottom else 1
		_draw_player_slot(sp_idx, Vector2(sp_x, spiker_base_y - jump_h), 1.0, sp_pose, 1.6)

		# 공 궤적 계산
		var ball_pos: Vector2 = Vector2(358.0, 152.0)
		if cyc < 0.50:
			var u: float = clampf(cyc / 0.50, 0.0, 1.0)
			var p0: Vector2 = Vector2(358.0, 156.0)
			var p2: Vector2 = Vector2(390.0, spiker_base_y - 44.0)
			ball_pos = p0.lerp(p2, u) + Vector2(0.0, -sin(u * PI) * 44.0)
		else:
			var u2: float = clampf((cyc - 0.50) / 0.32, 0.0, 1.0)
			var s0: Vector2 = Vector2(392.0, spiker_base_y - 40.0)
			var s1: Vector2 = Vector2(544.0, target_y)
			ball_pos = s0.lerp(s1, u2)
			# 직선 잔상 라인
			draw_line(s0, ball_pos, Color("#FDE047AA"), 3.0)
			for tr_i in range(1, 4):
				var tu: float = maxf(0.0, u2 - float(tr_i) * 0.12)
				draw_circle(s0.lerp(s1, tu), 3.0, Color(0.98, 0.80, 0.08, 0.55 - float(tr_i) * 0.14))

		_draw_volleyball(ball_pos, 5.5)

		if cyc >= 0.76:
			var imp: float = clampf((cyc - 0.76) / 0.24, 0.0, 1.0)
			var r_ring: float = 8.0 + imp * 22.0
			draw_arc(Vector2(544.0, target_y), r_ring, 0.0, TAU, 16, Color(0.98, 0.45, 0.09, 1.0 - imp), 2.5)
			draw_arc(Vector2(544.0, target_y), r_ring * 0.6, 0.0, TAU, 12, Color(0.98, 0.85, 0.20, 1.0 - imp), 2.0)
			_draw_callout(Vector2(494.0, target_y - 26.0), "스트레이트 강타!", Color("#EA580C"), Color("#FDE047"))

	func _draw_defense_drill() -> void:
		_draw_gym_base(
			"2. 리시브·수비 재정비 (RECEIVE & DIG DRILL)",
			"코치 강타 펑고 -> 리베로·수비진 슬라이딩 디그 -> 세터 타겟 존 정밀 연결!",
			Color("#0D9488")
		)
		_draw_net_vertical(406.0, 66.0, 302.0)

		# 세터 타겟 링 (중앙 전위)
		var target_c: Vector2 = Vector2(342.0, 178.0)
		var pulse: float = 0.5 + 0.5 * sin(elapsed * 8.0)
		draw_circle(target_c, 18.0 + pulse * 3.0, Color("#06B6D433"))
		draw_arc(target_c, 18.0, 0.0, TAU, 20, Color("#06B6D4"), 2.0)
		draw_string(_font_b, Vector2(target_c.x - 24.0, target_c.y + 30.0), "SET TARGET", HORIZONTAL_ALIGNMENT_CENTER, 48.0, 7, Color("#0E7490"))

		# 우측 코치 (강타/펑고 발사)
		var cyc: float = fmod(elapsed * 1.05, 1.0)
		var lane: int = int(floorf(elapsed * 1.05)) % 3
		var def_targets: Array[Vector2] = [Vector2(174.0, 122.0), Vector2(154.0, 192.0), Vector2(182.0, 260.0)]
		var active_def: Vector2 = def_targets[lane]

		var coach_pose: String = "spike" if cyc < 0.24 else "idle"
		_draw_player_slot(5, Vector2(512.0, 186.0), -1.0, coach_pose, 1.55, false, true)

		# 세터 (타겟 존 옆 대기)
		_draw_player_slot(0, Vector2(362.0, 184.0), -1.0, "set" if cyc > 0.72 else "idle", 1.5)

		# 리베로 & 2명의 수비수
		for di in range(3):
			var base_p: Vector2 = def_targets[di]
			var is_act: bool = (di == lane)
			var slide_x: float = 0.0
			var slide_y: float = 0.0
			var pose_d: String = "receive"
			if is_act and cyc >= 0.30 and cyc <= 0.72:
				var su: float = sin(clampf((cyc - 0.30) / 0.42, 0.0, 1.0) * PI)
				slide_x = su * 18.0
				slide_y = su * 4.0
				# 슬라이딩 먼지 이펙트
				for dk in range(3):
					draw_circle(Vector2(base_p.x - 8.0 - float(dk) * 6.0, base_p.y + 1.0), 4.0 - float(dk), Color(0.96, 0.92, 0.84, 0.75 * su))
			_draw_player_slot(di + 1, base_p + Vector2(slide_x, slide_y), 1.0, pose_d, 1.55, di == 1)

		# 공 궤적: 코치 -> 수비수 -> 세터 타겟 링
		var ball_pos: Vector2 = Vector2(500.0, 150.0)
		if cyc < 0.45:
			var u: float = clampf(cyc / 0.45, 0.0, 1.0)
			var p0: Vector2 = Vector2(496.0, 154.0)
			var p1: Vector2 = active_def + Vector2(14.0, -14.0)
			ball_pos = p0.lerp(p1, u) + Vector2(0.0, -sin(u * PI) * 28.0)
			draw_line(p0, ball_pos, Color("#FB718588"), 2.0)
		else:
			var u2: float = clampf((cyc - 0.45) / 0.50, 0.0, 1.0)
			var r0: Vector2 = active_def + Vector2(14.0, -14.0)
			var r1: Vector2 = target_c + Vector2(0.0, -10.0)
			ball_pos = r0.lerp(r1, u2) + Vector2(0.0, -sin(u2 * PI) * 52.0)
			# 이상적인 하이 패스 점선 아크
			for dot_i in range(1, 5):
				var du: float = maxf(0.0, u2 - float(dot_i) * 0.09)
				var dp: Vector2 = r0.lerp(r1, du) + Vector2(0.0, -sin(du * PI) * 52.0)
				draw_circle(dp, 2.5, Color(0.08, 0.72, 0.65, 0.75 - float(dot_i) * 0.14))

		_draw_volleyball(ball_pos, 5.0)

		if cyc >= 0.48 and cyc <= 0.94:
			_draw_callout(active_def + Vector2(36.0, -44.0), "나이스 리시브!", Color("#0D9488"), Color("#99F6E4"))

	func _draw_serve_target_drill() -> void:
		_draw_gym_base(
			"3. 목적타·블로킹 훈련 (SERVE & BLOCK DRILL)",
			"강력한 점프 목적타 서브로 리시브 약점 공략 + 중앙 더블 블로킹 타이밍 합 맞추기!",
			Color("#2563EB")
		)
		_draw_net_vertical(320.0, 66.0, 302.0)
		draw_line(Vector2(226, 68), Vector2(226, 300), Color("#FFFDF899"), 1.5)
		draw_line(Vector2(414, 68), Vector2(414, 300), Color("#FFFDF899"), 1.5)

		var cyc: float = fmod(elapsed * 0.90, 1.0)
		var zone_idx: int = int(floorf(elapsed * 0.90)) % 2
		var tz_pos: Vector2 = Vector2(528.0, 118.0) if zone_idx == 0 else Vector2(532.0, 244.0)

		# 우측 상대 코트 목적타 과녁 2곳
		for zi in range(2):
			var zp: Vector2 = Vector2(528.0, 118.0) if zi == 0 else Vector2(532.0, 244.0)
			var is_hot: bool = (zi == zone_idx)
			var rad: float = 20.0 + (sin(elapsed * 10.0) * 3.0 if is_hot else 0.0)
			draw_circle(zp, rad, Color("#EF444438") if is_hot else Color("#EF444418"))
			draw_arc(zp, rad, 0.0, TAU, 18, Color("#EF4444") if is_hot else Color("#FCA5A5"), 2.0)
			draw_arc(zp, rad * 0.5, 0.0, TAU, 12, Color("#FDE047") if is_hot else Color("#FCA5A5"), 1.5)
			draw_line(Vector2(zp.x - 8.0, zp.y), Vector2(zp.x + 8.0, zp.y), Color("#EF4444"), 1.0)
			draw_line(Vector2(zp.x, zp.y - 8.0), Vector2(zp.x, zp.y + 8.0), Color("#EF4444"), 1.0)

		# 좌측 엔드라인 점프 서버
		var srv_jump: float = sin(clampf(cyc / 0.38, 0.0, 1.0) * PI) * 26.0 if cyc < 0.40 else 0.0
		var srv_pose: String = "serve" if (cyc >= 0.08 and cyc <= 0.42) else "idle"
		_draw_player_slot(0, Vector2(96.0 + minf(cyc, 0.25) * 40.0, 188.0 - srv_jump), 1.0, srv_pose, 1.6)

		# 중앙 네트 앞 2인 블로커 (동기화 점프 블록!)
		var blk_cyc: float = fmod(elapsed * 1.35, 1.0)
		var blk_jump: float = sin(clampf(blk_cyc / 0.55, 0.0, 1.0) * PI) * 28.0 if blk_cyc < 0.55 else 0.0
		var blk_pose: String = "block" if blk_jump > 5.0 else "idle"
		_draw_player_slot(1, Vector2(298.0, 148.0 - blk_jump), 1.0, blk_pose, 1.55)
		_draw_player_slot(2, Vector2(298.0, 224.0 - blk_jump), 1.0, blk_pose, 1.55)

		if blk_jump > 14.0:
			draw_arc(Vector2(316.0, 186.0 - blk_jump * 0.6), 24.0, -PI * 0.45, PI * 0.45, 12, Color("#38BDF8"), 2.5)
			_draw_callout(Vector2(268.0, 88.0), "더블 블로킹!", Color("#0284C7"), Color("#7DD3FC"))

		# 목적타 서브 공 궤적
		var srv_start: Vector2 = Vector2(112.0, 152.0)
		var ball_pos: Vector2 = srv_start
		if cyc < 0.22:
			var t_up: float = cyc / 0.22
			ball_pos = Vector2(106.0, 166.0 - sin(t_up * PI) * 32.0)
		else:
			var u: float = clampf((cyc - 0.22) / 0.56, 0.0, 1.0)
			ball_pos = srv_start.lerp(tz_pos, u) + Vector2(0.0, -sin(u * PI) * 58.0)
			for tr_i in range(1, 6):
				var tu: float = maxf(0.0, u - float(tr_i) * 0.08)
				var tp: Vector2 = srv_start.lerp(tz_pos, tu) + Vector2(0.0, -sin(tu * PI) * 58.0)
				draw_circle(tp, 3.0, Color(0.96, 0.62, 0.04, 0.72 - float(tr_i) * 0.12))

		_draw_volleyball(ball_pos, 5.5)

		if cyc >= 0.78:
			var imp: float = clampf((cyc - 0.78) / 0.22, 0.0, 1.0)
			draw_arc(tz_pos, 10.0 + imp * 24.0, 0.0, TAU, 16, Color(0.94, 0.27, 0.27, 1.0 - imp), 2.5)
			_draw_callout(tz_pos + Vector2(-18.0, -34.0), "목적타 명중!", Color("#DC2626"), Color("#FCA5A5"))

	func _draw() -> void:
		if focus_key == "defense":
			_draw_defense_drill()
		elif focus_key == "serve_target":
			_draw_serve_target_drill()
		else:
			_draw_offense_drill()
