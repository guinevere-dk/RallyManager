extends Control

## 타이틀 화면 & 3대 구단 창단 시나리오 선택 (새 커리어 / 세이브 이어하기 복원)
## 커스텀 타이틀 로고/키아트 교체 슬롯: res://assets/ui/title_logo.png 파일을 넣으면 자동 표시됩니다.

const CUSTOM_LOGO_PATH: String = "res://assets/ui/title_logo.png"

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)
var _font_broadcast: Font = ThemePreset.create_broadcast_font()

var _main_menu_box: VBoxContainer = VBoxContainer.new()
var _sub_lbl: Label = Label.new()
var _btn_continue: Button = Button.new()
var _btn_new_career: Button = Button.new()

var _scenario_panel: PanelContainer = PanelContainer.new()
var _selected_division: String = "women"
var _btn_div_women: Button = Button.new()
var _btn_div_men: Button = Button.new()
var _selected_scenario_id: String = ""
var _scenario_cards: Dictionary = {}
var _scenario_pick_btns: Dictionary = {}
var _confirm_start_btn: Button = Button.new()
var _club_name_edit: LineEdit = LineEdit.new()
const TitleBackdrop: GDScript = preload("res://ui/TitleBackdrop.gd")
var _hero_canvas: Control = null
var _title_layer: Control = Control.new()
var _fade_t: float = 0.0
var _util_row: HBoxContainer = null
var _btn_settings: Button = Button.new()
var _btn_lang: Button = Button.new()
var _overwrite_dialog: ConfirmationDialog = ConfirmationDialog.new()
var _pending_scenario_id: String = ""
var _settings_modal: SettingsModal = SettingsModal.new()
var _btn_account: Button = Button.new()
var _account_menu: PopupMenu = PopupMenu.new()
var _account_toast: Label = Label.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://ui/theme/rally_pixel_theme.tres"):
		var t_res: Resource = ResourceLoader.load("res://ui/theme/rally_pixel_theme.tres")
		if t_res is Theme:
			theme = t_res as Theme
	_build_ui()
	_refresh_locale_texts()
	_refresh_continue_button()
	var snd: Object = get_node_or_null("/root/SoundManager")
	if snd != null and snd.has_method("play_bgm"):
		snd.call("play_bgm", "menu")
	var lm: Object = get_node_or_null("/root/LocaleManager")
	if lm != null:
		lm.connect("locale_changed", func(_nl: String) -> void:
			_refresh_locale_texts()
			_refresh_continue_button()
		)


