extends Node

## 앱 진입점: 첫 스플래시 없이 바로 로딩 화면.
## 로딩 애니메이션은 스파이크/디그 2종 중 랜덤 1종 (밝은 스카이 + 코트 테마).
## 로딩이 끝나면 같은 배경의 타이틀 화면으로 이어진다 (TitleBackdrop 공유).
## Google Play 인앱 업데이트 선확인 게이트는 기존 그대로 유지.

const TitleBackdrop: GDScript = preload("res://ui/TitleBackdrop.gd")

var _root: Control = Control.new()
var _backdrop: Control = null
var _hud_layer: Control = Control.new()
var _status_lbl: Label = Label.new()
var _load_bar_fill: ColorRect = ColorRect.new()
var _load_pct_lbl: Label = Label.new()
var _tip_lbl: Label = Label.new()
var _skip_lbl: Label = Label.new()
var _load_prog: float = 0.0
var _elapsed: float = 0.0
var _update_gate_done: bool = false
var _update_modal: PanelContainer = PanelContainer.new()
var _update_desc_lbl: Label = Label.new()
var _update_status_lbl: Label = Label.new()
var _update_now_btn: Button = Button.new()
var _update_later_btn: Button = Button.new()
var _entered_title: bool = false
var _fading_out: bool = false
var _timeout_timer: Timer = Timer.new()

const MIN_LOADING_HOLD: float = 2.4

const LOADING_TIPS: Array[String] = [
	"TIP · 상대 전위에 단신 세터가 올라오면 [스트레이트] 공격이 효과적입니다.",
	"TIP · 18점 이후 지친 주전을 체력 88+ 벤치로 교체하면 +5% 탄력 보너스를 얻습니다.",
	"TIP · 리베로 교체는 세트당 6회 교체 한도에서 차감되지 않습니다.",
	"TIP · 2군 선수는 주급 50%만 받으며 매주 1군 대비 30% 속도로 성장합니다."
]


func _ready() -> void:
	randomize()
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
	var cap_dir: String = _get_capture_arg()
	if cap_dir != "":
		call_deferred("_run_phase3b_capture", cap_dir)
		return
	_build_loading_ui()
	_start_update_gate()


