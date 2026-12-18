class_name PlayerRevealOverlay
extends Control

## 영입·드래프트·콜업 시 골드 실루엣 두구두구 연출 → 플래시 → 컬러 2x(96px) 공개 오버레이

signal reveal_finished()

const POT_COLORS: Dictionary = {
	"S": Color("#EA580C"), "A": Color("#0284C7"), "B": Color("#16A34A"), "C": Color("#64748B")
}

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)
var _font_broadcast: Font = ThemePreset.create_broadcast_font()

var _player_data: Dictionary = {}
var _header_tag: String = "NEW SIGNING!"
var _timer: float = 0.0
var _revealed: bool = false
var _flash_alpha: float = 0.0
var _particles: Array[Dictionary] = []

var _card: PanelContainer = PanelContainer.new()
var _banner_lbl: Label = Label.new()
var _name_lbl: Label = Label.new()
var _meta_lbl: Label = Label.new()
var _hint_lbl: Label = Label.new()
var _art_canvas: Control = null
var _fx_canvas: Control = null


class _RevealArtCanvas extends Control:
	var owner_ref: PlayerRevealOverlay = null

	func _init(p_owner: PlayerRevealOverlay) -> void:
		owner_ref = p_owner
		custom_minimum_size = Vector2(104.0, 108.0)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		if owner_ref != null:
			owner_ref._draw_art_canvas(self)


class _RevealFxCanvas extends Control:
	var owner_ref: PlayerRevealOverlay = null

	func _init(p_owner: PlayerRevealOverlay) -> void:
		owner_ref = p_owner
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		if owner_ref != null:
			owner_ref._draw_fx_canvas(self)


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 80
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.035, 0.067, 0.133, 0.78)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	_card.set_anchors_preset(Control.PRESET_CENTER)
	_card.offset_left = -168.0
	_card.offset_right = 168.0
	_card.offset_top = -108.0
	_card.offset_bottom = 108.0
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var reveal_sb: StyleBoxFlat = ThemePreset.make_dark_hud_style(Color("#0F1D33"), Color("#FACC15"), 6)
	reveal_sb.content_margin_left = 14.0
	reveal_sb.content_margin_right = 14.0
	reveal_sb.content_margin_top = 10.0
	reveal_sb.content_margin_bottom = 10.0
	_card.add_theme_stylebox_override("panel", reveal_sb)
	add_child(_card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	_card.add_child(vbox)

	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.add_theme_font_override("font", _font_broadcast)
	_banner_lbl.add_theme_font_size_override("font_size", 11)
	_banner_lbl.add_theme_color_override("font_color", Color("#FACC15"))
	vbox.add_child(_banner_lbl)

	_art_canvas = _RevealArtCanvas.new(self)
	vbox.add_child(_art_canvas)

	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(_name_lbl, "heading", 12)
	_name_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	vbox.add_child(_name_lbl)

	_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meta_lbl.add_theme_font_override("font", _font_bold)
	_meta_lbl.add_theme_font_size_override("font_size", 9)
	_meta_lbl.add_theme_color_override("font_color", Color("#38BDF8"))
	vbox.add_child(_meta_lbl)

	_hint_lbl.text = "터치하여 계속"
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_override("font", _font_reg)
	_hint_lbl.add_theme_font_size_override("font_size", 8)
	_hint_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	vbox.add_child(_hint_lbl)

	_fx_canvas = _RevealFxCanvas.new(self)
	add_child(_fx_canvas)


func reveal_player(p: Dictionary, header_tag: String = "NEW SIGNING!") -> void:
	_player_data = p.duplicate(true)
	_header_tag = header_tag
	_timer = 0.0
	_revealed = false
	_flash_alpha = 0.0
	_particles.clear()
	_banner_lbl.text = header_tag
	_name_lbl.text = "???"
	_meta_lbl.text = "스카우트 리포트 개봉 중..."
	_hint_lbl.text = "터치하여 즉시 공개"
	visible = true
	if _art_canvas != null:
		_art_canvas.queue_redraw()
	if _fx_canvas != null:
		_fx_canvas.queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_timer += delta
	if not _revealed and _timer >= 0.45:
		_complete_reveal()
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 4.0)
	var next_p: Array[Dictionary] = []
	for pt_var in _particles:
		var pt: Dictionary = pt_var as Dictionary
		var lf: float = float(pt.get("life", 0.0)) - delta
		if lf > 0.0:
			var vel: Vector2 = (pt["vel"] as Vector2) + Vector2(0.0, 140.0 * delta)
			pt["vel"] = vel
			pt["pos"] = (pt["pos"] as Vector2) + vel * delta
			pt["life"] = lf
			next_p.append(pt)
	_particles = next_p
	if _art_canvas != null:
		_art_canvas.queue_redraw()
	if _fx_canvas != null:
		_fx_canvas.queue_redraw()


