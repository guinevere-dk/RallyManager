extends Control

## 타이틀 화면 & 3대 구단 창단 시나리오 선택 (새 커리어 / 세이브 이어하기 복원)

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
var _save_slot_modal: SaveSlotModal = SaveSlotModal.new()
var _settings_modal: SettingsModal = SettingsModal.new()
var _update_modal: PanelContainer = PanelContainer.new()
var _update_desc_lbl: Label = Label.new()
var _update_status_lbl: Label = Label.new()
var _update_now_btn: Button = Button.new()
var _update_later_btn: Button = Button.new()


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
	var um: Object = get_node_or_null("/root/UpdateManager")
	if um != null:
		var cb_avail: Callable = Callable(self, "_on_update_available_detected")
		if um.has_signal("update_available_detected") and not um.is_connected("update_available_detected", cb_avail):
			um.connect("update_available_detected", cb_avail)
		var cb_stat: Callable = Callable(self, "_on_update_status_changed")
		if um.has_signal("update_status_changed") and not um.is_connected("update_status_changed", cb_stat):
			um.connect("update_status_changed", cb_stat)
		if um.has_method("check_for_update"):
			um.call_deferred("check_for_update")


func _build_ui() -> void:
	var stage: Control = ThemePreset.attach_responsive_stage(self, Color("#EAF4FF"))

	# 미니 코트 + 1.5등신 SD 마스코트 배경 연출
	_hero_canvas.position = Vector2(0, 0)
	_hero_canvas.size = Vector2(640, 360)
	_hero_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_hero_canvas)

	# 상단 브로드캐스트 타이틀 헤더
	var hdr_bar: PanelContainer = PanelContainer.new()
	hdr_bar.position = Vector2(0, 0)
	hdr_bar.size = Vector2(640, 64)
	hdr_bar.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#06B6D4")))
	stage.add_child(hdr_bar)

	var hdr_v: VBoxContainer = VBoxContainer.new()
	hdr_v.add_theme_constant_override("separation", 2)
	hdr_bar.add_child(hdr_v)

	var title_lbl: Label = Label.new()
	title_lbl.text = "RALLY MANAGER : PIXEL VOLLEYBALL"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_override("font", _font_broadcast)
	title_lbl.add_theme_font_size_override("font_size", 19)
	title_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	hdr_v.add_child(title_lbl)

	_sub_lbl.text = "랠리 리그 프로 중계 에디션 · 8개 구단 남녀 배구 매니지먼트 시뮬레이션"
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_override("font", _font_bold)
	_sub_lbl.add_theme_font_size_override("font_size", 9)
	_sub_lbl.add_theme_color_override("font_color", Color("#38BDF8"))
	hdr_v.add_child(_sub_lbl)

	# 메인 메뉴 버튼 박스
	_main_menu_box.position = Vector2(180, 224)
	_main_menu_box.size = Vector2(280, 96)
	_main_menu_box.add_theme_constant_override("separation", 8)
	stage.add_child(_main_menu_box)

	_btn_continue.text = "이어하기"
	InputHandler.ensure_touch_target(_btn_continue, 280.0, 34.0)
	_btn_continue.add_theme_font_size_override("font_size", 11)
	ThemePreset.apply_button_theme(_btn_continue, preset, true, false, true)
	_btn_continue.pressed.connect(_on_continue_pressed)
	_main_menu_box.add_child(_btn_continue)

	_btn_new_career.text = "새 커리어 시작 (구단 창단)"
	InputHandler.ensure_touch_target(_btn_new_career, 280.0, 34.0)
	_btn_new_career.add_theme_font_size_override("font_size", 11)
	ThemePreset.apply_button_theme(_btn_new_career, preset, false, false, true)
	_btn_new_career.pressed.connect(_open_scenario_selector)
	_main_menu_box.add_child(_btn_new_career)

	_btn_settings.position = Vector2(564, 18)
	_btn_settings.size = Vector2(68, 24)
	_btn_settings.text = "설정"
	InputHandler.ensure_touch_target(_btn_settings, 68.0, 24.0)
	_btn_settings.add_theme_font_size_override("font_size", 8)
	ThemePreset.apply_button_theme(_btn_settings, preset, false)
	_btn_settings.pressed.connect(func() -> void:
		var snd: Object = get_node_or_null("/root/SoundManager")
		if snd != null:
			snd.call("play_click")
		_settings_modal.open(false)
	)
	stage.add_child(_btn_settings)

	# 3대 창단 시나리오 선택 패널
	_build_scenario_panel(stage)

	_save_slot_modal.slot_selected.connect(func(sid: int) -> void:
		var gs: Object = get_node_or_null("/root/GameState")
		if gs != null and bool(gs.call("load_career", sid)):
			get_tree().change_scene_to_file("res://ui/Views/HubView.tscn")
	)
	_save_slot_modal.slot_deleted.connect(func(_sid: int) -> void:
		_refresh_continue_button()
		_refresh_slot_pick_buttons()
	)
	stage.add_child(_save_slot_modal)
	stage.add_child(_settings_modal)
	_build_update_modal(stage)


