class_name PlayerDetailModal
extends PanelContainer

## SD 캐릭터 터치 시 열리는 선수 상세 능력치 팝업 (확대 SD + 포지션/나이/잠재력 + 6대 게이지 + 선택형 매각 버튼)
## 다크 픽셀 테마 적용

signal closed()

const POT_COLORS: Dictionary = {
	"S": Color("#F5B731"), "A": Color("#A855F7"), "B": Color("#22B8CF"), "C": Color("#94A3B8")
}

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)

var _title_lbl: Label = Label.new()
var _portrait: SdPortrait = SdPortrait.new(88.0)
var _info_vbox: VBoxContainer = VBoxContainer.new()
var _gauge_vbox: VBoxContainer = VBoxContainer.new()
var _live_bar: Label = Label.new()
var _action_row: HBoxContainer = HBoxContainer.new()
var _sell_btn: Button = Button.new()
var _sell_cb: Callable = Callable()


func _init() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -224.0
	offset_right = 224.0
	offset_top = -142.0
	offset_bottom = 142.0
	custom_minimum_size = Vector2(448, 284)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 50
	ThemePreset.attach_modal_dimmer(self, 0.78)

	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 5)
	add_child(root)

	var hdr: PanelContainer = PanelContainer.new()
	hdr.theme_type_variation = &"HudPanel"
	root.add_child(hdr)

	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	hdr.add_child(head)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.theme_type_variation = &"SectionHeader"
	_title_lbl.add_theme_font_size_override("font_size", 10)
	head.add_child(_title_lbl)

	var x_btn: Button = Button.new()
	x_btn.text = "닫기 [X]"
	x_btn.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(x_btn, 58.0, 22.0)
	x_btn.add_theme_font_size_override("font_size", 8)
	x_btn.pressed.connect(close)
	head.add_child(x_btn)

	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	var left_card: PanelContainer = PanelContainer.new()
	left_card.theme_type_variation = &"CardPanel"
	left_card.custom_minimum_size = Vector2(142, 0)
	body.add_child(left_card)

	var left: VBoxContainer = VBoxContainer.new()
	left.add_theme_constant_override("separation", 2)
	left_card.add_child(left)
	_portrait.show_bg = false
	_portrait.clickable = false
	_portrait.animate = true
	_portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left.add_child(_portrait)
	_info_vbox.add_theme_constant_override("separation", 2)
	left.add_child(_info_vbox)

	var right_card: PanelContainer = PanelContainer.new()
	right_card.theme_type_variation = &"CardPanel"
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right_card)

	_gauge_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gauge_vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gauge_vbox.add_theme_constant_override("separation", 5)
	right_card.add_child(_gauge_vbox)

	_live_bar.visible = false
	_live_bar.add_theme_font_override("font", _font_bold)
	_live_bar.add_theme_font_size_override("font_size", 8)
	_live_bar.add_theme_color_override("font_color", LockerHubFormatter.COL_CYAN)
	_live_bar.add_theme_stylebox_override("normal", LockerHubFormatter.make_dark_row_style(LockerHubFormatter.COL_BG_DEEP, LockerHubFormatter.COL_CYAN, 1))
	root.add_child(_live_bar)

	# 하단 액션 바 (이적시장 진입 시에만 안전한 매각 DangerButton 노출)
	_action_row.visible = false
	_action_row.alignment = BoxContainer.ALIGNMENT_END
	_action_row.add_theme_constant_override("separation", 6)
	root.add_child(_action_row)

	var sell_hint: Label = Label.new()
	sell_hint.text = "※ 매각은 확인 팝업을 거쳐 진행됩니다."
	sell_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_hint.theme_type_variation = &"MutedLabel"
	sell_hint.add_theme_font_size_override("font_size", 7)
	_action_row.add_child(sell_hint)

	_sell_btn.text = "매각"
	_sell_btn.theme_type_variation = &"DangerButton"
	InputHandler.ensure_touch_target(_sell_btn, 98.0, 24.0)
	_sell_btn.add_theme_font_size_override("font_size", 8)
	_sell_btn.pressed.connect(func() -> void:
		var cb: Callable = _sell_cb
		if cb.is_valid():
			close()
			cb.call()
	)
	_action_row.add_child(_sell_btn)


