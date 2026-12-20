extends Control

## 3-4 타이틀 배경: 풀스크린 AI 라이브 랠리 픽셀 배구 코트 + 35% 어두운 비네팅
## 좌우 4분할 기능 카드(TOSS & SPIKE 등)를 제거하고 몰입감 있는 실시간 랠리 무대로 전환

const CourtRendererScript: GDScript = preload("res://ui/CourtRenderer.gd")

var mode: String = "title"
var sfx_callback: Callable = Callable()

const ARENA_BG: Color = Color("#101827")
const ARENA_DEEP: Color = Color("#091122")
const APRON_BLUE: Color = Color("#1B436E")
const WOOD_LIGHT: Color = Color("#E2A45E")
const WOOD_MID: Color = Color("#D28E47")
const WOOD_DARK: Color = Color("#B87435")
const CYAN: Color = Color("#22B8CF")
const GOLD: Color = Color("#F5B731")
const NAVY_OUTLINE: Color = Color("#1E1624")

var _t: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _crowd_dots: Array = []
var _home_squad: Array = []
var _away_squad: Array = []


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	_build_crowd()
	_build_rally_squads()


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
		Color("#22B8CF"), Color("#F1F5F9"), Color("#F5B731"), Color("#E04848"), Color("#64748B")
	]
	for i in range(92):
		var cx: float = _rng.randf_range(8.0, 632.0)
		var cy: float = _rng.randf_range(58.0, 108.0)
		var col: Color = cols[i % cols.size()]
		col.a = _rng.randf_range(0.24, 0.56)
		_crowd_dots.append({"p": Vector2(cx, cy), "c": col, "ph": _rng.randf() * TAU})


func _make_player(id_tag: String, role: String, num: int, pos: Vector2, dir_x: float, is_away: bool, is_lib: bool, scale_f: float) -> Dictionary:
	var fake: Dictionary = {
		"name": id_tag,
		"id": id_tag,
		"pos": role,
		"division": "women",
		"num": num,
	}
	var vis: Dictionary = CourtRendererScript.resolve_player_visual(fake)
	var j_col: Color = Color("#F59E0B") if (is_away and is_lib) else (Color("#2FB36D") if is_lib else (Color("#E11D48") if is_away else Color("#2563EB")))
	var sh_col: Color = j_col.darkened(0.28)
	var trim_col: Color = Color("#FDE047") if is_away else Color("#FFFFFF")
	var frame: int = 3 if is_lib else (2 if role == "MB" else (1 if role == "OP" else 0))
	return {
		"id": id_tag,
		"pos": pos,
		"dir": dir_x,
		"role": role,
		"num": num,
		"jersey": j_col,
		"shadow": sh_col,
		"trim": trim_col,
		"skin": vis.get("skin_col", Color("#F4C49B")),
		"hair": vis.get("hair_col", Color("#4B3022")),
		"hair_style": int(vis.get("hair_style", 3)),
		"accessory": int(vis.get("accessory", 0)),
		"scale": scale_f * float(vis.get("height_scale", 1.0)),
		"frame": frame,
		"vis": vis,
		"phase": _rng.randf() * TAU,
	}


func _build_rally_squads() -> void:
	_home_squad = [
		_make_player("h_l", "L", 5, Vector2(92, 274), 1.0, false, true, 1.32),
		_make_player("h_s", "S", 2, Vector2(168, 224), 1.0, false, false, 1.24),
		_make_player("h_oh", "OH", 7, Vector2(218, 286), 1.0, false, false, 1.36),
		_make_player("h_mb", "MB", 11, Vector2(266, 232), 1.0, false, false, 1.32),
	]
	_away_squad = [
		_make_player("a_mb", "MB", 9, Vector2(374, 232), -1.0, true, false, 1.32),
		_make_player("a_op", "OP", 14, Vector2(426, 286), -1.0, true, false, 1.36),
		_make_player("a_s", "S", 1, Vector2(476, 224), -1.0, true, false, 1.24),
		_make_player("a_l", "L", 3, Vector2(548, 274), -1.0, true, true, 1.32),
	]


