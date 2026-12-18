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
var _selected_slot_id: int = 1
var _slot_pick_btns: Dictionary = {}
var _scenario_cards: Dictionary = {}
var _scenario_pick_btns: Dictionary = {}
var _confirm_start_btn: Button = Button.new()
var _club_name_edit: LineEdit = LineEdit.new()
var _hero_canvas: Control = _TitleHeroCanvas.new()
var _btn_settings: Button = Button.new()
var _btn_lang: Button = Button.new()
var _save_slot_modal: SaveSlotModal = SaveSlotModal.new()
var _settings_modal: SettingsModal = SettingsModal.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	var stage: Control = ThemePreset.attach_responsive_stage(self, Color("#EAF4FF"))

	# 미니 코트 + 1.5등신 SD 마스코트 배경 연출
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
		logo_rect.position = Vector2(120, 68)
		logo_rect.size = Vector2(400, 146)
		logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(logo_rect)

	if _hero_canvas is _TitleHeroCanvas:
		(_hero_canvas as _TitleHeroCanvas).logo_occupied = has_custom_logo

	# 상단 브로드캐스트 타이틀 헤더 (크레스트 엠블럼 + 2단 타이틀 + 배지)
	var hdr_bar: PanelContainer = PanelContainer.new()
	hdr_bar.position = Vector2(0, 0)
	hdr_bar.size = Vector2(640, 62)
	hdr_bar.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#06B6D4")))
	stage.add_child(hdr_bar)

	var hdr_center: HBoxContainer = HBoxContainer.new()
	hdr_center.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_center.add_theme_constant_override("separation", 10)
	hdr_bar.add_child(hdr_center)

	var title_crest: ClubEmblem = ClubEmblem.new(30.0)
	title_crest.configure(Color("#2563EB"), Color("#38BDF8"), "R", 0)
	hdr_center.add_child(title_crest)

	var hdr_v: VBoxContainer = VBoxContainer.new()
	hdr_v.add_theme_constant_override("separation", 1)
	hdr_center.add_child(hdr_v)

	var title_lbl: Label = Label.new()
	title_lbl.text = "RALLY MANAGER"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_override("font", _font_broadcast)
	title_lbl.add_theme_font_size_override("font_size", 21)
	title_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	hdr_v.add_child(title_lbl)

	_sub_lbl.text = "PRO VOLLEYBALL CLUB · 8개 구단 남녀 프로배구"
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_override("font", _font_bold)
	_sub_lbl.add_theme_font_size_override("font_size", 8)
	_sub_lbl.add_theme_color_override("font_color", Color("#38BDF8"))
	hdr_v.add_child(_sub_lbl)

	# 메인 메뉴 액션 도크 (코트 아래 깔끔한 중앙 스튜디오 카드 계층)
	_main_menu_box.position = Vector2(188, 224)
	_main_menu_box.size = Vector2(264, 88)
	_main_menu_box.add_theme_constant_override("separation", 7)
	stage.add_child(_main_menu_box)

	_btn_continue.text = "이어하기"
	InputHandler.ensure_touch_target(_btn_continue, 264.0, 42.0)
	_btn_continue.add_theme_font_size_override("font_size", 10)
	ThemePreset.apply_button_theme(_btn_continue, preset, true, true, false)
	_btn_continue.pressed.connect(_on_continue_pressed)
	_main_menu_box.add_child(_btn_continue)

	_btn_new_career.text = "새 커리어 시작 (구단 창단)"
	InputHandler.ensure_touch_target(_btn_new_career, 264.0, 32.0)
	_btn_new_career.add_theme_font_size_override("font_size", 9)
	ThemePreset.apply_button_theme(_btn_new_career, preset, false, false, false)
	_btn_new_career.pressed.connect(_open_scenario_selector)
	_main_menu_box.add_child(_btn_new_career)

	var util_row: HBoxContainer = HBoxContainer.new()
	util_row.position = Vector2(188, 320)
	util_row.size = Vector2(264, 24)
	util_row.alignment = BoxContainer.ALIGNMENT_CENTER
	util_row.add_theme_constant_override("separation", 10)
	stage.add_child(util_row)

	_btn_settings.text = "환경 설정"
	InputHandler.ensure_touch_target(_btn_settings, 92.0, 24.0)
	_btn_settings.add_theme_font_size_override("font_size", 8)
	ThemePreset.apply_ghost_button_theme(_btn_settings, preset)
	_btn_settings.pressed.connect(func() -> void:
		var snd: Object = get_node_or_null("/root/SoundManager")
		if snd != null:
			snd.call("play_click")
		_settings_modal.open(false)
	)
	util_row.add_child(_btn_settings)

	_btn_lang.text = "언어 · KR / EN"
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
	ver_lbl.text = "v1.1.0-dev"
	ver_lbl.position = Vector2(564, 338)
	ver_lbl.size = Vector2(64, 14)
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ThemePreset.apply_font_token(ver_lbl, "stat", 8)
	ver_lbl.add_theme_color_override("font_color", Color("#64748B"))
	stage.add_child(ver_lbl)

	# 3대 창단 시나리오 선택 패널
	_build_scenario_panel(stage)

	_save_slot_modal.slot_selected.connect(func(sid: int) -> void:
		var gs: Object = get_node_or_null("/root/GameState")
		if gs != null and bool(gs.call("load_career", sid)):
			if gs.has_method("change_scene_smooth"):
				gs.call("change_scene_smooth", "res://ui/Views/HubView.tscn")
			else:
				get_tree().change_scene_to_file("res://ui/Views/HubView.tscn")
	)
	_save_slot_modal.slot_deleted.connect(func(_sid: int) -> void:
		_refresh_continue_button()
		_refresh_slot_pick_buttons()
	)
	stage.add_child(_save_slot_modal)
	stage.add_child(_settings_modal)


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

	var slot_lbl: Label = Label.new()
	slot_lbl.text = "저장 슬롯"
	ThemePreset.apply_font_token(slot_lbl, "section", 8)
	slot_lbl.add_theme_color_override("font_color", Color("#475569"))
	start_row.add_child(slot_lbl)

	for s_num in [1, 2, 3]:
		var sb_btn: Button = Button.new()
		InputHandler.ensure_touch_target(sb_btn, 72.0, 28.0)
		sb_btn.add_theme_font_size_override("font_size", 8)
		var pick_n: int = s_num
		sb_btn.pressed.connect(func() -> void:
			var snd: Object = get_node_or_null("/root/SoundManager")
			if snd != null:
				snd.call("play_click")
			_selected_slot_id = pick_n
			_refresh_slot_pick_buttons()
		)
		start_row.add_child(sb_btn)
		_slot_pick_btns[s_num] = sb_btn

	_confirm_start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_start_btn.custom_minimum_size = Vector2(220, 30)
	_confirm_start_btn.add_theme_font_size_override("font_size", 10)
	_confirm_start_btn.pressed.connect(func() -> void:
		if _selected_scenario_id != "":
			_start_new_career(_selected_scenario_id)
	)
	start_row.add_child(_confirm_start_btn)
	_refresh_slot_pick_buttons()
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


