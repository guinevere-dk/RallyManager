extends Control

## 비시즌 신인 트라이아웃(스카우팅 조사권 5회 · ? 안개 해제) 및 8개 구단 역순 드래프트 화면

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)

var _top_info_lbl: Label = Label.new()
var _order_lbl: Label = Label.new()
var _list_vbox: VBoxContainer = VBoxContainer.new()
var _status_lbl: Label = Label.new()
var _action_btn: Button = Button.new()
var _next_season_btn: Button = Button.new()

var _selected_prospect_id: String = ""
var _draft_executed: bool = false
var _detail_modal: PlayerDetailModal = PlayerDetailModal.new()
var _reveal_overlay: PlayerRevealOverlay = PlayerRevealOverlay.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_active_career()
	_build_ui()
	_refresh_draft()


func _ensure_active_career() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null and (gs.get("current_state") as Dictionary).is_empty():
		gs.call("new_career", "rebuild_dynasty", 1, "와일드카드 VC")


func _build_ui() -> void:
	var stage: Control = ThemePreset.attach_responsive_stage(self, Color("#132038"))

	# 상단 브로드캐스트 바 (y: 0..40)
	var top_panel: PanelContainer = PanelContainer.new()
	top_panel.position = Vector2(0, 0)
	top_panel.size = Vector2(640, 40)
	top_panel.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#06B6D4")))
	stage.add_child(top_panel)

	var top_hbox: HBoxContainer = HBoxContainer.new()
	top_panel.add_child(top_hbox)

	_top_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_info_lbl.add_theme_font_override("font", ThemePreset.create_stat_font(true))
	_top_info_lbl.add_theme_font_size_override("font_size", 10)
	_top_info_lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
	top_hbox.add_child(_top_info_lbl)

	var back_btn: Button = Button.new()
	back_btn.text = "← 라커룸"
	InputHandler.ensure_touch_target(back_btn, 64.0, 24.0)
	back_btn.add_theme_font_override("font", _font_bold)
	back_btn.add_theme_font_size_override("font_size", 9)
	ThemePreset.apply_header_button_theme(back_btn, preset, false)
	back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://ui/Views/HubView.tscn"))
	top_hbox.add_child(back_btn)

	# 역순 지명 순서 바 (y: 43..64)
	var order_bar: PanelContainer = PanelContainer.new()
	order_bar.position = Vector2(8, 43)
	order_bar.size = Vector2(624, 21)
	var ord_sb: StyleBoxFlat = ThemePreset.make_subcard_style(false, Color("#FFFBEB"), Color("#FCD34D"))
	ord_sb.content_margin_left = 8.0
	ord_sb.content_margin_right = 8.0
	ord_sb.content_margin_top = 2.0
	ord_sb.content_margin_bottom = 2.0
	order_bar.add_theme_stylebox_override("panel", ord_sb)
	stage.add_child(order_bar)

	_order_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_order_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_order_lbl.add_theme_font_override("font", _font_bold)
	_order_lbl.add_theme_font_size_override("font_size", 8)
	_order_lbl.add_theme_color_override("font_color", Color("#92400E"))
	order_bar.add_child(_order_lbl)

	# 트라이아웃 유망주 / 결과 로그 리스트 (y: 67..308)
	var list_panel: PanelContainer = PanelContainer.new()
	list_panel.position = Vector2(8, 67)
	list_panel.size = Vector2(624, 241)
	list_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	stage.add_child(list_panel)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_panel.add_child(scroll)

	_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vbox.add_theme_constant_override("separation", 4)
	scroll.add_child(_list_vbox)

	# 하단 액션 바 (y: 312..354)
	_status_lbl.position = Vector2(8, 312)
	_status_lbl.size = Vector2(360, 40)
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.add_theme_font_override("font", _font_reg)
	_status_lbl.add_theme_font_size_override("font_size", 8)
	_status_lbl.add_theme_color_override("font_color", Color("#475569"))
	stage.add_child(_status_lbl)

	_action_btn.position = Vector2(374, 316)
	_action_btn.size = Vector2(258, 34)
	_action_btn.text = "유망주 지명 & 역순 드래프트 실행"
	InputHandler.ensure_touch_target(_action_btn, 250.0, 32.0)
	_action_btn.add_theme_font_override("font", _font_bold)
	_action_btn.add_theme_font_size_override("font_size", 10)
	ThemePreset.apply_button_theme(_action_btn, preset, true, true, false)
	_action_btn.pressed.connect(_on_execute_draft_pressed)
	stage.add_child(_action_btn)

	_next_season_btn.position = Vector2(374, 316)
	_next_season_btn.size = Vector2(258, 34)
	_next_season_btn.text = "비시즌 종료 & 새 시즌 개막!"
	_next_season_btn.visible = false
	InputHandler.ensure_touch_target(_next_season_btn, 250.0, 32.0)
	_next_season_btn.add_theme_font_override("font", _font_bold)
	_next_season_btn.add_theme_font_size_override("font_size", 10)
	ThemePreset.apply_button_theme(_next_season_btn, preset, true, true, false)
	_next_season_btn.pressed.connect(_on_start_next_season_pressed)
	stage.add_child(_next_season_btn)
	stage.add_child(_detail_modal)
	stage.add_child(_reveal_overlay)


