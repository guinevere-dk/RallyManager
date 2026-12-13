extends Control

## 통합 이적시장 화면: 좌측 시장·코치·드래프트·2군 리스트 / 우측 내 1군 선수단 상시 비교

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)

var _top_info_lbl: Label = Label.new()
var _ban_banner_lbl: Label = Label.new()
var _status_lbl: Label = Label.new()

var _tab_buttons: Dictionary = {}
var _active_tab: String = "fa"

var _left_head_lbl: Label = Label.new()
var _list_vbox: VBoxContainer = VBoxContainer.new()
var _draft_footer: HBoxContainer = HBoxContainer.new()
var _draft_action_btn: Button = Button.new()
var _draft_next_btn: Button = Button.new()

var _my_roster_head_lbl: Label = Label.new()
var _my_roster_pos_lbl: Label = Label.new()
var _my_roster_vbox: VBoxContainer = VBoxContainer.new()

var _selected_prospect_id: String = ""
var _draft_executed: bool = false
var _detail_modal: PlayerDetailModal = PlayerDetailModal.new()
var _reveal_overlay: PlayerRevealOverlay = PlayerRevealOverlay.new()
var _newspaper_modal: NewspaperModal = NewspaperModal.new()
var _pending_breaking: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_active_career()
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null:
		var init_tab: String = str(gs.get("market_initial_tab"))
		if init_tab in ["fa", "coach", "draft", "reserve"]:
			_active_tab = init_tab
		gs.set("market_initial_tab", "")
	_build_ui()
	_refresh_market()


func _ensure_active_career() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null and (gs.get("current_state") as Dictionary).is_empty():
		gs.call("new_career", "rebuild_dynasty", 1, "블루 스톰 VC")


