extends Control

## 타이틀 화면 배경: 살아있는 코트 랠리.
## 좌우 6명씩 실제 게임 SD 캐릭터(CourtRenderer)가 스크립트 랠리 패턴 4종을
## 랜덤 순환하며 서브/리시브/토스/스파이크/디그/블로킹을 주고받는다.
## 공은 하나만, 실제보다 느리게 움직여 어지럽지 않게. 득점 시 스코어보드 갱신 + 환호.

const CourtRendererScript: GDScript = preload("res://ui/CourtRenderer.gd")

var mode: String = "title"
var sfx_callback: Callable = Callable()

const SKY: Color = Color("#63C3ED")
const SKY_DEEP: Color = Color("#4FB2E4")
const COURT: Color = Color("#E8A85C")
const COURT_DARK: Color = Color("#D8943F")
const NAVY: Color = Color("#1B2A4A")
const CORAL: Color = Color("#FF6B5E")

const NET_X: float = 320.0
const NET_TOP: float = 112.0
const FLOOR_Y: float = 232.0

# 선수 배치: 팀당 6명 (뒷줄 3 + 앞줄 3), 인덱스 0..5 = 왼쪽, 6..11 = 오른쪽
# 메뉴 도크(y=264..356)와 절대 겹치지 않도록 앞줄 발밑을 y<=236에 배치
const HOME_POS: Array[Vector2] = [
	Vector2(64, 198), Vector2(134, 193), Vector2(204, 198),   # 뒷줄
	Vector2(90, 232), Vector2(168, 236), Vector2(246, 230),   # 앞줄
]
const AWAY_POS: Array[Vector2] = [
	Vector2(576, 198), Vector2(506, 193), Vector2(436, 198),
	Vector2(550, 232), Vector2(472, 236), Vector2(394, 230),
]

const HAIR_COLS: Array[Color] = [
	Color("#1F2430"), Color("#4B3022"), Color("#6E432A"), Color("#8D603E"),
	Color("#AD7B48"), Color("#7A4A2B"), Color("#2E2A4A"), Color("#5C3622"),
]
const SKIN_COLS: Array[Color] = [
	Color("#FDE0C6"), Color("#F4C49B"), Color("#D49363"), Color("#9A6038"),
]
# 팀 컬러 쌍 (프라이머리, 섀도우, 트림)
const TEAM_PALETTES: Array = [
	[Color("#FF6B5E"), Color("#D64541"), Color("#FFFFFF")],
	[Color("#2563EB"), Color("#1D4ED8"), Color("#FFFFFF")],
	[Color("#F59E0B"), Color("#D97706"), Color("#1B2A4A")],
	[Color("#10B981"), Color("#059669"), Color("#FFFFFF")],
	[Color("#8B5CF6"), Color("#7C3AED"), Color("#FFFFFF")],
	[Color("#EC4899"), Color("#DB2777"), Color("#FFFFFF")],
	[Color("#0EA5E9"), Color("#0284C7"), Color("#FFFFFF")],
	[Color("#1B2A4A"), Color("#111C33"), Color("#FFD166")],
]

var _t: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _players: Array = []          # {pos, dir, jersey, shadow, trim, skin, hair, hair_style, accessory, num, scale}
var _score: Array[int] = [0, 0]
var _pattern_idx: int = -1
var _events: Array = []           # 현재 랠리 이벤트 목록
var _event_idx: int = 0
var _event_t: float = 0.0
var _phase: String = "rally"      # rally | cheer | reset
var _phase_t: float = 0.0
var _winner: int = -1             # 0=왼쪽 1=오른쪽
var _impact_text: String = ""
var _impact_t: float = 0.0
var _impact_pos: Vector2 = Vector2.ZERO
var _ball_pos: Vector2 = Vector2(320, 150)
var _ball_trail: Array[Vector2] = []
var _trail_timer: float = 0.0
var _font: Font = null


