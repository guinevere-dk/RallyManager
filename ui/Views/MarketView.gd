extends Control

## 3-3 통합 이적시장: 다크 픽셀 테마 + 공통 TopBar + 포지션 필터/정렬 + FA 4열 고정 그리드 + 상세 팝업 내 안전 매각
## .agents/rules/ui-ux-pixel-standards.md & res://ui/theme/rally_pixel_theme.tres 준수

const RALLY_THEME_PATH: String = "res://ui/theme/rally_pixel_theme.tres"
const ICON_GOLD_PATH: String = "res://assets/ui/icon_gold.png"
const ICON_TRUST_PATH: String = "res://assets/ui/icon_trust.png"
const ICON_ROSTER_PATH: String = "res://assets/ui/icon_roster.png"
const ICON_OVR_PATH: String = "res://assets/ui/icon_ovr.png"

const POT_RANK: Dictionary = {"S": 4, "A": 3, "B": 2, "C": 1}
const POT_COLORS: Dictionary = {
	"S": Color("#F5B731"), "A": Color("#A855F7"), "B": Color("#22B8CF"), "C": Color("#94A3B8")
}
const SORT_MODES: Array[String] = ["ovr", "pot", "fee"]
const SORT_LABELS: Dictionary = {"ovr": "OVR순", "pot": "잠재순", "fee": "계약금순"}

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)
var _font_px: Font = ThemePreset.create_pixel_font(true)

# TopBar (공통 글로벌 바)
var _home_emblem: ClubEmblem = ClubEmblem.new(22.0)
var _season_lbl: Label = Label.new()
var _gold_val_lbl: Label = Label.new()
var _trust_val_lbl: Label = Label.new()
var _roster_val_lbl: Label = Label.new()
var _ovr_val_lbl: Label = Label.new()

# SubNav & Filter
var _tab_buttons: Dictionary = {}
var _pos_filter_btns: Dictionary = {}
var _sort_btn: Button = Button.new()
var _active_tab: String = "fa"
var _pos_filter: String = "ALL"
var _sort_mode: String = "ovr"

# Banner & Lists
var _ban_bar: PanelContainer = PanelContainer.new()
var _ban_banner_lbl: Label = Label.new()
var _left_head_lbl: Label = Label.new()
var _col_header_row: HBoxContainer = HBoxContainer.new()
var _list_vbox: VBoxContainer = VBoxContainer.new()
var _draft_footer: HBoxContainer = HBoxContainer.new()
var _draft_action_btn: Button = Button.new()
var _draft_next_btn: Button = Button.new()

var _my_roster_head_lbl: Label = Label.new()
var _my_roster_pos_lbl: Label = Label.new()
var _my_roster_vbox: VBoxContainer = VBoxContainer.new()
var _status_lbl: Label = Label.new()

# State & Modals
var _selected_prospect_id: String = ""
var _selected_coach_candidate: Dictionary = {}
var _draft_executed: bool = false
var _detail_modal: PlayerDetailModal = PlayerDetailModal.new()
var _reveal_overlay: PlayerRevealOverlay = PlayerRevealOverlay.new()
var _newspaper_modal: NewspaperModal = NewspaperModal.new()
var _settings_modal: SettingsModal = SettingsModal.new()
var _guide_modal: GuideModal = GuideModal.new()
var _hof_modal: HallOfFameModal = HallOfFameModal.new()
var _pending_breaking: Dictionary = {}

var _confirm_modal: PanelContainer = PanelContainer.new()
var _confirm_title_lbl: Label = Label.new()
var _confirm_body_lbl: Label = Label.new()
var _confirm_ok_btn: Button = Button.new()
var _confirm_callback: Callable = Callable()

# 코치 상세 팝업 (해고 DangerButton 격리 -> 2단계 확인 모달)
var _coach_detail_modal: PanelContainer = PanelContainer.new()
var _cd_title_lbl: Label = Label.new()
var _cd_portrait: SdPortrait = SdPortrait.new(48.0)
var _cd_info_lbl: Label = Label.new()
var _cd_fire_btn: Button = Button.new()
var _cd_fire_cb: Callable = Callable()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(RALLY_THEME_PATH):
		var loaded_theme: Resource = ResourceLoader.load(RALLY_THEME_PATH)
		if loaded_theme is Theme:
			theme = loaded_theme as Theme
	_ensure_active_career()
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null:
		var init_tab: String = str(gs.get("market_initial_tab"))
		if init_tab in ["fa", "coach"]:
			_active_tab = init_tab
		gs.set("market_initial_tab", "")
	_build_ui()
	_refresh_market()


func _ensure_active_career() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null and (gs.get("current_state") as Dictionary).is_empty():
		gs.call("new_career", "rebuild_dynasty", 1, "와일드카드 VC")