func _build_update_modal(stage: Control) -> void:
	_update_modal.set_anchors_preset(Control.PRESET_CENTER)
	_update_modal.offset_left = -210.0
	_update_modal.offset_right = 210.0
	_update_modal.offset_top = -84.0
	_update_modal.offset_bottom = 84.0
	_update_modal.visible = false
	_update_modal.z_index = 72
	_update_modal.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset, Color("#FFFDF7"), Color("#132038")))
	ThemePreset.attach_modal_dimmer(_update_modal, 0.72)

	var uv: VBoxContainer = VBoxContainer.new()
	uv.add_theme_constant_override("separation", 8)
	_update_modal.add_child(uv)

	var hdr: PanelContainer = PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#38BDF8")))
	uv.add_child(hdr)

	var title_l: Label = Label.new()
	title_l.text = "새 버전 업데이트 (GOOGLE PLAY)"
	ThemePreset.apply_font_token(title_l, "title_pixel", 11)
	title_l.add_theme_color_override("font_color", Color("#FFFFFF"))
	hdr.add_child(title_l)

	_update_desc_lbl.text = "새로운 업데이트가 있습니다.\n스토어 이동 없이 앱 안에서 바로 업데이트할까요?"
	_update_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_update_desc_lbl, "body", 9)
	_update_desc_lbl.add_theme_color_override("font_color", Color("#1E293B"))
	uv.add_child(_update_desc_lbl)

	_update_status_lbl.visible = false
	_update_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(_update_status_lbl, "section", 8)
	_update_status_lbl.add_theme_color_override("font_color", Color("#0284C7"))
	uv.add_child(_update_status_lbl)

	var brow: HBoxContainer = HBoxContainer.new()
	brow.add_theme_constant_override("separation", 8)
	uv.add_child(brow)

	_update_now_btn.text = "지금 앱 내 업데이트"
	_update_now_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	InputHandler.ensure_touch_target(_update_now_btn, 180.0, 30.0)
	_update_now_btn.add_theme_font_size_override("font_size", 9)
	ThemePreset.apply_button_theme(_update_now_btn, preset, true, true, true)
	_update_now_btn.pressed.connect(func() -> void:
		var snd: Object = get_node_or_null("/root/SoundManager")
		if snd != null:
			snd.call("play_click")
		var um: Object = get_node_or_null("/root/UpdateManager")
		if um != null:
			_update_now_btn.disabled = true
			um.call("start_in_app_update")
	)
	brow.add_child(_update_now_btn)

	_update_later_btn.text = "나중에"
	InputHandler.ensure_touch_target(_update_later_btn, 88.0, 30.0)
	_update_later_btn.add_theme_font_size_override("font_size", 9)
	ThemePreset.apply_button_theme(_update_later_btn, preset, false)
	_update_later_btn.pressed.connect(func() -> void:
		var snd: Object = get_node_or_null("/root/SoundManager")
		if snd != null:
			snd.call("play_click")
		_update_modal.visible = false
	)
	brow.add_child(_update_later_btn)

	stage.add_child(_update_modal)