func _draw() -> void:
	# 0. 20:9 / 22:9 와이드 대응 중앙 오프셋 + 엣지-투-엣지 풀블리드 배경
	var vw: float = maxf(640.0, size.x)
	var vh: float = maxf(360.0, size.y)
	var ox: float = floorf((vw - 640.0) * 0.5)
	var oy: float = floorf((vh - 360.0) * 0.5)
	draw_rect(Rect2(0, 0, vw, vh), ARENA_BG)
	draw_rect(Rect2(0, 0, vw, oy + 128.0), ARENA_DEEP)
	draw_rect(Rect2(0, oy + 54.0, vw, 62.0), Color("#15243D"))
	draw_rect(Rect2(0, oy + 82.0, vw, 34.0), Color("#1B2D4B"))
	draw_rect(Rect2(0, oy + 116.0, vw, 14.0), Color("#091122"))
	draw_line(Vector2(0, oy + 116.0), Vector2(vw, oy + 116.0), CYAN, 2.0)
	draw_rect(Rect2(0, oy + 130.0, vw, vh - (oy + 130.0)), APRON_BLUE)

	draw_set_transform(Vector2(ox, oy), 0.0, Vector2.ONE)

	# 천장 스포트라이트 빔 (계단식 아레나 조명)
	_draw_spotlight_beam(Vector2(140, 0), Vector2(30, 340), Vector2(250, 340), Color(0.99, 0.94, 0.72, 0.055))
	_draw_spotlight_beam(Vector2(320, 0), Vector2(210, 340), Vector2(430, 340), Color(0.13, 0.72, 0.81, 0.065))
	_draw_spotlight_beam(Vector2(500, 0), Vector2(390, 340), Vector2(610, 340), Color(0.99, 0.94, 0.72, 0.055))

	# 관중석 스탠드 & 응원 배너
	draw_rect(Rect2(0, 54, 640, 62), Color("#15243D"))
	draw_rect(Rect2(0, 82, 640, 34), Color("#1B2D4B"))
	draw_rect(Rect2(44, 60, 74, 8), Color("#2563EB"))
	draw_rect(Rect2(150, 60, 60, 8), Color("#22B8CF"))
	draw_rect(Rect2(430, 60, 60, 8), Color("#F5B731"))
	draw_rect(Rect2(522, 60, 74, 8), Color("#E04848"))
	for cd in _crowd_dots:
		var pulse: float = 0.65 + 0.35 * sin(_t * 2.8 + float(cd["ph"]))
		var cc: Color = cd["c"] as Color
		cc.a *= pulse
		draw_rect(Rect2((cd["p"] as Vector2).x, (cd["p"] as Vector2).y, 4.0, 4.0), cc)

	# 스폰서 LED 보드 스트립
	draw_rect(Rect2(0, 116, 640, 14), Color("#091122"))
	draw_line(Vector2(0, 116), Vector2(640, 116), CYAN, 2.0)
	for lx in range(18, 630, 42):
		var col_led: Color = Color("#22B8CF") if ((lx / 42 + int(_t * 2.0)) % 2 == 0) else Color("#F5B731")
		draw_rect(Rect2(lx, 121, 22, 4), col_led)

	# 2. 풀스크린 원근 배구 코트 (프리존 에이프런 + 우드 플로어)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-10, 130), Vector2(650, 130), Vector2(660, 368), Vector2(-20, 368)
	]), APRON_BLUE)

	var court_poly: PackedVector2Array = PackedVector2Array([
		Vector2(66, 152), Vector2(574, 152), Vector2(624, 336), Vector2(16, 336)
	])
	draw_colored_polygon(court_poly, WOOD_LIGHT)
	for pi in range(6):
		if pi % 2 == 1:
			var t0: float = float(pi) / 6.0
			var t1: float = float(pi + 1) / 6.0
			var y0: float = lerpf(152.0, 336.0, t0)
			var y1: float = lerpf(152.0, 336.0, t1)
			draw_colored_polygon(PackedVector2Array([
				Vector2(lerpf(66.0, 16.0, t0), y0),
				Vector2(lerpf(574.0, 624.0, t0), y0),
				Vector2(lerpf(574.0, 624.0, t1), y1),
				Vector2(lerpf(66.0, 16.0, t1), y1)
			]), WOOD_MID)

	# 3m 어택존 하이라이트
	draw_colored_polygon(PackedVector2Array([
		Vector2(236, 152), Vector2(404, 152), Vector2(418, 336), Vector2(222, 336)
	]), Color(WOOD_DARK.r, WOOD_DARK.g, WOOD_DARK.b, 0.55))

	# 코트 라인
	draw_line(Vector2(66, 152), Vector2(574, 152), Color("#FFFDF7"), 2.0)
	draw_line(Vector2(16, 336), Vector2(624, 336), Color("#FFFDF7"), 2.5)
	draw_line(Vector2(66, 152), Vector2(16, 336), Color("#FFFDF7"), 2.0)
	draw_line(Vector2(574, 152), Vector2(624, 336), Color("#FFFDF7"), 2.0)
	draw_line(Vector2(236, 152), Vector2(222, 336), Color("#FFFDF7BB"), 1.5)
	draw_line(Vector2(404, 152), Vector2(418, 336), Color("#FFFDF7BB"), 1.5)

	# 3. 중앙 네트 (원근 기둥 + 메쉬 + 상단 백색 테이프 + 안테나)
	draw_rect(Rect2(318, 108, 4, 46), Color("#334155"))
	draw_rect(Rect2(317, 294, 6, 46), Color("#1E293B"))
	draw_rect(Rect2(312, 106, 16, 192), Color(1.0, 1.0, 1.0, 0.14))
	for ny in range(114, 294, 10):
		draw_line(Vector2(312, float(ny)), Vector2(328, float(ny)), Color(1.0, 1.0, 1.0, 0.32), 1.0)
	draw_line(Vector2(320, 106), Vector2(320, 298), Color("#FFFDF7"), 2.5)
	for ay in range(96, 112, 4):
		draw_rect(Rect2(319, ay, 2, 2), Color("#EF4444") if ((ay / 4) % 2 == 0) else Color("#FFFFFF"))

	# 4. 실시간 AI 랠리 애니메이션 (3.6초 루프: 홈 디그 -> 세터 토스 -> 미들 스파이크 -> 어웨이 블로킹/디그 -> 반격)
	var cycle: float = fmod(_t, 3.6) / 3.6
	var h_poses: Array[String] = ["idle", "idle", "idle", "idle"]
	var h_jumps: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var a_poses: Array[String] = ["idle", "idle", "idle", "idle"]
	var a_jumps: Array[float] = [0.0, 0.0, 0.0, 0.0]

	var hp0: Vector2 = (_home_squad[0] as Dictionary)["pos"] as Vector2
	var hp1: Vector2 = (_home_squad[1] as Dictionary)["pos"] as Vector2
	var hp2: Vector2 = (_home_squad[2] as Dictionary)["pos"] as Vector2
	var hp3: Vector2 = (_home_squad[3] as Dictionary)["pos"] as Vector2
	var ap0: Vector2 = (_away_squad[0] as Dictionary)["pos"] as Vector2
	var ap1: Vector2 = (_away_squad[1] as Dictionary)["pos"] as Vector2
	var ap2: Vector2 = (_away_squad[2] as Dictionary)["pos"] as Vector2
	var ap3: Vector2 = (_away_squad[3] as Dictionary)["pos"] as Vector2

	var ball_pos: Vector2 = Vector2(320, 160)
	if cycle < 0.22:
		var u: float = cycle / 0.22
		h_poses[0] = "receive"
		h_poses[1] = "set" if u > 0.6 else "idle"
		ball_pos = (hp0 + Vector2(10, -18)).lerp(hp1 + Vector2(6, -26), u) - Vector2(0, sin(u * PI) * 44.0)
	elif cycle < 0.42:
		var u: float = (cycle - 0.22) / 0.20
		h_poses[1] = "set"
		h_poses[3] = "spike" if u > 0.5 else "idle"
		h_jumps[3] = sin(clampf((u - 0.45) / 0.55, 0.0, 1.0) * PI * 0.5) * 26.0
		ball_pos = (hp1 + Vector2(6, -26)).lerp(hp3 + Vector2(10, -56), u) - Vector2(0, sin(u * PI) * 36.0)
	elif cycle < 0.62:
		var u: float = (cycle - 0.42) / 0.20
		h_poses[3] = "spike"
		h_jumps[3] = maxf(0.0, (1.0 - u * 1.2) * 26.0)
		a_poses[0] = "block"
		a_jumps[0] = sin(clampf(u * 1.4, 0.0, 1.0) * PI) * 20.0
		a_poses[3] = "dig" if u > 0.65 else "idle"
		ball_pos = (hp3 + Vector2(10, -56)).lerp(ap3 + Vector2(-10, -18), u) - Vector2(0, sin(u * PI) * 22.0)
	elif cycle < 0.82:
		var u: float = (cycle - 0.62) / 0.20
		a_poses[3] = "dig"
		a_poses[2] = "set"
		ball_pos = (ap3 + Vector2(-10, -18)).lerp(ap2 + Vector2(-6, -26), u) - Vector2(0, sin(u * PI) * 42.0)
	else:
		var u: float = (cycle - 0.82) / 0.18
		a_poses[1] = "spike"
		a_jumps[1] = sin(u * PI) * 24.0
		h_poses[2] = "block" if u < 0.6 else "idle"
		h_poses[0] = "receive" if u > 0.65 else "idle"
		ball_pos = (ap1 + Vector2(-10, -52)).lerp(hp0 + Vector2(10, -18), u) - Vector2(0, sin(u * PI) * 30.0)

	# 홈·어웨이 선수 렌더 (실제 경기 SD 스프라이트)
	for i in range(_home_squad.size()):
		_draw_rally_player(_home_squad[i] as Dictionary, h_poses[i], h_jumps[i])
	for i in range(_away_squad.size()):
		_draw_rally_player(_away_squad[i] as Dictionary, a_poses[i], a_jumps[i])

	# 배구공 그림자 & 공
	var b_shadow_y: float = clampf(ball_pos.y + 88.0, 180.0, 326.0)
	draw_rect(Rect2(ball_pos.x - 5.0, b_shadow_y, 10.0, 3.0), Color(0.06, 0.09, 0.16, 0.28))
	_draw_mini_ball(ball_pos, 5.8, _t * 7.0)

	# 5. 35% 어두운 비네팅 오버레이 (중앙 로고 & 버튼 3개 시인성 극대화, 풀블리드)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(0, 0, vw, vh), Color(0.06, 0.09, 0.15, 0.35))
	draw_rect(Rect2(0, 0, vw, 22), Color(0.04, 0.06, 0.11, 0.25))
	draw_rect(Rect2(0, vh - 22, vw, 22), Color(0.04, 0.06, 0.11, 0.30))


