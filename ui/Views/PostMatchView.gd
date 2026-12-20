extends Control

## 경기 종료 흐름:
## 1) 경기 직후 공식 기자회견 (1~2문항, 건너뛰기 가능)
## 2) 좌우 분할 화면: [좌] 코치진 데이터 경기분석지 + 재정 정산 | [우] 스포츠 신문 (감독 발언 반영)
## 3) 탭 전환: 박스스코어 & 경기 MVP
## 4) 선택적 경기 후 팀 이벤트 -> 다음 주차 진행

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)

var _result_banner_lbl: Label = Label.new()
var _set_scores_lbl: Label = Label.new()

# 좌측: 코치진 분석지 + 재정 정산
var _analysis_stats_row: HBoxContainer = HBoxContainer.new()
var _strengths_lbl: Label = Label.new()
var _weaknesses_lbl: Label = Label.new()
var _rec_train_lbl: Label = Label.new()
var _coaches_vbox: VBoxContainer = VBoxContainer.new()
var _finance_lbl: Label = Label.new()
var _bailout_panel: PanelContainer = PanelContainer.new()
var _bailout_lbl: Label = Label.new()

# 우측: 스포츠 신문
var _news_lbl: Label = Label.new()
var _news_head_lbl: Label = Label.new()
var _news_byline_lbl: Label = Label.new()
var _news_mvp_photo: SdPortrait = null
var _news_quote_box: PanelContainer = PanelContainer.new()
var _news_quote_lbl: Label = Label.new()
var _ai_matches_lbl: Label = Label.new()
var _next_btn: Button = Button.new()

# Step 1: 경기 직후 기자회견 모달
var _press_modal: PanelContainer = PanelContainer.new()
var _press_step_lbl: Label = Label.new()
var _press_reporter_lbl: Label = Label.new()
var _press_question_lbl: Label = Label.new()
var _press_choices_vbox: VBoxContainer = VBoxContainer.new()
var _press_feedback_lbl: Label = Label.new()
var _press_skip_btn: Button = Button.new()
var _press_mgr_portrait: SdPortrait = null
var _press_reopen_btn: Button = Button.new()

# Step 3: 경기 후 팀 이벤트 모달
var _event_modal: PanelContainer = PanelContainer.new()
var _event_title_lbl: Label = Label.new()
var _event_desc_lbl: Label = Label.new()
var _event_choices_vbox: VBoxContainer = VBoxContainer.new()
var _confetti: _ConfettiCanvas = null

var _tab_summary_btn: Button = Button.new()
var _tab_box_btn: Button = Button.new()
var _summary_cols: HBoxContainer = HBoxContainer.new()
var _box_panel: PanelContainer = PanelContainer.new()
var _mvp_portrait: SdPortrait = null
var _mvp_info_lbl: Label = Label.new()
var _box_rows_vbox: VBoxContainer = VBoxContainer.new()
var _active_tab: String = "summary"
var _last_match_res: Dictionary = {}
var _analysis_data: Dictionary = {}
var _press_data: Dictionary = {}
var _press_q_idx: int = 0
var _press_quotes: Array[String] = []
var _press_feedbacks: Array[String] = []
var _pending_post_event: Dictionary = {}
var _event_diorama: EventDioramaCanvas = EventDioramaCanvas.new(78.0)

var _settlement: Dictionary = {}
var _growth_report_by_id: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_active_career()
	_build_ui()
	_process_settlement_and_render()


func _ensure_active_career() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null and (gs.get("current_state") as Dictionary).is_empty():
		gs.call("new_career", "rebuild_dynasty", 1, "와일드카드 VC")


