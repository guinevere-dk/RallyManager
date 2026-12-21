extends Control

## ux_step 4 (메인 홈 Phase A: 주간 준비) & ux_step 8 (메인 홈 Phase B: 출전 대기)
## 2단계 라커룸 중심 허브 (LockerHub 4분할 구조: TopBar / MainSplit 62:38 / BenchPanel / BottomTicker)
## .agents/rules/ui-ux-pixel-standards.md & res://ui/theme/rally_pixel_theme.tres 준수

const LOCKER_BG_PATH: String = "res://assets/ui/locker_bg.png"
const ICON_GOLD_PATH: String = "res://assets/ui/icon_gold.png"
const ICON_TRUST_PATH: String = "res://assets/ui/icon_trust.png"
const ICON_ROSTER_PATH: String = "res://assets/ui/icon_roster.png"
const ICON_OVR_PATH: String = "res://assets/ui/icon_ovr.png"
const RALLY_THEME_PATH: String = "res://ui/theme/rally_pixel_theme.tres"

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)
var _font_px: Font = ThemePreset.create_pixel_font(true)

# TopBar
var _home_header_emblem: ClubEmblem = ClubEmblem.new(22.0)
var _season_lbl: Label = Label.new()
var _gold_val_lbl: Label = Label.new()
var _trust_val_lbl: Label = Label.new()
var _roster_val_lbl: Label = Label.new()
var _ovr_val_lbl: Label = Label.new()
var _btn_news: Button = Button.new()
var _btn_locker_tab: Button = Button.new()
var _btn_market: Button = Button.new()
var _btn_settings: Button = Button.new()
var _dot_market: Panel = Panel.new()

# LeftColumn - LockerStage
var _locker_bg: TextureRect = TextureRect.new()
var _neon_lbl: Label = Label.new()
var _coach_portrait: SdPortrait = SdPortrait.new(34.0)
var _starter_slots_row: HBoxContainer = HBoxContainer.new()
var _starter_slots: Array[LockerStarterSlot] = []

# LeftColumn - BenchPanel ([벤치 | 2군] 토글 통합)
var _bench_hbox: HBoxContainer = HBoxContainer.new()
var _bench_tab_mode: String = "bench"
var _btn_bench_tab: Button = Button.new()
var _btn_reserve_tab: Button = Button.new()

# RightColumn - NextMatchBoard
var _next_title_lbl: Label = Label.new()
var _btn_schedule: Button = Button.new()
var _opp_away_emblem: ClubEmblem = ClubEmblem.new(18.0)
var _opp_name_lbl: Label = Label.new()
var _opp_ovr_lbl: Label = Label.new()
var _training_buff_lbl: Label = Label.new()
var _tactic_summary_lbl: Label = Label.new()
var _mini_court: _MiniCourtPreview = _MiniCourtPreview.new()
var _round_strip: HBoxContainer = HBoxContainer.new()

# RightColumn - StandingsPanel
var _standings_rows: VBoxContainer = VBoxContainer.new()

# RightColumn - PlayMatchBtn (화면 내 유일한 오렌지 PrimaryCTA)
var _play_match_btn: Button = Button.new()
var _cta_main_lbl: Label = Label.new()
var _cta_goal_lbl: Label = Label.new()
var _dot_cta: Panel = Panel.new()

# BottomTicker
var _ticker_btn: Button = Button.new()

# Toast Overlay
var _toast_panel: PanelContainer = PanelContainer.new()
var _toast_label: Label = Label.new()
var _toast_timer: float = 0.0

# Modals
var _event_modal: PanelContainer = PanelContainer.new()
var _event_title_lbl: Label = Label.new()
var _event_diorama: EventDioramaCanvas = EventDioramaCanvas.new(74.0)
var _event_desc_lbl: Label = Label.new()
var _event_choices_vbox: VBoxContainer = VBoxContainer.new()

var _schedule_modal: PanelContainer = PanelContainer.new()
var _schedule_list_vbox: VBoxContainer = VBoxContainer.new()

var _newspaper_modal: NewspaperModal = NewspaperModal.new()
var _detail_modal: PlayerDetailModal = PlayerDetailModal.new()
var _settings_modal: SettingsModal = SettingsModal.new()
var _guide_modal: GuideModal = GuideModal.new()
var _hof_modal: HallOfFameModal = HallOfFameModal.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(RALLY_THEME_PATH):
		var loaded_theme: Resource = ResourceLoader.load(RALLY_THEME_PATH)
		if loaded_theme is Theme:
			theme = loaded_theme as Theme
	_ensure_active_career()
	_build_ui()
	_refresh_locale_texts()
	_refresh_view()
	_check_weekly_event_trigger()
	_check_weekly_newspaper()
	var snd: Object = get_node_or_null("/root/SoundManager")
	if snd != null and snd.has_method("play_bgm"):
		snd.call("play_bgm", "menu")
	var lm: Object = get_node_or_null("/root/LocaleManager")
	if lm != null:
		lm.connect("locale_changed", func(_nl: String) -> void: _refresh_locale_texts())


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false


func _ensure_active_career() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null and (gs.get("current_state") as Dictionary).is_empty():
		gs.call("new_career", "rebuild_dynasty", 1, "와일드카드 VC")


func _refresh_locale_texts() -> void:
	var lm: Object = get_node_or_null("/root/LocaleManager")
	if lm == null:
		return
	_btn_locker_tab.text = "라커룸"
	_btn_market.text = str(lm.call("tr_key", "nav_market", "이적시장"))
	_btn_news.text = str(lm.call("tr_key", "nav_news", "신문"))
	_btn_settings.text = str(lm.call("tr_key", "settings", "설정"))


func _build_ui() -> void:
	# 0. 최하단 딥 네이비 배경 (16:9 ~ 22:9 와이드 풀 렉트)
	var bg_fill: ColorRect = ColorRect.new()
	bg_fill.name = "BackgroundFill"
	bg_fill.color = LockerHubFormatter.COL_BG_DEEP
	bg_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_fill)

	# 1. SafeAreaMargin (640x360 기준 L:6, R:12, T:4, B:4 = 1280x720 기준 L:12, R:24, T:8, B:8)
	var safe_margin: MarginContainer = MarginContainer.new()
	safe_margin.name = "SafeAreaMargin"
	safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe_margin.add_theme_constant_override("margin_left", 6)
	safe_margin.add_theme_constant_override("margin_right", 12)
	safe_margin.add_theme_constant_override("margin_top", 4)
	safe_margin.add_theme_constant_override("margin_bottom", 4)
	add_child(safe_margin)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.name = "RootVBox"
	root_vbox.add_theme_constant_override("separation", 4)
	safe_margin.add_child(root_vbox)

	# 2. 상단 글로벌 바 (TopBar)
	_build_top_bar(root_vbox)

	# 3. 중앙 메인 영역 (MainSplit: 좌 1.65 : 우 1.0)
	var main_split: HBoxContainer = HBoxContainer.new()
	main_split.name = "MainSplit"
	main_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_split.add_theme_constant_override("separation", 6)
	root_vbox.add_child(main_split)

	_build_left_column(main_split)
	_build_right_column(main_split)

	# 4. 최하단 1줄 뉴스 전광판 티커 (BottomTicker)
	_build_bottom_ticker(root_vbox)

	# 5. 토스트 알림 (레이아웃 비간섭 플로팅 오버레이)
	_toast_panel.name = "ToastOverlay"
	_toast_panel.theme_type_variation = &"HudPanel"
	_toast_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_toast_panel.offset_left = 10.0
	_toast_panel.offset_right = 290.0
	_toast_panel.offset_top = -52.0
	_toast_panel.offset_bottom = -28.0
	_toast_panel.z_index = 55
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.visible = false
	add_child(_toast_panel)

	_toast_label.add_theme_font_override("font", _font_bold)
	_toast_label.add_theme_font_size_override("font_size", 8)
	_toast_label.add_theme_color_override("font_color", LockerHubFormatter.COL_GREEN)
	_toast_label.clip_text = true
	_toast_panel.add_child(_toast_label)

	# 6. 모달 연결 (이벤트 / 14R 일정 / 신문 / 선수 상세 / 설정 / 가이드 / 명예의 전당)
	_build_event_modal()
	_build_schedule_modal()

	_newspaper_modal.choice_applied.connect(func(msg: String) -> void:
		_show_toast(msg, LockerHubFormatter.COL_GREEN)
		_refresh_view()
	)
	_settings_modal.guide_requested.connect(func() -> void:
		_mark_guide_seen()
		_guide_modal.open(0)
	)
	_settings_modal.hall_of_fame_requested.connect(func() -> void:
		var gs_h: Object = get_node_or_null("/root/GameState")
		if gs_h != null:
			_hof_modal.open(gs_h.get("current_state") as Dictionary)
	)

	add_child(_newspaper_modal)
	add_child(_detail_modal)
	add_child(_settings_modal)
	add_child(_guide_modal)
	add_child(_hof_modal)