func _build_ui() -> void:
	var stage: Control = ThemePreset.attach_responsive_stage(self, Color("#EAF4FF"))

	# 1. 상단 브로드캐스트 헤더 (y: 0..42)
	var top_panel: PanelContainer = PanelContainer.new()
	top_panel.position = Vector2(0, 0)
	top_panel.size = Vector2(640, 42)
	top_panel.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#06B6D4")))
	stage.add_child(top_panel)

	var top_hbox: HBoxContainer = HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 4)
	top_panel.add_child(top_hbox)

	_top_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_info_lbl.add_theme_font_override("font", ThemePreset.create_stat_font(true))
	_top_info_lbl.add_theme_font_size_override("font_size", 9)
	_top_info_lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
	top_hbox.add_child(_top_info_lbl)

	var tab_specs: Array[Dictionary] = [
		{"key": "fa", "label": "FA 영입", "w": 62.0},
		{"key": "coach", "label": "코치 사단", "w": 64.0},
		{"key": "draft", "label": "드래프트", "w": 58.0},
		{"key": "reserve", "label": "2군 관리", "w": 60.0}
	]
	for ts in tab_specs:
		var btn: Button = Button.new()
		btn.text = str(ts["label"])
		InputHandler.ensure_touch_target(btn, float(ts["w"]), 24.0)
		btn.add_theme_font_override("font", _font_bold)
		btn.add_theme_font_size_override("font_size", 8)
		var tk: String = str(ts["key"])
		btn.pressed.connect(func() -> void:
			_play_click()
			_active_tab = tk
			_refresh_market()
		)
		top_hbox.add_child(btn)
		_tab_buttons[tk] = btn

	var back_btn: Button = Button.new()
	back_btn.text = "허브로"
	InputHandler.ensure_touch_target(back_btn, 48.0, 24.0)
	back_btn.add_theme_font_override("font", _font_bold)
	back_btn.add_theme_font_size_override("font_size", 8)
	_style_button(back_btn, false)
	back_btn.pressed.connect(func() -> void:
		_play_click()
		get_tree().change_scene_to_file("res://ui/Views/HubView.tscn")
	)
	top_hbox.add_child(back_btn)

	# 2. 상단 안내/경고 배너 (y: 44..62)
	_ban_banner_lbl.position = Vector2(8, 44)
	_ban_banner_lbl.size = Vector2(624, 16)
	_ban_banner_lbl.add_theme_font_override("font", _font_bold)
	_ban_banner_lbl.add_theme_font_size_override("font_size", 8)
	_ban_banner_lbl.add_theme_color_override("font_color", Color("#64748B"))
	stage.add_child(_ban_banner_lbl)

	# 3. 좌측 시장·드래프트·2군 패널 (x: 8..374, y: 64..332)
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.position = Vector2(8, 64)
	left_panel.size = Vector2(366, 268)
	left_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	stage.add_child(left_panel)

	var left_vbox: VBoxContainer = VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 4)
	left_panel.add_child(left_vbox)

	_left_head_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_left_head_lbl.add_theme_font_override("font", _font_bold)
	_left_head_lbl.add_theme_font_size_override("font_size", 9)
	_left_head_lbl.add_theme_color_override("font_color", Color("#0284C7"))
	left_vbox.add_child(_left_head_lbl)

	var l_scroll: ScrollContainer = ScrollContainer.new()
	l_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vbox.add_child(l_scroll)

	_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vbox.add_theme_constant_override("separation", 4)
	l_scroll.add_child(_list_vbox)

	_draft_footer.visible = false
	_draft_footer.add_theme_constant_override("separation", 6)
	left_vbox.add_child(_draft_footer)

	_draft_action_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	InputHandler.ensure_touch_target(_draft_action_btn, 200.0, 26.0)
	_draft_action_btn.add_theme_font_override("font", _font_bold)
	_draft_action_btn.add_theme_font_size_override("font_size", 9)
	_draft_action_btn.pressed.connect(_on_execute_draft_pressed)
	_draft_footer.add_child(_draft_action_btn)

	_draft_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_draft_next_btn.text = "비시즌 종료 & 새 시즌 개막!"
	_draft_next_btn.visible = false
	InputHandler.ensure_touch_target(_draft_next_btn, 200.0, 26.0)
	_draft_next_btn.add_theme_font_override("font", _font_bold)
	_draft_next_btn.add_theme_font_size_override("font_size", 9)
	ThemePreset.apply_button_theme(_draft_next_btn, preset, true, true)
	_draft_next_btn.pressed.connect(_on_start_next_season_pressed)
	_draft_footer.add_child(_draft_next_btn)

	# 4. 우측 내 1군 선수단 상시 비교 패널 (x: 380..632, y: 64..332)
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.position = Vector2(380, 64)
	right_panel.size = Vector2(252, 268)
	right_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	stage.add_child(right_panel)

	var right_vbox: VBoxContainer = VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 3)
	right_panel.add_child(right_vbox)

	_my_roster_head_lbl.add_theme_font_override("font", _font_bold)
	_my_roster_head_lbl.add_theme_font_size_override("font_size", 9)
	_my_roster_head_lbl.add_theme_color_override("font_color", Color("#1E293B"))
	right_vbox.add_child(_my_roster_head_lbl)

	_my_roster_pos_lbl.add_theme_font_override("font", _font_bold)
	_my_roster_pos_lbl.add_theme_font_size_override("font_size", 8)
	_my_roster_pos_lbl.add_theme_color_override("font_color", Color("#0284C7"))
	right_vbox.add_child(_my_roster_pos_lbl)

	var r_scroll: ScrollContainer = ScrollContainer.new()
	r_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vbox.add_child(r_scroll)

	_my_roster_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_my_roster_vbox.add_theme_constant_override("separation", 3)
	r_scroll.add_child(_my_roster_vbox)

	# 5. 하단 메시지 바 (y: 336..354)
	_status_lbl.position = Vector2(8, 336)
	_status_lbl.size = Vector2(624, 18)
	_status_lbl.add_theme_font_override("font", _font_bold)
	_status_lbl.add_theme_font_size_override("font_size", 9)
	_status_lbl.add_theme_color_override("font_color", Color("#16A34A"))
	stage.add_child(_status_lbl)
	stage.add_child(_detail_modal)
	stage.add_child(_newspaper_modal)
	stage.add_child(_reveal_overlay)
	_reveal_overlay.reveal_finished.connect(func() -> void:
		if not _pending_breaking.is_empty():
			var gs_b: Object = get_node_or_null("/root/GameState")
			var st_b: Dictionary = (gs_b.get("current_state") as Dictionary) if gs_b != null else {}
			var brk: Dictionary = _pending_breaking
			_pending_breaking = {}
			_newspaper_modal.open_breaking(brk, st_b)
	)
	_newspaper_modal.choice_applied.connect(func(msg: String) -> void:
		_set_status(msg, true)
		_refresh_market()
	)


