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
var _selected_coach_candidate: Dictionary = {}
var _draft_executed: bool = false
var _detail_modal: PlayerDetailModal = PlayerDetailModal.new()
var _reveal_overlay: PlayerRevealOverlay = PlayerRevealOverlay.new()
var _newspaper_modal: NewspaperModal = NewspaperModal.new()
var _pending_breaking: Dictionary = {}
var _confirm_modal: PanelContainer = PanelContainer.new()
var _confirm_title_lbl: Label = Label.new()
var _confirm_body_lbl: Label = Label.new()
var _confirm_ok_btn: Button = Button.new()
var _confirm_callback: Callable = Callable()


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
		gs.call("new_career", "rebuild_dynasty", 1, "와일드카드 VC")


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
		var ul: ColorRect = ColorRect.new()
		ul.name = "Underline"
		ul.color = Color("#38BDF8")
		ul.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		ul.offset_top = -2.0
		ul.offset_bottom = 0.0
		ul.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ul.visible = false
		btn.add_child(ul)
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
	ThemePreset.apply_header_button_theme(back_btn, preset, false)
	back_btn.pressed.connect(func() -> void:
		_play_click()
		var gs_b: Object = get_node_or_null("/root/GameState")
		if gs_b != null and gs_b.has_method("change_scene_smooth"):
			gs_b.call("change_scene_smooth", "res://ui/Views/HubView.tscn")
		else:
			get_tree().change_scene_to_file("res://ui/Views/HubView.tscn")
	)
	top_hbox.add_child(back_btn)

	# 2. 상단 안내/경고 배너 (y: 44..62)
	var ban_bar: PanelContainer = PanelContainer.new()
	ban_bar.position = Vector2(8, 44)
	ban_bar.size = Vector2(624, 19)
	var ban_sb: StyleBoxFlat = ThemePreset.make_subcard_style(false, Color("#F8FAFC"), Color("#E2E8F0"))
	ban_sb.content_margin_left = 8.0
	ban_sb.content_margin_right = 8.0
	ban_sb.content_margin_top = 1.0
	ban_sb.content_margin_bottom = 1.0
	ban_bar.add_theme_stylebox_override("panel", ban_sb)
	stage.add_child(ban_bar)

	_ban_banner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ban_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ban_banner_lbl.add_theme_font_override("font", _font_bold)
	_ban_banner_lbl.add_theme_font_size_override("font_size", 8)
	_ban_banner_lbl.add_theme_color_override("font_color", Color("#64748B"))
	ban_bar.add_child(_ban_banner_lbl)

	# 3. 좌측 시장·드래프트·2군 패널 (x: 8..374, y: 66..332)
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.position = Vector2(8, 66)
	left_panel.size = Vector2(366, 266)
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
	l_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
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

	# 4. 우측 내 1군 선수단 상시 비교 패널 (x: 380..632, y: 66..332)
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.position = Vector2(380, 66)
	right_panel.size = Vector2(252, 266)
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
	r_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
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
	_build_confirm_modal(stage)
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

	_top_info_lbl.text = "이적시장 | 자금 %s | 신뢰 %d | 1군 %d / 2군 %d" % [ThemePreset.format_money(funds), cur_trust, roster_cnt, reserves.size()]
	if ban_weeks > 0:
		_ban_banner_lbl.text = "⚠️ 구단주 긴급 지원 패널티: %d주간 FA 영입 제한 (2군 승격·매각 가능)" % ban_weeks
		_ban_banner_lbl.add_theme_color_override("font_color", Color("#DC2626"))
	elif roster_cnt <= 7:
		_ban_banner_lbl.text = "⚠️ 1군 최소 인원(7명) 상태: 추가 2군 이동·매각이 차단됩니다."
		_ban_banner_lbl.add_theme_color_override("font_color", Color("#B45309"))
	elif _active_tab == "coach":
		_ban_banner_lbl.text = "좌측 영입 후보를 선택하면 우측 현재 코치진 4자리와 비교 후 바로 선임할 수 있습니다."
		_ban_banner_lbl.add_theme_color_override("font_color", Color("#64748B"))
	else:
		_ban_banner_lbl.text = "좌측 시장/2군과 우측 내 1군 선수를 비교하며 팀을 구성하세요. (SD 초상화 터치 시 능력치)"
		_ban_banner_lbl.add_theme_color_override("font_color", Color("#64748B"))

	for k_var in _tab_buttons.keys():
		var k: String = str(k_var)
		var is_act: bool = (k == _active_tab)
		var tbtn: Button = _tab_buttons[k] as Button
		ThemePreset.apply_header_button_theme(tbtn, preset, is_act, Color("#0284C7"))
		var ul_node: Node = tbtn.get_node_or_null("Underline")
		if ul_node is Control:
			(ul_node as Control).visible = is_act

	ThemePreset.clear_children(_list_vbox)
	ThemePreset.clear_children(_my_roster_vbox)
	_draft_footer.visible = (_active_tab == "draft")

	if _active_tab == "fa":
		_build_fa_tab(gs, state, ai, funds, ban_weeks, cur_trust)
		_refresh_my_roster_panel(gs, state, ai)
	elif _active_tab == "coach":
		_build_coach_tab(club, funds)
		_refresh_coach_roster_panel(gs, state, club, ai, funds)
	elif _active_tab == "draft":
		_build_draft_tab(gs, state, ai)
		_refresh_my_roster_panel(gs, state, ai)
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
		card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(pot == "S", Color("#FFF7ED") if pot == "S" else Color("#F8FAFC"), Color("#FB923C") if pot == "S" else Color("#E2E8F0")))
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
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = "[%s] %s (%d세 · 잠재 %s · OVR %d)\n계약 %s / 주급 %s%s" % [
			str(fa.get("pos", "OH")), str(fa.get("name", "")), int(fa.get("age", 25)),
			pot, avg_ovr, ThemePreset.format_money(fee), ThemePreset.format_money(int(fa.get("wage", 25))), trust_tag
		]
		ThemePreset.apply_font_token(lbl, "stat", 8)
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


