extends Node

## 앱 진입점: 로고/스플래시 단계에서 Google Play 업데이트를 선확인한 후 TitleView로 진입

var _splash_root: Control = Control.new()
var _status_lbl: Label = Label.new()
var _load_bar_fill: ColorRect = ColorRect.new()
var _load_pct_lbl: Label = Label.new()
var _tip_lbl: Label = Label.new()
var _load_prog: float = 0.0
var _min_splash_elapsed: float = 0.0
var _update_gate_done: bool = false
var _update_modal: PanelContainer = PanelContainer.new()
var _update_desc_lbl: Label = Label.new()
var _update_status_lbl: Label = Label.new()
var _update_now_btn: Button = Button.new()
var _update_later_btn: Button = Button.new()
var _entered_title: bool = false
var _timeout_timer: Timer = Timer.new()

const LOADING_TIPS: Array[String] = [
	"TIP · 상대 전위에 단신 세터가 올라오면 [스트레이트] 공격이 효과적입니다.",
	"TIP · 18점 이후 지친 주전을 체력 88+ 벤치로 교체하면 +5% 탄력 보너스를 얻습니다.",
	"TIP · 리베로 교체는 세트당 6회 교체 한도에서 차감되지 않습니다.",
	"TIP · 2군 선수는 주급 50%만 받으며 매주 1군 대비 30% 속도로 성장합니다."
]


func _ready() -> void:
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
	var cap_dir: String = _get_capture_arg()
	if cap_dir != "":
		call_deferred("_run_phase3b_capture", cap_dir)
		return
	_build_splash_ui()
	_start_update_gate()


func _build_splash_ui() -> void:
	_splash_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_splash_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_splash_root)

	var bg_layer: CanvasLayer = CanvasLayer.new()
	bg_layer.layer = -5
	_splash_root.add_child(bg_layer)

	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#132038")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_layer.add_child(bg)

	var stage: Control = Control.new()
	stage.set_anchors_preset(Control.PRESET_CENTER)
	stage.offset_left = -320.0
	stage.offset_right = 320.0
	stage.offset_top = -180.0
	stage.offset_bottom = 180.0
	stage.mouse_filter = Control.MOUSE_FILTER_PASS
	_splash_root.add_child(stage)

	var emblem_c: _SplashEmblem = _SplashEmblem.new()
	emblem_c.position = Vector2(256, 38)
	emblem_c.size = Vector2(128, 128)
	emblem_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(emblem_c)

	var brand_lbl: Label = Label.new()
	brand_lbl.text = "RALLY MANAGER"
	brand_lbl.position = Vector2(80, 192)
	brand_lbl.size = Vector2(480, 32)
	brand_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(brand_lbl, "display_pixel", 22)
	brand_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	stage.add_child(brand_lbl)

	var sub_b: Label = Label.new()
	sub_b.text = "PRO VOLLEYBALL MANAGEMENT"
	sub_b.position = Vector2(80, 224)
	sub_b.size = Vector2(480, 18)
	sub_b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(sub_b, "section", 9)
	sub_b.add_theme_color_override("font_color", Color("#38BDF8"))
	stage.add_child(sub_b)

	# 픽셀 블록 로딩 바 + 퍼센트 + 전술 팁
	var bar_bg: Panel = Panel.new()
	bar_bg.position = Vector2(160, 260)
	bar_bg.size = Vector2(320, 18)
	var b_sb: StyleBoxFlat = StyleBoxFlat.new()
	b_sb.bg_color = Color("#091122")
	b_sb.border_color = Color("#38BDF8")
	b_sb.set_border_width_all(2)
	b_sb.set_corner_radius_all(2)
	bar_bg.add_theme_stylebox_override("panel", b_sb)
	stage.add_child(bar_bg)

	_load_bar_fill.color = Color("#38BDF8")
	_load_bar_fill.position = Vector2(4, 4)
	_load_bar_fill.size = Vector2(0, 10)
	bar_bg.add_child(_load_bar_fill)

	_status_lbl.text = "리소스 초기화 중..."
	_status_lbl.position = Vector2(160, 282)
	_status_lbl.size = Vector2(240, 16)
	ThemePreset.apply_font_token(_status_lbl, "caption", 8)
	_status_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	stage.add_child(_status_lbl)

	_load_pct_lbl.text = "0%"
	_load_pct_lbl.position = Vector2(400, 282)
	_load_pct_lbl.size = Vector2(80, 16)
	_load_pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ThemePreset.apply_font_token(_load_pct_lbl, "stat", 8)
	_load_pct_lbl.add_theme_color_override("font_color", Color("#38BDF8"))
	stage.add_child(_load_pct_lbl)

	_tip_lbl.text = LOADING_TIPS[int(Time.get_ticks_msec() / 1000) % LOADING_TIPS.size()]
	_tip_lbl.position = Vector2(60, 310)
	_tip_lbl.size = Vector2(520, 22)
	_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(_tip_lbl, "body", 9)
	_tip_lbl.add_theme_color_override("font_color", Color("#E2E8F0"))
	stage.add_child(_tip_lbl)

	var ver_lbl: Label = Label.new()
	ver_lbl.text = "v1.0.10"
	ver_lbl.position = Vector2(540, 336)
	ver_lbl.size = Vector2(88, 16)
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ThemePreset.apply_font_token(ver_lbl, "stat", 8)
	ver_lbl.add_theme_color_override("font_color", Color("#64748B"))
	stage.add_child(ver_lbl)

	_build_update_modal(stage)