func _build_ui() -> void:
	# 0. 최하단 딥 네이비 배경
	var bg_fill: ColorRect = ColorRect.new()
	bg_fill.color = LockerHubFormatter.COL_BG_DEEP
	bg_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_fill)

	# 1. SafeAreaMargin (640x360 기준 R:12 = 1280x720 기준 24px)
	var safe_m: MarginContainer = MarginContainer.new()
	safe_m.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe_m.add_theme_constant_override("margin_left", 6)
	safe_m.add_theme_constant_override("margin_right", 12)
	safe_m.add_theme_constant_override("margin_top", 4)
	safe_m.add_theme_constant_override("margin_bottom", 4)
	add_child(safe_m)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 4)
	safe_m.add_child(root_v)

	# 2. 공통 글로벌 TopBar ([이적시장] TabActive)
	_build_top_bar(root_v)

	# 3. 서브 탭 & 포지션 필터 / 정렬 바
	_build_filter_bar(root_v)

	# 4. 좌측 시장(1.28) : 우측 내 1군 선수단(1.0)
	var split: HBoxContainer = HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 6)
	root_v.add_child(split)

	# LeftMarketPanel
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.28
	var lp_sb: StyleBox = _clone_theme_panel_margin("PanelContainer", 6.0, 5.0)
	if lp_sb != null:
		left_panel.add_theme_stylebox_override("panel", lp_sb)
	split.add_child(left_panel)

	var left_v: VBoxContainer = VBoxContainer.new()
	left_v.add_theme_constant_override("separation", 3)
	left_panel.add_child(left_v)

	var left_hdr_r: HBoxContainer = HBoxContainer.new()
	left_hdr_r.add_theme_constant_override("separation", 6)
	left_v.add_child(left_hdr_r)

	_left_head_lbl.theme_type_variation = &"SectionHeader"
	_left_head_lbl.add_theme_font_size_override("font_size", 8)
	_left_head_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_head_lbl.clip_text = true
	left_hdr_r.add_child(_left_head_lbl)

	# 4열 고정 그리드 컬럼 헤더 (FA 탭 전용 — 아래 스크롤 카드와 좌우 패딩/너비 1:1 정렬)
	var col_hdr_wrap: MarginContainer = MarginContainer.new()
	col_hdr_wrap.add_theme_constant_override("margin_left", 5)
	col_hdr_wrap.add_theme_constant_override("margin_right", 17)
	left_v.add_child(col_hdr_wrap)

	_col_header_row.add_theme_constant_override("separation", 4)
	col_hdr_wrap.add_child(_col_header_row)
	for col_spec in [
		{"t": "포지션", "w": 46.0, "a": HORIZONTAL_ALIGNMENT_CENTER, "exp": false},
		{"t": "선수 / 계약", "w": 0.0, "a": HORIZONTAL_ALIGNMENT_LEFT, "exp": true},
		{"t": "잠재 · OVR", "w": 56.0, "a": HORIZONTAL_ALIGNMENT_CENTER, "exp": false},
		{"t": "영입", "w": 58.0, "a": HORIZONTAL_ALIGNMENT_CENTER, "exp": false}
	]:
		var cl: Label = Label.new()
		cl.text = str(col_spec["t"])
		if bool(col_spec["exp"]):
			cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			cl.custom_minimum_size = Vector2(float(col_spec["w"]), 0.0)
		cl.horizontal_alignment = int(col_spec["a"]) as HorizontalAlignment
		cl.theme_type_variation = &"MutedLabel"
		cl.add_theme_font_size_override("font_size", 7)
		_col_header_row.add_child(cl)

	var l_scroll: ScrollContainer = ScrollContainer.new()
	l_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	l_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_style_dark_vscroll(l_scroll)
	left_v.add_child(l_scroll)

	var l_pad: MarginContainer = MarginContainer.new()
	l_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_pad.add_theme_constant_override("margin_right", 12)
	l_scroll.add_child(l_pad)

	_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vbox.add_theme_constant_override("separation", 3)
	l_pad.add_child(_list_vbox)

	_draft_footer.visible = false
	_draft_footer.add_theme_constant_override("separation", 6)
	left_v.add_child(_draft_footer)

	_draft_action_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	InputHandler.ensure_touch_target(_draft_action_btn, 160.0, 24.0)
	_draft_action_btn.add_theme_font_size_override("font_size", 8)
	_draft_action_btn.pressed.connect(_on_execute_draft_pressed)
	_draft_footer.add_child(_draft_action_btn)

	_draft_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_draft_next_btn.text = "비시즌 종료 & 새 시즌 개막!"
	_draft_next_btn.theme_type_variation = &"PrimaryCTA"
	_draft_next_btn.visible = false
	InputHandler.ensure_touch_target(_draft_next_btn, 160.0, 24.0)
	_draft_next_btn.add_theme_font_size_override("font_size", 8)
	_draft_next_btn.pressed.connect(_on_start_next_season_pressed)
	_draft_footer.add_child(_draft_next_btn)

	# RightRosterPanel (내 1군 선수단 — 매각 버튼 제거, 상세 팝업으로 격리)
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.0
	right_panel.custom_minimum_size = Vector2(224.0, 0.0)
	var rp_sb: StyleBox = _clone_theme_panel_margin("PanelContainer", 6.0, 5.0)
	if rp_sb != null:
		right_panel.add_theme_stylebox_override("panel", rp_sb)
	split.add_child(right_panel)

	var right_v: VBoxContainer = VBoxContainer.new()
	right_v.add_theme_constant_override("separation", 3)
	right_panel.add_child(right_v)

	_my_roster_head_lbl.theme_type_variation = &"SectionHeader"
	_my_roster_head_lbl.add_theme_font_size_override("font_size", 8)
	right_v.add_child(_my_roster_head_lbl)

	_my_roster_pos_lbl.theme_type_variation = &"MutedLabel"
	_my_roster_pos_lbl.add_theme_font_size_override("font_size", 7)
	right_v.add_child(_my_roster_pos_lbl)

	var r_scroll: ScrollContainer = ScrollContainer.new()
	r_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	r_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_style_dark_vscroll(r_scroll)
	right_v.add_child(r_scroll)

	var r_pad: MarginContainer = MarginContainer.new()
	r_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_pad.add_theme_constant_override("margin_right", 12)
	r_scroll.add_child(r_pad)

	_my_roster_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_my_roster_vbox.add_theme_constant_override("separation", 3)
	r_pad.add_child(_my_roster_vbox)

	# 5. 최하단 TickerPanel 상태/경고 바
	var ticker: PanelContainer = PanelContainer.new()
	ticker.theme_type_variation = &"TickerPanel"
	ticker.custom_minimum_size = Vector2(0.0, 20.0)
	var tk_sb: StyleBox = _clone_theme_panel_margin("TickerPanel", 6.0, 2.0)
	if tk_sb != null:
		ticker.add_theme_stylebox_override("panel", tk_sb)
	root_v.add_child(ticker)

	var tk_h: HBoxContainer = HBoxContainer.new()
	tk_h.add_theme_constant_override("separation", 6)
	ticker.add_child(tk_h)

	_ban_banner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ban_banner_lbl.clip_text = true
	_ban_banner_lbl.theme_type_variation = &"MutedLabel"
	_ban_banner_lbl.add_theme_font_size_override("font_size", 7)
	tk_h.add_child(_ban_banner_lbl)

	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status_lbl.add_theme_font_override("font", _font_bold)
	_status_lbl.add_theme_font_size_override("font_size", 8)
	_status_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_GREEN)
	tk_h.add_child(_status_lbl)

	# 6. 모달들
	_build_confirm_modal()
	_build_coach_detail_modal()
	_settings_modal.guide_requested.connect(func() -> void: _guide_modal.open(0))
	_settings_modal.hall_of_fame_requested.connect(func() -> void:
		var gs_h: Object = get_node_or_null("/root/GameState")
		if gs_h != null:
			_hof_modal.open(gs_h.get("current_state") as Dictionary)
	)
	add_child(_detail_modal)
	add_child(_newspaper_modal)
	add_child(_reveal_overlay)
	add_child(_settings_modal)
	add_child(_guide_modal)
	add_child(_hof_modal)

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


func _build_top_bar(parent_v: VBoxContainer) -> void:
	var top_bar: PanelContainer = PanelContainer.new()
	top_bar.custom_minimum_size = Vector2(0.0, 38.0)
	var tb_sb: StyleBox = _clone_theme_panel_margin("PanelContainer", 6.0, 3.0)
	if tb_sb != null:
		top_bar.add_theme_stylebox_override("panel", tb_sb)
	parent_v.add_child(top_bar)

	var top_h: HBoxContainer = HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 6)
	top_bar.add_child(top_h)

	_home_emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_h.add_child(_home_emblem)

	var info_v: VBoxContainer = VBoxContainer.new()
	info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_v.add_theme_constant_override("separation", 1)
	top_h.add_child(info_v)

	_season_lbl.theme_type_variation = &"MutedLabel"
	_season_lbl.add_theme_font_size_override("font_size", 7)
	info_v.add_child(_season_lbl)

	var res_h: HBoxContainer = HBoxContainer.new()
	res_h.add_theme_constant_override("separation", 9)
	info_v.add_child(res_h)

	_add_resource_slot(res_h, ICON_GOLD_PATH, _gold_val_lbl, LockerHubFormatter.COL_GOLD)
	_add_resource_slot(res_h, ICON_TRUST_PATH, _trust_val_lbl, LockerHubFormatter.COL_TEXT)
	_add_resource_slot(res_h, ICON_ROSTER_PATH, _roster_val_lbl, LockerHubFormatter.COL_TEXT)
	_add_resource_slot(res_h, ICON_OVR_PATH, _ovr_val_lbl, LockerHubFormatter.COL_GOLD)

	var nav_h: HBoxContainer = HBoxContainer.new()
	nav_h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nav_h.add_theme_constant_override("separation", 4)
	top_h.add_child(nav_h)

	for spec in [
		{"t": "라커룸", "w": 46.0, "v": "Button", "cb": func() -> void: _goto_scene("res://ui/Views/HubView.tscn")},
		{"t": "이적시장", "w": 52.0, "v": "TabActive", "cb": func() -> void: _play_click()},
		{"t": "신문", "w": 36.0, "v": "Button", "cb": func() -> void: _open_newspaper_manually()},
		{"t": "설정", "w": 36.0, "v": "SubtleButton", "cb": func() -> void: _settings_modal.open(true)}
	]:
		var b: Button = Button.new()
		b.text = str(spec["t"])
		b.theme_type_variation = StringName(str(spec["v"]))
		InputHandler.ensure_touch_target(b, float(spec["w"]), 22.0)
		b.add_theme_font_size_override("font_size", 8)
		b.pressed.connect(spec["cb"] as Callable)
		nav_h.add_child(b)