func _coach_role_effect_desc(dm: Object, role_key: String, cd: Dictionary = {}) -> String:
	var pb_id: String = str(cd.get("unlock_playbook_id", ""))
	var pb_str: String = ""
	if pb_id != "":
		pb_str = " · 해금:%s" % _resolve_playbook_name(dm, pb_id)
	if role_key == "head":
		return "전술 해금 · 실시간 경기 조언" + pb_str
	if role_key == "offense":
		return "공격 훈련 성장률 +15%" + pb_str
	if role_key == "defense":
		return "수비 훈련 성장률 +15%" + pb_str
	return "주간 훈련 피로도 -40%" + pb_str


func _is_coach_already_hired(club: Dictionary, cand: Dictionary) -> bool:
	var coaches: Dictionary = club.get("coaches", {}) as Dictionary
	var r_key: String = str(cand.get("role", "head"))
	var cur_v: Variant = coaches.get(r_key, null)
	if typeof(cur_v) != TYPE_DICTIONARY:
		return false
	var cur: Dictionary = cur_v as Dictionary
	var cid: String = str(cand.get("id", ""))
	var cname: String = str(cand.get("name", ""))
	return (cid != "" and cid == str(cur.get("id", ""))) or (cname != "" and cname == str(cur.get("name", "")))


