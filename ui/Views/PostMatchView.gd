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
var _news_head_lbl: Label = Label.new()
var _news_byline_lbl: Label = Label.new()
var _news_mvp_photo: SdPortrait = null
var _ai_matches_lbl: Label = Label.new()
var _next_btn: Button = Button.new()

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

	# 탭 전환 바 (y: 72..92)
	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.position = Vector2(8, 72)
	tab_row.size = Vector2(624, 22)
	tab_row.add_theme_constant_override("separation", 6)
	stage.add_child(tab_row)

	_tab_summary_btn.text = "경기 요약 & 정산"
	_tab_box_btn.text = "박스스코어 & 경기 MVP"
	for tb in [_tab_summary_btn, _tab_box_btn]:
		InputHandler.ensure_touch_target(tb, 160.0, 22.0)
		tb.add_theme_font_size_override("font_size", 9)
		tab_row.add_child(tb)
	_tab_summary_btn.pressed.connect(func() -> void: _switch_tab("summary"))
	_tab_box_btn.pressed.connect(func() -> void: _switch_tab("boxscore"))

	# 본문 2컬럼 (y: 96..308)
	_summary_cols.position = Vector2(8, 96)
	_summary_cols.size = Vector2(624, 212)
	_summary_cols.add_theme_constant_override("separation", 8)
	stage.add_child(_summary_cols)
	var cols: HBoxContainer = _summary_cols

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
	f_title.text = "구단 재정 및 주급 정산"
	f_title.add_theme_font_override("font", _font_bold)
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

	# 우측: 정통 신문 스크랩 카드 (경기 후 3줄 스포츠 기사 + 타 구장 3경기 결과)
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var clip_sb: StyleBoxFlat = StyleBoxFlat.new()
	clip_sb.bg_color = Color("#F5EFE0")
	clip_sb.border_color = Color("#1C1917")
	clip_sb.set_border_width_all(2)
	clip_sb.set_corner_radius_all(2)
	clip_sb.content_margin_left = 8.0
	clip_sb.content_margin_right = 8.0
	clip_sb.content_margin_top = 6.0
	clip_sb.content_margin_bottom = 6.0
	right_panel.add_theme_stylebox_override("panel", clip_sb)
	cols.add_child(right_panel)

	var rv: VBoxContainer = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 3)
	right_panel.add_child(rv)

	var mast_row: HBoxContainer = HBoxContainer.new()
	mast_row.add_theme_constant_override("separation", 4)
	rv.add_child(mast_row)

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
	rv.add_child(r_top_thick)

	var r_top_thin: ColorRect = ColorRect.new()
	r_top_thin.color = Color("#57534E")
	r_top_thin.custom_minimum_size = Vector2(0.0, 1.0)
	rv.add_child(r_top_thin)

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

	var r_mid: ColorRect = ColorRect.new()
	r_mid.color = Color("#A8A29E")
	r_mid.custom_minimum_size = Vector2(0.0, 1.0)
	rv.add_child(r_mid)

	_ai_matches_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ai_matches_lbl.add_theme_font_override("font", ThemePreset.create_stat_font(false))
	_ai_matches_lbl.add_theme_font_size_override("font_size", 7)
	_ai_matches_lbl.add_theme_color_override("font_color", Color("#44403C"))
	rv.add_child(_ai_matches_lbl)

	# 박스스코어 & MVP 패널 (y: 96..308)
	_box_panel.position = Vector2(8, 96)
	_box_panel.size = Vector2(624, 212)
	_box_panel.visible = false
	_box_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	stage.add_child(_box_panel)

	var bv: VBoxContainer = VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	_box_panel.add_child(bv)

	var mvp_card: PanelContainer = PanelContainer.new()
	mvp_card.add_theme_stylebox_override("panel", ThemePreset.make_card_style(true, Color("#0284C7")))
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
		{"t": "공격(성공/시도)", "w": 112.0, "a": HORIZONTAL_ALIGNMENT_CENTER},
		{"t": "리시브(성공/시도)", "w": 112.0, "a": HORIZONTAL_ALIGNMENT_CENTER},
		{"t": "블로킹", "w": 56.0, "a": HORIZONTAL_ALIGNMENT_RIGHT},
		{"t": "서브에이스", "w": 64.0, "a": HORIZONTAL_ALIGNMENT_RIGHT}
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

	# 하단 다음 주차 CTA (y: 314..352)
	_next_btn.position = Vector2(180, 314)
	_next_btn.size = Vector2(280, 38)
	_next_btn.text = "다음 주차 진행 ▶"
	InputHandler.ensure_touch_target(_next_btn, 280.0, 34.0)
	_next_btn.add_theme_font_size_override("font_size", 11)
	ThemePreset.apply_button_theme(_next_btn, preset, true, false, true)
	_next_btn.pressed.connect(_on_next_week_pressed)
	stage.add_child(_next_btn)

	# 경기 후 이벤트 모달 (Step 3)
	_event_modal.set_anchors_preset(Control.PRESET_CENTER)
	_event_modal.offset_left = -174.0
	_event_modal.offset_right = 174.0
	_event_modal.offset_top = -112.0
	_event_modal.offset_bottom = 112.0
	_event_modal.visible = false
	_event_modal.z_index = 66
	_event_modal.add_theme_stylebox_override("panel", ThemePreset.make_modal_style(preset, Color("#FFFDF7"), Color("#F97316")))
	ThemePreset.attach_modal_dimmer(_event_modal, 0.76)
	stage.add_child(_event_modal)

	_confetti = _ConfettiCanvas.new()
	_confetti.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confetti.z_index = 60
	stage.add_child(_confetti)

	var ev: VBoxContainer = VBoxContainer.new()
	ev.add_theme_constant_override("separation", 7)
	_event_modal.add_child(ev)

	var ev_hdr: PanelContainer = PanelContainer.new()
	ev_hdr.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#F97316")))
	ev.add_child(ev_hdr)

	ThemePreset.apply_font_token(_event_title_lbl, "heading", 11)
	_event_title_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	ev_hdr.add_child(_event_title_lbl)

	_event_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_event_desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(_event_desc_lbl, "body", 9)
	_event_desc_lbl.add_theme_color_override("font_color", Color("#1E293B"))
	ev.add_child(_event_desc_lbl)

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
				_show_post_event_modal(post_evt)

	_last_match_res = last_res
	if bool(last_res.get("is_playoff", false)):
		_next_btn.text = "포스트시즌 브래킷 & 결산으로 ▶"
	else:
		_next_btn.text = "다음 주차 진행 ▶"
	_render_boxscore_tab(last_res, str(club.get("club_name", "블루 스톰 VC")))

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
	if won:
		var snd_pm: Object = get_node_or_null("/root/SoundManager")
		if snd_pm != null and snd_pm.has_method("play_cheer"):
			snd_pm.call("play_cheer")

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

	# 장면 2: 경기 후 3줄 스포츠 기사 생성 & 신문 스크랩 카드 렌더링
	var post_article: Dictionary = NewsService.generate_postmatch_article(state, last_res)
	_news_head_lbl.text = str(post_article.get("headline", ""))
	_news_byline_lbl.text = "%s · %s" % [
		str(post_article.get("badge", "경기 리포트")),
		str(post_article.get("byline", "박지훈 배구전문기자"))
	]
	_news_lbl.text = str(post_article.get("lead_body", ""))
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

	if not bool(last_res.get("is_playoff", false)) and int((state.get("save_meta", {}) as Dictionary).get("week", 1)) >= SeasonSimulator.REGULAR_SEASON_WEEKS:
		_next_btn.text = "정규시즌 종료 — 포스트시즌 & 결산으로 ▶"


