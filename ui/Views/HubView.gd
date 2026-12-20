extends Control

## ux_step 4 (메인 홈 Phase A: 주간 준비) & ux_step 8 (메인 홈 Phase B: 출전 대기)
## 시즌 달력, 다음 상대 프리뷰, 8개 구단 순위표, 주간 이벤트 모달, 이적시장/드래프트/유스콜업 연결

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)

var _top_info_label: Label = Label.new()
var _step_badge_label: Label = Label.new()
var _btn_news: Button = Button.new()
var _btn_hof: Button = Button.new()
var _btn_locker: Button = Button.new()
var _btn_market: Button = Button.new()
var _btn_guide: Button = Button.new()
var _btn_settings: Button = Button.new()
var _btn_account: Button = Button.new()
var _account_menu: PopupMenu = PopupMenu.new()
var _dot_market: Panel = Panel.new()
var _dot_cta: Panel = Panel.new()
var _squad_row: HBoxContainer = HBoxContainer.new()
var _newspaper_modal: NewspaperModal = NewspaperModal.new()
var _detail_modal: PlayerDetailModal = PlayerDetailModal.new()
var _settings_modal: SettingsModal = SettingsModal.new()
var _guide_modal: GuideModal = GuideModal.new()
var _hof_modal: HallOfFameModal = HallOfFameModal.new()

var _calendar_row: HBoxContainer = HBoxContainer.new()
var _opp_home_emblem: ClubEmblem = ClubEmblem.new(24.0)
var _opp_away_emblem: ClubEmblem = ClubEmblem.new(24.0)
var _opp_vs_lbl: Label = Label.new()
var _opp_preview_label: Label = Label.new()
var _news_label: Label = Label.new()
var _main_cta_btn: Button = Button.new()
var _standings_vbox: VBoxContainer = VBoxContainer.new()
var _standings_goal_lbl: Label = Label.new()
var _standings_prog: ProgressBar = ProgressBar.new()
var _home_header_emblem: ClubEmblem = ClubEmblem.new(26.0)

var _event_modal: PanelContainer = PanelContainer.new()
var _event_title_lbl: Label = Label.new()
var _event_diorama: EventDioramaCanvas = EventDioramaCanvas.new(78.0)
var _event_desc_lbl: Label = Label.new()
var _event_choices_vbox: VBoxContainer = VBoxContainer.new()

var _toast_label: Label = Label.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_active_career()
	_build_ui()
	_refresh_locale_texts()
	_refresh_view()
	_check_guide_onboarding_hint()
	_check_weekly_event_trigger()
	_check_weekly_newspaper()
	var snd: Object = get_node_or_null("/root/SoundManager")
	if snd != null and snd.has_method("play_bgm"):
		snd.call("play_bgm", "menu")
	var lm: Object = get_node_or_null("/root/LocaleManager")
	if lm != null:
		lm.connect("locale_changed", func(_nl: String) -> void: _refresh_locale_texts())


func _refresh_locale_texts() -> void:
	var lm: Object = get_node_or_null("/root/LocaleManager")
	if lm == null:
		return
	_btn_news.text = str(lm.call("tr_key", "nav_news", "신문"))
	_btn_hof.text = str(lm.call("tr_key", "nav_hof", "전당"))
	_btn_locker.text = str(lm.call("tr_key", "nav_locker", "라커룸"))
	_btn_market.text = str(lm.call("tr_key", "nav_market", "이적시장"))
	_btn_settings.text = str(lm.call("tr_key", "settings", "설정"))


func _check_guide_onboarding_hint() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var st: Dictionary = gs.get("current_state") as Dictionary
	var meta: Dictionary = st.get("save_meta", {}) as Dictionary
	if int(meta.get("season", 1)) == 1 and int(meta.get("week", 1)) == 1 and not bool(meta.get("guide_seen", false)):
		ThemePreset.apply_header_button_theme(_btn_guide, preset, true, Color("#EA580C"))


func _ensure_active_career() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null and (gs.get("current_state") as Dictionary).is_empty():
		gs.call("new_career", "rebuild_dynasty", 1, "와일드카드 VC")


