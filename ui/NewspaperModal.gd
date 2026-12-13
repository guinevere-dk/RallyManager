class_name NewspaperModal
extends PanelContainer

## V-LEAGUE SPORTS DAILY 신문 1면 팝업 · 이적/인터뷰 속보 · 시즌 아카이브 뷰어 (M1.5 폰트 토큰 준수)

signal closed()
signal choice_applied(feedback: String)

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _state_ref: Dictionary = {}
var _issue_data: Dictionary = {}
var _active_tab: String = "issue"

var _masthead_lbl: Label = Label.new()
var _date_lbl: Label = Label.new()
var _tab_issue_btn: Button = Button.new()
var _tab_arch_btn: Button = Button.new()
var _close_btn: Button = Button.new()

var _issue_wrap: VBoxContainer = VBoxContainer.new()
var _headline_lbl: Label = Label.new()
var _lead_body_lbl: Label = Label.new()
var _articles_vbox: VBoxContainer = VBoxContainer.new()
var _right_col_vbox: VBoxContainer = VBoxContainer.new()

var _breaking_wrap: VBoxContainer = VBoxContainer.new()
var _brk_portrait: SdPortrait = null
var _brk_head_lbl: Label = Label.new()
var _brk_body_lbl: Label = Label.new()
var _brk_choices_vbox: VBoxContainer = VBoxContainer.new()
var _brk_fb_lbl: Label = Label.new()

