extends Control

## 타이틀 배경: 나이트 아레나 실내 연습장 (로딩 스파이크 씬 #132038 테마와 완벽 직결)
## 중앙(x=196..444)에 제목·로그인·메뉴 버튼을 깔끔하게 집중 배치하고,
## 좌우 양측(x=0..196, x=444..640)에 실제 경기 스케일(1.15~1.25x) 선수들의 4가지 연습 드릴을 배치한다.

const CourtRendererScript: GDScript = preload("res://ui/CourtRenderer.gd")

var mode: String = "title"
var sfx_callback: Callable = Callable()

# 로딩 화면(main.gd)과 동일한 마스터 팔레트
const ARENA_BG: Color = Color("#132038")
const ARENA_DEEP: Color = Color("#091122")
const ARENA_SLATE: Color = Color("#1B2D4B")
const APRON_BLUE: Color = Color("#1E4B78")
const WOOD_LIGHT: Color = Color("#E2A45E")
const WOOD_MID: Color = Color("#D28E47")
const WOOD_DARK: Color = Color("#B87435")
const CYAN: Color = Color("#38BDF8")
const CORAL: Color = Color("#F97316")
const GOLD: Color = Color("#FACC15")
const NAVY_OUTLINE: Color = Color("#1E1624")

const TEAM_PALETTES: Array = [
	[Color("#2563EB"), Color("#1E3A8A"), Color("#FFFFFF")], # Home Royal Blue
	[Color("#E11D48"), Color("#9F1239"), Color("#FDE047")], # Away Rose
	[Color("#10B981"), Color("#047857"), Color("#FFFFFF")], # Libero Emerald
	[Color("#F59E0B"), Color("#B45309"), Color("#0F172A")], # Libero Amber
]

var _t: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _drills: Array = []
var _crowd_dots: Array = []
var _font: Font = null


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	_build_crowd()
	_build_drills()


func begin_title(_from_mode: String, _from_time: float) -> void:
	mode = "title"
	queue_redraw()


func step_time(dt: float) -> void:
	_advance(dt)


func _process(delta: float) -> void:
	_advance(minf(delta, 0.05))


func _advance(dt: float) -> void:
	_t += dt
	queue_redraw()


func _build_crowd() -> void:
	_crowd_dots.clear()
	var cols: Array[Color] = [
		Color("#38BDF8"), Color("#F8FAFC"), Color("#FACC15"), Color("#FB7185"), Color("#64748B")
	]
	for i in range(64):
		var side_l: bool = (i % 2 == 0)
		var cx: float = _rng.randf_range(8.0, 186.0) if side_l else _rng.randf_range(454.0, 632.0)
		var cy: float = _rng.randf_range(34.0, 66.0)
		var col: Color = cols[i % cols.size()]
		col.a = _rng.randf_range(0.22, 0.50)
		_crowd_dots.append({"p": Vector2(cx, cy), "c": col, "ph": _rng.randf() * TAU})


func _make_player(id_tag: String, role: String, num: int, pos: Vector2, dir_x: float, pal_idx: int, scale_f: float) -> Dictionary:
	var fake: Dictionary = {
		"name": id_tag,
		"id": id_tag,
		"pos": role,
		"division": "women" if (_rng.randf() < 0.5) else "men",
		"num": num,
	}
	var vis: Dictionary = CourtRendererScript.resolve_player_visual(fake)
	var pal: Array = TEAM_PALETTES[pal_idx % TEAM_PALETTES.size()]
	var frame: int = 3 if role == "L" else (2 if role == "MB" else (1 if role == "OP" else 0))
	return {
		"pos": pos,
		"dir": dir_x,
		"role": role,
		"num": num,
		"jersey": pal[0],
		"shadow": pal[1],
		"trim": pal[2],
		"skin": vis.get("skin_col", Color("#F4C49B")),
		"hair": vis.get("hair_col", Color("#4B3022")),
		"hair_style": int(vis.get("hair_style", 3)),
		"accessory": int(vis.get("accessory", 0)),
		"scale": scale_f * float(vis.get("height_scale", 1.0)),
		"frame": frame,
		"vis": vis,
		"phase": _rng.randf() * TAU,
	}