func _refresh_market() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	var ai: AiDirector = gs.get("ai_director") as AiDirector

	var funds: int = int(club.get("funds", 0))
	var ban_weeks: int = int(club.get("fa_ban_weeks_left", 0))
	var cur_trust: int = int(club.get("owner_trust", 75))
	var roster_cnt: int = sim.get_total_roster_count(state)
	var reserves: Dictionary = (state.get("roster_management", {}) as Dictionary).get("reserves", {}) as Dictionary

	_top_info_lbl.text = "이적시장 | 자금 %d만 | 신뢰 %d | 1군 %d / 2군 %d" % [funds, cur_trust, roster_cnt, reserves.size()]
	if ban_weeks > 0:
		_ban_banner_lbl.text = "⚠️ 구단주 긴급 지원 패널티: %d주간 FA 영입 제한 (2군 승격·매각 가능)" % ban_weeks
		_ban_banner_lbl.add_theme_color_override("font_color", Color("#DC2626"))
	elif roster_cnt <= 7:
		_ban_banner_lbl.text = "⚠️ 1군 최소 인원(7명) 상태: 추가 2군 이동·매각이 차단됩니다."
		_ban_banner_lbl.add_theme_color_override("font_color", Color("#B45309"))
	else:
		_ban_banner_lbl.text = "좌측 시장/2군과 우측 내 1군 선수를 비교하며 팀을 구성하세요. (SD 초상화 터치 시 능력치)"
		_ban_banner_lbl.add_theme_color_override("font_color", Color("#64748B"))

	for k_var in _tab_buttons.keys():
		var k: String = str(k_var)
		_style_button(_tab_buttons[k] as Button, k == _active_tab)

	for c in _list_vbox.get_children():
		c.queue_free()
	_draft_footer.visible = (_active_tab == "draft")

	if _active_tab == "fa":
		_build_fa_tab(gs, state, ai, funds, ban_weeks, cur_trust)
	elif _active_tab == "coach":
		_build_coach_tab(gs, state, club, ai, funds)
	elif _active_tab == "draft":
		_build_draft_tab(gs, state, ai)
	else:
		_build_reserve_tab(gs, state, ai)

	_refresh_my_roster_panel(gs, state, ai)


func _build_fa_tab(gs: Object, state: Dictionary, ai: AiDirector, funds: int, ban_weeks: int, cur_trust: int) -> void:
	_left_head_lbl.text = "FA 자유계약 시장 (즉시 1군 영입 · S급 명성 80+)"
	var fa_pool: Array[Dictionary] = gs.call("get_or_create_fa_pool") as Array[Dictionary]
	for fa in fa_pool:
		var card: PanelContainer = PanelContainer.new()
		var pot: String = str(fa.get("potential", "B"))
		var req_trust: int = int(fa.get("req_owner_trust", 0))
		card.add_theme_stylebox_override("panel", ThemePreset.make_card_style(pot == "S"))
		_list_vbox.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		var portrait: SdPortrait = SdPortrait.new(32.0)
		portrait.configure_player(fa, false, "idle")
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		portrait.portrait_clicked.connect(func(d: Dictionary) -> void: _detail_modal.open_player(d, false))
		row.add_child(portrait)

		var avg_ovr: int = _calc_player_ovr(fa)
		var fee: int = int(fa.get("signing_fee", 300))
		var trust_tag: String = (" · ★명성 %d+" % req_trust) if req_trust > 0 else ""
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lbl.text = "[%s] %s (%d세 · 잠재 %s · OVR %d)\n계약 %d만 / 주급 %d만%s" % [
			str(fa.get("pos", "OH")), str(fa.get("name", "")), int(fa.get("age", 25)),
			pot, avg_ovr, fee, int(fa.get("wage", 25)), trust_tag
		]
		lbl.add_theme_font_override("font", _font_bold if pot == "S" else _font_reg)
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", Color("#C2410C") if pot == "S" else Color("#1E293B"))
		row.add_child(lbl)

		var sign_btn: Button = Button.new()
		sign_btn.text = "영입"
		InputHandler.ensure_touch_target(sign_btn, 48.0, 24.0)
		sign_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sign_btn.add_theme_font_override("font", _font_bold)
		sign_btn.add_theme_font_size_override("font_size", 8)
		sign_btn.disabled = (ban_weeks > 0 or funds < fee or (req_trust > 0 and cur_trust < req_trust))
		ThemePreset.apply_button_theme(sign_btn, preset, not sign_btn.disabled, pot == "S")
		var fa_copy: Dictionary = fa
		sign_btn.pressed.connect(func() -> void:
			_play_click()
			var res: Dictionary = ai.sign_fa_player(state, fa_copy)
			if bool(res.get("ok", false)):
				fa_pool.erase(fa_copy)
				_pending_breaking = NewsService.generate_transfer_breaking(state, "fa_sign", fa_copy, fee)
				gs.call("save_current")
				_set_status("FA 영입 완료: %s" % str(fa_copy.get("name", "")), true)
				_reveal_overlay.reveal_player(fa_copy, "FA SIGNING COMPLETE!")
			else:
				_set_status(str(res.get("message", "영입 실패")), false)
			_refresh_market()
		)
		row.add_child(sign_btn)