func _show_post_event_modal(evt: Dictionary) -> void:
	_event_title_lbl.text = "[경기 후 팀 이벤트] %s" % str(evt.get("title", ""))
	_event_desc_lbl.text = str(evt.get("description", ""))
	ThemePreset.clear_children(_event_choices_vbox)

	var gs: Object = get_node_or_null("/root/GameState")
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	var state: Dictionary = gs.get("current_state") as Dictionary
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
	ThemePreset.apply_button_theme(_tab_summary_btn, preset, tab_key == "summary")
	ThemePreset.apply_button_theme(_tab_box_btn, preset, tab_key == "boxscore")


func _render_boxscore_tab(last_res: Dictionary, home_name: String) -> void:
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
		sb.bg_color = Color("#F1F5F9") if (idx % 2 == 1) else Color("#FFFFFF")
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
			{"t": atk_str, "w": 112.0, "a": HORIZONTAL_ALIGNMENT_CENTER, "bold": false},
			{"t": rcv_str, "w": 112.0, "a": HORIZONTAL_ALIGNMENT_CENTER, "bold": false},
			{"t": "%d개" % int(r.get("blk", 0)), "w": 56.0, "a": HORIZONTAL_ALIGNMENT_RIGHT, "bold": false},
			{"t": "%d개" % int(r.get("srv_ace", 0)), "w": 64.0, "a": HORIZONTAL_ALIGNMENT_RIGHT, "bold": false}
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