func _build_ui() -> void:
	var stage: Control = ThemePreset.attach_responsive_stage(self, Color("#132038"))

	# 타이틀 배경 (밝은 스카이 + 코트 + 캐릭터/공). 로딩은 studio_max 아레나 버전으로
	# 원복됐고, main의 스카이색 페이드를 거쳐 이 배경으로 이어진다.
	_hero_canvas = TitleBackdrop.new()
	# carry 메타가 비어 있으면 정착 연출 없이 타이틀 기본 구도로 바로 표시
	var carry_mode: String = str(Engine.get_meta("rally_carry_mode", ""))
	var carry_time: float = float(Engine.get_meta("rally_carry_time", 0.0))
	_hero_canvas.call("begin_title", carry_mode, carry_time)
	_hero_canvas.position = Vector2(0, 0)
	_hero_canvas.size = Vector2(640, 360)
	_hero_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_hero_canvas)

	# 커스텀 타이틀 로고 슬롯 (assets/ui/title_logo.png 파일 존재 시 자동 표시, 없으면 중앙 로고 자리 비워둠)
	var has_custom_logo: bool = false
	var logo_tex: Texture2D = null
	if ResourceLoader.exists(CUSTOM_LOGO_PATH):
		var loaded_res: Resource = ResourceLoader.load(CUSTOM_LOGO_PATH)
		if loaded_res is Texture2D:
			logo_tex = loaded_res as Texture2D
	elif FileAccess.file_exists(CUSTOM_LOGO_PATH):
		var l_img: Image = Image.load_from_file(ProjectSettings.globalize_path(CUSTOM_LOGO_PATH))
		if l_img != null and not l_img.is_empty():
			logo_tex = ImageTexture.create_from_image(l_img)

	if logo_tex != null:
		has_custom_logo = true
		var logo_rect: TextureRect = TextureRect.new()
		logo_rect.texture = logo_tex
		logo_rect.position = Vector2(120, 8)
		logo_rect.size = Vector2(400, 110)
		logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(logo_rect)

	# 큰 타이틀 (로딩과 같은 글자/색, 배경 위에서 페이드인)
	_title_layer.position = Vector2.ZERO
	_title_layer.size = Vector2(640, 360)
	_title_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_layer.modulate = Color(1, 1, 1, 1) # 제목은 즉시 표시, 서브/메뉴만 페이드인
	_sub_lbl.modulate = Color(1, 1, 1, 0)
	stage.add_child(_title_layer)

	if not has_custom_logo:
		var title_shadow: Label = Label.new()
		title_shadow.text = "RALLY\nMANAGER"
		title_shadow.position = Vector2(204, 24)
		title_shadow.size = Vector2(236, 62)
		title_shadow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_shadow.add_theme_constant_override("line_spacing", -4)
		ThemePreset.apply_font_token(title_shadow, "display_pixel", 28)
		title_shadow.add_theme_color_override("font_color", Color("#091122"))
		_title_layer.add_child(title_shadow)

		var title_lbl: Label = Label.new()
		title_lbl.text = "RALLY\nMANAGER"
		title_lbl.position = Vector2(202, 22)
		title_lbl.size = Vector2(236, 62)
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_lbl.add_theme_constant_override("line_spacing", -4)
		ThemePreset.apply_font_token(title_lbl, "display_pixel", 28)
		title_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
		_title_layer.add_child(title_lbl)

		var accent_rule: ColorRect = ColorRect.new()
		accent_rule.color = Color("#38BDF8")
		accent_rule.position = Vector2(268, 86)
		accent_rule.size = Vector2(104, 3)
		_title_layer.add_child(accent_rule)

	_sub_lbl.text = "8개 구단 남녀 프로배구 매니지먼트"
	_sub_lbl.position = Vector2(202, 95)
	_sub_lbl.size = Vector2(236, 16)
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_override("font", _font_bold)
	_sub_lbl.add_theme_font_size_override("font_size", 8)
	_sub_lbl.add_theme_color_override("font_color", Color("#93C5FD"))
	_title_layer.add_child(_sub_lbl)

	# 메인 메뉴 액션 도크 (중앙 컬럼 x=212..428, 좌우 연습 드릴과 완전 분리)
	_main_menu_box.modulate = Color(1, 1, 1, 0)
	_main_menu_box.position = Vector2(214, 212)
	_main_menu_box.size = Vector2(212, 86)
	_main_menu_box.add_theme_constant_override("separation", 6)
	stage.add_child(_main_menu_box)

	_btn_continue.text = "이어하기"
	_btn_continue.theme_type_variation = &"PrimaryCTA"
	InputHandler.ensure_touch_target(_btn_continue, 212.0, 38.0)
	_btn_continue.add_theme_font_size_override("font_size", 10)
	_btn_continue.pressed.connect(_on_continue_pressed)
	_main_menu_box.add_child(_btn_continue)

	_btn_new_career.text = "새 커리어 시작"
	_btn_new_career.theme_type_variation = &"Button"
	InputHandler.ensure_touch_target(_btn_new_career, 212.0, 30.0)
	_btn_new_career.add_theme_font_size_override("font_size", 8)
	_btn_new_career.pressed.connect(_open_scenario_selector)
	_main_menu_box.add_child(_btn_new_career)

	var util_row: HBoxContainer = HBoxContainer.new()
	util_row.modulate = Color(1, 1, 1, 0)
	util_row.position = Vector2(214, 308)
	util_row.size = Vector2(212, 26)
	util_row.alignment = BoxContainer.ALIGNMENT_CENTER
	util_row.add_theme_constant_override("separation", 8)
	_util_row = util_row
	stage.add_child(util_row)

	_btn_settings.text = "설정"
	_btn_settings.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(_btn_settings, 148.0, 24.0)
	_btn_settings.add_theme_font_size_override("font_size", 8)
	_btn_settings.pressed.connect(func() -> void:
		var snd: Object = get_node_or_null("/root/SoundManager")
		if snd != null:
			snd.call("play_click")
		_settings_modal.open(false)
	)
	util_row.add_child(_btn_settings)

	_btn_lang.text = "언어 · KR / EN"
	_btn_lang.visible = LocaleManager.EN_ENABLED
	InputHandler.ensure_touch_target(_btn_lang, 100.0, 24.0)
	_btn_lang.add_theme_font_size_override("font_size", 8)
	ThemePreset.apply_ghost_button_theme(_btn_lang, preset)
	_btn_lang.pressed.connect(func() -> void:
		var snd: Object = get_node_or_null("/root/SoundManager")
		if snd != null:
			snd.call("play_click")
		var gs_l: Object = get_node_or_null("/root/GameState")
		if gs_l != null:
			var cur_us: Dictionary = gs_l.get("user_settings") as Dictionary
			var next_loc: String = "en" if str(cur_us.get("locale", "ko")) == "ko" else "ko"
			gs_l.call("apply_and_save_settings", {"locale": next_loc})
	)
	util_row.add_child(_btn_lang)

	var ver_lbl: Label = Label.new()
	ver_lbl.text = "v1.1.17"
	ver_lbl.position = Vector2(540, 8)
	ver_lbl.size = Vector2(88, 16)
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ThemePreset.apply_font_token(ver_lbl, "stat", 8)
	ver_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	stage.add_child(ver_lbl)

	# 3대 창단 시나리오 선택 패널
	_build_scenario_panel(stage)

	_overwrite_dialog.title = "새 커리어 시작"
	_overwrite_dialog.dialog_text = "기존 커리어가 삭제되고 새 커리어로 덮어씁니다.\n계속하시겠습니까?"
	_overwrite_dialog.ok_button_text = "덮어쓰기"
	_overwrite_dialog.cancel_button_text = "취소"
	_overwrite_dialog.confirmed.connect(func() -> void:
		if _pending_scenario_id != "":
			_do_start_new_career(_pending_scenario_id)
	)
	stage.add_child(_overwrite_dialog)
	stage.add_child(_settings_modal)
	_build_account_ui(stage)