func _build_ui() -> void:
	var stage: Control = ThemePreset.attach_responsive_stage(self, Color("#132038"))

	# 1. 상단 프로 브로드캐스트 구단 헤더 바 (y: 0..42)
	var top_panel: PanelContainer = PanelContainer.new()
	top_panel.position = Vector2(0, 0)
	top_panel.size = Vector2(640, 42)
	top_panel.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#06B6D4")))
	stage.add_child(top_panel)

	var top_hbox: HBoxContainer = HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 8)
	top_panel.add_child(top_hbox)

	_home_header_emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_hbox.add_child(_home_header_emblem)

	var info_col: VBoxContainer = VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.add_theme_constant_override("separation", 0)
	top_hbox.add_child(info_col)

	_step_badge_label.add_theme_font_override("font", _font_bold)
	_step_badge_label.add_theme_font_size_override("font_size", 8)
	_step_badge_label.add_theme_color_override("font_color", Color("#38BDF8"))
	info_col.add_child(_step_badge_label)

	_top_info_label.clip_text = true
	_top_info_label.add_theme_font_override("font", ThemePreset.create_stat_font(true))
	_top_info_label.add_theme_font_size_override("font_size", 9)
	_top_info_label.add_theme_color_override("font_color", Color("#F8FAFC"))
	info_col.add_child(_top_info_label)

	_btn_news.text = "신문"
	_btn_hof.text = "전당"
	_btn_locker.text = "라커룸"
	_btn_market.text = "이적시장"
	_btn_guide.text = "?"
	_btn_settings.text = "설정"
	top_hbox.add_theme_constant_override("separation", 4)
	for pair in [
		{"b": _btn_news, "w": 42.0},
		{"b": _btn_hof, "w": 42.0},
		{"b": _btn_locker, "w": 52.0},
		{"b": _btn_market, "w": 60.0},
		{"b": _btn_guide, "w": 26.0},
		{"b": _btn_settings, "w": 42.0}
	]:
		var b: Button = pair["b"] as Button
		InputHandler.ensure_touch_target(b, float(pair["w"]), 24.0)
		b.add_theme_font_size_override("font_size", 8)
		ThemePreset.apply_header_button_theme(b, preset, false)
		top_hbox.add_child(b)

	_btn_news.pressed.connect(func() -> void: _open_newspaper_manually())
	_btn_hof.pressed.connect(func() -> void:
		var gs_h: Object = get_node_or_null("/root/GameState")
		if gs_h != null:
			_hof_modal.open(gs_h.get("current_state") as Dictionary)
	)
	_btn_guide.pressed.connect(func() -> void:
		var gs_g: Object = get_node_or_null("/root/GameState")
		if gs_g != null:
			var st_g: Dictionary = gs_g.get("current_state") as Dictionary
			var meta_g: Dictionary = st_g.get("save_meta", {}) as Dictionary
			meta_g["guide_seen"] = true
			st_g["save_meta"] = meta_g
			ThemePreset.apply_header_button_theme(_btn_guide, preset, false)
		_guide_modal.open(0)
	)
	_btn_settings.pressed.connect(func() -> void: _settings_modal.open(true))

	_btn_account.text = "계정"
	InputHandler.ensure_touch_target(_btn_account, 52.0, 24.0)
	_btn_account.add_theme_font_size_override("font_size", 8)
	_btn_account.clip_text = true
	ThemePreset.apply_header_button_theme(_btn_account, preset, false)
	top_hbox.add_child(_btn_account)
	_account_menu.add_item("Google로 로그인", 0)
	_account_menu.add_item("게스트로 로그인", 1)
	_account_menu.add_item("로그아웃", 2)
	var hpm_panel: StyleBoxFlat = StyleBoxFlat.new()
	hpm_panel.bg_color = Color("#FFFFFF")
	hpm_panel.border_color = Color("#CBD5E1")
	hpm_panel.set_border_width_all(1)
	hpm_panel.set_corner_radius_all(6)
	hpm_panel.content_margin_left = 8
	hpm_panel.content_margin_right = 8
	hpm_panel.content_margin_top = 4
	hpm_panel.content_margin_bottom = 4
	hpm_panel.shadow_color = Color(0.06, 0.09, 0.16, 0.18)
	hpm_panel.shadow_size = 6
	var hpm_hover: StyleBoxFlat = StyleBoxFlat.new()
	hpm_hover.bg_color = Color("#EFF6FF")
	hpm_hover.set_corner_radius_all(4)
	_account_menu.add_theme_stylebox_override("panel", hpm_panel)
	_account_menu.add_theme_stylebox_override("hover", hpm_hover)
	_account_menu.add_theme_color_override("font_color", Color("#0F172A"))
	_account_menu.add_theme_color_override("font_hover_color", Color("#0369A1"))
	_account_menu.add_theme_color_override("font_disabled_color", Color("#94A3B8"))
	_account_menu.add_theme_font_size_override("font_size", 8)
	_account_menu.id_pressed.connect(_on_account_menu_id)
	add_child(_account_menu)
	_btn_account.pressed.connect(func() -> void:
		_refresh_account_button()
		_account_menu.position = Vector2i(520, 44)
		_account_menu.popup()
	)
	_refresh_account_button()

	_btn_locker.pressed.connect(func() -> void:
		var gs_l: Object = get_node_or_null("/root/GameState")
		if gs_l != null and gs_l.has_method("change_scene_smooth"):
			gs_l.call("change_scene_smooth", "res://ui/Views/LockerRoomView.tscn")
		else:
			get_tree().change_scene_to_file("res://ui/Views/LockerRoomView.tscn")
	)
	_btn_market.pressed.connect(func() -> void:
		var gs_m: Object = get_node_or_null("/root/GameState")
		if gs_m != null:
			gs_m.set("market_initial_tab", "fa")
			if gs_m.has_method("change_scene_smooth"):
				gs_m.call("change_scene_smooth", "res://ui/Views/MarketView.tscn")
				return
		get_tree().change_scene_to_file("res://ui/Views/MarketView.tscn")
	)
	_attach_dot_badge(_btn_market, _dot_market)

	# 2. 좌측 컬럼: 시즌 달력 + 다음 상대 프리뷰 + 뉴스 + 메인 CTA (x: 8..324, y: 48..352)
	var left_vbox: VBoxContainer = VBoxContainer.new()
	left_vbox.position = Vector2(8, 48)
	left_vbox.size = Vector2(316, 304)
	left_vbox.add_theme_constant_override("separation", 6)
	stage.add_child(left_vbox)

	# 시즌 달력 카드
	var cal_panel: PanelContainer = PanelContainer.new()
	cal_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	left_vbox.add_child(cal_panel)

	var cal_vbox: VBoxContainer = VBoxContainer.new()
	cal_vbox.add_theme_constant_override("separation", 4)
	cal_panel.add_child(cal_vbox)

	var cal_title: Label = Label.new()
	cal_title.text = "정규시즌 달력 (14라운드 · 2바퀴 풀리그)"
	cal_title.add_theme_font_override("font", _font_bold)
	cal_title.add_theme_font_size_override("font_size", 9)
	cal_title.add_theme_color_override("font_color", Color("#0284C7"))
	cal_vbox.add_child(cal_title)

	_calendar_row.add_theme_constant_override("separation", 3)
	cal_vbox.add_child(_calendar_row)

	# 다음 상대 VS 브로드캐스트 매치업 카드
	var opp_panel: PanelContainer = PanelContainer.new()
	opp_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	left_vbox.add_child(opp_panel)

	var opp_hbox: HBoxContainer = HBoxContainer.new()
	opp_hbox.add_theme_constant_override("separation", 6)
	opp_panel.add_child(opp_hbox)

	opp_hbox.add_child(_opp_home_emblem)
	var vs_tag: PanelContainer = PanelContainer.new()
	vs_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vs_tag.add_theme_stylebox_override("panel", ThemePreset.make_tag_style(Color("#0F1B30"), Color("#EA580C"), 3))
	opp_hbox.add_child(vs_tag)

	_opp_vs_lbl.text = "VS"
	_opp_vs_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(_opp_vs_lbl, "stat", 8)
	_opp_vs_lbl.add_theme_color_override("font_color", Color("#FB923C"))
	vs_tag.add_child(_opp_vs_lbl)
	opp_hbox.add_child(_opp_away_emblem)

	_opp_preview_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_opp_preview_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_opp_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_opp_preview_label.add_theme_font_override("font", _font_bold)
	_opp_preview_label.add_theme_font_size_override("font_size", 8)
	_opp_preview_label.add_theme_color_override("font_color", Color("#1E293B"))
	opp_hbox.add_child(_opp_preview_label)

	# 주전 SD 클럽하우스 라이브 연습장 (터치 시 능력치 팝업)
	var squad_panel: PanelContainer = PanelContainer.new()
	squad_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	left_vbox.add_child(squad_panel)
	var squad_vbox: VBoxContainer = VBoxContainer.new()
	squad_vbox.add_theme_constant_override("separation", 3)
	squad_panel.add_child(squad_vbox)
	var squad_ribbon: PanelContainer = PanelContainer.new()
	squad_ribbon.add_theme_stylebox_override("panel", ThemePreset.make_ribbon_style(Color("#132038"), Color("#06B6D4")))
	squad_vbox.add_child(squad_ribbon)
	var squad_title: Label = Label.new()
	squad_title.text = "주전 6인 라이브 훈련장 (터치 시 능력치)"
	ThemePreset.apply_font_token(squad_title, "section", 8)
	squad_title.add_theme_color_override("font_color", Color("#F8FAFC"))
	squad_ribbon.add_child(squad_title)

	var gym_stage: PanelContainer = PanelContainer.new()
	gym_stage.custom_minimum_size = Vector2(0, 56)
	var gym_sb: StyleBoxFlat = StyleBoxFlat.new()
	gym_sb.bg_color = Color("#00000000")
	gym_stage.add_theme_stylebox_override("panel", gym_sb)
	squad_vbox.add_child(gym_stage)
	var gym_bg: _HubGymDiorama = _HubGymDiorama.new()
	gym_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	gym_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gym_stage.add_child(gym_bg)
	_squad_row.add_theme_constant_override("separation", 10)
	_squad_row.alignment = BoxContainer.ALIGNMENT_CENTER
	gym_stage.add_child(_squad_row)

	# 뉴스 피드 카드
	var news_panel: PanelContainer = PanelContainer.new()
	news_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	news_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	left_vbox.add_child(news_panel)

	var news_vbox: VBoxContainer = VBoxContainer.new()
	news_vbox.add_theme_constant_override("separation", 2)
	news_panel.add_child(news_vbox)

	var n_title: Label = Label.new()
	n_title.text = "구단 & 리그 뉴스"
	n_title.add_theme_font_override("font", _font_bold)
	n_title.add_theme_font_size_override("font_size", 9)
	n_title.add_theme_color_override("font_color", Color("#B45309"))
	news_vbox.add_child(n_title)

	_news_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_news_label.add_theme_font_override("font", _font_reg)
	_news_label.add_theme_font_size_override("font_size", 8)
	_news_label.add_theme_color_override("font_color", Color("#475569"))
	news_vbox.add_child(_news_label)

	_toast_label.add_theme_font_override("font", _font_bold)
	_toast_label.add_theme_font_size_override("font_size", 8)
	_toast_label.add_theme_color_override("font_color", Color("#16A34A"))
	_toast_label.visible = false
	left_vbox.add_child(_toast_label)

	# 메인 진행 CTA 버튼 (선명한 코랄 프라이머리 액션)
	InputHandler.ensure_touch_target(_main_cta_btn, 316.0, 34.0)
	_main_cta_btn.add_theme_font_size_override("font_size", 10)
	ThemePreset.apply_button_theme(_main_cta_btn, preset, true, true, false)
	_main_cta_btn.pressed.connect(_on_main_cta_pressed)
	_attach_dot_badge(_main_cta_btn, _dot_cta)
	left_vbox.add_child(_main_cta_btn)

	# 3. 우측 컬럼: 8개 구단 프로 리그 순위표 (x: 332..632, y: 48..352)
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.position = Vector2(332, 48)
	right_panel.size = Vector2(300, 304)
	right_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	stage.add_child(right_panel)

	var rv: VBoxContainer = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 4)
	right_panel.add_child(rv)

	var r_ribbon: PanelContainer = PanelContainer.new()
	r_ribbon.add_theme_stylebox_override("panel", ThemePreset.make_ribbon_style(Color("#132038"), Color("#06B6D4")))
	rv.add_child(r_ribbon)

	var r_title: Label = Label.new()
	r_title.text = "정규리그 순위표 (8개 구단)"
	ThemePreset.apply_font_token(r_title, "section", 9)
	r_title.add_theme_color_override("font_color", Color("#F8FAFC"))
	r_ribbon.add_child(r_title)

	_standings_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_standings_vbox.add_theme_constant_override("separation", 2)
	rv.add_child(_standings_vbox)

	var goal_foot: PanelContainer = PanelContainer.new()
	var gf_sb: StyleBoxFlat = ThemePreset.make_subcard_style(false, Color("#F8FAFC"), Color("#E2E8F0"))
	gf_sb.content_margin_left = 7.0
	gf_sb.content_margin_right = 7.0
	gf_sb.content_margin_top = 4.0
	gf_sb.content_margin_bottom = 4.0
	goal_foot.add_theme_stylebox_override("panel", gf_sb)
	rv.add_child(goal_foot)

	var gfv: VBoxContainer = VBoxContainer.new()
	gfv.add_theme_constant_override("separation", 3)
	goal_foot.add_child(gfv)

	_standings_goal_lbl.add_theme_font_override("font", ThemePreset.create_stat_font(true))
	_standings_goal_lbl.add_theme_font_size_override("font_size", 8)
	_standings_goal_lbl.add_theme_color_override("font_color", Color("#0369A1"))
	_standings_goal_lbl.clip_text = true
	gfv.add_child(_standings_goal_lbl)

	_standings_prog.min_value = 0.0
	_standings_prog.max_value = 14.0
	_standings_prog.value = 0.0
	_standings_prog.show_percentage = false
	_standings_prog.custom_minimum_size = Vector2(0.0, 5.0)
	var pbg: StyleBoxFlat = StyleBoxFlat.new()
	pbg.bg_color = Color("#E2E8F0")
	pbg.set_corner_radius_all(2)
	var pfill: StyleBoxFlat = StyleBoxFlat.new()
	pfill.bg_color = Color("#0EA5E9")
	pfill.set_corner_radius_all(2)
	_standings_prog.add_theme_stylebox_override("background", pbg)
	_standings_prog.add_theme_stylebox_override("fill", pfill)
	gfv.add_child(_standings_prog)

	# 4. 주간 팀 이벤트 / 드래프트 모달
	_build_event_modal(stage)
	_newspaper_modal.choice_applied.connect(func(msg: String) -> void:
		_toast_label.text = msg
		_toast_label.visible = true
		_refresh_view()
	)
	stage.add_child(_newspaper_modal)
	stage.add_child(_detail_modal)
	stage.add_child(_settings_modal)
	stage.add_child(_guide_modal)
	stage.add_child(_hof_modal)