func close() -> void:
	visible = false
	_action_row.visible = false
	_sell_cb = Callable()
	closed.emit()


func configure_sell_action(label_txt: String, is_disabled: bool, on_sell: Callable, tip: String = "") -> void:
	_sell_btn.theme_type_variation = &"DangerButton"
	_sell_btn.text = label_txt
	_sell_btn.disabled = is_disabled
	_sell_btn.tooltip_text = tip
	_sell_cb = on_sell
	_action_row.visible = true
	var hint_lbl: Label = _action_row.get_child(0) as Label
	if hint_lbl != null:
		hint_lbl.text = "※ 매각은 확인 팝업을 거쳐 진행됩니다."


func configure_custom_action(label_txt: String, variation: StringName, is_disabled: bool, on_action: Callable, hint_txt: String = "", tip: String = "") -> void:
	_sell_btn.theme_type_variation = variation
	_sell_btn.text = label_txt
	_sell_btn.disabled = is_disabled
	_sell_btn.tooltip_text = tip
	_sell_cb = on_action
	_action_row.visible = true
	var hint_lbl: Label = _action_row.get_child(0) as Label
	if hint_lbl != null:
		hint_lbl.text = hint_txt


func open_player(p: Dictionary, is_away: bool = false, effective_stats: Dictionary = {}, hide_unscouted: bool = false, live_stat_text: String = "") -> void:
	_action_row.visible = false
	_sell_cb = Callable()
	_portrait.configure_player(p, is_away, "idle")
	var pos_str: String = str(p.get("pos", "OH"))
	var nick: String = str(p.get("nickname", ""))
	var nick_str: String = "  「%s」" % nick if nick != "" else ""
	_title_lbl.text = "[%s] #%d %s%s" % [pos_str, int(p.get("num", 0)), str(p.get("name", "선수")), nick_str]

	ThemePreset.clear_children(_info_vbox)
	var pot: String = str(p.get("potential", "C"))
	var pot_txt: String = "? (미조사)" if hide_unscouted else pot
	var pot_col: Color = LockerHubFormatter.COL_MUTED if hide_unscouted else (POT_COLORS.get(pot, LockerHubFormatter.COL_MUTED) as Color)
	_add_info("나이: %d세" % int(p.get("age", 22)), LockerHubFormatter.COL_TEXT)
	_add_info("잠재력: %s" % pot_txt, pot_col)
	if not hide_unscouted:
		var st_cur: Dictionary = p.get("stats", {}) as Dictionary
		var cur_ovr: int = GrowthSystem.calc_ovr(p)
		if p.has("initial_ovr"):
			var init_ovr: int = int(p.get("initial_ovr", cur_ovr))
			var diff: int = cur_ovr - init_ovr
			if diff > 0:
				_add_info("OVR %d (입단 대비 ▲ +%d)" % [cur_ovr, diff], LockerHubFormatter.COL_GREEN)
			else:
				_add_info("현재 OVR: %d" % cur_ovr, LockerHubFormatter.COL_GOLD)
		else:
			_add_info("현재 OVR: %d" % cur_ovr, LockerHubFormatter.COL_GOLD)
		var gr: Dictionary = GrowthSystem.ensure_growth(p.duplicate(true))
		var trend: String = GrowthSystem.trend_arrow(p)
		var trend_col: Color = LockerHubFormatter.COL_GREEN if trend.begins_with("▲") else (LockerHubFormatter.COL_RED if trend == "▼" else LockerHubFormatter.COL_MUTED)
		_add_info("성장: Lv.%d %s (%d/%d)" % [int(gr.get("level", 1)), trend, int(gr.get("xp", 0)), GrowthSystem.XP_PER_LEVEL], trend_col)
		var _unused_st: Dictionary = st_cur
	_add_info("주급: %s" % ThemePreset.format_money(int(p.get("wage", 0))), LockerHubFormatter.COL_MUTED)

	_live_bar.visible = (live_stat_text != "" and not hide_unscouted)
	if _live_bar.visible:
		_live_bar.text = "오늘 경기 기록: %s" % live_stat_text
	if not hide_unscouted:
		var names: Array[String] = []
		var disp_val: Variant = p.get("display_traits", [])
		if typeof(disp_val) == TYPE_ARRAY and not (disp_val as Array).is_empty():
			for dv in (disp_val as Array):
				names.append(str(dv))
		else:
			var dm: Node = get_node_or_null("/root/DataManager")
			for t_var in (p.get("traits", []) as Array):
				var tid: String = str(t_var)
				var tn: String = tid
				if dm != null:
					var td: Dictionary = dm.call("get_trait", tid) as Dictionary
					tn = str(td.get("name", tid))
				names.append(tn)
		_add_info("특성: %s" % (", ".join(names) if not names.is_empty() else "없음"), LockerHubFormatter.COL_GOLD)
		var bio_txt: String = str(p.get("bio", ""))
		if bio_txt != "":
			var bio_short: String = bio_txt.substr(0, 42) + ("..." if bio_txt.length() > 42 else "")
			var bio_card: PanelContainer = PanelContainer.new()
			bio_card.add_theme_stylebox_override("panel", LockerHubFormatter.make_dark_row_style(LockerHubFormatter.COL_BG_DEEP, LockerHubFormatter.COL_OUTLINE, 1))
			_info_vbox.add_child(bio_card)
			var bio_lbl: Label = Label.new()
			bio_lbl.text = bio_short
			bio_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bio_lbl.custom_minimum_size = Vector2(114, 0)
			bio_lbl.add_theme_font_size_override("font_size", 7)
			bio_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_MUTED)
			bio_card.add_child(bio_lbl)

	ThemePreset.clear_children(_gauge_vbox)
	var st: Dictionary = p.get("stats", {}) as Dictionary
	var pub: Dictionary = p.get("public_stats", {}) as Dictionary
	var stam: float = float(p.get("stamina", 100.0))
	if hide_unscouted:
		_add_gauge("점프", float(pub.get("jmp", st.get("jmp", 60))), -1.0, Color("#A855F7"), false)
		_add_gauge("스피드", float(pub.get("spd", st.get("spd", 60))), -1.0, LockerHubFormatter.COL_CYAN, false)
		_add_gauge("체력", float(pub.get("sta", st.get("sta", 60))), -1.0, LockerHubFormatter.COL_GREEN, false)
		_add_gauge("세부 스탯 (미조사)", 0.0, -1.0, LockerHubFormatter.COL_MUTED, true)
	else:
		_add_gauge("공격", _avg(st, ["pwr", "tec"]), _eff_avg(effective_stats, ["pwr", "tec"]), Color("#F9691A"), false)
		_add_gauge("수비", _avg(st, ["rcv", "dig"]), _eff_avg(effective_stats, ["rcv", "dig"]), LockerHubFormatter.COL_CYAN, false)
		_add_gauge("토스", _avg(st, ["set"]), _eff_avg(effective_stats, ["set"]), Color("#14B8A6"), false)
		_add_gauge("서브", _avg(st, ["srv"]), _eff_avg(effective_stats, ["srv"]), LockerHubFormatter.COL_GOLD, false)
		_add_gauge("블로킹", _avg(st, ["blk"]), _eff_avg(effective_stats, ["blk"]), Color("#A855F7"), false)
		var sta_col: Color = LockerHubFormatter.get_stamina_color(stam)
		_add_gauge("체력", stam, -1.0, sta_col, false)
		_add_xp_gauge(p)
	visible = true