func _build_top_bar(parent_vbox: VBoxContainer) -> void:
	var top_bar: PanelContainer = PanelContainer.new()
	top_bar.name = "TopBar"
	top_bar.custom_minimum_size = Vector2(0.0, 38.0)
	# 기본 9-slice 텍스처를 유지하되 상하 여백만 컴팩트하게 조정
	var tb_sb: StyleBox = _clone_theme_panel_margin("PanelContainer", 6.0, 3.0)
	if tb_sb != null:
		top_bar.add_theme_stylebox_override("panel", tb_sb)
	parent_vbox.add_child(top_bar)

	var top_hbox: HBoxContainer = HBoxContainer.new()
	top_hbox.name = "TopHBox"
	top_hbox.add_theme_constant_override("separation", 6)
	top_bar.add_child(top_hbox)

	_home_header_emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_hbox.add_child(_home_header_emblem)

	var club_info_v: VBoxContainer = VBoxContainer.new()
	club_info_v.name = "ClubInfoVBox"
	club_info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	club_info_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	club_info_v.add_theme_constant_override("separation", 1)
	top_hbox.add_child(club_info_v)

	_season_lbl.name = "SeasonLabel"
	_season_lbl.theme_type_variation = &"MutedLabel"
	_season_lbl.add_theme_font_size_override("font_size", 7)
	_season_lbl.clip_text = true
	club_info_v.add_child(_season_lbl)

	# 4개 아이콘 리소스 슬롯 (파이프 '|' 구분자 완전 제거)
	var res_hbox: HBoxContainer = HBoxContainer.new()
	res_hbox.name = "ResourceHBox"
	res_hbox.add_theme_constant_override("separation", 9)
	club_info_v.add_child(res_hbox)

	_add_resource_slot(res_hbox, "GoldSlot", ICON_GOLD_PATH, _gold_val_lbl, LockerHubFormatter.COL_GOLD)
	_add_resource_slot(res_hbox, "TrustSlot", ICON_TRUST_PATH, _trust_val_lbl, LockerHubFormatter.COL_TEXT)
	_add_resource_slot(res_hbox, "RosterSlot", ICON_ROSTER_PATH, _roster_val_lbl, LockerHubFormatter.COL_TEXT)
	_add_resource_slot(res_hbox, "OvrSlot", ICON_OVR_PATH, _ovr_val_lbl, LockerHubFormatter.COL_GOLD)

	# 우측 글로벌 3탭 ([라커룸] [이적시장] [신문]) + [설정] (Google 계정은 SettingsModal 내부로 격리)
	var nav_hbox: HBoxContainer = HBoxContainer.new()
	nav_hbox.name = "NavHBox"
	nav_hbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nav_hbox.add_theme_constant_override("separation", 4)
	top_hbox.add_child(nav_hbox)

	_btn_locker_tab.text = "라커룸"
	_btn_locker_tab.theme_type_variation = &"TabActive"
	_btn_market.text = "이적시장"
	_btn_news.text = "신문"
	_btn_settings.text = "설정"
	_btn_settings.theme_type_variation = &"SubtleButton"

	for spec in [
		{"b": _btn_locker_tab, "w": 46.0},
		{"b": _btn_market, "w": 52.0},
		{"b": _btn_news, "w": 36.0},
		{"b": _btn_settings, "w": 36.0}
	]:
		var btn: Button = spec["b"] as Button
		InputHandler.ensure_touch_target(btn, float(spec["w"]), 22.0)
		btn.add_theme_font_size_override("font_size", 8)
		btn.add_theme_constant_override("outline_size", 1)
		nav_hbox.add_child(btn)

	_btn_locker_tab.pressed.connect(func() -> void:
		var snd: Object = get_node_or_null("/root/SoundManager")
		if snd != null:
			snd.call("play_click")
	)
	_btn_market.pressed.connect(func() -> void:
		var gs_m: Object = get_node_or_null("/root/GameState")
		if gs_m != null:
			gs_m.set("market_initial_tab", "fa")
		_goto_scene("res://ui/Views/MarketView.tscn")
	)
	_btn_news.pressed.connect(_open_newspaper_manually)
	_btn_settings.pressed.connect(func() -> void:
		_settings_modal.open(true)
	)
	_attach_dot_badge(_btn_market, _dot_market)


func _add_resource_slot(parent: HBoxContainer, slot_name: String, icon_path: String, val_lbl: Label, txt_col: Color) -> void:
	var slot: HBoxContainer = HBoxContainer.new()
	slot.name = slot_name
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
	val_lbl.add_theme_color_override("font_outline_color", LockerHubFormatter.COL_OUTLINE)
	val_lbl.add_theme_constant_override("outline_size", 1)
	slot.add_child(val_lbl)