func _init() -> void:
	# 경기 화면(CourtRenderer)과 동일하게 최근접 필터: 스프라이트 확대 시 흐려지지 않게
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	_build_players()
	_start_next_rally()


func begin_title(_from_mode: String, _from_time: float) -> void:
	mode = "title"
	queue_redraw()


func step_time(dt: float) -> void:
	_advance(dt)


func _process(delta: float) -> void:
	_advance(minf(delta, 0.05))


func _build_players() -> void:
	_players.clear()
	var pal_a: int = _rng.randi_range(0, TEAM_PALETTES.size() - 1)
	var pal_b: int = _rng.randi_range(0, TEAM_PALETTES.size() - 1)
	if pal_b == pal_a:
		pal_b = (pal_b + 1) % TEAM_PALETTES.size()
	var nums_a: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 14, 15, 17, 19]
	nums_a.shuffle()
	var nums_b: Array[int] = nums_a.duplicate()
	nums_b.shuffle()
	var roles: Array[String] = ["OH", "MB", "OP", "L", "S", "OH"]
	var lib_a: int = (pal_a + 3) % TEAM_PALETTES.size()
	if lib_a == pal_b:
		lib_a = (lib_a + 1) % TEAM_PALETTES.size()
	var lib_b: int = (pal_b + 3) % TEAM_PALETTES.size()
	if lib_b == pal_a:
		lib_b = (lib_b + 1) % TEAM_PALETTES.size()
	for team in range(2):
		var pal: Array = TEAM_PALETTES[pal_a if team == 0 else pal_b]
		var lib_pal: Array = TEAM_PALETTES[lib_a if team == 0 else lib_b]
		var positions: Array = HOME_POS if team == 0 else AWAY_POS
		for i in range(6):
			# 경기 화면과 동일한 외형 결정 경로: resolve_player_visual (14프레임 헤어 풀 사용)
			var fake: Dictionary = {
				"name": "title_%d_%d_%d" % [team, i, _rng.randi_range(0, 99999)],
				"id": "t%d_%d" % [team, i],
				"pos": roles[i],
				"division": "women",
				"num": (nums_a if team == 0 else nums_b)[i],
			}
			var vis: Dictionary = CourtRendererScript.resolve_player_visual(fake)
			var hair_style: int = int(vis.get("hair_style", 3))
			var is_lib: bool = (roles[i] == "L")
			var use_pal: Array = lib_pal if is_lib else pal
			_players.append({
				"pos": positions[i],
				"dir": 1.0 if team == 0 else -1.0,
				"team": team,
				"role": roles[i],
				"jersey": use_pal[0], "shadow": use_pal[1], "trim": use_pal[2],
				"skin": vis.get("skin_col", Color("#F4C49B")),
				"hair": vis.get("hair_col", Color("#4B3022")),
				"hair_style": hair_style,
				"accessory": int(vis.get("accessory", 0)),
				"num": (nums_a if team == 0 else nums_b)[i],
				# 뒷줄 2.0x(48px 셀, 실높이 ~33px), 앞줄 2.4x(실높이 ~40px) — 메뉴 버튼/타이틀과 깔끔한 여백
				"scale": (2.0 if i < 3 else 2.4) * float(vis.get("height_scale", 1.0)),
				"phase": _rng.randf() * TAU,
				"vis": vis,
			})