func _build_coach_tab(club: Dictionary, funds: int) -> void:
	_left_head_lbl.text = "코치 영입 후보 (후보 선택 시 우측 현재 코치진과 비교)"
	var dm: Object = get_node_or_null("/root/DataManager")
	var pool: Array = (dm.call("get_coach_pool", "") as Array) if (dm != null and dm.has_method("get_coach_pool")) else []
	var role_names: Dictionary = {"head": "수석", "offense": "공격", "defense": "수비", "fitness": "피지컬"}
	var sel_key: String = str(_selected_coach_candidate.get("id", _selected_coach_candidate.get("name", "")))

	for c_var in pool:
		var cd: Dictionary = c_var as Dictionary
		var r_key: String = str(cd.get("role", "head"))
		var already_hired: bool = _is_coach_already_hired(club, cd)
		var c_key: String = str(cd.get("id", cd.get("name", "")))
		var is_sel: bool = (not already_hired and sel_key != "" and sel_key == c_key)

		var card2: PanelContainer = PanelContainer.new()
		card2.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(is_sel))
		_list_vbox.add_child(card2)

		var row2: HBoxContainer = HBoxContainer.new()
		row2.add_theme_constant_override("separation", 6)
		card2.add_child(row2)

		var p_coach: SdPortrait = SdPortrait.new(30.0)
		p_coach.clickable = false
		p_coach.configure_coach(cd, r_key)
		p_coach.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row2.add_child(p_coach)

		var fee_v: int = int(cd.get("signing_fee", 300))
		var wage_v: int = int(cd.get("wage", 30))
		var eff_desc: String = _coach_role_effect_desc(dm, r_key, cd)
		var lbl2: Label = Label.new()
		lbl2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lbl2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl2.text = "[%s급 %s] %s\n계약 %s / 주급 %s · %s" % [
			str(cd.get("grade", "B")), str(role_names.get(r_key, r_key)), str(cd.get("name", "")),
			ThemePreset.format_money(fee_v), ThemePreset.format_money(wage_v), eff_desc
		]
		ThemePreset.apply_font_token(lbl2, "stat", 8)
		lbl2.add_theme_color_override("font_color", Color("#64748B") if already_hired else Color("#1E293B"))
		row2.add_child(lbl2)

		var pick_btn: Button = Button.new()
		if already_hired:
			pick_btn.text = "고용 중"
			pick_btn.disabled = true
			_style_button(pick_btn, false)
		else:
			pick_btn.text = "✓ 비교중" if is_sel else ("비교" if funds >= fee_v else "자금부족")
			ThemePreset.apply_segment_button_theme(pick_btn, preset, is_sel, Color("#0284C7"), false)
		InputHandler.ensure_touch_target(pick_btn, 52.0, 22.0)
		pick_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pick_btn.add_theme_font_override("font", _font_bold)
		pick_btn.add_theme_font_size_override("font_size", 8)
		var cd_copy: Dictionary = cd.duplicate(true)
		pick_btn.pressed.connect(func() -> void:
			_play_click()
			_selected_coach_candidate = cd_copy
			_refresh_market()
		)
		row2.add_child(pick_btn)