func _build_left_column(main_split: HBoxContainer) -> void:
	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.name = "LeftColumn"
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.65
	left_col.add_theme_constant_override("separation", 4)
	main_split.add_child(left_col)

	# 1. LockerStage (배경 꽉 채움 + 픽셀 외곽선 프레임)
	var stage_frame: PanelContainer = PanelContainer.new()
	stage_frame.name = "LockerStage"
	stage_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_frame.clip_contents = true
	var frame_sb: StyleBoxFlat = StyleBoxFlat.new()
	frame_sb.bg_color = Color("#172031")
	frame_sb.border_color = LockerHubFormatter.COL_OUTLINE
	frame_sb.set_border_width_all(2)
	frame_sb.set_corner_radius_all(1)
	frame_sb.content_margin_left = 0.0
	frame_sb.content_margin_right = 0.0
	frame_sb.content_margin_top = 0.0
	frame_sb.content_margin_bottom = 0.0
	stage_frame.add_theme_stylebox_override("panel", frame_sb)
	left_col.add_child(stage_frame)

	var stage_inner: Control = Control.new()
	stage_inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_inner.clip_contents = true
	stage_frame.add_child(stage_inner)

	# 라커룸 픽셀 배경 (Keep Aspect Covered, Nearest — 20:9 와이드 대응)
	_locker_bg.name = "LockerBg"
	_locker_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_locker_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_locker_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_locker_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_locker_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_tex: Texture2D = LockerHubFormatter.load_ui_texture(LOCKER_BG_PATH)
	if bg_tex != null:
		_locker_bg.texture = bg_tex
	stage_inner.add_child(_locker_bg)

	# 상단 좌측 네온 배너
	var neon_banner: PanelContainer = PanelContainer.new()
	neon_banner.name = "NeonSignBanner"
	neon_banner.theme_type_variation = &"HudPanel"
	neon_banner.position = Vector2(6.0, 5.0)
	neon_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nb_sb: StyleBox = _clone_theme_panel_margin("HudPanel", 6.0, 2.0)
	if nb_sb != null:
		neon_banner.add_theme_stylebox_override("panel", nb_sb)
	stage_inner.add_child(neon_banner)

	_neon_lbl.text = "와일드카드 VC · LOCKER ROOM"
	_neon_lbl.theme_type_variation = &"SectionHeader"
	_neon_lbl.add_theme_font_size_override("font_size", 8)
	neon_banner.add_child(_neon_lbl)

	# 우측 화이트보드 클릭 영역 → 경기 직전 라인업 브리핑(구 전술실) 열기
	var wb_hotspot: Button = Button.new()
	wb_hotspot.name = "WhiteboardHotspot"
	wb_hotspot.flat = true
	wb_hotspot.anchor_left = 0.76
	wb_hotspot.anchor_right = 0.90
	wb_hotspot.anchor_top = 0.18
	wb_hotspot.anchor_bottom = 0.42
	wb_hotspot.tooltip_text = "경기 직전 라인업 & 상대 약점 브리핑"
	var wb_empty: StyleBoxEmpty = StyleBoxEmpty.new()
	wb_hotspot.add_theme_stylebox_override("normal", wb_empty)
	wb_hotspot.add_theme_stylebox_override("hover", wb_empty)
	wb_hotspot.add_theme_stylebox_override("pressed", wb_empty)
	wb_hotspot.add_theme_stylebox_override("focus", wb_empty)
	wb_hotspot.pressed.connect(func() -> void:
		var snd_w: Object = get_node_or_null("/root/SoundManager")
		if snd_w != null:
			snd_w.call("play_click")
		_goto_scene("res://ui/Views/LockerRoomView.tscn")
	)
	stage_inner.add_child(wb_hotspot)

	# 우측 화이트보드 앞 감독 NPC (클릭 시 한 줄 코치 조언 — 주전 6인과 겹치지 않도록 우측 화이트보드 하단 정렬)
	_coach_portrait.name = "CoachNpcSprite"
	_coach_portrait.show_bg = false
	_coach_portrait.animate = true
	_coach_portrait.anchor_left = 0.91
	_coach_portrait.anchor_right = 0.91
	_coach_portrait.anchor_top = 0.56
	_coach_portrait.anchor_bottom = 0.56
	_coach_portrait.offset_left = -17.0
	_coach_portrait.offset_right = 17.0
	_coach_portrait.offset_top = -17.0
	_coach_portrait.offset_bottom = 17.0
	_coach_portrait.tooltip_text = "감독 브리핑 (클릭 시 조언)"
	_coach_portrait.portrait_clicked.connect(func(_d: Dictionary) -> void:
		_show_coach_tip()
	)
	stage_inner.add_child(_coach_portrait)

	# 주전 6인 인터랙티브 슬롯 (사물함 6칸 바로 앞 바닥 Y 52~68% 구간 1:1 정렬, 우측 잘림·감독 겹침 없음)
	_starter_slots_row.name = "StarterSlotsRow"
	_starter_slots_row.anchor_left = 0.02
	_starter_slots_row.anchor_right = 0.84
	_starter_slots_row.anchor_top = 0.58
	_starter_slots_row.anchor_bottom = 0.58
	_starter_slots_row.offset_left = 0.0
	_starter_slots_row.offset_right = 0.0
	_starter_slots_row.offset_top = -34.0
	_starter_slots_row.offset_bottom = 36.0
	_starter_slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_starter_slots_row.add_theme_constant_override("separation", 2)
	stage_inner.add_child(_starter_slots_row)

	for i in range(6):
		var slot: LockerStarterSlot = LockerStarterSlot.new()
		slot.name = "StarterSlot_%d" % (i + 1)
		slot.custom_minimum_size = Vector2(50.0, 68.0)
		slot.player_clicked.connect(func(d: Dictionary) -> void:
			_detail_modal.open_player(d, false)
		)
		_starter_slots_row.add_child(slot)
		_starter_slots.append(slot)

	# 2. BenchPanel (하단 [벤치 | 2군] 토글 통합 가로 스크롤)
	var bench_panel: PanelContainer = PanelContainer.new()
	bench_panel.name = "BenchPanel"
	bench_panel.theme_type_variation = &"CardPanel"
	bench_panel.custom_minimum_size = Vector2(0.0, 68.0)
	var bp_sb: StyleBox = _clone_theme_panel_margin("CardPanel", 6.0, 3.0)
	if bp_sb != null:
		bench_panel.add_theme_stylebox_override("panel", bp_sb)
	left_col.add_child(bench_panel)

	var bench_v: VBoxContainer = VBoxContainer.new()
	bench_v.add_theme_constant_override("separation", 2)
	bench_panel.add_child(bench_v)

	var bench_hdr_row: HBoxContainer = HBoxContainer.new()
	bench_hdr_row.add_theme_constant_override("separation", 4)
	bench_v.add_child(bench_hdr_row)

	_btn_bench_tab.text = "벤치 (0)"
	_btn_bench_tab.theme_type_variation = &"TabActive"
	InputHandler.ensure_touch_target(_btn_bench_tab, 52.0, 20.0)
	_btn_bench_tab.add_theme_font_size_override("font_size", 7)
	_apply_compact_button_margins(_btn_bench_tab, "TabActive", 4.0, 1.0)
	_btn_bench_tab.pressed.connect(func() -> void:
		var snd_bt: Object = get_node_or_null("/root/SoundManager")
		if snd_bt != null:
			snd_bt.call("play_click")
		_bench_tab_mode = "bench"
		_refresh_view()
	)
	bench_hdr_row.add_child(_btn_bench_tab)

	_btn_reserve_tab.text = "2군 (0)"
	_btn_reserve_tab.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(_btn_reserve_tab, 46.0, 20.0)
	_btn_reserve_tab.add_theme_font_size_override("font_size", 7)
	_apply_compact_button_margins(_btn_reserve_tab, "SubtleButton", 4.0, 1.0)
	_btn_reserve_tab.pressed.connect(func() -> void:
		var snd_rt: Object = get_node_or_null("/root/SoundManager")
		if snd_rt != null:
			snd_rt.call("play_click")
		_bench_tab_mode = "reserve"
		_refresh_view()
	)
	bench_hdr_row.add_child(_btn_reserve_tab)

	var bench_tip_lbl: Label = Label.new()
	bench_tip_lbl.text = "터치 시 상세 · 콜업 / 강등"
	bench_tip_lbl.theme_type_variation = &"MutedLabel"
	bench_tip_lbl.add_theme_font_size_override("font_size", 7)
	bench_tip_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bench_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bench_hdr_row.add_child(bench_tip_lbl)

	var bench_scroll: ScrollContainer = ScrollContainer.new()
	bench_scroll.name = "BenchScroll"
	bench_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bench_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bench_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var hsb: HScrollBar = bench_scroll.get_h_scroll_bar()
	if hsb != null:
		hsb.custom_minimum_size = Vector2(0.0, 4.0)
		var h_track: StyleBoxFlat = StyleBoxFlat.new()
		h_track.bg_color = LockerHubFormatter.COL_BG_DEEP
		h_track.border_color = LockerHubFormatter.COL_OUTLINE
		h_track.set_border_width_all(1)
		h_track.content_margin_top = 1.0
		h_track.content_margin_bottom = 1.0
		var h_grab: StyleBoxFlat = StyleBoxFlat.new()
		h_grab.bg_color = Color("#354C70")
		h_grab.border_color = LockerHubFormatter.COL_CYAN
		h_grab.set_border_width_all(1)
		hsb.add_theme_stylebox_override("scroll", h_track)
		hsb.add_theme_stylebox_override("grabber", h_grab)
		hsb.add_theme_stylebox_override("grabber_highlight", h_grab)
		hsb.add_theme_stylebox_override("grabber_pressed", h_grab)
	bench_v.add_child(bench_scroll)

	var bench_pad: MarginContainer = MarginContainer.new()
	bench_pad.add_theme_constant_override("margin_right", 12)
	bench_scroll.add_child(bench_pad)

	_bench_hbox.name = "BenchHBox"
	_bench_hbox.add_theme_constant_override("separation", 4)
	bench_pad.add_child(_bench_hbox)