# 이벤트: [actor, pose, dur, arc, impact_text]
# actor -1 = 바닥(득점 지점, pos는 별도), 공은 이전 접점에서 actor 접점으로 이동
func _patterns() -> Array:
	# 왼쪽 0..5 (0 서브/후위, 4 세터, 5 스파이커, 3 리베로), 오른쪽 6..11 (6 서브, 10 세터, 11 스파이커, 9 리베로)
	return [
		{ # 긴 랠리: 왼쪽 득점
			"winner": 0, "floor": Vector2(486, FLOOR_Y - 2),
			"events": [
				[0, "spike", 0.95, 46.0, ""], [9, "receive", 0.95, 40.0, ""],
				[10, "set", 0.80, 52.0, ""], [11, "spike", 0.62, 30.0, ""],
				[3, "dig", 0.85, 58.0, "DIG!"], [4, "set", 0.80, 52.0, ""],
				[5, "spike", 0.58, 26.0, ""], [-1, "", 0.55, 8.0, "POINT!"],
			],
		},
		{ # 에이스 서브: 오른쪽 득점
			"winner": 1, "floor": Vector2(104, FLOOR_Y - 2),
			"events": [
				[6, "spike", 0.90, 44.0, ""], [3, "dig", 0.70, 30.0, ""],
				[-1, "", 0.50, 6.0, "ACE!"],
			],
		},
		{ # 블로킹 득점: 왼쪽 득점
			"winner": 0, "floor": Vector2(392, FLOOR_Y - 2),
			"events": [
				[0, "spike", 0.95, 46.0, ""], [9, "receive", 0.95, 40.0, ""],
				[10, "set", 0.80, 52.0, ""], [11, "spike", 0.60, 28.0, ""],
				[5, "block", 0.55, 22.0, "BLOCK!"], [-1, "", 0.50, 6.0, ""],
			],
		},
		{ # 역전 랠리: 오른쪽 득점
			"winner": 1, "floor": Vector2(150, FLOOR_Y - 2),
			"events": [
				[6, "spike", 0.95, 46.0, ""], [3, "receive", 0.95, 40.0, ""],
				[4, "set", 0.80, 52.0, ""], [5, "spike", 0.62, 30.0, ""],
				[9, "dig", 0.85, 58.0, "DIG!"], [10, "set", 0.80, 52.0, ""],
				[11, "spike", 0.58, 26.0, ""], [-1, "", 0.55, 8.0, "POINT!"],
			],
		},
	]


func _contact_point(actor: int, pose: String) -> Vector2:
	if actor < 0:
		return _events[_events.size() - 1].get("floor", Vector2(320, FLOOR_Y))
	var p: Dictionary = _players[actor]
	var pos: Vector2 = p["pos"]
	var dir_x: float = float(p["dir"])
	var s: float = float(p["scale"])
	# bald_mannequin_sheet_48px.png 실측 손/팔 타점(draw_size=24*s)과 점프 높이에 1:1 정합
	match pose:
		"spike":
			return pos + Vector2(dir_x * 6.2 * s, -(13.2 * s + 26.0))
		"block":
			return pos + Vector2(dir_x * 5.6 * s, -(12.6 * s + 22.0))
		"set":
			return pos + Vector2(dir_x * 5.0 * s, -(11.8 * s))
		"dig":
			return pos + Vector2(dir_x * 6.5 * s, -(4.8 * s))
		"receive":
			return pos + Vector2(dir_x * 5.6 * s, -(5.6 * s))
		_:
			return pos + Vector2(0.0, -(12.0 * s))

func _start_next_rally() -> void:
	var pats: Array = _patterns()
	var next_idx: int = _rng.randi_range(0, pats.size() - 1)
	if next_idx == _pattern_idx:
		next_idx = (next_idx + 1) % pats.size()
	_pattern_idx = next_idx
	var pat: Dictionary = pats[next_idx]
	_winner = int(pat["winner"])
	_events = []
	var prev: Vector2 = Vector2.ZERO
	var first: bool = true
	for ev in pat["events"]:
		var actor: int = int(ev[0])
		var pose: String = str(ev[1])
		var to: Vector2 = pat["floor"] if actor < 0 else _contact_point(actor, pose)
		if first:
			# 서브 시작점: 서버 손 위에서 살짝 토스된 위치
			prev = to + Vector2(0, -16.0)
			first = false
		_events.append({
			"actor": actor, "pose": pose, "dur": float(ev[2]),
			"arc": float(ev[3]), "impact": str(ev[4]),
			"from": prev, "to": to,
		})
		prev = to
	_event_idx = 0
	_event_t = 0.0
	_phase = "rally"
	_ball_trail.clear()
	_ball_pos = _events[0]["from"]