func _refresh_coach_roster_panel(gs: Object, state: Dictionary, club: Dictionary, ai: AiDirector, funds: int) -> void:
	ThemePreset.clear_children(_my_roster_vbox)
	_my_roster_head_lbl.text = "현재 코치진 (4자리)"
	_my_roster_pos_lbl.text = "수석 · 공격 · 수비 · 피지컬 전담 스태프"

	var dm: Object = get_node_or_null("/root/DataManager")
	var coaches: Dictionary = club.get("coaches", {}) as Dictionary
	var role_names: Dictionary = {"head": "수석코치", "offense": "공격코치", "defense": "수비코치", "fitness": "피지컬코치"}
	var grade_rank: Dictionary = {"S": 4, "A": 3, "B": 2, "C": 1}
	var cand_role: String = str(_selected_coach_candidate.get("role", ""))

	for role_key in ["head", "offense", "defense", "fitness"]:
		var cur_v: Variant = coaches.get(role_key, null)
		var is_hired: bool = typeof(cur_v) == TYPE_DICTIONARY
		var matches_cand: bool = (not _selected_coach_candidate.is_empty() and cand_role == role_key)

		var slot_card: PanelContainer = PanelContainer.new()
		slot_card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(matches_cand, Color("#EFF6FF") if matches_cand else Color("#F8FAFC"), Color("#0284C7") if (is_hired or matches_cand) else Color("#E2E8F0")))
		_my_roster_vbox.add_child(slot_card)

		var slot_v: VBoxContainer = VBoxContainer.new()
		slot_v.add_theme_constant_override("separation", 4)
		slot_card.add_child(slot_v)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		slot_v.add_child(row)

		if is_hired:
			var cd: Dictionary = cur_v as Dictionary
			var port: SdPortrait = SdPortrait.new(28.0)
			port.clickable = false
			port.configure_coach(cd, role_key)
			port.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(port)

			var c_lbl: Label = Label.new()
			c_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			c_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			c_lbl.text = "%s · [%s급] %s\n주급 %s · %s" % [
				str(role_names[role_key]), str(cd.get("grade", "B")), str(cd.get("name", "")),
				ThemePreset.format_money(int(cd.get("wage", 0))), _coach_role_effect_desc(dm, role_key, cd)
			]
			ThemePreset.apply_font_token(c_lbl, "stat", 8)
			c_lbl.add_theme_color_override("font_color", Color("#0F172A"))
			row.add_child(c_lbl)

			var fire_btn: Button = Button.new()
			fire_btn.text = "해고"
			InputHandler.ensure_touch_target(fire_btn, 42.0, 22.0)
			fire_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			fire_btn.add_theme_font_size_override("font_size", 8)
			ThemePreset.apply_danger_button_theme(fire_btn, preset)
			var rk: String = role_key
			var cname: String = str(cd.get("name", ""))
			fire_btn.pressed.connect(func() -> void:
				_play_click()
				_open_confirm_modal(
					"코치 해고 확인",
					"[%s] %s 코치를 해고하시겠습니까?\n계약금 환급 없이 즉시 공석 처리됩니다." % [str(role_names[rk]), cname],
					"해고 확정",
					func() -> void:
						ai.fire_coach(state, rk)
						gs.call("save_current")
						_set_status("%s 해고 완료" % cname, true)
						_refresh_market()
				)
			)
			row.add_child(fire_btn)
		else:
			var emp_lbl: Label = Label.new()
			emp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			emp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			emp_lbl.text = "%s · 공석\n고용 시: %s" % [str(role_names[role_key]), _coach_role_effect_desc(dm, role_key)]
			ThemePreset.apply_font_token(emp_lbl, "body", 8)
			emp_lbl.add_theme_color_override("font_color", Color("#64748B"))
			row.add_child(emp_lbl)

		if matches_cand:
			var cand: Dictionary = _selected_coach_candidate
			var c_grade: String = str(cand.get("grade", "B"))
			var c_wage: int = int(cand.get("wage", 30))
			var c_fee: int = int(cand.get("signing_fee", 300))
			var cmp_str: String = ""
			if is_hired:
				var cur_d: Dictionary = cur_v as Dictionary
				var d_w: int = c_wage - int(cur_d.get("wage", 0))
				var g_diff: int = int(grade_rank.get(c_grade, 2)) - int(grade_rank.get(str(cur_d.get("grade", "B")), 2))
				var g_tag: String = "등급↑" if g_diff > 0 else ("등급↓" if g_diff < 0 else "동일등급")
				cmp_str = "▶ 후보: [%s급] %s (%s · 주급 %+d만원)" % [c_grade, str(cand.get("name", "")), g_tag, d_w]
			else:
				cmp_str = "▶ 후보: [%s급] %s (계약 %s / 주급 %s)" % [c_grade, str(cand.get("name", "")), ThemePreset.format_money(c_fee), ThemePreset.format_money(c_wage)]

			var cmp_row: HBoxContainer = HBoxContainer.new()
			cmp_row.add_theme_constant_override("separation", 4)
			slot_v.add_child(cmp_row)

			var cmp_lbl: Label = Label.new()
			cmp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cmp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cmp_lbl.text = cmp_str
			ThemePreset.apply_font_token(cmp_lbl, "stat", 8)
			cmp_lbl.add_theme_color_override("font_color", Color("#C2410C"))
			cmp_row.add_child(cmp_lbl)

			var hire_btn: Button = Button.new()
			hire_btn.text = "선임" if not is_hired else "교체 선임"
			InputHandler.ensure_touch_target(hire_btn, 56.0, 22.0)
			hire_btn.add_theme_font_size_override("font_size", 8)
			hire_btn.disabled = (funds < c_fee)
			ThemePreset.apply_button_theme(hire_btn, preset, not hire_btn.disabled, true)
			var rk_h: String = role_key
			var cd_h: Dictionary = cand.duplicate(true)
			hire_btn.pressed.connect(func() -> void:
				_play_click()
				var res: Dictionary = ai.hire_coach(state, rk_h, cd_h, 4)
				if bool(res.get("ok", false)):
					gs.call("save_current")
					_selected_coach_candidate = {}
					_set_status("코치 선임 완료: %s" % str(cd_h.get("name", "")), true)
				else:
					_set_status(str(res.get("message", "고용 실패")), false)
				_refresh_market()
			)
			cmp_row.add_child(hire_btn)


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
		card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(is_sel))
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
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
		ThemePreset.apply_segment_button_theme(pick_btn, preset, is_sel, Color("#0284C7"), false)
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
		ThemePreset.apply_button_theme(_draft_action_btn, preset, has_pick, true, false)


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
		card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(pot == "S", Color("#FFF7ED") if pot == "S" else Color("#F8FAFC"), Color("#FB923C") if pot == "S" else Color("#E2E8F0")))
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
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = "[%s] %s (%d세 · 잠재 %s · OVR %d)\n2군 주급 %s / 매각가 +%s" % [
			str(rp.get("pos", "OH")), str(rp.get("name", rid)), int(rp.get("age", 19)),
			pot, ovr, ThemePreset.format_money(res_wage), ThemePreset.format_money(sale_price)
		]
		ThemePreset.apply_font_token(lbl, "stat", 8)
		lbl.add_theme_color_override("font_color", Color("#C2410C") if pot == "S" else Color("#1E293B"))
		row.add_child(lbl)

		var call_btn: Button = Button.new()
		call_btn.text = "콜업↑"
		InputHandler.ensure_touch_target(call_btn, 46.0, 24.0)
		call_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		call_btn.add_theme_font_override("font", _font_bold)
		call_btn.add_theme_font_size_override("font_size", 8)
		ThemePreset.apply_segment_button_theme(call_btn, preset, true, Color("#059669"), false)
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
		sell_btn.tooltip_text = "이적시장 매각 (+%s)" % ThemePreset.format_money(sale_price)
		InputHandler.ensure_touch_target(sell_btn, 42.0, 24.0)
		sell_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sell_btn.add_theme_font_size_override("font_size", 8)
		ThemePreset.apply_danger_button_theme(sell_btn, preset)
		var rp_copy: Dictionary = rp
		var rid_copy: String = rid
		var s_price_copy: int = sale_price
		sell_btn.pressed.connect(func() -> void:
			_play_click()
			_open_confirm_modal(
				"선수 매각 확인",
				"2군 선수 %s(%s)을(를) 매각하시겠습니까?\n예상 이적료 수입: +%s" % [
					str(rp_copy.get("name", rid_copy)),
					str(rp_copy.get("pos", "OH")),
					ThemePreset.format_money(s_price_copy)
				],
				"매각 확정",
				func() -> void:
					var res: Dictionary = ai.sell_player(state, rid_copy, true)
					if bool(res.get("ok", false)):
						var brk: Dictionary = NewsService.generate_transfer_breaking(state, "sell", rp_copy, int(res.get("price", 0)))
						gs.call("save_current")
						_set_status("2군 선수 매각: %s (+%s)" % [str(res.get("player_name", "")), ThemePreset.format_money(int(res.get("price", 0)))], true)
						_newspaper_modal.open_breaking(brk, state)
					else:
						_set_status(str(res.get("message", "매각 실패")), false)
					_refresh_market()
			)
		)
		row.add_child(sell_btn)


