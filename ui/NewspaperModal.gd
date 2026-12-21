class_name NewspaperModal
extends PanelContainer

## RALLY SPORTS DAILY 정통 스포츠 신문 1면 · 애니메이션 기자회견장 · 스크랩북 아카이브 (M2-Polish)

signal closed()
signal choice_applied(feedback: String)

const PAPER_BG: Color = Color("#1F2A3E")
const PAPER_ALT_BG: Color = Color("#172031")
const PAPER_RAIL_BG: Color = Color("#131C2B")
const INK_DARK: Color = Color("#F1F5F9")
const INK_MID: Color = Color("#CBD5E1")
const INK_MUTED: Color = Color("#94A3B8")
const INK_RULE_LIGHT: Color = Color("#334155")
const DOCK_NAVY: Color = Color("#101827")

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _state_ref: Dictionary = {}
var _issue_data: Dictionary = {}
var _active_tab: String = "issue"
var _archive_selected_idx: int = 0

# 상단 게임 내비게이션 크롬 (신문 본문과 시각 분리)
var _date_lbl: Label = Label.new()
var _tab_issue_btn: Button = Button.new()
var _tab_arch_btn: Button = Button.new()
var _close_btn: Button = Button.new()

# 장면 1/4/5: 주간 신문 1면 + 분리된 감독 대응 도크
var _issue_wrap: VBoxContainer = VBoxContainer.new()
var _issue_edition_lbl: Label = Label.new()
var _issue_meta_right_lbl: Label = Label.new()
var _headline_lbl: Label = Label.new()
var _issue_byline_lbl: Label = Label.new()
var _issue_quote_box: PanelContainer = PanelContainer.new()
var _issue_quote_badge_lbl: Label = Label.new()
var _issue_quote_lbl: Label = Label.new()
var _issue_photo: _PressPhotoCanvas = null
var _issue_photo_cap_lbl: Label = Label.new()
var _lead_body_lbl: Label = Label.new()
var _articles_vbox: VBoxContainer = VBoxContainer.new()
var _right_col_vbox: VBoxContainer = VBoxContainer.new()
var _issue_decision_dock: PanelContainer = PanelContainer.new()
var _issue_decision_badge: Label = Label.new()
var _issue_decision_badge_box: PanelContainer = PanelContainer.new()
var _issue_decision_title: Label = Label.new()
var _issue_decision_box: HBoxContainer = HBoxContainer.new()

# 장면 3: 애니메이션 기자회견장 + 속보 지면 + 분리된 코멘트 도크
var _breaking_wrap: VBoxContainer = VBoxContainer.new()
var _press_stage: _PressConferenceCanvas = null
var _brk_head_lbl: Label = Label.new()
var _brk_byline_lbl: Label = Label.new()
var _brk_body_lbl: Label = Label.new()
var _brk_choices_vbox: VBoxContainer = VBoxContainer.new()
var _brk_fb_lbl: Label = Label.new()

# 지난 기사 아카이브: 2패널 신문 스크랩북
var _archive_wrap: HBoxContainer = HBoxContainer.new()
var _archive_list_vbox: VBoxContainer = VBoxContainer.new()
var _archive_reader_vbox: VBoxContainer = VBoxContainer.new()
var _unfold_tween: Tween = null


class _PaperTextureOverlay:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		clip_contents = true

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 8.0 or h <= 8.0:
			return
		# 1. 은은한 세로 종이 결(paper grain)
		for gx in range(4, int(w), 6):
			var alpha_g: float = 0.035 if ((gx / 6) % 2 == 0) else 0.018
			draw_line(Vector2(float(gx), 0.0), Vector2(float(gx), h), Color(0.35, 0.28, 0.20, alpha_g), 1.0)
		# 2. 미세 신문지 점 노이즈
		for ny in range(10, int(h) - 6, 17):
			for nx in range(12, int(w) - 8, 29):
				if ((nx * 7 + ny * 13) % 5) == 0:
					draw_rect(Rect2(float(nx), float(ny), 1.0, 1.0), Color(0.28, 0.22, 0.16, 0.08))
		# 3. 중앙 세로 접힌 자국(fold crease) + 가장자리 음영
		var fold_x: float = roundf(w * 0.56)
		draw_line(Vector2(fold_x, 0.0), Vector2(fold_x, h), Color(0.11, 0.10, 0.09, 0.11), 1.0)
		draw_line(Vector2(fold_x + 1.0, 0.0), Vector2(fold_x + 1.0, h), Color(1.0, 0.99, 0.96, 0.18), 1.0)
		draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), Color(0.26, 0.22, 0.18, 0.09), false, 2.0)


class _PressPhotoCanvas:
	extends Control

	var _player_data: Dictionary = {}
	var _team_col: Color = Color("#2563EB")
	var _pose: String = "idle"

	func _init(min_w: float = 88.0, min_h: float = 54.0) -> void:
		custom_minimum_size = Vector2(min_w, min_h)
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		clip_contents = true

	func configure(player_data: Dictionary, team_col: Color = Color("#2563EB"), pose: String = "idle") -> void:
		_player_data = player_data.duplicate(true)
		_team_col = team_col
		_pose = pose
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 2.0 or h <= 2.0:
			return
		# 신문 보도사진 톤 배경 (체육관 상단 벽 + 네트 + 우드 코트)
		draw_rect(Rect2(0.0, 0.0, w, h), Color("#D8CEB8"))
		var floor_y: float = roundf(h * 0.64)
		draw_rect(Rect2(0.0, 0.0, w, floor_y), Color("#C7BFA9"))
		draw_rect(Rect2(0.0, floor_y, w, h - floor_y), Color("#D4AE7A"))
		draw_line(Vector2(0.0, floor_y), Vector2(w, floor_y), Color("#8C7A62"), 1.0)
		draw_line(Vector2(0.0, floor_y - 10.0), Vector2(w, floor_y - 10.0), Color("#78716C88"), 1.0)

		if not _player_data.is_empty():
			var vis: Dictionary = CourtRenderer.resolve_player_visual(_player_data)
			var skin_c: Color = vis.get("skin_col", Color("#F6C9A5")) as Color
			var hair_c: Color = vis.get("hair_col", Color("#1E2430")) as Color
			var hair_s: int = int(vis.get("hair_style", 0))
			var acc_s: int = int(vis.get("accessory", 0))
			var foot_pos: Vector2 = Vector2(roundf(w * 0.5), h - 5.0)
			CourtRenderer.draw_sd_character_sprite(
				self,
				foot_pos,
				_team_col,
				_team_col.darkened(0.28),
				Color("#FFFDF7"),
				Color("#1E1624"),
				skin_c,
				hair_c,
				1.0,
				_pose,
				1.75,
				hair_s,
				acc_s,
				0.0,
				true
			)
		else:
			# 선수 미지정 특집호: 간이 배구공/트로피 엠블럼
			var cx: float = roundf(w * 0.5)
			var cy: float = roundf(h * 0.48)
			draw_circle(Vector2(cx, cy), 12.0, Color("#1C1917"))
			draw_circle(Vector2(cx, cy), 10.0, Color("#FACC15"))
			draw_line(Vector2(cx - 8.0, cy - 2.0), Vector2(cx + 8.0, cy + 2.0), Color("#B45309"), 1.5)

		# 보도사진 망점/비네팅 & 이중 사진 테두리 + PRESS 각인
		draw_rect(Rect2(0.0, 0.0, w, h), Color("#F5EFE014"))
		draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), Color("#FAF6EC"), false, 1.0)
		draw_rect(Rect2(0.0, 0.0, w, h), Color("#1C1917"), false, 1.0)
		draw_rect(Rect2(w - 28.0, 2.0, 26.0, 10.0), Color("#1C1917CC"))
		var f: Font = ThemePreset.create_korean_font(true)
		draw_string(f, Vector2(w - 25.0, 10.0), "PRESS", HORIZONTAL_ALIGNMENT_LEFT, 24.0, 7, Color("#F5EFE0"))


