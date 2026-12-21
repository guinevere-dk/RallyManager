class_name MatchIntroOverlay
extends Control

## [2-B] 경기 인트로 개편: 16-bit 터널 입장 줌인(2.5s, 1.0 → 1.08) + TV 배구 중계 오버레이
## - 좌우 홈 vs 원정 구단 컬러 배너·엠블럼·굵은 VS 도트 타이포 슬라이드 충돌
## - 하단 양 팀 에이스 1명씩 실제 인게임 SD 스프라이트 + 포지션·이름·OVR 매치업
## - 와이프 전환 후 코트 진입, 화면 어디든 터치 시 즉시 스킵

const TUNNEL_BG_PATH: String = "res://assets/ui/match_intro_tunnel_bg.png"
const TOTAL_DURATION: float = 2.5

var home_name: String = "와일드카드 VC"
var away_name: String = "상대 구단"
var home_prim: Color = Color("#2563EB")
var home_sec: Color = Color("#38BDF8")
var home_letter: String = "W"
var away_prim: Color = Color("#E11D48")
var away_sec: Color = Color("#FDA4AF")
var away_letter: String = "A"
var home_ace: Dictionary = {}
var away_ace: Dictionary = {}
var sfx_callback: Callable = Callable()

var _t: float = 0.0
var _cheer_played: bool = false
var _whistle_played: bool = false
var _font_b: Font = ThemePreset.create_korean_font(true)
var _font_px: Font = ThemePreset.create_pixel_font(true)
var _font_bc: Font = ThemePreset.create_broadcast_font()

var _bg_rect: TextureRect = TextureRect.new()
var _fx_canvas: _IntroOverlayFx = null


func _init() -> void:
	size = Vector2(640.0, 360.0)
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true

	_bg_rect.position = Vector2.ZERO
	_bg_rect.size = Vector2(640.0, 360.0)
	_bg_rect.pivot_offset = Vector2(320.0, 180.0)
	_bg_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(TUNNEL_BG_PATH):
		_bg_rect.texture = load(TUNNEL_BG_PATH) as Texture2D
	add_child(_bg_rect)

	_fx_canvas = _IntroOverlayFx.new(self)
	_fx_canvas.position = Vector2.ZERO
	_fx_canvas.size = Vector2(640.0, 360.0)
	_fx_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx_canvas)


func configure_matchup(
	h_name: String, a_name: String,
	hp: Color, hs: Color, hl: String,
	ap: Color, a_sec: Color, al: String,
	h_list: Array[Dictionary], a_list: Array[Dictionary]
) -> void:
	home_name = h_name
	away_name = a_name
	home_prim = hp
	home_sec = hs
	home_letter = hl
	away_prim = ap
	away_sec = a_sec
	away_letter = al
	home_ace = _pick_ace(h_list)
	away_ace = _pick_ace(a_list)
	_t = 0.0
	_cheer_played = false
	_whistle_played = false
	_bg_rect.pivot_offset = Vector2(320.0, 180.0)
	_bg_rect.scale = Vector2.ONE
	if _fx_canvas != null:
		_fx_canvas.queue_redraw()


func _pick_ace(roster: Array[Dictionary]) -> Dictionary:
	if roster.is_empty():
		return {"name": "에이스", "pos": "OP", "ovr": 78, "vis": {}}
	var best: Dictionary = roster[0]
	var best_ovr: int = int(best.get("ovr", 0))
	for item in roster:
		var o: int = int(item.get("ovr", 0))
		if o > best_ovr:
			best_ovr = o
			best = item
	return best


func step_time(dt: float) -> void:
	_t = clampf(_t + dt, 0.0, TOTAL_DURATION)
	var zoom_u: float = clampf(_t / TOTAL_DURATION, 0.0, 1.0)
	var s_val: float = lerpf(1.0, 1.08, zoom_u)
	_bg_rect.pivot_offset = Vector2(320.0, 180.0)
	_bg_rect.scale = Vector2(s_val, s_val)

	if not _cheer_played and _t >= 0.25:
		_cheer_played = true
		if sfx_callback.is_valid():
			sfx_callback.call("cheer")
	if not _whistle_played and _t >= 2.05:
		_whistle_played = true
		if sfx_callback.is_valid():
			sfx_callback.call("whistle")
	if _fx_canvas != null:
		_fx_canvas.queue_redraw()


func set_preview_time(t_sec: float) -> void:
	_t = clampf(t_sec, 0.0, TOTAL_DURATION)
	var zoom_u: float = clampf(_t / TOTAL_DURATION, 0.0, 1.0)
	var s_val: float = lerpf(1.0, 1.08, zoom_u)
	_bg_rect.pivot_offset = Vector2(320.0, 180.0)
	_bg_rect.scale = Vector2(s_val, s_val)
	if _fx_canvas != null:
		_fx_canvas.queue_redraw()


