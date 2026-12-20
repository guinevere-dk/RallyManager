extends Node

## 앱 진입점: 정적 부팅 스플래시(Frame 0)에서 끊김 없이 이어지는 남녀 대표 에이스 점프서브 인트로
## -> 화면 중앙 배구공 임팩트 + 픽셀 로딩 바 & 전술 팁 + Google Play 인앱 업데이트 선확인 후 TitleView 진입

var _splash_root: Control = Control.new()
var _intro_canvas: _JumpServeIntroCanvas = null
var _hud_layer: Control = Control.new()
var _status_lbl: Label = Label.new()
var _load_bar_fill: ColorRect = ColorRect.new()
var _load_pct_lbl: Label = Label.new()
var _tip_lbl: Label = Label.new()
var _skip_lbl: Label = Label.new()
var _load_prog: float = 0.0
var _intro_elapsed: float = 0.0
var _impact_elapsed: float = 0.0
var _update_gate_done: bool = false
var _update_modal: PanelContainer = PanelContainer.new()
var _update_desc_lbl: Label = Label.new()
var _update_status_lbl: Label = Label.new()
var _update_now_btn: Button = Button.new()
var _update_later_btn: Button = Button.new()
var _entered_title: bool = false
var _leaving_to_title: bool = false
var _fade_overlay: ColorRect = ColorRect.new()
var _timeout_timer: Timer = Timer.new()

const IMPACT_TIME: float = 1.32
const MIN_POST_IMPACT_HOLD: float = 0.85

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

	# 1. 심리스 부팅 -> 점프서브 애니메이션 캔버스 (640x360 전체)
	_intro_canvas = _JumpServeIntroCanvas.new()
	_intro_canvas.position = Vector2.ZERO
	_intro_canvas.size = Vector2(640.0, 360.0)
	_intro_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_canvas.ace_gender = "women" if (randi() % 2 == 0) else "men"
	_intro_canvas.sfx_callback = Callable(self, "_on_intro_sfx")
	stage.add_child(_intro_canvas)

	# 2. 공 임팩트 후 나타나는 타이틀 + 박힌 공 아래 픽셀 로딩 바 & 하단 전술 팁 레이어
	_hud_layer.position = Vector2.ZERO
	_hud_layer.size = Vector2(640.0, 360.0)
	_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.modulate = Color(1.0, 1.0, 1.0, 0.0)
	stage.add_child(_hud_layer)

	var brand_shadow: Label = Label.new()
	brand_shadow.text = "RALLY MANAGER"
	brand_shadow.position = Vector2(82, 24)
	brand_shadow.size = Vector2(480, 30)
	brand_shadow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(brand_shadow, "display_pixel", 22)
	brand_shadow.add_theme_color_override("font_color", Color("#091122"))
	_hud_layer.add_child(brand_shadow)

	var brand_lbl: Label = Label.new()
	brand_lbl.text = "RALLY MANAGER"
	brand_lbl.position = Vector2(80, 22)
	brand_lbl.size = Vector2(480, 30)
	brand_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(brand_lbl, "display_pixel", 22)
	brand_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	_hud_layer.add_child(brand_lbl)

	var accent_rule: ColorRect = ColorRect.new()
	accent_rule.color = Color("#38BDF8")
	accent_rule.position = Vector2(264, 53)
	accent_rule.size = Vector2(112, 2)
	_hud_layer.add_child(accent_rule)

	var sub_b: Label = Label.new()
	sub_b.text = "PRO VOLLEYBALL MANAGEMENT  ·  WILDCARD EDITION"
	sub_b.position = Vector2(80, 59)
	sub_b.size = Vector2(480, 16)
	sub_b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(sub_b, "section", 8)
	sub_b.add_theme_color_override("font_color", Color("#93C5FD"))
	_hud_layer.add_child(sub_b)

	# 박힌 배구공(중앙 y=152, 반경 40px) 바로 아래 가로 브로드캐스트 로딩 바
	var bar_bg: Panel = Panel.new()
	bar_bg.position = Vector2(152, 226)
	bar_bg.size = Vector2(336, 16)
	var b_sb: StyleBoxFlat = StyleBoxFlat.new()
	b_sb.bg_color = Color("#091122EE")
	b_sb.border_color = Color("#334B70")
	b_sb.set_border_width_all(1)
	b_sb.border_width_bottom = 2
	b_sb.set_corner_radius_all(4)
	bar_bg.add_theme_stylebox_override("panel", b_sb)
	_hud_layer.add_child(bar_bg)

	_load_bar_fill.color = Color("#0EA5E9")
	_load_bar_fill.position = Vector2(4, 3)
	_load_bar_fill.size = Vector2(0, 9)
	bar_bg.add_child(_load_bar_fill)

	var bar_shine: ColorRect = ColorRect.new()
	bar_shine.color = Color(0.88, 0.97, 1.0, 0.45)
	bar_shine.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar_shine.offset_bottom = 2.0
	_load_bar_fill.add_child(bar_shine)

	_status_lbl.text = "리소스 & 리그 로스터 로딩 중..."
	_status_lbl.position = Vector2(152, 247)
	_status_lbl.size = Vector2(256, 16)
	ThemePreset.apply_font_token(_status_lbl, "caption", 8)
	_status_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	_hud_layer.add_child(_status_lbl)

	_load_pct_lbl.text = "0%"
	_load_pct_lbl.position = Vector2(408, 247)
	_load_pct_lbl.size = Vector2(80, 16)
	_load_pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ThemePreset.apply_font_token(_load_pct_lbl, "stat", 8)
	_load_pct_lbl.add_theme_color_override("font_color", Color("#FACC15"))
	_hud_layer.add_child(_load_pct_lbl)

	# 하단 전술 팁 방송 바 (두꺼운 좌측 보더 제거 -> 깔끔한 인라인 TIP 배지 + 다크 글래스)
	var tip_bg: PanelContainer = PanelContainer.new()
	tip_bg.position = Vector2(56, 280)
	tip_bg.size = Vector2(528, 28)
	tip_bg.add_theme_stylebox_override("panel", ThemePreset.make_dark_hud_style(Color("#091122D9"), Color("#294066"), 4))
	_hud_layer.add_child(tip_bg)

	var tip_row: HBoxContainer = HBoxContainer.new()
	tip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tip_row.add_theme_constant_override("separation", 8)
	tip_bg.add_child(tip_row)

	var tip_badge: PanelContainer = PanelContainer.new()
	tip_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tip_badge.add_theme_stylebox_override("panel", ThemePreset.make_tag_style(Color("#0284C7"), Color("#38BDF8"), 3))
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
	_tip_lbl.add_theme_color_override("font_color", Color("#F1F5F9"))
	tip_row.add_child(_tip_lbl)

	_skip_lbl.text = "화면을 터치하면 바로 시작합니다"
	_skip_lbl.position = Vector2(160, 324)
	_skip_lbl.size = Vector2(320, 16)
	_skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skip_lbl.visible = false
	ThemePreset.apply_font_token(_skip_lbl, "caption", 8)
	_skip_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	_hud_layer.add_child(_skip_lbl)

	var ver_lbl: Label = Label.new()
	ver_lbl.text = "v1.1.10"
	ver_lbl.position = Vector2(540, 336)
	ver_lbl.size = Vector2(88, 16)
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ThemePreset.apply_font_token(ver_lbl, "stat", 8)
	ver_lbl.add_theme_color_override("font_color", Color("#64748B"))
	_hud_layer.add_child(ver_lbl)

	_build_update_modal(stage)

	# 타이틀(밝은 스카이 배경)로 넘어갈 때 색이 뚝 끊기지 않게 덮는 페이드 오버레이
	_fade_overlay.color = Color(0.388, 0.765, 0.929, 0.0) # #63C3ED, 타이틀 배경색과 동일
	_fade_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_overlay.z_index = 90
	_splash_root.add_child(_fade_overlay)