class _PressConferenceCanvas:
	extends Control

	var _t: float = 0.0
	var _club_name: String = "RALLY MANAGER"
	var _player_data: Dictionary = {}
	var _team_col: Color = Color("#2563EB")
	var _flashes: Array[Dictionary] = []
	var _next_flash_in: float = 0.14
	var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var _shutter_cd: float = 0.8

	func _init() -> void:
		custom_minimum_size = Vector2(0.0, 114.0)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		clip_contents = true
		_rng.seed = 20261213

	func configure(club_name: String, player_data: Dictionary, team_col: Color = Color("#2563EB")) -> void:
		_club_name = club_name if club_name != "" else "RALLY MANAGER"
		_player_data = player_data.duplicate(true)
		_team_col = team_col
		_t = 0.0
		_shutter_cd = 0.5
		_flashes.clear()
		# 첫 프레임·캡처에서도 카메라 플래시 연출이 살아있도록 초기 2발 배치
		_flashes.append({"x": 112.0, "y": 89.0, "age": 0.03, "dur": 0.30, "r": 12.0})
		_flashes.append({"x": 456.0, "y": 91.0, "age": 0.09, "dur": 0.28, "r": 10.0})
		_next_flash_in = 0.22
		queue_redraw()

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_t += delta
		_shutter_cd = maxf(0.0, _shutter_cd - delta)

		var alive: Array[Dictionary] = []
		for fl in _flashes:
			var age_v: float = float(fl["age"]) + delta
			var dur_v: float = float(fl["dur"])
			if age_v < dur_v:
				fl["age"] = age_v
				alive.append(fl)
		_flashes = alive

		_next_flash_in -= delta
		if _next_flash_in <= 0.0:
			var w_cur: float = maxf(320.0, size.x)
			var h_cur: float = maxf(100.0, size.y)
			var burst_cnt: int = 1 if _rng.randf() < 0.65 else 2
			for _b in range(burst_cnt):
				var slot: int = _rng.randi_range(0, 6)
				var fx: float = (w_cur / 8.0) * float(slot + 1) + _rng.randf_range(-10.0, 10.0)
				var fy: float = h_cur - _rng.randf_range(20.0, 27.0)
				_flashes.append({
					"x": fx,
					"y": fy,
					"age": 0.0,
					"dur": _rng.randf_range(0.22, 0.34),
					"r": _rng.randf_range(9.0, 14.0)
				})
			_next_flash_in = _rng.randf_range(0.26, 0.62)
			if _shutter_cd <= 0.0:
				var sm: Object = get_node_or_null("/root/SoundManager")
				if sm != null:
					sm.call("play_click")
				_shutter_cd = 0.72

		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 10.0 or h <= 10.0:
			return
		var font_b: Font = ThemePreset.create_korean_font(true)
		var short_club: String = _club_name.left(8)

		# 1. 스폰서 백보드 (step-and-repeat wall)
		draw_rect(Rect2(0.0, 0.0, w, h), Color("#0F172A"))
		var cx: float = roundf(w * 0.5)
		draw_colored_polygon(
			PackedVector2Array([Vector2(cx - 46.0, 0.0), Vector2(cx + 46.0, 0.0), Vector2(cx + 130.0, h), Vector2(cx - 130.0, h)]),
			Color("#38BDF814")
		)

		var cols: int = 4
		var rows: int = 3
		var tile_w: float = (w - 28.0) / float(cols)
		var tile_h: float = 22.0
		var labels: Array[String] = ["RALLY LEAGUE", short_club, "RALLY MGR", "SPORTS DAILY"]
		for r_idx in range(rows):
			for c_idx in range(cols):
				var tx: float = 14.0 + float(c_idx) * tile_w + 3.0
				var ty: float = 18.0 + float(r_idx) * (tile_h + 4.0)
				draw_rect(Rect2(tx, ty, tile_w - 6.0, tile_h), Color("#17253F"))
				draw_rect(Rect2(tx, ty, tile_w - 6.0, tile_h), Color("#2B4166"), false, 1.0)
				var sp_txt: String = labels[(r_idx * 2 + c_idx) % labels.size()]
				draw_string(font_b, Vector2(tx + 4.0, ty + 14.0), sp_txt, HORIZONTAL_ALIGNMENT_CENTER, tile_w - 14.0, 7, Color("#94A3B8AA"))

		# 상단 LIVE PRESS CONFERENCE 리본
		draw_rect(Rect2(0.0, 0.0, w, 14.0), Color("#132038EB"))
		draw_line(Vector2(0.0, 14.0), Vector2(w, 14.0), Color("#06B6D4"), 1.0)
		draw_circle(Vector2(10.0, 7.0), 3.0, Color("#EF4444"))
		draw_string(font_b, Vector2(18.0, 10.0), "LIVE PRESS CONFERENCE // 공식 입단 · 기자회견장", HORIZONTAL_ALIGNMENT_LEFT, w - 30.0, 7, Color("#F8FAFC"))

		# 2. 포토월 스튜디오 바닥 매트 + 스탠딩 전신 감독 (+ 영입 선수 동석, 테이블 없음)
		var foot_y: float = h - 15.0
		draw_rect(Rect2(cx - 82.0, foot_y - 3.0, 164.0, 8.0), Color("#1E293B"))
		draw_line(Vector2(cx - 82.0, foot_y - 3.0), Vector2(cx + 82.0, foot_y - 3.0), Color("#06B6D4"), 1.5)

		var has_p: bool = not _player_data.is_empty()
		var mgr_x: float = cx - 22.0 if has_p else cx
		var mgr_bob: float = roundf(sin(_t * 2.4) * 0.8)
		CourtRenderer.draw_sd_character_sprite(
			self,
			Vector2(mgr_x, foot_y + mgr_bob),
			Color("#1E293B"),
			Color("#0F172A"),
			Color("#EA580C"),
			Color("#1E1624"),
			Color("#F6C9A5"),
			Color("#1C1917"),
			1.0,
			"idle",
			2.0,
			2,
			0,
			_t * 0.6,
			true
		)

		if has_p:
			var vis: Dictionary = CourtRenderer.resolve_player_visual(_player_data)
			var p_skin: Color = vis.get("skin_col", Color("#F6C9A5")) as Color
			var p_hair: Color = vis.get("hair_col", Color("#1E2430")) as Color
			var p_hs: int = int(vis.get("hair_style", 0))
			var p_acc: int = int(vis.get("accessory", 0))
			CourtRenderer.draw_sd_character_sprite(
				self,
				Vector2(cx + 22.0, foot_y),
				_team_col,
				_team_col.darkened(0.28),
				Color("#FFFDF7"),
				Color("#1E1624"),
				p_skin,
				p_hair,
				-1.0,
				"idle",
				2.0,
				p_hs,
				p_acc,
				_t,
				true
			)

		# 3. 중앙 하단 초소형 방송 마이크 스틱 (전신 가림 없음)
		draw_line(Vector2(cx, h - 11.0), Vector2(cx, foot_y - 4.0), Color("#475569"), 1.5)
		draw_rect(Rect2(cx - 2.0, foot_y - 7.0, 4.0, 3.5), Color("#F8FAFC"))

		# 4. 전경 기자단 실루엣 (하단 12px)
		draw_rect(Rect2(0.0, h - 12.0, w, 12.0), Color("#090D16"))
		var rep_slots: int = 7
		for ri in range(rep_slots):
			var rx: float = (w / float(rep_slots + 1)) * float(ri + 1)
			var bob_r: float = roundf(sin(_t * 4.2 + float(ri) * 1.3) * 0.6)
			draw_rect(Rect2(rx - 10.0, h - 9.0 + bob_r, 20.0, 10.0), Color("#111827"))
			draw_circle(Vector2(rx, h - 11.0 + bob_r), 4.0, Color("#111827"))
			draw_rect(Rect2(rx + 4.0, h - 14.0 + bob_r, 7.0, 4.5), Color("#334155"))

		# 5. 카메라 플래시 반짝임 (선명한 웜화이트/골드 픽셀 스파클)
		var peak_alpha: float = 0.0
		for fl in _flashes:
			var age_v: float = float(fl["age"])
			var dur_v: float = maxf(0.05, float(fl["dur"]))
			var alpha: float = clampf(1.0 - age_v / dur_v, 0.0, 1.0)
			peak_alpha = maxf(peak_alpha, alpha)
			var fp: Vector2 = Vector2(roundf(float(fl["x"])), roundf(float(fl["y"]) + 4.0))
			var sp_len: float = roundf(clampf(float(fl["r"]) * 0.55, 4.0, 8.0))
			draw_rect(Rect2(fp.x - 2.0, fp.y - 2.0, 4.0, 4.0), Color(1.0, 1.0, 0.96, alpha))
			draw_rect(Rect2(fp.x - sp_len, fp.y - 1.0, sp_len * 2.0, 2.0), Color(1.0, 0.98, 0.85, alpha * 0.92))
			draw_rect(Rect2(fp.x - 1.0, fp.y - sp_len, 2.0, sp_len * 2.0), Color(1.0, 0.98, 0.85, alpha * 0.92))
			draw_rect(Rect2(fp.x - 4.0, fp.y - 4.0, 2.0, 2.0), Color(0.98, 0.85, 0.35, alpha * 0.78))
			draw_rect(Rect2(fp.x + 2.0, fp.y - 4.0, 2.0, 2.0), Color(0.98, 0.85, 0.35, alpha * 0.78))
			draw_rect(Rect2(fp.x - 4.0, fp.y + 2.0, 2.0, 2.0), Color(0.98, 0.85, 0.35, alpha * 0.78))
			draw_rect(Rect2(fp.x + 2.0, fp.y + 2.0, 2.0, 2.0), Color(0.98, 0.85, 0.35, alpha * 0.78))

		if peak_alpha > 0.65:
			draw_rect(Rect2(0.0, 0.0, w, h), Color(1.0, 1.0, 1.0, (peak_alpha - 0.65) * 0.30))

		draw_rect(Rect2(0.0, 0.0, w, h), Color("#06B6D4"), false, 1.0)