func _build_right_column(main_split: HBoxContainer) -> void:
	var right_col: VBoxContainer = VBoxContainer.new()
	right_col.name = "RightColumn"
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 1.0
	right_col.custom_minimum_size = Vector2(232.0, 0.0)
	right_col.add_theme_constant_override("separation", 4)
	main_split.add_child(right_col)

	# 1. NextMatchBoard (다크 그린 전술 칠판 — 클릭 시 경기 직전 라인업 브리핑 열기)
	var next_board: PanelContainer = PanelContainer.new()
	next_board.name = "NextMatchBoard"
	next_board.theme_type_variation = &"BoardPanel"
	next_board.custom_minimum_size = Vector2(0.0, 86.0)
	next_board.tooltip_text = "터치 시 경기 직전 라인업 & 상대 약점 브리핑"
	var nb_sb: StyleBox = _clone_theme_panel_margin("BoardPanel", 6.0, 4.0)
	if nb_sb != null:
		next_board.add_theme_stylebox_override("panel", nb_sb)
	next_board.gui_input.connect(func(ev: InputEvent) -> void:
		var tapped: bool = false
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			tapped = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
		elif ev is InputEventScreenTouch:
			tapped = (ev as InputEventScreenTouch).pressed
		if tapped:
			var snd_nb: Object = get_node_or_null("/root/SoundManager")
			if snd_nb != null:
				snd_nb.call("play_click")
			_goto_scene("res://ui/Views/LockerRoomView.tscn")
	)
	right_col.add_child(next_board)

	var board_v: VBoxContainer = VBoxContainer.new()
	board_v.add_theme_constant_override("separation", 3)
	next_board.add_child(board_v)

	var board_top: HBoxContainer = HBoxContainer.new()
	board_top.add_theme_constant_override("separation", 4)
	board_v.add_child(board_top)

	_next_title_lbl.text = "다음 경기 · 1R"
	_next_title_lbl.theme_type_variation = &"SectionHeader"
	_next_title_lbl.add_theme_font_size_override("font_size", 8)
	_next_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_top.add_child(_next_title_lbl)

	_btn_schedule.text = "14R 일정 >"
	_btn_schedule.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(_btn_schedule, 58.0, 22.0)
	_btn_schedule.add_theme_font_size_override("font_size", 7)
	_apply_compact_button_margins(_btn_schedule, "SubtleButton", 5.0, 2.0)
	_btn_schedule.pressed.connect(_open_schedule_modal)
	board_top.add_child(_btn_schedule)

	var matchup_h: HBoxContainer = HBoxContainer.new()
	matchup_h.add_theme_constant_override("separation", 6)
	board_v.add_child(matchup_h)

	var opp_info_v: VBoxContainer = VBoxContainer.new()
	opp_info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opp_info_v.add_theme_constant_override("separation", 1)
	matchup_h.add_child(opp_info_v)

	var opp_row: HBoxContainer = HBoxContainer.new()
	opp_row.add_theme_constant_override("separation", 4)
	opp_info_v.add_child(opp_row)

	_opp_away_emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	opp_row.add_child(_opp_away_emblem)

	_opp_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_opp_name_lbl.clip_text = true
	_opp_name_lbl.add_theme_font_override("font", _font_bold)
	_opp_name_lbl.add_theme_font_size_override("font_size", 8)
	_opp_name_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
	opp_row.add_child(_opp_name_lbl)

	var ovr_badge: PanelContainer = PanelContainer.new()
	ovr_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ovr_badge.add_theme_stylebox_override("panel", LockerHubFormatter.make_chip_style(LockerHubFormatter.COL_BG_DEEP, LockerHubFormatter.COL_GOLD, 4.0, 1.5))
	opp_row.add_child(ovr_badge)

	_opp_ovr_lbl.add_theme_font_override("font", _font_px)
	_opp_ovr_lbl.add_theme_font_size_override("font_size", 7)
	_opp_ovr_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_GOLD)
	ovr_badge.add_child(_opp_ovr_lbl)

	_training_buff_lbl.add_theme_font_override("font", _font_bold)
	_training_buff_lbl.add_theme_font_size_override("font_size", 7)
	_training_buff_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_GREEN)
	_training_buff_lbl.clip_text = true
	opp_info_v.add_child(_training_buff_lbl)

	_tactic_summary_lbl.theme_type_variation = &"MutedLabel"
	_tactic_summary_lbl.add_theme_font_size_override("font_size", 7)
	_tactic_summary_lbl.clip_text = true
	opp_info_v.add_child(_tactic_summary_lbl)

	_mini_court.custom_minimum_size = Vector2(54.0, 36.0)
	_mini_court.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	matchup_h.add_child(_mini_court)

	_round_strip.name = "RoundStrip"
	_round_strip.add_theme_constant_override("separation", 2)
	board_v.add_child(_round_strip)

	# 2. StandingsPanel (8구단 고정 높이 무스크롤)
	var standings_panel: PanelContainer = PanelContainer.new()
	standings_panel.name = "StandingsPanel"
	standings_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sp_sb: StyleBox = _clone_theme_panel_margin("PanelContainer", 5.0, 4.0)
	if sp_sb != null:
		standings_panel.add_theme_stylebox_override("panel", sp_sb)
	right_col.add_child(standings_panel)

	var st_v: VBoxContainer = VBoxContainer.new()
	st_v.add_theme_constant_override("separation", 2)
	standings_panel.add_child(st_v)

	var st_hdr: Label = Label.new()
	st_hdr.text = "정규리그 순위표"
	st_hdr.theme_type_variation = &"SectionHeader"
	st_hdr.add_theme_font_size_override("font_size", 8)
	st_v.add_child(st_hdr)

	var col_hdr_row: HBoxContainer = HBoxContainer.new()
	col_hdr_row.add_theme_constant_override("separation", 3)
	st_v.add_child(col_hdr_row)
	for col_spec in [
		{"t": "순위", "w": 18.0, "a": HORIZONTAL_ALIGNMENT_CENTER, "exp": false},
		{"t": "구단", "w": 64.0, "a": HORIZONTAL_ALIGNMENT_LEFT, "exp": true},
		{"t": "승-패", "w": 28.0, "a": HORIZONTAL_ALIGNMENT_CENTER, "exp": false},
		{"t": "세트", "w": 24.0, "a": HORIZONTAL_ALIGNMENT_CENTER, "exp": false},
		{"t": "승점", "w": 24.0, "a": HORIZONTAL_ALIGNMENT_RIGHT, "exp": false}
	]:
		var hl: Label = Label.new()
		hl.text = str(col_spec["t"])
		if bool(col_spec["exp"]):
			hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			hl.custom_minimum_size = Vector2(float(col_spec["w"]), 0.0)
		hl.horizontal_alignment = int(col_spec["a"]) as HorizontalAlignment
		hl.theme_type_variation = &"MutedLabel"
		hl.add_theme_font_size_override("font_size", 7)
		col_hdr_row.add_child(hl)

	_standings_rows.name = "StandingsRows"
	_standings_rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_standings_rows.add_theme_constant_override("separation", 1)
	st_v.add_child(_standings_rows)

	# 3. PlayMatchBtn (화면 유일한 오렌지 PrimaryCTA)
	_play_match_btn.name = "PlayMatchBtn"
	_play_match_btn.text = ""
	_play_match_btn.theme_type_variation = &"PrimaryCTA"
	_play_match_btn.custom_minimum_size = Vector2(0.0, 38.0)
	_play_match_btn.pressed.connect(_on_main_cta_pressed)
	right_col.add_child(_play_match_btn)

	var cta_v: VBoxContainer = VBoxContainer.new()
	cta_v.set_anchors_preset(Control.PRESET_FULL_RECT)
	cta_v.offset_bottom = -2.0
	cta_v.alignment = BoxContainer.ALIGNMENT_CENTER
	cta_v.add_theme_constant_override("separation", 0)
	cta_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_match_btn.add_child(cta_v)

	_cta_main_lbl.text = "▶ 경기 출전!"
	_cta_main_lbl.theme_type_variation = &"TitlePixel"
	_cta_main_lbl.add_theme_font_size_override("font_size", 10)
	_cta_main_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cta_main_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cta_v.add_child(_cta_main_lbl)

	_cta_goal_lbl.text = "목표: 정규리그 4위 이내 진출"
	_cta_goal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cta_goal_lbl.add_theme_font_override("font", _font_bold)
	_cta_goal_lbl.add_theme_font_size_override("font_size", 7)
	_cta_goal_lbl.add_theme_color_override("font_color", Color("#FFF3E0"))
	_cta_goal_lbl.clip_text = true
	_cta_goal_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cta_v.add_child(_cta_goal_lbl)

	_attach_dot_badge(_play_match_btn, _dot_cta)