func _refresh_squad(state: Dictionary) -> void:
	ThemePreset.clear_children(_squad_row)
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var starters: Array = roster.get("starter_ids", []) as Array
	for sid_var in starters:
		var p: Dictionary = players.get(str(sid_var), {}) as Dictionary
		if p.is_empty():
			continue
		var col: VBoxContainer = VBoxContainer.new()
		col.custom_minimum_size = Vector2(40, 0)
		col.add_theme_constant_override("separation", 1)
		_squad_row.add_child(col)
		var portrait: SdPortrait = SdPortrait.new(32.0)
		portrait.configure_player(p, false, "idle")
		portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		portrait.show_bg = false
		portrait.animate = true
		portrait.portrait_clicked.connect(func(d: Dictionary) -> void: _detail_modal.open_player(d, false))
		col.add_child(portrait)
		var tag: Label = Label.new()
		var p_short: String = str(p.get("name", "")).split(" ")[-1]
		if p_short.length() > 3:
			p_short = p_short.substr(0, 3)
		tag.text = "%s %s" % [str(p.get("pos", "OH")), p_short]
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.add_theme_font_override("font", _font_bold)
		tag.add_theme_font_size_override("font_size", 7)
		tag.add_theme_color_override("font_color", Color("#FFFFFF"))
		tag.add_theme_color_override("font_outline_color", Color("#1E1624"))
		tag.add_theme_constant_override("outline_size", 3)
		col.add_child(tag)


