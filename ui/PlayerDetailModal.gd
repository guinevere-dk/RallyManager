class_name PlayerDetailModal
extends PanelContainer

## SD 캐릭터 터치 시 열리는 선수 상세 능력치 팝업 (확대 SD + 포지션/나이/잠재력 + 6대 게이지)

signal closed()

const POT_COLORS: Dictionary = {
	"S": Color("#EA580C"), "A": Color("#0284C7"), "B": Color("#16A34A"), "C": Color("#64748B")
}

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)

var _title_lbl: Label = Label.new()
var _portrait: SdPortrait = SdPortrait.new(96.0)
var _info_vbox: VBoxContainer = VBoxContainer.new()
var _gauge_vbox: VBoxContainer = VBoxContainer.new()
var _live_bar: Label = Label.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -220.0
	offset_right = 220.0
	offset_top = -138.0
	offset_bottom = 138.0
	custom_minimum_size = Vector2(440, 276)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 50
	add_theme_stylebox_override("panel", ThemePreset.make_flush_modal_style(Color("#F8FAFC"), Color("#1E3A5F")))
	ThemePreset.attach_modal_dimmer(self, 0.76)

	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var hdr: PanelContainer = PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#06B6D4"), true))
	root.add_child(hdr)

	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	hdr.add_child(head)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(_title_lbl, "heading", 11)
	_title_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	head.add_child(_title_lbl)
	var x_btn: Button = Button.new()
	x_btn.text = "닫기 [X]"
	InputHandler.ensure_touch_target(x_btn, 58.0, 22.0)
	x_btn.add_theme_font_override("font", _font_bold)
	x_btn.add_theme_font_size_override("font_size", 8)
	ThemePreset.apply_header_button_theme(x_btn, preset, false)
	x_btn.pressed.connect(close)
	head.add_child(x_btn)

	var body_pad: MarginContainer = MarginContainer.new()
	body_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_pad.add_theme_constant_override("margin_left", 12)
	body_pad.add_theme_constant_override("margin_right", 12)
	body_pad.add_theme_constant_override("margin_top", 8)
	body_pad.add_theme_constant_override("margin_bottom", 10)
	root.add_child(body_pad)

	var body_v: VBoxContainer = VBoxContainer.new()
	body_v.add_theme_constant_override("separation", 6)
	body_pad.add_child(body_v)

	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_v.add_child(body)

	var left_card: PanelContainer = PanelContainer.new()
	left_card.custom_minimum_size = Vector2(138, 0)
	left_card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(false, Color("#FFFFFF"), Color("#E2E8F0")))
	body.add_child(left_card)

	var left: VBoxContainer = VBoxContainer.new()
	left.add_theme_constant_override("separation", 3)
	left_card.add_child(left)
	_portrait.clickable = false
	_portrait.animate = true
	_portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left.add_child(_portrait)
	_info_vbox.add_theme_constant_override("separation", 3)
	left.add_child(_info_vbox)

	var right_card: PanelContainer = PanelContainer.new()
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(false, Color("#FFFFFF"), Color("#E2E8F0")))
	body.add_child(right_card)

	_gauge_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gauge_vbox.add_theme_constant_override("separation", 5)
	right_card.add_child(_gauge_vbox)

	_live_bar.visible = false
	_live_bar.add_theme_font_override("font", _font_bold)
	_live_bar.add_theme_font_size_override("font_size", 8)
	_live_bar.add_theme_color_override("font_color", Color("#FFFFFF"))
	_live_bar.add_theme_stylebox_override("normal", ThemePreset.make_ribbon_style(Color("#132038"), Color("#06B6D4")))
	body_v.add_child(_live_bar)


func close() -> void:
	visible = false
	closed.emit()