func _build_bottom_ticker(parent_vbox: VBoxContainer) -> void:
	var ticker: PanelContainer = PanelContainer.new()
	ticker.name = "BottomTicker"
	ticker.theme_type_variation = &"TickerPanel"
	ticker.custom_minimum_size = Vector2(0.0, 20.0)
	var tk_sb: StyleBox = _clone_theme_panel_margin("TickerPanel", 6.0, 2.0)
	if tk_sb != null:
		ticker.add_theme_stylebox_override("panel", tk_sb)
	parent_vbox.add_child(ticker)

	var tk_h: HBoxContainer = HBoxContainer.new()
	tk_h.add_theme_constant_override("separation", 6)
	ticker.add_child(tk_h)

	var badge: Label = Label.new()
	badge.text = "[구단 뉴스]"
	badge.theme_type_variation = &"SectionHeader"
	badge.add_theme_font_size_override("font_size", 7)
	tk_h.add_child(badge)

	_ticker_btn.flat = true
	_ticker_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ticker_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_ticker_btn.clip_text = true
	_ticker_btn.add_theme_font_override("font", _font_reg)
	_ticker_btn.add_theme_font_size_override("font_size", 8)
	_ticker_btn.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
	_ticker_btn.add_theme_color_override("font_hover_color", LockerHubFormatter.COL_CYAN)
	var empty_sb: StyleBoxEmpty = StyleBoxEmpty.new()
	_ticker_btn.add_theme_stylebox_override("normal", empty_sb)
	_ticker_btn.add_theme_stylebox_override("hover", empty_sb)
	_ticker_btn.add_theme_stylebox_override("pressed", empty_sb)
	_ticker_btn.add_theme_stylebox_override("focus", empty_sb)
	_ticker_btn.pressed.connect(_open_newspaper_manually)
	tk_h.add_child(_ticker_btn)


func _build_event_modal() -> void:
	_event_modal.set_anchors_preset(Control.PRESET_CENTER)
	_event_modal.offset_left = -194.0
	_event_modal.offset_right = 194.0
	_event_modal.offset_top = -146.0
	_event_modal.offset_bottom = 146.0
	_event_modal.visible = false
	_event_modal.z_index = 66
	ThemePreset.attach_modal_dimmer(_event_modal, 0.78)
	add_child(_event_modal)

	var outer_v: VBoxContainer = VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 6)
	_event_modal.add_child(outer_v)

	var hdr: PanelContainer = PanelContainer.new()
	hdr.theme_type_variation = &"HudPanel"
	outer_v.add_child(hdr)

	_event_title_lbl.theme_type_variation = &"SectionHeader"
	_event_title_lbl.add_theme_font_size_override("font_size", 10)
	hdr.add_child(_event_title_lbl)

	outer_v.add_child(_event_diorama)

	var desc_card: PanelContainer = PanelContainer.new()
	desc_card.theme_type_variation = &"CardPanel"
	desc_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_v.add_child(desc_card)

	_event_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_event_desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_event_desc_lbl.add_theme_font_override("font", _font_reg)
	_event_desc_lbl.add_theme_font_size_override("font_size", 8)
	_event_desc_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
	desc_card.add_child(_event_desc_lbl)

	_event_choices_vbox.add_theme_constant_override("separation", 4)
	outer_v.add_child(_event_choices_vbox)


func _build_schedule_modal() -> void:
	_schedule_modal.set_anchors_preset(Control.PRESET_CENTER)
	_schedule_modal.offset_left = -180.0
	_schedule_modal.offset_right = 180.0
	_schedule_modal.offset_top = -140.0
	_schedule_modal.offset_bottom = 140.0
	_schedule_modal.visible = false
	_schedule_modal.z_index = 65
	ThemePreset.attach_modal_dimmer(_schedule_modal, 0.78)
	add_child(_schedule_modal)

	var outer_v: VBoxContainer = VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 5)
	_schedule_modal.add_child(outer_v)

	var hdr: PanelContainer = PanelContainer.new()
	hdr.theme_type_variation = &"HudPanel"
	outer_v.add_child(hdr)

	var hdr_r: HBoxContainer = HBoxContainer.new()
	hdr.add_child(hdr_r)

	var t_lbl: Label = Label.new()
	t_lbl.text = "정규시즌 14R 전체 일정"
	t_lbl.theme_type_variation = &"SectionHeader"
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_r.add_child(t_lbl)

	var close_b: Button = Button.new()
	close_b.text = "닫기 [X]"
	close_b.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(close_b, 56.0, 22.0)
	close_b.pressed.connect(func() -> void: _schedule_modal.visible = false)
	hdr_r.add_child(close_b)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer_v.add_child(scroll)

	var pad: MarginContainer = MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 12)
	scroll.add_child(pad)

	_schedule_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_schedule_list_vbox.add_theme_constant_override("separation", 3)
	pad.add_child(_schedule_list_vbox)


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
	var club_name: String = str(club.get("club_name", "와일드카드 VC"))
	var avail_cnt: int = sim.get_available_roster_count(state)
	var total_cnt: int = sim.get_total_roster_count(state)
	var team_ovr: int = LockerHubFormatter.calc_team_ovr(state)

	var step_desc: String = "전력 준비" if step < 8 else "출전 대기"
	if phase == "offseason":
		step_desc = "비시즌 드래프트"
	_season_lbl.text = "%s · S%d %d주차 · %s" % [club_name, season, week, step_desc]
	_neon_lbl.text = "%s · LOCKER ROOM" % club_name

	# 4개 아이콘 리소스 슬롯 데이터 바인딩
	_gold_val_lbl.text = LockerHubFormatter.format_budget_krw(int(club.get("funds", 0)))
	_trust_val_lbl.text = "신뢰 %d" % int(club.get("owner_trust", 75))
	_roster_val_lbl.text = "%d/%d" % [avail_cnt, total_cnt]
	_ovr_val_lbl.text = "OVR %d" % team_ovr

	_home_header_emblem.configure_from_state(state, "home", club_name)
	_refresh_locker_stage(state)
	_refresh_bench(state)
	_refresh_next_match_board(gs, state, week)
	_refresh_standings(state)
	_refresh_ticker(state)

	# 메인 CTA (오렌지 PrimaryCTA 단독 사용)
	var goal_d: Dictionary = club.get("season_goal", {}) as Dictionary
	var goal_txt: String = str(goal_d.get("label", goal_d.get("description", "플레이오프 진출")))
	if phase == "offseason":
		_cta_main_lbl.text = "▶ 신인 드래프트"
		_cta_goal_lbl.text = "비시즌 · 다음 시즌 전력 보강"
	elif step >= 1 and step <= 3:
		_cta_main_lbl.text = "▶ 결과 정산"
		_cta_goal_lbl.text = "지난 경기 결과 정산 이어하기"
	elif step == 11:
		_cta_main_lbl.text = "▶ 경기 이어하기"
		_cta_goal_lbl.text = "진행 중인 경기로 복귀"
	elif step < 8:
		_cta_main_lbl.text = "▶ 분석 · 훈련"
		_cta_goal_lbl.text = "목표: %s" % goal_txt
	else:
		_cta_main_lbl.text = "▶ 경기 출전!"
		_cta_goal_lbl.text = "목표: %s" % goal_txt

	var trained: bool = bool(club.get("training_done_this_week", false))
	_dot_cta.visible = (phase == "offseason" or (step < 8 and not trained))
	_dot_market.visible = (phase == "offseason" or (int(club.get("funds", 0)) >= 900 and avail_cnt < 9))