func _build_filter_bar(parent_v: VBoxContainer) -> void:
	var bar: PanelContainer = PanelContainer.new()
	bar.theme_type_variation = &"CardPanel"
	bar.custom_minimum_size = Vector2(0.0, 28.0)
	var b_sb: StyleBox = _clone_theme_panel_margin("CardPanel", 5.0, 2.0)
	if b_sb != null:
		bar.add_theme_stylebox_override("panel", b_sb)
	parent_v.add_child(bar)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 4)
	bar.add_child(hbox)

	for ts in [
		{"key": "fa", "label": "FA 영입", "w": 60.0},
		{"key": "coach", "label": "코치", "w": 52.0}
	]:
		var btn: Button = Button.new()
		btn.text = str(ts["label"])
		InputHandler.ensure_touch_target(btn, float(ts["w"]), 22.0)
		btn.add_theme_font_size_override("font_size", 7)
		var tk: String = str(ts["key"])
		btn.pressed.connect(func() -> void:
			_play_click()
			_active_tab = tk
			_refresh_market()
		)
		hbox.add_child(btn)
		_tab_buttons[tk] = btn

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	# 포지션 필터 (ALL / S / OH / OP / MB / L)
	for pos_k in ["ALL", "S", "OH", "OP", "MB", "L"]:
		var pbtn: Button = Button.new()
		pbtn.text = pos_k
		InputHandler.ensure_touch_target(pbtn, 28.0 if pos_k == "ALL" else 24.0, 22.0)
		pbtn.add_theme_font_size_override("font_size", 7)
		var pk: String = pos_k
		pbtn.pressed.connect(func() -> void:
			_play_click()
			_pos_filter = pk
			_refresh_market()
		)
		hbox.add_child(pbtn)
		_pos_filter_btns[pk] = pbtn

	_sort_btn.text = "정렬: OVR순"
	_sort_btn.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(_sort_btn, 68.0, 22.0)
	_sort_btn.add_theme_font_size_override("font_size", 7)
	_sort_btn.pressed.connect(func() -> void:
		_play_click()
		var idx: int = SORT_MODES.find(_sort_mode)
		_sort_mode = SORT_MODES[(idx + 1) % SORT_MODES.size()]
		_refresh_market()
	)
	hbox.add_child(_sort_btn)


func _add_resource_slot(parent: HBoxContainer, icon_path: String, val_lbl: Label, txt_col: Color) -> void:
	var slot: HBoxContainer = HBoxContainer.new()
	slot.add_theme_constant_override("separation", 3)
	parent.add_child(slot)
	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(12.0, 12.0)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tex: Texture2D = LockerHubFormatter.load_ui_texture(icon_path)
	if tex != null:
		icon_rect.texture = tex
	slot.add_child(icon_rect)
	val_lbl.add_theme_font_override("font", ThemePreset.create_stat_font(true))
	val_lbl.add_theme_font_size_override("font_size", 8)
	val_lbl.add_theme_color_override("font_color", txt_col)
	slot.add_child(val_lbl)


func _refresh_market() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	var ai: AiDirector = gs.get("ai_director") as AiDirector

	var funds: int = int(club.get("funds", 0))
	var ban_weeks: int = int(club.get("fa_ban_weeks_left", 0))
	var cur_trust: int = int(club.get("owner_trust", 75))
	var roster_cnt: int = sim.get_total_roster_count(state)
	var reserves: Dictionary = (state.get("roster_management", {}) as Dictionary).get("reserves", {}) as Dictionary
	var club_name: String = str(club.get("club_name", "와일드카드 VC"))

	_home_emblem.configure_from_state(state, "home", club_name)
	_season_lbl.text = "%s · S%d %d주차 · 이적시장" % [club_name, int(meta.get("season", 1)), int(meta.get("week", 1))]
	_gold_val_lbl.text = LockerHubFormatter.format_budget_krw(funds)
	_trust_val_lbl.text = "신뢰 %d" % cur_trust
	_roster_val_lbl.text = "%d / 2군 %d" % [roster_cnt, reserves.size()]
	_ovr_val_lbl.text = "OVR %d" % LockerHubFormatter.calc_team_ovr(state)

	if ban_weeks > 0:
		_ban_banner_lbl.text = "긴급 지원 패널티: %d주간 FA 영입 제한 (2군 승격·매각 가능)" % ban_weeks
		_ban_banner_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_RED)
	elif roster_cnt <= 7:
		_ban_banner_lbl.text = "1군 최소 인원(7명): 추가 2군 이동·매각이 차단됩니다."
		_ban_banner_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_GOLD)
	elif _active_tab == "coach":
		_ban_banner_lbl.text = "좌측 후보를 선택해 우측 코치진 4자리와 비교 후 선임하세요."
		_ban_banner_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_MUTED)
	else:
		_ban_banner_lbl.text = "선수 터치 시 상세 능력치 확인 · 매각은 상세 팝업 내부에서 안전하게 진행됩니다."
		_ban_banner_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_MUTED)

	for k_var in _tab_buttons.keys():
		var k: String = str(k_var)
		(_tab_buttons[k] as Button).theme_type_variation = &"TabActive" if k == _active_tab else &"SubtleButton"
	for pk_var in _pos_filter_btns.keys():
		var pk: String = str(pk_var)
		var show_filter: bool = (_active_tab == "fa")
		var pb: Button = _pos_filter_btns[pk] as Button
		pb.visible = show_filter
		pb.theme_type_variation = &"TabActive" if pk == _pos_filter else &"SubtleButton"
	_sort_btn.visible = (_active_tab == "fa")
	_sort_btn.text = "정렬:%s" % str(SORT_LABELS.get(_sort_mode, "OVR순"))

	_col_header_row.get_parent().visible = (_active_tab == "fa")
	ThemePreset.clear_children(_list_vbox)
	ThemePreset.clear_children(_my_roster_vbox)
	_draft_footer.visible = false

	if _active_tab == "coach":
		_build_coach_tab(club, funds)
		_refresh_coach_roster_panel(gs, state, club, ai, funds)
	else:
		_active_tab = "fa"
		_build_fa_tab(gs, state, ai, funds, ban_weeks, cur_trust)
		_refresh_my_roster_panel(gs, state, ai)


func _filter_and_sort_players(src: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item_v in src:
		var p: Dictionary = item_v as Dictionary
		if p.is_empty():
			continue
		if _pos_filter != "ALL" and str(p.get("pos", "")).to_upper() != _pos_filter:
			continue
		out.append(p)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if _sort_mode == "pot":
			var pa: int = int(POT_RANK.get(str(a.get("potential", "C")), 1))
			var pb: int = int(POT_RANK.get(str(b.get("potential", "C")), 1))
			if pa != pb:
				return pa > pb
		elif _sort_mode == "fee":
			var fa_v: int = int(a.get("signing_fee", a.get("wage", 0)))
			var fb_v: int = int(b.get("signing_fee", b.get("wage", 0)))
			if fa_v != fb_v:
				return fa_v < fb_v
		return GrowthSystem.calc_ovr(a) > GrowthSystem.calc_ovr(b)
	)
	return out