func _draw_rally_player(pl: Dictionary, pose_str: String, jump_h: float) -> void:
	var fp: Vector2 = pl["pos"] as Vector2
	var dp: Vector2 = fp + Vector2(0, -jump_h)
	var sc: float = float(pl["scale"])
	var sh_s: float = clampf(1.0 - jump_h * 0.018, 0.55, 1.0)
	draw_rect(Rect2(fp.x - 8.0 * sc * sh_s, fp.y - 1.0, 16.0 * sc * sh_s, 3.0), Color(0, 0, 0, 0.30))
	CourtRendererScript.draw_sd_character_sprite(
		self, dp,
		pl["jersey"], pl["shadow"], pl["trim"], NAVY_OUTLINE,
		pl["skin"], pl["hair"], float(pl["dir"]), pose_str,
		sc, int(pl["hair_style"]), int(pl["accessory"]),
		_t + float(pl["phase"]), false, int(pl["frame"]), 1.0, pl["vis"]
	)


func _draw_spotlight_beam(top_pt: Vector2, bl: Vector2, br: Vector2, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array([top_pt + Vector2(-18, 0), top_pt + Vector2(18, 0), br, bl])
	draw_colored_polygon(pts, col)


func _draw_mini_ball(center: Vector2, r: float, spin: float) -> void:
	draw_circle(center, r + 1.0, NAVY_OUTLINE)
	draw_circle(center, r, Color.WHITE)
	var dx: float = cos(spin) * r * 0.45
	var dy: float = sin(spin) * r * 0.45
	draw_line(center - Vector2(dx, dy), center + Vector2(dx, dy), Color("#2563EB"), 1.6)
	draw_line(center - Vector2(-dy * 0.7, dx * 0.7), center + Vector2(-dy * 0.7, dx * 0.7), GOLD, 1.4)