func _advance(dt: float) -> void:
	_t += dt
	if _impact_t > 0.0:
		_impact_t = maxf(0.0, _impact_t - dt)
	_trail_timer += dt
	if _trail_timer >= 0.045:
		_trail_timer = 0.0
		_ball_trail.push_front(_ball_pos)
		if _ball_trail.size() > 7:
			_ball_trail.pop_back()

	if _phase == "rally":
		var ev: Dictionary = _events[_event_idx]
		_event_t += dt
		var u: float = clampf(_event_t / float(ev["dur"]), 0.0, 1.0)
		# 느리고 부드럽게: easeInOut
		var e: float = u * u * (3.0 - 2.0 * u)
		var from_p: Vector2 = ev["from"]
		var to_p: Vector2 = ev["to"]
		_ball_pos = from_p.lerp(to_p, e)
		_ball_pos.y -= sin(e * PI) * float(ev["arc"])
		if u >= 1.0:
			_ball_pos = to_p
			var imp: String = str(ev["impact"])
			if imp != "":
				_impact_text = imp
				_impact_t = 0.95
				_impact_pos = to_p + Vector2(0, -34.0)
			_event_idx += 1
			_event_t = 0.0
			if _event_idx >= _events.size():
				_score[_winner] += 1
				if _score[0] >= 25 or _score[1] >= 25:
					_score = [0, 0]
				_phase = "cheer"
				_phase_t = 0.0
	elif _phase == "cheer":
		_phase_t += dt
		# 공은 바닥에서 살짝 바운드
		_ball_pos.y = FLOOR_Y - 2.0 - absf(sin(_phase_t * 7.0)) * 10.0 * maxf(0.0, 1.0 - _phase_t)
		if _phase_t >= 1.5:
			_phase = "reset"
			_phase_t = 0.0
	else: # reset: 잠깐 숨 고르고 다음 랠리
		_phase_t += dt
		if _phase_t >= 0.55:
			_start_next_rally()
	queue_redraw()


func _actor_pose(idx: int) -> String:
	if _phase == "cheer":
		var team: int = int(_players[idx]["team"])
		if team == _winner:
			return "block" if (idx % 2 == 0) else "set"
		return "idle"
	if _phase != "rally":
		return "idle"
	var ev: Dictionary = _events[_event_idx]
	var u: float = clampf(_event_t / float(ev["dur"]), 0.0, 1.0)
	# 공이 도착하기 직전부터 해당 선수가 포즈를 취한다
	if int(ev["actor"]) == idx and u > 0.45:
		return str(ev["pose"])
	# 방금 친 선수는 잠깐 포즈 유지
	if _event_idx > 0:
		var prev_ev: Dictionary = _events[_event_idx - 1]
		if int(prev_ev["actor"]) == idx and u < 0.35:
			return str(prev_ev["pose"])
	return "idle"


func _actor_jump(idx: int) -> float:
	if _phase == "cheer":
		if int(_players[idx]["team"]) == _winner:
			return absf(sin(_t * 6.0 + float(_players[idx]["phase"]))) * 8.0
		return 0.0
	if _phase != "rally":
		return 0.0
	var ev: Dictionary = _events[_event_idx]
	var u: float = clampf(_event_t / maxf(0.01, float(ev["dur"])), 0.0, 1.0)
	if int(ev["actor"]) == idx:
		var pose: String = str(ev["pose"])
		if pose == "spike" or pose == "block":
			var peak_h: float = 26.0 if pose == "spike" else 22.0
			return sin(clampf((u - 0.35) / 0.65, 0.0, 1.0) * PI * 0.5) * peak_h if u > 0.35 else 0.0
	# 직전 타구 선수가 공중에서 바닥으로 자연스럽게 착지 (순간이동 방지)
	if _event_idx > 0 and u < 0.32:
		var prev_ev: Dictionary = _events[_event_idx - 1]
		if int(prev_ev["actor"]) == idx:
			var prev_pose: String = str(prev_ev["pose"])
			if prev_pose == "spike" or prev_pose == "block":
				var prev_peak: float = 26.0 if prev_pose == "spike" else 22.0
				return cos((u / 0.32) * PI * 0.5) * prev_peak
	return 0.0