func _refresh_draft() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var ai: AiDirector = gs.get("ai_director") as AiDirector
	var draft_state: Dictionary = gs.call("get_or_create_draft_state") as Dictionary

	var tickets: int = int(draft_state.get("scouting_tickets_left", 5))
	var phase: String = str(meta.get("phase", "regular"))
	_top_info_lbl.text = "신인 트라이아웃 & 역순 드래프트 | 스카우팅 조사권: %d / 5회" % tickets

	var order: Array[String] = ai.get_reverse_draft_order(state)
	var standings: Array = (state.get("league_state", {}) as Dictionary).get("standings", []) as Array
	var name_map: Dictionary = {}
	for r_var in standings:
		var r: Dictionary = r_var as Dictionary
		name_map[str(r.get("club_id", ""))] = str(r.get("name", ""))
	var order_names: Array[String] = []
	for i in range(order.size()):
		order_names.append("%d순위 %s" % [i + 1, str(name_map.get(order[i], order[i]))])
	_order_lbl.text = "역순 지명 순서: " + " → ".join(order_names)

	for c in _list_vbox.get_children():
		c.queue_free()

	if _draft_executed:
		var logs: Array = draft_state.get("pick_logs", []) as Array
		for l_var in logs:
			var l: Dictionary = l_var as Dictionary
			var lbl: Label = Label.new()
			lbl.text = "%d순위 [%s] %s (%s) 지명 — 공개평균 %.1f (AI 오차 %+.1f%% | 실제 잠재 %s)" % [
				int(l.get("pick_num", 1)),
				str(l.get("team_name", "")),
				str(l.get("prospect_name", l.get("name", l.get("prospect_id", "")))),
				str(l.get("pos", "")),
				float(l.get("public_avg", 60.0)),
				float(l.get("noise", 0.0)) * 100.0,
				str(l.get("hidden_potential", "?"))
			]
			lbl.add_theme_font_override("font", _font_bold if str(l.get("club_id", "")) == "home" else _font_reg)
			lbl.add_theme_font_size_override("font_size", 9)
			lbl.add_theme_color_override("font_color", Color("#0284C7") if str(l.get("club_id", "")) == "home" else Color("#1E293B"))
			_list_vbox.add_child(lbl)
		_action_btn.visible = false
		_next_season_btn.visible = true
		return

	var prospects: Array = draft_state.get("prospects", []) as Array
	var dm: Object = get_node_or_null("/root/DataManager")
	for p_var in prospects:
		var p: Dictionary = p_var as Dictionary
		var pid: String = str(p.get("id", ""))
		var scouted: bool = bool(p.get("scouted", false))
		var pub: Dictionary = p.get("public_stats", {}) as Dictionary

		var pot_str: String = str(p.get("potential", "?")) if scouted else "?"
		var trait_str: String = "?"
		if scouted:
			var t_arr: Array = p.get("traits", []) as Array
			if t_arr.is_empty():
				trait_str = "없음"
			else:
				var tid: String = str(t_arr[0])
				trait_str = str((dm.call("get_trait", tid) as Dictionary).get("name", tid)) if (dm != null and dm.has_method("get_trait")) else tid

		var is_sel: bool = (_selected_prospect_id == pid)
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(is_sel))
		_list_vbox.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		var portrait: SdPortrait = SdPortrait.new(34.0)
		portrait.configure_player(p, false, "idle")
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var hide_unscouted: bool = not scouted
		portrait.portrait_clicked.connect(func(d: Dictionary) -> void: _detail_modal.open_player(d, false, {}, hide_unscouted))
		row.add_child(portrait)

		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lbl.text = "[%s] %s (%d세) | 점프 %d · 스피드 %d · 체력 %d (평균 %.1f)\n잠재[%s] 특성[%s]" % [
			str(p.get("pos", "OH")), str(p.get("name", pid)), int(p.get("age", 18)),
			int(pub.get("jmp", 60)), int(pub.get("spd", 60)), int(pub.get("sta", 60)),
			float(p.get("public_avg", 60.0)), pot_str, trait_str
		]
		lbl.add_theme_font_override("font", _font_reg)
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", Color("#B45309") if scouted else Color("#1E293B"))
		row.add_child(lbl)

		var scout_btn: Button = Button.new()
		scout_btn.text = "스카우팅" if not scouted else "완료"
		InputHandler.ensure_touch_target(scout_btn, 58.0, 24.0)
		scout_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		scout_btn.disabled = (scouted or tickets <= 0)
		scout_btn.add_theme_font_override("font", _font_bold)
		scout_btn.add_theme_font_size_override("font_size", 8)
		_style_button(scout_btn, false)
		scout_btn.pressed.connect(func() -> void:
			var s_res: Dictionary = ai.scout_prospect(draft_state, pid)
			if bool(s_res.get("ok", false)):
				_status_lbl.text = "스카우팅 완료! 잠재력 [%s] 확인 (남은 조사권 %d회)" % [str(s_res["potential"]), int(s_res["tickets_left"])]
			_refresh_draft()
		)
		row.add_child(scout_btn)

		var pick_btn: Button = Button.new()
		pick_btn.text = "✓ 지명대상" if is_sel else "지명선택"
		InputHandler.ensure_touch_target(pick_btn, 62.0, 24.0)
		pick_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pick_btn.add_theme_font_override("font", _font_bold)
		pick_btn.add_theme_font_size_override("font_size", 8)
		ThemePreset.apply_segment_button_theme(pick_btn, preset, is_sel, Color("#0284C7"), false)
		pick_btn.pressed.connect(func() -> void:
			_selected_prospect_id = pid
			_refresh_draft()
		)
		row.add_child(pick_btn)

	if phase != "offseason":
		_action_btn.disabled = true
		_action_btn.text = "정규시즌 진행 중 (14R 종료 후 개방)"
		ThemePreset.apply_button_theme(_action_btn, preset, false)
		_status_lbl.text = "정규시즌 14주차 종료 후 드래프트가 개막합니다. (현재 조사권 미리 사용 가능)"
	else:
		var has_pick: bool = (_selected_prospect_id != "")
		_action_btn.disabled = not has_pick
		_action_btn.text = "선택 완료 / 역순 드래프트 실행" if has_pick else "지명할 유망주를 먼저 선택하세요"
		ThemePreset.apply_button_theme(_action_btn, preset, has_pick, true, false)
		if _status_lbl.text == "":
			_status_lbl.text = "스카우팅 조사권(5회)으로 유망주 잠재력(?)을 확인한 뒤 지명 대상을 선택하세요."