var _archive_scroll: ScrollContainer = ScrollContainer.new()
var _archive_vbox: VBoxContainer = VBoxContainer.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -294.0
	offset_right = 294.0
	offset_top = -162.0
	offset_bottom = 162.0
	visible = false
	z_index = 65
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset, Color("#FFFDF7"), Color("#132038")))

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 5)
	add_child(root_v)

	# 1. 신문 마스트헤드 바
	var hdr: PanelContainer = PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#EA580C")))
	root_v.add_child(hdr)

	var hdr_r: HBoxContainer = HBoxContainer.new()
	hdr_r.add_theme_constant_override("separation", 6)
	hdr.add_child(hdr_r)

	_masthead_lbl.text = "V-LEAGUE SPORTS DAILY"
	_masthead_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(_masthead_lbl, "title_pixel", 12)
	_masthead_lbl.add_theme_color_override("font_color", Color("#FACC15"))
	hdr_r.add_child(_masthead_lbl)

	_date_lbl.text = "SEASON 1 · WEEK 1"
	ThemePreset.apply_font_token(_date_lbl, "stat", 8)
	_date_lbl.add_theme_color_override("font_color", Color("#E0F2FE"))
	hdr_r.add_child(_date_lbl)

	_close_btn.text = "닫기 [X]"
	InputHandler.ensure_touch_target(_close_btn, 64.0, 22.0)
	_close_btn.add_theme_font_size_override("font_size", 8)
	ThemePreset.apply_button_theme(_close_btn, preset, false)
	_close_btn.pressed.connect(close)
	hdr_r.add_child(_close_btn)

	# 2. 탭 바 (이번 주 신문 / 기사 아카이브)
	var tab_r: HBoxContainer = HBoxContainer.new()
	tab_r.add_theme_constant_override("separation", 6)
	root_v.add_child(tab_r)

	_tab_issue_btn.text = "오늘의 스포츠 신문"
	_tab_arch_btn.text = "지난 기사 아카이브"
	for tb in [_tab_issue_btn, _tab_arch_btn]:
		InputHandler.ensure_touch_target(tb, 140.0, 22.0)
		tb.add_theme_font_size_override("font_size", 8)
		tab_r.add_child(tb)
	_tab_issue_btn.pressed.connect(func() -> void: _switch_tab("issue"))
	_tab_arch_btn.pressed.connect(func() -> void: _switch_tab("archive"))

	# 3-A. 주간 신문 1면 컨테이너
	_issue_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_issue_wrap.add_theme_constant_override("separation", 4)
	root_v.add_child(_issue_wrap)

	var lead_card: PanelContainer = PanelContainer.new()
	lead_card.add_theme_stylebox_override("panel", ThemePreset.make_card_style(true, Color("#0284C7")))
	_issue_wrap.add_child(lead_card)

	var lead_v: VBoxContainer = VBoxContainer.new()
	lead_v.add_theme_constant_override("separation", 2)
	lead_card.add_child(lead_v)

	_headline_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_headline_lbl, "heading", 11)
	_headline_lbl.add_theme_color_override("font_color", Color("#0F172A"))
	lead_v.add_child(_headline_lbl)

	_lead_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_lead_body_lbl, "body", 8)
	_lead_body_lbl.add_theme_color_override("font_color", Color("#334155"))
	lead_v.add_child(_lead_body_lbl)

	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 6)
	_issue_wrap.add_child(cols)

	var l_scroll: ScrollContainer = ScrollContainer.new()
	l_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_scroll.size_flags_stretch_ratio = 1.45
	l_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cols.add_child(l_scroll)

	_articles_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_articles_vbox.add_theme_constant_override("separation", 4)
	l_scroll.add_child(_articles_vbox)

	var r_panel: PanelContainer = PanelContainer.new()
	r_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset, Color("#F8FAFC"), Color("#CBD5E1")))
	cols.add_child(r_panel)

	_right_col_vbox.add_theme_constant_override("separation", 3)
	r_panel.add_child(_right_col_vbox)

	# 3-B. 긴급 속보 & 언론 코멘트 컨테이너 (장면 3)
	_breaking_wrap.visible = false
	_breaking_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_breaking_wrap.add_theme_constant_override("separation", 6)
	root_v.add_child(_breaking_wrap)

	var brk_card: PanelContainer = PanelContainer.new()
	brk_card.add_theme_stylebox_override("panel", ThemePreset.make_card_style(true, Color("#EA580C")))
	_breaking_wrap.add_child(brk_card)

	var brk_row: HBoxContainer = HBoxContainer.new()
	brk_row.add_theme_constant_override("separation", 8)
	brk_card.add_child(brk_row)

	_brk_portrait = SdPortrait.new(40.0)
	brk_row.add_child(_brk_portrait)

	var brk_tv: VBoxContainer = VBoxContainer.new()
	brk_tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brk_tv.add_theme_constant_override("separation", 3)
	brk_row.add_child(brk_tv)

	_brk_head_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_brk_head_lbl, "heading", 11)
	_brk_head_lbl.add_theme_color_override("font_color", Color("#9A3412"))
	brk_tv.add_child(_brk_head_lbl)

	_brk_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_brk_body_lbl, "body", 8)
	_brk_body_lbl.add_theme_color_override("font_color", Color("#1E293B"))
	brk_tv.add_child(_brk_body_lbl)

	var brk_q: Label = Label.new()
	brk_q.text = "감독 공식 기자회견 코멘트 선택:"
	ThemePreset.apply_font_token(brk_q, "section", 9)
	brk_q.add_theme_color_override("font_color", Color("#0284C7"))
	_breaking_wrap.add_child(brk_q)

	_brk_choices_vbox.add_theme_constant_override("separation", 4)
	_breaking_wrap.add_child(_brk_choices_vbox)

	ThemePreset.apply_font_token(_brk_fb_lbl, "section", 9)
	_brk_fb_lbl.add_theme_color_override("font_color", Color("#16A34A"))
	_brk_fb_lbl.visible = false
	_breaking_wrap.add_child(_brk_fb_lbl)

	# 3-C. 아카이브 컨테이너
	_archive_scroll.visible = false
	_archive_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_archive_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(_archive_scroll)

	_archive_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_archive_vbox.add_theme_constant_override("separation", 4)
	_archive_scroll.add_child(_archive_vbox)


func close() -> void:
	visible = false
	closed.emit()


func open_issue(issue: Dictionary, state: Dictionary) -> void:
	_issue_data = issue
	_state_ref = state
	_active_tab = "issue"
	_date_lbl.text = str(issue.get("date_tag", "SEASON 1 · WEEK 1"))
	_headline_lbl.text = str(issue.get("headline", "주간 스포츠 헤드라인"))
	_lead_body_lbl.text = str(issue.get("lead_body", ""))
	_tab_issue_btn.visible = true
	_render_articles(issue)
	_render_right_col(issue)
	_switch_tab("issue")
	visible = true