func _add_info(txt: String, col: Color) -> void:
	var l: Label = Label.new()
	l.text = txt
	l.add_theme_font_override("font", _font_bold)
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", col)
	_info_vbox.add_child(l)


func _add_gauge(label_txt: String, base_val: float, eff_val: float, bar_col: Color, locked: bool) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_gauge_vbox.add_child(row)

	var name_lbl: Label = Label.new()
	name_lbl.text = label_txt
	name_lbl.custom_minimum_size = Vector2(52, 0)
	name_lbl.add_theme_font_override("font", _font_bold)
	name_lbl.add_theme_font_size_override("font_size", 8)
	name_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
	row.add_child(name_lbl)

	var bar: ProgressBar = ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 0.0 if locked else clampf(base_val, 0.0, 100.0)
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(120, 9)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var st_pair: Dictionary = LockerHubFormatter.make_stamina_bar_style(bar_col)
	bar.add_theme_stylebox_override("background", st_pair["bg"] as StyleBoxFlat)
	bar.add_theme_stylebox_override("fill", st_pair["fill"] as StyleBoxFlat)
	row.add_child(bar)

	var val_lbl: Label = Label.new()
	val_lbl.custom_minimum_size = Vector2(48, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if locked:
		val_lbl.text = "?"
		val_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_MUTED)
	elif eff_val >= 0.0 and absi(roundi(eff_val) - roundi(base_val)) >= 1:
		val_lbl.text = "%d→%d" % [roundi(base_val), roundi(eff_val)]
		val_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_GOLD if eff_val > base_val else LockerHubFormatter.COL_RED)
	else:
		val_lbl.text = "%d" % roundi(base_val)
		val_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
	val_lbl.add_theme_font_override("font", ThemePreset.create_stat_font(true))
	val_lbl.add_theme_font_size_override("font_size", 8)
	row.add_child(val_lbl)


