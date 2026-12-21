class_name PressRoomOverlay
extends Control

## [2-A] FM 스타일 16-bit 프레스룸 공식 기자회견 오버레이
## - 배경: res://assets/ui/pressroom_bg.png (Nearest, Keep Aspect Covered, modulate #D8E0EB)
## - 단상(Y 65~88%) 중앙 뒤에 우리 팀 감독 실제 인게임 SD 스프라이트 + 스포트라이트/마이크 전경
## - 기자 질문 카드와 어조 뱃지 답변 선택지를 상단 스폰서 벽면(Y 32~185)에 배치해 감독/단상을 절대 가리지 않음
## - 입장 및 답변 직후 은은한 카메라 플래시(화이트 알파 펄스) + 기자 메모 + 사기/신뢰/라이벌 변화 토스트

signal choice_selected(choice: Dictionary)
signal skip_requested()
signal feedback_finished()

const PRESSROOM_BG_PATH: String = "res://assets/ui/pressroom_bg.png"
const BG_MODULATE: Color = Color("#D8E0EB")

const TONE_STYLES: Dictionary = {
	"passionate": {"label": "열정적", "bg": Color("#F9691A"), "hi": Color("#FF9A4D"), "sh": Color("#A83B08")},
	"calm": {"label": "침착함", "bg": Color("#1E88A8"), "hi": Color("#4DE2F7"), "sh": Color("#0F4C63")},
	"provocative": {"label": "도발적", "bg": Color("#C93B3B"), "hi": Color("#F26D6D"), "sh": Color("#781D1D")},
	"humble": {"label": "겸손함", "bg": Color("#26995C"), "hi": Color("#54D98C"), "sh": Color("#155C36")}
}

var _font_bold: Font = ThemePreset.create_korean_font(true)
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_px: Font = ThemePreset.create_pixel_font(true)

var _bg_rect: TextureRect = TextureRect.new()
var _stage_fx: _PressRoomStageFx = null
var _mgr_clip: Control = Control.new()
var _mgr_canvas: _PressRoomManagerSprite = null
var _mic_fg: _PressRoomMicForeground = null

var _step_lbl: Label = Label.new()
var _skip_btn: Button = Button.new()
var _reporter_lbl: Label = Label.new()
var _question_lbl: Label = Label.new()
var _choices_vbox: VBoxContainer = VBoxContainer.new()

var _memo_panel: PanelContainer = PanelContainer.new()
var _memo_lbl: Label = Label.new()
var _toast_panel: PanelContainer = PanelContainer.new()
var _toast_title_lbl: Label = Label.new()
var _toast_body_lbl: Label = Label.new()

var _flash_rect: ColorRect = ColorRect.new()
var _flash_tween: Tween = null
var _feedback_tween: Tween = null
var _waiting_advance: bool = false
var _advance_timer: float = 0.0
const ADVANCE_DELAY: float = 1.05


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	if ResourceLoader.exists("res://ui/theme/rally_pixel_theme.tres"):
		var t_res: Resource = ResourceLoader.load("res://ui/theme/rally_pixel_theme.tres")
		if t_res is Theme:
			theme = t_res as Theme
	_build_ui()


func _process(delta: float) -> void:
	if _mgr_canvas != null and visible:
		_mgr_canvas.step(delta)
	if _stage_fx != null and visible:
		_stage_fx.step(delta)
	if _waiting_advance and visible:
		_advance_timer -= delta
		if _advance_timer <= 0.0:
			_complete_feedback_wait()


func _gui_input(event: InputEvent) -> void:
	if not _waiting_advance:
		return
	var tapped: bool = false
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		tapped = true
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		tapped = true
	if tapped:
		_complete_feedback_wait()
		accept_event()