func _complete_reveal() -> void:
	_revealed = true
	_flash_alpha = 0.85
	var sm: Object = get_node_or_null("/root/SoundManager")
	if sm != null and sm.has_method("play_score"):
		sm.call("play_score", true)

	var pname: String = str(_player_data.get("name", "선수"))
	var nick: String = str(_player_data.get("nickname", ""))
	var pos_s: String = str(_player_data.get("pos", "OH"))
	var pot: String = str(_player_data.get("potential", "B"))
	var age_v: int = int(_player_data.get("age", 20))
	var st: Dictionary = _player_data.get("stats", {}) as Dictionary
	var sum_v: float = 0.0
	for sk in ["pwr", "rcv", "set", "blk", "srv", "spd"]:
		sum_v += float(st.get(sk, 65))
	var ovr: int = roundi(sum_v / 6.0)

	_name_lbl.text = ("[%s] %s  「%s」" % [pos_s, pname, nick]) if nick != "" else ("[%s] %s" % [pos_s, pname])
	_meta_lbl.text = "%d세 · 잠재력 %s급 · OVR %d" % [age_v, pot, ovr]
	_meta_lbl.add_theme_color_override("font_color", POT_COLORS.get(pot, Color("#38BDF8")) as Color)
	_hint_lbl.text = "터치하여 확인 완료"

	var center: Vector2 = size * 0.5 + Vector2(0.0, -8.0)
	var cols: Array[Color] = [Color("#FACC15"), Color("#38BDF8"), Color("#FFFFFF"), Color("#EA580C")]
	for i in range(20):
		var ang: float = (TAU / 20.0) * float(i)
		var spd: float = randf_range(50.0, 130.0)
		_particles.append({
			"pos": center,
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 20.0),
			"life": randf_range(0.35, 0.70),
			"size": 3.0 if (i % 2 == 0) else 2.0,
			"color": cols[i % cols.size()]
		})


func _draw_art_canvas(canvas: Control) -> void:
	if not visible or _player_data.is_empty():
		return
	var cx: float = floorf(canvas.size.x * 0.5)
	var cy: float = floorf(canvas.size.y - 6.0)
	var shake_x: float = roundf(sin(_timer * 65.0) * 3.0) if not _revealed else 0.0
	var pos: Vector2 = Vector2(cx + shake_x, cy)

	var vis: Dictionary = CourtRenderer.resolve_player_visual(_player_data)
	var hair_idx: int = int(vis["hair_style"])
	var skin_col: Color = vis["skin_col"] as Color
	var hair_col: Color = vis["hair_col"] as Color
	var acc_idx: int = int(vis["accessory"])
	var role: String = str(_player_data.get("pos", "OH"))
	var j_col: Color = Color("#10B981") if role == "L" else Color("#2563EB")

	if not _revealed:
		# 도트 규칙 + 등장 연출 #3-1: 해당 선수 헤어 실루엣 그대로 2x(96px) 골드 실루엣 두구두구
		canvas.draw_rect(Rect2(cx - 52.0, cy - 100.0, 104.0, 104.0), Color("#091122"))
		canvas.draw_rect(Rect2(cx - 52.0, cy - 100.0, 104.0, 104.0), Color("#FACC15"), false, 2.0)
		if CourtRenderer._ensure_modular_sheets_loaded():
			var sil_tex: Texture2D = _get_gold_silhouette_tex(0, 4 if acc_idx == 1 else (5 if acc_idx == 2 else hair_idx))
			var dest_r: Rect2 = Rect2(floorf(pos.x) - 48.0, floorf(pos.y) - 96.0 + 4.0, 96.0, 96.0)
			canvas.draw_texture_rect(sil_tex, dest_r, false)
		else:
			canvas.draw_rect(Rect2(pos.x - 24.0, pos.y - 72.0, 48.0, 64.0), Color("#FACC15"))
	else:
		canvas.draw_rect(Rect2(cx - 52.0, cy - 100.0, 104.0, 104.0), Color("#1E3356"))
		canvas.draw_rect(Rect2(cx - 52.0, cy - 100.0, 104.0, 104.0), Color("#38BDF8"), false, 2.0)
		CourtRenderer.draw_sd_character_sprite(
			canvas, pos, j_col, j_col.darkened(0.3), Color.WHITE, CourtRenderer.DUNGREED_OUTLINE,
			skin_col, hair_col, 1.0, "idle", 4.0, hair_idx, acc_idx, _timer, false
		)


func _draw_fx_canvas(canvas: Control) -> void:
	if not visible or _player_data.is_empty():
		return
	var cx: float = floorf(canvas.size.x * 0.5)
	for pt_var in _particles:
		var pt: Dictionary = pt_var as Dictionary
		var pv: Vector2 = pt["pos"] as Vector2
		var ps: float = float(pt["size"])
		canvas.draw_rect(Rect2(roundf(pv.x), roundf(pv.y), ps, ps), pt["color"] as Color)

	if _flash_alpha > 0.0:
		canvas.draw_rect(Rect2(cx - 168.0, canvas.size.y * 0.5 - 108.0, 336.0, 216.0), Color(1.0, 1.0, 1.0, _flash_alpha))


static var _sil_cache: Dictionary = {}


static func _get_gold_silhouette_tex(pose_idx: int, hair_idx: int) -> Texture2D:
	var key: String = "%d_%d" % [pose_idx, hair_idx]
	if _sil_cache.has(key):
		return _sil_cache[key] as Texture2D
	var img: Image = Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var b_src: Image = CourtRenderer._mannequin_base_img
	var h_src: Image = CourtRenderer._hair_base_img
	var bx0: int = clampi(pose_idx, 0, 3) * 48
	var hx0: int = posmod(hair_idx, 6) * 48
	for y in range(48):
		for x in range(48):
			var ba: float = b_src.get_pixel(bx0 + x, y).a if b_src != null else 0.0
			var ha: float = h_src.get_pixel(hx0 + x, y).a if h_src != null else 0.0
			if ba >= 0.1 or ha >= 0.1:
				var gold: Color = Color("#FEF08A") if ((x + y) % 7 == 0) else Color("#FACC15")
				img.set_pixel(x, y, gold)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_sil_cache[key] = tex
	return tex


func _gui_input(event: InputEvent) -> void:
	var tapped: bool = false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		tapped = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		tapped = (event as InputEventScreenTouch).pressed
	if not tapped:
		return
	if not _revealed:
		_complete_reveal()
		if _art_canvas != null:
			_art_canvas.queue_redraw()
		if _fx_canvas != null:
			_fx_canvas.queue_redraw()
	else:
		visible = false
		reveal_finished.emit()