func _draw() -> void:
	_draw_arena()
	_draw_scoreboard()
	# 뒷줄 먼저, 앞줄 나중 (Y 정렬)
	var order: Array[int] = [0, 1, 2, 6, 7, 8, 3, 4, 5, 9, 10, 11]
	for idx in order:
		_draw_player(idx)
	_draw_net_front()
	_draw_ball_with_trail()
	_draw_impact_text()


func _draw_arena() -> void:
	draw_rect(Rect2(-16, -16, 672, 392), SKY)
	draw_rect(Rect2(-16, -16, 672, 84), SKY_DEEP)
	# 관중석 점묘 (상단 양옆, 제목 아래)
	for i in range(90):
		var cx: float = 18.0 + float((i * 67) % 604)
		var cy: float = 96.0 + float((i * 23) % 26)
		if cx > 210.0 and cx < 430.0:
			continue
		var cc: Color = [Color("#FFFFFF"), Color("#FFD166"), Color("#FF8FA3"), Color("#A5D8FF")][i % 4]
		cc.a = 0.55
		draw_rect(Rect2(cx, cy, 5.0, 5.0), cc)
	# 코트 바닥 (원근 사다리꼴 — 하단 y=246으로 메뉴 버튼 영역 y>=264와 완전 분리)
	var court_pts: PackedVector2Array = PackedVector2Array([
		Vector2(52, 176), Vector2(588, 176), Vector2(622, 246), Vector2(18, 246),
	])
	draw_colored_polygon(court_pts, COURT)
	draw_line(Vector2(52, 176), Vector2(588, 176), COURT_DARK, 4.0)
	# 우드 결
	for i in range(22):
		var gx: float = 40.0 + float((i * 83) % 560)
		var gy: float = 184.0 + float((i * 31) % 54)
		draw_rect(Rect2(gx, gy, 26.0, 1.8), Color(0.72, 0.46, 0.18, 0.35))
	# 코트 라인: 센터/어택 라인/사이드
	draw_line(Vector2(320, 176), Vector2(320, 246), Color.WHITE, 3.0)
	draw_line(Vector2(218, 176), Vector2(204, 246), Color(1, 1, 1, 0.75), 2.5)
	draw_line(Vector2(422, 176), Vector2(436, 246), Color(1, 1, 1, 0.75), 2.5)
	draw_line(Vector2(52, 176), Vector2(18, 246), Color.WHITE, 3.0)
	draw_line(Vector2(588, 176), Vector2(622, 246), Color.WHITE, 3.0)
	draw_line(Vector2(18, 246), Vector2(622, 246), Color.WHITE, 3.0)
	# 네트 뒷면 (선수 뒤에 깔리는 부분)
	_draw_net_mesh(0.35)


func _draw_net_mesh(alpha: float) -> void:
	var top_y: float = NET_TOP
	var bot_y: float = 176.0
	# 네트 상단 흰 테이프
	draw_rect(Rect2(NET_X - 3.0, top_y, 6.0, 7.0), Color(1, 1, 1, alpha + 0.35))
	# 격자
	for i in range(7):
		var gy: float = top_y + 9.0 + float(i) * 8.0
		draw_line(Vector2(NET_X - 3.0, gy), Vector2(NET_X + 3.0, gy), Color(1, 1, 1, alpha), 1.4)
	draw_line(Vector2(NET_X, top_y), Vector2(NET_X, bot_y), Color(1, 1, 1, alpha), 1.4)