func _build_ui() -> void:
	# 1. 배경: pressroom_bg.png (Nearest, Keep Aspect Covered, modulate #D8E0EB)
	_bg_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_rect.modulate = BG_MODULATE
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(PRESSROOM_BG_PATH):
		var bg_tex: Texture2D = load(PRESSROOM_BG_PATH) as Texture2D
		_bg_rect.texture = bg_tex
	add_child(_bg_rect)
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 2. 상단 벽면 어둡게 보정 + 감독 뒤 스포트라이트/그림자 + 기자단 플래시 스파크
	_stage_fx = _PressRoomStageFx.new()
	_stage_fx.position = Vector2.ZERO
	_stage_fx.size = Vector2(640.0, 360.0)
	_stage_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage_fx)
	_stage_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 3. 단상 중앙 뒤 감독 SD 스프라이트 (y=256 단상 상판 라인에서 클립해 실제 단상 뒤에 선 연출)
	_mgr_clip.position = Vector2(256.0, 174.0)
	_mgr_clip.size = Vector2(128.0, 82.0)
	_mgr_clip.clip_contents = true
	_mgr_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mgr_clip)

	_mgr_canvas = _PressRoomManagerSprite.new()
	_mgr_canvas.position = Vector2.ZERO
	_mgr_canvas.size = Vector2(128.0, 82.0)
	_mgr_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mgr_clip.add_child(_mgr_canvas)

	# 4. 단상 앞 3연 마이크 전경 (감독 상체 아래쪽에 겹쳐 깊이감 확보)
	_mic_fg = _PressRoomMicForeground.new()
	_mic_fg.position = Vector2.ZERO
	_mic_fg.size = Vector2(640.0, 360.0)
	_mic_fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mic_fg)
	_mic_fg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 5. 최상단 LIVE PRESS ROOM 헤더 바 (y: 4..28)
	var hdr_bar: PanelContainer = PanelContainer.new()
	hdr_bar.theme_type_variation = &"HudPanel"
	hdr_bar.position = Vector2(12.0, 4.0)
	hdr_bar.size = Vector2(616.0, 24.0)
	var hdr_sb: StyleBoxFlat = ThemePreset.make_dark_hud_style(Color("#0A1220F2"), Color("#1E1624"), 2)
	hdr_sb.border_width_bottom = 2
	hdr_sb.border_color = Color("#22B8CF")
	hdr_sb.content_margin_left = 8.0
	hdr_sb.content_margin_right = 8.0
	hdr_sb.content_margin_top = 2.0
	hdr_sb.content_margin_bottom = 2.0
	hdr_bar.add_theme_stylebox_override("panel", hdr_sb)
	add_child(hdr_bar)

	var hdr_row: HBoxContainer = HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 6)
	hdr_bar.add_child(hdr_row)

	var live_dot: Label = Label.new()
	live_dot.text = "● LIVE"
	live_dot.add_theme_font_override("font", _font_px)
	live_dot.add_theme_font_size_override("font_size", 8)
	live_dot.add_theme_color_override("font_color", Color("#E04848"))
	hdr_row.add_child(live_dot)

	var live_title: Label = Label.new()
	live_title.text = "PRESS ROOM · 공식 기자회견"
	live_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	live_title.add_theme_font_override("font", _font_px)
	live_title.add_theme_font_size_override("font_size", 9)
	live_title.add_theme_color_override("font_color", Color("#F1F5F9"))
	live_title.add_theme_color_override("font_outline_color", Color("#1E1624"))
	live_title.add_theme_constant_override("outline_size", 1)
	hdr_row.add_child(live_title)

	_step_lbl.text = "Q 1 / 2"
	_step_lbl.add_theme_font_override("font", _font_px)
	_step_lbl.add_theme_font_size_override("font_size", 8)
	_step_lbl.add_theme_color_override("font_color", Color("#F5B731"))
	hdr_row.add_child(_step_lbl)

	_skip_btn.text = "건너뛰기"
	_skip_btn.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(_skip_btn, 62.0, 20.0)
	_skip_btn.add_theme_font_size_override("font_size", 8)
	_skip_btn.pressed.connect(func() -> void: skip_requested.emit())
	hdr_row.add_child(_skip_btn)

	# 6. 상단 스폰서 벽면: 기자 질문 카드 (y: 32..78 — 감독/단상 Y 195~317 완전 비침범)
	var q_panel: PanelContainer = PanelContainer.new()
	q_panel.theme_type_variation = &"HudPanel"
	q_panel.position = Vector2(12.0, 32.0)
	q_panel.size = Vector2(616.0, 46.0)
	var q_sb: StyleBoxFlat = ThemePreset.make_dark_hud_style(Color("#101827EE"), Color("#1E1624"), 2)
	q_sb.border_width_left = 3
	q_sb.border_color = Color("#F9691A")
	q_sb.content_margin_left = 10.0
	q_sb.content_margin_right = 10.0
	q_sb.content_margin_top = 4.0
	q_sb.content_margin_bottom = 4.0
	q_panel.add_theme_stylebox_override("panel", q_sb)
	add_child(q_panel)

	var q_vbox: VBoxContainer = VBoxContainer.new()
	q_vbox.add_theme_constant_override("separation", 2)
	q_panel.add_child(q_vbox)

	_reporter_lbl.text = "박지훈 배구전문기자 · RALLY SPORTS DAILY"
	_reporter_lbl.add_theme_font_override("font", _font_bold)
	_reporter_lbl.add_theme_font_size_override("font_size", 7)
	_reporter_lbl.add_theme_color_override("font_color", Color("#F5B731"))
	q_vbox.add_child(_reporter_lbl)

	_question_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_question_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_question_lbl.add_theme_font_override("font", _font_bold)
	_question_lbl.add_theme_font_size_override("font_size", 9)
	_question_lbl.add_theme_color_override("font_color", Color("#F1F5F9"))
	q_vbox.add_child(_question_lbl)

	# 7. 상단 스폰서 벽면: 답변 선택지 리스트 (y: 82..184 — 감독 머리 y>=192 위쪽 안전 확보)
	_choices_vbox.position = Vector2(12.0, 82.0)
	_choices_vbox.size = Vector2(616.0, 102.0)
	_choices_vbox.add_theme_constant_override("separation", 3)
	add_child(_choices_vbox)

	# 8. 좌측 하단(단상 좌측 여백): 기자 메모 연출 카드 (y: 260..304, x: 14..234)
	_memo_panel.visible = false
	_memo_panel.position = Vector2(14.0, 260.0)
	_memo_panel.size = Vector2(220.0, 44.0)
	var m_sb: StyleBoxFlat = ThemePreset.make_dark_hud_style(Color("#101827F2"), Color("#F5B731"), 2)
	m_sb.border_width_left = 3
	m_sb.content_margin_left = 8.0
	m_sb.content_margin_right = 8.0
	m_sb.content_margin_top = 4.0
	m_sb.content_margin_bottom = 4.0
	_memo_panel.add_theme_stylebox_override("panel", m_sb)
	add_child(_memo_panel)

	var mv: VBoxContainer = VBoxContainer.new()
	mv.add_theme_constant_override("separation", 2)
	_memo_panel.add_child(mv)

	var m_hdr: Label = Label.new()
	m_hdr.text = "✎ 기자단 속기 메모"
	m_hdr.add_theme_font_override("font", _font_px)
	m_hdr.add_theme_font_size_override("font_size", 7)
	m_hdr.add_theme_color_override("font_color", Color("#F5B731"))
	mv.add_child(m_hdr)

	_memo_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_memo_lbl.add_theme_font_override("font", _font_reg)
	_memo_lbl.add_theme_font_size_override("font_size", 8)
	_memo_lbl.add_theme_color_override("font_color", Color("#F1F5F9"))
	mv.add_child(_memo_lbl)

	# 9. 우측 하단(단상 우측 여백): 사기/신뢰/라이벌 변화 토스트 (y: 260..304, x: 406..626)
	_toast_panel.visible = false
	_toast_panel.position = Vector2(406.0, 260.0)
	_toast_panel.size = Vector2(220.0, 44.0)
	var t_sb: StyleBoxFlat = ThemePreset.make_dark_hud_style(Color("#101827F2"), Color("#2FB36D"), 2)
	t_sb.border_width_left = 3
	t_sb.content_margin_left = 8.0
	t_sb.content_margin_right = 8.0
	t_sb.content_margin_top = 4.0
	t_sb.content_margin_bottom = 4.0
	_toast_panel.add_theme_stylebox_override("panel", t_sb)
	add_child(_toast_panel)

	var tv: VBoxContainer = VBoxContainer.new()
	tv.add_theme_constant_override("separation", 2)
	_toast_panel.add_child(tv)

	_toast_title_lbl.text = "● 반응 즉시 반영"
	_toast_title_lbl.add_theme_font_override("font", _font_px)
	_toast_title_lbl.add_theme_font_size_override("font_size", 7)
	_toast_title_lbl.add_theme_color_override("font_color", Color("#54D98C"))
	tv.add_child(_toast_title_lbl)

	_toast_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_body_lbl.add_theme_font_override("font", _font_bold)
	_toast_body_lbl.add_theme_font_size_override("font_size", 8)
	_toast_body_lbl.add_theme_color_override("font_color", Color("#F1F5F9"))
	tv.add_child(_toast_body_lbl)

	# 10. 카메라 플래시 화이트 알파 펄스 오버레이
	_flash_rect.position = Vector2.ZERO
	_flash_rect.size = Vector2(640.0, 360.0)
	_flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.z_index = 20
	add_child(_flash_rect)
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func open_conference(state: Dictionary) -> void:
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var club_name: String = str(club.get("club_name", "와일드카드 VC"))
	var home_vis: Dictionary = ThemePreset.resolve_club_visual(state, "home", club_name)
	if _mgr_canvas != null:
		_mgr_canvas.configure(
			home_vis.get("primary", Color("#2563EB")) as Color,
			home_vis.get("secondary", Color("#38BDF8")) as Color
		)
	_memo_panel.visible = false
	_toast_panel.visible = false
	_waiting_advance = false
	visible = true
	trigger_camera_flash(0.42, 0.28)