func _build_coach_tab(gs: Object, state: Dictionary, club: Dictionary, ai: AiDirector, funds: int) -> void:
	_left_head_lbl.text = "4인 코치 사단 (전술 해금 및 스탯 성장 보정)"
	var coaches: Dictionary = club.get("coaches", {}) as Dictionary
	var role_names: Dictionary = {"head": "수석", "offense": "공격", "defense": "수비", "fitness": "피지컬"}
	for role_key in ["head", "offense", "defense", "fitness"]:
		var cur_c: Variant = coaches.get(role_key, null)
		var is_hired: bool = typeof(cur_c) == TYPE_DICTIONARY
		var c_card: PanelContainer = PanelContainer.new()
		c_card.add_theme_stylebox_override("panel", ThemePreset.make_card_style(is_hired, Color("#0EA5E9") if is_hired else Color("#CBD5E1")))
		_list_vbox.add_child(c_card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		c_card.add_child(row)

		var c_txt: String = "공석"
		if is_hired:
			var cd: Dictionary = cur_c as Dictionary
			var c_port: SdPortrait = SdPortrait.new(28.0)
			c_port.clickable = false
			c_port.configure_coach(cd, role_key)
			c_port.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(c_port)
			c_txt = "[%s급] %s (주급 %d만)" % [str(cd.get("grade", "B")), str(cd.get("name", "")), int(cd.get("wage", 0))]
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lbl.text = "현재 %s코치: %s" % [str(role_names[role_key]), c_txt]
		lbl.add_theme_font_override("font", _font_bold)
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", Color("#0284C7") if is_hired else Color("#64748B"))
		row.add_child(lbl)

		if is_hired:
			var fire_btn: Button = Button.new()
			fire_btn.text = "해고"
			InputHandler.ensure_touch_target(fire_btn, 44.0, 22.0)
			fire_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			fire_btn.add_theme_font_override("font", _font_bold)
			fire_btn.add_theme_font_size_override("font_size", 8)
			_style_button(fire_btn, false)
			var rk: String = role_key
			fire_btn.pressed.connect(func() -> void:
				_play_click()
				ai.fire_coach(state, rk)
				gs.call("save_current")
				_set_status("%s코치 해고 완료" % str(role_names[rk]), true)
				_refresh_market()
			)
			row.add_child(fire_btn)

	var dm: Object = get_node_or_null("/root/DataManager")
	var pool: Array = (dm.call("get_coach_pool", "") as Array) if (dm != null and dm.has_method("get_coach_pool")) else []
	for c_var in pool:
		var cd: Dictionary = c_var as Dictionary
		var r_key: String = str(cd.get("role", "head"))
		var card2: PanelContainer = PanelContainer.new()
		card2.add_theme_stylebox_override("panel", ThemePreset.make_card_style(false))
		_list_vbox.add_child(card2)

		var row2: HBoxContainer = HBoxContainer.new()
		row2.add_theme_constant_override("separation", 6)
		card2.add_child(row2)

		var p_coach: SdPortrait = SdPortrait.new(30.0)
		p_coach.clickable = false
		p_coach.configure_coach(cd, r_key)
		p_coach.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row2.add_child(p_coach)

		var pb_name: String = _resolve_playbook_name(dm, str(cd.get("unlock_playbook_id", "")))
		var unlock_str: String = (" | 해금: %s" % pb_name) if pb_name != "" else ""
		var lbl2: Label = Label.new()
		lbl2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lbl2.text = "[%s급 %s] %s\n계약 %d만 / 주급 %d만%s" % [
			str(cd.get("grade", "B")), str(role_names.get(r_key, r_key)), str(cd.get("name", "")),
			int(cd.get("signing_fee", 300)), int(cd.get("wage", 30)), unlock_str
		]
		lbl2.add_theme_font_override("font", _font_reg)
		lbl2.add_theme_font_size_override("font_size", 8)
		lbl2.add_theme_color_override("font_color", Color("#1E293B"))
		row2.add_child(lbl2)

		var hire_btn: Button = Button.new()
		hire_btn.text = "고용"
		InputHandler.ensure_touch_target(hire_btn, 44.0, 22.0)
		hire_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hire_btn.add_theme_font_override("font", _font_bold)
		hire_btn.add_theme_font_size_override("font_size", 8)
		hire_btn.disabled = (funds < int(cd.get("signing_fee", 300)))
		_style_button(hire_btn, not hire_btn.disabled)
		var cd_copy: Dictionary = cd
		hire_btn.pressed.connect(func() -> void:
			_play_click()
			var res: Dictionary = ai.hire_coach(state, r_key, cd_copy, 4)
			if bool(res.get("ok", false)):
				gs.call("save_current")
				_set_status("코치 선임 완료: %s" % str(cd_copy.get("name", "")), true)
			else:
				_set_status(str(res.get("message", "고용 실패")), false)
			_refresh_market()
		)
		row2.add_child(hire_btn)


func _build_draft_tab(gs: Object, state: Dictionary, ai: AiDirector) -> void:
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var phase: String = str(meta.get("phase", "regular"))
	var draft_state: Dictionary = gs.call("get_or_create_draft_state") as Dictionary
	var tickets: int = int(draft_state.get("scouting_tickets_left", 5))
	var order: Array[String] = ai.get_reverse_draft_order(state)
	var home_pick_order: int = order.find("home") + 1
	_left_head_lbl.text = "신인 드래프트 (조사권 %d/5 · 지명순번 %d순위 · 입단 시 2군 합류)" % [tickets, maxi(1, home_pick_order)]

	if _draft_executed:
		var logs: Array = draft_state.get("pick_logs", []) as Array
		for l_var in logs:
			var l: Dictionary = l_var as Dictionary
			var lbl: Label = Label.new()
			lbl.text = "%d순위 [%s] %s(%s) — 평균 %.1f (AI 오차 %+.1f%% | 잠재 %s)" % [
				int(l.get("pick_num", 1)), str(l.get("team_name", "")), str(l.get("prospect_id", "")),
				str(l.get("pos", "")), float(l.get("public_avg", 60.0)),
				float(l.get("noise", 0.0)) * 100.0, str(l.get("hidden_potential", "?"))
			]
			lbl.add_theme_font_override("font", _font_bold if str(l.get("club_id", "")) == "home" else _font_reg)
			lbl.add_theme_font_size_override("font_size", 8)
			lbl.add_theme_color_override("font_color", Color("#0284C7") if str(l.get("club_id", "")) == "home" else Color("#1E293B"))
			_list_vbox.add_child(lbl)
		_draft_action_btn.visible = false
		_draft_next_btn.visible = true
		return

	_draft_action_btn.visible = true
	_draft_next_btn.visible = false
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
		card.add_theme_stylebox_override("panel", ThemePreset.make_card_style(is_sel))
		_list_vbox.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		card.add_child(row)

		var portrait: SdPortrait = SdPortrait.new(30.0)
		portrait.configure_player(p, false, "idle")
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var hide_unscouted: bool = not scouted
		portrait.portrait_clicked.connect(func(d: Dictionary) -> void: _detail_modal.open_player(d, false, {}, hide_unscouted))
		row.add_child(portrait)

		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lbl.text = "[%s] %s (%d세) | 점%d 속%d 체%d\n잠재[%s] 특성[%s]" % [
			str(p.get("pos", "OH")), str(p.get("name", pid)), int(p.get("age", 18)),
			int(pub.get("jmp", 60)), int(pub.get("spd", 60)), int(pub.get("sta", 60)),
			pot_str, trait_str
		]
		lbl.add_theme_font_override("font", _font_reg)
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", Color("#B45309") if scouted else Color("#1E293B"))
		row.add_child(lbl)

		var scout_btn: Button = Button.new()
		scout_btn.text = "조사" if not scouted else "완료"
		InputHandler.ensure_touch_target(scout_btn, 40.0, 22.0)
		scout_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		scout_btn.disabled = (scouted or tickets <= 0)
		scout_btn.add_theme_font_override("font", _font_bold)
		scout_btn.add_theme_font_size_override("font_size", 8)
		_style_button(scout_btn, false)
		scout_btn.pressed.connect(func() -> void:
			_play_click()
			var s_res: Dictionary = ai.scout_prospect(draft_state, pid)
			if bool(s_res.get("ok", false)):
				_set_status("스카우팅 완료: 잠재력 [%s] 확인 (남은 조사권 %d회)" % [str(s_res["potential"]), int(s_res["tickets_left"])], true)
			_refresh_market()
		)
		row.add_child(scout_btn)

		var pick_btn: Button = Button.new()
		pick_btn.text = "✓선택" if is_sel else "선택"
		InputHandler.ensure_touch_target(pick_btn, 44.0, 22.0)
		pick_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pick_btn.add_theme_font_override("font", _font_bold)
		pick_btn.add_theme_font_size_override("font_size", 8)
		ThemePreset.apply_button_theme(pick_btn, preset, is_sel, true)
		pick_btn.pressed.connect(func() -> void:
			_play_click()
			_selected_prospect_id = pid
			_refresh_market()
		)
		row.add_child(pick_btn)

	if phase != "offseason":
		_draft_action_btn.disabled = true
		_draft_action_btn.text = "정규시즌 진행 중 (7R 종료 후 비시즌 개방)"
		ThemePreset.apply_button_theme(_draft_action_btn, preset, false)
	else:
		var has_pick: bool = (_selected_prospect_id != "")
		_draft_action_btn.disabled = not has_pick
		_draft_action_btn.text = "선택 완료 / 역순 드래프트 실행" if has_pick else "지명할 유망주를 먼저 선택하세요"
		ThemePreset.apply_button_theme(_draft_action_btn, preset, has_pick, true, true)


func _build_reserve_tab(gs: Object, state: Dictionary, ai: AiDirector) -> void:
	_left_head_lbl.text = "2군 육성군 (훈련 성장률 1군 대비 30% · 주급 50% · 드래프트 신인 합류)"
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var reserves: Dictionary = roster.get("reserves", {}) as Dictionary
	var reserve_ids: Array = roster.get("reserve_ids", []) as Array
	if reserve_ids.is_empty():
		for rpid_var in reserves.keys():
			reserve_ids.append(str(rpid_var))

	if reserve_ids.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "현재 2군 소속 선수가 없습니다.\n우측 1군 선수단에서 [2군↓]로 내리거나\n드래프트로 신인을 지명해 2군에서 육성할 수 있습니다."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_override("font", _font_reg)
		empty_lbl.add_theme_font_size_override("font_size", 9)
		empty_lbl.add_theme_color_override("font_color", Color("#64748B"))
		_list_vbox.add_child(empty_lbl)
		return

	for rid_var in reserve_ids:
		var rid: String = str(rid_var)
		if not reserves.has(rid):
			continue
		var rp: Dictionary = reserves[rid] as Dictionary
		var pot: String = str(rp.get("potential", "B"))
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", ThemePreset.make_card_style(pot == "S"))
		_list_vbox.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		var portrait: SdPortrait = SdPortrait.new(32.0)
		portrait.configure_player(rp, false, "idle")
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		portrait.portrait_clicked.connect(func(d: Dictionary) -> void: _detail_modal.open_player(d, false))
		row.add_child(portrait)

		var ovr: int = _calc_player_ovr(rp)
		var res_wage: int = maxi(5, roundi(float(rp.get("wage", 14)) * 0.5))
		var sale_price: int = ai.estimate_sale_price(rp)
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lbl.text = "[%s] %s (%d세 · 잠재 %s · OVR %d)\n2군 주급 %d만 / 매각가 +%d만" % [
			str(rp.get("pos", "OH")), str(rp.get("name", rid)), int(rp.get("age", 19)),
			pot, ovr, res_wage, sale_price
		]
		lbl.add_theme_font_override("font", _font_bold if pot == "S" else _font_reg)
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", Color("#C2410C") if pot == "S" else Color("#1E293B"))
		row.add_child(lbl)

		var call_btn: Button = Button.new()
		call_btn.text = "콜업↑"
		InputHandler.ensure_touch_target(call_btn, 46.0, 24.0)
		call_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		call_btn.add_theme_font_override("font", _font_bold)
		call_btn.add_theme_font_size_override("font_size", 8)
		_style_button(call_btn, true)
		call_btn.pressed.connect(func() -> void:
			_play_click()
			var res: Dictionary = ai.promote_from_reserve(state, rid)
			if bool(res.get("ok", false)):
				gs.call("save_current")
				_set_status("1군 콜업 완료: %s" % str(rp.get("name", rid)), true)
				_reveal_overlay.reveal_player(rp, "CALL-UP TO 1ST SQUAD!")
			else:
				_set_status(str(res.get("message", "콜업 실패")), false)
			_refresh_market()
		)
		row.add_child(call_btn)

		var sell_btn: Button = Button.new()
		sell_btn.text = "매각"
		sell_btn.tooltip_text = "이적시장 매각 (+%d만 원)" % sale_price
		InputHandler.ensure_touch_target(sell_btn, 42.0, 24.0)
		sell_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sell_btn.add_theme_font_override("font", _font_bold)
		sell_btn.add_theme_font_size_override("font_size", 8)
		ThemePreset.apply_button_theme(sell_btn, preset, true, true)
		sell_btn.pressed.connect(func() -> void:
			_play_click()
			var res: Dictionary = ai.sell_player(state, rid, true)
			if bool(res.get("ok", false)):
				var brk: Dictionary = NewsService.generate_transfer_breaking(state, "sell", rp, int(res.get("price", 0)))
				gs.call("save_current")
				_set_status("2군 선수 매각: %s (+%d만 원)" % [str(res.get("player_name", "")), int(res.get("price", 0))], true)
				_newspaper_modal.open_breaking(brk, state)
			else:
				_set_status(str(res.get("message", "매각 실패")), false)
			_refresh_market()
		)
		row.add_child(sell_btn)


func _refresh_my_roster_panel(gs: Object, state: Dictionary, ai: AiDirector) -> void:
	for c in _my_roster_vbox.get_children():
		c.queue_free()
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var libero_id: String = str(roster.get("libero_id", ""))
	var pos_counts: Dictionary = {"S": 0, "OH": 0, "OP": 0, "MB": 0, "L": 0}
	for pid_var in players.keys():
		var ps: String = str((players[pid_var] as Dictionary).get("pos", "OH"))
		pos_counts[ps] = int(pos_counts.get(ps, 0)) + 1

	_my_roster_head_lbl.text = "내 1군 선수단 (%d명 · 최소 7명)" % players.size()
	_my_roster_pos_lbl.text = "S:%d  OH:%d  OP:%d  MB:%d  L:%d" % [
		int(pos_counts["S"]), int(pos_counts["OH"]), int(pos_counts["OP"]),
		int(pos_counts["MB"]), int(pos_counts["L"])
	]

	var can_move_out: bool = (players.size() > 7)
	for pid_var in players.keys():
		var pid: String = str(pid_var)
		var p: Dictionary = players[pid] as Dictionary
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", ThemePreset.make_card_style(false))
		_my_roster_vbox.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		card.add_child(row)

		var portrait: SdPortrait = SdPortrait.new(28.0)
		portrait.configure_player(p, false, "idle")
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		portrait.portrait_clicked.connect(func(d: Dictionary) -> void: _detail_modal.open_player(d, false))
		row.add_child(portrait)

		var ovr: int = _calc_player_ovr(p)
		var sale_price: int = ai.estimate_sale_price(p)
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lbl.text = "[%s] %s%s\nOVR %d · %s · %d만" % [
			str(p.get("pos", "OH")), _short_name(str(p.get("name", pid))),
			"★" if pid == libero_id else "", ovr, str(p.get("potential", "B")), int(p.get("wage", 20))
		]
		lbl.add_theme_font_override("font", _font_reg)
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", Color("#1E293B"))
		row.add_child(lbl)

		var act_col: HBoxContainer = HBoxContainer.new()
		act_col.add_theme_constant_override("separation", 3)
		act_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(act_col)

		var demote_btn: Button = Button.new()
		demote_btn.text = "2군↓"
		demote_btn.tooltip_text = "2군으로 내리기"
		InputHandler.ensure_touch_target(demote_btn, 36.0, 22.0)
		demote_btn.add_theme_font_override("font", _font_bold)
		demote_btn.add_theme_font_size_override("font_size", 7)
		demote_btn.disabled = not can_move_out
		_style_button(demote_btn, false)
		demote_btn.pressed.connect(func() -> void:
			_play_click()
			var res: Dictionary = ai.demote_to_reserve(state, pid)
			if bool(res.get("ok", false)):
				gs.call("save_current")
				_set_status("2군 이동 완료: %s" % str(p.get("name", pid)), true)
			else:
				_set_status(str(res.get("message", "2군 이동 불가")), false)
			_refresh_market()
		)
		act_col.add_child(demote_btn)

		var sell_btn: Button = Button.new()
		sell_btn.text = "매각"
		sell_btn.tooltip_text = "이적시장 매각 (+%d만 원)" % sale_price
		InputHandler.ensure_touch_target(sell_btn, 34.0, 22.0)
		sell_btn.add_theme_font_override("font", _font_bold)
		sell_btn.add_theme_font_size_override("font_size", 7)
		sell_btn.disabled = not can_move_out
		_style_button(sell_btn, false)
		sell_btn.pressed.connect(func() -> void:
			_play_click()
			var res: Dictionary = ai.sell_player(state, pid, false)
			if bool(res.get("ok", false)):
				var brk: Dictionary = NewsService.generate_transfer_breaking(state, "sell", p, int(res.get("price", 0)))
				gs.call("save_current")
				_set_status("1군 선수 매각: %s (+%d만 원)" % [str(res.get("player_name", "")), int(res.get("price", 0))], true)
				_newspaper_modal.open_breaking(brk, state)
			else:
				_set_status(str(res.get("message", "매각 불가")), false)
			_refresh_market()
		)
		act_col.add_child(sell_btn)


func _on_execute_draft_pressed() -> void:
	_play_click()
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
		_set_status("드래프트 완료! 지명 신인은 [2군 관리] 탭에 합류했습니다.", true)
		var logs: Array = res.get("pick_logs", []) as Array
		var reserves_dict: Dictionary = (state.get("roster_management", {}) as Dictionary).get("reserves", {}) as Dictionary
		for l_var in logs:
			var l_row: Dictionary = l_var as Dictionary
			if str(l_row.get("club_id", "")) == "home":
				var picked_id: String = str(l_row.get("prospect_id", ""))
				if reserves_dict.has(picked_id):
					var drafted_p: Dictionary = reserves_dict[picked_id] as Dictionary
					_pending_breaking = NewsService.generate_transfer_breaking(state, "draft", drafted_p, 0)
					_reveal_overlay.reveal_player(drafted_p, "ROOKIE DRAFT PICK!")
				break
		_refresh_market()


func _on_start_next_season_pressed() -> void:
	_play_click()
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	sim.run_offseason_events(state, 3)
	sim.start_next_season(state)
	gs.set("active_draft_state", {})
	gs.call("save_current")
	get_tree().change_scene_to_file("res://ui/Views/HubView.tscn")


func _calc_player_ovr(p: Dictionary) -> int:
	var st: Dictionary = p.get("stats", {}) as Dictionary
	var total: float = 0.0
	for sk in ["pwr", "rcv", "set", "blk", "srv", "spd"]:
		total += float(st.get(sk, 65))
	return roundi(total / 6.0)


func _short_name(full_name: String) -> String:
	var parts: PackedStringArray = full_name.split(" ")
	return parts[parts.size() - 1] if parts.size() > 1 else full_name


func _resolve_playbook_name(dm: Object, pb_id: String) -> String:
	if pb_id == "":
		return ""
	if dm != null and dm.has_method("get_playbook"):
		var pb: Dictionary = dm.call("get_playbook", pb_id) as Dictionary
		if not pb.is_empty():
			return str(pb.get("name", pb_id))
	return pb_id


func _set_status(msg: String, is_ok: bool) -> void:
	_status_lbl.text = msg
	_status_lbl.add_theme_color_override("font_color", Color("#16A34A") if is_ok else Color("#DC2626"))


func _play_click() -> void:
	var sm: Object = get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.call("play_click")


func _style_button(btn: Button, is_active: bool) -> void:
	ThemePreset.apply_button_theme(btn, preset, is_active)
