extends Control

## 로딩(main.gd)과 타이틀(TitleView)이 공유하는 배경 캔버스.
## 밝은 스카이 + 우드 코트 바닥 + 코랄/네이비 픽셀 테마를 한 곳에서 그려서
## 로딩 -> 타이틀 전환 때 배경이 그대로 이어지게 한다.
## mode: "spike" | "dig" (로딩 랜덤 애니메이션), "title" (잔잔한 디그 장면)

var mode: String = "title"
var sfx_callback: Callable = Callable()

var _t: float = 0.0
var _hit_sfx_cycle: int = -1

const SKY: Color = Color("#63C3ED")
const SKY_DEEP: Color = Color("#4FB2E4")
const COURT: Color = Color("#E8A85C")
const COURT_DARK: Color = Color("#D8943F")
const NAVY: Color = Color("#1B2A4A")
const CORAL: Color = Color("#FF6B5E")
const FLOOR_Y: float = 262.0
const CYCLE: float = 1.7


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func step_time(dt: float) -> void:
	_t += dt
	# 타격 순간 효과음 (사이클당 1회)
	var cyc: int = int(_t / CYCLE)
	var u: float = fmod(_t, CYCLE) / CYCLE
	var hit_u: float = 0.42 if mode == "spike" else 0.46
	if mode != "title" and u >= hit_u and _hit_sfx_cycle != cyc:
		_hit_sfx_cycle = cyc
		if sfx_callback.is_valid():
			sfx_callback.call("spike" if mode == "spike" else "dig")
	queue_redraw()


func _process(delta: float) -> void:
	# 타이틀 모드는 스스로 시간을 흘려 잔잔히 움직인다.
	# 로딩 모드는 main.gd가 step_time()으로 구동한다.
	if mode == "title":
		_t += minf(delta, 0.05)
		queue_redraw()


func _ease_out(x: float) -> float:
	var c: float = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - c, 3.0)


func _draw() -> void:
	_draw_sky_and_court()
	if mode == "spike":
		_draw_spike_scene()
	elif mode == "dig":
		_draw_dig_scene()
	else:
		_draw_title_scene()


func _draw_sky_and_court() -> void:
	draw_rect(Rect2(-16, -16, 672, 392), SKY)
	draw_rect(Rect2(-16, -16, 672, 90), SKY_DEEP)
	# 픽셀 구름 (느리게 흐름)
	for i in range(4):
		var cx: float = fmod(float(i * 173) + _t * 6.0, 720.0) - 40.0
		var cy: float = 34.0 + float((i * 37) % 70)
		var cc: Color = Color(1, 1, 1, 0.55)
		draw_rect(Rect2(cx, cy, 44, 10), cc)
		draw_rect(Rect2(cx + 8, cy - 7, 26, 8), cc)
	# 코트 바닥
	draw_rect(Rect2(-16, FLOOR_Y, 672, 114), COURT)
	draw_rect(Rect2(-16, FLOOR_Y, 672, 5), COURT_DARK)
	for i in range(5):
		var by: float = FLOOR_Y + 18.0 + float(i * 18)
		draw_rect(Rect2(-16, by, 672, 3), Color(COURT_DARK.r, COURT_DARK.g, COURT_DARK.b, 0.45))
	# 코트 라인 (원근)
	draw_line(Vector2(30, FLOOR_Y + 34), Vector2(610, FLOOR_Y + 34), Color.WHITE, 3.0)
	draw_line(Vector2(120, 360), Vector2(196, FLOOR_Y + 34), Color.WHITE, 3.0)
	draw_line(Vector2(520, 360), Vector2(444, FLOOR_Y + 34), Color.WHITE, 3.0)
	draw_line(Vector2(320, FLOOR_Y + 34), Vector2(320, 360), Color(1, 1, 1, 0.7), 2.0)


func _draw_character(pos: Vector2, pose: String, dir_x: float, coral_jersey: bool) -> void:
	# 그림자
	var sh: PackedVector2Array = PackedVector2Array()
	for i in range(20):
		var a: float = TAU * float(i) / 20.0
		sh.append(Vector2(pos.x, FLOOR_Y + 30.0) + Vector2(cos(a) * 34.0, sin(a) * 7.0))
	draw_colored_polygon(sh, Color(0.35, 0.2, 0.05, 0.28))
	var jersey: Color = CORAL if coral_jersey else Color("#2B4C9B")
	CourtRenderer.draw_sd_character_sprite(
		self, pos,
		jersey, jersey.darkened(0.28), Color.WHITE, NAVY,
		Color("#F9D7BA"), Color("#5C3622"), dir_x, pose, 3.4,
		7, 0, _t, false, -1, 1.0, {"face_type": 1, "hair_pin": true, "knee_pad": true}
	)