func _build_ui() -> void:
	var stage: Control = ThemePreset.attach_responsive_stage(self, Color("#132038"))

	# 상단 브로드캐스트 결과 배너 (y: 0..56, 풀 와이드)
	var top_panel: PanelContainer = PanelContainer.new()
	top_panel.position = Vector2(0, 0)
	top_panel.size = Vector2(640, 56)
	top_panel.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#06B6D4")))
	stage.add_child(top_panel)

	var tv: VBoxContainer = VBoxContainer.new()
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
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

	# 탭 전환 바 (y: 62..86)
	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.position = Vector2(8, 62)
	tab_row.size = Vector2(624, 24)
	tab_row.add_theme_constant_override("separation", 6)
	stage.add_child(tab_row)

	_tab_summary_btn.text = "코치 분석지 & 스포츠 신문"
	_tab_box_btn.text = "박스스코어 & 경기 MVP"
	for tb in [_tab_summary_btn, _tab_box_btn]:
		InputHandler.ensure_touch_target(tb, 168.0, 24.0)
		tb.add_theme_font_override("font", _font_bold)
		tb.add_theme_font_size_override("font_size", 9)
		tab_row.add_child(tb)
	_tab_summary_btn.pressed.connect(func() -> void: _switch_tab("summary"))
	_tab_box_btn.pressed.connect(func() -> void: _switch_tab("boxscore"))

	var tab_sp: Control = Control.new()
	tab_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_row.add_child(tab_sp)

	_press_reopen_btn.text = "기자회견 진행"
	_press_reopen_btn.visible = false
	InputHandler.ensure_touch_target(_press_reopen_btn, 108.0, 24.0)
	_press_reopen_btn.add_theme_font_override("font", _font_bold)
	_press_reopen_btn.add_theme_font_size_override("font_size", 8)
	ThemePreset.apply_segment_button_theme(_press_reopen_btn, preset, true, Color("#EA580C"), false)
	_press_reopen_btn.pressed.connect(_open_press_conference)
	tab_row.add_child(_press_reopen_btn)

	# 본문 2컬럼 좌우 분할 (y: 90..312)
	_summary_cols.position = Vector2(8, 90)
	_summary_cols.size = Vector2(624, 222)
	_summary_cols.add_theme_constant_override("separation", 8)
	stage.add_child(_summary_cols)
	var cols: HBoxContainer = _summary_cols

	# ── 좌측 패널: 코치진 데이터 경기분석지 + 재정 정산 ──
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.12
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset, Color("#FFFFFF"), Color("#CBD5E1")))
	cols.add_child(left_panel)

	var left_root_v: VBoxContainer = VBoxContainer.new()
	left_root_v.add_theme_constant_override("separation", 4)
	left_panel.add_child(left_root_v)

	var an_hdr: PanelContainer = PanelContainer.new()
	an_hdr.add_theme_stylebox_override("panel", ThemePreset.make_ribbon_style(Color("#132038"), Color("#06B6D4")))
	left_root_v.add_child(an_hdr)

	var an_hdr_lbl: Label = Label.new()
	an_hdr_lbl.text = "코치진 경기 분석 리포트 · DATA DEBRIEF"
	ThemePreset.apply_font_token(an_hdr_lbl, "section", 8)
	an_hdr_lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
	an_hdr.add_child(an_hdr_lbl)

	var left_scroll: ScrollContainer = ScrollContainer.new()
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_root_v.add_child(left_scroll)

	var lv: VBoxContainer = VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 5)
	left_scroll.add_child(lv)

	# 1) 실제 경기 팀 데이터 비교 바
	_analysis_stats_row.add_theme_constant_override("separation", 3)
	lv.add_child(_analysis_stats_row)

	# 2) 강점 / 약점 진단 카드
	var diag_row: HBoxContainer = HBoxContainer.new()
	diag_row.add_theme_constant_override("separation", 4)
	lv.add_child(diag_row)

	var str_box: PanelContainer = PanelContainer.new()
	str_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var str_sb: StyleBoxFlat = StyleBoxFlat.new()
	str_sb.bg_color = Color("#F0FDF4")
	str_sb.border_color = Color("#16A34A")
	str_sb.set_border_width_all(1)
	str_sb.set_corner_radius_all(2)
	str_sb.content_margin_left = 5.0
	str_sb.content_margin_right = 5.0
	str_sb.content_margin_top = 4.0
	str_sb.content_margin_bottom = 4.0
	str_box.add_theme_stylebox_override("panel", str_sb)
	diag_row.add_child(str_box)

	var str_v: VBoxContainer = VBoxContainer.new()
	str_v.add_theme_constant_override("separation", 2)
	str_box.add_child(str_v)

	var str_t: Label = Label.new()
	str_t.text = "▲ 우리 팀 강점"
	ThemePreset.apply_font_token(str_t, "section", 8)
	str_t.add_theme_color_override("font_color", Color("#15803D"))
	str_v.add_child(str_t)

	_strengths_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_strengths_lbl, "body", 7)
	_strengths_lbl.add_theme_color_override("font_color", Color("#14532D"))
	str_v.add_child(_strengths_lbl)

	var wk_box: PanelContainer = PanelContainer.new()
	wk_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var wk_sb: StyleBoxFlat = StyleBoxFlat.new()
	wk_sb.bg_color = Color("#FEF2F2")
	wk_sb.border_color = Color("#DC2626")
	wk_sb.set_border_width_all(1)
	wk_sb.set_corner_radius_all(2)
	wk_sb.content_margin_left = 5.0
	wk_sb.content_margin_right = 5.0
	wk_sb.content_margin_top = 4.0
	wk_sb.content_margin_bottom = 4.0
	wk_box.add_theme_stylebox_override("panel", wk_sb)
	diag_row.add_child(wk_box)

	var wk_v: VBoxContainer = VBoxContainer.new()
	wk_v.add_theme_constant_override("separation", 2)
	wk_box.add_child(wk_v)

	var wk_t: Label = Label.new()
	wk_t.text = "▼ 보완할 약점"
	ThemePreset.apply_font_token(wk_t, "section", 8)
	wk_t.add_theme_color_override("font_color", Color("#B91C1C"))
	wk_v.add_child(wk_t)

	_weaknesses_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_weaknesses_lbl, "body", 7)
	_weaknesses_lbl.add_theme_color_override("font_color", Color("#7F1D1D"))
	wk_v.add_child(_weaknesses_lbl)

	# 다음 주 추천 훈련 1줄
	var rec_box: PanelContainer = PanelContainer.new()
	var rec_sb: StyleBoxFlat = StyleBoxFlat.new()
	rec_sb.bg_color = Color("#EFF6FF")
	rec_sb.border_color = Color("#3B82F6")
	rec_sb.set_border_width_all(1)
	rec_sb.set_corner_radius_all(2)
	rec_sb.content_margin_left = 6.0
	rec_sb.content_margin_right = 6.0
	rec_sb.content_margin_top = 3.0
	rec_sb.content_margin_bottom = 3.0
	rec_box.add_theme_stylebox_override("panel", rec_sb)
	lv.add_child(rec_box)

	_rec_train_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_rec_train_lbl, "section", 7)
	_rec_train_lbl.add_theme_color_override("font_color", Color("#1D4ED8"))
	rec_box.add_child(_rec_train_lbl)

	# 3) 코치진 캐릭터 + 데이터 브리핑
	var coach_hdr: Label = Label.new()
	coach_hdr.text = "■ 코치진 브리핑"
	ThemePreset.apply_font_token(coach_hdr, "section", 8)
	coach_hdr.add_theme_color_override("font_color", Color("#0F172A"))
	lv.add_child(coach_hdr)

	_coaches_vbox.add_theme_constant_override("separation", 4)
	lv.add_child(_coaches_vbox)

	# 4) 구단 재정·주급 정산 요약
	var fin_box: PanelContainer = PanelContainer.new()
	var fin_sb: StyleBoxFlat = StyleBoxFlat.new()
	fin_sb.bg_color = Color("#F8FAFC")
	fin_sb.border_color = Color("#CBD5E1")
	fin_sb.set_border_width_all(1)
	fin_sb.set_corner_radius_all(2)
	fin_sb.content_margin_left = 6.0
	fin_sb.content_margin_right = 6.0
	fin_sb.content_margin_top = 4.0
	fin_sb.content_margin_bottom = 4.0
	fin_box.add_theme_stylebox_override("panel", fin_sb)
	lv.add_child(fin_box)

	var fv: VBoxContainer = VBoxContainer.new()
	fv.add_theme_constant_override("separation", 2)
	fin_box.add_child(fv)

	var f_title: Label = Label.new()
	f_title.text = "■ 구단 재정 및 주급 정산"
	ThemePreset.apply_font_token(f_title, "section", 8)
	f_title.add_theme_color_override("font_color", Color("#0284C7"))
	fv.add_child(f_title)

	_finance_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_finance_lbl, "body", 7)
	_finance_lbl.add_theme_color_override("font_color", Color("#334155"))
	fv.add_child(_finance_lbl)

	_bailout_panel.visible = false
	_bailout_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset, Color("#FFF7ED"), Color("#F97316")))
	lv.add_child(_bailout_panel)

	_bailout_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bailout_lbl.add_theme_font_override("font", _font_bold)
	_bailout_lbl.add_theme_font_size_override("font_size", 8)
	_bailout_lbl.add_theme_color_override("font_color", Color("#9A3412"))
	_bailout_panel.add_child(_bailout_lbl)

	# ── 우측 패널: 정통 스포츠 신문 스크랩 카드 ──
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.88
	var clip_sb: StyleBoxFlat = StyleBoxFlat.new()
	clip_sb.bg_color = Color("#F5EFE0")
	clip_sb.border_color = Color("#1C1917")
	clip_sb.set_border_width_all(2)
	clip_sb.set_corner_radius_all(2)
	clip_sb.content_margin_left = 7.0
	clip_sb.content_margin_right = 7.0
	clip_sb.content_margin_top = 5.0
	clip_sb.content_margin_bottom = 5.0
	right_panel.add_theme_stylebox_override("panel", clip_sb)
	cols.add_child(right_panel)

	var r_root_v: VBoxContainer = VBoxContainer.new()
	r_root_v.add_theme_constant_override("separation", 3)
	right_panel.add_child(r_root_v)

	var mast_row: HBoxContainer = HBoxContainer.new()
	mast_row.add_theme_constant_override("separation", 4)
	r_root_v.add_child(mast_row)

	var n_mast: Label = Label.new()
	n_mast.text = "RALLY SPORTS DAILY"
	n_mast.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(n_mast, "title_pixel", 8)
	n_mast.add_theme_color_override("font_color", Color("#1C1917"))
	mast_row.add_child(n_mast)

	var n_tag: Label = Label.new()
	n_tag.text = "MATCH REPORT"
	ThemePreset.apply_font_token(n_tag, "stat", 7)
	n_tag.add_theme_color_override("font_color", Color("#B91C1C"))
	mast_row.add_child(n_tag)

	var r_top_thick: ColorRect = ColorRect.new()
	r_top_thick.color = Color("#1C1917")
	r_top_thick.custom_minimum_size = Vector2(0.0, 2.0)
	r_root_v.add_child(r_top_thick)

	var r_top_thin: ColorRect = ColorRect.new()
	r_top_thin.color = Color("#57534E")
	r_top_thin.custom_minimum_size = Vector2(0.0, 1.0)
	r_root_v.add_child(r_top_thin)

	var r_scroll: ScrollContainer = ScrollContainer.new()
	r_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	r_root_v.add_child(r_scroll)

	var rv: VBoxContainer = VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 4)
	r_scroll.add_child(rv)

	var clip_top: HBoxContainer = HBoxContainer.new()
	clip_top.add_theme_constant_override("separation", 6)
	rv.add_child(clip_top)

	var photo_frame: PanelContainer = PanelContainer.new()
	var pf_sb: StyleBoxFlat = StyleBoxFlat.new()
	pf_sb.bg_color = Color("#EAE2CE")
	pf_sb.border_color = Color("#1C1917")
	pf_sb.set_border_width_all(1)
	pf_sb.content_margin_left = 2.0
	pf_sb.content_margin_right = 2.0
	pf_sb.content_margin_top = 2.0
	pf_sb.content_margin_bottom = 2.0
	photo_frame.add_theme_stylebox_override("panel", pf_sb)
	clip_top.add_child(photo_frame)

	_news_mvp_photo = SdPortrait.new(34.0)
	photo_frame.add_child(_news_mvp_photo)

	var clip_hv: VBoxContainer = VBoxContainer.new()
	clip_hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_hv.add_theme_constant_override("separation", 1)
	clip_top.add_child(clip_hv)

	_news_head_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_news_head_lbl, "heading", 9)
	_news_head_lbl.add_theme_color_override("font_color", Color("#1C1917"))
	clip_hv.add_child(_news_head_lbl)

	ThemePreset.apply_font_token(_news_byline_lbl, "caption", 7)
	_news_byline_lbl.add_theme_color_override("font_color", Color("#57534E"))
	clip_hv.add_child(_news_byline_lbl)

	_news_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_news_lbl, "body", 8)
	_news_lbl.add_theme_color_override("font_color", Color("#292524"))
	rv.add_child(_news_lbl)

	# 감독 기자회견 발언 인용 박스
	_news_quote_box.visible = false
	var q_sb: StyleBoxFlat = StyleBoxFlat.new()
	q_sb.bg_color = Color("#EFE6D0")
	q_sb.border_color = Color("#B45309")
	q_sb.border_width_left = 3
	q_sb.border_width_top = 1
	q_sb.border_width_right = 1
	q_sb.border_width_bottom = 1
	q_sb.content_margin_left = 6.0
	q_sb.content_margin_right = 5.0
	q_sb.content_margin_top = 3.0
	q_sb.content_margin_bottom = 3.0
	_news_quote_box.add_theme_stylebox_override("panel", q_sb)
	rv.add_child(_news_quote_box)

	_news_quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_news_quote_lbl, "body", 7)
	_news_quote_lbl.add_theme_color_override("font_color", Color("#78350F"))
	_news_quote_box.add_child(_news_quote_lbl)

	var r_mid: ColorRect = ColorRect.new()
	r_mid.color = Color("#A8A29E")
	r_mid.custom_minimum_size = Vector2(0.0, 1.0)
	rv.add_child(r_mid)

	_ai_matches_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ai_matches_lbl.add_theme_font_override("font", ThemePreset.create_stat_font(false))
	_ai_matches_lbl.add_theme_font_size_override("font_size", 7)
	_ai_matches_lbl.add_theme_color_override("font_color", Color("#44403C"))
	rv.add_child(_ai_matches_lbl)

	# ── 탭 2: 박스스코어 & MVP 패널 (y: 90..312) ──
	_box_panel.position = Vector2(8, 90)
	_box_panel.size = Vector2(624, 222)
	_box_panel.visible = false
	_box_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	stage.add_child(_box_panel)

	var bv: VBoxContainer = VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	_box_panel.add_child(bv)

	var mvp_card: PanelContainer = PanelContainer.new()
	mvp_card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(true, Color("#EFF6FF"), Color("#38BDF8")))
	bv.add_child(mvp_card)

	var mvp_row: HBoxContainer = HBoxContainer.new()
	mvp_row.add_theme_constant_override("separation", 8)
	mvp_card.add_child(mvp_row)

	_mvp_portrait = SdPortrait.new(34.0)
	mvp_row.add_child(_mvp_portrait)

	_mvp_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mvp_info_lbl.add_theme_font_override("font", _font_bold)
	_mvp_info_lbl.add_theme_font_size_override("font_size", 9)
	_mvp_info_lbl.add_theme_color_override("font_color", Color("#0F172A"))
	mvp_row.add_child(_mvp_info_lbl)

	var hdr_bar: PanelContainer = PanelContainer.new()
	hdr_bar.add_theme_stylebox_override("panel", ThemePreset.make_ribbon_style(Color("#132038"), Color("#06B6D4")))
	bv.add_child(hdr_bar)

	var hdr_row: HBoxContainer = HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 6)
	hdr_bar.add_child(hdr_row)
	var col_specs: Array[Dictionary] = [
		{"t": "선수", "w": 84.0, "a": HORIZONTAL_ALIGNMENT_LEFT},
		{"t": "포지션", "w": 42.0, "a": HORIZONTAL_ALIGNMENT_CENTER},
		{"t": "득점", "w": 46.0, "a": HORIZONTAL_ALIGNMENT_RIGHT},
		{"t": "공격(성공/시도)", "w": 92.0, "a": HORIZONTAL_ALIGNMENT_CENTER},
		{"t": "리시브(성공/시도)", "w": 92.0, "a": HORIZONTAL_ALIGNMENT_CENTER},
		{"t": "블로킹", "w": 48.0, "a": HORIZONTAL_ALIGNMENT_RIGHT},
		{"t": "서브에이스", "w": 56.0, "a": HORIZONTAL_ALIGNMENT_RIGHT},
		{"t": "성장 XP", "w": 104.0, "a": HORIZONTAL_ALIGNMENT_CENTER}
	]
	for cs in col_specs:
		var hl: Label = Label.new()
		hl.text = str(cs["t"])
		hl.custom_minimum_size = Vector2(float(cs["w"]), 0.0)
		hl.horizontal_alignment = int(cs["a"]) as HorizontalAlignment
		hl.add_theme_font_override("font", _font_bold)
		hl.add_theme_font_size_override("font_size", 8)
		hl.add_theme_color_override("font_color", Color("#F8FAFC"))
		hdr_row.add_child(hl)

	var box_scroll: ScrollContainer = ScrollContainer.new()
	box_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bv.add_child(box_scroll)

	_box_rows_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box_rows_vbox.add_theme_constant_override("separation", 2)
	box_scroll.add_child(_box_rows_vbox)

	_switch_tab("summary")

	# 하단 다음 주차 CTA (y: 318..354)
	_next_btn.position = Vector2(180, 318)
	_next_btn.size = Vector2(280, 36)
	_next_btn.text = "다음 주차 진행 ▶"
	InputHandler.ensure_touch_target(_next_btn, 280.0, 34.0)
	_next_btn.add_theme_font_override("font", _font_bold)
	_next_btn.add_theme_font_size_override("font_size", 11)
	ThemePreset.apply_button_theme(_next_btn, preset, true, true, false)
	_next_btn.pressed.connect(_on_next_week_pressed)
	stage.add_child(_next_btn)

	_confetti = _ConfettiCanvas.new()
	_confetti.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confetti.z_index = 60
	stage.add_child(_confetti)

	# ── Step 1: 경기 직후 공식 기자회견 모달 (z_index = 72) ──
	_press_modal.set_anchors_preset(Control.PRESET_CENTER)
	_press_modal.offset_left = -260.0
	_press_modal.offset_right = 260.0
	_press_modal.offset_top = -136.0
	_press_modal.offset_bottom = 136.0
	_press_modal.visible = false
	_press_modal.z_index = 72
	_press_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_press_modal.add_theme_stylebox_override("panel", ThemePreset.make_flush_modal_style(Color("#F8FAFC"), Color("#1E3A5F")))
	ThemePreset.attach_modal_dimmer(_press_modal, 0.78)
	stage.add_child(_press_modal)

	var p_root: VBoxContainer = VBoxContainer.new()
	p_root.add_theme_constant_override("separation", 0)
	_press_modal.add_child(p_root)

	var p_hdr: PanelContainer = PanelContainer.new()
	p_hdr.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#F97316"), true))
	p_root.add_child(p_hdr)

	var p_hdr_row: HBoxContainer = HBoxContainer.new()
	p_hdr_row.add_theme_constant_override("separation", 6)
	p_hdr.add_child(p_hdr_row)

	var p_live_lbl: Label = Label.new()
	p_live_lbl.text = "LIVE PRESS CONFERENCE // 경기 후 공식 기자회견"
	p_live_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(p_live_lbl, "heading", 10)
	p_live_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	p_hdr_row.add_child(p_live_lbl)

	_press_step_lbl.text = "Q 1 / 2"
	ThemePreset.apply_font_token(_press_step_lbl, "stat", 9)
	_press_step_lbl.add_theme_color_override("font_color", Color("#FACC15"))
	p_hdr_row.add_child(_press_step_lbl)

	_press_skip_btn.text = "건너뛰기"
	InputHandler.ensure_touch_target(_press_skip_btn, 66.0, 22.0)
	_press_skip_btn.add_theme_font_override("font", _font_bold)
	_press_skip_btn.add_theme_font_size_override("font_size", 8)
	ThemePreset.apply_header_button_theme(_press_skip_btn, preset, false)
	_press_skip_btn.pressed.connect(_skip_press_conference)
	p_hdr_row.add_child(_press_skip_btn)

	var p_body_m: MarginContainer = MarginContainer.new()
	p_body_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_body_m.add_theme_constant_override("margin_left", 12)
	p_body_m.add_theme_constant_override("margin_right", 12)
	p_body_m.add_theme_constant_override("margin_top", 8)
	p_body_m.add_theme_constant_override("margin_bottom", 10)
	p_root.add_child(p_body_m)

	var pv: VBoxContainer = VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	p_body_m.add_child(pv)

	# 기자회견 질문 스테이지 카드 (감독 SD 초상화 + 기자 질문)
	var q_stage: PanelContainer = PanelContainer.new()
	var qs_sb: StyleBoxFlat = ThemePreset.make_subcard_style(false, Color("#FFFFFF"), Color("#CBD5E1"))
	qs_sb.content_margin_left = 8.0
	qs_sb.content_margin_right = 8.0
	qs_sb.content_margin_top = 6.0
	qs_sb.content_margin_bottom = 6.0
	q_stage.add_theme_stylebox_override("panel", qs_sb)
	pv.add_child(q_stage)

	var q_row: HBoxContainer = HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 8)
	q_stage.add_child(q_row)

	_press_mgr_portrait = SdPortrait.new(44.0)
	_press_mgr_portrait.clickable = false
	_press_mgr_portrait.configure_coach({"id": "team_manager", "name": "감독"}, "head")
	q_row.add_child(_press_mgr_portrait)

	var q_text_v: VBoxContainer = VBoxContainer.new()
	q_text_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_text_v.add_theme_constant_override("separation", 3)
	q_row.add_child(q_text_v)

	_press_reporter_lbl.text = "박지훈 배구전문기자 · RALLY SPORTS DAILY"
	ThemePreset.apply_font_token(_press_reporter_lbl, "caption", 8)
	_press_reporter_lbl.add_theme_color_override("font_color", Color("#C2410C"))
	q_text_v.add_child(_press_reporter_lbl)

	_press_question_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_press_question_lbl, "heading", 9)
	_press_question_lbl.add_theme_color_override("font_color", Color("#0F172A"))
	q_text_v.add_child(_press_question_lbl)

	_press_feedback_lbl.visible = false
	ThemePreset.apply_font_token(_press_feedback_lbl, "section", 8)
	_press_feedback_lbl.add_theme_color_override("font_color", Color("#15803D"))
	pv.add_child(_press_feedback_lbl)

	_press_choices_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_press_choices_vbox.add_theme_constant_override("separation", 5)
	pv.add_child(_press_choices_vbox)

	# ── 경기 후 팀 이벤트 모달 (Step 3, 기자회견 종료 후 표시) ──
	_event_modal.set_anchors_preset(Control.PRESET_CENTER)
	_event_modal.offset_left = -196.0
	_event_modal.offset_right = 196.0
	_event_modal.offset_top = -144.0
	_event_modal.offset_bottom = 144.0
	_event_modal.visible = false
	_event_modal.z_index = 66
	_event_modal.add_theme_stylebox_override("panel", ThemePreset.make_flush_modal_style(Color("#F8FAFC"), Color("#1E3A5F")))
	ThemePreset.attach_modal_dimmer(_event_modal, 0.76)
	stage.add_child(_event_modal)

	var ev_root: VBoxContainer = VBoxContainer.new()
	ev_root.add_theme_constant_override("separation", 0)
	_event_modal.add_child(ev_root)

	var ev_hdr: PanelContainer = PanelContainer.new()
	ev_hdr.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#F97316"), true))
	ev_root.add_child(ev_hdr)

	ThemePreset.apply_font_token(_event_title_lbl, "heading", 10)
	_event_title_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	ev_hdr.add_child(_event_title_lbl)

	var ev_m: MarginContainer = MarginContainer.new()
	ev_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ev_m.add_theme_constant_override("margin_left", 12)
	ev_m.add_theme_constant_override("margin_right", 12)
	ev_m.add_theme_constant_override("margin_top", 8)
	ev_m.add_theme_constant_override("margin_bottom", 10)
	ev_root.add_child(ev_m)

	var ev: VBoxContainer = VBoxContainer.new()
	ev.add_theme_constant_override("separation", 6)
	ev_m.add_child(ev)

	ev.add_child(_event_diorama)

	var ev_desc_card: PanelContainer = PanelContainer.new()
	ev_desc_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ev_desc_card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(false, Color("#FFFFFF"), Color("#E2E8F0")))
	ev.add_child(ev_desc_card)

	_event_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_event_desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(_event_desc_lbl, "body", 9)
	_event_desc_lbl.add_theme_color_override("font_color", Color("#1E293B"))
	ev_desc_card.add_child(_event_desc_lbl)

	_event_choices_vbox.add_theme_constant_override("separation", 5)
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

	_pending_post_event = {}
	if not bool(last_res.get("settled", false)):
		sim.accumulate_match_stats(state, last_res)
		if bool(last_res.get("is_playoff", false)):
			sim.record_playoff_player_result(state, bool(last_res.get("player_won", false)), int(last_res.get("player_sets", 0)), int(last_res.get("opp_sets", 0)))
			last_res["settled"] = true
			gs.set("last_match_result", last_res)
			gs.call("save_current")
		else:
			_settlement = sim.settle_week_matches_and_finances(state, last_res)
			last_res["settled"] = true
			gs.set("last_match_result", last_res)
			gs.call("advance_ux_step", 2)
			gs.call("advance_ux_step", 3)

			var post_evt: Dictionary = sim.roll_season_event(state, 3, bool(last_res.get("was_five_set", false)), false)
			if not post_evt.is_empty():
				_pending_post_event = post_evt

	_last_match_res = last_res
	if bool(last_res.get("is_playoff", false)):
		_next_btn.text = "포스트시즌 브래킷 & 결산으로 ▶"
	else:
		_next_btn.text = "다음 주차 진행 ▶"

	_render_boxscore_tab(last_res, str(club.get("club_name", "와일드카드 VC")))

	# 상단 결과 배너 렌더링
	var won: bool = bool(last_res.get("player_won", false))
	var p_sets: int = int(last_res.get("player_sets", last_res.get("home_sets", 0)))
	var o_sets: int = int(last_res.get("opp_sets", last_res.get("away_sets", 0)))
	var opp_name: String = str(last_res.get("opp_name", "상대 구단"))
	_result_banner_lbl.text = "%s!  %s  %d : %d  %s" % [
		"VICTORY (승리)" if won else "DEFEAT (패배)",
		str(club.get("club_name", "와일드카드 VC")),
		p_sets,
		o_sets,
		opp_name
	]
	_result_banner_lbl.add_theme_color_override("font_color", Color("#4ADE80") if won else Color("#F87171"))
	if won and _confetti != null:
		_confetti.start_confetti()
	if won:
		var snd_pm: Object = get_node_or_null("/root/SoundManager")
		if snd_pm != null and snd_pm.has_method("play_cheer"):
			snd_pm.call("play_cheer")

	var set_parts: Array[String] = []
	for sh_var in (last_res.get("set_history", []) as Array):
		var sh: Dictionary = sh_var as Dictionary
		set_parts.append("%d세트(%d:%d)" % [int(sh.get("set_num", 1)), int(sh.get("home_score", 0)), int(sh.get("away_score", 0))])
	_set_scores_lbl.text = "세트별 스코어: %s" % (" | ".join(set_parts) if not set_parts.is_empty() else "경기 완료")

	# 코치진 경기분석지 + 재정 정산 + 스포츠 신문 렌더링
	_analysis_data = NewsService.build_postmatch_analysis(state, last_res)
	_press_data = NewsService.generate_postmatch_press_conference(state, last_res, _analysis_data)
	_render_analysis_and_finance(state)
	_render_newspaper_column(state, last_res)

	if not bool(last_res.get("is_playoff", false)) and int((state.get("save_meta", {}) as Dictionary).get("week", 1)) >= SeasonSimulator.REGULAR_SEASON_WEEKS:
		_next_btn.text = "정규시즌 종료 — 포스트시즌 & 결산으로 ▶"

	# 1단계: 경기 직후 기자회견 자동 개시 (스킵 가능)
	if not bool(last_res.get("press_done", false)):
		_open_press_conference()
	else:
		_press_reopen_btn.visible = not bool(last_res.get("press_answered", false))
		_maybe_open_pending_event()