func _build_loading_ui() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_root)

	var stage: Control = Control.new()
	stage.set_anchors_preset(Control.PRESET_CENTER)
	stage.offset_left = -320.0
	stage.offset_right = 320.0
	stage.offset_top = -180.0
	stage.offset_bottom = 180.0
	stage.mouse_filter = Control.MOUSE_FILTER_PASS
	_root.add_child(stage)

	# 스파이크/디그 로딩 애니메이션 랜덤 1종
	_backdrop = TitleBackdrop.new()
	_backdrop.position = Vector2.ZERO
	_backdrop.size = Vector2(640.0, 360.0)
	# 전용 RNG를 실행마다 새 시드로: 전역 randi()는 시드 고정/하위비트 편향으로
	# 매번 같은 쪽(디그)만 나오는 문제가 있어 분리한다.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	_backdrop.set("mode", "spike" if rng.randi_range(0, 1) == 0 else "dig")
	_backdrop.set("sfx_callback", Callable(self, "_on_anim_sfx"))
	stage.add_child(_backdrop)

	_hud_layer.position = Vector2.ZERO
	_hud_layer.size = Vector2(640.0, 360.0)
	_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_hud_layer)

	# 타이틀 (타이틀 화면과 같은 글자/색으로 미리 보여줘서 전환이 이어짐)
	var brand_shadow: Label = Label.new()
	brand_shadow.text = "Rally Manager"
	brand_shadow.position = Vector2(72, 21)
	brand_shadow.size = Vector2(500, 52)
	brand_shadow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(brand_shadow, "display_pixel", 42)
	brand_shadow.add_theme_color_override("font_color", Color.WHITE)
	_hud_layer.add_child(brand_shadow)

	var brand_lbl: Label = Label.new()
	brand_lbl.text = "Rally Manager"
	brand_lbl.position = Vector2(70, 18)
	brand_lbl.size = Vector2(500, 52)
	brand_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(brand_lbl, "display_pixel", 42)
	brand_lbl.add_theme_color_override("font_color", Color("#1B2A4A"))
	_hud_layer.add_child(brand_lbl)

	var accent_rule: ColorRect = ColorRect.new()
	accent_rule.color = Color("#FF6B5E")
	accent_rule.position = Vector2(254, 76)
	accent_rule.size = Vector2(132, 4)
	_hud_layer.add_child(accent_rule)

	# 로딩 바 (코트 위, 하단)
	var bar_bg: Panel = Panel.new()
	bar_bg.position = Vector2(152, 302)
	bar_bg.size = Vector2(336, 16)
	var b_sb: StyleBoxFlat = StyleBoxFlat.new()
	b_sb.bg_color = Color("#FFFFFFE6")
	b_sb.border_color = Color("#1B2A4A")
	b_sb.set_border_width_all(2)
	b_sb.set_corner_radius_all(4)
	bar_bg.add_theme_stylebox_override("panel", b_sb)
	_hud_layer.add_child(bar_bg)

	_load_bar_fill.color = Color("#FF6B5E")
	_load_bar_fill.position = Vector2(3, 3)
	_load_bar_fill.size = Vector2(0, 9)
	bar_bg.add_child(_load_bar_fill)

	_status_lbl.text = "리소스 & 리그 로스터 로딩 중..."
	_status_lbl.position = Vector2(152, 322)
	_status_lbl.size = Vector2(256, 16)
	ThemePreset.apply_font_token(_status_lbl, "caption", 8)
	_status_lbl.add_theme_color_override("font_color", Color("#1B2A4A"))
	_hud_layer.add_child(_status_lbl)

	_load_pct_lbl.text = "0%"
	_load_pct_lbl.position = Vector2(408, 322)
	_load_pct_lbl.size = Vector2(80, 16)
	_load_pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ThemePreset.apply_font_token(_load_pct_lbl, "stat", 8)
	_load_pct_lbl.add_theme_color_override("font_color", Color("#1B2A4A"))
	_hud_layer.add_child(_load_pct_lbl)

	# 코치 팁 (밝은 테마 글래스)
	var tip_bg: PanelContainer = PanelContainer.new()
	tip_bg.position = Vector2(40, 334)
	tip_bg.size = Vector2(500, 22)
	tip_bg.add_theme_stylebox_override("panel", ThemePreset.make_dark_hud_style(Color("#FFFFFFB3"), Color("#1B2A4A"), 4))
	_hud_layer.add_child(tip_bg)

	var tip_row: HBoxContainer = HBoxContainer.new()
	tip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tip_row.add_theme_constant_override("separation", 8)
	tip_bg.add_child(tip_row)

	var tip_badge: PanelContainer = PanelContainer.new()
	tip_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tip_badge.add_theme_stylebox_override("panel", ThemePreset.make_tag_style(Color("#FF6B5E"), Color("#1B2A4A"), 3))
	tip_row.add_child(tip_badge)

	var tip_badge_lbl: Label = Label.new()
	tip_badge_lbl.text = "COACH TIP"
	ThemePreset.apply_font_token(tip_badge_lbl, "stat", 7)
	tip_badge_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	tip_badge.add_child(tip_badge_lbl)

	var raw_tip: String = LOADING_TIPS[int(Time.get_ticks_msec() / 1000) % LOADING_TIPS.size()]
	_tip_lbl.text = raw_tip.trim_prefix("TIP · ")
	_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_tip_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(_tip_lbl, "body", 9)
	_tip_lbl.add_theme_color_override("font_color", Color("#1B2A4A"))
	tip_row.add_child(_tip_lbl)

	_skip_lbl.text = "화면을 터치하면 바로 시작합니다"
	_skip_lbl.position = Vector2(160, 282)
	_skip_lbl.size = Vector2(320, 16)
	_skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skip_lbl.visible = false
	ThemePreset.apply_font_token(_skip_lbl, "caption", 8)
	_skip_lbl.add_theme_color_override("font_color", Color("#1B2A4A"))
	_hud_layer.add_child(_skip_lbl)

	var ver_lbl: Label = Label.new()
	ver_lbl.text = "v1.1.1"
	ver_lbl.position = Vector2(540, 8)
	ver_lbl.size = Vector2(88, 16)
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ThemePreset.apply_font_token(ver_lbl, "stat", 8)
	ver_lbl.add_theme_color_override("font_color", Color("#1B2A4A"))
	_hud_layer.add_child(ver_lbl)

	_build_update_modal(stage)


func _on_anim_sfx(tag: String) -> void:
	var snd: Object = get_node_or_null("/root/SoundManager")
	if snd == null:
		return
	if tag == "spike" and snd.has_method("play_spike"):
		snd.call("play_spike", 0.8)
	elif tag == "dig" and snd.has_method("play_dig"):
		snd.call("play_dig", 0.8)