func _draw_spike_scene() -> void:
	# 토스된 공 -> 점프 스파이크 -> 코트에 꽂히고 튐 (루프)
	var u: float = fmod(_t, CYCLE) / CYCLE
	var foot: Vector2 = Vector2(238, FLOOR_Y + 28)
	var jump: float = 0.0
	var pose: String = "idle"
	if u < 0.30:
		pose = "receive"
	elif u < 0.46:
		pose = "spike"
		jump = _ease_out((u - 0.30) / 0.16) * 74.0
	elif u < 0.72:
		pose = "spike"
		jump = lerpf(74.0, 0.0, _ease_out((u - 0.46) / 0.26))
	_draw_character(foot + Vector2(0, -jump), pose, 1.0, true)

	var ball: Vector2
	var r: float = 17.0
	if u < 0.42:
		# 토스 궤적: 위에서 타점(캐릭터 손 위)으로
		var tu: float = _ease_out(u / 0.42)
		ball = Vector2(lerpf(356.0, 282.0, tu), lerpf(120.0, 128.0, tu) - sin(tu * PI) * 34.0)
	elif u < 0.58:
		# 스파이크: 우하단 코트로 직선 강타 + 잔상
		var su: float = (u - 0.42) / 0.16
		ball = Vector2(282, 128).lerp(Vector2(486, FLOOR_Y + 22), su * su)
		for k in range(1, 4):
			var pu: float = maxf(0.0, su - float(k) * 0.14)
			var pp: Vector2 = Vector2(282, 128).lerp(Vector2(486, FLOOR_Y + 22), pu * pu)
			draw_circle(pp, r * (1.0 - float(k) * 0.18), Color(1, 1, 1, 0.30 - float(k) * 0.08))
		_draw_impact_star(Vector2(282, 128), (u - 0.42) / 0.16)
	elif u < 0.86:
		# 바운드
		var bu: float = (u - 0.58) / 0.28
		ball = Vector2(lerpf(486.0, 540.0, bu), FLOOR_Y + 22.0 - sin(bu * PI) * 52.0)
	else:
		ball = Vector2(540, FLOOR_Y + 22)
	_draw_pixel_volleyball(ball, r, _t * 6.0)


func _draw_dig_scene() -> void:
	# 강타가 날아옴 -> 몸 던져 디그 -> 공이 위로 튀어오름 (루프)
	var u: float = fmod(_t, CYCLE) / CYCLE
	var slide: float = 0.0
	var pose: String = "receive"
	if u < 0.34:
		pose = "receive"
	elif u < 0.78:
		pose = "dig"
		slide = _ease_out(clampf((u - 0.34) / 0.14, 0.0, 1.0)) * 46.0
		# 슬라이드 자국 + 속도선
		if u > 0.40:
			draw_rect(Rect2(196, FLOOR_Y + 30, slide + 30.0, 4), Color(1, 1, 1, 0.5))
			for i in range(3):
				var ly: float = FLOOR_Y - 6.0 + float(i * 12)
				draw_line(Vector2(196 - float(i * 8), ly), Vector2(196 + slide * 0.7, ly), Color(1, 1, 1, 0.55), 2.5)
	else:
		pose = "receive"
		slide = lerpf(46.0, 0.0, _ease_out((u - 0.78) / 0.22))
	_draw_character(Vector2(238 + slide, FLOOR_Y + 28), pose, 1.0, true)

	var ball: Vector2
	var r: float = 17.0
	var hands: Vector2 = Vector2(238 + slide + 44.0, FLOOR_Y - 12.0)
	if u < 0.46:
		# 우상단에서 강하게 날아오는 공
		var fu: float = (u / 0.46)
		ball = Vector2(560, 84).lerp(Vector2(328, FLOOR_Y - 12), fu * fu)
		for k in range(1, 4):
			var pu: float = maxf(0.0, fu - float(k) * 0.12)
			var pp: Vector2 = Vector2(560, 84).lerp(Vector2(328, FLOOR_Y - 12), pu * pu)
			draw_circle(pp, r * (1.0 - float(k) * 0.18), Color(1, 1, 1, 0.30 - float(k) * 0.08))
	elif u < 0.92:
		# 디그 성공: 공이 포물선으로 튀어오름
		var du: float = (u - 0.46) / 0.46
		ball = Vector2(lerpf(hands.x, 392.0, du), hands.y - sin(du * PI) * 128.0)
		if u < 0.60:
			_draw_impact_star(hands, (u - 0.46) / 0.14)
	else:
		ball = Vector2(392, FLOOR_Y - 12)
	_draw_pixel_volleyball(ball, r, -_t * 5.0)


func _draw_title_scene() -> void:
	# Gemini 스플래시 구도: 왼쪽 디그 캐릭터 + 오른쪽 큰 공, 잔잔한 bob
	var bob: float = sin(_t * 1.6) * 4.0
	_draw_character(Vector2(150, FLOOR_Y + 28), "dig", 1.0, true)
	_draw_pixel_volleyball(Vector2(502, 168 + bob), 46.0, _t * 0.7)


func _draw_impact_star(center: Vector2, u: float) -> void:
	if u < 0.0 or u > 1.0:
		return
	var a: float = 1.0 - u
	var sr: float = 10.0 + u * 30.0
	draw_circle(center, 7.0 * a, Color(1, 1, 1, a))
	for k in range(8):
		var ka: float = TAU * float(k) / 8.0
		var kd: Vector2 = Vector2(cos(ka), sin(ka))
		draw_line(center + kd * 4.0, center + kd * sr, Color("#FFD166", a), 3.0)


func _draw_pixel_volleyball(center: Vector2, r: float, spin: float) -> void:
	# 아이콘과 같은 흰색/코랄/네이비 패널, 픽셀 격자 렌더링
	var step: float = 3.0 if r > 24.0 else 2.0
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
				if dist > r - maxf(1.6, step * 0.9):
					col = NAVY
				else:
					var rx: float = (px_c * cs - py_c * sn) / maxf(1.0, r)
					var ry: float = (px_c * sn + py_c * cs) / maxf(1.0, r)
					var band: float = ry + rx * 0.45 + sin(rx * 2.4) * 0.14
					if absf(band + 0.28) < 0.06 or absf(band - 0.30) < 0.06:
						col = NAVY
					elif band < -0.28:
						col = Color("#2B4C9B")
					elif band > 0.30:
						col = CORAL
					else:
						col = Color.WHITE
				draw_rect(Rect2(roundf(center.x + x), roundf(center.y + y), step, step), col)
			x += step
		y += step