func open_breaking(breaking: Dictionary, state: Dictionary) -> void:
	_issue_data = breaking
	_state_ref = state
	_active_tab = "breaking"
	_date_lbl.text = str(breaking.get("badge", "BREAKING NEWS"))
	var pd: Dictionary = breaking.get("player_data", {}) as Dictionary
	if _brk_portrait != null and not pd.is_empty():
		_brk_portrait.configure_player(pd, false, "idle")
	_brk_head_lbl.text = str(breaking.get("headline", "이적 시장 긴급 속보"))
	_brk_body_lbl.text = str(breaking.get("lead_body", ""))
	_render_breaking_choices(breaking)
	_switch_tab("breaking")
	visible = true


func open_archive(state: Dictionary) -> void:
	_state_ref = state
	_switch_tab("archive")
	visible = true


func _switch_tab(tab_key: String) -> void:
	_active_tab = tab_key
	_issue_wrap.visible = (tab_key == "issue")
	_breaking_wrap.visible = (tab_key == "breaking")
	_archive_scroll.visible = (tab_key == "archive")
	ThemePreset.apply_button_theme(_tab_issue_btn, preset, tab_key == "issue")
	ThemePreset.apply_button_theme(_tab_arch_btn, preset, tab_key == "archive")
	if tab_key == "archive":
		_render_archive()


func _render_articles(issue: Dictionary) -> void:
	for c in _articles_vbox.get_children():
		c.queue_free()
	var arts: Array = issue.get("articles", []) as Array
	for a_var in arts:
		var art: Dictionary = a_var as Dictionary
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var has_iv: bool = art.has("interview")
		card.add_theme_stylebox_override("panel", ThemePreset.make_card_style(has_iv, Color("#F59E0B") if has_iv else Color("#CBD5E1")))
		_articles_vbox.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 2)
		card.add_child(cv)

		var t_lbl: Label = Label.new()
		t_lbl.text = "[%s] %s" % [str(art.get("tag", "뉴스")), str(art.get("title", ""))]
		t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemePreset.apply_font_token(t_lbl, "section", 8)
		t_lbl.add_theme_color_override("font_color", Color("#B45309") if has_iv else Color("#0284C7"))
		cv.add_child(t_lbl)

		var b_lbl: Label = Label.new()
		b_lbl.text = str(art.get("body", ""))
		b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemePreset.apply_font_token(b_lbl, "body", 8)
		b_lbl.add_theme_color_override("font_color", Color("#1E293B"))
		cv.add_child(b_lbl)

		if has_iv:
			var iv: Dictionary = art.get("interview", {}) as Dictionary
			var iv_box: VBoxContainer = VBoxContainer.new()
			iv_box.add_theme_constant_override("separation", 3)
			cv.add_child(iv_box)
			_populate_choice_buttons(iv_box, iv)


func _populate_choice_buttons(box: VBoxContainer, container: Dictionary) -> void:
	for c in box.get_children():
		c.queue_free()
	if bool(container.get("answered", false)):
		var fb: Label = Label.new()
		fb.text = "✓ %s" % str(container.get("answer_feedback", "반영 완료"))
		ThemePreset.apply_font_token(fb, "section", 8)
		fb.add_theme_color_override("font_color", Color("#16A34A"))
		box.add_child(fb)
		return
	var choices: Array = container.get("choices", []) as Array
	for idx in range(choices.size()):
		var ch: Dictionary = choices[idx] as Dictionary
		var btn: Button = Button.new()
		btn.text = str(ch.get("label", "선택"))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		InputHandler.ensure_touch_target(btn, 240.0, 22.0)
		btn.add_theme_font_size_override("font_size", 8)
		ThemePreset.apply_button_theme(btn, preset, false)
		var c_idx: int = idx
		btn.pressed.connect(func() -> void:
			var msg: String = NewsService.apply_news_choice(_state_ref, container, c_idx)
			var gs: Object = get_node_or_null("/root/GameState")
			if gs != null:
				gs.call("save_current")
			choice_applied.emit(msg)
			_populate_choice_buttons(box, container)
		)
		box.add_child(btn)