class _IntroOverlayFx extends Control:
	var _owner: MatchIntroOverlay = null

	func _init(owner_ref: MatchIntroOverlay) -> void:
		_owner = owner_ref
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _ease_out_cubic(x: float) -> float:
		var c: float = clampf(x, 0.0, 1.0)
		return 1.0 - pow(1.0 - c, 3.0)

	func _ease_in_cubic(x: float) -> float:
		var c: float = clampf(x, 0.0, 1.0)
		return c * c * c

	func _draw() -> void:
		if _owner == null:
			return
		var t: float = _owner._t
		var font_b: Font = _owner._font_b
		var font_px: Font = _owner._font_px
		var font_bc: Font = _owner._font_bc

		# 1. 터널 분위기 다크 비네트 & 충돌 순간 미세 흔들림
		draw_rect(Rect2(0.0, 0.0, 640.0, 360.0), Color(0.04, 0.07, 0.14, 0.24))
		draw_rect(Rect2(0.0, 0.0, 640.0, 56.0), Color(0.04, 0.07, 0.14, 0.52))
		draw_rect(Rect2(0.0, 224.0, 640.0, 136.0), Color(0.04, 0.07, 0.14, 0.58))

		var shake: Vector2 = Vector2.ZERO
		if t >= 0.36 and t <= 0.56:
			var sh_p: float = 1.0 - (t - 0.36) / 0.20
			shake = Vector2(sin(t * 95.0) * 3.0 * sh_p, cos(t * 80.0) * 2.0 * sh_p)

		# 2. 상단 방송 리그 태그
		var tag_a: float = _ease_out_cubic(t / 0.30)
		var tag_txt: String = "RALLY LEAGUE  ·  MATCH DAY BROADCAST"
		draw_rect(Rect2(170.0, 8.0, 300.0, 16.0), Color(0.06, 0.09, 0.16, 0.86 * tag_a))
		draw_rect(Rect2(170.0, 23.0, 300.0, 1.5), Color(0.13, 0.72, 0.81, tag_a))
		draw_string(font_px, Vector2(170.0, 19.0), tag_txt, HORIZONTAL_ALIGNMENT_CENTER, 300.0, 7, Color(0.95, 0.96, 0.98, tag_a))

		# 3. 좌우 구단 컬러 배너 + 엠블럼 슬라이드 충돌
		var slide_u: float = _ease_out_cubic(t / 0.40)
		var banner_y: float = 64.0 + shake.y
		var banner_h: float = 54.0
		var home_x: float = lerpf(-296.0, 0.0, slide_u) + shake.x
		var away_x: float = lerpf(640.0, 344.0, slide_u) + shake.x

		# 홈 배너 (좌측 -> 중앙 사선)
		var h_poly: PackedVector2Array = PackedVector2Array([
			Vector2(home_x, banner_y),
			Vector2(home_x + 306.0, banner_y),
			Vector2(home_x + 286.0, banner_y + banner_h),
			Vector2(home_x, banner_y + banner_h)
		])
		draw_colored_polygon(h_poly, Color(_owner.home_prim.r, _owner.home_prim.g, _owner.home_prim.b, 0.94))
		draw_colored_polygon(PackedVector2Array([
			Vector2(home_x, banner_y),
			Vector2(home_x + 306.0, banner_y),
			Vector2(home_x + 304.0, banner_y + 4.0),
			Vector2(home_x, banner_y + 4.0)
		]), _owner.home_sec)
		draw_polyline(PackedVector2Array([
			Vector2(home_x + 306.0, banner_y),
			Vector2(home_x + 286.0, banner_y + banner_h),
			Vector2(home_x, banner_y + banner_h)
		]), Color("#1E1624"), 2.0)

		ThemePreset.draw_club_emblem(self, Vector2(home_x + 38.0, banner_y + 27.0), 17.0, _owner.home_prim, _owner.home_sec, _owner.home_letter, font_px)
		draw_string(font_px, Vector2(home_x + 62.0, banner_y + 20.0), "HOME", HORIZONTAL_ALIGNMENT_LEFT, 120.0, 7, Color("#FDE68A"))
		draw_string(font_b, Vector2(home_x + 62.0, banner_y + 40.0), _owner.home_name, HORIZONTAL_ALIGNMENT_LEFT, 212.0, 14, Color("#FFFFFF"))

		# 원정 배너 (우측 -> 중앙 사선)
		var a_poly: PackedVector2Array = PackedVector2Array([
			Vector2(away_x + 10.0, banner_y),
			Vector2(away_x + 296.0, banner_y),
			Vector2(away_x + 296.0, banner_y + banner_h),
			Vector2(away_x - 10.0, banner_y + banner_h)
		])
		draw_colored_polygon(a_poly, Color(_owner.away_prim.r, _owner.away_prim.g, _owner.away_prim.b, 0.94))
		draw_colored_polygon(PackedVector2Array([
			Vector2(away_x + 10.0, banner_y),
			Vector2(away_x + 296.0, banner_y),
			Vector2(away_x + 296.0, banner_y + 4.0),
			Vector2(away_x + 8.0, banner_y + 4.0)
		]), _owner.away_sec)
		draw_polyline(PackedVector2Array([
			Vector2(away_x + 10.0, banner_y),
			Vector2(away_x - 10.0, banner_y + banner_h),
			Vector2(away_x + 296.0, banner_y + banner_h)
		]), Color("#1E1624"), 2.0)

		ThemePreset.draw_club_emblem(self, Vector2(away_x + 258.0, banner_y + 27.0), 17.0, _owner.away_prim, _owner.away_sec, _owner.away_letter, font_px)
		draw_string(font_px, Vector2(away_x + 114.0, banner_y + 20.0), "AWAY", HORIZONTAL_ALIGNMENT_RIGHT, 120.0, 7, Color("#FDE68A"))
		draw_string(font_b, Vector2(away_x + 22.0, banner_y + 40.0), _owner.away_name, HORIZONTAL_ALIGNMENT_RIGHT, 212.0, 14, Color("#FFFFFF"))

		# 4. 중앙 굵은 VS 도트 타이포 (충돌 시 스케일 바운스 + 외곽선)
		if t >= 0.28:
			var vs_u: float = _ease_out_cubic((t - 0.28) / 0.16)
			var vs_sz: int = int(lerpf(38.0, 24.0, vs_u))
			var vs_cx: float = 320.0 + shake.x
			var vs_cy: float = banner_y + 27.0
			draw_rect(Rect2(vs_cx - 28.0, vs_cy - 22.0, 56.0, 44.0), Color("#101827"))
			draw_rect(Rect2(vs_cx - 28.0, vs_cy - 22.0, 56.0, 44.0), Color("#F5B731"), false, 2.0)
			draw_rect(Rect2(vs_cx - 30.0, vs_cy - 24.0, 60.0, 48.0), Color("#1E1624"), false, 1.5)
			draw_string(font_bc, Vector2(vs_cx - 28.0, vs_cy + 9.0), "VS", HORIZONTAL_ALIGNMENT_CENTER, 56.0, vs_sz, Color("#F5B731"))

		# 5. 하단 양 팀 에이스 1명씩 실제 인게임 SD 스프라이트 + 포지션·이름·OVR 매치업
		var ace_u: float = _ease_out_cubic((t - 0.35) / 0.35)
		var ace_y: float = lerpf(120.0, 0.0, ace_u)
		_draw_ace_card(true, _owner.home_ace, Vector2(18.0, 224.0 + ace_y), _owner.home_prim, _owner.home_sec, font_b, font_px, font_bc)
		_draw_ace_card(false, _owner.away_ace, Vector2(396.0, 224.0 + ace_y), _owner.away_prim, _owner.away_sec, font_b, font_px, font_bc)

		# 중앙 ACE MATCHUP 배지
		if ace_u > 0.45:
			var mid_a: float = clampf((ace_u - 0.45) / 0.55, 0.0, 1.0)
			draw_rect(Rect2(276.0, 268.0 + ace_y, 88.0, 32.0), Color(0.06, 0.09, 0.16, 0.92 * mid_a))
			draw_rect(Rect2(276.0, 268.0 + ace_y, 88.0, 32.0), Color(0.13, 0.72, 0.81, mid_a), false, 1.5)
			draw_string(font_px, Vector2(276.0, 281.0 + ace_y), "ACE DUEL", HORIZONTAL_ALIGNMENT_CENTER, 88.0, 7, Color(0.96, 0.72, 0.19, mid_a))
			draw_string(font_b, Vector2(276.0, 294.0 + ace_y), "SET 1", HORIZONTAL_ALIGNMENT_CENTER, 88.0, 8, Color(0.95, 0.96, 0.98, mid_a))

		# 6. 하단 진행 바 + 터치 스킵 안내
		var prog: float = clampf(t / TOTAL_DURATION, 0.0, 1.0)
		draw_rect(Rect2(0.0, 318.0, 640.0, 42.0), Color("#0A1220E6"))
		draw_rect(Rect2(0.0, 318.0, 640.0 * prog, 3.0), Color("#22B8CF"))
		draw_string(font_b, Vector2(184.0, 342.0), "화면 어디든 터치 시 즉시 경기 시작", HORIZONTAL_ALIGNMENT_CENTER, 272.0, 8, Color("#CBD5E1"))

		# 7. 배너 충돌 순간 화이트 플래시
		if t >= 0.36 and t <= 0.58:
			var fp: float = 1.0 - (t - 0.36) / 0.22
			draw_rect(Rect2(0.0, 0.0, 640.0, 360.0), Color(1.0, 1.0, 1.0, 0.32 * fp))

		# 8. 와이프 전환 (2.05 ~ 2.50s) — 코트 진입 시네마틱 컷
		if t >= 2.05:
			var wu: float = clampf((t - 2.05) / 0.45, 0.0, 1.0)
			var wu_e: float = 1.0 - pow(1.0 - wu, 2.0)
			var lead_x: float = lerpf(0.0, 790.0, wu_e)
			draw_colored_polygon(PackedVector2Array([
				Vector2(0.0, 0.0),
				Vector2(lead_x, 0.0),
				Vector2(lead_x - 84.0, 360.0),
				Vector2(0.0, 360.0)
			]), Color("#101827"))
			draw_colored_polygon(PackedVector2Array([
				Vector2(lead_x - 16.0, 0.0),
				Vector2(lead_x, 0.0),
				Vector2(lead_x - 84.0, 360.0),
				Vector2(lead_x - 100.0, 360.0)
			]), Color("#22B8CF"))
			draw_colored_polygon(PackedVector2Array([
				Vector2(lead_x - 28.0, 0.0),
				Vector2(lead_x - 16.0, 0.0),
				Vector2(lead_x - 100.0, 360.0),
				Vector2(lead_x - 112.0, 360.0)
			]), Color("#F9691A"))

	func _draw_ace_card(
		is_home: bool,
		ace: Dictionary,
		origin: Vector2,
		prim: Color,
		sec: Color,
		font_b: Font,
		font_px: Font,
		font_bc: Font
	) -> void:
		var cw: float = 226.0
		var ch: float = 84.0
		var r: Rect2 = Rect2(origin.x, origin.y, cw, ch)
		draw_rect(r, Color("#101827EC"))
		draw_rect(r, Color("#1E1624"), false, 2.0)
		draw_rect(Rect2(origin.x, origin.y, cw, 3.0), sec)
		draw_rect(Rect2(origin.x if is_home else origin.x + cw - 4.0, origin.y, 4.0, ch), prim)

		var vis: Dictionary = ace.get("vis", {}) as Dictionary
		var skin_c: Color = vis.get("skin_col", Color("#F6C9A5")) as Color
		var hair_c: Color = vis.get("hair_col", Color("#1E2430")) as Color
		var hair_s: int = int(vis.get("hair_style", 0))
		var acc_s: int = int(vis.get("accessory", 0))
		var p_pos: String = str(ace.get("pos", "OP"))
		var p_name: String = str(ace.get("name", "에이스"))
		var p_ovr: int = int(ace.get("ovr", 80))
		var pos_col: Color = LockerHubFormatter.get_position_color(p_pos)

		# 실제 인게임 SD 스프라이트 (서로 마주 보는 방향)
		var foot: Vector2 = Vector2(origin.x + 44.0, origin.y + 74.0) if is_home else Vector2(origin.x + cw - 44.0, origin.y + 74.0)
		var j_col: Color = Color("#F59E0B") if p_pos == "L" else prim
		CourtRenderer.draw_sd_character_sprite(
			self, foot,
			j_col, j_col.darkened(0.28), sec, Color("#1E1624"),
			skin_c, hair_c, (1.0 if is_home else -1.0), "idle",
			2.10, hair_s, acc_s, _owner._t * 0.9, true, -1, 1.0, vis
		)

		var tx: float = (origin.x + 84.0) if is_home else (origin.x + 12.0)
		var tw: float = cw - 96.0
		var align_h: int = HORIZONTAL_ALIGNMENT_LEFT if is_home else HORIZONTAL_ALIGNMENT_RIGHT

		# 포지션 칩
		var chip_x: float = tx if is_home else (tx + tw - 28.0)
		draw_rect(Rect2(chip_x, origin.y + 14.0, 28.0, 14.0), pos_col)
		draw_rect(Rect2(chip_x, origin.y + 14.0, 28.0, 14.0), Color("#1E1624"), false, 1.0)
		draw_string(font_px, Vector2(chip_x, origin.y + 24.0), p_pos, HORIZONTAL_ALIGNMENT_CENTER, 28.0, 8, Color("#FFFFFF"))

		# 이름
		draw_string(font_b, Vector2(tx, origin.y + 46.0), p_name, align_h as HorizontalAlignment, tw, 12, Color("#F1F5F9"))

		# OVR
		var ovr_lbl: String = "OVR %d" % p_ovr
		draw_string(font_bc, Vector2(tx, origin.y + 68.0), ovr_lbl, align_h as HorizontalAlignment, tw, 14, Color("#F5B731"))