func _refresh_slot_pick_buttons() -> void:
	var sm: Object = get_node_or_null("/root/SaveManager")
	for s_num in [1, 2, 3]:
		if not _slot_pick_btns.has(s_num):
			continue
		var btn: Button = _slot_pick_btns[s_num] as Button
		var has_s: bool = (sm != null and bool(sm.call("has_save", s_num)))
		btn.text = "슬롯%d%s" % [s_num, "(기존)" if has_s else "(빈칸)"]
		ThemePreset.apply_segment_button_theme(btn, preset, _selected_slot_id == s_num, Color("#2563EB"))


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
			_btn_continue.text = "%s (%d) ▶\n%s · S%d %d주차 · %s" % [
				_tr("continue_slots", "이어하기"),
				count_used,
				disp_club,
				s_n,
				w_n,
				rec_txt
			]
			ThemePreset.apply_button_theme(_btn_continue, preset, true, true, false)
			ThemePreset.apply_button_theme(_btn_new_career, preset, false, false, false)
			return
	_btn_continue.disabled = true
	_btn_continue.text = _tr("continue_none", "이어하기 (저장된 커리어 없음)")
	ThemePreset.apply_button_theme(_btn_continue, preset, false, false, false)
	ThemePreset.apply_button_theme(_btn_new_career, preset, true, true, false)


func _open_scenario_selector() -> void:
	var sm: Object = get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.call("play_click")
	_main_menu_box.visible = false
	_selected_scenario_id = ""
	_refresh_slot_pick_buttons()
	_refresh_scenario_cards()
	_scenario_panel.visible = true


func _on_continue_pressed() -> void:
	var sm: Object = get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.call("play_click")
	_save_slot_modal.open_for_load()


func _start_new_career(scenario_id: String) -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var cname: String = _club_name_edit.text.strip_edges()
	if cname == "":
		cname = "와일드카드 VC"
	gs.call("new_career", scenario_id, _selected_slot_id, cname, _selected_division)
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