func _make_newsprint_box(bg: Color = PAPER_BG, border: Color = LockerHubFormatter.COL_OUTLINE, border_w: int = 2, pad_h: int = 6, pad_v: int = 4) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(1)
	sb.content_margin_left = float(pad_h)
	sb.content_margin_right = float(pad_h)
	sb.content_margin_top = float(pad_v)
	sb.content_margin_bottom = float(pad_v)
	return sb


func _make_ink_rule(thickness: float = 1.0, col: Color = INK_RULE_LIGHT) -> ColorRect:
	var r: ColorRect = ColorRect.new()
	r.color = col
	r.custom_minimum_size = Vector2(0.0, thickness)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return r


func _make_double_ink_rule() -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.add_child(_make_ink_rule(2.0, LockerHubFormatter.COL_CYAN))
	box.add_child(_make_ink_rule(1.0, INK_RULE_LIGHT))
	return box


func _make_decision_dock_style(accent: Color = LockerHubFormatter.COL_GOLD, bg: Color = Color("#132038")) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = accent
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(1)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 7.0
	return sb


func _init() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -298.0
	offset_right = 298.0
	offset_top = -167.0
	offset_bottom = 167.0
	visible = false
	z_index = 65
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_stylebox_override("panel", _make_newsprint_box(DOCK_NAVY, LockerHubFormatter.COL_OUTLINE, 2, 8, 7))
	ThemePreset.attach_modal_dimmer(self, 0.78)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 4)
	add_child(root_v)

	# 1. 상단 게임 내비게이션 바 (다크 픽셀 TabActive 하이라이트 통일)
	var nav_bar: HBoxContainer = HBoxContainer.new()
	nav_bar.add_theme_constant_override("separation", 5)
	root_v.add_child(nav_bar)

	var nav_news_badge: Button = Button.new()
	nav_news_badge.text = "신문"
	nav_news_badge.theme_type_variation = &"TabActive"
	nav_news_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	InputHandler.ensure_touch_target(nav_news_badge, 38.0, 22.0)
	nav_news_badge.add_theme_font_size_override("font_size", 8)
	nav_bar.add_child(nav_news_badge)

	_tab_issue_btn.text = "오늘의 스포츠 신문"
	_tab_arch_btn.text = "지난 기사 아카이브"
	for tb in [_tab_issue_btn, _tab_arch_btn]:
		InputHandler.ensure_touch_target(tb, 118.0, 22.0)
		tb.add_theme_font_size_override("font_size", 8)
		nav_bar.add_child(tb)
	_tab_issue_btn.pressed.connect(func() -> void: _switch_tab("issue"))
	_tab_arch_btn.pressed.connect(func() -> void: _switch_tab("archive"))

	_date_lbl.text = "SEASON 1 · WEEK 1"
	_date_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_date_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ThemePreset.apply_font_token(_date_lbl, "stat", 8)
	_date_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_MUTED)
	nav_bar.add_child(_date_lbl)

	_close_btn.text = "닫기 [X]"
	_close_btn.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(_close_btn, 58.0, 22.0)
	_close_btn.add_theme_font_size_override("font_size", 8)
	_close_btn.pressed.connect(close)
	nav_bar.add_child(_close_btn)

	# 2-A. 주간 정통 스포츠 신문 1면 + 분리된 인터뷰 선택 도크
	_issue_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_issue_wrap.add_theme_constant_override("separation", 4)
	root_v.add_child(_issue_wrap)

	var broadsheet: PanelContainer = PanelContainer.new()
	broadsheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	broadsheet.add_theme_stylebox_override("panel", _make_newsprint_box(PAPER_BG, LockerHubFormatter.COL_OUTLINE, 2, 9, 7))
	_issue_wrap.add_child(broadsheet)

	var sheet_v: VBoxContainer = VBoxContainer.new()
	sheet_v.add_theme_constant_override("separation", 4)
	broadsheet.add_child(sheet_v)

	broadsheet.add_child(_PaperTextureOverlay.new())

	# 마스트헤드 줄
	var mast_row: HBoxContainer = HBoxContainer.new()
	mast_row.add_theme_constant_override("separation", 6)
	sheet_v.add_child(mast_row)

	_issue_edition_lbl.text = "제1호 · 스포츠 일간지"
	_issue_edition_lbl.custom_minimum_size = Vector2(120.0, 0.0)
	ThemePreset.apply_font_token(_issue_edition_lbl, "caption", 7)
	_issue_edition_lbl.add_theme_color_override("font_color", INK_MUTED)
	mast_row.add_child(_issue_edition_lbl)

	var mast_lbl: Label = Label.new()
	mast_lbl.text = "RALLY SPORTS DAILY"
	mast_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(mast_lbl, "title_pixel", 12)
	mast_lbl.add_theme_color_override("font_color", INK_DARK)
	mast_row.add_child(mast_lbl)

	_issue_meta_right_lbl.text = "S1·W1 · 정가 1,000원"
	_issue_meta_right_lbl.custom_minimum_size = Vector2(120.0, 0.0)
	_issue_meta_right_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ThemePreset.apply_font_token(_issue_meta_right_lbl, "stat", 7)
	_issue_meta_right_lbl.add_theme_color_override("font_color", INK_MUTED)
	mast_row.add_child(_issue_meta_right_lbl)

	sheet_v.add_child(_make_double_ink_rule())

	_headline_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_headline_lbl, "heading", 11)
	_headline_lbl.add_theme_color_override("font_color", INK_DARK)
	sheet_v.add_child(_headline_lbl)

	_issue_byline_lbl.text = "박지훈 배구전문기자 · 랠리 리그 현장취재"
	ThemePreset.apply_font_token(_issue_byline_lbl, "caption", 7)
	_issue_byline_lbl.add_theme_color_override("font_color", INK_MUTED)
	sheet_v.add_child(_issue_byline_lbl)

	_issue_quote_box.visible = false
	_issue_quote_box.add_theme_stylebox_override("panel", _make_newsprint_box(Color("#132038"), LockerHubFormatter.COL_GOLD, 1, 6, 3))
	sheet_v.add_child(_issue_quote_box)

	var iq_row: HBoxContainer = HBoxContainer.new()
	iq_row.add_theme_constant_override("separation", 5)
	_issue_quote_box.add_child(iq_row)

	ThemePreset.apply_font_token(_issue_quote_badge_lbl, "section", 7)
	_issue_quote_badge_lbl.add_theme_color_override("font_color", Color("#F9691A"))
	iq_row.add_child(_issue_quote_badge_lbl)

	_issue_quote_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_issue_quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_issue_quote_lbl, "body", 8)
	_issue_quote_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
	iq_row.add_child(_issue_quote_lbl)

	sheet_v.add_child(_make_ink_rule(1.0, INK_RULE_LIGHT))

	# 2단 신문 본문
	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 6)
	sheet_v.add_child(cols)

	var l_scroll: ScrollContainer = ScrollContainer.new()
	l_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_scroll.size_flags_stretch_ratio = 1.62
	l_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cols.add_child(l_scroll)

	var l_vbox: VBoxContainer = VBoxContainer.new()
	l_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_vbox.add_theme_constant_override("separation", 4)
	l_scroll.add_child(l_vbox)

	# 사진 + 리드 문단 (캡션은 사진+리드 아래 한 줄로)
	var lead_split: HBoxContainer = HBoxContainer.new()
	lead_split.add_theme_constant_override("separation", 8)
	l_vbox.add_child(lead_split)

	_issue_photo = _PressPhotoCanvas.new(88.0, 52.0)
	lead_split.add_child(_issue_photo)

	_lead_body_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lead_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_lead_body_lbl, "body", 8)
	_lead_body_lbl.add_theme_color_override("font_color", INK_DARK)
	lead_split.add_child(_lead_body_lbl)

	_issue_photo_cap_lbl.clip_text = true
	ThemePreset.apply_font_token(_issue_photo_cap_lbl, "caption", 7)
	_issue_photo_cap_lbl.add_theme_color_override("font_color", INK_MUTED)
	l_vbox.add_child(_issue_photo_cap_lbl)

	l_vbox.add_child(_make_ink_rule(1.0, INK_RULE_LIGHT))

	_articles_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_articles_vbox.add_theme_constant_override("separation", 4)
	l_vbox.add_child(_articles_vbox)

	var col_div: ColorRect = ColorRect.new()
	col_div.color = INK_RULE_LIGHT
	col_div.custom_minimum_size = Vector2(1.0, 0.0)
	col_div.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(col_div)

	var r_panel: PanelContainer = PanelContainer.new()
	r_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_panel.add_theme_stylebox_override("panel", _make_newsprint_box(PAPER_ALT_BG, LockerHubFormatter.COL_OUTLINE, 2, 6, 4))
	cols.add_child(r_panel)

	_right_col_vbox.add_theme_constant_override("separation", 3)
	r_panel.add_child(_right_col_vbox)

	# 게임 선택지 영역 (눈에 확 띄는 하단 기자회견 대응 도크)
	_issue_decision_dock.visible = false
	_issue_decision_dock.add_theme_stylebox_override("panel", _make_decision_dock_style(Color("#F59E0B"), Color("#1B2845")))
	_issue_wrap.add_child(_issue_decision_dock)

	var id_v: VBoxContainer = VBoxContainer.new()
	id_v.add_theme_constant_override("separation", 5)
	_issue_decision_dock.add_child(id_v)

	var id_hdr: HBoxContainer = HBoxContainer.new()
	id_hdr.add_theme_constant_override("separation", 6)
	id_v.add_child(id_hdr)

	_issue_decision_badge_box.add_theme_stylebox_override("panel", _make_newsprint_box(Color("#EA580C"), Color("#FDBA74"), 1, 6, 1))
	id_hdr.add_child(_issue_decision_badge_box)

	_issue_decision_badge.text = "● 기자회견 대응 필요"
	ThemePreset.apply_font_token(_issue_decision_badge, "section", 8)
	_issue_decision_badge.add_theme_color_override("font_color", Color("#FFFFFF"))
	_issue_decision_badge_box.add_child(_issue_decision_badge)

	_issue_decision_title.text = "감독 인터뷰 답변을 선택하세요"
	_issue_decision_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(_issue_decision_title, "heading", 9)
	_issue_decision_title.add_theme_color_override("font_color", Color("#FDE047"))
	id_hdr.add_child(_issue_decision_title)

	_issue_decision_box.add_theme_constant_override("separation", 8)
	id_v.add_child(_issue_decision_box)

	# 2-B. 애니메이션 기자회견 + 속보 지면 (장면 3)
	_breaking_wrap.visible = false
	_breaking_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_breaking_wrap.add_theme_constant_override("separation", 4)
	root_v.add_child(_breaking_wrap)

	_press_stage = _PressConferenceCanvas.new()
	_breaking_wrap.add_child(_press_stage)

	var brk_paper: PanelContainer = PanelContainer.new()
	brk_paper.add_theme_stylebox_override("panel", _make_newsprint_box(PAPER_BG, LockerHubFormatter.COL_OUTLINE, 2, 7, 5))
	_breaking_wrap.add_child(brk_paper)

	var brk_pv: VBoxContainer = VBoxContainer.new()
	brk_pv.add_theme_constant_override("separation", 2)
	brk_paper.add_child(brk_pv)

	var brk_hrow: HBoxContainer = HBoxContainer.new()
	brk_hrow.add_theme_constant_override("separation", 6)
	brk_pv.add_child(brk_hrow)

	var stamp: PanelContainer = PanelContainer.new()
	stamp.add_theme_stylebox_override("panel", _make_newsprint_box(Color("#DC2626"), Color("#991B1B"), 1, 5, 1))
	brk_hrow.add_child(stamp)

	var stamp_l: Label = Label.new()
	stamp_l.text = "속보"
	ThemePreset.apply_font_token(stamp_l, "section", 8)
	stamp_l.add_theme_color_override("font_color", Color("#FFFFFF"))
	stamp.add_child(stamp_l)

	_brk_head_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_brk_head_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_brk_head_lbl, "heading", 10)
	_brk_head_lbl.add_theme_color_override("font_color", INK_DARK)
	brk_hrow.add_child(_brk_head_lbl)

	_brk_byline_lbl.text = "김서윤 스포츠부 기자 · 구단 긴급 브리핑"
	ThemePreset.apply_font_token(_brk_byline_lbl, "caption", 7)
	_brk_byline_lbl.add_theme_color_override("font_color", INK_MUTED)
	brk_pv.add_child(_brk_byline_lbl)

	_brk_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_brk_body_lbl, "body", 8)
	_brk_body_lbl.add_theme_color_override("font_color", INK_MID)
	brk_pv.add_child(_brk_body_lbl)

	var brk_dock: PanelContainer = PanelContainer.new()
	brk_dock.size_flags_vertical = Control.SIZE_EXPAND_FILL
	brk_dock.add_theme_stylebox_override("panel", _make_decision_dock_style(Color("#F59E0B")))
	_breaking_wrap.add_child(brk_dock)

	var brk_dv: VBoxContainer = VBoxContainer.new()
	brk_dv.add_theme_constant_override("separation", 4)
	brk_dock.add_child(brk_dv)

	var brk_q: Label = Label.new()
	brk_q.text = "[기자회견장] 감독 공식 코멘트 선택"
	ThemePreset.apply_font_token(brk_q, "section", 8)
	brk_q.add_theme_color_override("font_color", Color("#FACC15"))
	brk_dv.add_child(brk_q)

	_brk_choices_vbox.add_theme_constant_override("separation", 4)
	brk_dv.add_child(_brk_choices_vbox)

	ThemePreset.apply_font_token(_brk_fb_lbl, "section", 9)
	_brk_fb_lbl.add_theme_color_override("font_color", Color("#4ADE80"))
	_brk_fb_lbl.visible = false
	brk_dv.add_child(_brk_fb_lbl)

	# 2-C. 지난 기사 아카이브 (좌측 과월호 목록 + 우측 신문 스크랩 뷰어)
	_archive_wrap.visible = false
	_archive_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_archive_wrap.add_theme_constant_override("separation", 6)
	root_v.add_child(_archive_wrap)

	var arch_rail: PanelContainer = PanelContainer.new()
	arch_rail.custom_minimum_size = Vector2(156.0, 0.0)
	arch_rail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arch_rail.add_theme_stylebox_override("panel", _make_newsprint_box(PAPER_RAIL_BG, LockerHubFormatter.COL_OUTLINE, 2, 4, 4))
	_archive_wrap.add_child(arch_rail)

	var arch_l_v: VBoxContainer = VBoxContainer.new()
	arch_l_v.add_theme_constant_override("separation", 3)
	arch_rail.add_child(arch_l_v)

	var rail_hdr: Label = Label.new()
	rail_hdr.text = "과월호 인덱스"
	ThemePreset.apply_font_token(rail_hdr, "section", 8)
	rail_hdr.add_theme_color_override("font_color", INK_DARK)
	arch_l_v.add_child(rail_hdr)
	arch_l_v.add_child(_make_ink_rule(1.0, INK_DARK))

	var rail_scroll: ScrollContainer = ScrollContainer.new()
	rail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	arch_l_v.add_child(rail_scroll)

	_archive_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_archive_list_vbox.add_theme_constant_override("separation", 3)
	rail_scroll.add_child(_archive_list_vbox)

	var arch_paper: PanelContainer = PanelContainer.new()
	arch_paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arch_paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arch_paper.add_theme_stylebox_override("panel", _make_newsprint_box(PAPER_BG, LockerHubFormatter.COL_OUTLINE, 2, 9, 7))
	_archive_wrap.add_child(arch_paper)

	var reader_scroll: ScrollContainer = ScrollContainer.new()
	reader_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	reader_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	arch_paper.add_child(reader_scroll)

	arch_paper.add_child(_PaperTextureOverlay.new())

	_archive_reader_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_archive_reader_vbox.add_theme_constant_override("separation", 4)
	reader_scroll.add_child(_archive_reader_vbox)