func _on_intro_sfx(tag: String) -> void:
	var snd: Object = get_node_or_null("/root/SoundManager")
	if snd == null:
		return
	if tag == "serve":
		snd.call("play_serve", 1.05)
	elif tag == "impact":
		snd.call("play_spike", 0.95)


func _process(delta: float) -> void:
	if _entered_title or not is_instance_valid(_splash_root) or not _splash_root.visible:
		return
	var dt: float = minf(delta, 0.05)
	_intro_elapsed += dt
	if _intro_canvas != null:
		_intro_canvas.step_time(dt)

	if _intro_elapsed >= IMPACT_TIME:
		_impact_elapsed += dt
		var hud_a: float = clampf(_impact_elapsed / 0.22, 0.0, 1.0)
		_hud_layer.modulate = Color(1.0, 1.0, 1.0, hud_a)
		var target_prog: float = 0.82 if not _update_gate_done else 1.0
		_load_prog = move_toward(_load_prog, target_prog, dt * 1.35)
		_load_bar_fill.size.x = floorf(328.0 * clampf(_load_prog, 0.0, 1.0))
		_load_pct_lbl.text = "%d%%" % roundi(_load_prog * 100.0)
		if _update_gate_done and not _update_modal.visible:
			_skip_lbl.visible = true
			if _impact_elapsed >= MIN_POST_IMPACT_HOLD and _load_prog >= 0.99:
				_go_to_title()
	else:
		# 임팩트 전에도 내부적으로 로딩 초기 진행률만 살짝 준비해 둠
		var pre_target: float = 0.24 if not _update_gate_done else 0.32
		_load_prog = move_toward(_load_prog, pre_target, dt * 0.28)
		_load_bar_fill.size.x = floorf(328.0 * clampf(_load_prog, 0.0, 1.0))
		_load_pct_lbl.text = "%d%%" % roundi(_load_prog * 100.0)