func _process(delta: float) -> void:
	if _entered_title or not is_instance_valid(_splash_root) or not _splash_root.visible:
		return
	_min_splash_elapsed += delta
	var target_prog: float = 0.82 if not _update_gate_done else 1.0
	_load_prog = move_toward(_load_prog, target_prog, delta * 1.15)
	_load_bar_fill.size.x = floorf(312.0 * clampf(_load_prog, 0.0, 1.0))
	_load_pct_lbl.text = "%d%%" % roundi(_load_prog * 100.0)
	if _update_gate_done and not _update_modal.visible and _min_splash_elapsed >= 0.80 and _load_prog >= 0.99:
		_go_to_title()


func _unhandled_input(event: InputEvent) -> void:
	if _entered_title or _update_modal.visible:
		return
	if _update_gate_done and (event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey):
		if event.is_pressed():
			_go_to_title()


func _build_update_modal(stage: Control) -> void:
	var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
	_update_modal.set_anchors_preset(Control.PRESET_CENTER)
	_update_modal.offset_left = -148.0
	_update_modal.offset_right = 148.0
	_update_modal.offset_top = -88.0
	_update_modal.offset_bottom = 88.0
	_update_modal.visible = false
	_update_modal.z_index = 72
	_update_modal.add_theme_stylebox_override("panel", ThemePreset.make_modal_style(preset, Color("#FFFDF7"), Color("#132038")))
	ThemePreset.attach_modal_dimmer(_update_modal, 0.76)

	var uv: VBoxContainer = VBoxContainer.new()
	uv.add_theme_constant_override("separation", 8)
	_update_modal.add_child(uv)

	var hdr: PanelContainer = PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#38BDF8")))
	uv.add_child(hdr)

	var title_l: Label = Label.new()
	title_l.text = "새 버전 업데이트"
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(title_l, "heading", 11)
	title_l.add_theme_color_override("font_color", Color("#FFFFFF"))
	hdr.add_child(title_l)

	_update_desc_lbl.text = "새로운 업데이트가 있습니다.\n스토어 이동 없이 바로 업데이트할까요?"
	_update_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_update_desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_update_desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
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
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 8)
	uv.add_child(brow)

	_update_now_btn.text = "지금 앱 내 업데이트"
	InputHandler.ensure_touch_target(_update_now_btn, 144.0, 30.0)
	_update_now_btn.add_theme_font_size_override("font_size", 9)
	ThemePreset.apply_button_theme(_update_now_btn, preset, true, true, false)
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
		_go_to_title()
	)
	brow.add_child(_update_later_btn)

	stage.add_child(_update_modal)