func _build_fa_tab(gs: Object, state: Dictionary, ai: AiDirector, funds: int, ban_weeks: int, cur_trust: int) -> void:
	_left_head_lbl.text = "FA 자유계약 시장 · S급 명성 80+"
	var fa_pool: Array[Dictionary] = gs.call("get_or_create_fa_pool") as Array[Dictionary]
	var filtered: Array[Dictionary] = _filter_and_sort_players(fa_pool)
	if filtered.is_empty():
		var emp: Label = Label.new()
		emp.text = "조건에 맞는 FA 선수가 없습니다."
		emp.theme_type_variation = &"MutedLabel"
		_list_vbox.add_child(emp)
		return

	for fa in filtered:
		var pot: String = str(fa.get("potential", "B"))
		var pos: String = str(fa.get("pos", "OH")).to_upper()
		var req_trust: int = int(fa.get("req_owner_trust", 0))
		var avg_ovr: int = GrowthSystem.calc_ovr(fa)
		var fee: int = int(fa.get("signing_fee", 300))

		var card: PanelContainer = PanelContainer.new()
		card.theme_type_variation = &"CardPanel"
		card.custom_minimum_size = Vector2(0.0, 38.0)
		var c_sb: StyleBox = _clone_theme_panel_margin("CardPanel", 5.0, 3.0)
		if c_sb != null:
			card.add_theme_stylebox_override("panel", c_sb)
		_list_vbox.add_child(card)

		# 4열 고정 그리드: [포지션+초상화(46)] | [이름·나이·계약(가변)] | [잠재+대형OVR(56)] | [ConfirmButton 영입(58)]
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		card.add_child(row)

		# 1열: 포지션 칩 + 초상화
		var col1: HBoxContainer = HBoxContainer.new()
		col1.custom_minimum_size = Vector2(46.0, 0.0)
		col1.add_theme_constant_override("separation", 2)
		row.add_child(col1)

		var pos_chip: PanelContainer = PanelContainer.new()
		pos_chip.custom_minimum_size = Vector2(16.0, 12.0)
		pos_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pos_chip.add_theme_stylebox_override("panel", LockerHubFormatter.make_chip_style(LockerHubFormatter.get_position_color(pos), LockerHubFormatter.COL_OUTLINE, 2.0, 1.0))
		col1.add_child(pos_chip)
		var pos_l: Label = Label.new()
		pos_l.text = pos
		pos_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pos_l.add_theme_font_override("font", _font_px)
		pos_l.add_theme_font_size_override("font_size", 6)
		pos_l.add_theme_color_override("font_color", Color("#FFFFFF"))
		pos_chip.add_child(pos_l)

		var portrait: SdPortrait = SdPortrait.new(26.0)
		portrait.show_bg = false
		portrait.configure_player(fa, false, "idle")
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		portrait.portrait_clicked.connect(func(d: Dictionary) -> void: _detail_modal.open_player(d, false))
		col1.add_child(portrait)

		# 2열: 이름/나이 & 계약조건
		var col2: VBoxContainer = VBoxContainer.new()
		col2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col2.add_theme_constant_override("separation", 1)
		row.add_child(col2)

		var name_l: Label = Label.new()
		name_l.text = "%s (%d세)" % [str(fa.get("name", "")), int(fa.get("age", 25))]
		name_l.clip_text = true
		name_l.add_theme_font_override("font", _font_bold)
		name_l.add_theme_font_size_override("font_size", 8)
		name_l.add_theme_color_override("font_color", LockerHubFormatter.COL_GOLD if pot == "S" else LockerHubFormatter.COL_TEXT)
		col2.add_child(name_l)

		var trust_tag: String = (" · 신뢰%d+" % req_trust) if req_trust > 0 else ""
		var rel_tag: String = " · 방출할인" if str(fa.get("released_from", "")) != "" else ""
		var cond_l: Label = Label.new()
		cond_l.text = "계약 %s · 주급 %s%s%s" % [
			LockerHubFormatter.format_budget_krw(fee),
			LockerHubFormatter.format_budget_krw(int(fa.get("wage", 25))),
			trust_tag,
			rel_tag
		]
		cond_l.clip_text = true
		cond_l.theme_type_variation = &"MutedLabel"
		cond_l.add_theme_font_size_override("font_size", 7)
		col2.add_child(cond_l)

		# 3열: 잠재 등급 뱃지 + 대형 OVR
		var col3: HBoxContainer = HBoxContainer.new()
		col3.custom_minimum_size = Vector2(56.0, 0.0)
		col3.alignment = BoxContainer.ALIGNMENT_CENTER
		col3.add_theme_constant_override("separation", 4)
		row.add_child(col3)

		var pot_chip: PanelContainer = PanelContainer.new()
		pot_chip.custom_minimum_size = Vector2(14.0, 14.0)
		pot_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pot_chip.add_theme_stylebox_override("panel", LockerHubFormatter.make_chip_style(POT_COLORS.get(pot, LockerHubFormatter.COL_MUTED) as Color, LockerHubFormatter.COL_OUTLINE, 2.0, 1.0))
		col3.add_child(pot_chip)
		var pot_l: Label = Label.new()
		pot_l.text = pot
		pot_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pot_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pot_l.add_theme_font_override("font", _font_px)
		pot_l.add_theme_font_size_override("font_size", 7)
		pot_l.add_theme_color_override("font_color", Color("#FFFFFF"))
		pot_chip.add_child(pot_l)

		var ovr_l: Label = Label.new()
		ovr_l.text = str(avg_ovr)
		ovr_l.custom_minimum_size = Vector2(24.0, 0.0)
		ovr_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		ovr_l.add_theme_font_override("font", _font_px)
		ovr_l.add_theme_font_size_override("font_size", 11)
		ovr_l.add_theme_color_override("font_color", LockerHubFormatter.COL_GOLD if avg_ovr >= 80 else LockerHubFormatter.COL_TEXT)
		ovr_l.add_theme_color_override("font_outline_color", LockerHubFormatter.COL_OUTLINE)
		ovr_l.add_theme_constant_override("outline_size", 1)
		col3.add_child(ovr_l)

		# 4열: ConfirmButton (그린 "영입")
		var sign_btn: Button = Button.new()
		sign_btn.text = "영입"
		sign_btn.theme_type_variation = &"ConfirmButton"
		sign_btn.custom_minimum_size = Vector2(58.0, 24.0)
		sign_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sign_btn.add_theme_font_size_override("font_size", 8)
		sign_btn.disabled = (ban_weeks > 0 or funds < fee or (req_trust > 0 and cur_trust < req_trust))
		var fa_copy: Dictionary = fa
		sign_btn.pressed.connect(func() -> void:
			_play_click()
			var res: Dictionary = ai.sign_fa_player(state, fa_copy)
			if bool(res.get("ok", false)):
				var gen_cache: Array = gs.get("fa_pool_cache") as Array
				gen_cache.erase(fa_copy)
				_pending_breaking = NewsService.generate_transfer_breaking(state, "fa_sign", fa_copy, fee)
				gs.call("save_current")
				_set_status("FA 영입 완료: %s" % str(fa_copy.get("name", "")), true)
				_reveal_overlay.reveal_player(fa_copy, "FA SIGNING COMPLETE!")
			else:
				_set_status(str(res.get("message", "영입 실패")), false)
			_refresh_market()
		)
		row.add_child(sign_btn)