func _refresh_my_roster_panel(gs: Object, state: Dictionary, ai: AiDirector) -> void:
	ThemePreset.clear_children(_my_roster_vbox)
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
		card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(false, Color("#F8FAFC"), Color("#E2E8F0")))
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
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = "[%s] %s%s\nOVR %d · %s · %s" % [
			str(p.get("pos", "OH")), _short_name(str(p.get("name", pid))),
			"★" if pid == libero_id else "", ovr, str(p.get("potential", "B")), ThemePreset.format_money(int(p.get("wage", 20)))
		]
		ThemePreset.apply_font_token(lbl, "stat", 8)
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
		sell_btn.tooltip_text = "이적시장 매각 (+%s)" % ThemePreset.format_money(sale_price)
		InputHandler.ensure_touch_target(sell_btn, 36.0, 22.0)
		sell_btn.add_theme_font_size_override("font_size", 7)
		sell_btn.disabled = not can_move_out
		ThemePreset.apply_danger_button_theme(sell_btn, preset)
		var p_copy: Dictionary = p
		var pid_copy: String = pid
		var s_price_p: int = sale_price
		sell_btn.pressed.connect(func() -> void:
			_play_click()
			_open_confirm_modal(
				"1군 선수 매각 확인",
				"%s(%s) 선수를 이적시장에 매각하시겠습니까?\n예상 이적료 수입: +%s" % [
					str(p_copy.get("name", pid_copy)),
					str(p_copy.get("pos", "OH")),
					ThemePreset.format_money(s_price_p)
				],
				"매각 확정",
				func() -> void:
					var res: Dictionary = ai.sell_player(state, pid_copy, false)
					if bool(res.get("ok", false)):
						var brk: Dictionary = NewsService.generate_transfer_breaking(state, "sell", p_copy, int(res.get("price", 0)))
						gs.call("save_current")
						_set_status("1군 선수 매각: %s (+%s)" % [str(res.get("player_name", "")), ThemePreset.format_money(int(res.get("price", 0)))], true)
						_newspaper_modal.open_breaking(brk, state)
					else:
						_set_status(str(res.get("message", "매각 불가")), false)
					_refresh_market()
			)
		)
		act_col.add_child(sell_btn)