func close() -> void:
	visible = false
	closed.emit()


func _play_unfold_anim() -> void:
	if _unfold_tween != null and _unfold_tween.is_valid():
		_unfold_tween.kill()
	pivot_offset = Vector2(298.0, 167.0)
	scale = Vector2(0.18, 0.94)
	_unfold_tween = create_tween()
	_unfold_tween.tween_property(self, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var snd: Object = get_node_or_null("/root/SoundManager")
	if snd != null and snd.has_method("play_paper_unfold"):
		snd.call("play_paper_unfold")


func open_issue(issue: Dictionary, state: Dictionary) -> void:
	_issue_data = issue
	_state_ref = state
	_active_tab = "issue"
	_date_lbl.text = str(issue.get("date_tag", "SEASON 1 · WEEK 1"))
	var issue_no: int = int(issue.get("issue_no", int(issue.get("week", 1))))
	_issue_edition_lbl.text = "제%d호 · 스포츠 일간지" % issue_no
	_issue_meta_right_lbl.text = "S%d·W%d · 정가 1,000원" % [int(issue.get("season", 1)), int(issue.get("week", 1))]
	_headline_lbl.text = str(issue.get("headline", "주간 스포츠 헤드라인"))
	_issue_byline_lbl.text = "%s · 랠리 리그 현장취재" % str(issue.get("byline", "박지훈 배구전문기자"))
	var dq_front: String = str(issue.get("director_quote", "")).strip_edges()
	if dq_front != "":
		var dt_key: String = str(issue.get("director_tone", "calm"))
		var dt_meta: Dictionary = NewsService.get_press_tone_meta(dt_key)
		var dt_lbl: String = str(issue.get("director_tone_label", dt_meta.get("label", "공식")))
		var dt_col: Color = Color(str(dt_meta.get("color", "#F5B731")))
		var dq_cap: String = str(issue.get("director_quote_caption", "직전 경기 기자회견 발언"))
		_issue_quote_badge_lbl.text = "[%s]" % dt_lbl
		_issue_quote_badge_lbl.add_theme_color_override("font_color", dt_col)
		_issue_quote_lbl.text = "%s · \"%s\"" % [dq_cap, dq_front]
		_issue_quote_box.add_theme_stylebox_override("panel", _make_newsprint_box(Color("#132038"), dt_col, 1, 6, 3))
		_issue_quote_box.visible = true
	else:
		_issue_quote_box.visible = false
	_lead_body_lbl.text = str(issue.get("lead_body", ""))
	if _issue_photo != null:
		var pp: Dictionary = issue.get("photo_player", {}) as Dictionary
		_issue_photo.configure(pp, Color("#2563EB"), "idle")
	_issue_photo_cap_lbl.text = str(issue.get("photo_caption", "▲ 라운드 출격을 앞둔 선수단"))
	_tab_issue_btn.text = "오늘의 스포츠 신문"
	_tab_issue_btn.visible = true
	_render_articles_and_decision(issue)
	_render_right_col(issue)
	_switch_tab("issue")
	visible = true
	_play_unfold_anim()


func open_breaking(breaking: Dictionary, state: Dictionary) -> void:
	_issue_data = breaking
	_state_ref = state
	_active_tab = "breaking"
	_date_lbl.text = str(breaking.get("badge", "BREAKING NEWS"))
	var pd: Dictionary = breaking.get("player_data", {}) as Dictionary
	var club_n: String = str(breaking.get("club_name", (state.get("club_status", {}) as Dictionary).get("club_name", "RALLY MANAGER")))
	if _press_stage != null:
		_press_stage.configure(club_n, pd, Color("#2563EB"))
	_brk_head_lbl.text = str(breaking.get("headline", "이적 시장 긴급 속보"))
	_brk_byline_lbl.text = "%s · 구단 긴급 브리핑" % str(breaking.get("byline", "김서윤 스포츠부 기자"))
	_brk_body_lbl.text = str(breaking.get("lead_body", ""))
	_tab_issue_btn.text = "기자회견 속보"
	_tab_issue_btn.visible = true
	_render_breaking_choices(breaking)
	_switch_tab("breaking")
	visible = true


func open_archive(state: Dictionary) -> void:
	_state_ref = state
	_archive_selected_idx = 0
	_tab_issue_btn.visible = not _issue_data.is_empty()
	_switch_tab("archive")
	visible = true
	_play_unfold_anim()


func _switch_tab(tab_key: String) -> void:
	var resolved_key: String = tab_key
	if tab_key == "issue" and str(_issue_data.get("kind", "")) == "breaking":
		resolved_key = "breaking"
	_active_tab = resolved_key
	_issue_wrap.visible = (resolved_key == "issue")
	_breaking_wrap.visible = (resolved_key == "breaking")
	_archive_wrap.visible = (resolved_key == "archive")
	_tab_issue_btn.theme_type_variation = &"TabActive" if (resolved_key == "issue" or resolved_key == "breaking") else &"SubtleButton"
	_tab_arch_btn.theme_type_variation = &"TabActive" if resolved_key == "archive" else &"SubtleButton"
	if resolved_key == "archive":
		_render_archive()


func _render_articles_and_decision(issue: Dictionary) -> void:
	for c in _articles_vbox.get_children():
		c.queue_free()
	for c in _issue_decision_box.get_children():
		c.queue_free()

	var interview_container: Dictionary = {}
	var arts: Array = issue.get("articles", []) as Array
	for idx in range(arts.size()):
		var art: Dictionary = arts[idx] as Dictionary
		if idx > 0:
			_articles_vbox.add_child(_make_ink_rule(1.0, INK_RULE_LIGHT))
		var sec_box: VBoxContainer = VBoxContainer.new()
		sec_box.add_theme_constant_override("separation", 1)
		_articles_vbox.add_child(sec_box)

		var t_lbl: Label = Label.new()
		t_lbl.text = "■ [%s] %s" % [str(art.get("tag", "뉴스")), str(art.get("title", ""))]
		t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemePreset.apply_font_token(t_lbl, "section", 8)
		t_lbl.add_theme_color_override("font_color", LockerHubFormatter.COL_GOLD if art.has("interview") else LockerHubFormatter.COL_CYAN)
		sec_box.add_child(t_lbl)

		var b_lbl: Label = Label.new()
		b_lbl.text = str(art.get("body", ""))
		b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemePreset.apply_font_token(b_lbl, "body", 8)
		b_lbl.add_theme_color_override("font_color", INK_MID)
		sec_box.add_child(b_lbl)

		if art.has("interview") and interview_container.is_empty():
			interview_container = art.get("interview", {}) as Dictionary

	var is_weekly_editorial: bool = (str(issue.get("kind", "weekly")) == "weekly")
	if is_weekly_editorial or interview_container.is_empty():
		_issue_decision_dock.visible = false
	else:
		_issue_decision_dock.visible = true
		var p_name: String = str(interview_container.get("player_name", "선수"))
		_issue_decision_title.text = "%s 선수 인터뷰에 대한 감독 공식 답변 선택" % p_name
		_populate_issue_choice_buttons(_issue_decision_box, interview_container)


func _populate_issue_choice_buttons(box: HBoxContainer, container: Dictionary) -> void:
	for c in box.get_children():
		c.queue_free()
	if bool(container.get("answered", false)):
		_issue_decision_dock.add_theme_stylebox_override("panel", _make_decision_dock_style(Color("#22C55E"), Color("#132620")))
		_issue_decision_badge_box.add_theme_stylebox_override("panel", _make_newsprint_box(Color("#16A34A"), Color("#86EFAC"), 1, 6, 1))
		_issue_decision_badge.text = "✓ 기자회견 완료"
		_issue_decision_title.add_theme_color_override("font_color", Color("#86EFAC"))
		var fb: Label = Label.new()
		fb.text = "✓ %s" % str(container.get("answer_feedback", "반영 완료"))
		ThemePreset.apply_font_token(fb, "section", 9)
		fb.add_theme_color_override("font_color", Color("#4ADE80"))
		box.add_child(fb)
		return
	_issue_decision_dock.add_theme_stylebox_override("panel", _make_decision_dock_style(Color("#F59E0B"), Color("#1B2845")))
	_issue_decision_badge_box.add_theme_stylebox_override("panel", _make_newsprint_box(Color("#EA580C"), Color("#FDBA74"), 1, 6, 1))
	_issue_decision_badge.text = "● 기자회견 대응 필요"
	_issue_decision_title.add_theme_color_override("font_color", Color("#FDE047"))
	var choices: Array = container.get("choices", []) as Array
	for idx in range(choices.size()):
		var ch: Dictionary = choices[idx] as Dictionary
		var btn: Button = Button.new()
		btn.text = "▶ " + str(ch.get("label", "선택"))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		InputHandler.ensure_touch_target(btn, 224.0, 26.0)
		btn.add_theme_font_size_override("font_size", 8)
		btn.theme_type_variation = &"ConfirmButton" if idx == 0 else &"Button"
		var c_idx: int = idx
		btn.pressed.connect(func() -> void:
			var msg: String = NewsService.apply_news_choice(_state_ref, container, c_idx)
			var gs: Object = get_node_or_null("/root/GameState")
			if gs != null:
				gs.call("save_current")
			choice_applied.emit(msg)
			_populate_issue_choice_buttons(box, container)
		)
		box.add_child(btn)


func _render_breaking_choices(breaking: Dictionary) -> void:
	for c in _brk_choices_vbox.get_children():
		c.queue_free()
	_brk_fb_lbl.visible = bool(breaking.get("answered", false))
	_brk_fb_lbl.text = "✓ %s" % str(breaking.get("answer_feedback", ""))
	if _brk_fb_lbl.visible:
		return
	var choices: Array = breaking.get("choices", []) as Array
	for idx in range(choices.size()):
		var ch: Dictionary = choices[idx] as Dictionary
		var btn: Button = Button.new()
		btn.text = str(ch.get("label", "선택"))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		InputHandler.ensure_touch_target(btn, 360.0, 23.0)
		btn.add_theme_font_size_override("font_size", 8)
		btn.theme_type_variation = &"ConfirmButton" if idx == 0 else &"Button"
		var c_idx: int = idx
		btn.pressed.connect(func() -> void:
			var msg: String = NewsService.apply_news_choice(_state_ref, breaking, c_idx)
			var gs: Object = get_node_or_null("/root/GameState")
			if gs != null:
				gs.call("save_current")
			choice_applied.emit(msg)
			_render_breaking_choices(breaking)
		)
		_brk_choices_vbox.add_child(btn)


func _render_right_col(issue: Dictionary) -> void:
	for c in _right_col_vbox.get_children():
		c.queue_free()
	var st_title: Label = Label.new()
	st_title.text = "■ 주간 순위표"
	ThemePreset.apply_font_token(st_title, "section", 9)
	st_title.add_theme_color_override("font_color", INK_DARK)
	_right_col_vbox.add_child(st_title)
	_right_col_vbox.add_child(_make_ink_rule(1.0, INK_DARK))

	for sr_var in (issue.get("mini_standings", []) as Array):
		var sr: Dictionary = sr_var as Dictionary
		var is_h: bool = bool(sr.get("is_home", false))
		var row_l: Label = Label.new()
		row_l.text = "%d위 %-8s %d-%d (%d점)" % [
			int(sr.get("rank", 1)), str(sr.get("name", "")),
			int(sr.get("wins", 0)), int(sr.get("losses", 0)), int(sr.get("points", 0))
		]
		row_l.add_theme_font_override("font", ThemePreset.create_stat_font(is_h))
		row_l.add_theme_font_size_override("font_size", 8)
		row_l.add_theme_color_override("font_color", LockerHubFormatter.COL_GOLD if is_h else INK_DARK)
		_right_col_vbox.add_child(row_l)

	_right_col_vbox.add_child(_make_ink_rule(1.0, INK_RULE_LIGHT))

	var pv_title: Label = Label.new()
	pv_title.text = "■ 다음 라운드 예고"
	ThemePreset.apply_font_token(pv_title, "section", 9)
	pv_title.add_theme_color_override("font_color", LockerHubFormatter.COL_CYAN)
	_right_col_vbox.add_child(pv_title)

	var pv_lbl: Label = Label.new()
	pv_lbl.text = str(issue.get("next_match_preview", ""))
	pv_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(pv_lbl, "body", 8)
	pv_lbl.add_theme_color_override("font_color", INK_MID)
	_right_col_vbox.add_child(pv_lbl)


func _render_archive() -> void:
	for c in _archive_list_vbox.get_children():
		c.queue_free()
	for c in _archive_reader_vbox.get_children():
		c.queue_free()

	var entries: Array[Dictionary] = NewsService.get_archive(_state_ref)
	if entries.is_empty():
		var empty_l: Label = Label.new()
		empty_l.text = "아직 보관된 스포츠 신문 기사가 없습니다."
		ThemePreset.apply_font_token(empty_l, "body", 8)
		empty_l.add_theme_color_override("font_color", INK_MUTED)
		_archive_reader_vbox.add_child(empty_l)
		return

	_archive_selected_idx = clampi(_archive_selected_idx, 0, entries.size() - 1)
	for idx in range(entries.size()):
		var e: Dictionary = entries[idx]
		var is_sel: bool = (idx == _archive_selected_idx)
		var btn: Button = Button.new()
		var hl_short: String = str(e.get("headline", ""))
		if hl_short.length() > 18:
			hl_short = hl_short.left(18) + "…"
		btn.text = "[%s]\n%s" % [str(e.get("badge", "기사")), hl_short]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		InputHandler.ensure_touch_target(btn, 138.0, 28.0)
		btn.add_theme_font_override("font", ThemePreset.create_korean_font(is_sel))
		btn.add_theme_font_size_override("font_size", 7)
		var st_n: StyleBoxFlat = _make_newsprint_box(
			Color("#163954") if is_sel else PAPER_ALT_BG,
			LockerHubFormatter.COL_CYAN if is_sel else LockerHubFormatter.COL_OUTLINE,
			2 if is_sel else 1, 5, 3
		)
		var st_h: StyleBoxFlat = _make_newsprint_box(
			Color("#1F4B6E") if is_sel else Color("#24344D"),
			LockerHubFormatter.COL_CYAN,
			1, 5, 3
		)
		btn.add_theme_stylebox_override("normal", st_n)
		btn.add_theme_stylebox_override("hover", st_h)
		btn.add_theme_stylebox_override("pressed", st_h)
		var tc: Color = Color("#FFFFFF") if is_sel else INK_DARK
		btn.add_theme_color_override("font_color", tc)
		btn.add_theme_color_override("font_hover_color", tc)
		btn.add_theme_color_override("font_pressed_color", tc)
		var pick_i: int = idx
		btn.pressed.connect(func() -> void:
			_archive_selected_idx = pick_i
			_render_archive()
		)
		_archive_list_vbox.add_child(btn)

	_render_archive_broadsheet(entries[_archive_selected_idx])


func _render_archive_broadsheet(entry: Dictionary) -> void:
	# 미니 신문 마스트헤드
	var mast_row: HBoxContainer = HBoxContainer.new()
	mast_row.add_theme_constant_override("separation", 6)
	_archive_reader_vbox.add_child(mast_row)

	var m_l: Label = Label.new()
	m_l.text = "RALLY SPORTS DAILY // ARCHIVE"
	m_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(m_l, "title_pixel", 9)
	m_l.add_theme_color_override("font_color", INK_DARK)
	mast_row.add_child(m_l)

	var badge_l: Label = Label.new()
	var i_no: int = int(entry.get("issue_no", int(entry.get("week", 1))))
	badge_l.text = "제%d호 · %s" % [i_no, str(entry.get("badge", "보도"))]
	ThemePreset.apply_font_token(badge_l, "stat", 7)
	badge_l.add_theme_color_override("font_color", INK_MUTED)
	mast_row.add_child(badge_l)

	_archive_reader_vbox.add_child(_make_double_ink_rule())

	var hl_l: Label = Label.new()
	hl_l.text = str(entry.get("headline", ""))
	hl_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(hl_l, "heading", 10)
	hl_l.add_theme_color_override("font_color", INK_DARK)
	_archive_reader_vbox.add_child(hl_l)

	var by_l: Label = Label.new()
	by_l.text = "%s · 시즌 %d %d주차 지면" % [
		str(entry.get("byline", "박지훈 배구전문기자")),
		int(entry.get("season", 1)),
		int(entry.get("week", 1))
	]
	ThemePreset.apply_font_token(by_l, "caption", 7)
	by_l.add_theme_color_override("font_color", INK_MUTED)
	_archive_reader_vbox.add_child(by_l)

	_archive_reader_vbox.add_child(_make_ink_rule(1.0, INK_RULE_LIGHT))

	# 사진 + 본문
	var pp: Dictionary = entry.get("photo_player", {}) as Dictionary
	if pp.is_empty():
		pp = entry.get("player_data", {}) as Dictionary
	if pp.is_empty() and entry.has("mvp_player"):
		pp = (entry.get("mvp_player", {}) as Dictionary).get("player_data", {}) as Dictionary

	var body_row: HBoxContainer = HBoxContainer.new()
	body_row.add_theme_constant_override("separation", 6)
	_archive_reader_vbox.add_child(body_row)

	if not pp.is_empty() or str(entry.get("kind", "")) == "special":
		var pc: _PressPhotoCanvas = _PressPhotoCanvas.new(82.0, 50.0)
		pc.configure(pp, Color("#2563EB"), "idle")
		body_row.add_child(pc)

	var lead_l: Label = Label.new()
	lead_l.text = str(entry.get("lead_body", ""))
	lead_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lead_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(lead_l, "body", 8)
	lead_l.add_theme_color_override("font_color", INK_DARK)
	body_row.add_child(lead_l)

	var cap_s: String = str(entry.get("photo_caption", ""))
	if cap_s != "" and (not pp.is_empty() or str(entry.get("kind", "")) == "special"):
		var cap_l: Label = Label.new()
		cap_l.text = cap_s
		cap_l.clip_text = true
		ThemePreset.apply_font_token(cap_l, "caption", 7)
		cap_l.add_theme_color_override("font_color", INK_MUTED)
		_archive_reader_vbox.add_child(cap_l)

	# 주간 신문 하위 기사 섹션
	var sub_arts: Array = entry.get("articles", []) as Array
	if not sub_arts.is_empty():
		_archive_reader_vbox.add_child(_make_ink_rule(1.0, INK_RULE_LIGHT))
		for a_var in sub_arts:
			var a: Dictionary = a_var as Dictionary
			var al: Label = Label.new()
			al.text = "■ [%s] %s — %s" % [str(a.get("tag", "뉴스")), str(a.get("title", "")), str(a.get("body", ""))]
			al.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ThemePreset.apply_font_token(al, "body", 8)
			al.add_theme_color_override("font_color", INK_MID)
			_archive_reader_vbox.add_child(al)

	var dq: String = str(entry.get("director_quote", ""))
	if dq != "":
		var dt_k_a: String = str(entry.get("director_tone", "calm"))
		var dt_m_a: Dictionary = NewsService.get_press_tone_meta(dt_k_a)
		var dt_l_a: String = str(entry.get("director_tone_label", dt_m_a.get("label", "")))
		var dt_c_a: Color = Color(str(dt_m_a.get("color", "#F5B731")))
		var q_box: PanelContainer = PanelContainer.new()
		q_box.add_theme_stylebox_override("panel", _make_newsprint_box(Color("#132038"), dt_c_a, 1, 6, 3))
		_archive_reader_vbox.add_child(q_box)
		var q_l: Label = Label.new()
		var q_prefix: String = ("■ 감독 [%s] 기자회견 발언: " % dt_l_a) if dt_l_a != "" else "■ 감독 기자회견 발언: "
		q_l.text = "%s\"%s\"" % [q_prefix, dq]
		q_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemePreset.apply_font_token(q_l, "body", 8)
		q_l.add_theme_color_override("font_color", Color("#FDE68A"))
		q_box.add_child(q_l)

	if bool(entry.get("answered", false)):
		var fb_box: PanelContainer = PanelContainer.new()
		fb_box.add_theme_stylebox_override("panel", _make_newsprint_box(PAPER_ALT_BG, INK_RULE_LIGHT, 1, 5, 3))
		_archive_reader_vbox.add_child(fb_box)
		var fb_l: Label = Label.new()
		fb_l.text = "감독 기자회견 기록 · %s" % str(entry.get("answer_feedback", ""))
		ThemePreset.apply_font_token(fb_l, "caption", 7)
		fb_l.add_theme_color_override("font_color", Color("#166534"))
		fb_box.add_child(fb_l)