func _render_analysis_and_finance(state: Dictionary) -> void:
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var h_st: Dictionary = _analysis_data.get("home_stats", {}) as Dictionary
	var a_st: Dictionary = _analysis_data.get("away_stats", {}) as Dictionary

	# 1) 실제 팀 기록 5지표 카드
	ThemePreset.clear_children(_analysis_stats_row)
	var metric_specs: Array[Dictionary] = [
		{"title": "공격성공률", "hv": int(h_st.get("atk_pct", 0)), "av": int(a_st.get("atk_pct", 0)), "suf": "%", "lower_better": false},
		{"title": "리시브", "hv": int(h_st.get("rcv_pct", 0)), "av": int(a_st.get("rcv_pct", 0)), "suf": "%", "lower_better": false},
		{"title": "블로킹", "hv": int(h_st.get("blk", 0)), "av": int(a_st.get("blk", 0)), "suf": "", "lower_better": false},
		{"title": "에이스", "hv": int(h_st.get("srv_ace", 0)), "av": int(a_st.get("srv_ace", 0)), "suf": "", "lower_better": false},
		{"title": "팀 범실", "hv": int(h_st.get("total_err", 0)), "av": int(a_st.get("total_err", 0)), "suf": "", "lower_better": true}
	]
	for ms in metric_specs:
		var hv: int = int(ms["hv"])
		var av: int = int(ms["av"])
		var lower_b: bool = bool(ms["lower_better"])
		var good: bool = (hv <= av) if lower_b else (hv >= av)

		var chip: PanelContainer = PanelContainer.new()
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var csb: StyleBoxFlat = StyleBoxFlat.new()
		csb.bg_color = Color("#EFF6FF") if good else Color("#FFF1F2")
		csb.border_color = Color("#38BDF8") if good else Color("#FB7185")
		csb.set_border_width_all(1)
		csb.set_corner_radius_all(2)
		csb.content_margin_left = 3.0
		csb.content_margin_right = 3.0
		csb.content_margin_top = 3.0
		csb.content_margin_bottom = 3.0
		chip.add_theme_stylebox_override("panel", csb)
		_analysis_stats_row.add_child(chip)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 1)
		chip.add_child(cv)

		var tl: Label = Label.new()
		tl.text = str(ms["title"])
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ThemePreset.apply_font_token(tl, "caption", 7)
		tl.add_theme_color_override("font_color", Color("#475569"))
		cv.add_child(tl)

		var vl: Label = Label.new()
		var suf: String = str(ms["suf"])
		vl.text = "%d%s" % [hv, suf]
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vl.add_theme_font_override("font", ThemePreset.create_stat_font(true))
		vl.add_theme_font_size_override("font_size", 9)
		vl.add_theme_color_override("font_color", Color("#0369A1") if good else Color("#BE123C"))
		cv.add_child(vl)

		var al: Label = Label.new()
		al.text = "상대 %d%s" % [av, suf]
		al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		al.add_theme_font_override("font", ThemePreset.create_stat_font(false))
		al.add_theme_font_size_override("font_size", 7)
		al.add_theme_color_override("font_color", Color("#64748B"))
		cv.add_child(al)

	# 2) 강점 / 약점 / 추천 훈련
	var str_lines: Array[String] = []
	for s_var in (_analysis_data.get("strengths", []) as Array):
		str_lines.append("• " + str(s_var))
	_strengths_lbl.text = "\n".join(str_lines)

	var wk_lines: Array[String] = []
	for w_var in (_analysis_data.get("weaknesses", []) as Array):
		wk_lines.append("• " + str(w_var))
	_weaknesses_lbl.text = "\n".join(wk_lines)

	_rec_train_lbl.text = "▶ %s" % str(_analysis_data.get("recommendation", "추천 훈련: 다음 경기 대비 맞춤 훈련 진행"))

	# 3) 코치진 캐릭터 + 코멘트 카드
	ThemePreset.clear_children(_coaches_vbox)
	var role_accent: Dictionary = {
		"head": Color("#1E3A8A"),
		"offense": Color("#EA580C"),
		"defense": Color("#0D9488"),
		"fitness": Color("#7C3AED")
	}
	for c_var in (_analysis_data.get("coaches", []) as Array):
		var c: Dictionary = c_var as Dictionary
		var role_k: String = str(c.get("role", "head"))
		var accent_c: Color = role_accent.get(role_k, Color("#1E3A8A")) as Color

		var card: PanelContainer = PanelContainer.new()
		var c_sb: StyleBoxFlat = ThemePreset.make_subcard_style(false, Color("#F8FAFC"), Color("#E2E8F0"))
		c_sb.content_margin_left = 6.0
		c_sb.content_margin_right = 6.0
		c_sb.content_margin_top = 4.0
		c_sb.content_margin_bottom = 4.0
		card.add_theme_stylebox_override("panel", c_sb)
		_coaches_vbox.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		var port: SdPortrait = SdPortrait.new(28.0)
		port.clickable = false
		port.configure_coach(c.get("coach_data", {}) as Dictionary, role_k)
		row.add_child(port)

		var tv: VBoxContainer = VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 1)
		row.add_child(tv)

		var name_l: Label = Label.new()
		var r_lbl: String = str(c.get("role_label", "코치"))
		var c_name: String = str(c.get("name", "코치"))
		name_l.text = "[%s] %s" % [r_lbl, c_name] if c_name != r_lbl else "[%s]" % r_lbl
		ThemePreset.apply_font_token(name_l, "section", 8)
		name_l.add_theme_color_override("font_color", accent_c)
		tv.add_child(name_l)

		var line_l: Label = Label.new()
		line_l.text = str(c.get("line", ""))
		line_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemePreset.apply_font_token(line_l, "body", 7)
		line_l.add_theme_color_override("font_color", Color("#1E293B"))
		tv.add_child(line_l)

	# 4) 재정 정산
	if not _settlement.is_empty():
		_finance_lbl.text = "수당 +%d만 | 주급 -%d만 | 순손익 %+d만\n보유 자금 %d만 원 · 구단주 신뢰도 %d" % [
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
		_finance_lbl.text = "보유 자금 %d만 원 · 구단주 신뢰도 %d" % [
			int(club.get("funds", 0)),
			int(club.get("owner_trust", 75))
		]


func _render_newspaper_column(state: Dictionary, last_res: Dictionary) -> void:
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var post_article: Dictionary = NewsService.generate_postmatch_article(state, last_res)
	_news_head_lbl.text = str(post_article.get("headline", ""))
	_news_byline_lbl.text = "%s · %s" % [
		str(post_article.get("badge", "경기 리포트")),
		str(post_article.get("byline", "박지훈 배구전문기자"))
	]
	_news_lbl.text = str(post_article.get("lead_body", ""))

	var quote_str: String = str(post_article.get("director_quote", last_res.get("director_quote", "")))
	if quote_str != "":
		_news_quote_box.visible = true
		_news_quote_lbl.text = "■ 감독 기자회견 발언\n\"%s\"" % quote_str
	else:
		_news_quote_box.visible = false

	if _news_mvp_photo != null:
		var mvp_pd: Dictionary = post_article.get("photo_player", {}) as Dictionary
		if mvp_pd.is_empty():
			mvp_pd = (last_res.get("mvp_player", {}) as Dictionary).get("player_data", {}) as Dictionary
		if mvp_pd.is_empty():
			var hp: Dictionary = (state.get("roster_management", {}) as Dictionary).get("players", {}) as Dictionary
			if not hp.is_empty():
				mvp_pd = hp.values()[0] as Dictionary
		if not mvp_pd.is_empty():
			_news_mvp_photo.configure_player(mvp_pd, false, "idle")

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


func _open_press_conference() -> void:
	var qs: Array = _press_data.get("questions", []) as Array
	if qs.is_empty():
		_finish_press_conference(false)
		return
	_press_q_idx = 0
	_press_quotes.clear()
	_press_feedbacks.clear()
	_press_feedback_lbl.visible = false
	_press_modal.visible = true
	_next_btn.disabled = true
	_render_press_question()


func _render_press_question() -> void:
	var qs: Array = _press_data.get("questions", []) as Array
	if _press_q_idx >= qs.size():
		_finish_press_conference(true)
		return
	var q: Dictionary = qs[_press_q_idx] as Dictionary
	_press_step_lbl.text = "Q %d / %d" % [_press_q_idx + 1, qs.size()]
	_press_reporter_lbl.text = str(q.get("reporter", "스포츠부 기자"))
	_press_question_lbl.text = str(q.get("question", ""))

	ThemePreset.clear_children(_press_choices_vbox)
	var choices: Array = q.get("choices", []) as Array
	for i in range(choices.size()):
		var ch: Dictionary = choices[i] as Dictionary
		var btn: Button = Button.new()
		btn.text = str(ch.get("label", "답변"))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		InputHandler.ensure_touch_target(btn, 476.0, 28.0)
		btn.add_theme_font_override("font", _font_bold)
		btn.add_theme_font_size_override("font_size", 8)
		ThemePreset.apply_button_theme(btn, preset, i == 0, true, false)
		var picked: Dictionary = ch
		btn.pressed.connect(func() -> void: _on_press_choice_selected(picked))
		_press_choices_vbox.add_child(btn)


func _on_press_choice_selected(choice: Dictionary) -> void:
	var sm: Object = get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.call("play_click")
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var res: Dictionary = NewsService.apply_press_conference_choice(state, choice)
	var fb: String = str(res.get("feedback", ""))
	var q_txt: String = str(res.get("quote", ""))
	if q_txt != "":
		_press_quotes.append(q_txt)
	if fb != "":
		_press_feedbacks.append(fb)
		_press_feedback_lbl.text = "✓ 직전 답변 반영: %s" % fb
		_press_feedback_lbl.visible = true

	_press_q_idx += 1
	var qs: Array = _press_data.get("questions", []) as Array
	if _press_q_idx >= qs.size():
		_finish_press_conference(true)
	else:
		_render_press_question()


func _skip_press_conference() -> void:
	var sm: Object = get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.call("play_click")
	_finish_press_conference(not _press_quotes.is_empty())


func _finish_press_conference(answered_any: bool) -> void:
	_press_modal.visible = false
	_next_btn.disabled = _event_modal.visible
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null:
		var state: Dictionary = gs.get("current_state") as Dictionary
		_last_match_res["press_done"] = true
		_last_match_res["press_answered"] = answered_any
		if not _press_quotes.is_empty():
			var final_quote: String = _press_quotes[0]
			var joined_fb: String = " / ".join(_press_feedbacks)
			_last_match_res["director_quote"] = final_quote
			NewsService.set_postmatch_director_quote(state, _last_match_res, final_quote, joined_fb)
		gs.set("last_match_result", _last_match_res)
		gs.call("save_current")
		_render_analysis_and_finance(state)
		_render_newspaper_column(state, _last_match_res)
	_press_reopen_btn.visible = not answered_any
	_maybe_open_pending_event()


func _maybe_open_pending_event() -> void:
	if not _pending_post_event.is_empty():
		var evt: Dictionary = _pending_post_event
		_pending_post_event = {}
		_show_post_event_modal(evt)


func _show_post_event_modal(evt: Dictionary) -> void:
	_event_title_lbl.text = "[경기 후 팀 이벤트] %s" % str(evt.get("title", ""))
	_event_desc_lbl.text = str(evt.get("description", ""))
	ThemePreset.clear_children(_event_choices_vbox)

	var gs: Object = get_node_or_null("/root/GameState")
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	var state: Dictionary = gs.get("current_state") as Dictionary
	_event_diorama.configure(evt, state)
	var choices: Array = evt.get("choices", []) as Array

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
			_next_btn.disabled = _press_modal.visible
			_render_analysis_and_finance(state)
		)
		_event_choices_vbox.add_child(btn)

	_event_modal.visible = true
	_next_btn.disabled = true