func _on_execute_draft_pressed() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var ai: AiDirector = gs.get("ai_director") as AiDirector
	var draft_state: Dictionary = gs.call("get_or_create_draft_state") as Dictionary
	var res: Dictionary = ai.execute_rookie_draft(state, draft_state, _selected_prospect_id)
	if bool(res.get("ok", false)):
		_draft_executed = true
		gs.call("save_current")
		_status_lbl.text = "8개 구단 1라운드 역순 신인 드래프트가 완료되었습니다!"
		var logs: Array = res.get("pick_logs", []) as Array
		var reserves_dict: Dictionary = (state.get("roster_management", {}) as Dictionary).get("reserves", {}) as Dictionary
		for l_var in logs:
			var l_row: Dictionary = l_var as Dictionary
			if str(l_row.get("club_id", "")) == "home":
				var picked_id: String = str(l_row.get("prospect_id", ""))
				if reserves_dict.has(picked_id):
					_reveal_overlay.reveal_player(reserves_dict[picked_id] as Dictionary, "ROOKIE DRAFT PICK!")
				break
		_refresh_draft()


func _on_start_next_season_pressed() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	sim.start_next_season(state)
	gs.set("active_draft_state", {})
	gs.call("save_current")
	get_tree().change_scene_to_file("res://ui/Views/HubView.tscn")


func _style_button(btn: Button, is_active: bool) -> void:
	ThemePreset.apply_button_theme(btn, preset, is_active, false, false)