func _refresh_locker_stage(state: Dictionary) -> void:
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var starters: Array = roster.get("starter_ids", []) as Array
	var coaches: Dictionary = (state.get("club_status", {}) as Dictionary).get("coaches", {}) as Dictionary
	var head_c: Dictionary = (coaches.get("head", {}) as Dictionary) if (coaches.get("head", null) is Dictionary) else {"name": "감독"}
	_coach_portrait.configure_coach(head_c, "head")

	for i in range(6):
		if i < starters.size():
			var p: Dictionary = players.get(str(starters[i]), {}) as Dictionary
			_starter_slots[i].configure(p, i)
		else:
			_starter_slots[i].configure({}, i)


func _refresh_bench(state: Dictionary) -> void:
	ThemePreset.clear_children(_bench_hbox)
	var gs: Object = get_node_or_null("/root/GameState")
	var ai: AiDirector = (gs.get("ai_director") as AiDirector) if gs != null else null
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var bench_ids: Array = roster.get("bench_ids", []) as Array
	var reserves: Dictionary = roster.get("reserves", {}) as Dictionary
	var libero_id: String = str(roster.get("libero_id", ""))

	var bench_count: int = 0
	var seen_bench: Dictionary = {}
	if libero_id != "" and players.has(libero_id):
		seen_bench[libero_id] = true
		bench_count += 1
	for b_c in bench_ids:
		var bid_c: String = str(b_c)
		if not seen_bench.has(bid_c) and players.has(bid_c):
			seen_bench[bid_c] = true
			bench_count += 1

	_btn_bench_tab.text = "벤치 (%d)" % bench_count
	_btn_reserve_tab.text = "2군 (%d)" % reserves.size()
	var is_bench_mode: bool = (_bench_tab_mode != "reserve")
	_btn_bench_tab.theme_type_variation = &"TabActive" if is_bench_mode else &"SubtleButton"
	_btn_reserve_tab.theme_type_variation = &"TabActive" if not is_bench_mode else &"SubtleButton"
	_apply_compact_button_margins(_btn_bench_tab, "TabActive" if is_bench_mode else "SubtleButton", 4.0, 1.0)
	_apply_compact_button_margins(_btn_reserve_tab, "TabActive" if not is_bench_mode else "SubtleButton", 4.0, 1.0)

	if not is_bench_mode:
		if reserves.is_empty():
			var empty_r: Label = Label.new()
			empty_r.text = "2군 육성 선수가 없습니다."
			empty_r.theme_type_variation = &"MutedLabel"
			_bench_hbox.add_child(empty_r)
			return
		for rid_var in reserves.keys():
			var rid: String = str(rid_var)
			var rp: Dictionary = reserves[rid] as Dictionary
			if rp.is_empty():
				continue
			var r_card: BenchPlayerCard = BenchPlayerCard.new()
			r_card.configure(rp, false)
			r_card.player_clicked.connect(func(d: Dictionary) -> void:
				_detail_modal.open_player(d, false)
				if ai != null and gs != null:
					_detail_modal.configure_custom_action(
						"1군 콜업↑",
						&"ConfirmButton",
						false,
						func() -> void:
							var res: Dictionary = ai.promote_from_reserve(state, rid)
							if bool(res.get("ok", false)):
								gs.call("save_current")
								_show_toast("1군 콜업 완료: %s" % str(d.get("name", rid)), LockerHubFormatter.COL_GREEN)
							else:
								_show_toast(str(res.get("message", "콜업 실패")), LockerHubFormatter.COL_RED)
							_refresh_view(),
						"※ 2군 선수를 1군 벤치로 콜업합니다."
					)
			)
			_bench_hbox.add_child(r_card)
		return

	var shown: Dictionary = {}
	var can_demote: bool = (players.size() > 7)
	if libero_id != "" and players.has(libero_id):
		var lp: Dictionary = players.get(libero_id, {}) as Dictionary
		var l_card: BenchPlayerCard = BenchPlayerCard.new()
		l_card.configure(lp, true)
		l_card.player_clicked.connect(func(d: Dictionary) -> void:
			_detail_modal.open_player(d, false)
		)
		_bench_hbox.add_child(l_card)
		shown[libero_id] = true

	for b_var in bench_ids:
		var bid: String = str(b_var)
		if shown.has(bid):
			continue
		var bp: Dictionary = players.get(bid, {}) as Dictionary
		if bp.is_empty():
			continue
		var b_card: BenchPlayerCard = BenchPlayerCard.new()
		b_card.configure(bp, bid == libero_id)
		b_card.player_clicked.connect(func(d: Dictionary) -> void:
			_detail_modal.open_player(d, false)
			if ai != null and gs != null and bid != libero_id:
				_detail_modal.configure_custom_action(
					"2군 강등↓",
					&"SubtleButton",
					not can_demote,
					func() -> void:
						var res: Dictionary = ai.demote_to_reserve(state, bid)
						if bool(res.get("ok", false)):
							gs.call("save_current")
							_show_toast("2군 이동 완료: %s" % str(d.get("name", bid)), LockerHubFormatter.COL_CYAN)
						else:
							_show_toast(str(res.get("message", "2군 이동 불가")), LockerHubFormatter.COL_RED)
						_refresh_view(),
					"1군 최소 7명 유지 필요" if not can_demote else "※ 주급 50% 육성군으로 이동합니다."
				)
		)
		_bench_hbox.add_child(b_card)
		shown[bid] = true

	if shown.is_empty():
		var empty_l: Label = Label.new()
		empty_l.text = "대기 중인 벤치 선수가 없습니다."
		empty_l.theme_type_variation = &"MutedLabel"
		_bench_hbox.add_child(empty_l)