func _on_next_week_pressed() -> void:
	if _press_modal.visible or _event_modal.visible:
		return
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	gs.set("last_match_result", {})

	var adv_res: Dictionary = {"season_ended": false}
	if bool(_last_match_res.get("is_playoff", false)):
		gs.call("save_current")
		get_tree().change_scene_to_file("res://ui/Views/SeasonEndView.tscn")
		return

	adv_res = sim.advance_to_next_week(state)
	if bool(adv_res.get("season_ended", false)):
		gs.call("save_current")
		get_tree().change_scene_to_file("res://ui/Views/SeasonEndView.tscn")
	else:
		gs.call("advance_ux_step", 4)
		get_tree().change_scene_to_file("res://ui/Views/HubView.tscn")


func _switch_tab(tab_key: String) -> void:
	_active_tab = tab_key
	_summary_cols.visible = (tab_key == "summary")
	_box_panel.visible = (tab_key == "boxscore")
	ThemePreset.apply_segment_button_theme(_tab_summary_btn, preset, tab_key == "summary", Color("#0284C7"), false)
	ThemePreset.apply_segment_button_theme(_tab_box_btn, preset, tab_key == "boxscore", Color("#0284C7"), false)


func _render_boxscore_tab(last_res: Dictionary, home_name: String) -> void:
	_growth_report_by_id.clear()
	for rep_var in (last_res.get("growth_report_home", []) as Array):
		var rep: Dictionary = rep_var as Dictionary
		_growth_report_by_id[str(rep.get("id", ""))] = rep
	var mvp: Dictionary = last_res.get("mvp_player", {}) as Dictionary
	if mvp.is_empty():
		_mvp_info_lbl.text = "MATCH MVP: 경기 데이터 집계 중"
	else:
		var m_pd: Dictionary = mvp.get("player_data", {}) as Dictionary
		if _mvp_portrait != null and not m_pd.is_empty():
			_mvp_portrait.configure_player(m_pd, bool(mvp.get("is_away", false)), "idle")
		_mvp_info_lbl.text = "★ MATCH MVP — [%s] %s (%s)\n득점 %d점 | 공격성공률 %d%% | 블로킹 %d | 서브에이스 %d" % [
			str(mvp.get("pos", "OH")),
			str(mvp.get("name", "-")),
			str(last_res.get("opp_name", "상대")) if bool(mvp.get("is_away", false)) else home_name,
			int(mvp.get("pts", 0)),
			int(mvp.get("atk_pct", 0)),
			int(mvp.get("blk", 0)),
			int(mvp.get("srv_ace", 0))
		]
		var gb: Dictionary = last_res.get("growth_bonus_player", {}) as Dictionary
		if not gb.is_empty():
			var gb_parts: Array[String] = []
			if bool(gb.get("tactic_achieved", false)):
				gb_parts.append("전술 달성 보너스 +%d XP" % int(GrowthSystem.BONUS_XP.get("tactic", 35)))
			if int(gb.get("weakness_count", 0)) > 0:
				gb_parts.append("약점 공략 %d세트 보너스 +%d XP" % [int(gb.get("weakness_count", 0)), int(gb.get("weakness_count", 0)) * int(GrowthSystem.BONUS_XP.get("weakness", 25))])
			if not gb_parts.is_empty():
				_mvp_info_lbl.text += "\n🎯 " + " · ".join(gb_parts)

	for c in _box_rows_vbox.get_children():
		c.queue_free()
	var rows: Array = last_res.get("boxscore_home", []) as Array
	if rows.is_empty():
		var empty_l: Label = Label.new()
		empty_l.text = "출전 선수 개인 기록 데이터가 없습니다."
		empty_l.add_theme_font_override("font", _font_reg)
		empty_l.add_theme_font_size_override("font_size", 9)
		empty_l.add_theme_color_override("font_color", Color("#64748B"))
		_box_rows_vbox.add_child(empty_l)
		return
	for idx in range(rows.size()):
		var r: Dictionary = rows[idx] as Dictionary
		var row_p: PanelContainer = PanelContainer.new()
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		var gr_rep: Dictionary = _growth_report_by_id.get(str(r.get("id", "")), {}) as Dictionary
		var leveled: bool = int(gr_rep.get("levels_up", 0)) > 0
		sb.bg_color = Color("#FEF3C7") if leveled else (Color("#F1F5F9") if (idx % 2 == 1) else Color("#FFFFFF"))
		if leveled:
			sb.border_color = Color("#F59E0B")
			sb.set_border_width_all(1)
		sb.content_margin_left = 6.0
		sb.content_margin_right = 6.0
		sb.content_margin_top = 2.0
		sb.content_margin_bottom = 2.0
		row_p.add_theme_stylebox_override("panel", sb)
		_box_rows_vbox.add_child(row_p)

		var row_h: HBoxContainer = HBoxContainer.new()
		row_h.add_theme_constant_override("separation", 6)
		row_p.add_child(row_h)

		var atk_str: String = "%d%% (%d/%d)" % [int(r.get("atk_pct", 0)), int(r.get("atk_kill", 0)), int(r.get("atk_att", 0))] if int(r.get("atk_att", 0)) > 0 else "-"
		var rcv_str: String = "%d%% (%d/%d)" % [int(r.get("rcv_pct", 0)), int(r.get("rcv_good", 0)), int(r.get("rcv_att", 0))] if int(r.get("rcv_att", 0)) > 0 else "-"
		var cells: Array[Dictionary] = [
			{"t": str(r.get("name", "")), "w": 84.0, "a": HORIZONTAL_ALIGNMENT_LEFT, "bold": true},
			{"t": str(r.get("pos", "OH")), "w": 42.0, "a": HORIZONTAL_ALIGNMENT_CENTER, "bold": false},
			{"t": "%d점" % int(r.get("pts", 0)), "w": 46.0, "a": HORIZONTAL_ALIGNMENT_RIGHT, "bold": true},
			{"t": atk_str, "w": 92.0, "a": HORIZONTAL_ALIGNMENT_CENTER, "bold": false},
			{"t": rcv_str, "w": 92.0, "a": HORIZONTAL_ALIGNMENT_CENTER, "bold": false},
			{"t": "%d개" % int(r.get("blk", 0)), "w": 48.0, "a": HORIZONTAL_ALIGNMENT_RIGHT, "bold": false},
			{"t": "%d개" % int(r.get("srv_ace", 0)), "w": 56.0, "a": HORIZONTAL_ALIGNMENT_RIGHT, "bold": false}
		]
		for cell in cells:
			var cl: Label = Label.new()
			cl.text = str(cell["t"])
			cl.custom_minimum_size = Vector2(float(cell["w"]), 0.0)
			cl.horizontal_alignment = int(cell["a"]) as HorizontalAlignment
			cl.clip_text = true
			cl.add_theme_font_override("font", ThemePreset.create_stat_font(bool(cell["bold"])))
			cl.add_theme_font_size_override("font_size", 8)
			cl.add_theme_color_override("font_color", Color("#0F172A"))
			row_h.add_child(cl)
		row_h.add_child(_make_growth_cell(r, gr_rep))