func _render_breaking_choices(breaking: Dictionary) -> void:
	for c in _brk_choices_vbox.get_children():
		c.queue_free()
	_brk_fb_lbl.visible = bool(breaking.get("answered", false))
	_brk_fb_lbl.text = str(breaking.get("answer_feedback", ""))
	if _brk_fb_lbl.visible:
		return
	var choices: Array = breaking.get("choices", []) as Array
	for idx in range(choices.size()):
		var ch: Dictionary = choices[idx] as Dictionary
		var btn: Button = Button.new()
		btn.text = str(ch.get("label", "선택"))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		InputHandler.ensure_touch_target(btn, 360.0, 24.0)
		btn.add_theme_font_size_override("font_size", 8)
		ThemePreset.apply_button_theme(btn, preset, idx == 0)
		var c_idx: int = idx
		btn.pressed.connect(func() -> void:
			var msg: String = NewsService.apply_news_choice(_state_ref, breaking, c_idx)
			var gs: Object = get_node_or_null("/root/GameState")
			if gs != null:
				gs.call("save_current")
			choice_applied.emit(msg)
			_render_breaking_choices(breaking)
		)
		_brk_choices_vbox.add_child(btn)


func _render_right_col(issue: Dictionary) -> void:
	for c in _right_col_vbox.get_children():
		c.queue_free()
	var st_title: Label = Label.new()
	st_title.text = "상위권 순위표"
	ThemePreset.apply_font_token(st_title, "section", 9)
	st_title.add_theme_color_override("font_color", Color("#0284C7"))
	_right_col_vbox.add_child(st_title)

	for sr_var in (issue.get("mini_standings", []) as Array):
		var sr: Dictionary = sr_var as Dictionary
		var is_h: bool = bool(sr.get("is_home", false))
		var row_l: Label = Label.new()
		row_l.text = "%d위 %-9s %d-%d (%d점)" % [
			int(sr.get("rank", 1)), str(sr.get("name", "")),
			int(sr.get("wins", 0)), int(sr.get("losses", 0)), int(sr.get("points", 0))
		]
		row_l.add_theme_font_override("font", ThemePreset.create_stat_font(is_h))
		row_l.add_theme_font_size_override("font_size", 8)
		row_l.add_theme_color_override("font_color", Color("#0284C7") if is_h else Color("#1E293B"))
		_right_col_vbox.add_child(row_l)

	var sep: HSeparator = HSeparator.new()
	_right_col_vbox.add_child(sep)

	var pv_title: Label = Label.new()
	pv_title.text = "다음 경기 예고"
	ThemePreset.apply_font_token(pv_title, "section", 9)
	pv_title.add_theme_color_override("font_color", Color("#EA580C"))
	_right_col_vbox.add_child(pv_title)

	var pv_lbl: Label = Label.new()
	pv_lbl.text = str(issue.get("next_match_preview", ""))
	pv_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(pv_lbl, "body", 8)
	pv_lbl.add_theme_color_override("font_color", Color("#334155"))
	_right_col_vbox.add_child(pv_lbl)


func _render_archive() -> void:
	for c in _archive_vbox.get_children():
		c.queue_free()
	var entries: Array[Dictionary] = NewsService.get_archive(_state_ref)
	if entries.is_empty():
		var empty_l: Label = Label.new()
		empty_l.text = "아직 보관된 신문 기사가 없습니다."
		ThemePreset.apply_font_token(empty_l, "body", 8)
		empty_l.add_theme_color_override("font_color", Color("#64748B"))
		_archive_vbox.add_child(empty_l)
		return
	for e in entries:
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", ThemePreset.make_card_style(false))
		_archive_vbox.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 2)
		card.add_child(cv)

		var hl: Label = Label.new()
		hl.text = "[%s] %s" % [str(e.get("badge", "기사")), str(e.get("headline", ""))]
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemePreset.apply_font_token(hl, "section", 8)
		hl.add_theme_color_override("font_color", Color("#0F172A"))
		cv.add_child(hl)

		var bd: Label = Label.new()
		bd.text = str(e.get("lead_body", ""))
		bd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemePreset.apply_font_token(bd, "body", 8)
		bd.add_theme_color_override("font_color", Color("#475569"))
		cv.add_child(bd)