func show_question(q: Dictionary, step_idx: int, total_steps: int) -> void:
	_waiting_advance = false
	_step_lbl.text = "Q %d / %d" % [step_idx + 1, maxi(1, total_steps)]
	_reporter_lbl.text = str(q.get("reporter", "스포츠부 기자 · RALLY SPORTS DAILY"))
	_question_lbl.text = str(q.get("question", ""))
	_memo_panel.visible = false
	_toast_panel.visible = false

	ThemePreset.clear_children(_choices_vbox)
	var choices: Array = q.get("choices", []) as Array
	for ch_var in choices:
		var ch: Dictionary = ch_var as Dictionary
		_choices_vbox.add_child(_build_choice_row(ch))


func _build_choice_row(ch: Dictionary) -> Control:
	var tone_key: String = str(ch.get("tone", "calm"))
	var t_meta: Dictionary = TONE_STYLES.get(tone_key, TONE_STYLES["calm"]) as Dictionary
	var t_lbl: String = str(ch.get("tone_label", t_meta["label"]))
	var t_bg: Color = t_meta["bg"] as Color
	var t_hi: Color = t_meta["hi"] as Color

	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(616.0, 22.0)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_NONE

	var sb_n: StyleBoxFlat = StyleBoxFlat.new()
	sb_n.bg_color = Color("#131E33EE")
	sb_n.border_color = Color("#2C3E5E")
	sb_n.set_border_width_all(1)
	sb_n.border_width_left = 3
	sb_n.border_color = t_bg
	sb_n.set_corner_radius_all(2)
	sb_n.content_margin_left = 6.0
	sb_n.content_margin_right = 6.0
	sb_n.content_margin_top = 2.0
	sb_n.content_margin_bottom = 2.0

	var sb_h: StyleBoxFlat = sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color("#1E2F4EF5")
	sb_h.border_color = t_hi

	var sb_p: StyleBoxFlat = sb_n.duplicate() as StyleBoxFlat
	sb_p.bg_color = Color("#0F1829")
	sb_p.border_color = t_hi

	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 6.0
	row.offset_right = -6.0
	row.offset_top = 2.0
	row.offset_bottom = -2.0
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	btn.add_child(row)

	# FM 어조 뱃지 ([열정적] 오렌지 / [침착함] 시안 / [도발적] 레드 / [겸손함] 그린)
	var badge: PanelContainer = PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var b_sb: StyleBoxFlat = StyleBoxFlat.new()
	b_sb.bg_color = t_bg
	b_sb.border_color = Color("#1E1624")
	b_sb.set_border_width_all(1)
	b_sb.set_corner_radius_all(2)
	b_sb.content_margin_left = 5.0
	b_sb.content_margin_right = 5.0
	b_sb.content_margin_top = 1.0
	b_sb.content_margin_bottom = 1.0
	badge.add_theme_stylebox_override("panel", b_sb)
	row.add_child(badge)

	var b_txt: Label = Label.new()
	b_txt.text = "[%s]" % t_lbl
	b_txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b_txt.add_theme_font_override("font", _font_px)
	b_txt.add_theme_font_size_override("font_size", 7)
	b_txt.add_theme_color_override("font_color", Color("#FFFFFF"))
	badge.add_child(b_txt)

	# 발언 본문
	var quote_lbl: Label = Label.new()
	quote_lbl.text = "\"%s\"" % str(ch.get("label", ""))
	quote_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quote_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quote_lbl.clip_text = true
	quote_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quote_lbl.add_theme_font_override("font", _font_bold)
	quote_lbl.add_theme_font_size_override("font_size", 8)
	quote_lbl.add_theme_color_override("font_color", Color("#F1F5F9"))
	row.add_child(quote_lbl)

	# 예상 영향 아이콘 칩 (단순 수치 대신 사기/신뢰/라이벌 아이콘)
	var chips_row: HBoxContainer = HBoxContainer.new()
	chips_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips_row.add_theme_constant_override("separation", 3)
	chips_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chips_row)

	var md: int = int(ch.get("morale_delta", 0))
	var td: int = int(ch.get("trust_delta", 0))
	var rd: int = int(ch.get("rival_delta", 0))
	var sd: int = int(ch.get("stamina_delta", 0))
	if md != 0:
		chips_row.add_child(_make_impact_chip("사기" + ("▲" if md > 0 else "▼"), Color("#2FB36D") if md > 0 else Color("#E04848")))
	if td != 0:
		chips_row.add_child(_make_impact_chip("신뢰" + ("▲" if td > 0 else "▼"), Color("#22B8CF") if td > 0 else Color("#E04848")))
	if rd != 0:
		chips_row.add_child(_make_impact_chip("라이벌" + ("▲" if rd > 0 else "▼"), Color("#E04848") if rd > 0 else Color("#2FB36D")))
	if sd != 0 and md == 0:
		chips_row.add_child(_make_impact_chip("체력▲", Color("#F5B731")))

	var picked: Dictionary = ch
	btn.pressed.connect(func() -> void:
		if _waiting_advance:
			return
		for child in _choices_vbox.get_children():
			if child is Button:
				(child as Button).disabled = true
		choice_selected.emit(picked)
	)
	return btn


