class_name SettingsModal
extends PanelContainer

## 환경 설정 모달 (SFX/BGM 음소거·볼륨, 기본 경기 배속, 언어 한국어/English, 타이틀 복귀)

signal closed()
signal settings_changed(settings: Dictionary)

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _show_title_btn: bool = false

var _title_lbl: Label = Label.new()
var _close_btn: Button = Button.new()
var _sfx_lbl: Label = Label.new()
var _bgm_lbl: Label = Label.new()
var _spd_lbl: Label = Label.new()
var _lang_lbl: Label = Label.new()
var _sfx_mute_btn: Button = Button.new()
var _sfx_vol_lbl: Label = Label.new()
var _bgm_mute_btn: Button = Button.new()
var _bgm_vol_lbl: Label = Label.new()
var _speed_btns: Dictionary = {}
var _lang_ko_btn: Button = Button.new()
var _lang_en_btn: Button = Button.new()
var _intro_lbl: Label = Label.new()
var _intro_skip_btn: Button = Button.new()
var _title_return_btn: Button = Button.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -182.0
	offset_right = 182.0
	offset_top = -148.0
	offset_bottom = 148.0
	visible = false
	z_index = 69
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_stylebox_override("panel", ThemePreset.make_flush_modal_style(Color("#F8FAFC"), Color("#1E3A5F")))
	ThemePreset.attach_modal_dimmer(self, 0.76)

	var outer_v: VBoxContainer = VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 0)
	add_child(outer_v)

	var hdr: PanelContainer = PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#06B6D4"), true))
	outer_v.add_child(hdr)

	var hdr_r: HBoxContainer = HBoxContainer.new()
	hdr_r.add_theme_constant_override("separation", 6)
	hdr.add_child(hdr_r)

	_title_lbl.text = "환경 설정"
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(_title_lbl, "heading", 12)
	_title_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	hdr_r.add_child(_title_lbl)

	_close_btn.text = "닫기 [X]"
	InputHandler.ensure_touch_target(_close_btn, 60.0, 22.0)
	_close_btn.add_theme_font_size_override("font_size", 8)
	ThemePreset.apply_header_button_theme(_close_btn, preset, false)
	_close_btn.pressed.connect(close)
	hdr_r.add_child(_close_btn)

	var body_pad: MarginContainer = MarginContainer.new()
	body_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_pad.add_theme_constant_override("margin_left", 12)
	body_pad.add_theme_constant_override("margin_right", 12)
	body_pad.add_theme_constant_override("margin_top", 8)
	body_pad.add_theme_constant_override("margin_bottom", 10)
	outer_v.add_child(body_pad)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 5)
	body_pad.add_child(root_v)

	# 1. 효과음(SFX)
	var sfx_card: PanelContainer = _make_row_card(root_v)
	var sfx_r: HBoxContainer = HBoxContainer.new()
	sfx_r.add_theme_constant_override("separation", 6)
	sfx_card.add_child(sfx_r)

	_sfx_lbl.text = "효과음 (SFX)"
	_sfx_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(_sfx_lbl, "section", 9)
	_sfx_lbl.add_theme_color_override("font_color", Color("#0F172A"))
	sfx_r.add_child(_sfx_lbl)

	InputHandler.ensure_touch_target(_sfx_mute_btn, 56.0, 24.0)
	_sfx_mute_btn.add_theme_font_size_override("font_size", 8)
	_sfx_mute_btn.pressed.connect(func() -> void:
		var st: Dictionary = _get_settings()
		_apply_patch({"sfx_muted": not bool(st.get("sfx_muted", false))})
	)
	sfx_r.add_child(_sfx_mute_btn)

	_add_vol_stepper(sfx_r, _sfx_vol_lbl, func(delta_v: float) -> void:
		var st: Dictionary = _get_settings()
		var nv: float = clampf(float(st.get("sfx_volume", 0.65)) + delta_v, 0.0, 1.0)
		_apply_patch({"sfx_volume": nv})
	)

	# 2. 배경음(BGM)
	var bgm_card: PanelContainer = _make_row_card(root_v)
	var bgm_r: HBoxContainer = HBoxContainer.new()
	bgm_r.add_theme_constant_override("separation", 6)
	bgm_card.add_child(bgm_r)

	_bgm_lbl.text = "배경음악 (BGM)"
	_bgm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(_bgm_lbl, "section", 9)
	_bgm_lbl.add_theme_color_override("font_color", Color("#0F172A"))
	bgm_r.add_child(_bgm_lbl)

	InputHandler.ensure_touch_target(_bgm_mute_btn, 56.0, 24.0)
	_bgm_mute_btn.add_theme_font_size_override("font_size", 8)
	_bgm_mute_btn.pressed.connect(func() -> void:
		var st: Dictionary = _get_settings()
		_apply_patch({"bgm_muted": not bool(st.get("bgm_muted", false))})
	)
	bgm_r.add_child(_bgm_mute_btn)

	_add_vol_stepper(bgm_r, _bgm_vol_lbl, func(delta_v: float) -> void:
		var st: Dictionary = _get_settings()
		var nv: float = clampf(float(st.get("bgm_volume", 0.45)) + delta_v, 0.0, 1.0)
		_apply_patch({"bgm_volume": nv})
	)

	# 3. 기본 경기 배속
	var spd_card: PanelContainer = _make_row_card(root_v)
	var spd_r: HBoxContainer = HBoxContainer.new()
	spd_r.add_theme_constant_override("separation", 5)
	spd_card.add_child(spd_r)

	_spd_lbl.text = "기본 경기 배속"
	_spd_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(_spd_lbl, "section", 9)
	_spd_lbl.add_theme_color_override("font_color", Color("#0F172A"))
	spd_r.add_child(_spd_lbl)

	for sp_val in [0.75, 1.0, 1.5, 2.0]:
		var btn: Button = Button.new()
		btn.text = ("%.2fx" % sp_val) if sp_val == 0.75 else ("%.1fx" % sp_val)
		InputHandler.ensure_touch_target(btn, 44.0, 24.0)
		btn.add_theme_font_size_override("font_size", 8)
		var v_pick: float = float(sp_val)
		btn.pressed.connect(func() -> void: _apply_patch({"match_speed": v_pick}))
		spd_r.add_child(btn)
		_speed_btns[v_pick] = btn

	# 4. 언어 설정 (KR / EN) — EN 번역 완료 전까지 숨김
	var lang_card: PanelContainer = _make_row_card(root_v)
	lang_card.visible = LocaleManager.EN_ENABLED
	var lang_r: HBoxContainer = HBoxContainer.new()
	lang_r.add_theme_constant_override("separation", 6)
	lang_card.add_child(lang_r)

	_lang_lbl.text = "언어 / Language"
	_lang_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(_lang_lbl, "section", 9)
	_lang_lbl.add_theme_color_override("font_color", Color("#0F172A"))
	lang_r.add_child(_lang_lbl)

	_lang_ko_btn.text = "한국어"
	_lang_en_btn.text = "English"
	for lb in [_lang_ko_btn, _lang_en_btn]:
		InputHandler.ensure_touch_target(lb, 72.0, 24.0)
		lb.add_theme_font_size_override("font_size", 8)
		lang_r.add_child(lb)
	_lang_ko_btn.pressed.connect(func() -> void: _apply_patch({"locale": "ko"}))
	_lang_en_btn.pressed.connect(func() -> void: _apply_patch({"locale": "en"}))

	# 4-B. 경기 시작 선수 입장 연출 스킵 설정
	var intro_card: PanelContainer = _make_row_card(root_v)
	var intro_r: HBoxContainer = HBoxContainer.new()
	intro_r.add_theme_constant_override("separation", 6)
	intro_card.add_child(intro_r)

	_intro_lbl.text = "경기 선수 입장 연출"
	_intro_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(_intro_lbl, "section", 9)
	_intro_lbl.add_theme_color_override("font_color", Color("#0F172A"))
	intro_r.add_child(_intro_lbl)

	InputHandler.ensure_touch_target(_intro_skip_btn, 108.0, 24.0)
	_intro_skip_btn.add_theme_font_size_override("font_size", 8)
	_intro_skip_btn.pressed.connect(func() -> void:
		var cur_sk: bool = bool(_get_settings().get("skip_match_intro", false))
		_apply_patch({"skip_match_intro": not cur_sk})
	)
	intro_r.add_child(_intro_skip_btn)

	# 5. 하단 타이틀 복귀 버튼 (HubView 진입 시 노출)
	_title_return_btn.text = "저장 후 타이틀 화면으로 돌아가기"
	InputHandler.ensure_touch_target(_title_return_btn, 212.0, 26.0)
	_title_return_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_title_return_btn.add_theme_font_size_override("font_size", 9)
	ThemePreset.apply_ghost_button_theme(_title_return_btn, preset, false)
	_title_return_btn.pressed.connect(func() -> void:
		var gs: Object = get_node_or_null("/root/GameState")
		if gs != null:
			gs.call("save_current")
		visible = false
		if gs != null and gs.has_method("change_scene_smooth"):
			gs.call("change_scene_smooth", "res://ui/Views/TitleView.tscn")
		else:
			get_tree().change_scene_to_file("res://ui/Views/TitleView.tscn")
	)
	root_v.add_child(_title_return_btn)