func _process(delta: float) -> void:
	# 로딩 배경 그대로, 타이틀/메뉴만 페이드인
	if _fade_t < 1.0:
		_fade_t = minf(1.0, _fade_t + delta / 0.55)
		var a: float = _fade_t * _fade_t * (3.0 - 2.0 * _fade_t)
		_sub_lbl.modulate = Color(1, 1, 1, a)
		_main_menu_box.modulate = Color(1, 1, 1, a)
		if _util_row != null:
			_util_row.modulate = Color(1, 1, 1, a)


func _build_scenario_panel(stage: Control) -> void:
	_scenario_panel.set_anchors_preset(Control.PRESET_CENTER)
	_scenario_panel.offset_left = -282.0
	_scenario_panel.offset_right = 282.0
	_scenario_panel.offset_top = -148.0
	_scenario_panel.offset_bottom = 148.0
	_scenario_panel.visible = false
	_scenario_panel.z_index = 62
	_scenario_panel.add_theme_stylebox_override("panel", ThemePreset.make_flush_modal_style(Color("#F8FAFC"), Color("#1E293B")))
	ThemePreset.attach_modal_dimmer(_scenario_panel, 0.74)
	stage.add_child(_scenario_panel)

	var outer_v: VBoxContainer = VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 0)
	_scenario_panel.add_child(outer_v)

	# 풀블리드 다크 브로드캐스트 모달 헤더
	var hdr: PanelContainer = PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#38BDF8"), true))
	outer_v.add_child(hdr)

	var hdr_r: HBoxContainer = HBoxContainer.new()
	hdr_r.add_theme_constant_override("separation", 8)
	hdr.add_child(hdr_r)

	var crest_p: ClubEmblem = ClubEmblem.new(20.0)
	crest_p.configure(Color("#2563EB"), Color("#38BDF8"), "R", 0)
	hdr_r.add_child(crest_p)

	var h_lbl: Label = Label.new()
	h_lbl.text = "새 구단 창단 · NEW CAREER"
	h_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(h_lbl, "heading", 11)
	h_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	hdr_r.add_child(h_lbl)

	var back_btn: Button = Button.new()
	back_btn.text = "닫기"
	InputHandler.ensure_touch_target(back_btn, 52.0, 22.0)
	back_btn.add_theme_font_size_override("font_size", 8)
	ThemePreset.apply_header_button_theme(back_btn, preset, false)
	back_btn.pressed.connect(func() -> void:
		_scenario_panel.visible = false
		_main_menu_box.visible = true
	)
	hdr_r.add_child(back_btn)

	# 본문 패딩 컨테이너
	var body_m: MarginContainer = MarginContainer.new()
	body_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_m.add_theme_constant_override("margin_left", 10)
	body_m.add_theme_constant_override("margin_right", 10)
	body_m.add_theme_constant_override("margin_top", 8)
	body_m.add_theme_constant_override("margin_bottom", 8)
	outer_v.add_child(body_m)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 7)
	body_m.add_child(vbox)

	# 리그 선택 & 구단명 입력 컨트롤 바
	var id_bar: PanelContainer = PanelContainer.new()
	id_bar.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(false, Color("#FFFFFF"), Color("#E2E8F0")))
	vbox.add_child(id_bar)

	var top_r: HBoxContainer = HBoxContainer.new()
	top_r.add_theme_constant_override("separation", 6)
	id_bar.add_child(top_r)

	var div_lbl: Label = Label.new()
	div_lbl.text = "참가 리그"
	ThemePreset.apply_font_token(div_lbl, "section", 8)
	div_lbl.add_theme_color_override("font_color", Color("#475569"))
	top_r.add_child(div_lbl)

	_btn_div_women.text = "여자부 리그"
	InputHandler.ensure_touch_target(_btn_div_women, 76.0, 24.0)
	_btn_div_women.add_theme_font_size_override("font_size", 8)
	_btn_div_women.pressed.connect(func() -> void: _select_division("women"))
	top_r.add_child(_btn_div_women)

	_btn_div_men.text = "남자부 리그"
	InputHandler.ensure_touch_target(_btn_div_men, 76.0, 24.0)
	_btn_div_men.add_theme_font_size_override("font_size", 8)
	_btn_div_men.pressed.connect(func() -> void: _select_division("men"))
	top_r.add_child(_btn_div_men)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_r.add_child(spacer)

	var name_lbl: Label = Label.new()
	name_lbl.text = "구단명"
	ThemePreset.apply_font_token(name_lbl, "section", 8)
	name_lbl.add_theme_color_override("font_color", Color("#475569"))
	top_r.add_child(name_lbl)

	_club_name_edit.text = "와일드카드 VC"
	_club_name_edit.custom_minimum_size = Vector2(142, 24)
	_club_name_edit.add_theme_font_size_override("font_size", 9)
	ThemePreset.apply_input_theme(_club_name_edit)
	top_r.add_child(_club_name_edit)

	# 3개 시나리오 카드 가로 배치
	var cards_row: HBoxContainer = HBoxContainer.new()
	cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_row.add_theme_constant_override("separation", 8)
	vbox.add_child(cards_row)

	var dm: Object = get_node_or_null("/root/DataManager")
	var scenario_ids: Array[String] = ["newborn_underdog", "balanced_midtable", "rebuild_dynasty"]
	var diff_tags: Dictionary = {"hard": "HARD · 도전", "normal": "NORMAL · 표준", "easy": "EASY · 입문"}
	var diff_cols: Dictionary = {"hard": Color("#B91C1C"), "normal": Color("#B45309"), "easy": Color("#15803D")}
	var diff_bgs: Dictionary = {"hard": Color("#FEE2E2"), "normal": Color("#FEF3C7"), "easy": Color("#DCFCE7")}

	for sid in scenario_ids:
		var sc: Dictionary = (dm.call("get_scenario", sid) as Dictionary) if (dm != null and dm.has_method("get_scenario")) else {}
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", ThemePreset.make_card_style(false))
		cards_row.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 5)
		card.add_child(cv)

		var diff_str: String = str(sc.get("difficulty", "normal"))
		var tag_row: HBoxContainer = HBoxContainer.new()
		cv.add_child(tag_row)

		var diff_pill: PanelContainer = PanelContainer.new()
		diff_pill.add_theme_stylebox_override("panel", ThemePreset.make_tag_style(
			diff_bgs.get(diff_str, Color("#FEF3C7")) as Color,
			Color(0, 0, 0, 0),
			3
		))
		tag_row.add_child(diff_pill)

		var d_lbl: Label = Label.new()
		d_lbl.text = str(diff_tags.get(diff_str, "NORMAL"))
		ThemePreset.apply_font_token(d_lbl, "stat", 7)
		d_lbl.add_theme_color_override("font_color", diff_cols.get(diff_str, Color("#B45309")) as Color)
		diff_pill.add_child(d_lbl)

		var n_lbl: Label = Label.new()
		n_lbl.text = str(sc.get("name", sid))
		ThemePreset.apply_font_token(n_lbl, "heading", 11)
		n_lbl.add_theme_color_override("font_color", Color("#0F172A"))
		cv.add_child(n_lbl)

		var stat_box: PanelContainer = PanelContainer.new()
		stat_box.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(false, Color("#F8FAFC"), Color("#E2E8F0")))
		cv.add_child(stat_box)

		var stat_lbl: Label = Label.new()
		stat_lbl.text = "초기자금  %s\n평균 OVR %d · 평균 %d세\nS급 유망주  %d명" % [
			ThemePreset.format_money(int(sc.get("initial_funds", 3500))),
			int(sc.get("base_ovr", 70)),
			int(sc.get("avg_age", 24)),
			int(sc.get("s_potential_rookies", 0))
		]
		ThemePreset.apply_font_token(stat_lbl, "stat", 8)
		stat_lbl.add_theme_color_override("font_color", Color("#0369A1"))
		stat_box.add_child(stat_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = str(sc.get("description", ""))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ThemePreset.apply_font_token(desc_lbl, "body", 8)
		desc_lbl.add_theme_color_override("font_color", Color("#475569"))
		cv.add_child(desc_lbl)

		var pick_btn: Button = Button.new()
		pick_btn.text = "선택"
		InputHandler.ensure_touch_target(pick_btn, 140.0, 24.0)
		pick_btn.add_theme_font_size_override("font_size", 8)
		var chosen_sid: String = sid
		pick_btn.pressed.connect(func() -> void: _select_scenario(chosen_sid))
		cv.add_child(pick_btn)
		_scenario_cards[sid] = card
		_scenario_pick_btns[sid] = pick_btn
		card.gui_input.connect(func(ev: InputEvent) -> void:
			var tapped: bool = false
			if ev is InputEventMouseButton:
				tapped = (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
			elif ev is InputEventScreenTouch:
				tapped = (ev as InputEventScreenTouch).pressed
			if tapped:
				_select_scenario(chosen_sid)
		)

	var start_row: HBoxContainer = HBoxContainer.new()
	start_row.add_theme_constant_override("separation", 6)
	vbox.add_child(start_row)

	_confirm_start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_start_btn.custom_minimum_size = Vector2(220, 30)
	_confirm_start_btn.add_theme_font_size_override("font_size", 10)
	_confirm_start_btn.pressed.connect(func() -> void:
		if _selected_scenario_id != "":
			_start_new_career(_selected_scenario_id)
	)
	start_row.add_child(_confirm_start_btn)
	_refresh_scenario_cards()


func _select_division(div: String) -> void:
	var sm: Object = get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.call("play_click")
	_selected_division = LeagueRosterDB.normalize_division(div)
	_refresh_scenario_cards()


func _refresh_division_buttons() -> void:
	var is_w: bool = (_selected_division == "women")
	ThemePreset.apply_segment_button_theme(_btn_div_women, preset, is_w, Color("#E11D48"))
	ThemePreset.apply_segment_button_theme(_btn_div_men, preset, not is_w, Color("#2563EB"))


func _select_scenario(sid: String) -> void:
	var sm: Object = get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.call("play_click")
	_selected_scenario_id = sid
	_refresh_scenario_cards()


func _refresh_scenario_cards() -> void:
	_refresh_division_buttons()
	for k_var in _scenario_cards.keys():
		var k: String = str(k_var)
		var sel: bool = (k == _selected_scenario_id)
		(_scenario_cards[k] as PanelContainer).add_theme_stylebox_override("panel", ThemePreset.make_card_style(sel))
		var pb: Button = _scenario_pick_btns[k] as Button
		pb.text = "✓ 선택됨" if sel else "선택"
		ThemePreset.apply_segment_button_theme(pb, preset, sel, Color("#EA580C"))
	var has_sel: bool = (_selected_scenario_id != "")
	var div_lbl: String = LeagueRosterDB.get_division_label(_selected_division)
	_confirm_start_btn.disabled = not has_sel
	_confirm_start_btn.text = "%s · 구단 창단 시작 ▶" % div_lbl if has_sel else "시나리오를 먼저 선택하세요"
	ThemePreset.apply_button_theme(_confirm_start_btn, preset, has_sel, true, false)


func _tr(k: String, fb: String) -> String:
	var lm: Object = get_node_or_null("/root/LocaleManager")
	if lm != null:
		return str(lm.call("tr_key", k, fb))
	return fb


func _refresh_locale_texts() -> void:
	_sub_lbl.text = _tr("app_subtitle", "랠리 리그 프로 중계 에디션 · 8개 구단 남녀 배구 매니지먼트 시뮬레이션")
	_btn_new_career.text = _tr("new_career", "새 커리어 시작 (구단 창단)")
	_btn_settings.text = _tr("settings", "설정")
	var lm: Object = get_node_or_null("/root/LocaleManager")
	var is_en: bool = (lm != null and str(lm.get("locale")) == "en")
	if is_en and _club_name_edit.text.strip_edges() == "와일드카드 VC":
		_club_name_edit.text = "Wildcard VC"
	elif (not is_en) and _club_name_edit.text.strip_edges() == "Wildcard VC":
		_club_name_edit.text = "와일드카드 VC"


func _refresh_continue_button() -> void:
	var sm: Object = get_node_or_null("/root/SaveManager")
	var lm: Object = get_node_or_null("/root/LocaleManager")
	var is_en: bool = (lm != null and str(lm.get("locale")) == "en")
	if sm != null:
		var slots: Array[Dictionary] = sm.call("list_save_slots", 3) as Array[Dictionary]
		var latest: Dictionary = {}
		var count_used: int = 0
		for sl in slots:
			if bool(sl.get("exists", false)):
				count_used += 1
				if latest.is_empty():
					latest = sl
		if count_used > 0:
			var disp_club: String = str(latest.get("club_name", "커리어"))
			if is_en and disp_club == "와일드카드 VC":
				disp_club = "Wildcard VC"
			elif is_en and disp_club == "블루 스톰 VC":
				disp_club = "Blue Storm VC"
			_btn_continue.disabled = false
			var s_n: int = int(latest.get("season", 1))
			var w_n: int = int(latest.get("week", 1))
			var r_n: int = int(latest.get("rank", 1))
			var w_cnt: int = int(latest.get("wins", 0))
			var l_cnt: int = int(latest.get("losses", 0))
			var rec_txt: String = "개막 전" if (w_cnt == 0 and l_cnt == 0) else ("%d위 (%d승 %d패)" % [r_n, w_cnt, l_cnt])
			_btn_continue.text = "%s ▶\n%s · S%d %d주차 · %s" % [
				_tr("continue_slots", "이어하기"),
				disp_club,
				s_n,
				w_n,
				rec_txt
			]
			_btn_continue.theme_type_variation = &"PrimaryCTA"
			_btn_new_career.theme_type_variation = &"Button"
			return
	_btn_continue.disabled = true
	_btn_continue.text = _tr("continue_none", "이어하기 (저장된 커리어 없음)")
	_btn_continue.theme_type_variation = &"SubtleButton"
	_btn_new_career.theme_type_variation = &"PrimaryCTA"


func _open_scenario_selector() -> void:
	var sm: Object = get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.call("play_click")
	_main_menu_box.visible = false
	_selected_scenario_id = ""
	_refresh_scenario_cards()
	_scenario_panel.visible = true


func _existing_save_slot() -> int:
	var sm: Object = get_node_or_null("/root/SaveManager")
	if sm == null:
		return 0
	var slots: Array[Dictionary] = sm.call("list_save_slots", 3) as Array[Dictionary]
	for sl in slots:
		if bool(sl.get("exists", false)):
			return int(sl.get("slot_id", sl.get("id", 1)))
	return 0


func _on_continue_pressed() -> void:
	var sm: Object = get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.call("play_click")
	var sid: int = _existing_save_slot()
	if sid <= 0:
		return
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null and bool(gs.call("load_career", sid)):
		var target_scene: String = str(gs.call("get_scene_path_for_current_state")) if gs.has_method("get_scene_path_for_current_state") else "res://ui/Views/HubView.tscn"
		if target_scene == "" or target_scene == "res://ui/Views/TitleView.tscn":
			target_scene = "res://ui/Views/HubView.tscn"
		if gs.has_method("change_scene_smooth"):
			gs.call("change_scene_smooth", target_scene)
		else:
			get_tree().change_scene_to_file(target_scene)


func _start_new_career(scenario_id: String) -> void:
	if _existing_save_slot() > 0:
		_pending_scenario_id = scenario_id
		_overwrite_dialog.popup_centered()
		return
	_do_start_new_career(scenario_id)


func _do_start_new_career(scenario_id: String) -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var cname: String = _club_name_edit.text.strip_edges()
	if cname == "":
		cname = "와일드카드 VC"
	var sid: int = _existing_save_slot()
	if sid <= 0:
		sid = 1
	gs.call("new_career", scenario_id, sid, cname, _selected_division)
	if gs.has_method("change_scene_smooth"):
		gs.call("change_scene_smooth", "res://ui/Views/HubView.tscn")
	else:
		get_tree().change_scene_to_file("res://ui/Views/HubView.tscn")


func _style_button(btn: Button, is_active: bool) -> void:
	btn.add_theme_stylebox_override("normal", ThemePreset.make_button_style(preset, is_active, false))
	btn.add_theme_stylebox_override("hover", ThemePreset.make_button_style(preset, is_active, true))
	btn.add_theme_stylebox_override("pressed", ThemePreset.make_button_style(preset, true, false))
	var col: Color = (preset["btn_active_text"] as Color) if is_active else (preset["hud_text"] as Color)
	btn.add_theme_color_override("font_color", col)
	btn.add_theme_color_override("font_hover_color", col)
	btn.add_theme_stylebox_override("disabled", ThemePreset.make_disabled_button_style(preset))
	btn.add_theme_color_override("font_disabled_color", preset["hud_text_muted"] as Color)




func _build_account_ui(stage: Control) -> void:
	# 중앙 컬럼(x=214..426)에 제목·버튼과 나란히 배치
	_btn_account.position = Vector2(226, 134)
	_btn_account.size = Vector2(188, 24)
	_btn_account.clip_text = true
	_btn_account.add_theme_font_size_override("font_size", 8)
	_btn_account.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_header_button_theme(_btn_account, preset, false)
	_btn_account.pressed.connect(_open_account_menu)
	stage.add_child(_btn_account)

	_account_menu.add_item("Google로 로그인", 0)
	_account_menu.add_item("게스트로 로그인", 1)
	_account_menu.add_item("로그아웃", 2)
	var pm_panel: StyleBoxFlat = StyleBoxFlat.new()
	pm_panel.bg_color = Color("#FFFFFF")
	pm_panel.border_color = Color("#CBD5E1")
	pm_panel.set_border_width_all(1)
	pm_panel.set_corner_radius_all(6)
	pm_panel.content_margin_left = 8
	pm_panel.content_margin_right = 8
	pm_panel.content_margin_top = 4
	pm_panel.content_margin_bottom = 4
	pm_panel.shadow_color = Color(0.06, 0.09, 0.16, 0.25)
	pm_panel.shadow_size = 6
	var pm_hover: StyleBoxFlat = StyleBoxFlat.new()
	pm_hover.bg_color = Color("#EFF6FF")
	pm_hover.set_corner_radius_all(4)
	_account_menu.add_theme_stylebox_override("panel", pm_panel)
	_account_menu.add_theme_stylebox_override("hover", pm_hover)
	_account_menu.add_theme_color_override("font_color", Color("#0F172A"))
	_account_menu.add_theme_color_override("font_hover_color", Color("#0369A1"))
	_account_menu.add_theme_color_override("font_disabled_color", Color("#94A3B8"))
	_account_menu.add_theme_font_size_override("font_size", 8)
	_account_menu.id_pressed.connect(_on_account_menu_id)
	stage.add_child(_account_menu)

	_account_toast.position = Vector2(210, 162)
	_account_toast.size = Vector2(220, 42)
	_account_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_account_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_account_toast.add_theme_font_size_override("font_size", 7)
	_account_toast.add_theme_color_override("font_color", Color("#CBD5E1"))
	stage.add_child(_account_toast)
	_refresh_account_button()
	AuthManager.sync_silent_google_session(func(ok: bool, _pid: String) -> void:
		if not is_inside_tree():
			return
		if ok:
			_refresh_account_button()
	)


func _refresh_account_button() -> void:
	_btn_account.text = "👤 " + AuthManager.account_summary()
	_account_menu.set_item_disabled(0, AuthManager.provider() == AuthManager.PROVIDER_GOOGLE)
	_account_menu.set_item_disabled(1, AuthManager.provider() == AuthManager.PROVIDER_GUEST)
	_account_menu.set_item_disabled(2, not AuthManager.is_logged_in())


func _open_account_menu() -> void:
	_refresh_account_button()
	_account_menu.position = Vector2i(226, 160)
	_account_menu.popup()


func _on_account_menu_id(id: int) -> void:
	match id:
		0:
			var res: Dictionary = AuthManager.login_google(func(ok: bool, _pid: String) -> void:
				if not is_inside_tree():
					return
				_account_toast.text = ("Google 로그인 완료 · %s" % AuthManager.display_name()) if ok else ("Google 로그인 실패\n(%s)" % AuthManager.last_debug_info())
				_refresh_account_button()
			)
			if not bool(res.get("ok", false)):
				_account_toast.text = "Play Games 미연결 (%s)\n게스트로 시작 가능" % str(res.get("debug", AuthManager.last_debug_info()))
			else:
				_account_toast.text = "Google 로그인 중..."
		1:
			AuthManager.login_guest()
			_account_toast.text = "게스트로 로그인했어요"
		2:
			AuthManager.logout()
			_account_toast.text = "로그아웃했어요"
	_refresh_account_button()