func _build_coach_tab(club: Dictionary, funds: int) -> void:
	_left_head_lbl.text = "코치 영입 후보 · 우측 현재 스태프와 비교"
	var dm: Object = get_node_or_null("/root/DataManager")
	var pool: Array = (dm.call("get_coach_pool", "") as Array) if (dm != null and dm.has_method("get_coach_pool")) else []
	var role_names: Dictionary = {"head": "수석", "offense": "공격", "defense": "수비", "fitness": "피지컬"}
	var grade_cols: Dictionary = {"S": Color("#F5B731"), "A": Color("#A855F7"), "B": Color("#22B8CF"), "C": Color("#94A3B8")}
	var sel_key: String = str(_selected_coach_candidate.get("id", _selected_coach_candidate.get("name", "")))

	for c_var in pool:
		var cd: Dictionary = c_var as Dictionary
		var r_key: String = str(cd.get("role", "head"))
		var grade_str: String = str(cd.get("grade", "B"))
		var already_hired: bool = _is_coach_already_hired(club, cd)
		var c_key: String = str(cd.get("id", cd.get("name", "")))
		var is_sel: bool = (not already_hired and sel_key != "" and sel_key == c_key)

		var card2: PanelContainer = PanelContainer.new()
		card2.theme_type_variation = &"CardPanel"
		card2.custom_minimum_size = Vector2(0.0, 38.0)
		if is_sel:
			card2.add_theme_stylebox_override("panel", LockerHubFormatter.make_dark_row_style(Color("#163954"), LockerHubFormatter.COL_CYAN, 2))
		else:
			var c2_sb: StyleBox = _clone_theme_panel_margin("CardPanel", 5.0, 3.0)
			if c2_sb != null:
				card2.add_theme_stylebox_override("panel", c2_sb)
		_list_vbox.add_child(card2)

		var row2: HBoxContainer = HBoxContainer.new()
		row2.add_theme_constant_override("separation", 4)
		card2.add_child(row2)

		# 1열: 역할/등급 뱃지 + 초상화
		var col1: HBoxContainer = HBoxContainer.new()
		col1.custom_minimum_size = Vector2(46.0, 0.0)
		col1.add_theme_constant_override("separation", 2)
		row2.add_child(col1)

		var g_chip: PanelContainer = PanelContainer.new()
		g_chip.custom_minimum_size = Vector2(15.0, 14.0)
		g_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		g_chip.add_theme_stylebox_override("panel", LockerHubFormatter.make_chip_style(grade_cols.get(grade_str, LockerHubFormatter.COL_MUTED) as Color, LockerHubFormatter.COL_OUTLINE, 2.0, 1.0))
		col1.add_child(g_chip)
		var g_lbl: Label = Label.new()
		g_lbl.text = grade_str
		g_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		g_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		g_lbl.add_theme_font_override("font", _font_px)
		g_lbl.add_theme_font_size_override("font_size", 7)
		g_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
		g_chip.add_child(g_lbl)

		var p_coach: SdPortrait = SdPortrait.new(26.0)
		p_coach.show_bg = false
		p_coach.clickable = false
		p_coach.configure_coach(cd, r_key)
		p_coach.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col1.add_child(p_coach)

		# 2열: 이름 / 역할 / 계약·효과
		var info_v: VBoxContainer = VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info_v.add_theme_constant_override("separation", 1)
		row2.add_child(info_v)

		var fee_v: int = int(cd.get("signing_fee", 300))
		var wage_v: int = int(cd.get("wage", 30))
		var eff_desc: String = _coach_role_effect_desc(dm, r_key, cd)

		var name_l: Label = Label.new()
		name_l.text = "%s (%s 코치)" % [str(cd.get("name", "")), str(role_names.get(r_key, r_key))]
		name_l.clip_text = true
		name_l.add_theme_font_override("font", _font_bold)
		name_l.add_theme_font_size_override("font_size", 8)
		name_l.add_theme_color_override("font_color", LockerHubFormatter.COL_MUTED if already_hired else (LockerHubFormatter.COL_GOLD if grade_str == "S" else LockerHubFormatter.COL_TEXT))
		info_v.add_child(name_l)

		var sub_l: Label = Label.new()
		sub_l.text = "계약 %s · 주급 %s · %s" % [LockerHubFormatter.format_budget_krw(fee_v), LockerHubFormatter.format_budget_krw(wage_v), eff_desc]
		sub_l.clip_text = true
		sub_l.theme_type_variation = &"MutedLabel"
		sub_l.add_theme_font_size_override("font_size", 7)
		info_v.add_child(sub_l)

		var pick_btn: Button = Button.new()
		if already_hired:
			pick_btn.text = "고용 중"
			pick_btn.disabled = true
			pick_btn.theme_type_variation = &"SubtleButton"
		else:
			pick_btn.text = "비교중" if is_sel else ("비교" if funds >= fee_v else "자금부족")
			pick_btn.theme_type_variation = &"TabActive" if is_sel else &"Button"
		InputHandler.ensure_touch_target(pick_btn, 52.0, 22.0)
		pick_btn.add_theme_font_size_override("font_size", 7)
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
	_my_roster_pos_lbl.text = "터치 시 코치 상세 / 해고 (안전 팝업)"

	var dm: Object = get_node_or_null("/root/DataManager")
	var coaches: Dictionary = club.get("coaches", {}) as Dictionary
	var role_names: Dictionary = {"head": "수석코치", "offense": "공격코치", "defense": "수비코치", "fitness": "피지컬코치"}
	var grade_cols: Dictionary = {"S": Color("#F5B731"), "A": Color("#A855F7"), "B": Color("#22B8CF"), "C": Color("#94A3B8")}
	var grade_rank: Dictionary = {"S": 4, "A": 3, "B": 2, "C": 1}
	var cand_role: String = str(_selected_coach_candidate.get("role", ""))

	for role_key in ["head", "offense", "defense", "fitness"]:
		var cur_v: Variant = coaches.get(role_key, null)
		var is_hired: bool = typeof(cur_v) == TYPE_DICTIONARY
		var matches_cand: bool = (not _selected_coach_candidate.is_empty() and cand_role == role_key)

		var slot_card: PanelContainer = PanelContainer.new()
		slot_card.theme_type_variation = &"CardPanel"
		if matches_cand:
			slot_card.add_theme_stylebox_override("panel", LockerHubFormatter.make_dark_row_style(Color("#163954"), LockerHubFormatter.COL_CYAN, 2))
		else:
			var sc_sb: StyleBox = _clone_theme_panel_margin("CardPanel", 5.0, 3.0)
			if sc_sb != null:
				slot_card.add_theme_stylebox_override("panel", sc_sb)
		_my_roster_vbox.add_child(slot_card)

		var slot_v: VBoxContainer = VBoxContainer.new()
		slot_v.add_theme_constant_override("separation", 3)
		slot_card.add_child(slot_v)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		slot_v.add_child(row)

		if is_hired:
			var cd: Dictionary = cur_v as Dictionary
			var g_str: String = str(cd.get("grade", "B"))
			var rk: String = role_key
			var cname: String = str(cd.get("name", ""))
			var open_coach_cb: Callable = func() -> void:
				_play_click()
				_open_coach_detail_modal(
					cd,
					str(role_names[rk]),
					rk,
					_coach_role_effect_desc(dm, rk, cd),
					func() -> void:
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

			var g_chip: PanelContainer = PanelContainer.new()
			g_chip.custom_minimum_size = Vector2(14.0, 14.0)
			g_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			g_chip.add_theme_stylebox_override("panel", LockerHubFormatter.make_chip_style(grade_cols.get(g_str, LockerHubFormatter.COL_MUTED) as Color, LockerHubFormatter.COL_OUTLINE, 2.0, 1.0))
			row.add_child(g_chip)
			var g_l: Label = Label.new()
			g_l.text = g_str
			g_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			g_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			g_l.add_theme_font_override("font", _font_px)
			g_l.add_theme_font_size_override("font_size", 6)
			g_l.add_theme_color_override("font_color", Color("#FFFFFF"))
			g_chip.add_child(g_l)

			var port: SdPortrait = SdPortrait.new(26.0)
			port.show_bg = false
			port.configure_coach(cd, role_key)
			port.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			port.portrait_clicked.connect(func(_d: Dictionary) -> void: open_coach_cb.call())
			row.add_child(port)

			var info_btn: Button = Button.new()
			info_btn.flat = true
			info_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			info_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info_btn.clip_text = true
			info_btn.text = "%s · %s (주급 %s)" % [
				str(role_names[role_key]), cname,
				LockerHubFormatter.format_budget_krw(int(cd.get("wage", 0)))
			]
			info_btn.add_theme_font_override("font", _font_bold)
			info_btn.add_theme_font_size_override("font_size", 7)
			info_btn.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
			info_btn.add_theme_color_override("font_hover_color", LockerHubFormatter.COL_CYAN)
			var esb_c: StyleBoxEmpty = StyleBoxEmpty.new()
			info_btn.add_theme_stylebox_override("normal", esb_c)
			info_btn.add_theme_stylebox_override("hover", esb_c)
			info_btn.add_theme_stylebox_override("pressed", esb_c)
			info_btn.add_theme_stylebox_override("focus", esb_c)
			info_btn.pressed.connect(open_coach_cb)
			row.add_child(info_btn)

			var detail_btn: Button = Button.new()
			detail_btn.text = "상세"
			detail_btn.theme_type_variation = &"SubtleButton"
			InputHandler.ensure_touch_target(detail_btn, 36.0, 22.0)
			detail_btn.add_theme_font_size_override("font_size", 7)
			detail_btn.pressed.connect(open_coach_cb)
			row.add_child(detail_btn)
		else:
			var emp_lbl: Label = Label.new()
			emp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			emp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			emp_lbl.text = "%s · 공석\n%s" % [str(role_names[role_key]), _coach_role_effect_desc(dm, role_key)]
			emp_lbl.theme_type_variation = &"MutedLabel"
			emp_lbl.add_theme_font_size_override("font_size", 7)
			row.add_child(emp_lbl)

		if matches_cand:
			var cand: Dictionary = _selected_coach_candidate
			var c_grade: String = str(cand.get("grade", "B"))
			var c_fee: int = int(cand.get("signing_fee", 300))
			var cmp_row: HBoxContainer = HBoxContainer.new()
			cmp_row.add_theme_constant_override("separation", 4)
			slot_v.add_child(cmp_row)

			var cmp_lbl: Label = Label.new()
			cmp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cmp_lbl.clip_text = true
			if is_hired:
				var g_diff: int = int(grade_rank.get(c_grade, 2)) - int(grade_rank.get(str((cur_v as Dictionary).get("grade", "B")), 2))
				cmp_lbl.text = "▶ [%s급] %s (%s)" % [c_grade, str(cand.get("name", "")), "등급↑" if g_diff > 0 else ("등급↓" if g_diff < 0 else "동급")]
			else:
				cmp_lbl.text = "▶ [%s급] %s (%s)" % [c_grade, str(cand.get("name", "")), LockerHubFormatter.format_budget_krw(c_fee)]
			cmp_lbl.add_theme_font_size_override("font_size", 7)
			cmp_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_GOLD)
			cmp_row.add_child(cmp_lbl)

			var hire_btn: Button = Button.new()
			hire_btn.text = "선임" if not is_hired else "교체"
			hire_btn.theme_type_variation = &"ConfirmButton"
			InputHandler.ensure_touch_target(hire_btn, 46.0, 22.0)
			hire_btn.add_theme_font_size_override("font_size", 7)
			hire_btn.disabled = (funds < c_fee)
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
	_left_head_lbl.text = "신인 드래프트 · 조사권 %d/5 · %d순위" % [tickets, maxi(1, home_pick_order)]

	if _draft_executed:
		var logs: Array = draft_state.get("pick_logs", []) as Array
		for l_var in logs:
			var l: Dictionary = l_var as Dictionary
			var lbl: Label = Label.new()
			lbl.text = "%d순위 [%s] %s(%s) · 잠재 %s" % [
				int(l.get("pick_num", 1)), str(l.get("team_name", "")),
				str(l.get("prospect_id", "")), str(l.get("pos", "")),
				str(l.get("hidden_potential", "?"))
			]
			lbl.add_theme_font_size_override("font_size", 8)
			lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_CYAN if str(l.get("club_id", "")) == "home" else LockerHubFormatter.COL_TEXT)
			_list_vbox.add_child(lbl)
		_draft_action_btn.visible = false
		_draft_next_btn.visible = true
		return

	_draft_action_btn.visible = true
	_draft_next_btn.visible = false
	var prospects: Array = draft_state.get("prospects", []) as Array
	for p_var in prospects:
		var p: Dictionary = p_var as Dictionary
		var pid: String = str(p.get("id", ""))
		var scouted: bool = bool(p.get("scouted", false))
		var pub: Dictionary = p.get("public_stats", {}) as Dictionary
		var pot_str: String = str(p.get("potential", "?")) if scouted else "?"
		var is_sel: bool = (_selected_prospect_id == pid)

		var card: PanelContainer = PanelContainer.new()
		card.theme_type_variation = &"CardPanel"
		if is_sel:
			card.add_theme_stylebox_override("panel", LockerHubFormatter.make_dark_row_style(Color("#163954"), LockerHubFormatter.COL_CYAN, 2))
		_list_vbox.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		card.add_child(row)

		var portrait: SdPortrait = SdPortrait.new(26.0)
		portrait.show_bg = false
		portrait.configure_player(p, false, "idle")
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var hide_unscouted: bool = not scouted
		portrait.portrait_clicked.connect(func(d: Dictionary) -> void: _detail_modal.open_player(d, false, {}, hide_unscouted))
		row.add_child(portrait)

		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "[%s] %s (%d세) · 점%d 속%d 체%d\n잠재 %s" % [
			str(p.get("pos", "OH")), str(p.get("name", pid)), int(p.get("age", 18)),
			int(pub.get("jmp", 60)), int(pub.get("spd", 60)), int(pub.get("sta", 60)), pot_str
		]
		lbl.add_theme_font_size_override("font_size", 7)
		lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_GOLD if scouted else LockerHubFormatter.COL_TEXT)
		row.add_child(lbl)

		var scout_btn: Button = Button.new()
		scout_btn.text = "조사" if not scouted else "완료"
		scout_btn.theme_type_variation = &"SubtleButton"
		InputHandler.ensure_touch_target(scout_btn, 40.0, 22.0)
		scout_btn.disabled = (scouted or tickets <= 0)
		scout_btn.add_theme_font_size_override("font_size", 7)
		scout_btn.pressed.connect(func() -> void:
			_play_click()
			var s_res: Dictionary = ai.scout_prospect(draft_state, pid)
			if bool(s_res.get("ok", false)):
				_set_status("스카우팅 완료: 잠재 [%s] (남은 %d회)" % [str(s_res["potential"]), int(s_res["tickets_left"])], true)
			_refresh_market()
		)
		row.add_child(scout_btn)

		var pick_btn: Button = Button.new()
		pick_btn.text = "선택됨" if is_sel else "선택"
		pick_btn.theme_type_variation = &"TabActive" if is_sel else &"Button"
		InputHandler.ensure_touch_target(pick_btn, 44.0, 22.0)
		pick_btn.add_theme_font_size_override("font_size", 7)
		pick_btn.pressed.connect(func() -> void:
			_play_click()
			_selected_prospect_id = pid
			_refresh_market()
		)
		row.add_child(pick_btn)

	if phase != "offseason":
		_draft_action_btn.disabled = true
		_draft_action_btn.text = "정규시즌 진행 중 (14R 종료 후 개방)"
		_draft_action_btn.theme_type_variation = &"SubtleButton"
	else:
		var has_pick: bool = (_selected_prospect_id != "")
		_draft_action_btn.disabled = not has_pick
		_draft_action_btn.text = "역순 드래프트 실행" if has_pick else "지명할 유망주를 선택하세요"
		_draft_action_btn.theme_type_variation = &"PrimaryCTA" if has_pick else &"SubtleButton"


