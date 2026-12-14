extends Node

## 앱 진입점: 로고/스플래시 단계에서 Google Play 업데이트를 선확인한 후 TitleView로 진입

var _splash_root: Control = Control.new()
var _status_lbl: Label = Label.new()
var _update_modal: PanelContainer = PanelContainer.new()
var _update_desc_lbl: Label = Label.new()
var _update_status_lbl: Label = Label.new()
var _update_now_btn: Button = Button.new()
var _update_later_btn: Button = Button.new()
var _entered_title: bool = false
var _timeout_timer: Timer = Timer.new()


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

	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#132038")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash_root.add_child(bg)

	var stage: Control = ThemePreset.attach_responsive_stage(_splash_root, Color("#132038"))
	for ch in stage.get_parent().get_children():
		if ch != stage and ch is Control:
			(ch as Control).visible = false

	var splash_tex_path: String = "res://assets/icons/splash_1280x720.png"
	if ResourceLoader.exists(splash_tex_path):
		var tr: TextureRect = TextureRect.new()
		tr.texture = ResourceLoader.load(splash_tex_path) as Texture2D
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(tr)

	var status_pill: PanelContainer = PanelContainer.new()
	status_pill.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	status_pill.offset_left = 170.0
	status_pill.offset_right = -170.0
	status_pill.offset_top = -36.0
	status_pill.offset_bottom = -10.0
	status_pill.add_theme_stylebox_override("panel", ThemePreset.make_ribbon_style(Color("#0F172AE0"), Color("#38BDF8")))
	stage.add_child(status_pill)

	_status_lbl.text = "최신 버전 확인 중..."
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(_status_lbl, "section", 9)
	_status_lbl.add_theme_color_override("font_color", Color("#E0F2FE"))
	status_pill.add_child(_status_lbl)

	_build_update_modal(stage)


func _build_update_modal(stage: Control) -> void:
	var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
	_update_modal.set_anchors_preset(Control.PRESET_CENTER)
	_update_modal.offset_left = -210.0
	_update_modal.offset_right = 210.0
	_update_modal.offset_top = -84.0
	_update_modal.offset_bottom = 84.0
	_update_modal.visible = false
	_update_modal.z_index = 72
	_update_modal.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset, Color("#FFFDF7"), Color("#132038")))
	ThemePreset.attach_modal_dimmer(_update_modal, 0.76)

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
			if not _update_modal.visible:
				_go_to_title()
		)
		add_child(_timeout_timer)
		_timeout_timer.start()
		um.call_deferred("check_for_update")
	else:
		_status_lbl.text = "RALLY MANAGER 로딩 중..."
		_timeout_timer.one_shot = true
		_timeout_timer.wait_time = 0.35
		_timeout_timer.timeout.connect(_go_to_title)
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
		if not _update_modal.visible:
			if is_instance_valid(_timeout_timer):
				_timeout_timer.stop()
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
