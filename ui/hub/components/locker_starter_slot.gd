class_name LockerStarterSlot
extends Control

## 라커룸 주전 6인 인터랙티브 슬롯 (SD 캐릭터 + 포지션 칩 + 이름 + 컨디션 + 체력 바)

signal player_clicked(player_data: Dictionary)

var _player: Dictionary = {}
var _slot_idx: int = 0
var _hovered: bool = false

var _glow_panel: Panel = Panel.new()
var _portrait: SdPortrait = SdPortrait.new(40.0)
var _pos_chip: PanelContainer = PanelContainer.new()
var _pos_lbl: Label = Label.new()
var _name_lbl: Label = Label.new()
var _mood_lbl: Label = Label.new()
var _stam_bar: ProgressBar = ProgressBar.new()


func _init() -> void:
	custom_minimum_size = Vector2(58.0, 68.0)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_ui()


func _build_ui() -> void:
	# 호버/강조용 픽셀 프레임 (평상시 숨김)
	_glow_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glow_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow_panel.visible = false
	var glow_sb: StyleBoxFlat = StyleBoxFlat.new()
	glow_sb.bg_color = Color(0.13, 0.72, 0.81, 0.16)
	glow_sb.border_color = LockerHubFormatter.COL_CYAN
	glow_sb.set_border_width_all(2)
	glow_sb.set_corner_radius_all(2)
	_glow_panel.add_theme_stylebox_override("panel", glow_sb)
	add_child(_glow_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_END
	vbox.add_theme_constant_override("separation", 1)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vbox)

	# 1. SD 캐릭터 + 발밑 작은 타원형 픽셀 그림자
	var char_wrap: Control = Control.new()
	char_wrap.custom_minimum_size = Vector2(40.0, 42.0)
	char_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	char_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(char_wrap)

	var shadow: _FootShadow = _FootShadow.new()
	shadow.position = Vector2(6.0, 34.0)
	shadow.size = Vector2(28.0, 8.0)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	char_wrap.add_child(shadow)

	_portrait.show_bg = false
	_portrait.animate = true
	_portrait.clickable = false
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.position = Vector2(0.0, 0.0)
	char_wrap.add_child(_portrait)

	# 2. 이름 바 (어두운 반투명 픽셀 필)
	var plate: PanelContainer = PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override(
		"panel",
		LockerHubFormatter.make_chip_style(Color(0.06, 0.09, 0.15, 0.88), LockerHubFormatter.COL_OUTLINE, 2.0, 1.0)
	)
	vbox.add_child(plate)

	var plate_v: VBoxContainer = VBoxContainer.new()
	plate_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate_v.add_theme_constant_override("separation", 1)
	plate.add_child(plate_v)

	var name_row: HBoxContainer = HBoxContainer.new()
	name_row.alignment = BoxContainer.ALIGNMENT_CENTER
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_theme_constant_override("separation", 2)
	plate_v.add_child(name_row)

	_pos_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pos_chip.custom_minimum_size = Vector2(14.0, 9.0)
	_pos_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(_pos_chip)

	_pos_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pos_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pos_lbl.add_theme_font_override("font", ThemePreset.create_pixel_font(true))
	_pos_lbl.add_theme_font_size_override("font_size", 6)
	_pos_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	_pos_lbl.add_theme_color_override("font_outline_color", LockerHubFormatter.COL_OUTLINE)
	_pos_lbl.add_theme_constant_override("outline_size", 1)
	_pos_chip.add_child(_pos_lbl)

	_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_lbl.clip_text = true
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_lbl.add_theme_font_override("font", ThemePreset.create_korean_font(true))
	_name_lbl.add_theme_font_size_override("font_size", 7)
	_name_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_TEXT)
	_name_lbl.add_theme_color_override("font_outline_color", LockerHubFormatter.COL_OUTLINE)
	_name_lbl.add_theme_constant_override("outline_size", 1)
	name_row.add_child(_name_lbl)

	# 3. 컨디션 + 체력 바
	var status_row: HBoxContainer = HBoxContainer.new()
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.add_theme_constant_override("separation", 2)
	plate_v.add_child(status_row)

	_mood_lbl.custom_minimum_size = Vector2(8.0, 0.0)
	_mood_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mood_lbl.add_theme_font_override("font", ThemePreset.create_korean_font(true))
	_mood_lbl.add_theme_font_size_override("font_size", 6)
	status_row.add_child(_mood_lbl)

	_stam_bar.min_value = 0.0
	_stam_bar.max_value = 100.0
	_stam_bar.show_percentage = false
	_stam_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stam_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stam_bar.custom_minimum_size = Vector2(0.0, 5.0)
	_stam_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.add_child(_stam_bar)

	mouse_entered.connect(func() -> void:
		_hovered = true
		_glow_panel.visible = true
	)
	mouse_exited.connect(func() -> void:
		_hovered = false
		_glow_panel.visible = false
	)


func configure(player: Dictionary, slot_idx: int) -> void:
	_player = player
	_slot_idx = slot_idx
	if player.is_empty():
		visible = false
		return
	visible = true

	var pos: String = str(player.get("pos", "OH")).to_upper()
	var pos_col: Color = LockerHubFormatter.get_position_color(pos)
	var stam: float = clampf(float(player.get("stamina", 100.0)), 0.0, 100.0)
	var mood: Dictionary = LockerHubFormatter.get_mood_indicator(player)

	_portrait.configure_player(player, false, "idle")
	_pos_chip.add_theme_stylebox_override("panel", LockerHubFormatter.make_chip_style(pos_col, LockerHubFormatter.COL_OUTLINE, 2.0, 0.0))
	_pos_lbl.text = pos
	_name_lbl.text = LockerHubFormatter.short_player_name(str(player.get("name", "?")), 3)

	_mood_lbl.text = str(mood["symbol"])
	_mood_lbl.add_theme_color_override("font_color", mood["color"] as Color)
	tooltip_text = "%d번 [%s] %s · OVR %d · 체력 %d%% · %s" % [
		slot_idx + 1, pos, str(player.get("name", "")),
		GrowthSystem.calc_ovr(player), roundi(stam), str(mood["tooltip"])
	]

	var bar_styles: Dictionary = LockerHubFormatter.make_stamina_bar_style(LockerHubFormatter.get_stamina_color(stam))
	_stam_bar.add_theme_stylebox_override("background", bar_styles["bg"] as StyleBoxFlat)
	_stam_bar.add_theme_stylebox_override("fill", bar_styles["fill"] as StyleBoxFlat)
	_stam_bar.value = stam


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


class _FootShadow extends Control:
	func _draw() -> void:
		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.55
		# 계단식 타원 픽셀 그림자
		draw_rect(Rect2(cx - 10.0, cy - 1.0, 20.0, 2.0), Color(0.08, 0.06, 0.14, 0.34))
		draw_rect(Rect2(cx - 7.0, cy - 2.0, 14.0, 4.0), Color(0.08, 0.06, 0.14, 0.28))
		draw_rect(Rect2(cx - 4.0, cy - 3.0, 8.0, 6.0), Color(0.08, 0.06, 0.14, 0.18))