func _build_event_modal(stage: Control) -> void:
	_event_modal.set_anchors_preset(Control.PRESET_CENTER)
	_event_modal.offset_left = -194.0
	_event_modal.offset_right = 194.0
	_event_modal.offset_top = -146.0
	_event_modal.offset_bottom = 146.0
	_event_modal.visible = false
	_event_modal.z_index = 66
	_event_modal.add_theme_stylebox_override("panel", ThemePreset.make_flush_modal_style(Color("#FAFBFD"), Color("#1E293B")))
	ThemePreset.attach_modal_dimmer(_event_modal, 0.74)
	stage.add_child(_event_modal)

	var outer_v: VBoxContainer = VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 0)
	_event_modal.add_child(outer_v)

	var hdr: PanelContainer = PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#F97316"), true))
	outer_v.add_child(hdr)

	ThemePreset.apply_font_token(_event_title_lbl, "heading", 10)
	_event_title_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	hdr.add_child(_event_title_lbl)

	var body_m: MarginContainer = MarginContainer.new()
	body_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_m.add_theme_constant_override("margin_left", 10)
	body_m.add_theme_constant_override("margin_right", 10)
	body_m.add_theme_constant_override("margin_top", 8)
	body_m.add_theme_constant_override("margin_bottom", 10)
	outer_v.add_child(body_m)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 7)
	body_m.add_child(vbox)

	vbox.add_child(_event_diorama)

	var desc_card: PanelContainer = PanelContainer.new()
	desc_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(false, Color("#FFFFFF"), Color("#E2E8F0")))
	vbox.add_child(desc_card)

	_event_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_event_desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(_event_desc_lbl, "body", 9)
	_event_desc_lbl.add_theme_color_override("font_color", Color("#1E293B"))
	desc_card.add_child(_event_desc_lbl)

	_event_choices_vbox.add_theme_constant_override("separation", 5)
	vbox.add_child(_event_choices_vbox)