func _refresh_next_match_board(gs: Object, state: Dictionary, cur_week: int) -> void:
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var phase: String = str(meta.get("phase", "regular"))
	var club: Dictionary = state.get("club_status", {}) as Dictionary

	if phase == "offseason":
		_next_title_lbl.text = "비시즌 · 드래프트"
		_opp_away_emblem.visible = false
		_opp_name_lbl.text = "정규시즌 14R 종료"
		_opp_ovr_lbl.text = "OFF"
		_training_buff_lbl.text = "신인 드래프트 · FA 시장 운영"
		_training_buff_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_CYAN)
		_tactic_summary_lbl.text = "다음 시즌을 준비하세요"
	else:
		_next_title_lbl.text = "다음 경기 · %dR" % cur_week
		_opp_away_emblem.visible = true
		var opp_id: String = str(gs.call("get_current_week_opponent_id"))
		var opp: Dictionary = gs.call("get_opponent_club_dict", opp_id) as Dictionary
		var opp_name: String = str(opp.get("name", "상대 구단"))
		_opp_away_emblem.configure_from_state(state, opp_id, opp_name)
		_opp_name_lbl.text = opp_name
		_opp_ovr_lbl.text = "OVR %d" % int(opp.get("base_ovr", 74))

		var buff_id: String = str(club.get("active_match_buff_id", ""))
		_training_buff_lbl.text = LockerHubFormatter.format_training_buff(buff_id)
		_training_buff_lbl.add_theme_color_override(
			"font_color",
			LockerHubFormatter.COL_GREEN if buff_id != "" else LockerHubFormatter.COL_GOLD
		)
		_tactic_summary_lbl.text = LockerHubFormatter.format_tactic_summary(state)

	# 미니 전술 코트 (우리 팀 선발 포지션 마커)
	_mini_court.configure_from_state(state)

	# 1R~7R / 8R~14R 라운드 스트립
	ThemePreset.clear_children(_round_strip)
	var schedule: Array = (state.get("league_state", {}) as Dictionary).get("schedule", []) as Array
	var start_r: int = 8 if cur_week > 7 else 1
	for r in range(start_r, start_r + 7):
		var is_cur: bool = (r == cur_week and phase == "regular")
		var is_done: bool = false
		var did_win: bool = false
		for m_var in schedule:
			var m: Dictionary = m_var as Dictionary
			if int(m.get("round", 0)) == r and (str(m.get("home_id", "")) == "home" or str(m.get("away_id", "")) == "home"):
				if bool(m.get("completed", false)):
					is_done = true
					did_win = (str(m.get("winner_id", "")) == "home")
				break
		var pill: PanelContainer = PanelContainer.new()
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg_c: Color = LockerHubFormatter.COL_CYAN if is_cur else (
			Color("#155C36") if (is_done and did_win) else (
				Color("#781D1D") if is_done else LockerHubFormatter.COL_BG_DEEP
			)
		)
		var bd_c: Color = Color("#4DE2F7") if is_cur else LockerHubFormatter.COL_OUTLINE
		pill.add_theme_stylebox_override("panel", LockerHubFormatter.make_chip_style(bg_c, bd_c, 2.0, 1.5))
		var rl: Label = Label.new()
		rl.text = "%dR" % r
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.add_theme_font_override("font", ThemePreset.create_stat_font(true))
		rl.add_theme_font_size_override("font_size", 7)
		rl.add_theme_color_override("font_color", Color("#FFFFFF") if (is_cur or is_done) else LockerHubFormatter.COL_MUTED)
		pill.add_child(rl)
		_round_strip.add_child(pill)


func _refresh_standings(state: Dictionary) -> void:
	ThemePreset.clear_children(_standings_rows)
	var standings: Array = (state.get("league_state", {}) as Dictionary).get("standings", []) as Array
	var pre_season: bool = true
	for r_chk in standings:
		var rc: Dictionary = r_chk as Dictionary
		if int(rc.get("wins", 0)) > 0 or int(rc.get("losses", 0)) > 0:
			pre_season = false
			break

	for i in range(standings.size()):
		if i == 4:
			# 4위/5위 PO 진출권 구분선
			var cut_line: ColorRect = ColorRect.new()
			cut_line.color = LockerHubFormatter.COL_CYAN
			cut_line.custom_minimum_size = Vector2(0.0, 2.0)
			cut_line.tooltip_text = "TOP 4 플레이오프 진출권"
			_standings_rows.add_child(cut_line)

		var row: Dictionary = standings[i] as Dictionary
		var cid: String = str(row.get("club_id", ""))
		var is_home: bool = (cid == "home")
		var rank_num: int = i + 1

		var row_panel: PanelContainer = PanelContainer.new()
		row_panel.custom_minimum_size = Vector2(0.0, 14.0)
		var bg_c: Color = Color("#163954") if is_home else (
			Color("#24344D") if (i % 2 == 0) else Color("#1D2A3F")
		)
		var bd_c: Color = LockerHubFormatter.COL_CYAN if is_home else LockerHubFormatter.COL_OUTLINE
		row_panel.add_theme_stylebox_override("panel", LockerHubFormatter.make_dark_row_style(bg_c, bd_c, 1))
		_standings_rows.add_child(row_panel)

		var rh: HBoxContainer = HBoxContainer.new()
		rh.add_theme_constant_override("separation", 3)
		row_panel.add_child(rh)

		var rank_col: Color = LockerHubFormatter.COL_MUTED
		if not pre_season:
			if rank_num == 1:
				rank_col = LockerHubFormatter.COL_GOLD
			elif rank_num <= 4:
				rank_col = LockerHubFormatter.COL_CYAN
			else:
				rank_col = LockerHubFormatter.COL_TEXT

		var rl: Label = Label.new()
		rl.text = "-" if pre_season else str(rank_num)
		rl.custom_minimum_size = Vector2(18.0, 0.0)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.add_theme_font_override("font", ThemePreset.create_stat_font(true))
		rl.add_theme_font_size_override("font_size", 7)
		rl.add_theme_color_override("font_color", rank_col)
		rh.add_child(rl)

		var logo: ClubEmblem = ClubEmblem.new(10.0)
		logo.configure_from_state(state, cid, str(row.get("name", "")))
		logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rh.add_child(logo)

		var name_l: Label = Label.new()
		name_l.text = str(row.get("name", ""))
		name_l.clip_text = true
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.add_theme_font_override("font", _font_bold if (is_home or rank_num <= 4) else _font_reg)
		name_l.add_theme_font_size_override("font_size", 7)
		name_l.add_theme_color_override("font_color", Color("#7DD3FC") if is_home else LockerHubFormatter.COL_TEXT)
		rh.add_child(name_l)

		var stat_f: Font = ThemePreset.create_stat_font(is_home)
		var wl_l: Label = Label.new()
		wl_l.text = "%d-%d" % [int(row.get("wins", 0)), int(row.get("losses", 0))]
		wl_l.custom_minimum_size = Vector2(28.0, 0.0)
		wl_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		wl_l.add_theme_font_override("font", stat_f)
		wl_l.add_theme_font_size_override("font_size", 7)
		wl_l.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
		rh.add_child(wl_l)

		var set_l: Label = Label.new()
		set_l.text = "%d:%d" % [int(row.get("sets_won", 0)), int(row.get("sets_lost", 0))]
		set_l.custom_minimum_size = Vector2(24.0, 0.0)
		set_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		set_l.add_theme_font_override("font", stat_f)
		set_l.add_theme_font_size_override("font_size", 7)
		set_l.add_theme_color_override("font_color", LockerHubFormatter.COL_MUTED)
		rh.add_child(set_l)

		var pts_l: Label = Label.new()
		pts_l.text = "%d" % int(row.get("points", 0))
		pts_l.custom_minimum_size = Vector2(24.0, 0.0)
		pts_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pts_l.add_theme_font_override("font", ThemePreset.create_stat_font(true))
		pts_l.add_theme_font_size_override("font_size", 7)
		pts_l.add_theme_color_override("font_color", LockerHubFormatter.COL_GOLD if (not pre_season and rank_num == 1) else (LockerHubFormatter.COL_CYAN if (rank_num <= 4 or is_home) else LockerHubFormatter.COL_TEXT))
		rh.add_child(pts_l)


func _refresh_ticker(state: Dictionary) -> void:
	var feed: Array = (state.get("narrative_and_analytics", {}) as Dictionary).get("recent_news_feed", []) as Array
	if feed.is_empty():
		_ticker_btn.text = "새로운 구단 소식이 없습니다. 클릭하면 주간 신문을 엽니다."
	else:
		_ticker_btn.text = str(feed[0])


