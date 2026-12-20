class_name SettingsModal
extends PanelContainer

## 환경 설정 모달 (SFX/BGM 음소거·볼륨, 기본 경기 배속, 연출 스킵, Google/게스트 계정, 타이틀 복귀)
## .agents/rules/ui-ux-pixel-standards.md 기준 다크 픽셀 테마 적용

signal closed()
signal settings_changed(settings: Dictionary)
signal guide_requested()
signal hall_of_fame_requested()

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
var _acc_status_lbl: Label = Label.new()
var _acc_google_btn: Button = Button.new()
var _acc_guest_btn: Button = Button.new()
var _acc_logout_btn: Button = Button.new()
var _acc_msg_lbl: Label = Label.new()
var _util_row_card: PanelContainer = null
var _guide_btn: Button = Button.new()
var _hof_btn: Button = Button.new()
var _title_return_btn: Button = Button.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -190.0
	offset_right = 190.0
	offset_top = -158.0
	offset_bottom = 158.0
	visible = false
	z_index = 69
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ThemePreset.attach_modal_dimmer(self, 0.78)

	var outer_v: VBoxContainer = VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 5)
	add_child(outer_v)

	# 헤더 바 (다크 네이비 + 시안 SectionHeader)
	var hdr: PanelContainer = PanelContainer.new()
	hdr.theme_type_variation = &"HudPanel"
	outer_v.add_child(hdr)

	var hdr_r: HBoxContainer = HBoxContainer.new()
	hdr_r.add_theme_constant_override("separation", 6)
	hdr.add_child(hdr_r)

	_title_lbl.text = "환경 설정"
	_title_lbl.theme_type_variation = &"SectionHeader"
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_r.add_child(_title_lbl)

	_close_btn.text = "닫기 [X]"
	_close_btn.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(_close_btn, 58.0, 22.0)
	_close_btn.add_theme_font_size_override("font_size", 8)
	_close_btn.pressed.connect(close)
	hdr_r.add_child(_close_btn)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer_v.add_child(scroll)

	var body_pad: MarginContainer = MarginContainer.new()
	body_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_pad.add_theme_constant_override("margin_right", 12)
	scroll.add_child(body_pad)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 4)
	body_pad.add_child(root_v)

	# 1. 효과음(SFX)
	var sfx_card: PanelContainer = _make_row_card(root_v)
	var sfx_r: HBoxContainer = HBoxContainer.new()
	sfx_r.add_theme_constant_override("separation", 5)
	sfx_card.add_child(sfx_r)

	_sfx_lbl.text = "효과음 (SFX)"
	_sfx_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sfx_lbl.add_theme_font_size_override("font_size", 8)
	_sfx_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
	sfx_r.add_child(_sfx_lbl)

	InputHandler.ensure_touch_target(_sfx_mute_btn, 52.0, 22.0)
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
	bgm_r.add_theme_constant_override("separation", 5)
	bgm_card.add_child(bgm_r)

	_bgm_lbl.text = "배경음악 (BGM)"
	_bgm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bgm_lbl.add_theme_font_size_override("font_size", 8)
	_bgm_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
	bgm_r.add_child(_bgm_lbl)

	InputHandler.ensure_touch_target(_bgm_mute_btn, 52.0, 22.0)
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
	spd_r.add_theme_constant_override("separation", 4)
	spd_card.add_child(spd_r)

	_spd_lbl.text = "기본 경기 배속"
	_spd_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spd_lbl.add_theme_font_size_override("font_size", 8)
	_spd_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
	spd_r.add_child(_spd_lbl)

	for sp_val in [0.75, 1.0, 1.5, 2.0]:
		var btn: Button = Button.new()
		btn.text = ("%.2fx" % sp_val) if sp_val == 0.75 else ("%.1fx" % sp_val)
		InputHandler.ensure_touch_target(btn, 40.0, 22.0)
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
	_lang_lbl.add_theme_font_size_override("font_size", 8)
	_lang_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
	lang_r.add_child(_lang_lbl)

	_lang_ko_btn.text = "한국어"
	_lang_en_btn.text = "English"
	for lb in [_lang_ko_btn, _lang_en_btn]:
		InputHandler.ensure_touch_target(lb, 64.0, 22.0)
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
	_intro_lbl.add_theme_font_size_override("font_size", 8)
	_intro_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
	intro_r.add_child(_intro_lbl)

	InputHandler.ensure_touch_target(_intro_skip_btn, 96.0, 22.0)
	_intro_skip_btn.add_theme_font_size_override("font_size", 8)
	_intro_skip_btn.pressed.connect(func() -> void:
		var cur_sk: bool = bool(_get_settings().get("skip_match_intro", false))
		_apply_patch({"skip_match_intro": not cur_sk})
	)
	intro_r.add_child(_intro_skip_btn)

	# 5. 계정 관리 (Google / 게스트 / 로그아웃 — 메인 상단바에서 격리)
	var acc_card: PanelContainer = _make_row_card(root_v)
	var acc_v: VBoxContainer = VBoxContainer.new()
	acc_v.add_theme_constant_override("separation", 4)
	acc_card.add_child(acc_v)

	var acc_top: HBoxContainer = HBoxContainer.new()
	acc_top.add_theme_constant_override("separation", 5)
	acc_v.add_child(acc_top)

	var acc_title: Label = Label.new()
	acc_title.text = "계정"
	acc_title.add_theme_font_size_override("font_size", 8)
	acc_title.add_theme_color_override("font_color", LockerHubFormatter.COL_CYAN)
	acc_top.add_child(acc_title)

	_acc_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_acc_status_lbl.clip_text = true
	_acc_status_lbl.theme_type_variation = &"MutedLabel"
	acc_top.add_child(_acc_status_lbl)

	var acc_btns: HBoxContainer = HBoxContainer.new()
	acc_btns.add_theme_constant_override("separation", 4)
	acc_v.add_child(acc_btns)

	_acc_google_btn.text = "Google 로그인"
	_acc_google_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	InputHandler.ensure_touch_target(_acc_google_btn, 76.0, 22.0)
	_acc_google_btn.add_theme_font_size_override("font_size", 7)
	_acc_google_btn.pressed.connect(_on_google_login_pressed)
	acc_btns.add_child(_acc_google_btn)

	_acc_guest_btn.text = "게스트 전환"
	_acc_guest_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	InputHandler.ensure_touch_target(_acc_guest_btn, 68.0, 22.0)
	_acc_guest_btn.add_theme_font_size_override("font_size", 7)
	_acc_guest_btn.pressed.connect(_on_guest_login_pressed)
	acc_btns.add_child(_acc_guest_btn)

	_acc_logout_btn.text = "로그아웃"
	_acc_logout_btn.theme_type_variation = &"DangerButton"
	InputHandler.ensure_touch_target(_acc_logout_btn, 58.0, 22.0)
	_acc_logout_btn.add_theme_font_size_override("font_size", 7)
	_acc_logout_btn.pressed.connect(_on_logout_pressed)
	acc_btns.add_child(_acc_logout_btn)

	_acc_msg_lbl.visible = false
	_acc_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_acc_msg_lbl.add_theme_font_size_override("font_size", 7)
	_acc_msg_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_GOLD)
	acc_v.add_child(_acc_msg_lbl)

	# 6. 가이드 · 명예의 전당 (HubView 진입 시 노출)
	_util_row_card = _make_row_card(root_v)
	var util_r: HBoxContainer = HBoxContainer.new()
	util_r.add_theme_constant_override("separation", 6)
	_util_row_card.add_child(util_r)

	var util_lbl: Label = Label.new()
	util_lbl.text = "도움말 & 기록"
	util_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	util_lbl.add_theme_font_size_override("font_size", 8)
	util_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
	util_r.add_child(util_lbl)

	_guide_btn.text = "가이드 (?)"
	_guide_btn.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(_guide_btn, 68.0, 22.0)
	_guide_btn.add_theme_font_size_override("font_size", 8)
	_guide_btn.pressed.connect(func() -> void:
		close()
		guide_requested.emit()
	)
	util_r.add_child(_guide_btn)

	_hof_btn.text = "명예의 전당"
	_hof_btn.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(_hof_btn, 74.0, 22.0)
	_hof_btn.add_theme_font_size_override("font_size", 8)
	_hof_btn.pressed.connect(func() -> void:
		close()
		hall_of_fame_requested.emit()
	)
	util_r.add_child(_hof_btn)

	# 7. 하단 타이틀 복귀 버튼 (HubView 진입 시 노출)
	_title_return_btn.text = "저장 후 타이틀 화면으로 돌아가기"
	_title_return_btn.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(_title_return_btn, 212.0, 24.0)
	_title_return_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_title_return_btn.add_theme_font_size_override("font_size", 8)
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
	outer_v.add_child(_title_return_btn)