func _add_xp_gauge(p: Dictionary) -> void:
	var gr: Dictionary = GrowthSystem.ensure_growth(p.duplicate(true))
	var xp_cur: int = int(gr.get("xp", 0))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_gauge_vbox.add_child(row)
	var name_lbl: Label = Label.new()
	name_lbl.text = "성장 XP"
	name_lbl.custom_minimum_size = Vector2(52, 0)
	name_lbl.add_theme_font_override("font", _font_bold)
	name_lbl.add_theme_font_size_override("font_size", 8)
	name_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_CYAN)
	row.add_child(name_lbl)
	var bar: ProgressBar = ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = float(GrowthSystem.XP_PER_LEVEL)
	bar.value = clampf(float(xp_cur), 0.0, float(GrowthSystem.XP_PER_LEVEL))
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(120, 9)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var st_pair: Dictionary = LockerHubFormatter.make_stamina_bar_style(LockerHubFormatter.COL_CYAN)
	bar.add_theme_stylebox_override("background", st_pair["bg"] as StyleBoxFlat)
	bar.add_theme_stylebox_override("fill", st_pair["fill"] as StyleBoxFlat)
	row.add_child(bar)
	var val_lbl: Label = Label.new()
	val_lbl.custom_minimum_size = Vector2(48, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.text = "%d/%d" % [xp_cur, GrowthSystem.XP_PER_LEVEL]
	val_lbl.add_theme_font_override("font", ThemePreset.create_stat_font(true))
	val_lbl.add_theme_font_size_override("font_size", 8)
	val_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_CYAN)
	row.add_child(val_lbl)


func _avg(st: Dictionary, keys: Array) -> float:
	var total: float = 0.0
	for k in keys:
		total += float(st.get(str(k), 50))
	return total / maxf(1.0, float(keys.size()))


func _eff_avg(eff: Dictionary, keys: Array) -> float:
	if eff.is_empty():
		return -1.0
	var total: float = 0.0
	for k in keys:
		if not eff.has(str(k)):
			return -1.0
		total += float(eff[str(k)])
	return total / maxf(1.0, float(keys.size()))