func _refresh_view() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator

	var season: int = int(meta.get("season", 1))
	var week: int = int(meta.get("week", 1))
	var step: int = int(meta.get("ux_step", 4))
	var phase: String = str(meta.get("phase", "regular"))
	var avail_cnt: int = sim.get_available_roster_count(state)
	var total_cnt: int = sim.get_total_roster_count(state)

	var step_desc: String = "전력 준비" if step < 8 else "출전 대기"
	if phase == "offseason":
		step_desc = "비시즌 드래프트"
	_step_badge_label.text = "SEASON %d · %d주차 · %s" % [season, week, step_desc]
	_top_info_label.text = "%s | %s | 신뢰 %d | 로스터 %d/%d명" % [
		str(club.get("club_name", "와일드카드 VC")),
		ThemePreset.format_money(int(club.get("funds", 0))),
		int(club.get("owner_trust", 75)),
		avail_cnt,
		total_cnt
	]

	_home_header_emblem.configure_from_state(state, "home", str(club.get("club_name", "와일드카드 VC")))
	_refresh_calendar(state, week)
	_refresh_opponent_preview(gs, state)
	_refresh_news(state)
	_refresh_standings(state)
	_refresh_squad(state)

	if phase == "offseason":
		_main_cta_btn.text = "비시즌 신인 드래프트 입장 (이적시장)"
	elif step >= 1 and step <= 3:
		_main_cta_btn.text = "경기 결과 정산 이어하기 ▶"
	elif step == 11:
		_main_cta_btn.text = "진행 중인 경기 이어하기 ▶"
	elif step < 8:
		_main_cta_btn.text = "전력 분석실 & 맞춤 훈련 입장 ▶"
	else:
		_main_cta_btn.text = "라커룸 입장 · 매치데이 출격 ▶"

	var trained: bool = bool(club.get("training_done_this_week", false))
	_dot_cta.visible = (phase == "offseason" or (step < 8 and not trained))
	_dot_market.visible = (phase == "offseason" or (int(club.get("funds", 0)) >= 900 and avail_cnt < 9))


func _check_weekly_newspaper() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	if str(meta.get("phase", "regular")) != "regular":
		return
	var issue_key: String = "s%d_w%d" % [int(meta.get("season", 1)), int(meta.get("week", 1))]
	var narr: Dictionary = state.get("narrative_and_analytics", {}) as Dictionary
	if str(narr.get("last_newspaper_key", "")) == issue_key:
		return
	var issue: Dictionary = NewsService.generate_weekly_issue(state)
	gs.call("save_current")
	if not _event_modal.visible:
		_newspaper_modal.open_issue(issue, state)


func _open_newspaper_manually() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var issue: Dictionary = NewsService.generate_weekly_issue(state)
	_newspaper_modal.open_issue(issue, state)


func _attach_dot_badge(btn: Button, dot: Panel) -> void:
	dot.custom_minimum_size = Vector2(7, 7)
	dot.size = Vector2(7, 7)
	var d_sb: StyleBoxFlat = StyleBoxFlat.new()
	d_sb.bg_color = Color("#FACC15")
	d_sb.border_color = Color("#0F1B30")
	d_sb.set_border_width_all(1)
	d_sb.set_corner_radius_all(4)
	dot.add_theme_stylebox_override("panel", d_sb)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dot.offset_left = -8.0
	dot.offset_top = 2.0
	dot.offset_right = -1.0
	dot.offset_bottom = 9.0
	dot.visible = false
	btn.add_child(dot)


func _refresh_calendar(state: Dictionary, cur_week: int) -> void:
	ThemePreset.clear_children(_calendar_row)

	var schedule: Array = (state.get("league_state", {}) as Dictionary).get("schedule", []) as Array
	var start_r: int = 8 if cur_week > 7 else 1
	var end_r: int = start_r + 7
	for r in range(start_r, end_r):
		var pill: PanelContainer = PanelContainer.new()
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var is_cur: bool = (r == cur_week and str((state.get("save_meta", {}) as Dictionary).get("phase", "regular")) == "regular")

		var score_txt: String = "예정"
		var is_done: bool = false
		var did_win: bool = false
		for m_var in schedule:
			var m: Dictionary = m_var as Dictionary
			if int(m.get("round", 0)) == r and (str(m.get("home_id", "")) == "home" or str(m.get("away_id", "")) == "home"):
				if bool(m.get("completed", false)):
					is_done = true
					score_txt = str(m.get("set_score", "완료"))
					did_win = (str(m.get("winner_id", "")) == "home")
				break

		var bg_col: Color = Color("#0284C7") if is_cur else (Color("#ECFDF5") if (is_done and did_win) else (Color("#FEF2F2") if is_done else Color("#F8FAFC")))
		var border_col: Color = Color("#38BDF8") if is_cur else (Color("#86EFAC") if (is_done and did_win) else (Color("#FECACA") if is_done else Color("#E2E8F0")))
		var pill_sb: StyleBoxFlat = ThemePreset.make_subcard_style(is_cur, bg_col, border_col)
		pill_sb.content_margin_left = 2.0
		pill_sb.content_margin_right = 2.0
		pill_sb.content_margin_top = 3.0
		pill_sb.content_margin_bottom = 3.0
		pill.add_theme_stylebox_override("panel", pill_sb)

		var lbl: Label = Label.new()
		lbl.text = "%dR\n%s" % [r, score_txt]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", ThemePreset.create_stat_font(true))
		lbl.add_theme_font_size_override("font_size", 7)
		var txt_col: Color = Color("#FFFFFF") if is_cur else (Color("#15803D") if (is_done and did_win) else (Color("#B91C1C") if is_done else Color("#475569")))
		lbl.add_theme_color_override("font_color", txt_col)
		pill.add_child(lbl)
		_calendar_row.add_child(pill)