func _build_reserve_tab(gs: Object, state: Dictionary, ai: AiDirector) -> void:
	_left_head_lbl.text = "2군 육성군 · 주급 50% · 터치 시 상세/매각"
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var reserves: Dictionary = roster.get("reserves", {}) as Dictionary
	var arr: Array = []
	for rid_var in reserves.keys():
		var rp: Dictionary = reserves[rid_var] as Dictionary
		if not rp.is_empty():
			var copy_p: Dictionary = rp.duplicate(false)
			copy_p["_rid"] = str(rid_var)
			arr.append(copy_p)
	var filtered: Array[Dictionary] = _filter_and_sort_players(arr)

	if filtered.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "조건에 맞는 2군 선수가 없습니다.\n우측 1군에서 [2군↓]로 내리거나 드래프트로 충원하세요."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.theme_type_variation = &"MutedLabel"
		_list_vbox.add_child(empty_lbl)
		return

	for rp in filtered:
		var rid: String = str(rp.get("_rid", rp.get("id", "")))
		var pot: String = str(rp.get("potential", "B"))
		var pos: String = str(rp.get("pos", "OH")).to_upper()
		var ovr: int = GrowthSystem.calc_ovr(rp)
		var res_wage: int = maxi(5, roundi(float(rp.get("wage", 14)) * 0.5))
		var sale_price: int = ai.estimate_sale_price(rp)

		var card: PanelContainer = PanelContainer.new()
		card.theme_type_variation = &"CardPanel"
		var c_sb: StyleBox = _clone_theme_panel_margin("CardPanel", 5.0, 3.0)
		if c_sb != null:
			card.add_theme_stylebox_override("panel", c_sb)
		_list_vbox.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		card.add_child(row)

		var portrait: SdPortrait = SdPortrait.new(26.0)
		portrait.show_bg = false
		portrait.configure_player(rp, false, "idle")
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var rp_copy: Dictionary = rp
		var rid_copy: String = rid
		portrait.portrait_clicked.connect(func(d: Dictionary) -> void:
			_detail_modal.open_player(d, false)
			_detail_modal.configure_sell_action(
				"매각 (+%s)" % LockerHubFormatter.format_budget_krw(sale_price),
				false,
				func() -> void: _confirm_sell_player(gs, state, ai, rid_copy, rp_copy, true, sale_price)
			)
		)
		row.add_child(portrait)

		var info_v: VBoxContainer = VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 1)
		row.add_child(info_v)

		var n_l: Label = Label.new()
		n_l.text = "[%s] %s (%d세) · %s · OVR %d" % [pos, str(rp.get("name", rid)), int(rp.get("age", 19)), pot, ovr]
		n_l.clip_text = true
		n_l.add_theme_font_override("font", _font_bold)
		n_l.add_theme_font_size_override("font_size", 8)
		n_l.add_theme_color_override("font_color", LockerHubFormatter.COL_GOLD if pot == "S" else LockerHubFormatter.COL_TEXT)
		info_v.add_child(n_l)

		var w_l: Label = Label.new()
		w_l.text = "2군 주급 %s · 예상 매각가 +%s" % [LockerHubFormatter.format_budget_krw(res_wage), LockerHubFormatter.format_budget_krw(sale_price)]
		w_l.theme_type_variation = &"MutedLabel"
		w_l.add_theme_font_size_override("font_size", 7)
		info_v.add_child(w_l)

		var call_btn: Button = Button.new()
		call_btn.text = "콜업↑"
		call_btn.theme_type_variation = &"ConfirmButton"
		InputHandler.ensure_touch_target(call_btn, 48.0, 22.0)
		call_btn.add_theme_font_size_override("font_size", 7)
		call_btn.pressed.connect(func() -> void:
			_play_click()
			var res: Dictionary = ai.promote_from_reserve(state, rid_copy)
			if bool(res.get("ok", false)):
				gs.call("save_current")
				_set_status("1군 콜업 완료: %s" % str(rp_copy.get("name", rid_copy)), true)
				_reveal_overlay.reveal_player(rp_copy, "CALL-UP TO 1ST SQUAD!")
			else:
				_set_status(str(res.get("message", "콜업 실패")), false)
			_refresh_market()
		)
		row.add_child(call_btn)