func _build_drills() -> void:
	_drills.clear()
	# 실제 경기 선수 스케일(~1.22x => 24*1.22 ≈ 29px 높이, MatchView의 26~28px과 거의 동일!)
	var s_top: float = 1.18
	var s_bot: float = 1.28

	# 1. 좌상단: 토스 & 스파이크 연습 (Setter -> OH Jump Spike -> Cone)
	_drills.append({
		"type": "spike_drill",
		"zone": Rect2(14, 88, 170, 96),
		"label": "TOSS & SPIKE",
		"period": 2.4,
		"offset": 0.0,
		"net_x": 146.0,
		"cone": Vector2(168, 166),
		"players": [
			_make_player("d1_s", "S", 2, Vector2(54, 166), 1.0, 0, s_top),
			_make_player("d1_oh", "OH", 7, Vector2(114, 168), 1.0, 0, s_top),
		]
	})

	# 2. 좌하단: 리베로 디그 & 리시브 페퍼링 (Libero <-> OH Low Receive/Dig Loop)
	_drills.append({
		"type": "pepper_drill",
		"zone": Rect2(14, 214, 170, 108),
		"label": "DIG & RECEIVE",
		"period": 2.2,
		"offset": 0.7,
		"players": [
			_make_player("d2_l", "L", 5, Vector2(54, 300), 1.0, 2, s_bot),
			_make_player("d2_oh", "OH", 11, Vector2(144, 300), -1.0, 0, s_bot),
		]
	})

	# 3. 우상단: 점프 서브 & 타겟 콘 연습 (Server -> Across Mini Line -> Target Cone)
	_drills.append({
		"type": "serve_drill",
		"zone": Rect2(456, 88, 170, 96),
		"label": "JUMP SERVE",
		"period": 2.6,
		"offset": 0.35,
		"cone": Vector2(476, 166),
		"players": [
			_make_player("d3_srv", "OP", 14, Vector2(582, 168), -1.0, 1, s_top),
			_make_player("d3_rcv", "L", 3, Vector2(486, 166), 1.0, 3, s_top),
		]
	})

	# 4. 우하단: 트윈 블로킹 점프 타이밍 훈련 (MB + OP Sync Block Jump + Mini Net)
	_drills.append({
		"type": "block_drill",
		"zone": Rect2(456, 214, 170, 108),
		"label": "BLOCK TIMING",
		"period": 2.5,
		"offset": 1.15,
		"net_x": 540.0,
		"players": [
			_make_player("d4_mb", "MB", 9, Vector2(506, 298), 1.0, 1, s_bot),
			_make_player("d4_op", "OP", 18, Vector2(574, 302), -1.0, 1, s_bot),
		]
	})