func _process(delta: float) -> void:
	if _entered_title or not is_instance_valid(_root) or not _root.visible:
		return
	var dt: float = minf(delta, 0.05)
	_elapsed += dt
	if _backdrop != null:
		_backdrop.call("step_time", dt)

	var target_prog: float = 0.82 if not _update_gate_done else 1.0
	_load_prog = move_toward(_load_prog, target_prog, dt * 0.9)
	_load_bar_fill.size.x = floorf(328.0 * clampf(_load_prog, 0.0, 1.0))
	_load_pct_lbl.text = "%d%%" % roundi(_load_prog * 100.0)

	if _update_gate_done and not _update_modal.visible:
		_skip_lbl.visible = true
		if _elapsed >= MIN_LOADING_HOLD and _load_prog >= 0.99:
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
	_update_modal.offset_left = -152.0
	_update_modal.offset_right = 152.0
	_update_modal.offset_top = -86.0
	_update_modal.offset_bottom = 86.0
	_update_modal.visible = false
	_update_modal.z_index = 72
	_update_modal.add_theme_stylebox_override("panel", ThemePreset.make_flush_modal_style(Color("#FAFBFD"), Color("#334B70")))
	ThemePreset.attach_modal_dimmer(_update_modal, 0.76)

	var uv: VBoxContainer = VBoxContainer.new()
	uv.add_theme_constant_override("separation", 0)
	_update_modal.add_child(uv)

	var hdr: PanelContainer = PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#38BDF8"), true))
	uv.add_child(hdr)

	var title_l: Label = Label.new()
	title_l.text = "새 버전 업데이트"
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(title_l, "heading", 11)
	title_l.add_theme_color_override("font_color", Color("#FFFFFF"))
	hdr.add_child(title_l)

	var body_m: MarginContainer = MarginContainer.new()
	body_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_m.add_theme_constant_override("margin_left", 14)
	body_m.add_theme_constant_override("margin_right", 14)
	body_m.add_theme_constant_override("margin_top", 12)
	body_m.add_theme_constant_override("margin_bottom", 12)
	uv.add_child(body_m)

	var body_v: VBoxContainer = VBoxContainer.new()
	body_v.add_theme_constant_override("separation", 8)
	body_m.add_child(body_v)

	_update_desc_lbl.text = "새로운 업데이트가 있습니다.\n스토어 이동 없이 바로 업데이트할까요?"
	_update_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_update_desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_update_desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_update_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_update_desc_lbl, "body", 9)
	_update_desc_lbl.add_theme_color_override("font_color", Color("#1E293B"))
	body_v.add_child(_update_desc_lbl)

	_update_status_lbl.visible = false
	_update_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(_update_status_lbl, "section", 8)
	_update_status_lbl.add_theme_color_override("font_color", Color("#0284C7"))
	body_v.add_child(_update_status_lbl)

	var brow: HBoxContainer = HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 8)
	body_v.add_child(brow)

	_update_now_btn.text = "지금 앱 내 업데이트"
	InputHandler.ensure_touch_target(_update_now_btn, 148.0, 30.0)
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
	ThemePreset.apply_ghost_button_theme(_update_later_btn, preset)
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
			if not _update_modal.visible and _elapsed >= MIN_LOADING_HOLD:
				_go_to_title()
		)
		add_child(_timeout_timer)
		_timeout_timer.start()
		um.call_deferred("check_for_update")
	else:
		_status_lbl.text = "데이터 & 리그 로스터 로딩 중..."
		_timeout_timer.one_shot = true
		_timeout_timer.wait_time = 0.65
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
	if _entered_title or _fading_out:
		return
	_fading_out = true
	# HUD만 살짝 걷어내고 배경은 그대로 둔 채 타이틀로 (배경이 이어짐)
	var tw: Tween = create_tween()
	tw.tween_property(_hud_layer, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func() -> void:
		_entered_title = true
		# 로딩 애니메이션 모드/시간을 타이틀로 넘겨 같은 장면처럼 이어지게
		if _backdrop != null:
			Engine.set_meta("rally_carry_mode", str(_backdrop.get("mode")))
			Engine.set_meta("rally_carry_time", float(_backdrop.get("_t")))
		get_tree().change_scene_to_file("res://ui/Views/TitleView.tscn")
	)


func _get_capture_arg() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-phase3b="):
			return arg.trim_prefix("--capture-phase3b=")
	return ""


func _run_phase3b_capture(cap_dir: String) -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null:
		gs.call("new_career", "rebuild_dynasty", 1, "와일드카드 VC")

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