func _draw_net_front() -> void:
	# 네트 기둥 + 안테나 (선수 앞)
	draw_rect(Rect2(NET_X - 2.5, NET_TOP - 4.0, 5.0, FLOOR_Y - NET_TOP + 12.0), NAVY)
	draw_rect(Rect2(NET_X - 1.5, NET_TOP - 20.0, 3.0, 18.0), Color("#FF3B30"))
	draw_rect(Rect2(NET_X - 1.5, NET_TOP - 13.0, 3.0, 5.0), Color.WHITE)
	_draw_net_mesh(0.85)


func _draw_player(idx: int) -> void:
	var p: Dictionary = _players[idx]
	var pos: Vector2 = p["pos"]
	var pose: String = _actor_pose(idx)
	var jump: float = _actor_jump(idx)
	var draw_pos: Vector2 = pos + Vector2(0, -jump)
	# 디그 슬라이딩 자국
	if pose == "dig":
		var dir_x: float = p["dir"]
		draw_line(pos - Vector2(dir_x * 26.0, 0), pos + Vector2(dir_x * 10.0, 0), Color(1, 1, 1, 0.6), 3.5)
	# 경기 화면과 동일한 바닥 그림자 (점프 시 축소)
	var shadow_scale: float = clampf(1.0 - jump * 0.012, 0.55, 1.0)
	var sw: float = 13.0 * float(p["scale"]) * shadow_scale
	draw_rect(Rect2(pos.x - sw * 0.5, pos.y - 1.0, sw, 3.0), Color(0, 0, 0, 0.28))
	draw_rect(Rect2(pos.x - sw * 0.33, pos.y - 1.5, sw * 0.66, 4.0), Color(0, 0, 0, 0.18))
	# 경기 화면과 동일한 sprite_frame 결정
	var sprite_frame: int = 0
	if str(p["role"]) == "L":
		sprite_frame = 3
	elif pose == "block":
		sprite_frame = 2
	elif pose == "receive" or pose == "dig":
		sprite_frame = 3
	elif int(p["team"]) == 1:
		sprite_frame = 2 if (str(p["role"]) == "MB" or str(p["role"]) == "OP") else (1 if int(p["hair_style"]) % 2 == 1 else 0)
	else:
		sprite_frame = 0 if (int(p["accessory"]) == 1 or int(p["hair_style"]) % 2 == 0) else 1
	CourtRendererScript.draw_sd_character_sprite(
		self, draw_pos,
		p["jersey"], p["shadow"], p["trim"], NAVY,
		p["skin"], p["hair"], float(p["dir"]), pose,
		float(p["scale"]), int(p["hair_style"]), int(p["accessory"]),
		_t + float(p["phase"]), false, sprite_frame, 1.0, p["vis"]
	)
	# 등번호 (유니폼 가슴 중앙 정밀 정렬: 1자리/2자리 모두 중앙 + 4방향 아웃라인)
	if _font == null:
		_font = get_theme_default_font()
	var s_val: float = float(p["scale"])
	var num_txt: String = str(int(p["num"]))
	var fsz: int = clampi(int(roundf(3.5 * s_val)), 7, 9)
	var tw: float = _font.get_string_size(num_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
	var chest_lift: float = (6.0 if pose == "spike" else 4.0) * s_val
	var num_pos: Vector2 = Vector2(
		roundf(draw_pos.x - tw * 0.5 + float(p["dir"]) * 0.6 * s_val),
		roundf(draw_pos.y - chest_lift + float(fsz) * 0.36)
	)
	for off_o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		draw_string(_font, num_pos + off_o, num_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.07, 0.10, 0.18, 0.85))
	draw_string(_font, num_pos, num_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color.WHITE)