class _TitleHeroCanvas extends Control:
	var logo_occupied: bool = false

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var anim_t: float = float(Time.get_ticks_msec()) * 0.001
		# 1. 아레나 스탠드 & 응원 배너 + LED 전광판 (y: 62..100)
		draw_rect(Rect2(0, 62, 640, 30), Color("#162844"))
		draw_rect(Rect2(0, 74, 640, 18), Color("#1E3557"))
		# 관중석 컬러 응원 배너 4종
		draw_rect(Rect2(42, 68, 76, 8), Color("#2563EB"))
		draw_rect(Rect2(158, 68, 68, 8), Color("#0EA5E9"))
		draw_rect(Rect2(414, 68, 68, 8), Color("#F59E0B"))
		draw_rect(Rect2(522, 68, 76, 8), Color("#E11D48"))
		# 두 줄 관중 실루엣 (살짝 움직이는 아레나 열기)
		for sx in range(12, 632, 13):
			var bob: float = roundf(sin(anim_t * 3.0 + float(sx) * 0.17))
			draw_rect(Rect2(sx, 77.0 + bob * 0.5, 7.0, 7.0), Color("#64748B55"))
			draw_rect(Rect2(sx + 5, 84.0 - bob * 0.5, 8.0, 8.0), Color("#94A3B866"))
		# 코트 사이드 LED 전광판 바
		draw_rect(Rect2(18, 92, 604, 9), Color("#091122"))
		draw_line(Vector2(18, 92), Vector2(622, 92), Color("#06B6D4"), 1.5)
		for lx in range(28, 610, 36):
			var col_led: Color = Color("#38BDF8") if ((lx / 36) % 2 == 0) else Color("#FACC15")
			draw_rect(Rect2(lx, 95, 16, 3), col_led)

		# 2. 사다리꼴 프리존 & 마루 코트 (y: 102..214) + 하단 아레나 트림 바
		var apron_poly: PackedVector2Array = PackedVector2Array([
			Vector2(44, 102), Vector2(596, 102), Vector2(624, 214), Vector2(16, 214)
		])
		draw_colored_polygon(apron_poly, Color("#1D4E7A"))
		draw_rect(Rect2(0, 213, 640, 3), Color("#0F1B30"))
		draw_rect(Rect2(0, 216, 640, 2), Color(0.06, 0.12, 0.24, 0.14))
		var court_poly: PackedVector2Array = PackedVector2Array([
			Vector2(88, 106), Vector2(552, 106), Vector2(582, 208), Vector2(58, 208)
		])
		draw_colored_polygon(court_poly, Color("#E5A963"))
		# 마루 결 6단 스트라이프
		for pi in range(6):
			if pi % 2 == 1:
				var t0: float = float(pi) / 6.0
				var t1: float = float(pi + 1) / 6.0
				var y0: float = lerpf(106.0, 208.0, t0)
				var y1: float = lerpf(106.0, 208.0, t1)
				var xl0: float = lerpf(88.0, 58.0, t0)
				var xr0: float = lerpf(552.0, 582.0, t0)
				var xl1: float = lerpf(88.0, 58.0, t1)
				var xr1: float = lerpf(552.0, 582.0, t1)
				draw_colored_polygon(PackedVector2Array([
					Vector2(xl0, y0), Vector2(xr0, y0), Vector2(xr1, y1), Vector2(xl1, y1)
				]), Color("#DC9E56"))

		# 어택존 (3m 라인 안쪽 코트)
		draw_colored_polygon(PackedVector2Array([
			Vector2(246, 106), Vector2(394, 106), Vector2(404, 208), Vector2(236, 208)
		]), Color("#CF8B46AA"))

		# 코트 라인 (외곽 + 3m 어택 라인)
		draw_line(Vector2(88, 106), Vector2(552, 106), Color("#FFFDF8"), 2.0)
		draw_line(Vector2(58, 208), Vector2(582, 208), Color("#FFFDF8"), 2.0)
		draw_line(Vector2(88, 106), Vector2(58, 208), Color("#FFFDF8"), 2.0)
		draw_line(Vector2(552, 106), Vector2(582, 208), Color("#FFFDF8"), 2.0)
		draw_line(Vector2(246, 106), Vector2(236, 208), Color("#FFFDF8BB"), 1.5)
		draw_line(Vector2(394, 106), Vector2(404, 208), Color("#FFFDF8BB"), 1.5)

		# 아레나 대각 스포트라이트 빔
		draw_colored_polygon(PackedVector2Array([
			Vector2(140, 62), Vector2(220, 62), Vector2(310, 208), Vector2(170, 208)
		]), Color(0.56, 0.84, 1.0, 0.06))
		draw_colored_polygon(PackedVector2Array([
			Vector2(420, 62), Vector2(500, 62), Vector2(470, 208), Vector2(330, 208)
		]), Color(0.56, 0.84, 1.0, 0.06))

		# 리얼 배구 네트 (기둥 + 안테나 + 반투명 그물망 + 상단 백색 테이프)
		draw_rect(Rect2(318, 76, 4, 30), Color("#334155"))
		draw_rect(Rect2(317, 174, 6, 36), Color("#1E293B"))
		draw_rect(Rect2(314, 74, 12, 104), Color(1.0, 1.0, 1.0, 0.14))
		for ny in range(78, 176, 7):
			draw_line(Vector2(314, float(ny)), Vector2(326, float(ny)), Color(1.0, 1.0, 1.0, 0.34), 1.0)
		draw_line(Vector2(320, 74), Vector2(320, 178), Color("#FFFDF8"), 2.5)
		# 빨강-흰색 네트 안테나
		for ay in range(66, 80, 4):
			draw_rect(Rect2(319, ay, 2, 2), Color("#EF4444") if ((ay / 4) % 2 == 0) else Color("#FFFFFF"))

		if logo_occupied:
			return

		# 3. 4인 생동감 랠리 액션 연출 (홈: 세터+점프스파이커 / 어웨이: 블로커+디그리베로)
		var cycle: float = fmod(anim_t * 0.72, 1.0)
		var jump_arc: float = maxf(0.0, sin(clampf(cycle * 2.2, 0.0, PI)) * 18.0)
		var blk_arc: float = maxf(0.0, sin(clampf((cycle - 0.12) * 2.2, 0.0, PI)) * 14.0)

		# 홈 세터 (토스 준비)
		CourtRenderer.draw_sd_character_sprite(
			self, Vector2(158, 190),
			Color("#2563EB"), Color("#1E3A8A"), Color("#FFFFFF"), Color("#131E33"),
			Color("#F6C9A5"), Color("#1E2430"), 1.0, "set", 2.6,
			6, 0, anim_t, true, -1, 1.0, {"face_type": 1, "hair_pin": true}
		)
		# 홈 에이스 (공중 점프 스파이크)
		draw_circle(Vector2(266, 190), 11.0 - jump_arc * 0.25, Color(0.06, 0.09, 0.16, 0.25))
		CourtRenderer.draw_sd_character_sprite(
			self, Vector2(266, 186.0 - jump_arc),
			Color("#2563EB"), Color("#1E3A8A"), Color("#FFFFFF"), Color("#131E33"),
			Color("#F9D7BA"), Color("#5C3622"), 1.0, "spike", 2.7,
			3, 0, anim_t + 0.3, false, -1, 1.0, {"arm_sleeve": true, "knee_pad": true}
		)
		# 어웨이 미들블로커 (네트 블로킹)
		draw_circle(Vector2(374, 186), 11.0 - blk_arc * 0.2, Color(0.06, 0.09, 0.16, 0.25))
		CourtRenderer.draw_sd_character_sprite(
			self, Vector2(374, 182.0 - blk_arc),
			Color("#E11D48"), Color("#9F1239"), Color("#FDE047"), Color("#3B1020"),
			Color("#EAB38A"), Color("#3B2820"), -1.0, "block", 2.7,
			10, 0, anim_t + 0.6, false, -1, 1.0, {"face_type": 3, "knee_pad": true}
		)
		# 어웨이 리베로 (후위 디그 수비)
		CourtRenderer.draw_sd_character_sprite(
			self, Vector2(486, 194),
			Color("#F59E0B"), Color("#B45309"), Color("#FFFDF7"), Color("#3B1020"),
			Color("#F6C9A5"), Color("#2E4360"), -1.0, "receive", 2.5,
			8, 0, anim_t + 1.0, true, -1, 1.0, {"face_type": 2, "knee_pad": true}
		)

		# 랠리 배구공 (세터 -> 에이스 -> 네트 -> 리베로 순환 궤적)
		var ball_x: float = lerpf(168.0, 476.0, sin(anim_t * 2.2) * 0.5 + 0.5)
		var ball_arc: float = absf(cos(anim_t * 2.2)) * 52.0
		var bc: Vector2 = Vector2(ball_x, 148.0 - ball_arc)
		draw_circle(Vector2(ball_x, 192.0), 5.0, Color(0.06, 0.09, 0.16, 0.22))
		draw_circle(bc - Vector2(cos(anim_t * 2.2) * 6.0, -3.0), 3.0, Color(1.0, 1.0, 1.0, 0.35))
		draw_circle(bc, 6.5, Color("#0F172A"))
		draw_circle(bc, 5.2, Color("#FFFFFF"))
		draw_rect(Rect2(bc.x - 3.6, bc.y - 2.2, 3.6, 4.4), Color("#2563EB"))
		draw_rect(Rect2(bc.x, bc.y - 1.2, 3.6, 3.6), Color("#FACC15"))