func _make_row_card(parent_v: VBoxContainer) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.theme_type_variation = &"CardPanel"
	parent_v.add_child(p)
	return p


func _add_vol_stepper(row: HBoxContainer, lbl: Label, on_step: Callable) -> void:
	var minus_b: Button = Button.new()
	minus_b.text = "-"
	minus_b.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(minus_b, 24.0, 22.0)
	minus_b.pressed.connect(func() -> void: on_step.call(-0.15))
	row.add_child(minus_b)

	lbl.custom_minimum_size = Vector2(34.0, 0.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", ThemePreset.create_stat_font(true))
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_CYAN)
	row.add_child(lbl)

	var plus_b: Button = Button.new()
	plus_b.text = "+"
	plus_b.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(plus_b, 24.0, 22.0)
	plus_b.pressed.connect(func() -> void: on_step.call(0.15))
	row.add_child(plus_b)


func open(show_return_to_title: bool = false) -> void:
	_show_title_btn = show_return_to_title
	_acc_msg_lbl.visible = false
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


func _on_google_login_pressed() -> void:
	var snd: Object = get_node_or_null("/root/SoundManager")
	if snd != null:
		snd.call("play_click")
	var res: Dictionary = AuthManager.login_google(func(ok: bool, _pid: String) -> void:
		if not is_inside_tree():
			return
		_acc_msg_lbl.text = ("Google 로그인 완료 · %s" % AuthManager.display_name()) if ok else ("Google 로그인 실패 (%s)" % AuthManager.last_debug_info())
		_acc_msg_lbl.visible = true
		_refresh_account_ui()
	)
	if not bool(res.get("ok", false)):
		_acc_msg_lbl.text = "Play Games 미연결 (%s)" % str(res.get("debug", AuthManager.last_debug_info()))
		_acc_msg_lbl.visible = true
	_refresh_account_ui()