func _refresh_opponent_preview(gs: Object, state: Dictionary) -> void:
	var phase: String = str((state.get("save_meta", {}) as Dictionary).get("phase", "regular"))
	_opp_home_emblem.configure_from_state(state, "home")
	if phase == "offseason":
		_opp_vs_lbl.visible = false
		_opp_away_emblem.visible = false
		_opp_preview_label.text = "[비시즌 기간] 정규리그 14라운드 종료\n신인 드래프트 · 이적시장에서 다음 시즌을 준비하세요!"
		return

	_opp_vs_lbl.visible = true
	_opp_away_emblem.visible = true
	var opp_id: String = str(gs.call("get_current_week_opponent_id"))
	var opp: Dictionary = gs.call("get_opponent_club_dict", opp_id) as Dictionary
	_opp_away_emblem.configure_from_state(state, opp_id, str(opp.get("name", "상대 구단")))
	var tier_map: Dictionary = {"strong": "우승후보", "mid": "중위권", "weak": "다크호스"}
	var buff_id: String = str((state.get("club_status", {}) as Dictionary).get("active_match_buff_id", ""))
	var buff_txt: String = "미적용 (훈련 권장)" if buff_id == "" else ("버프: %s" % buff_id.replace("buff_", ""))

	_opp_preview_label.text = "%s (%s · OVR %d)\n주간 훈련: %s" % [
		str(opp.get("name", "상대 구단")),
		str(tier_map.get(str(opp.get("ai_tier", "mid")), "중위권")),
		int(opp.get("base_ovr", 74)),
		buff_txt
	]


func _refresh_news(state: Dictionary) -> void:
	var feed: Array = (state.get("narrative_and_analytics", {}) as Dictionary).get("recent_news_feed", []) as Array
	var lines: Array[String] = []
	for i in range(mini(3, feed.size())):
		lines.append(str(feed[i]))
	_news_label.text = "\n".join(lines) if not lines.is_empty() else "새로운 구단 소식이 없습니다."