func _refresh_my_roster_panel(gs: Object, state: Dictionary, ai: AiDirector) -> void:
	ThemePreset.clear_children(_my_roster_vbox)
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var libero_id: String = str(roster.get("libero_id", ""))
	var pos_counts: Dictionary = {"S": 0, "OH": 0, "OP": 0, "MB": 0, "L": 0}
	for pid_var in players.keys():
		var ps: String = str((players[pid_var] as Dictionary).get("pos", "OH")).to_upper()
		pos_counts[ps] = int(pos_counts.get(ps, 0)) + 1

	_my_roster_head_lbl.text = "내 1군 선수단 (%d명 · 최소 7명)" % players.size()
	_my_roster_pos_lbl.text = "S:%d  OH:%d  OP:%d  MB:%d  L:%d  (터치=상세/매각)" % [
		int(pos_counts["S"]), int(pos_counts["OH"]), int(pos_counts["OP"]),
		int(pos_counts["MB"]), int(pos_counts["L"])
	]

	var can_move_out: bool = (players.size() > 7)
	for pid_var in players.keys():
		var pid: String = str(pid_var)
		var p: Dictionary = players[pid] as Dictionary
		var pos: String = str(p.get("pos", "OH")).to_upper()
		var ovr: int = GrowthSystem.calc_ovr(p)
		var sale_price: int = ai.estimate_sale_price(p)
		var pot: String = str(p.get("potential", "B"))

		var card: PanelContainer = PanelContainer.new()
		card.theme_type_variation = &"CardPanel"
		card.custom_minimum_size = Vector2(0.0, 34.0)
		var c_sb: StyleBox = _clone_theme_panel_margin("CardPanel", 5.0, 2.0)
		if c_sb != null:
			card.add_theme_stylebox_override("panel", c_sb)
		_my_roster_vbox.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		card.add_child(row)

		var open_detail_cb: Callable = func() -> void:
			_play_click()
			_detail_modal.open_player(p, false)
			_detail_modal.configure_sell_action(
				"매각 (+%s)" % LockerHubFormatter.format_budget_krw(sale_price),
				not can_move_out,
				func() -> void: _confirm_sell_player(gs, state, ai, pid, p, false, sale_price),
				"1군 최소 7명 유지 필요" if not can_move_out else "확인 팝업 후 매각 진행"
			)

		var portrait: SdPortrait = SdPortrait.new(24.0)
		portrait.show_bg = false
		portrait.configure_player(p, false, "idle")
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		portrait.portrait_clicked.connect(func(_d: Dictionary) -> void: open_detail_cb.call())
		row.add_child(portrait)

		var pos_chip: PanelContainer = PanelContainer.new()
		pos_chip.custom_minimum_size = Vector2(15.0, 10.0)
		pos_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pos_chip.add_theme_stylebox_override("panel", LockerHubFormatter.make_chip_style(LockerHubFormatter.get_position_color(pos), LockerHubFormatter.COL_OUTLINE, 2.0, 0.0))
		row.add_child(pos_chip)
		var pl: Label = Label.new()
		pl.text = pos
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.add_theme_font_override("font", _font_px)
		pl.add_theme_font_size_override("font_size", 6)
		pl.add_theme_color_override("font_color", Color("#FFFFFF"))
		pos_chip.add_child(pl)

		var info_btn: Button = Button.new()
		info_btn.flat = true
		info_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		info_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_btn.clip_text = true
		info_btn.text = "%s%s  %s·%d" % [_short_name(str(p.get("name", pid))), "★" if pid == libero_id else "", pot, ovr]
		info_btn.add_theme_font_override("font", _font_bold)
		info_btn.add_theme_font_size_override("font_size", 8)
		info_btn.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
		info_btn.add_theme_color_override("font_hover_color", LockerHubFormatter.COL_CYAN)
		var esb: StyleBoxEmpty = StyleBoxEmpty.new()
		info_btn.add_theme_stylebox_override("normal", esb)
		info_btn.add_theme_stylebox_override("hover", esb)
		info_btn.add_theme_stylebox_override("pressed", esb)
		info_btn.add_theme_stylebox_override("focus", esb)
		info_btn.pressed.connect(open_detail_cb)
		row.add_child(info_btn)

		# 실수 방지: 리스트에는 [2군↓]만 배치, 매각은 선수 상세 팝업 내부로 격리
		var demote_btn: Button = Button.new()
		demote_btn.text = "2군↓"
		demote_btn.theme_type_variation = &"SubtleButton"
		demote_btn.tooltip_text = "2군으로 내리기"
		InputHandler.ensure_touch_target(demote_btn, 40.0, 22.0)
		demote_btn.add_theme_font_size_override("font_size", 7)
		demote_btn.disabled = not can_move_out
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
		row.add_child(demote_btn)


func _confirm_sell_player(gs: Object, state: Dictionary, ai: AiDirector, pid: String, p: Dictionary, is_reserve: bool, sale_price: int) -> void:
	var tag: String = "2군" if is_reserve else "1군"
	_open_confirm_modal(
		"%s 선수 매각 확인" % tag,
		"%s (%s) 선수를 이적시장에 매각하시겠습니까?\n예상 이적료 수입: +%s" % [
			str(p.get("name", pid)),
			str(p.get("pos", "OH")),
			LockerHubFormatter.format_budget_krw(sale_price)
		],
		"매각 확정",
		func() -> void:
			var res: Dictionary = ai.sell_player(state, pid, is_reserve)
			if bool(res.get("ok", false)):
				var brk: Dictionary = NewsService.generate_transfer_breaking(state, "sell", p, int(res.get("price", 0)))
				gs.call("save_current")
				_set_status("%s 선수 매각: %s (+%s)" % [tag, str(res.get("player_name", "")), LockerHubFormatter.format_budget_krw(int(res.get("price", 0)))], true)
				_newspaper_modal.open_breaking(brk, state)
			else:
				_set_status(str(res.get("message", "매각 불가")), false)
			_refresh_market()
	)


func _build_confirm_modal() -> void:
	_confirm_modal.set_anchors_preset(Control.PRESET_CENTER)
	_confirm_modal.offset_left = -158.0
	_confirm_modal.offset_right = 158.0
	_confirm_modal.offset_top = -84.0
	_confirm_modal.offset_bottom = 84.0
	_confirm_modal.visible = false
	_confirm_modal.z_index = 68
	ThemePreset.attach_modal_dimmer(_confirm_modal, 0.78)
	add_child(_confirm_modal)

	var c_root: VBoxContainer = VBoxContainer.new()
	c_root.add_theme_constant_override("separation", 6)
	_confirm_modal.add_child(c_root)

	var c_hdr: PanelContainer = PanelContainer.new()
	c_hdr.theme_type_variation = &"HudPanel"
	c_root.add_child(c_hdr)

	_confirm_title_lbl.text = "조치 확인"
	_confirm_title_lbl.theme_type_variation = &"SectionHeader"
	_confirm_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_title_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_RED)
	c_hdr.add_child(_confirm_title_lbl)

	var body_card: PanelContainer = PanelContainer.new()
	body_card.theme_type_variation = &"CardPanel"
	body_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c_root.add_child(body_card)

	_confirm_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_body_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_confirm_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_body_lbl.add_theme_font_size_override("font_size", 8)
	_confirm_body_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
	body_card.add_child(_confirm_body_lbl)

	var br: HBoxContainer = HBoxContainer.new()
	br.alignment = BoxContainer.ALIGNMENT_CENTER
	br.add_theme_constant_override("separation", 8)
	c_root.add_child(br)

	var cancel_b: Button = Button.new()
	cancel_b.text = "취소"
	cancel_b.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(cancel_b, 96.0, 24.0)
	cancel_b.pressed.connect(func() -> void:
		_play_click()
		_confirm_modal.visible = false
		_confirm_callback = Callable()
	)
	br.add_child(cancel_b)

	_confirm_ok_btn.text = "확정"
	_confirm_ok_btn.theme_type_variation = &"DangerButton"
	InputHandler.ensure_touch_target(_confirm_ok_btn, 102.0, 24.0)
	_confirm_ok_btn.pressed.connect(func() -> void:
		_play_click()
		var cb: Callable = _confirm_callback
		_confirm_modal.visible = false
		_confirm_callback = Callable()
		if cb.is_valid():
			cb.call()
	)
	br.add_child(_confirm_ok_btn)