func _on_guest_login_pressed() -> void:
	var snd: Object = get_node_or_null("/root/SoundManager")
	if snd != null:
		snd.call("play_click")
	AuthManager.login_guest()
	_acc_msg_lbl.text = "게스트 계정으로 전환했습니다."
	_acc_msg_lbl.visible = true
	_refresh_account_ui()


func _on_logout_pressed() -> void:
	var snd: Object = get_node_or_null("/root/SoundManager")
	if snd != null:
		snd.call("play_click")
	AuthManager.logout()
	_acc_msg_lbl.text = "로그아웃했습니다."
	_acc_msg_lbl.visible = true
	_refresh_account_ui()


func _refresh_account_ui() -> void:
	var logged_in: bool = AuthManager.is_logged_in()
	var prov: String = AuthManager.provider()
	_acc_status_lbl.text = AuthManager.account_summary() if logged_in else "로그인되지 않음"
	_acc_google_btn.disabled = (prov == AuthManager.PROVIDER_GOOGLE)
	_acc_google_btn.theme_type_variation = &"TabActive" if (prov == AuthManager.PROVIDER_GOOGLE) else &"Button"
	_acc_guest_btn.disabled = (prov == AuthManager.PROVIDER_GUEST)
	_acc_guest_btn.theme_type_variation = &"TabActive" if (prov == AuthManager.PROVIDER_GUEST) else &"Button"
	_acc_logout_btn.disabled = not logged_in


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
	_sfx_mute_btn.theme_type_variation = &"SubtleButton" if sfx_m else &"TabActive"
	_sfx_vol_lbl.text = "%d%%" % roundi(float(st.get("sfx_volume", 0.65)) * 100.0)

	_bgm_mute_btn.text = _tr("muted_label", "음소거") if bgm_m else _tr("on_label", "켜짐")
	_bgm_mute_btn.theme_type_variation = &"SubtleButton" if bgm_m else &"TabActive"
	_bgm_vol_lbl.text = "%d%%" % roundi(float(st.get("bgm_volume", 0.45)) * 100.0)

	var cur_spd: float = float(st.get("match_speed", 1.0))
	for sp_var in _speed_btns.keys():
		var sp_f: float = float(sp_var)
		var btn: Button = _speed_btns[sp_var] as Button
		btn.theme_type_variation = &"TabActive" if is_equal_approx(sp_f, cur_spd) else &"SubtleButton"

	var cur_loc: String = str(st.get("locale", "ko"))
	_lang_ko_btn.theme_type_variation = &"TabActive" if cur_loc == "ko" else &"SubtleButton"
	_lang_en_btn.theme_type_variation = &"TabActive" if cur_loc == "en" else &"SubtleButton"

	var skip_intro: bool = bool(st.get("skip_match_intro", false))
	_intro_lbl.text = "MATCH ENTRANCE" if cur_loc == "en" else "경기 선수 입장 연출"
	_intro_skip_btn.text = ("AUTO SKIP" if cur_loc == "en" else "자동 스킵 ON") if skip_intro else ("PLAY (4s)" if cur_loc == "en" else "연출 재생 (4초)")
	_intro_skip_btn.theme_type_variation = &"ConfirmButton" if skip_intro else &"TabActive"

	_refresh_account_ui()
	if _util_row_card != null:
		_util_row_card.visible = _show_title_btn
	_title_return_btn.visible = _show_title_btn