func _start_update_gate() -> void:
	var um: Object = get_node_or_null("/root/UpdateManager")
	if um != null and bool(um.call("is_plugin_available")):
		var cb_avail: Callable = Callable(self, "_on_update_available_detected")
		if um.has_signal("update_available_detected") and not um.is_connected("update_available_detected", cb_avail):
			um.connect("update_available_detected", cb_avail)
		var cb_stat: Callable = Callable(self, "_on_update_status_changed")
		if um.has_signal("update_status_changed") and not um.is_connected("update_status_changed", cb_stat):
			um.connect("update_status_changed", cb_stat)

		_timeout_timer.one_shot = true
		_timeout_timer.wait_time = 3.5
		_timeout_timer.timeout.connect(func() -> void:
			_update_gate_done = true
			if not _update_modal.visible:
				_go_to_title()
		)
		add_child(_timeout_timer)
		_timeout_timer.start()
		um.call_deferred("check_for_update")
	else:
		_status_lbl.text = "데이터 & 리그 로스터 로딩 중..."
		_timeout_timer.one_shot = true
		_timeout_timer.wait_time = 0.80
		_timeout_timer.timeout.connect(func() -> void: _update_gate_done = true)
		add_child(_timeout_timer)
		_timeout_timer.start()


func _on_update_available_detected(ver_code: int, _immediate_allowed: bool) -> void:
	if is_instance_valid(_timeout_timer):
		_timeout_timer.stop()
	_status_lbl.text = "새 버전(빌드 %d) 발견!" % ver_code
	_update_desc_lbl.text = "새 버전(빌드 %d)이 출시되었습니다!\n플레이스토어 이동 없이 앱 안에서 바로 업데이트할까요?" % ver_code
	_update_status_lbl.visible = false
	_update_now_btn.disabled = false
	_update_modal.visible = true


func _on_update_status_changed(status_code: String, message: String) -> void:
	if status_code == "up_to_date" or status_code == "error":
		_update_gate_done = true
		if not _update_modal.visible:
			if is_instance_valid(_timeout_timer):
				_timeout_timer.stop()
			if _min_splash_elapsed >= 0.80:
				_go_to_title()
	elif status_code == "starting":
		_update_status_lbl.text = message
		_update_status_lbl.add_theme_color_override("font_color", Color("#0284C7"))
		_update_status_lbl.visible = true
	elif status_code == "canceled":
		_update_now_btn.disabled = false
		if _update_modal.visible and message != "":
			_update_status_lbl.text = message
			_update_status_lbl.add_theme_color_override("font_color", Color("#DC2626"))
			_update_status_lbl.visible = true
	elif status_code == "ok":
		_update_modal.visible = false
		_go_to_title()


func _go_to_title() -> void:
	if _entered_title:
		return
	_entered_title = true
	get_tree().call_deferred("change_scene_to_file", "res://ui/Views/TitleView.tscn")


func _get_capture_arg() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-phase3b="):
			return arg.trim_prefix("--capture-phase3b=")
	return ""


func _run_phase3b_capture(cap_dir: String) -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null:
		gs.call("new_career", "rebuild_dynasty", 1, "블루 스톰 VC")

	var title_scene: PackedScene = load("res://ui/Views/TitleView.tscn") as PackedScene
	var title_inst: Node = title_scene.instantiate()
	add_child(title_inst)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cap_dir.path_join("phase3b_title.png"))
	title_inst.queue_free()

	var hub_scene: PackedScene = load("res://ui/Views/HubView.tscn") as PackedScene
	var hub_inst: Node = hub_scene.instantiate()
	add_child(hub_inst)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cap_dir.path_join("phase3b_hub.png"))
	hub_inst.queue_free()

	var scout_scene: PackedScene = load("res://ui/Views/ScoutingView.tscn") as PackedScene
	var scout_inst: Node = scout_scene.instantiate()
	add_child(scout_inst)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cap_dir.path_join("phase3b_scouting.png"))
	scout_inst.queue_free()

	var market_scene: PackedScene = load("res://ui/Views/MarketView.tscn") as PackedScene
	var market_inst: Node = market_scene.instantiate()
	add_child(market_inst)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cap_dir.path_join("phase3b_market.png"))
	market_inst.queue_free()

	print("[Main] Captured Phase 3-B screenshots into %s" % cap_dir)
	get_tree().quit(0)


class _SplashEmblem extends Control:
	var _fb: Font = ThemePreset.create_pixel_font(true)

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		ThemePreset.draw_club_emblem(self, c, minf(size.x, size.y) * 0.42, Color("#2563EB"), Color("#38BDF8"), "R", _fb)