func _open_schedule_modal() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var schedule: Array = (state.get("league_state", {}) as Dictionary).get("schedule", []) as Array
	var ai_clubs: Dictionary = (state.get("league_state", {}) as Dictionary).get("ai_clubs", {}) as Dictionary
	var cur_week: int = int((state.get("save_meta", {}) as Dictionary).get("week", 1))
	ThemePreset.clear_children(_schedule_list_vbox)

	for m_var in schedule:
		var m: Dictionary = m_var as Dictionary
		var h_id: String = str(m.get("home_id", ""))
		var a_id: String = str(m.get("away_id", ""))
		if h_id != "home" and a_id != "home":
			continue
		var r_num: int = int(m.get("round", 0))
		var opp_id: String = a_id if h_id == "home" else h_id
		var opp_name: String = str((ai_clubs.get(opp_id, {}) as Dictionary).get("name", opp_id))
		var done: bool = bool(m.get("completed", false))
		var win: bool = (str(m.get("winner_id", "")) == "home")
		var is_cur: bool = (r_num == cur_week)

		var row_p: PanelContainer = PanelContainer.new()
		var bg_c: Color = Color("#163954") if is_cur else LockerHubFormatter.COL_ELEVATED
		var bd_c: Color = LockerHubFormatter.COL_CYAN if is_cur else LockerHubFormatter.COL_OUTLINE
		row_p.add_theme_stylebox_override("panel", LockerHubFormatter.make_dark_row_style(bg_c, bd_c, 1))
		_schedule_list_vbox.add_child(row_p)

		var rh: HBoxContainer = HBoxContainer.new()
		rh.add_theme_constant_override("separation", 6)
		row_p.add_child(rh)

		var rl: Label = Label.new()
		rl.text = "%2dR" % r_num
		rl.custom_minimum_size = Vector2(26.0, 0.0)
		rl.add_theme_font_override("font", ThemePreset.create_stat_font(true))
		rl.add_theme_font_size_override("font_size", 8)
		rl.add_theme_color_override("font_color", LockerHubFormatter.COL_CYAN if is_cur else LockerHubFormatter.COL_GOLD)
		rh.add_child(rl)

		var op_l: Label = Label.new()
		op_l.text = "%s (%s)" % [opp_name, "홈" if h_id == "home" else "원정"]
		op_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		op_l.add_theme_font_size_override("font_size", 8)
		op_l.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
		rh.add_child(op_l)

		var res_l: Label = Label.new()
		res_l.text = ("%s %s" % ["승" if win else "패", str(m.get("set_score", ""))]) if done else ("다음 경기" if is_cur else "예정")
		res_l.add_theme_font_override("font", _font_bold)
		res_l.add_theme_font_size_override("font_size", 8)
		res_l.add_theme_color_override("font_color", LockerHubFormatter.COL_GREEN if (done and win) else (LockerHubFormatter.COL_RED if done else (LockerHubFormatter.COL_CYAN if is_cur else LockerHubFormatter.COL_MUTED)))
		rh.add_child(res_l)

	_schedule_modal.visible = true


func _show_coach_tip() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var buff_id: String = str(club.get("active_match_buff_id", ""))
	if buff_id == "":
		_show_toast("감독: 이번 주 맞춤 훈련으로 버프를 챙기세요!", LockerHubFormatter.COL_GOLD)
	else:
		_show_toast("감독: 컨디션 양호! 칠판 터치로 브리핑 후 출전하세요.", LockerHubFormatter.COL_CYAN)


func _show_toast(msg: String, col: Color = Color("#2FB36D")) -> void:
	_toast_label.text = msg
	_toast_label.add_theme_color_override("font_color", col)
	_toast_panel.visible = true
	_toast_timer = 3.2


func _mark_guide_seen() -> void:
	var gs_g: Object = get_node_or_null("/root/GameState")
	if gs_g != null:
		var st_g: Dictionary = gs_g.get("current_state") as Dictionary
		var meta_g: Dictionary = st_g.get("save_meta", {}) as Dictionary
		meta_g["guide_seen"] = true
		st_g["save_meta"] = meta_g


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
	dot.custom_minimum_size = Vector2(6, 6)
	dot.size = Vector2(6, 6)
	var d_sb: StyleBoxFlat = StyleBoxFlat.new()
	d_sb.bg_color = LockerHubFormatter.COL_GOLD
	d_sb.border_color = LockerHubFormatter.COL_OUTLINE
	d_sb.set_border_width_all(1)
	d_sb.set_corner_radius_all(3)
	dot.add_theme_stylebox_override("panel", d_sb)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dot.offset_left = -7.0
	dot.offset_top = 1.0
	dot.offset_right = -1.0
	dot.offset_bottom = 7.0
	dot.visible = false
	btn.add_child(dot)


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
		btn.theme_type_variation = &"ConfirmButton" if i == 0 else &"SubtleButton"
		InputHandler.ensure_touch_target(btn, 312.0, 26.0)
		btn.add_theme_font_size_override("font_size", 8)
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
		next_scene = "res://ui/Views/DraftView.tscn"
	elif cur_step >= 1 and cur_step <= 3:
		next_scene = "res://ui/Views/PostMatchView.tscn"
	elif cur_step == 11:
		next_scene = "res://ui/Views/MatchView.tscn"
	elif cur_step < 8:
		gs.call("advance_ux_step", 5)
		next_scene = "res://ui/Views/ScoutingView.tscn"
	else:
		gs.call("advance_ux_step", 9)
	_goto_scene(next_scene)


func _goto_scene(path: String) -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("change_scene_smooth"):
		gs.call("change_scene_smooth", path)
	else:
		get_tree().change_scene_to_file(path)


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


class _MiniCourtPreview extends Control:
	var _pos_cols: Array[Color] = []

	func configure_from_state(state: Dictionary) -> void:
		_pos_cols.clear()
		var roster: Dictionary = state.get("roster_management", {}) as Dictionary
		var players: Dictionary = roster.get("players", {}) as Dictionary
		var starters: Array = roster.get("starter_ids", []) as Array
		for i in range(mini(6, starters.size())):
			var p: Dictionary = players.get(str(starters[i]), {}) as Dictionary
			_pos_cols.append(LockerHubFormatter.get_position_color(str(p.get("pos", "OH"))))
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		draw_rect(Rect2(0, 0, w, h), Color("#132A26"))
		draw_rect(Rect2(2, 2, w - 4, h - 4), Color("#2D574E"), false, 1.0)
		# 중앙 네트 점선 & 어택 라인
		draw_line(Vector2(w * 0.5, 2), Vector2(w * 0.5, h - 2), Color("#F1F5F9AA"), 1.0)
		draw_line(Vector2(w * 0.34, 2), Vector2(w * 0.34, h - 2), Color("#94A3B866"), 1.0)
		draw_line(Vector2(w * 0.66, 2), Vector2(w * 0.66, h - 2), Color("#94A3B866"), 1.0)
		# 우리 팀 6인 자석 마커 (좌측 코트)
		var pts: Array[Vector2] = [
			Vector2(w * 0.14, h * 0.78), Vector2(w * 0.38, h * 0.78),
			Vector2(w * 0.38, h * 0.50), Vector2(w * 0.38, h * 0.22),
			Vector2(w * 0.14, h * 0.22), Vector2(w * 0.14, h * 0.50)
		]
		for i in range(6):
			var c: Color = _pos_cols[i] if i < _pos_cols.size() else LockerHubFormatter.COL_CYAN
			draw_circle(pts[i], 3.2, LockerHubFormatter.COL_OUTLINE)
			draw_circle(pts[i], 2.2, c)
		# 상대 6인 마커 (우측 코트)
		var opp_pts: Array[Vector2] = [
			Vector2(w * 0.86, h * 0.22), Vector2(w * 0.62, h * 0.22),
			Vector2(w * 0.62, h * 0.50), Vector2(w * 0.62, h * 0.78),
			Vector2(w * 0.86, h * 0.78), Vector2(w * 0.86, h * 0.50)
		]
		for pt in opp_pts:
			draw_circle(pt, 2.6, LockerHubFormatter.COL_OUTLINE)
			draw_circle(pt, 1.8, LockerHubFormatter.COL_RED)