func _make_row_card(parent_v: VBoxContainer) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(false, Color("#FFFFFF"), Color("#E2E8F0")))
	parent_v.add_child(p)
	return p


func _add_vol_stepper(row: HBoxContainer, lbl: Label, on_step: Callable) -> void:
	var minus_b: Button = Button.new()
	minus_b.text = "-"
	InputHandler.ensure_touch_target(minus_b, 26.0, 24.0)
	ThemePreset.apply_ghost_button_theme(minus_b, preset, false)
	minus_b.pressed.connect(func() -> void: on_step.call(-0.15))
	row.add_child(minus_b)

	lbl.custom_minimum_size = Vector2(38.0, 0.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", ThemePreset.create_stat_font(true))
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", Color("#0284C7"))
	row.add_child(lbl)

	var plus_b: Button = Button.new()
	plus_b.text = "+"
	InputHandler.ensure_touch_target(plus_b, 26.0, 24.0)
	ThemePreset.apply_ghost_button_theme(plus_b, preset, false)
	plus_b.pressed.connect(func() -> void: on_step.call(0.15))
	row.add_child(plus_b)


func open(show_return_to_title: bool = false) -> void:
	_show_title_btn = show_return_to_title
	_refresh_ui()
	visible = true


func close() -> void:
	visible = false
	closed.emit()


func _get_settings() -> Dictionary:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null:
		return (gs.get("user_settings") as Dictionary)
	var sm: Object = get_node_or_null("/root/SaveManager")
	if sm != null:
		return sm.call("load_settings") as Dictionary
	return {"sfx_muted": false, "sfx_volume": 0.65, "bgm_muted": false, "bgm_volume": 0.45, "match_speed": 1.0, "locale": "ko"}


func _apply_patch(patch: Dictionary) -> void:
	var snd: Object = get_node_or_null("/root/SoundManager")
	if snd != null:
		snd.call("play_click")
	var gs: Object = get_node_or_null("/root/GameState")
	var updated: Dictionary = patch
	if gs != null:
		updated = gs.call("apply_and_save_settings", patch) as Dictionary
	_refresh_ui()
	settings_changed.emit(updated)


func _tr(k: String, fb: String) -> String:
	var lm: Object = get_node_or_null("/root/LocaleManager")
	if lm != null:
		return str(lm.call("tr_key", k, fb))
	return fb


func _refresh_ui() -> void:
	var st: Dictionary = _get_settings()
	var sfx_m: bool = bool(st.get("sfx_muted", false))
	var bgm_m: bool = bool(st.get("bgm_muted", false))
	_title_lbl.text = _tr("settings_title", "환경 설정")
	_close_btn.text = _tr("close_btn", "닫기 [X]")
	_sfx_lbl.text = _tr("sfx_label", "효과음 (SFX)")
	_bgm_lbl.text = _tr("bgm_label", "배경음악 (BGM)")
	_spd_lbl.text = _tr("speed_label", "기본 경기 배속")
	_lang_lbl.text = _tr("lang_label", "언어 / Language")
	_title_return_btn.text = _tr("back_to_title", "저장 후 타이틀 화면으로 돌아가기")

	_sfx_mute_btn.text = _tr("muted_label", "음소거") if sfx_m else _tr("on_label", "켜짐")
	ThemePreset.apply_segment_button_theme(_sfx_mute_btn, preset, not sfx_m, Color("#0284C7"), false)
	_sfx_vol_lbl.text = "%d%%" % roundi(float(st.get("sfx_volume", 0.65)) * 100.0)

	_bgm_mute_btn.text = _tr("muted_label", "음소거") if bgm_m else _tr("on_label", "켜짐")
	ThemePreset.apply_segment_button_theme(_bgm_mute_btn, preset, not bgm_m, Color("#0284C7"), false)
	_bgm_vol_lbl.text = "%d%%" % roundi(float(st.get("bgm_volume", 0.45)) * 100.0)

	var cur_spd: float = float(st.get("match_speed", 1.0))
	for sp_var in _speed_btns.keys():
		var sp_f: float = float(sp_var)
		var btn: Button = _speed_btns[sp_var] as Button
		ThemePreset.apply_segment_button_theme(btn, preset, is_equal_approx(sp_f, cur_spd), Color("#2563EB"), false)

	var cur_loc: String = str(st.get("locale", "ko"))
	ThemePreset.apply_segment_button_theme(_lang_ko_btn, preset, cur_loc == "ko", Color("#2563EB"), false)
	ThemePreset.apply_segment_button_theme(_lang_en_btn, preset, cur_loc == "en", Color("#2563EB"), false)

	var skip_intro: bool = bool(st.get("skip_match_intro", false))
	_intro_lbl.text = "MATCH ENTRANCE" if cur_loc == "en" else "경기 선수 입장 연출"
	_intro_skip_btn.text = ("AUTO SKIP" if cur_loc == "en" else "자동 스킵 ON") if skip_intro else ("PLAY (4s)" if cur_loc == "en" else "연출 재생 (4초)")
	ThemePreset.apply_segment_button_theme(_intro_skip_btn, preset, true, Color("#EA580C") if skip_intro else Color("#0284C7"), false)

	_title_return_btn.visible = _show_title_btn
