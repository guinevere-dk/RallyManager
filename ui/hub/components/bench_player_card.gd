class_name BenchPlayerCard
extends PanelContainer

## 하단 벤치/교체 선수 가로 스크롤 카드 (SD 초상화 + 우상단 OVR + 포지션 칩 + 이름)

signal player_clicked(player_data: Dictionary)

var _player: Dictionary = {}

var _portrait: SdPortrait = SdPortrait.new(26.0)
var _ovr_lbl: Label = Label.new()
var _pos_chip: PanelContainer = PanelContainer.new()
var _pos_lbl: Label = Label.new()
var _name_lbl: Label = Label.new()


func _init() -> void:
	theme_type_variation = &"CardPanel"
	custom_minimum_size = Vector2(68.0, 38.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_ui()


func _build_ui() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)

	_portrait.show_bg = false
	_portrait.animate = false
	_portrait.clickable = false
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_portrait)

	var info_v: VBoxContainer = VBoxContainer.new()
	info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_v.add_theme_constant_override("separation", 1)
	info_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(info_v)

	var top_r: HBoxContainer = HBoxContainer.new()
	top_r.add_theme_constant_override("separation", 2)
	top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_v.add_child(top_r)

	_pos_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pos_chip.custom_minimum_size = Vector2(14.0, 9.0)
	_pos_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_r.add_child(_pos_chip)

	_pos_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pos_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pos_lbl.add_theme_font_override("font", ThemePreset.create_pixel_font(true))
	_pos_lbl.add_theme_font_size_override("font_size", 6)
	_pos_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	_pos_lbl.add_theme_color_override("font_outline_color", LockerHubFormatter.COL_OUTLINE)
	_pos_lbl.add_theme_constant_override("outline_size", 1)
	_pos_chip.add_child(_pos_lbl)

	_ovr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ovr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ovr_lbl.add_theme_font_override("font", ThemePreset.create_pixel_font(true))
	_ovr_lbl.add_theme_font_size_override("font_size", 8)
	_ovr_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_GOLD)
	_ovr_lbl.add_theme_color_override("font_outline_color", LockerHubFormatter.COL_OUTLINE)
	_ovr_lbl.add_theme_constant_override("outline_size", 1)
	top_r.add_child(_ovr_lbl)

	_name_lbl.clip_text = true
	_name_lbl.add_theme_font_override("font", ThemePreset.create_korean_font(true))
	_name_lbl.add_theme_font_size_override("font_size", 7)
	_name_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
	info_v.add_child(_name_lbl)

	mouse_entered.connect(func() -> void:
		modulate = Color(1.12, 1.12, 1.18, 1.0)
	)
	mouse_exited.connect(func() -> void:
		modulate = Color.WHITE
	)


func configure(player: Dictionary, is_libero: bool = false) -> void:
	_player = player
	if player.is_empty():
		visible = false
		return
	visible = true

	var pos: String = str(player.get("pos", "OH")).to_upper()
	var pos_col: Color = LockerHubFormatter.get_position_color(pos)
	var ovr: int = GrowthSystem.calc_ovr(player)
	var unavail: int = int(player.get("unavailable_matches", 0))
	var sname: String = LockerHubFormatter.short_player_name(str(player.get("name", "?")), 3)

	_portrait.configure_player(player, false, "idle")
	_pos_chip.add_theme_stylebox_override("panel", LockerHubFormatter.make_chip_style(pos_col, LockerHubFormatter.COL_OUTLINE, 2.0, 0.0))
	_pos_lbl.text = pos
	_ovr_lbl.text = str(ovr)
	_ovr_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_RED if unavail > 0 else LockerHubFormatter.COL_GOLD)
	_name_lbl.text = (sname + "!") if unavail > 0 else sname
	_name_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_RED if unavail > 0 else (Color("#7DD3FC") if is_libero else LockerHubFormatter.COL_TEXT))

	var suffix: String = " · 결장" if unavail > 0 else (" · 리베로" if is_libero else "")
	tooltip_text = "[%s] %s · OVR %d · 체력 %d%%%s" % [
		pos, str(player.get("name", "")), ovr, roundi(float(player.get("stamina", 100.0))), suffix
	]


func _gui_input(event: InputEvent) -> void:
	if _player.is_empty():
		return
	var hit: bool = false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		hit = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		hit = (event as InputEventScreenTouch).pressed
	if hit:
		var snd: Node = get_node_or_null("/root/SoundManager")
		if snd != null:
			snd.call("play_click")
		player_clicked.emit(_player)
		accept_event()