func _make_impact_chip(txt: String, col: Color) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(col.r, col.g, col.b, 0.18)
	sb.border_color = col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 3.0
	sb.content_margin_right = 3.0
	sb.content_margin_top = 0.5
	sb.content_margin_bottom = 0.5
	p.add_theme_stylebox_override("panel", sb)
	var l: Label = Label.new()
	l.text = txt
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", _font_bold)
	l.add_theme_font_size_override("font_size", 7)
	l.add_theme_color_override("font_color", col.lightened(0.18))
	p.add_child(l)
	return p


func show_answer_feedback(result: Dictionary) -> void:
	trigger_camera_flash(0.48, 0.28)
	if _stage_fx != null:
		_stage_fx.burst_camera_flashes()
	if _mgr_canvas != null:
		_mgr_canvas.nod()

	var memo: String = str(result.get("memo", "기자단: 감독의 공식 발언을 기사에 반영합니다."))
	var fb: String = str(result.get("feedback", "발언 반영 완료"))
	var tone_key: String = str(result.get("tone", "calm"))
	var t_meta: Dictionary = TONE_STYLES.get(tone_key, TONE_STYLES["calm"]) as Dictionary
	var t_lbl: String = str(result.get("tone_label", t_meta["label"]))

	_memo_lbl.text = memo
	_memo_panel.visible = true
	_toast_title_lbl.text = "● [%s] 발언 반응 반영" % t_lbl
	_toast_title_lbl.add_theme_color_override("font_color", t_meta["hi"] as Color)
	_toast_body_lbl.text = fb
	_toast_panel.visible = true

	if _feedback_tween != null and _feedback_tween.is_valid():
		_feedback_tween.kill()
	_memo_panel.modulate.a = 0.0
	_toast_panel.modulate.a = 0.0
	_memo_panel.position.y = 266.0
	_toast_panel.position.y = 266.0
	_feedback_tween = create_tween().set_parallel(true)
	_feedback_tween.tween_property(_memo_panel, "modulate:a", 1.0, 0.10)
	_feedback_tween.tween_property(_memo_panel, "position:y", 260.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_feedback_tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.10)
	_feedback_tween.tween_property(_toast_panel, "position:y", 260.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_waiting_advance = true
	_advance_timer = ADVANCE_DELAY


func _complete_feedback_wait() -> void:
	if not _waiting_advance:
		return
	_waiting_advance = false
	feedback_finished.emit()


func trigger_camera_flash(peak_alpha: float = 0.42, dur: float = 0.26) -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_rect.color = Color(1.0, 1.0, 1.0, clampf(peak_alpha, 0.15, 0.60))
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash_rect, "color:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


class _PressRoomStageFx extends Control:
	var _t: float = 0.0
	var _flashes: Array[Dictionary] = []
	var _next_flash: float = 0.9

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		burst_camera_flashes()

	func step(dt: float) -> void:
		_t += dt
		var alive: Array[Dictionary] = []
		for fl in _flashes:
			var a: float = float(fl["age"]) + dt
			if a < float(fl["dur"]):
				fl["age"] = a
				alive.append(fl)
		_flashes = alive
		_next_flash -= dt
		if _next_flash <= 0.0:
			_flashes.append({
				"x": randf_range(64.0, 576.0),
				"y": randf_range(316.0, 344.0),
				"age": 0.0,
				"dur": 0.26,
				"r": randf_range(6.0, 10.0)
			})
			_next_flash = randf_range(1.1, 2.3)
		queue_redraw()

	func burst_camera_flashes() -> void:
		_flashes.append({"x": 96.0, "y": 328.0, "age": 0.0, "dur": 0.30, "r": 10.0})
		_flashes.append({"x": 222.0, "y": 330.0, "age": 0.04, "dur": 0.26, "r": 8.0})
		_flashes.append({"x": 420.0, "y": 328.0, "age": 0.02, "dur": 0.30, "r": 10.0})
		_flashes.append({"x": 534.0, "y": 332.0, "age": 0.06, "dur": 0.26, "r": 9.0})

	func _draw() -> void:
		# 상단 UI 가독성을 높이는 은은한 어두운 그라데이션 스크림 (하단 단상/기자석은 밝게 유지)
		draw_rect(Rect2(0.0, 0.0, 640.0, 186.0), Color(0.04, 0.07, 0.14, 0.30))

		# 감독 뒤 은은한 스포트라이트 빔 + 민트 타일 대비 부드러운 다중 후광 그림자
		draw_colored_polygon(PackedVector2Array([
			Vector2(292.0, 184.0), Vector2(348.0, 184.0),
			Vector2(382.0, 260.0), Vector2(258.0, 260.0)
		]), Color(1.0, 0.96, 0.85, 0.06))

		for ring in range(4):
			var rr: float = 48.0 - float(ring) * 8.0
			var ry: float = 34.0 - float(ring) * 5.0
			var pts: PackedVector2Array = PackedVector2Array()
			for i in range(24):
				var ang: float = TAU * float(i) / 24.0
				pts.append(Vector2(320.0 + cos(ang) * rr, 224.0 + sin(ang) * ry))
			draw_colored_polygon(pts, Color(0.04, 0.07, 0.14, 0.09))

		# 하단 기자석 카메라 플래시 스파크
		for fl in _flashes:
			var p: float = 1.0 - float(fl["age"]) / maxf(0.01, float(fl["dur"]))
			var fx: float = float(fl["x"])
			var fy: float = float(fl["y"])
			var r: float = float(fl["r"]) * (0.65 + 0.35 * p)
			var col: Color = Color(1.0, 0.98, 0.88, 0.85 * p)
			draw_rect(Rect2(roundf(fx - r), roundf(fy - 1.0), roundf(r * 2.0), 2.0), col)
			draw_rect(Rect2(roundf(fx - 1.0), roundf(fy - r), 2.0, roundf(r * 2.0)), col)
			draw_circle(Vector2(fx, fy), 2.5 * p, Color(1.0, 1.0, 1.0, 0.9 * p))


class _PressRoomManagerSprite extends Control:
	var _primary: Color = Color("#1E3A8A")
	var _trim: Color = Color("#38BDF8")
	var _t: float = 0.0
	var _nod_t: float = 0.0

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func configure(prim: Color, sec: Color) -> void:
		_primary = prim.darkened(0.28)
		_trim = sec
		queue_redraw()

	func step(dt: float) -> void:
		_t += dt
		if _nod_t > 0.0:
			_nod_t = maxf(0.0, _nod_t - dt)
		queue_redraw()

	func nod() -> void:
		_nod_t = 0.32

	func _draw() -> void:
		var nod_y: float = sin((_nod_t / 0.32) * PI) * 3.0 if _nod_t > 0.0 else 0.0
		# 단상 상판(클립 하단 y=82) 바로 뒤에서 상체·얼굴이 또렷하게 보이도록 배치
		var foot: Vector2 = Vector2(64.0, 92.0 + nod_y)
		CourtRenderer.draw_sd_character_sprite(
			self,
			foot,
			_primary,
			_primary.darkened(0.32),
			_trim,
			Color("#1E1624"),
			Color("#F6C9A5"),
			Color("#1E2430"),
			1.0,
			"idle",
			2.65,
			2,
			0,
			_t * 0.7,
			false,
			-1,
			1.0,
			{"face_type": 0}
		)


class _PressRoomMicForeground extends Control:
	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		# 배경 pressroom_bg.png의 단상 마이크 위치(x≈286/320/354, y=256 상판)에 맞춰 전경 마이크 재강조
		var mics: Array[Vector2] = [Vector2(286.0, 256.0), Vector2(320.0, 256.0), Vector2(354.0, 256.0)]
		for idx in range(mics.size()):
			var mx: float = mics[idx].x
			var my: float = mics[idx].y
			draw_rect(Rect2(mx - 5.0, my - 2.0, 10.0, 3.0), Color("#1E1624"))
			draw_rect(Rect2(mx - 4.0, my - 1.0, 8.0, 1.0), Color("#475569"))
			draw_rect(Rect2(mx - 1.0, my - 12.0, 2.0, 11.0), Color("#1E1624"))
			if idx == 1:
				draw_rect(Rect2(mx - 3.0, my - 17.0, 6.0, 6.0), Color("#1E1624"))
				draw_rect(Rect2(mx - 2.0, my - 16.0, 4.0, 4.0), Color("#64748B"))
				draw_rect(Rect2(mx - 2.0, my - 14.0, 4.0, 1.0), Color("#CBD5E1"))
			else:
				var tilt: float = -2.0 if idx == 0 else 2.0
				draw_rect(Rect2(mx - 2.0 + tilt, my - 16.0, 5.0, 5.0), Color("#1E1624"))
				draw_rect(Rect2(mx - 1.0 + tilt, my - 15.0, 3.0, 3.0), Color("#64748B"))