func open_player(p: Dictionary, is_away: bool = false, effective_stats: Dictionary = {}, hide_unscouted: bool = false, live_stat_text: String = "") -> void:
	_portrait.configure_player(p, is_away, "idle")
	var pos_str: String = str(p.get("pos", "OH"))
	var nick: String = str(p.get("nickname", ""))
	var nick_str: String = "  「%s」" % nick if nick != "" else ""
	_title_lbl.text = "[%s] #%d %s%s" % [pos_str, int(p.get("num", 0)), str(p.get("name", "선수")), nick_str]

	ThemePreset.clear_children(_info_vbox)
	var pot: String = str(p.get("potential", "C"))
	var pot_txt: String = "? (미조사)" if hide_unscouted else pot
	var pot_col: Color = Color("#64748B") if hide_unscouted else (POT_COLORS.get(pot, Color("#64748B")) as Color)
	_add_info("나이: %d세" % int(p.get("age", 22)), Color("#1E293B"))
	_add_info("잠재력: %s" % pot_txt, pot_col)
	if not hide_unscouted and p.has("initial_ovr"):
		var st_cur: Dictionary = p.get("stats", {}) as Dictionary
		var cur_ovr: int = _calc_quick_ovr(st_cur, pos_str)
		var init_ovr: int = int(p.get("initial_ovr", cur_ovr))
		var diff: int = cur_ovr - init_ovr
		if diff > 0:
			_add_info("성장: OVR %d (입단 대비 ▲ +%d)" % [cur_ovr, diff], Color("#16A34A"))
		else:
			_add_info("현재 OVR: %d" % cur_ovr, Color("#0284C7"))
	if not hide_unscouted:
		var gr: Dictionary = GrowthSystem.ensure_growth(p.duplicate(true))
		var trend: String = GrowthSystem.trend_arrow(p)
		var trend_col: Color = Color("#16A34A") if trend.begins_with("▲") else (Color("#DC2626") if trend == "▼" else Color("#64748B"))
		_add_info("성장: Lv.%d %s (XP %d/%d)" % [int(gr.get("level", 1)), trend, int(gr.get("xp", 0)), GrowthSystem.XP_PER_LEVEL], trend_col)
	_add_info("주급: %s" % ThemePreset.format_money(int(p.get("wage", 0))), Color("#475569"))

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
		_add_info("특성: %s" % (", ".join(names) if not names.is_empty() else "없음"), Color("#B45309"))
		var bio_txt: String = str(p.get("bio", ""))
		if bio_txt != "":
			var bio_short: String = bio_txt.substr(0, 44) + ("..." if bio_txt.length() > 44 else "")
			var bio_card: PanelContainer = PanelContainer.new()
			bio_card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(false, Color("#F1F5F9"), Color("#E2E8F0")))
			_info_vbox.add_child(bio_card)
			var bio_lbl: Label = Label.new()
			bio_lbl.text = bio_short
			bio_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bio_lbl.custom_minimum_size = Vector2(110, 0)
			ThemePreset.apply_font_token(bio_lbl, "body", 8)
			bio_lbl.add_theme_color_override("font_color", Color("#475569"))
			bio_card.add_child(bio_lbl)

	ThemePreset.clear_children(_gauge_vbox)
	var st: Dictionary = p.get("stats", {}) as Dictionary
	var pub: Dictionary = p.get("public_stats", {}) as Dictionary
	var stam: float = float(p.get("stamina", 100.0))
	if hide_unscouted:
		_add_gauge("점프", float(pub.get("jmp", st.get("jmp", 60))), -1.0, Color("#6366F1"), false)
		_add_gauge("스피드", float(pub.get("spd", st.get("spd", 60))), -1.0, Color("#0EA5E9"), false)
		_add_gauge("체력", float(pub.get("sta", st.get("sta", 60))), -1.0, Color("#22C55E"), false)
		_add_gauge("공격·수비·토스·서브·블로킹", 0.0, -1.0, Color("#94A3B8"), true)
	else:
		_add_gauge("공격", _avg(st, ["pwr", "tec"]), _eff_avg(effective_stats, ["pwr", "tec"]), Color("#F97316"), false)
		_add_gauge("수비", _avg(st, ["rcv", "dig"]), _eff_avg(effective_stats, ["rcv", "dig"]), Color("#0EA5E9"), false)
		_add_gauge("토스", _avg(st, ["set"]), _eff_avg(effective_stats, ["set"]), Color("#14B8A6"), false)
		_add_gauge("서브", _avg(st, ["srv"]), _eff_avg(effective_stats, ["srv"]), Color("#F59E0B"), false)
		_add_gauge("블로킹", _avg(st, ["blk"]), _eff_avg(effective_stats, ["blk"]), Color("#6366F1"), false)
		var sta_col: Color = Color("#22C55E") if stam >= 60.0 else (Color("#F59E0B") if stam >= 40.0 else Color("#EF4444"))
		_add_gauge("체력", stam, -1.0, sta_col, false)
		_add_xp_gauge(p)
	visible = true