func _refresh_standings(state: Dictionary) -> void:
	ThemePreset.clear_children(_standings_vbox)

	var standings: Array = (state.get("league_state", {}) as Dictionary).get("standings", []) as Array
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var goal_d: Dictionary = club.get("season_goal", {}) as Dictionary
	var pre_season: bool = true
	for r_chk in standings:
		var rc: Dictionary = r_chk as Dictionary
		if int(rc.get("wins", 0)) > 0 or int(rc.get("losses", 0)) > 0:
			pre_season = false
			break

	# 테이블 컬럼 헤더 바
	var hdr_bar: PanelContainer = PanelContainer.new()
	var hdr_sb: StyleBoxFlat = StyleBoxFlat.new()
	hdr_sb.bg_color = Color("#F1F5F9")
	hdr_sb.border_color = Color("#CBD5E1")
	hdr_sb.border_width_bottom = 1
	hdr_sb.content_margin_left = 4.0
	hdr_sb.content_margin_right = 4.0
	hdr_sb.content_margin_top = 2.0
	hdr_sb.content_margin_bottom = 2.0
	hdr_bar.add_theme_stylebox_override("panel", hdr_sb)
	_standings_vbox.add_child(hdr_bar)

	var hdr_r: HBoxContainer = HBoxContainer.new()
	hdr_r.add_theme_constant_override("separation", 4)
	hdr_bar.add_child(hdr_r)
	for col_spec in [
		{"t": "순위", "w": 22.0, "a": HORIZONTAL_ALIGNMENT_CENTER, "exp": false},
		{"t": "구단", "w": 80.0, "a": HORIZONTAL_ALIGNMENT_LEFT, "exp": true},
		{"t": "승-패", "w": 38.0, "a": HORIZONTAL_ALIGNMENT_CENTER, "exp": false},
		{"t": "세트", "w": 30.0, "a": HORIZONTAL_ALIGNMENT_CENTER, "exp": false},
		{"t": "승점", "w": 28.0, "a": HORIZONTAL_ALIGNMENT_RIGHT, "exp": false}
	]:
		var hl: Label = Label.new()
		hl.text = str(col_spec["t"])
		if bool(col_spec["exp"]):
			hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			hl.custom_minimum_size = Vector2(float(col_spec["w"]), 0.0)
		hl.horizontal_alignment = int(col_spec["a"]) as HorizontalAlignment
		hl.add_theme_font_override("font", _font_bold)
		hl.add_theme_font_size_override("font_size", 7)
		hl.add_theme_color_override("font_color", Color("#64748B"))
		hdr_r.add_child(hl)

	for i in range(standings.size()):
		if i == 4:
			# PO 진출권 컷라인 구분 바
			var cut_r: HBoxContainer = HBoxContainer.new()
			cut_r.add_theme_constant_override("separation", 4)
			var l_bar: ColorRect = ColorRect.new()
			l_bar.color = Color("#0284C7")
			l_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l_bar.custom_minimum_size = Vector2(0.0, 1.5)
			l_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			cut_r.add_child(l_bar)
			var cut_l: Label = Label.new()
			cut_l.text = "▲ PO 진출권 (TOP 4)"
			cut_l.add_theme_font_override("font", _font_bold)
			cut_l.add_theme_font_size_override("font_size", 7)
			cut_l.add_theme_color_override("font_color", Color("#0284C7"))
			cut_r.add_child(cut_l)
			var r_bar: ColorRect = ColorRect.new()
			r_bar.color = Color("#0284C7")
			r_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r_bar.custom_minimum_size = Vector2(0.0, 1.5)
			r_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			cut_r.add_child(r_bar)
			_standings_vbox.add_child(cut_r)

		var row: Dictionary = standings[i] as Dictionary
		var cid: String = str(row.get("club_id", ""))
		var is_home: bool = (cid == "home")
		var rank_num: int = i + 1
		var row_panel: PanelContainer = PanelContainer.new()
		row_panel.custom_minimum_size = Vector2(0.0, 22.0)
		var bg_c: Color = Color("#EFF6FF") if is_home else (Color("#FFFBEB") if (not pre_season and rank_num == 1) else (Color("#FFFFFF") if (i % 2 == 0) else Color("#F8FAFC")))
		var bd_c: Color = Color("#2563EB") if is_home else Color("#E2E8F0")
		var row_sb: StyleBoxFlat = ThemePreset.make_subcard_style(is_home, bg_c, bd_c)
		row_sb.content_margin_left = 4.0
		row_sb.content_margin_right = 5.0
		row_sb.content_margin_top = 2.0
		row_sb.content_margin_bottom = 2.0
		row_panel.add_theme_stylebox_override("panel", row_sb)
		_standings_vbox.add_child(row_panel)

		var rh: HBoxContainer = HBoxContainer.new()
		rh.add_theme_constant_override("separation", 4)
		row_panel.add_child(rh)

		# 순위 배지
		var r_badge: PanelContainer = PanelContainer.new()
		r_badge.custom_minimum_size = Vector2(20.0, 16.0)
		r_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var rb_sb: StyleBoxFlat = StyleBoxFlat.new()
		rb_sb.set_corner_radius_all(2)
		rb_sb.content_margin_left = 2.0
		rb_sb.content_margin_right = 2.0
		var r_txt_col: Color = Color("#FFFFFF")
		if pre_season:
			rb_sb.bg_color = Color("#E2E8F0")
			r_txt_col = Color("#475569")
		elif rank_num == 1:
			rb_sb.bg_color = Color("#F59E0B")
		elif rank_num == 2:
			rb_sb.bg_color = Color("#64748B")
		elif rank_num == 3:
			rb_sb.bg_color = Color("#B45309")
		elif rank_num == 4:
			rb_sb.bg_color = Color("#0284C7")
		else:
			rb_sb.bg_color = Color("#E2E8F0")
			r_txt_col = Color("#475569")
		r_badge.add_theme_stylebox_override("panel", rb_sb)
		rh.add_child(r_badge)

		var rl: Label = Label.new()
		rl.text = "-" if pre_season else str(rank_num)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rl.add_theme_font_override("font", ThemePreset.create_stat_font(true))
		rl.add_theme_font_size_override("font_size", 8)
		rl.add_theme_color_override("font_color", r_txt_col)
		r_badge.add_child(rl)

		# 구단 로고 엠블럼
		var logo: ClubEmblem = ClubEmblem.new(16.0)
		logo.configure_from_state(state, cid, str(row.get("name", "")))
		rh.add_child(logo)

		# 구단명
		var name_l: Label = Label.new()
		name_l.text = str(row.get("name", ""))
		name_l.clip_text = true
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_l.add_theme_font_override("font", _font_bold if (is_home or rank_num <= 4) else _font_reg)
		name_l.add_theme_font_size_override("font_size", 8)
		name_l.add_theme_color_override("font_color", Color("#0369A1") if is_home else Color("#0F172A"))
		rh.add_child(name_l)

		var stat_f: Font = ThemePreset.create_stat_font(is_home)
		# 승-패
		var wl_l: Label = Label.new()
		wl_l.text = "%d-%d" % [int(row.get("wins", 0)), int(row.get("losses", 0))]
		wl_l.custom_minimum_size = Vector2(38.0, 0.0)
		wl_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		wl_l.add_theme_font_override("font", stat_f)
		wl_l.add_theme_font_size_override("font_size", 8)
		wl_l.add_theme_color_override("font_color", Color("#1E293B"))
		rh.add_child(wl_l)

		# 세트 득실
		var set_l: Label = Label.new()
		set_l.text = "%d:%d" % [int(row.get("sets_won", 0)), int(row.get("sets_lost", 0))]
		set_l.custom_minimum_size = Vector2(30.0, 0.0)
		set_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		set_l.add_theme_font_override("font", stat_f)
		set_l.add_theme_font_size_override("font_size", 8)
		set_l.add_theme_color_override("font_color", Color("#475569"))
		rh.add_child(set_l)

		# 승점
		var pts_l: Label = Label.new()
		pts_l.text = "%d점" % int(row.get("points", 0))
		pts_l.custom_minimum_size = Vector2(28.0, 0.0)
		pts_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pts_l.add_theme_font_override("font", ThemePreset.create_stat_font(true))
		pts_l.add_theme_font_size_override("font_size", 8)
		pts_l.add_theme_color_override("font_color", Color("#0284C7") if (rank_num <= 4 or is_home) else Color("#334155"))
		rh.add_child(pts_l)

	var done_r: int = clampi(int(meta.get("week", 1)) - 1, 0, 14)
	if str(meta.get("phase", "regular")) != "regular":
		done_r = 14
	var g_txt: String = str(goal_d.get("label", goal_d.get("description", "플레이오프 진출")))
	_standings_goal_lbl.text = "정규리그 %d / 14R  ·  목표: %s" % [done_r, g_txt]
	_standings_prog.value = float(done_r)