## 박스스코어 성장 XP 셀: 게이지 + 획득 XP/레벨 (레벨업 시 강조)
func _make_growth_cell(r: Dictionary, rep: Dictionary) -> Control:
	var cell: HBoxContainer = HBoxContainer.new()
	cell.custom_minimum_size = Vector2(104.0, 0.0)
	cell.add_theme_constant_override("separation", 4)
	var pd: Dictionary = r.get("player_data", {}) as Dictionary
	var gr: Dictionary = pd.get("growth", {}) as Dictionary
	var xp_cur: int = int(rep.get("xp", gr.get("xp", 0)))
	var xp_max: int = maxi(1, int(rep.get("xp_per_level", GrowthSystem.XP_PER_LEVEL)))
	var level: int = int(rep.get("level", gr.get("level", 1)))
	var gained: int = int(rep.get("xp_gained", 0))
	var leveled: bool = int(rep.get("levels_up", 0)) > 0
	var bar: ProgressBar = ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = float(xp_max)
	bar.value = clampf(float(xp_cur), 0.0, float(xp_max))
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(44.0, 8.0)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Color("#F59E0B") if leveled else Color("#06B6D4")
	fill.set_corner_radius_all(3)
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color("#E2E8F0")
	bg.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	cell.add_child(bar)
	var lbl: Label = Label.new()
	if leveled:
		lbl.text = "Lv%d ⬆ +%d" % [level, gained]
	elif gained > 0:
		lbl.text = "Lv%d +%d" % [level, gained]
	else:
		lbl.text = "Lv%d" % level
	lbl.clip_text = true
	lbl.add_theme_font_override("font", ThemePreset.create_stat_font(leveled))
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", Color("#B45309") if leveled else Color("#0369A1"))
	cell.add_child(lbl)
	return cell


func _style_button(btn: Button, is_active: bool) -> void:
	ThemePreset.apply_button_theme(btn, preset, is_active, false, false)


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