func _draw() -> void:
	# 1. 로딩 화면과 완전히 이어지는 아레나 네이비 배경 + 천장 조명/래프터
	draw_rect(Rect2(-24, -24, 688, 408), ARENA_BG)
	draw_rect(Rect2(-24, -24, 688, 86), ARENA_DEEP)

	# 미세 블루프린트/스타디움 격자 (도트 질감 통일)
	var grid_c: Color = Color(0.22, 0.36, 0.56, 0.14)
	var gx: float = 0.0
	while gx <= 640.0:
		draw_line(Vector2(gx, 0), Vector2(gx, 360), grid_c, 1.0)
		gx += 32.0
	var gy: float = 0.0
	while gy <= 360.0:
		draw_line(Vector2(0, gy), Vector2(640, gy), grid_c, 1.0)
		gy += 32.0

	# 천장 스포트라이트 빔 (좌·중·우 따뜻한 아레나 빛줄기 — main.gd와 직결)
	_draw_spotlight_beam(Vector2(100, 0), Vector2(16, 360), Vector2(186, 360), Color(0.99, 0.94, 0.72, 0.055))
	_draw_spotlight_beam(Vector2(320, 0), Vector2(190, 360), Vector2(450, 360), Color(0.22, 0.74, 0.97, 0.07))
	_draw_spotlight_beam(Vector2(540, 0), Vector2(454, 360), Vector2(624, 360), Color(0.99, 0.94, 0.72, 0.055))

	# 관중석 밴드 & 픽셀 응원 점묘 (상단 좌우)
	draw_rect(Rect2(0, 62, 640, 12), Color("#0F1D33"))
	draw_line(Vector2(0, 74), Vector2(640, 74), Color("#2B4870"), 2.0)
	for cd in _crowd_dots:
		var pulse: float = 0.7 + 0.3 * sin(_t * 2.2 + float(cd["ph"]))
		var cc: Color = cd["c"] as Color
		cc.a *= pulse
		draw_rect(Rect2((cd["p"] as Vector2).x, (cd["p"] as Vector2).y, 4.0, 4.0), cc)

	# 중앙 포커스 패널 (제목·로그인·메뉴 가독성 극대화)
	var center_frame: PackedVector2Array = PackedVector2Array([
		Vector2(196, 12), Vector2(444, 12), Vector2(444, 348), Vector2(196, 348)
	])
	draw_colored_polygon(center_frame, Color(0.04, 0.08, 0.16, 0.56))
	draw_rect(Rect2(196, 12, 248, 336), Color("#29426A"), false, 1.0)
	draw_line(Vector2(196, 12), Vector2(444, 12), CYAN, 2.0)
	draw_line(Vector2(196, 348), Vector2(444, 348), Color("#29426A"), 2.0)

	# 2. 좌우 4개 실제 경기 스케일 연습 드릴 코트
	for d_var in _drills:
		_draw_drill(d_var as Dictionary)