func _draw_scoreboard() -> void:
	if _font == null:
		_font = get_theme_default_font()
	for team in range(2):
		var x: float = 22.0 if team == 0 else 556.0
		var pal_col: Color = _players[team * 6]["jersey"]
		draw_rect(Rect2(x, 100, 62, 30), Color(0.07, 0.10, 0.18, 0.82))
		draw_rect(Rect2(x, 100, 62, 5), pal_col)
		var label: String = "HOME" if team == 0 else "AWAY"
		draw_string(_font, Vector2(x + 6, 118), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.75))
		draw_string(_font, Vector2(x + 34, 126), str(_score[team]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)


func _draw_ball_with_trail() -> void:
	# 궤적 잔상
	for i in range(_ball_trail.size()):
		var tp: Vector2 = _ball_trail[i]
		var a: float = 0.20 - float(i) * 0.026
		if a <= 0.0:
			continue
		draw_circle(tp, 8.5 - float(i) * 0.9, Color(1, 1, 1, a))
	# 속도선 (빠른 구간)
	if _phase == "rally":
		var ev: Dictionary = _events[_event_idx]
		var vel: Vector2 = (ev["to"] as Vector2) - (ev["from"] as Vector2)
		if vel.length() > 150.0:
			var dir_v: Vector2 = vel.normalized()
			for i in range(3):
				var off: Vector2 = Vector2(-dir_v.y, dir_v.x) * (float(i) - 1.0) * 7.0
				draw_line(_ball_pos + off - dir_v * 30.0, _ball_pos + off - dir_v * 13.0, Color(1, 1, 1, 0.55), 2.4)
	_draw_pixel_volleyball(_ball_pos, 10.5, _t * 5.0)


func _draw_impact_text() -> void:
	if _impact_t <= 0.0 or _impact_text == "":
		return
	if _font == null:
		_font = get_theme_default_font()
	var u: float = 1.0 - _impact_t / 0.95
	var scale_pop: float = 1.0 + sin(minf(u * 3.0, 1.0) * PI) * 0.35
	var font_size: int = int(26.0 * scale_pop)
	var alpha: float = clampf(_impact_t / 0.35, 0.0, 1.0)
	var pos: Vector2 = _impact_pos + Vector2(0, -u * 18.0)
	var w: float = _font.get_string_size(_impact_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var col: Color = Color("#FFD166")
	col.a = alpha
	draw_string(_font, pos + Vector2(-w * 0.5 + 2.0, 2.0), _impact_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.07, 0.10, 0.18, alpha))
	draw_string(_font, pos + Vector2(-w * 0.5, 0.0), _impact_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
	# 임팩트 별
	for k in range(8):
		var ka: float = TAU * float(k) / 8.0 + u * 0.8
		var kd: Vector2 = Vector2(cos(ka), sin(ka))
		var c: Color = Color(1, 1, 1, alpha * 0.9)
		draw_line(pos + Vector2(0, -8) + kd * 16.0, pos + Vector2(0, -8) + kd * (24.0 + u * 14.0), c, 2.6)


func _draw_pixel_volleyball(center: Vector2, r: float, spin: float) -> void:
	# 정수 2px 격자 도트 배구공 (빈틈/서브픽셀 깨짐 방지)
	var step: float = 2.0
	var cx: float = floorf(center.x)
	var cy: float = floorf(center.y)
	var ri: int = int(ceilf(r))
	var cs: float = cos(spin)
	var sn: float = sin(spin)
	var y: float = -float(ri)
	while y <= float(ri):
		var x: float = -float(ri)
		while x <= float(ri):
			var px_c: float = x + step * 0.5
			var py_c: float = y + step * 0.5
			var dist: float = sqrt(px_c * px_c + py_c * py_c)
			if dist <= r + 0.6:
				var col: Color
				if dist > r - 1.9:
					col = NAVY
				else:
					var rx: float = (px_c * cs - py_c * sn) / maxf(1.0, r)
					var ry: float = (px_c * sn + py_c * cs) / maxf(1.0, r)
					var band: float = ry + rx * 0.45 + sin(rx * 2.6) * 0.16
					if absf(band + 0.30) < 0.08 or absf(band - 0.32) < 0.08:
						col = NAVY
					elif band < -0.30:
						col = Color("#2B4C9B")
					elif band > 0.32:
						col = CORAL
					else:
						col = Color.WHITE
				draw_rect(Rect2(cx + x, cy + y, step, step), col)
			x += step
		y += step