func _add_xp_gauge(p: Dictionary) -> void:
	var gr: Dictionary = GrowthSystem.ensure_growth(p.duplicate(true))
	var xp_cur: int = int(gr.get("xp", 0))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_gauge_vbox.add_child(row)
	var name_lbl: Label = Label.new()
	name_lbl.text = "성장 XP"
	name_lbl.custom_minimum_size = Vector2(52, 0)
	ThemePreset.apply_font_token(name_lbl, "stat", 9)
	name_lbl.add_theme_color_override("font_color", Color("#1E293B"))
	row.add_child(name_lbl)
	var bar: ProgressBar = ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = float(GrowthSystem.XP_PER_LEVEL)
	bar.value = clampf(float(xp_cur), 0.0, float(GrowthSystem.XP_PER_LEVEL))
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(142, 10)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Color("#06B6D4")
	fill.set_corner_radius_all(3)
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color("#E2E8F0")
	bg.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	row.add_child(bar)
	var val_lbl: Label = Label.new()
	val_lbl.text = "%d/%d %s" % [xp_cur, GrowthSystem.XP_PER_LEVEL, GrowthSystem.trend_arrow(p)]
	ThemePreset.apply_font_token(val_lbl, "stat", 9)
	val_lbl.add_theme_color_override("font_color", Color("#0369A1"))
	row.add_child(val_lbl)


func _calc_quick_ovr(st: Dictionary, pos_str: String) -> int:
	if st.is_empty():
		return 65
	if pos_str == "L":
		return roundi((float(st.get("rcv", 65)) + float(st.get("dig", 65)) + float(st.get("spd", 65))) / 3.0)
	if pos_str == "S":
		return roundi((float(st.get("set", 65)) + float(st.get("vis", 65)) + float(st.get("dig", 65))) / 3.0)
	if pos_str == "MB":
		return roundi((float(st.get("blk", 65)) + float(st.get("jmp", 65)) + float(st.get("pwr", 65))) / 3.0)
	return roundi((float(st.get("pwr", 65)) + float(st.get("tec", 65)) + float(st.get("rcv", 65)) + float(st.get("srv", 65))) / 4.0)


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


func _add_info(txt: String, col: Color) -> void:
	var l: Label = Label.new()
	l.text = txt
	ThemePreset.apply_font_token(l, "stat", 8)
	l.add_theme_color_override("font_color", col)
	_info_vbox.add_child(l)


func _add_gauge(label_txt: String, value: float, eff: float, col: Color, unknown: bool) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_gauge_vbox.add_child(row)

	var name_lbl: Label = Label.new()
	name_lbl.text = label_txt
	name_lbl.custom_minimum_size = Vector2(52, 0) if not unknown else Vector2(190, 0)
	ThemePreset.apply_font_token(name_lbl, "stat", 9)
	name_lbl.add_theme_color_override("font_color", Color("#1E293B") if not unknown else Color("#64748B"))
	row.add_child(name_lbl)

	if unknown:
		var q: Label = Label.new()
		q.text = "? (스카우팅 필요)"
		q.add_theme_font_override("font", _font_reg)
		q.add_theme_font_size_override("font_size", 8)
		q.add_theme_color_override("font_color", Color("#94A3B8"))
		row.add_child(q)
		return

	var bar: ProgressBar = ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = clampf(value, 0.0, 100.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(142, 10)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = col
	fill.set_corner_radius_all(3)
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color("#E2E8F0")
	bg.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	row.add_child(bar)

	var val_lbl: Label = Label.new()
	if eff >= 0.0:
		val_lbl.text = "%d (%d)" % [roundi(eff), roundi(value)]
	else:
		val_lbl.text = "%d" % roundi(value)
	ThemePreset.apply_font_token(val_lbl, "stat", 9)
	val_lbl.add_theme_color_override("font_color", Color("#1E293B"))
	row.add_child(val_lbl)