func _unhandled_input(event: InputEvent) -> void:
	if _entered_title or _leaving_to_title or _update_modal.visible:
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
			if not _update_modal.visible and _impact_elapsed >= MIN_POST_IMPACT_HOLD:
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
	if _entered_title or _leaving_to_title:
		return
	_leaving_to_title = true
	# 밝은 테마 로딩(fix4~fix6)이 남긴 carry 메타가 있으면 타이틀 정착 연출이
	# 엉뚱한 자세에서 시작하므로 비워서 타이틀 기본 구도로 바로 들어가게 한다.
	Engine.set_meta("rally_carry_mode", "")
	Engine.set_meta("rally_carry_time", 0.0)
	# 어두운 아레나 로딩 -> 밝은 스카이 타이틀 전환을 페이드로 연결
	var tw: Tween = create_tween()
	tw.tween_property(_fade_overlay, "color:a", 1.0, 0.3)
	tw.tween_callback(func() -> void:
		_entered_title = true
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


## ---------------------------------------------------------------------------
## 정적 부팅 스플래시(splash_1280x720.png Frame 0)에서 끊김 없이 이어지는
## 남녀 랜덤 대표 에이스 점프서브 -> 화면 중앙 배구공 임팩트 2D 픽셀 캔버스
## ---------------------------------------------------------------------------
class _JumpServeIntroCanvas extends Control:
	var ace_gender: String = "women"
	var sfx_callback: Callable = Callable()

	var _t: float = 0.0
	var _serve_sfx_done: bool = false
	var _impact_sfx_done: bool = false
	var _sparks: Array[Dictionary] = []
	var _sil_tex: Texture2D = null

	const T_SPOT_END: float = 0.28
	const T_TOSS_END: float = 0.68
	const T_JUMP_END: float = 1.08
	const T_IMPACT: float = 1.32

	const BALL_HOLD_POS: Vector2 = Vector2(348.0, 272.0)
	const BALL_EMBED_POS: Vector2 = Vector2(320.0, 152.0)

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		clip_contents = true
		_build_frame0_silhouette_texture()
		# 임팩트 픽셀 파편 사전 초기화 (결정론적 방사형 분포)
		for i in range(14):
			var ang: float = (TAU / 14.0) * float(i) + 0.18 * float(i % 3)
			var spd: float = 125.0 + float((i * 37) % 110)
			var col: Color = Color("#FACC15") if (i % 2 == 0) else Color("#38BDF8")
			_sparks.append({"ang": ang, "spd": spd, "sz": 4.0 if (i % 3 == 0) else 3.0, "col": col})

	func _build_frame0_silhouette_texture() -> void:
		if not ResourceLoader.exists("res://assets/sprites/bald_mannequin_sheet_48px.png"):
			return
		var sheet_tex: Texture2D = load("res://assets/sprites/bald_mannequin_sheet_48px.png") as Texture2D
		if sheet_tex == null:
			return
		var src_img: Image = sheet_tex.get_image()
		if src_img == null or src_img.get_width() < 48 or src_img.get_height() < 48:
			return
		var sil: Image = Image.create(48, 48, false, Image.FORMAT_RGBA8)
		var rim_c: Color = Color(0.22, 0.74, 0.97, 0.90)
		var core_c: Color = Color("#0B1224")
		var mid_c: Color = Color("#162442")
		for y in range(48):
			for x in range(48):
				if src_img.get_pixel(x, y).a <= 0.08:
					continue
				var is_edge: bool = false
				for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx < 0 or nx >= 48 or ny < 0 or ny >= 48 or src_img.get_pixel(nx, ny).a <= 0.08:
						is_edge = true
						break
				if is_edge:
					sil.set_pixel(x, y, rim_c)
				elif y >= 28 and y <= 38:
					sil.set_pixel(x, y, mid_c)
				else:
					sil.set_pixel(x, y, core_c)
		_sil_tex = ImageTexture.create_from_image(sil)

	func step_time(dt: float) -> void:
		_t += dt
		if not _serve_sfx_done and _t >= T_JUMP_END:
			_serve_sfx_done = true
			if sfx_callback.is_valid():
				sfx_callback.call("serve")
		if not _impact_sfx_done and _t >= T_IMPACT:
			_impact_sfx_done = true
			if sfx_callback.is_valid():
				sfx_callback.call("impact")
		queue_redraw()

	func _ease_out(x: float) -> float:
		var c: float = clampf(x, 0.0, 1.0)
		return 1.0 - pow(1.0 - c, 3.0)

	func _ease_in_out(x: float) -> float:
		var c: float = clampf(x, 0.0, 1.0)
		return c * c * (3.0 - 2.0 * c)

	func _draw() -> void:
		var lit: float = _ease_out(clampf(_t / T_SPOT_END, 0.0, 1.0))
		var post_imp: float = maxf(0.0, _t - T_IMPACT)

		# 임팩트 순간 화면 쉐이크
		var shake_off: Vector2 = Vector2.ZERO
		if post_imp > 0.0 and post_imp < 0.36:
			var decay: float = pow(1.0 - post_imp / 0.36, 2.0)
			shake_off = Vector2(
				roundf(sin(post_imp * 74.0) * 10.0 * decay),
				roundf(cos(post_imp * 62.0) * 8.0 * decay)
			)

		draw_set_transform(shake_off, 0.0, Vector2.ONE)

		# 1. 경기장 배경 + 코트 원근 + 네트 (Frame 0과 동일 좌표계)
		_draw_arena_and_court(lit)

		# 2. 상단 스포트라이트 빔 (점등 시 3개 빔으로 확장)
		_draw_spotlights(lit)

		# 3. 도약/임팩트 스피드 라인 & 코트 먼지
		_draw_motion_accents()

		# 4. 게임 본편과 동일한 2등신 SD 픽셀 대표 에이스 (Frame 0 실루엣 -> 풀컬러 SD 점등 -> 토스 -> 점프 -> 정면 강서브)
		_draw_ace_sequence(lit)

		# 5. 배구공 비행 / 중앙 임팩트 전 궤적
		if _t < T_IMPACT:
			_draw_flying_ball(lit)

		# 6. 임팩트 이후: 배경 살짝 디밍 + 픽셀 균열/충격파 + 중앙에 박혀 회전하는 대형 배구공
		if _t >= T_IMPACT:
			var dim_a: float = clampf(post_imp / 0.22, 0.0, 1.0) * 0.56
			draw_rect(Rect2(-16.0, -16.0, 672.0, 392.0), Color(0.035, 0.065, 0.135, dim_a))
			_draw_impact_effects(post_imp)
			_draw_embedded_ball(post_imp)

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_arena_and_court(lit: float) -> void:
		draw_rect(Rect2(-16.0, -16.0, 672.0, 392.0), Color("#132038"))
		draw_rect(Rect2(-16.0, -16.0, 672.0, 64.0), Color("#0B1324"))
		draw_rect(Rect2(-16.0, 48.0, 672.0, 3.0), Color("#192A48").lerp(Color("#2B4778"), lit))

		var lamp_lens: Color = Color("#2D4266").lerp(Color("#F8FAFC"), lit)
		for lx in [130.0, 320.0, 510.0]:
			draw_rect(Rect2(lx - 26.0, 18.0, 52.0, 10.0), Color("#1B2942"))
			draw_rect(Rect2(lx - 22.0, 28.0, 44.0, 4.0), lamp_lens)
			if lit > 0.1:
				draw_rect(Rect2(lx - 28.0, 31.0, 56.0, 4.0), Color(0.22, 0.74, 0.97, 0.32 * lit))

		draw_rect(Rect2(-16.0, 140.0, 672.0, 76.0), Color("#0F1A30").lerp(Color("#132342"), lit))
		draw_rect(Rect2(-16.0, 166.0, 672.0, 2.0), Color("#1A2B4A").lerp(Color("#294270"), lit))
		draw_rect(Rect2(-16.0, 194.0, 672.0, 2.0), Color("#1E3256").lerp(Color("#325085"), lit))
		draw_rect(Rect2(-16.0, 214.0, 672.0, 2.0), Color("#28416E").lerp(Color("#38BDF8"), lit * 0.65))

		var outer_floor: Color = Color("#17233B").lerp(Color("#1D3D6E"), lit)
		var wood_main: Color = Color("#24314C").lerp(Color("#C98E4E"), lit)
		var wood_band: Color = Color("#1D2840").lerp(Color("#B57B3E"), lit)
		draw_rect(Rect2(-16.0, 216.0, 672.0, 160.0), outer_floor)
		draw_colored_polygon(PackedVector2Array([
			Vector2(176.0, 216.0), Vector2(464.0, 216.0),
			Vector2(566.0, 360.0), Vector2(74.0, 360.0)
		]), wood_main)

		for band in [[228.0, 14.0], [256.0, 16.0], [292.0, 20.0], [330.0, 24.0]]:
			var by: float = float(band[0])
			var bh: float = float(band[1])
			var t1: float = (by - 216.0) / 144.0
			var t2: float = (by + bh - 216.0) / 144.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(176.0 - 102.0 * t1, by),
				Vector2(464.0 + 102.0 * t1, by),
				Vector2(464.0 + 102.0 * t2, by + bh),
				Vector2(176.0 - 102.0 * t2, by + bh)
			]), Color(wood_band.r, wood_band.g, wood_band.b, 0.55))

		var side_col: Color = Color("#8FA6C7").lerp(Color("#F8FAFC"), lit)
		var end_col: Color = Color("#AFC4E0").lerp(Color("#FFFFFF"), lit)
		var atk_col: Color = Color("#5C7396").lerp(Color("#F1F5F9"), lit * 0.85)
		draw_line(Vector2(176.0, 216.0), Vector2(74.0, 360.0), side_col, 3.0)
		draw_line(Vector2(464.0, 216.0), Vector2(566.0, 360.0), side_col, 3.0)
		draw_rect(Rect2(156.0, 244.0, 328.0, 2.0), atk_col)
		draw_rect(Rect2(114.0, 302.0, 412.0, 3.0), end_col)

		var pole_col: Color = Color("#233554").lerp(Color("#3B5580"), lit)
		var tape_col: Color = Color("#7A92B8").lerp(Color("#F8FAFC"), lit)
		var ant_col: Color = Color("#7F2B3E").lerp(Color("#EF4444"), lit)
		draw_rect(Rect2(164.0, 152.0, 5.0, 70.0), pole_col)
		draw_rect(Rect2(471.0, 152.0, 5.0, 70.0), pole_col)
		draw_rect(Rect2(166.0, 134.0, 2.0, 18.0), ant_col)
		draw_rect(Rect2(472.0, 134.0, 2.0, 18.0), ant_col)
		draw_rect(Rect2(169.0, 164.0, 302.0, 3.0), tape_col)
		draw_rect(Rect2(169.0, 200.0, 302.0, 2.0), Color("#475E82").lerp(Color("#CBD5E1"), lit * 0.7))
		var mesh_c: Color = Color(0.16, 0.24, 0.39, 0.65).lerp(Color(0.85, 0.92, 1.0, 0.35), lit)
		for nx in range(174, 470, 10):
			draw_rect(Rect2(float(nx), 167.0, 1.0, 33.0), mesh_c)
		for ny in range(173, 200, 8):
			draw_rect(Rect2(169.0, float(ny), 302.0, 1.0), mesh_c)

	func _draw_spotlights(lit: float) -> void:
		var outer_a: float = lerpf(22.0 / 255.0, 0.16, lit)
		var inner_a: float = lerpf(18.0 / 255.0, 0.14, lit)
		draw_colored_polygon(PackedVector2Array([
			Vector2(298.0, 32.0), Vector2(342.0, 32.0),
			Vector2(438.0, 318.0), Vector2(202.0, 318.0)
		]), Color(0.22, 0.74, 0.97, outer_a))
		draw_colored_polygon(PackedVector2Array([
			Vector2(308.0, 32.0), Vector2(332.0, 32.0),
			Vector2(384.0, 310.0), Vector2(256.0, 310.0)
		]), Color(0.88, 0.96, 1.0, inner_a))

		if lit > 0.05:
			var side_a: float = 0.09 * lit
			draw_colored_polygon(PackedVector2Array([
				Vector2(108.0, 32.0), Vector2(152.0, 32.0),
				Vector2(376.0, 314.0), Vector2(216.0, 314.0)
			]), Color(0.22, 0.74, 0.97, side_a))
			draw_colored_polygon(PackedVector2Array([
				Vector2(488.0, 32.0), Vector2(532.0, 32.0),
				Vector2(424.0, 314.0), Vector2(264.0, 314.0)
			]), Color(0.98, 0.80, 0.08, side_a * 0.75))

	func _draw_motion_accents() -> void:
		if _t >= 0.72 and _t < T_IMPACT + 0.15:
			var jp: float = clampf((_t - 0.72) / 0.36, 0.0, 1.0)
			var dust_a: float = (1.0 - jp) * 0.65
			if dust_a > 0.02:
				var spread: float = 16.0 + jp * 44.0
				draw_circle(Vector2(320.0 - spread, 302.0 - jp * 6.0), 6.0 + jp * 6.0, Color(0.95, 0.97, 1.0, dust_a))
				draw_circle(Vector2(320.0 + spread, 302.0 - jp * 6.0), 6.0 + jp * 6.0, Color(0.95, 0.97, 1.0, dust_a))
				draw_circle(Vector2(320.0 - spread * 0.5, 304.0), 5.0 + jp * 4.0, Color(0.22, 0.74, 0.97, dust_a * 0.7))
				draw_circle(Vector2(320.0 + spread * 0.5, 304.0), 5.0 + jp * 4.0, Color(0.22, 0.74, 0.97, dust_a * 0.7))

		if _t >= T_JUMP_END and _t < T_IMPACT:
			var fp: float = clampf((_t - T_JUMP_END) / (T_IMPACT - T_JUMP_END), 0.0, 1.0)
			for i in range(18):
				var ang: float = (TAU / 18.0) * float(i) + 0.1
				var dir: Vector2 = Vector2(cos(ang), sin(ang))
				var r0: float = lerpf(110.0, 62.0, fp) + float((i * 19) % 28)
				var r1: float = 340.0
				var c_ln: Color = Color(0.22, 0.74, 0.97, 0.45 * fp) if (i % 2 == 0) else Color(1.0, 0.96, 0.85, 0.38 * fp)
				draw_line(BALL_EMBED_POS + dir * r0, BALL_EMBED_POS + dir * r1, c_ln, 2.0)

	func _draw_ace_sequence(lit: float) -> void:
		var jump_h: float = 0.0
		var scale_f: float = 1.0
		var crouch_y: float = 0.0
		var sd_pose: String = "idle"
		var dir_x: float = 1.0

		if _t < T_SPOT_END:
			sd_pose = "idle"
		elif _t < T_TOSS_END:
			var pu: float = (_t - T_SPOT_END) / (T_TOSS_END - T_SPOT_END)
			if pu < 0.28:
				sd_pose = "receive"
				crouch_y = sin((pu / 0.28) * PI) * 6.0
			else:
				sd_pose = "set"
		elif _t < T_JUMP_END:
			var ju_all: float = (_t - T_TOSS_END) / (T_JUMP_END - T_TOSS_END)
			if ju_all < 0.26:
				sd_pose = "receive"
				crouch_y = sin((ju_all / 0.26) * PI) * 10.0
			else:
				var ju: float = (ju_all - 0.26) / 0.74
				sd_pose = "spike"
				jump_h = _ease_out(ju) * 114.0
				scale_f = 1.0 + _ease_out(ju) * 0.20
		else:
			var fall_u: float = clampf((_t - T_IMPACT) / 0.45, 0.0, 1.0)
			sd_pose = "spike" if fall_u < 0.65 else "idle"
			jump_h = lerpf(114.0, 28.0, _ease_in_out(fall_u))
			scale_f = lerpf(1.20, 1.08, fall_u)

		# 바닥 스포트라이트 풀 & 동적 점프 그림자 (Frame 0과 동일 좌표 y=304)
		var sh_scale: float = clampf(1.0 - jump_h / 200.0, 0.42, 1.0)
		_draw_ellipse_filled(Vector2(320.0, 304.0), 58.0 * sh_scale, 12.0 * sh_scale, Color(0.22, 0.74, 0.97, lerpf(30.0 / 255.0, 0.22, lit)))
		_draw_ellipse_filled(Vector2(320.0, 304.0), 30.0 * sh_scale, 7.0 * sh_scale, Color(0.03, 0.05, 0.10, 0.84 * sh_scale))

		var pos_foot: Vector2 = Vector2(320.0, 302.0 - jump_h + crouch_y)
		var sd_scale: float = 4.0 * scale_f

		# 게임 본편과 완벽히 동일한 모듈형 2등신 SD 스프라이트 렌더링
		var is_w: bool = (ace_gender == "women")
		var jersey_c: Color = Color("#2563EB") if is_w else Color("#1D4ED8")
		var shadow_c: Color = jersey_c.darkened(0.28)
		var trim_c: Color = Color("#38BDF8")
		var skin_c: Color = Color("#F7CEAF") if is_w else Color("#EAB996")
		var hair_c: Color = Color("#1E293B") if is_w else Color("#27272A")
		var hair_st: int = 7 if is_w else 1
		var acc_st: int = 0 if is_w else 1
		var extra_v: Dictionary = {
			"face_type": 1 if is_w else 2,
			"knee_pad": is_w,
			"arm_sleeve": not is_w,
			"hair_pin": is_w
		}

		if lit > 0.02:
			CourtRenderer.draw_sd_character_sprite(
				self, pos_foot,
				jersey_c, shadow_c, trim_c, Color("#1E1624"),
				skin_c, hair_c, dir_x, sd_pose, sd_scale,
				hair_st, acc_st, _t, false, -1, 1.0, extra_v
			)

		# Frame 0 정적 부팅 스플래시와 100% 동일한 SD 실루엣 오버레이 (lit 0->1로 자연스럽게 페이드아웃)
		if lit < 0.98 and _sil_tex != null:
			var draw_sz: float = roundf(48.0 * CourtRenderer.MODULAR_BASE_SCALE * sd_scale)
			var foot_p: float = roundf(2.0 * CourtRenderer.MODULAR_BASE_SCALE * sd_scale)
			var sil_rect: Rect2 = Rect2(floorf(pos_foot.x) - draw_sz * 0.5, floorf(pos_foot.y) - draw_sz + foot_p, draw_sz, draw_sz)
			draw_texture_rect(_sil_tex, sil_rect, false, Color(1.0, 1.0, 1.0, 1.0 - lit))

		# 타격 순간 임팩트 히트 스타 (1.08s .. 1.24s)
		if _t >= T_JUMP_END and _t < T_JUMP_END + 0.16:
			var hu: float = (_t - T_JUMP_END) / 0.16
			var ha: float = 1.0 - hu
			var hp: Vector2 = Vector2(326.0, 114.0)
			var sr: float = 12.0 + hu * 26.0
			draw_circle(hp, 8.0 * ha, Color(1.0, 1.0, 1.0, ha))
			for k in range(8):
				var ka: float = (TAU / 8.0) * float(k)
				var kd: Vector2 = Vector2(cos(ka), sin(ka))
				draw_line(hp + kd * 4.0, hp + kd * sr, Color(0.98, 0.80, 0.08, ha), 2.5)

	func _draw_flying_ball(lit: float) -> void:
		var bpos: Vector2 = BALL_HOLD_POS
		var brad: float = 11.0
		var spin: float = 0.0

		if _t < T_SPOT_END:
			bpos = BALL_HOLD_POS
			brad = 11.0
			spin = 0.0
		elif _t < T_TOSS_END:
			var tu: float = (_t - T_SPOT_END) / (T_TOSS_END - T_SPOT_END)
			if tu < 0.24:
				bpos = BALL_HOLD_POS + Vector2(0.0, sin((tu / 0.24) * PI) * 5.0)
			else:
				var arc_u: float = (tu - 0.24) / 0.76
				bpos = Vector2(lerpf(BALL_HOLD_POS.x, 326.0, arc_u), lerpf(BALL_HOLD_POS.y - 4.0, 52.0, _ease_out(arc_u)))
				spin = arc_u * 5.0
				for k in range(1, 4):
					var prev_u: float = maxf(0.0, arc_u - float(k) * 0.08)
					var tp: Vector2 = Vector2(lerpf(BALL_HOLD_POS.x, 326.0, prev_u), lerpf(BALL_HOLD_POS.y - 4.0, 52.0, _ease_out(prev_u)))
					draw_circle(tp, 9.5 - float(k) * 2.0, Color(0.22, 0.74, 0.97, 0.24 - float(k) * 0.06))
		elif _t < T_JUMP_END:
			var ju: float = (_t - T_TOSS_END) / (T_JUMP_END - T_TOSS_END)
			bpos = Vector2(lerpf(326.0, 326.0, ju), 52.0 + ju * ju * 62.0)
			brad = lerpf(11.0, 14.0, ju)
			spin = 5.0 + ju * 6.0
		else:
			var fu: float = clampf((_t - T_JUMP_END) / (T_IMPACT - T_JUMP_END), 0.0, 1.0)
			var zoom_u: float = fu * fu * fu
			bpos = Vector2(326.0, 114.0).lerp(BALL_EMBED_POS, fu)
			brad = lerpf(14.0, 46.0, zoom_u)
			spin = 11.0 + fu * 14.0
			for k in range(1, 5):
				var au: float = maxf(0.0, fu - float(k) * 0.11)
				var ap: Vector2 = Vector2(326.0, 114.0).lerp(BALL_EMBED_POS, au)
				var ar: float = lerpf(14.0, 46.0, au * au * au)
				var ac: Color = Color(0.22, 0.74, 0.97, 0.34 - float(k) * 0.07) if (k % 2 == 1) else Color(0.98, 0.80, 0.08, 0.28 - float(k) * 0.06)
				draw_circle(ap, ar * 1.08, ac)

		var glow_a: float = lerpf(0.15, 0.24, lit)
		draw_circle(bpos, brad + 7.0, Color(0.22, 0.74, 0.97, glow_a))
		draw_circle(bpos, brad + 3.0, Color(0.22, 0.74, 0.97, glow_a * 1.8))
		_draw_pixel_volleyball(bpos, brad, spin)

	func _draw_impact_effects(post_imp: float) -> void:
		if post_imp < 0.18:
			var fa: float = pow(1.0 - post_imp / 0.18, 2.0) * 0.72
			draw_rect(Rect2(-16.0, -16.0, 672.0, 392.0), Color(0.88, 0.97, 1.0, fa))

		if post_imp < 0.55:
			var ru: float = _ease_out(post_imp / 0.55)
			var ra: float = (1.0 - ru) * 0.85
			draw_arc(BALL_EMBED_POS, 42.0 + ru * 175.0, 0.0, TAU, 36, Color(0.22, 0.74, 0.97, ra), 3.5)
			draw_arc(BALL_EMBED_POS, 36.0 + ru * 120.0, 0.0, TAU, 28, Color(0.98, 0.80, 0.08, ra * 0.75), 2.0)

		var crack_a: float = clampf(0.58 - post_imp * 0.12, 0.28, 0.58)
		for i in range(10):
			var ang: float = (TAU / 10.0) * float(i) + 0.24
			var dir: Vector2 = Vector2(cos(ang), sin(ang))
			var perp: Vector2 = Vector2(-dir.y, dir.x)
			var p0: Vector2 = BALL_EMBED_POS + dir * 38.0
			var mid_len: float = 56.0 + float((i * 23) % 24)
			var end_len: float = 78.0 + float((i * 31) % 34)
			var p1: Vector2 = BALL_EMBED_POS + dir * mid_len + perp * (6.0 if (i % 2 == 0) else -6.0)
			var p2: Vector2 = BALL_EMBED_POS + dir * end_len
			draw_line(p0, p1, Color(0.22, 0.74, 0.97, crack_a), 2.0)
			draw_line(p1, p2, Color(0.92, 0.97, 1.0, crack_a * 0.7), 1.5)

		if post_imp < 0.65:
			var su: float = post_imp / 0.65
			var sa: float = 1.0 - su
			for sp in _sparks:
				var ang_s: float = float(sp["ang"])
				var spd_s: float = float(sp["spd"])
				var sz_s: float = float(sp["sz"])
				var c_s: Color = sp["col"] as Color
				var dist: float = 34.0 + _ease_out(su) * spd_s
				var pos_s: Vector2 = BALL_EMBED_POS + Vector2(cos(ang_s), sin(ang_s)) * dist
				draw_rect(Rect2(roundf(pos_s.x - sz_s * 0.5), roundf(pos_s.y - sz_s * 0.5), sz_s, sz_s), Color(c_s.r, c_s.g, c_s.b, sa))

	func _draw_embedded_ball(post_imp: float) -> void:
		var bounce_s: float = 1.0 + exp(-post_imp * 12.0) * cos(post_imp * 28.0) * 0.14
		var r_now: float = 40.0 * bounce_s
		var spin_now: float = post_imp * 2.8

		var pulse: float = 0.5 + 0.5 * sin(post_imp * 8.0)
		draw_circle(BALL_EMBED_POS, r_now + 10.0 + pulse * 3.0, Color(0.22, 0.74, 0.97, 0.20))
		draw_circle(BALL_EMBED_POS, r_now + 5.0, Color(0.22, 0.74, 0.97, 0.42))
		_draw_pixel_volleyball(BALL_EMBED_POS, r_now, spin_now)

	func _draw_pixel_volleyball(center: Vector2, r: float, spin: float) -> void:
		var step: float = 2.0 if r <= 18.0 else 3.0
		var ri: int = int(ceilf(r + step))
		var cs: float = cos(spin)
		var sn: float = sin(spin)
		var y: float = -float(ri)
		while y <= float(ri):
			var x: float = -float(ri)
			while x <= float(ri):
				var px_c: float = x + step * 0.5
				var py_c: float = y + step * 0.5
				var dist: float = sqrt(px_c * px_c + py_c * py_c)
				if dist <= r + 1.2:
					var col: Color
					if dist > r - maxf(1.4, step * 0.85):
						col = Color("#0B1224")
					else:
						var rx: float = (px_c * cs - py_c * sn) / maxf(1.0, r)
						var ry: float = (px_c * sn + py_c * cs) / maxf(1.0, r)
						var band: float = ry + rx * 0.45 + sin(rx * 2.4) * 0.14
						if absf(band + 0.28) < 0.06 or absf(band - 0.30) < 0.06:
							col = Color("#0F172A")
						elif band < -0.28:
							col = Color("#2563EB")
						elif band > 0.30:
							col = Color("#FACC15")
						else:
							col = Color("#F8FAFC")
						var shade: float = (px_c + py_c) / maxf(1.0, r)
						if shade > 0.75:
							col = col.darkened(0.24)
						elif shade < -0.72:
							col = col.lightened(0.22)
					draw_rect(Rect2(roundf(center.x + x), roundf(center.y + y), step, step), col)
				x += step
			y += step

	func _draw_ellipse_filled(center: Vector2, rx: float, ry: float, col: Color) -> void:
		var pts: PackedVector2Array = PackedVector2Array()
		var segs: int = 24
		for i in range(segs):
			var a: float = (TAU / float(segs)) * float(i)
			pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(pts, col)