func _on_update_available_detected(ver_code: int, _immediate_allowed: bool) -> void:
	_update_desc_lbl.text = "새 버전(빌드 %d)이 출시되었습니다!\n플레이스토어 이동 없이 앱 안에서 바로 업데이트할까요?" % ver_code
	_update_status_lbl.visible = false
	_update_now_btn.disabled = false
	_update_modal.visible = true


func _on_update_status_changed(status_code: String, message: String) -> void:
	if status_code == "starting":
		_update_status_lbl.text = message
		_update_status_lbl.add_theme_color_override("font_color", Color("#0284C7"))
		_update_status_lbl.visible = true
	elif status_code == "canceled" or status_code == "error":
		_update_now_btn.disabled = false
		if _update_modal.visible and message != "":
			_update_status_lbl.text = message
			_update_status_lbl.add_theme_color_override("font_color", Color("#DC2626"))
			_update_status_lbl.visible = true
	elif status_code == "ok":
		_update_modal.visible = false


func _build_scenario_panel(stage: Control) -> void:
	_scenario_panel.position = Vector2(28, 72)
	_scenario_panel.size = Vector2(584, 274)
	_scenario_panel.visible = false
	_scenario_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(
		preset, Color("#FFFDF7"), Color("#132038")
	))
	stage.add_child(_scenario_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_scenario_panel.add_child(vbox)

	var top_r: HBoxContainer = HBoxContainer.new()
	top_r.add_theme_constant_override("separation", 6)
	vbox.add_child(top_r)

	var h_lbl: Label = Label.new()
	h_lbl.text = "구단 창단"
	h_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(h_lbl, "heading", 11)
	h_lbl.add_theme_color_override("font_color", Color("#132038"))
	top_r.add_child(h_lbl)

	_btn_div_women.text = "♀ 여자부"
	InputHandler.ensure_touch_target(_btn_div_women, 68.0, 24.0)
	_btn_div_women.add_theme_font_override("font", _font_bold)
	_btn_div_women.add_theme_font_size_override("font_size", 8)
	_btn_div_women.pressed.connect(func() -> void: _select_division("women"))
	top_r.add_child(_btn_div_women)

	_btn_div_men.text = "♂ 남자부"
	InputHandler.ensure_touch_target(_btn_div_men, 68.0, 24.0)
	_btn_div_men.add_theme_font_override("font", _font_bold)
	_btn_div_men.add_theme_font_size_override("font_size", 8)
	_btn_div_men.pressed.connect(func() -> void: _select_division("men"))
	top_r.add_child(_btn_div_men)

	var name_lbl: Label = Label.new()
	name_lbl.text = "구단명:"
	name_lbl.add_theme_font_override("font", _font_bold)
	name_lbl.add_theme_font_size_override("font_size", 9)
	name_lbl.add_theme_color_override("font_color", Color("#1E293B"))
	top_r.add_child(name_lbl)

	_club_name_edit.text = "블루 스톰 VC"
	_club_name_edit.custom_minimum_size = Vector2(114, 24)
	_club_name_edit.add_theme_font_override("font", _font_bold)
	_club_name_edit.add_theme_font_size_override("font_size", 9)
	_club_name_edit.add_theme_color_override("font_color", Color("#1E293B"))
	var le_sb: StyleBoxFlat = ThemePreset.make_panel_style(preset, Color("#FFFFFF"), Color("#94A3B8"))
	_club_name_edit.add_theme_stylebox_override("normal", le_sb)
	_club_name_edit.add_theme_stylebox_override("focus", ThemePreset.make_panel_style(preset, Color("#FFFFFF"), Color("#0EA5E9")))
	top_r.add_child(_club_name_edit)

	var back_btn: Button = Button.new()
	back_btn.text = "닫기"
	InputHandler.ensure_touch_target(back_btn, 52.0, 24.0)
	back_btn.add_theme_font_override("font", _font_bold)
	back_btn.add_theme_font_size_override("font_size", 9)
	_style_button(back_btn, false)
	back_btn.pressed.connect(func() -> void:
		_scenario_panel.visible = false
		_main_menu_box.visible = true
	)
	top_r.add_child(back_btn)

	# 3개 시나리오 카드 가로 배치
	var cards_row: HBoxContainer = HBoxContainer.new()
	cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_row.add_theme_constant_override("separation", 8)
	vbox.add_child(cards_row)

	var dm: Object = get_node_or_null("/root/DataManager")
	var scenario_ids: Array[String] = ["newborn_underdog", "balanced_midtable", "rebuild_dynasty"]
	var diff_tags: Dictionary = {"hard": "HARD · 도전", "normal": "NORMAL · 표준", "easy": "EASY · 입문"}
	var diff_cols: Dictionary = {"hard": Color("#DC2626"), "normal": Color("#B45309"), "easy": Color("#16A34A")}

	for sid in scenario_ids:
		var sc: Dictionary = (dm.call("get_scenario", sid) as Dictionary) if (dm != null and dm.has_method("get_scenario")) else {}
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset, Color("#FFFDF7"), Color("#CBD5E1")))
		cards_row.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 5)
		card.add_child(cv)

		var diff_str: String = str(sc.get("difficulty", "normal"))
		var d_lbl: Label = Label.new()
		d_lbl.text = str(diff_tags.get(diff_str, "NORMAL"))
		d_lbl.add_theme_font_override("font", _font_bold)
		d_lbl.add_theme_font_size_override("font_size", 8)
		d_lbl.add_theme_color_override("font_color", diff_cols.get(diff_str, Color("#B45309")) as Color)
		cv.add_child(d_lbl)

		var n_lbl: Label = Label.new()
		n_lbl.text = str(sc.get("name", sid))
		ThemePreset.apply_font_token(n_lbl, "heading", 11)
		n_lbl.add_theme_color_override("font_color", Color("#1E293B"))
		cv.add_child(n_lbl)

		var stat_lbl: Label = Label.new()
		stat_lbl.text = "초기자금: %d만 원\n평균 OVR: %d | 평균 %d세\nS급 유망주: %d명" % [
			int(sc.get("initial_funds", 3500)),
			int(sc.get("base_ovr", 70)),
			int(sc.get("avg_age", 24)),
			int(sc.get("s_potential_rookies", 0))
		]
		ThemePreset.apply_font_token(stat_lbl, "stat", 8)
		stat_lbl.add_theme_color_override("font_color", Color("#0284C7"))
		cv.add_child(stat_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = str(sc.get("description", ""))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ThemePreset.apply_font_token(desc_lbl, "body", 8)
		desc_lbl.add_theme_color_override("font_color", Color("#475569"))
		cv.add_child(desc_lbl)

		var pick_btn: Button = Button.new()
		pick_btn.text = "선택"
		InputHandler.ensure_touch_target(pick_btn, 140.0, 28.0)
		pick_btn.add_theme_font_override("font", _font_bold)
		pick_btn.add_theme_font_size_override("font_size", 9)
		_style_button(pick_btn, false)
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
	slot_lbl.text = "슬롯:"
	ThemePreset.apply_font_token(slot_lbl, "section", 8)
	slot_lbl.add_theme_color_override("font_color", Color("#1E293B"))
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
	_confirm_start_btn.add_theme_font_override("font", _font_bold)
	_confirm_start_btn.add_theme_font_size_override("font_size", 11)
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
	_refresh_division_buttons()


func _refresh_division_buttons() -> void:
	var is_w: bool = (_selected_division == "women")
	ThemePreset.apply_button_theme(_btn_div_women, preset, is_w, is_w)
	ThemePreset.apply_button_theme(_btn_div_men, preset, not is_w, false)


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
		ThemePreset.apply_button_theme(pb, preset, sel, true)
	var has_sel: bool = (_selected_scenario_id != "")
	var div_lbl: String = LeagueRosterDB.get_division_label(_selected_division)
	_confirm_start_btn.disabled = not has_sel
	_confirm_start_btn.text = "%s · 구단 창단 시작" % div_lbl if has_sel else "시나리오를 먼저 선택하세요"
	ThemePreset.apply_button_theme(_confirm_start_btn, preset, has_sel, true, true)


func _refresh_slot_pick_buttons() -> void:
	var sm: Object = get_node_or_null("/root/SaveManager")
	for s_num in [1, 2, 3]:
		if not _slot_pick_btns.has(s_num):
			continue
		var btn: Button = _slot_pick_btns[s_num] as Button
		var has_s: bool = (sm != null and bool(sm.call("has_save", s_num)))
		btn.text = "슬롯%d%s" % [s_num, "(기존)" if has_s else "(빈칸)"]
		ThemePreset.apply_button_theme(btn, preset, _selected_slot_id == s_num, false)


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
	if is_en and _club_name_edit.text.strip_edges() == "블루 스톰 VC":
		_club_name_edit.text = "Blue Storm VC"
	elif (not is_en) and _club_name_edit.text.strip_edges() == "Blue Storm VC":
		_club_name_edit.text = "블루 스톰 VC"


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
			if is_en and disp_club == "블루 스톰 VC":
				disp_club = "Blue Storm VC"
			_btn_continue.disabled = false
			_btn_continue.text = "%s (%d · %s)" % [
				_tr("continue_slots", "이어하기"),
				count_used,
				disp_club
			]
			_style_button(_btn_continue, true)
			return
	_btn_continue.disabled = true
	_btn_continue.text = _tr("continue_none", "이어하기 (저장된 커리어 없음)")
	_style_button(_btn_continue, false)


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
		cname = "블루 스톰 VC"
	gs.call("new_career", scenario_id, _selected_slot_id, cname, _selected_division)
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
	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		# 따뜻한 우드 미니 코트 배경 배너 (y: 88..206)
		var court_rect: Rect2 = Rect2(110, 88, 420, 118)
		draw_rect(Rect2(102, 82, 436, 130), Color("#E87A5D"))
		draw_rect(court_rect, Color("#E2A45E"))
		for i in range(4):
			if i % 2 == 1:
				draw_rect(Rect2(110, 88 + float(i) * 29.5, 420, 29.5), Color("#DA9952"))
		draw_rect(Rect2(250, 88, 140, 118), Color("#D28E47"))
		draw_rect(court_rect, Color("#FFFDF8"), false, 2.0)
		draw_line(Vector2(250, 88), Vector2(250, 206), Color("#FFFDF8"), 1.5)
		draw_line(Vector2(390, 88), Vector2(390, 206), Color("#FFFDF8"), 1.5)
		draw_line(Vector2(320, 82), Vector2(320, 212), Color("#FFFFFF"), 3.0)

		var anim_t: float = float(Time.get_ticks_msec()) * 0.001
		# 도트 규칙 옵션 A: 정수 배 2x (96px = 48 * 0.5 * 4.0) SD 마스코트 대치
		CourtRenderer.draw_sd_character_sprite(
			self, Vector2(216, 198),
			Color("#2563EB"), Color("#1E3A8A"), Color("#FFFFFF"), Color("#131E33"),
			Color("#F6C9A5"), Color("#1E2430"), 1.0, "spike", 4.0,
			0, 1, anim_t
		)
		CourtRenderer.draw_sd_character_sprite(
			self, Vector2(424, 198),
			Color("#E11D48"), Color("#9F1239"), Color("#FDE047"), Color("#3B1020"),
			Color("#EAB38A"), Color("#5C3622"), -1.0, "block", 4.0,
			3, 2, anim_t + 0.8
		)
		# 중앙 네트 위 배구공 (곡선 패널 무늬)
		var bc: Vector2 = Vector2(320.0, 116.0)
		draw_circle(bc, 9.5, Color("#0F172A"))
		draw_circle(bc, 8.0, Color("#FFFDF7"))
		draw_arc(bc + Vector2(-4.0, 2.0), 7.5, -1.3, 0.9, 10, Color("#2563EB"), 2.5)
		draw_arc(bc + Vector2(4.0, -2.0), 7.5, 1.8, 4.0, 10, Color("#FACC15"), 2.5)
		draw_arc(bc + Vector2(-3.5, 0.0), 6.5, -1.1, 1.1, 10, Color("#0F172A"), 1.2)
		draw_arc(bc + Vector2(3.5, 0.0), 6.5, 2.0, 4.2, 10, Color("#0F172A"), 1.2)
		draw_arc(bc + Vector2(0.0, 4.5), 6.0, 3.6, 5.8, 10, Color("#0F172A"), 1.2)
		draw_circle(bc, 8.5, Color("#0F172A"), false, 1.2)