func _open_confirm_modal(title_txt: String, body_txt: String, ok_label: String, on_confirm: Callable) -> void:
	_confirm_title_lbl.text = title_txt
	_confirm_body_lbl.text = body_txt
	_confirm_ok_btn.text = ok_label
	_confirm_callback = on_confirm
	_confirm_modal.visible = true


func _build_coach_detail_modal() -> void:
	_coach_detail_modal.set_anchors_preset(Control.PRESET_CENTER)
	_coach_detail_modal.offset_left = -168.0
	_coach_detail_modal.offset_right = 168.0
	_coach_detail_modal.offset_top = -102.0
	_coach_detail_modal.offset_bottom = 102.0
	_coach_detail_modal.visible = false
	_coach_detail_modal.z_index = 66
	ThemePreset.attach_modal_dimmer(_coach_detail_modal, 0.78)
	add_child(_coach_detail_modal)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 6)
	_coach_detail_modal.add_child(root_v)

	var hdr: PanelContainer = PanelContainer.new()
	hdr.theme_type_variation = &"HudPanel"
	root_v.add_child(hdr)

	var hdr_r: HBoxContainer = HBoxContainer.new()
	hdr.add_child(hdr_r)

	_cd_title_lbl.text = "코치 상세"
	_cd_title_lbl.theme_type_variation = &"SectionHeader"
	_cd_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cd_title_lbl.add_theme_font_size_override("font_size", 9)
	hdr_r.add_child(_cd_title_lbl)

	var close_b: Button = Button.new()
	close_b.text = "닫기 [X]"
	close_b.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(close_b, 56.0, 22.0)
	close_b.add_theme_font_size_override("font_size", 8)
	close_b.pressed.connect(func() -> void:
		_play_click()
		_coach_detail_modal.visible = false
		_cd_fire_cb = Callable()
	)
	hdr_r.add_child(close_b)

	var body_card: PanelContainer = PanelContainer.new()
	body_card.theme_type_variation = &"CardPanel"
	body_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(body_card)

	var body_h: HBoxContainer = HBoxContainer.new()
	body_h.add_theme_constant_override("separation", 8)
	body_card.add_child(body_h)

	_cd_portrait.show_bg = false
	_cd_portrait.clickable = false
	_cd_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body_h.add_child(_cd_portrait)

	_cd_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cd_info_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cd_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cd_info_lbl.add_theme_font_size_override("font_size", 8)
	_cd_info_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
	body_h.add_child(_cd_info_lbl)

	var act_r: HBoxContainer = HBoxContainer.new()
	act_r.add_theme_constant_override("separation", 6)
	root_v.add_child(act_r)

	var hint_l: Label = Label.new()
	hint_l.text = "※ 해고는 확인 팝업을 거쳐 진행됩니다."
	hint_l.theme_type_variation = &"MutedLabel"
	hint_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_l.add_theme_font_size_override("font_size", 7)
	act_r.add_child(hint_l)

	_cd_fire_btn.text = "해고"
	_cd_fire_btn.theme_type_variation = &"DangerButton"
	InputHandler.ensure_touch_target(_cd_fire_btn, 78.0, 24.0)
	_cd_fire_btn.add_theme_font_size_override("font_size", 8)
	_cd_fire_btn.pressed.connect(func() -> void:
		_play_click()
		var cb: Callable = _cd_fire_cb
		_coach_detail_modal.visible = false
		_cd_fire_cb = Callable()
		if cb.is_valid():
			cb.call()
	)
	act_r.add_child(_cd_fire_btn)


func _open_coach_detail_modal(cd: Dictionary, role_label: String, role_key: String, eff_desc: String, on_fire: Callable) -> void:
	_cd_title_lbl.text = "[%s] %s (%s급)" % [role_label, str(cd.get("name", "")), str(cd.get("grade", "B"))]
	_cd_portrait.configure_coach(cd, role_key)
	_cd_info_lbl.text = "보직: %s\n등급: %s급\n주급: %s\n효과: %s" % [
		role_label,
		str(cd.get("grade", "B")),
		LockerHubFormatter.format_budget_krw(int(cd.get("wage", 0))),
		eff_desc
	]
	_cd_fire_cb = on_fire
	_coach_detail_modal.visible = true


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
		_set_status("드래프트 완료! 지명 신인은 [2군 관리]에 합류했습니다.", true)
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
	sim.start_next_season(state)
	gs.set("active_draft_state", {})
	gs.call("save_current")
	_goto_scene("res://ui/Views/HubView.tscn")


func _coach_role_effect_desc(dm: Object, role_key: String, cd: Dictionary = {}) -> String:
	var pb_id: String = str(cd.get("unlock_playbook_id", ""))
	var pb_str: String = (" · 해금:%s" % _resolve_playbook_name(dm, pb_id)) if pb_id != "" else ""
	if role_key == "head":
		return "전술 해금 · 실시간 조언" + pb_str
	if role_key == "offense":
		return "공격 훈련 +15%" + pb_str
	if role_key == "defense":
		return "수비 훈련 +15%" + pb_str
	return "피로도 -40%" + pb_str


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


func _open_newspaper_manually() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	_newspaper_modal.open_issue(NewsService.generate_weekly_issue(state), state)


func _goto_scene(path: String) -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("change_scene_smooth"):
		gs.call("change_scene_smooth", path)
	else:
		get_tree().change_scene_to_file(path)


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
	_status_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_GREEN if is_ok else LockerHubFormatter.COL_RED)


func _play_click() -> void:
	var sm: Object = get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.call("play_click")


func _clone_theme_panel_margin(type_name: String, pad_x: float, pad_y: float) -> StyleBox:
	if theme == null:
		return null
	var base: StyleBox = theme.get_stylebox("panel", type_name)
	if base == null:
		return null
	var dup: StyleBox = base.duplicate() as StyleBox
	dup.content_margin_left = pad_x
	dup.content_margin_right = pad_x
	dup.content_margin_top = pad_y
	dup.content_margin_bottom = pad_y
	return dup


func _apply_compact_button_margins(btn: Button, type_name: String, pad_x: float, pad_y: float) -> void:
	if theme == null:
		return
	for state_name in ["normal", "hover", "pressed", "disabled"]:
		var base: StyleBox = theme.get_stylebox(state_name, type_name)
		if base == null:
			continue
		var dup: StyleBox = base.duplicate() as StyleBox
		dup.content_margin_left = pad_x
		dup.content_margin_right = pad_x
		dup.content_margin_top = pad_y + (1.0 if state_name == "pressed" else 0.0)
		dup.content_margin_bottom = pad_y + (0.0 if state_name == "pressed" else 1.0)
		btn.add_theme_stylebox_override(state_name, dup)


func _style_dark_vscroll(scroll: ScrollContainer) -> void:
	var vsb: VScrollBar = scroll.get_v_scroll_bar()
	if vsb == null:
		return
	vsb.custom_minimum_size = Vector2(5.0, 0.0)
	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = LockerHubFormatter.COL_BG_DEEP
	track.border_color = LockerHubFormatter.COL_OUTLINE
	track.set_border_width_all(1)
	var grab: StyleBoxFlat = StyleBoxFlat.new()
	grab.bg_color = Color("#354C70")
	grab.border_color = LockerHubFormatter.COL_CYAN
	grab.set_border_width_all(1)
	vsb.add_theme_stylebox_override("scroll", track)
	vsb.add_theme_stylebox_override("grabber", grab)
	vsb.add_theme_stylebox_override("grabber_highlight", grab)
	vsb.add_theme_stylebox_override("grabber_pressed", grab)