func _build_confirm_modal(stage: Control) -> void:
	_confirm_modal.set_anchors_preset(Control.PRESET_CENTER)
	_confirm_modal.offset_left = -152.0
	_confirm_modal.offset_right = 152.0
	_confirm_modal.offset_top = -88.0
	_confirm_modal.offset_bottom = 88.0
	_confirm_modal.visible = false
	_confirm_modal.z_index = 68
	_confirm_modal.add_theme_stylebox_override("panel", ThemePreset.make_flush_modal_style(Color("#F8FAFC"), Color("#DC2626")))
	ThemePreset.attach_modal_dimmer(_confirm_modal, 0.76)

	var c_root: VBoxContainer = VBoxContainer.new()
	c_root.add_theme_constant_override("separation", 0)
	_confirm_modal.add_child(c_root)

	var c_hdr: PanelContainer = PanelContainer.new()
	c_hdr.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#EF4444"), true))
	c_root.add_child(c_hdr)

	_confirm_title_lbl.text = "조치 확인"
	_confirm_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(_confirm_title_lbl, "heading", 10)
	_confirm_title_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	c_hdr.add_child(_confirm_title_lbl)

	var c_m: MarginContainer = MarginContainer.new()
	c_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c_m.add_theme_constant_override("margin_left", 14)
	c_m.add_theme_constant_override("margin_right", 14)
	c_m.add_theme_constant_override("margin_top", 10)
	c_m.add_theme_constant_override("margin_bottom", 10)
	c_root.add_child(c_m)

	var cv: VBoxContainer = VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	c_m.add_child(cv)

	_confirm_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_body_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_confirm_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(_confirm_body_lbl, "body", 9)
	_confirm_body_lbl.add_theme_color_override("font_color", Color("#1E293B"))
	cv.add_child(_confirm_body_lbl)

	var br: HBoxContainer = HBoxContainer.new()
	br.alignment = BoxContainer.ALIGNMENT_CENTER
	br.add_theme_constant_override("separation", 8)
	cv.add_child(br)

	var cancel_b: Button = Button.new()
	cancel_b.text = "취소"
	InputHandler.ensure_touch_target(cancel_b, 108.0, 28.0)
	cancel_b.add_theme_font_override("font", _font_bold)
	cancel_b.add_theme_font_size_override("font_size", 9)
	ThemePreset.apply_ghost_button_theme(cancel_b, preset, false)
	cancel_b.pressed.connect(func() -> void:
		_play_click()
		_confirm_modal.visible = false
		_confirm_callback = Callable()
	)
	br.add_child(cancel_b)

	_confirm_ok_btn.text = "확정"
	InputHandler.ensure_touch_target(_confirm_ok_btn, 112.0, 28.0)
	_confirm_ok_btn.add_theme_font_override("font", _font_bold)
	_confirm_ok_btn.add_theme_font_size_override("font_size", 9)
	ThemePreset.apply_danger_button_theme(_confirm_ok_btn, preset)
	_confirm_ok_btn.pressed.connect(func() -> void:
		_play_click()
		var cb: Callable = _confirm_callback
		_confirm_modal.visible = false
		_confirm_callback = Callable()
		if cb.is_valid():
			cb.call()
	)
	br.add_child(_confirm_ok_btn)
	stage.add_child(_confirm_modal)


func _open_confirm_modal(title_txt: String, body_txt: String, ok_label: String, on_confirm: Callable) -> void:
	_confirm_title_lbl.text = title_txt
	_confirm_body_lbl.text = body_txt
	_confirm_ok_btn.text = ok_label
	_confirm_callback = on_confirm
	_confirm_modal.visible = true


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