func _check_weekly_event_trigger() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	if str(meta.get("phase", "regular")) == "offseason":
		return
	if int(meta.get("week", 1)) < 2:
		return
	if int(meta.get("ux_step", 4)) == 4 and int(meta.get("events_triggered_this_week", 0)) == 0:
		var evt: Dictionary = sim.roll_season_event(state, 4, false, false)
		if not evt.is_empty():
			_show_event_modal(evt)


func _show_event_modal(evt: Dictionary) -> void:
	_event_title_lbl.text = "[주간 팀 이벤트] %s" % str(evt.get("title", "팀 소식"))
	_event_desc_lbl.text = str(evt.get("description", ""))
	ThemePreset.clear_children(_event_choices_vbox)

	var choices: Array = evt.get("choices", []) as Array
	var gs: Object = get_node_or_null("/root/GameState")
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	var state: Dictionary = gs.get("current_state") as Dictionary
	_event_diorama.configure(evt, state)

	for i in range(choices.size()):
		var ch: Dictionary = choices[i] as Dictionary
		var btn: Button = Button.new()
		btn.text = str(ch.get("label", "확인"))
		InputHandler.ensure_touch_target(btn, 312.0, 28.0)
		btn.add_theme_font_override("font", _font_bold)
		btn.add_theme_font_size_override("font_size", 9)
		_style_button(btn, i == 0)
		var c_idx: int = i
		btn.pressed.connect(func() -> void:
			sim.apply_event_choice(state, evt, c_idx)
			gs.call("save_current")
			_event_modal.visible = false
			_refresh_view()
		)
		_event_choices_vbox.add_child(btn)

	_event_modal.visible = true


func _on_main_cta_pressed() -> void:
	var sm: Object = get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.call("play_click")
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var cur_step: int = int(meta.get("ux_step", 4))
	var next_scene: String = "res://ui/Views/LockerRoomView.tscn"
	if str(meta.get("phase", "regular")) == "offseason":
		gs.set("market_initial_tab", "draft")
		next_scene = "res://ui/Views/MarketView.tscn"
	elif cur_step >= 1 and cur_step <= 3:
		next_scene = "res://ui/Views/PostMatchView.tscn"
	elif cur_step == 11:
		next_scene = "res://ui/Views/MatchView.tscn"
	elif cur_step < 8:
		gs.call("advance_ux_step", 5)
		next_scene = "res://ui/Views/ScoutingView.tscn"
	else:
		gs.call("advance_ux_step", 9)
	if gs.has_method("change_scene_smooth"):
		gs.call("change_scene_smooth", next_scene)
	else:
		get_tree().change_scene_to_file(next_scene)


func _style_button(btn: Button, is_active: bool) -> void:
	ThemePreset.apply_button_theme(btn, preset, is_active)


class _HubGymDiorama extends Control:
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		# 체육관 상단 벽면 + 창문 + 하단 마루 코트 바닥
		draw_rect(Rect2(0, 0, w, h * 0.44), Color("#DBEAFE"))
		for wx in range(12, int(w) - 16, 48):
			draw_rect(Rect2(wx, 4, 24, 14), Color("#F0F9FF"))
			draw_rect(Rect2(wx, 4, 24, 14), Color("#93C5FD"), false, 1.0)
		draw_rect(Rect2(0, h * 0.44, w, h * 0.56), Color("#E2A45E"))
		draw_rect(Rect2(0, h * 0.62, w, h * 0.18), Color("#DA9952"))
		draw_line(Vector2(0, h * 0.44), Vector2(w, h * 0.44), Color("#245C8F"), 3.0)
		draw_line(Vector2(0, h * 0.88), Vector2(w, h * 0.88), Color("#FFFDF7"), 1.5)
		draw_rect(Rect2(0, 0, w, h), Color("#CBD5E1"), false, 1.0)
		# 공중을 통통 튀는 미니 연습 배구공
		var bx: float = fmod(_t * 42.0, maxf(40.0, w - 24.0)) + 12.0
		var by: float = 10.0 + absf(sin(_t * 3.4)) * 12.0
		draw_circle(Vector2(bx, by), 4.0, Color("#1E1624"))
		draw_circle(Vector2(bx, by), 3.0, Color("#FACC15"))


func _refresh_account_button() -> void:
	if not AuthManager.is_logged_in():
		_btn_account.text = "로그인"
	elif AuthManager.provider() == AuthManager.PROVIDER_GOOGLE:
		_btn_account.text = "Google"
	else:
		_btn_account.text = "게스트"
	_btn_account.tooltip_text = AuthManager.account_summary()
	_account_menu.set_item_disabled(0, AuthManager.provider() == AuthManager.PROVIDER_GOOGLE)
	_account_menu.set_item_disabled(1, AuthManager.provider() == AuthManager.PROVIDER_GUEST)
	_account_menu.set_item_disabled(2, not AuthManager.is_logged_in())


func _on_account_menu_id(id: int) -> void:
	match id:
		0:
			var res: Dictionary = AuthManager.login_google(func(ok: bool, _pid: String) -> void:
				if not is_inside_tree():
					return
				_toast_label.text = ("Google 로그인 완료 · %s" % AuthManager.display_name()) if ok else ("Google 로그인 실패 (%s)" % AuthManager.last_debug_info())
				_toast_label.visible = true
				_refresh_account_button()
			)
			if not bool(res.get("ok", false)):
				_toast_label.text = "Play Games 미연결 (%s)" % str(res.get("debug", AuthManager.last_debug_info()))
				_toast_label.visible = true
		1:
			AuthManager.login_guest()
			_toast_label.text = "게스트 계정으로 전환했습니다"
			_toast_label.visible = true
		2:
			AuthManager.logout()
			_toast_label.text = "로그아웃했습니다"
			_toast_label.visible = true
	_refresh_account_button()