func _draw_spotlight_beam(top_pt: Vector2, bl: Vector2, br: Vector2, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array([top_pt + Vector2(-18, 0), top_pt + Vector2(18, 0), br, bl])
	draw_colored_polygon(pts, col)


func _draw_drill(d: Dictionary) -> void:
	var z: Rect2 = d["zone"] as Rect2
	var dtype: String = str(d["type"])
	var period: float = float(d["period"])
	var u: float = fmod(_t + float(d["offset"]), period) / period
	var players: Array = d["players"] as Array

	# 미니 코트 카드 (어두운 에이프런 프레임 + 따뜻한 우드 플로어)
	draw_rect(Rect2(z.position - Vector2(2, 2), z.size + Vector2(4, 4)), ARENA_DEEP)
	draw_rect(z, APRON_BLUE)
	draw_rect(z, Color("#2E5587"), false, 1.0)
	# 상단 드릴 태그 바
	draw_rect(Rect2(z.position.x, z.position.y, z.size.x, 14.0), Color(0.04, 0.07, 0.15, 0.85))
	draw_rect(Rect2(z.position.x, z.position.y, 3.0, 14.0), CORAL if (dtype == "spike_drill" or dtype == "serve_drill") else CYAN)
	if _font == null:
		_font = ThemePreset.create_pixel_font(true)
	draw_string(_font, z.position + Vector2(8, 10), str(d["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#E2E8F0"))

	# 우드 연습 코트 바닥
	var floor_rect: Rect2 = Rect2(z.position.x + 8, z.position.y + z.size.y - 34, z.size.x - 16, 26)
	draw_rect(floor_rect, WOOD_LIGHT)
	draw_rect(Rect2(floor_rect.position.x, floor_rect.position.y + 12, floor_rect.size.x, 14), WOOD_MID)
	draw_line(floor_rect.position, floor_rect.position + Vector2(floor_rect.size.x, 0), WOOD_DARK, 2.0)
	draw_rect(floor_rect, Color("#FFFDF7"), false, 1.5)
	draw_line(Vector2(floor_rect.get_center().x, floor_rect.position.y), Vector2(floor_rect.get_center().x, floor_rect.end.y), Color(1, 1, 1, 0.55), 1.0)

	# 미니 콘(타겟) 표시
	if d.has("cone"):
		var cp: Vector2 = d["cone"] as Vector2
		var cone_pts: PackedVector2Array = PackedVector2Array([cp + Vector2(0, -9), cp + Vector2(-5, 0), cp + Vector2(5, 0)])
		draw_colored_polygon(cone_pts, CORAL)
		draw_line(cp + Vector2(-3, -4), cp + Vector2(3, -4), Color.WHITE, 1.2)

	# 미니 네트 (뒤)
	if d.has("net_x"):
		var nx: float = float(d["net_x"])
		var ny_top: float = z.position.y + 26.0
		var ny_bot: float = floor_rect.end.y - 4.0
		draw_rect(Rect2(nx - 1.5, ny_top, 3.0, ny_bot - ny_top), Color("#334155"))
		draw_rect(Rect2(nx - 2.0, ny_top, 4.0, 5.0), Color.WHITE)
		draw_rect(Rect2(nx - 1.0, ny_top - 8.0, 2.0, 8.0), Color("#EF4444"))

	# 드릴별 포즈 / 점프 / 공 궤적 계산
	var ball_pos: Vector2 = z.get_center()
	var poses: Array[String] = ["idle", "idle"]
	var jumps: Array[float] = [0.0, 0.0]

	if dtype == "spike_drill":
		var p0: Vector2 = (players[0] as Dictionary)["pos"] as Vector2
		var p1: Vector2 = (players[1] as Dictionary)["pos"] as Vector2
		var cone_p: Vector2 = d["cone"] as Vector2
		var h0: Vector2 = p0 + Vector2(6, -24)
		var h1: Vector2 = p1 + Vector2(6, -38)
		if u < 0.42:
			var t0: float = u / 0.42
			poses[0] = "set"
			ball_pos = h0.lerp(h1, t0) - Vector2(0, sin(t0 * PI) * 28.0)
		elif u < 0.62:
			var t1: float = (u - 0.42) / 0.20
			poses[1] = "spike"
			jumps[1] = sin(t1 * PI) * 20.0
			ball_pos = h1 + Vector2(0, -jumps[1] * 0.15)
		elif u < 0.85:
			var t2: float = (u - 0.62) / 0.23
			poses[1] = "spike"
			jumps[1] = maxf(0.0, (1.0 - t2 * 1.4) * 16.0)
			ball_pos = h1.lerp(cone_p + Vector2(0, -3), t2)
		else:
			var t3: float = (u - 0.85) / 0.15
			ball_pos = cone_p + Vector2(0, -3 - sin(t3 * PI) * 10.0)

	elif dtype == "pepper_drill":
		var p0: Vector2 = (players[0] as Dictionary)["pos"] as Vector2
		var p1: Vector2 = (players[1] as Dictionary)["pos"] as Vector2
		var l_hand: Vector2 = p0 + Vector2(8, -16)
		var r_hand: Vector2 = p1 + Vector2(-8, -16)
		if u < 0.5:
			var t0: float = u / 0.5
			poses[0] = "dig" if t0 < 0.28 else "idle"
			poses[1] = "receive" if t0 > 0.72 else "idle"
			ball_pos = l_hand.lerp(r_hand, t0) - Vector2(0, sin(t0 * PI) * 44.0)
		else:
			var t1: float = (u - 0.5) / 0.5
			poses[1] = "receive" if t1 < 0.28 else "idle"
			poses[0] = "dig" if t1 > 0.72 else "idle"
			ball_pos = r_hand.lerp(l_hand, t1) - Vector2(0, sin(t1 * PI) * 40.0)

	elif dtype == "serve_drill":
		var p0: Vector2 = (players[0] as Dictionary)["pos"] as Vector2
		var p1: Vector2 = (players[1] as Dictionary)["pos"] as Vector2
		var h0: Vector2 = p0 + Vector2(-6, -34)
		var h1: Vector2 = p1 + Vector2(6, -15)
		if u < 0.36:
			var t0: float = u / 0.36
			poses[0] = "set"
			ball_pos = p0 + Vector2(-4, -22 - sin(t0 * PI) * 28.0)
		elif u < 0.55:
			var t1: float = (u - 0.36) / 0.19
			poses[0] = "spike"
			jumps[0] = sin(t1 * PI) * 18.0
			ball_pos = h0 + Vector2(0, -jumps[0] * 0.2)
		elif u < 0.86:
			var t2: float = (u - 0.55) / 0.31
			poses[0] = "spike"
			poses[1] = "receive" if t2 > 0.65 else "idle"
			jumps[0] = maxf(0.0, (1.0 - t2 * 1.5) * 14.0)
			ball_pos = h0.lerp(h1, t2) - Vector2(0, sin(t2 * PI) * 22.0)
		else:
			var t3: float = (u - 0.86) / 0.14
			poses[1] = "receive"
			ball_pos = h1 + Vector2(10 * t3, -sin(t3 * PI) * 22.0)

	else: # block_drill
		var p0: Vector2 = (players[0] as Dictionary)["pos"] as Vector2
		var p1: Vector2 = (players[1] as Dictionary)["pos"] as Vector2
		var nx: float = float(d["net_x"])
		var b_top: Vector2 = Vector2(nx, z.position.y + 34.0)
		if u < 0.45:
			var t0: float = u / 0.45
			poses[0] = "block"
			poses[1] = "block"
			var jp: float = sin(t0 * PI) * 18.0
			jumps[0] = jp
			jumps[1] = jp * 0.92
			ball_pos = b_top + Vector2(-sin(t0 * PI) * 14.0, 2.0)
		else:
			var t1: float = (u - 0.45) / 0.55
			poses[0] = "idle"
			poses[1] = "idle"
			ball_pos = (p0 + Vector2(8, -22)).lerp(p1 + Vector2(-8, -22), absf(sin(t1 * PI))) - Vector2(0, sin(t1 * PI) * 24.0)

	# 선수 그리기 (실제 경기와 동일한 draw_sd_character_sprite + 바닥 그림자)
	for i in range(players.size()):
		var pl: Dictionary = players[i] as Dictionary
		var fp: Vector2 = pl["pos"] as Vector2
		var dp: Vector2 = fp + Vector2(0, -jumps[i])
		var sc: float = float(pl["scale"])
		var sh_s: float = clampf(1.0 - jumps[i] * 0.02, 0.55, 1.0)
		draw_rect(Rect2(fp.x - 8.0 * sc * sh_s, fp.y - 1.0, 16.0 * sc * sh_s, 3.0), Color(0, 0, 0, 0.30))
		CourtRendererScript.draw_sd_character_sprite(
			self, dp,
			pl["jersey"], pl["shadow"], pl["trim"], NAVY_OUTLINE,
			pl["skin"], pl["hair"], float(pl["dir"]), poses[i],
			sc, int(pl["hair_style"]), int(pl["accessory"]),
			_t + float(pl["phase"]), false, int(pl["frame"]), 1.0, pl["vis"]
		)

	# 배구공 (경기 화면과 동일한 깔끔한 픽셀 볼)
	_draw_mini_ball(ball_pos, 5.2, _t * 6.0)


func _draw_mini_ball(center: Vector2, r: float, spin: float) -> void:
	draw_circle(center, r + 1.0, NAVY_OUTLINE)
	draw_circle(center, r, Color.WHITE)
	var dx: float = cos(spin) * r * 0.45
	var dy: float = sin(spin) * r * 0.45
	draw_line(center - Vector2(dx, dy), center + Vector2(dx, dy), Color("#2563EB"), 1.6)
	draw_line(center - Vector2(-dy * 0.7, dx * 0.7), center + Vector2(-dy * 0.7, dx * 0.7), GOLD, 1.4)
