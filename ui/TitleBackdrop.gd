extends Control

## 로딩(main.gd)과 타이틀(TitleView) 공유 배경 캔버스.
## 애니메이션 2종: "spike"(기본 스파이크), "dig"(몸 던져 디그 -> 공이 화면 중앙에 박힘).
## "title": 잔잔한 디그 장면.
## 캐릭터/공은 셀 1.25px 고밀도 래스터(캡슐 SDF 샘플링)로 그려
## 큰 화면에서도 픽셀이 적나라하지 않게 디테일(머리결/번호/주름/얼굴/신발)을 넣는다.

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
const SKIN: Color = Color("#F9D7BA")
const HAIR: Color = Color("#5C3622")
const FLOOR_Y: float = 262.0
const CYCLE: float = 2.4
const CELL: float = 1.25


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func step_time(dt: float) -> void:
	_t += dt
	var cyc: int = int(_t / CYCLE)
	var u: float = fmod(_t, CYCLE) / CYCLE
	var hit_u: float = 0.42 if mode == "spike" else 0.40
	if mode != "title" and u >= hit_u and _hit_sfx_cycle != cyc:
		_hit_sfx_cycle = cyc
		if sfx_callback.is_valid():
			sfx_callback.call("spike" if mode == "spike" else "dig")
	queue_redraw()


func _process(delta: float) -> void:
	if mode == "title":
		_t += minf(delta, 0.05)
		queue_redraw()


func _eo(x: float) -> float:
	var c: float = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - c, 3.0)


func _seg(x: float, a: float, b: float) -> float:
	return clampf((x - a) / (b - a), 0.0, 1.0)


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
	for i in range(4):
		var cx: float = fmod(float(i * 173) + _t * 6.0, 720.0) - 40.0
		var cy: float = 34.0 + float((i * 37) % 70)
		var cc: Color = Color(1, 1, 1, 0.5)
		# 구름도 작은 셀로 계단지게
		for r in range(4):
			var w: float = 46.0 - absf(float(r) - 1.5) * 12.0
			draw_rect(Rect2(cx + (46.0 - w) * 0.5, cy + float(r) * 4.0, w, 4.0), cc)
	draw_rect(Rect2(-16, FLOOR_Y, 672, 114), COURT)
	draw_rect(Rect2(-16, FLOOR_Y, 672, 5), COURT_DARK)
	for i in range(5):
		var by: float = FLOOR_Y + 18.0 + float(i * 18)
		draw_rect(Rect2(-16, by, 672, 3), Color(COURT_DARK.r, COURT_DARK.g, COURT_DARK.b, 0.45))
	# 우드 결
	for i in range(26):
		var gx: float = float((i * 61) % 640)
		var gy: float = FLOOR_Y + 10.0 + float((i * 29) % 78)
		draw_rect(Rect2(gx, gy, 22.0 + float(i % 3) * 9.0, 1.6), Color(0.72, 0.46, 0.18, 0.35))
	draw_line(Vector2(30, FLOOR_Y + 34), Vector2(610, FLOOR_Y + 34), Color.WHITE, 3.0)
	draw_line(Vector2(120, 360), Vector2(196, FLOOR_Y + 34), Color.WHITE, 3.0)
	draw_line(Vector2(520, 360), Vector2(444, FLOOR_Y + 34), Color.WHITE, 3.0)
	draw_line(Vector2(320, FLOOR_Y + 34), Vector2(320, 360), Color(1, 1, 1, 0.7), 2.0)


# ---------- 고밀도 픽셀 캐릭터 ----------
# parts: [a:Vector2, b:Vector2, r:float, col:Color] 캡슐 목록 (뒤->앞 순서)
func _raster_parts(parts: Array, origin: Vector2) -> void:
	var mn: Vector2 = Vector2(1e9, 1e9)
	var mx: Vector2 = Vector2(-1e9, -1e9)
	for p in parts:
		var a: Vector2 = p[0]
		var b: Vector2 = p[1]
		var r: float = p[2]
		mn = mn.min(a - Vector2(r, r)).min(b - Vector2(r, r))
		mx = mx.max(a + Vector2(r, r)).max(b + Vector2(r, r))
	var y: float = floorf(mn.y / CELL) * CELL
	while y <= mx.y:
		var x: float = floorf(mn.x / CELL) * CELL
		while x <= mx.x:
			var pt: Vector2 = Vector2(x + CELL * 0.5, y + CELL * 0.5)
			var col: Color = Color(0, 0, 0, 0)
			for p in parts:
				var a: Vector2 = p[0]
				var b: Vector2 = p[1]
				var r: float = p[2]
				var ab: Vector2 = b - a
				var tt: float = 0.0
				if ab.length_squared() > 0.01:
					tt = clampf((pt - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
				var near: Vector2 = a + ab * tt
				var d: float = pt.distance_to(near)
				if d <= r:
					var base: Color = p[3]
					if d > r - 1.7:
						col = NAVY
					else:
						# 좌상단 광원 음영: 중심선 기준 좌우/상하
						var side: float = clampf((pt.x - near.x) / maxf(r, 1.0), -1.0, 1.0)
						var top: float = clampf((near.y - pt.y) / maxf(r, 1.0), -1.0, 1.0)
						var f: float = side * 0.10 - top * 0.07
						col = base.darkened(clampf(f, -0.16, 0.22)) if f > 0.0 else base.lightened(clampf(-f, 0.0, 0.16))
			if col.a > 0.0:
				draw_rect(Rect2(origin.x + x, origin.y + y, CELL, CELL), col)
			x += CELL
		y += CELL


func _px(origin: Vector2, lx: float, ly: float, w: float, h: float, col: Color) -> void:
	draw_rect(Rect2(origin.x + lx, origin.y + ly, w, h), col)


# 관절 좌표로 캐릭터 조립. o=발밑 원점, 좌표는 로컬(위쪽 음수)
func _character(o: Vector2, hip: Vector2, sho: Vector2, head: Vector2,
		hand_f: Vector2, hand_b: Vector2, knee_f: Vector2, foot_f: Vector2,
		knee_b: Vector2, foot_b: Vector2, pony_sway: float) -> void:
	# 그림자
	var sh: PackedVector2Array = PackedVector2Array()
	for i in range(24):
		var a: float = TAU * float(i) / 24.0
		sh.append(Vector2(o.x, FLOOR_Y + 30.0) + Vector2(cos(a) * 40.0, sin(a) * 7.5))
	draw_colored_polygon(sh, Color(0.35, 0.2, 0.05, 0.26))
	var jersey: Color = CORAL
	var parts: Array = []
	# 포니테일 (뒤)
	var pony_tip: Vector2 = head + Vector2(-34.0 + pony_sway, 6.0)
	parts.append([head + Vector2(-10, -12), head + Vector2(-26, -8 + pony_sway * 0.4), 8.5, HAIR])
	parts.append([head + Vector2(-24, -8 + pony_sway * 0.4), pony_tip, 6.0, HAIR])
	parts.append([pony_tip, pony_tip + Vector2(-8, 7), 3.6, HAIR])
	# 뒷팔/뒷다리
	parts.append([sho + Vector2(-3, 4), hand_b, 5.6, SKIN])
	parts.append([hip + Vector2(-3, 2), knee_b, 7.6, SKIN])
	parts.append([knee_b, foot_b, 6.0, SKIN])
	# 앞다리
	parts.append([hip + Vector2(4, 2), knee_f, 7.8, SKIN])
	parts.append([knee_f, foot_f, 6.2, SKIN])
	# 쇼츠
	parts.append([hip + Vector2(-4, -3), hip + Vector2(6, 5), 11.5, NAVY])
	# 몸통 유니폼
	parts.append([hip, sho, 14.5, jersey])
	parts.append([sho + Vector2(-2, -2), sho + Vector2(5, 3), 12.5, jersey])
	# 앞팔 (소매+피부)
	var elbow_f: Vector2 = sho.lerp(hand_f, 0.45) + Vector2(0, 5)
	parts.append([sho + Vector2(4, 2), elbow_f, 6.4, jersey.darkened(0.12)])
	parts.append([elbow_f, hand_f, 5.8, SKIN])
	parts.append([hand_f, hand_f + Vector2(3, 1), 5.2, SKIN])
	# 머리: 뒷머리 덩어리 -> 얼굴 -> 앞머리
	parts.append([head + Vector2(-3, -4), head + Vector2(-3, -4), 18.5, HAIR])
	parts.append([head + Vector2(2, 2), head + Vector2(2, 2), 15.5, SKIN])
	parts.append([head + Vector2(-13, -13), head + Vector2(11, -15), 8.0, HAIR])
	parts.append([head + Vector2(-15, -6), head + Vector2(-14, 10), 5.5, HAIR])
	_raster_parts(parts, o)
	# ---- 디테일 오버레이 ----
	# 머리결
	for i in range(5):
		var hx: float = head.x - 12.0 + float(i) * 5.5
		draw_line(o + Vector2(hx, head.y - 17.0), o + Vector2(hx + 3.0, head.y - 6.0), HAIR.lightened(0.28), 1.6)
	draw_line(o + head + Vector2(-24, -11), o + pony_tip + Vector2(2, -2), HAIR.lightened(0.25), 1.8)
	_px(o, head.x - 13.5, head.y - 14.5, 5.0, 3.2, Color("#FFD166")) # 헤어핀
	# 얼굴: 눈(하이라이트 포함)/입/볼터치
	for ex in [head.x + 1.0, head.x + 10.5]:
		_px(o, ex, head.y - 1.0, 3.0, 5.4, NAVY)
		_px(o, ex + 0.6, head.y - 0.2, 1.3, 1.6, Color.WHITE)
	_px(o, head.x + 5.0, head.y + 7.5, 4.6, 1.8, Color("#B8543F"))
	_px(o, head.x - 3.0, head.y + 5.0, 5.0, 2.6, Color(1, 0.62, 0.55, 0.55))
	_px(o, head.x + 12.5, head.y + 5.0, 4.4, 2.6, Color(1, 0.62, 0.55, 0.55))
	# 유니폼: 칼라/옆선/주름/번호 7
	var mid: Vector2 = hip.lerp(sho, 0.55)
	draw_line(o + sho + Vector2(-8, -6), o + sho + Vector2(9, -3), Color.WHITE, 2.6)
	for i in range(3):
		var wy: float = lerpf(sho.y + 8.0, hip.y - 6.0, float(i) / 2.0)
		draw_line(o + Vector2(mid.x - 9.0, wy), o + Vector2(mid.x - 2.0, wy + 3.0), jersey.darkened(0.30), 1.6)
	var num: Array = ["111", "001", "010", "010", "010"]
	for ry in range(5):
		for rx in range(3):
			if num[ry][rx] == "1":
				_px(o, mid.x + 2.0 + float(rx) * 2.6, mid.y - 8.0 + float(ry) * 2.6, 2.6, 2.6, Color.WHITE)
	# 무릎보호대 + 양말 + 신발(줄무늬)
	_px(o, knee_f.x - 5.5, knee_f.y - 3.0, 11.0, 6.5, NAVY)
	_px(o, foot_f.x - 4.0, foot_f.y - 7.0, 8.0, 4.0, Color.WHITE)
	_px(o, foot_b.x - 4.0, foot_b.y - 7.0, 8.0, 4.0, Color.WHITE)
	for f in [foot_f, foot_b]:
		_px(o, f.x - 6.0, f.y - 3.4, 15.0, 4.6, Color.WHITE)
		_px(o, f.x - 6.0, f.y + 0.4, 15.0, 2.2, CORAL)
		_px(o, f.x + 1.0, f.y - 3.4, 2.4, 4.6, NAVY)
		_px(o, f.x + 5.0, f.y - 3.4, 2.4, 4.6, NAVY)


func _draw_spike_scene() -> void:
	var u: float = fmod(_t, CYCLE) / CYCLE
	var o: Vector2 = Vector2(232, FLOOR_Y + 28)
	var jump: float = 0.0
	var crouch: float = 0.0
	var arm: float = 0.0 # 0=내림 1=타격
	if u < 0.30:
		crouch = sin(_seg(u, 0.0, 0.30) * PI) * 12.0
	elif u < 0.46:
		jump = _eo(_seg(u, 0.30, 0.46)) * 76.0
		arm = _eo(_seg(u, 0.36, 0.46))
	elif u < 0.74:
		jump = lerpf(76.0, 0.0, _eo(_seg(u, 0.46, 0.74)))
		arm = 1.0 - _seg(u, 0.52, 0.74) * 0.7
	var hip: Vector2 = Vector2(0, -52 + crouch - jump)
	var sho: Vector2 = Vector2(6, -84 + crouch * 0.8 - jump)
	var head: Vector2 = Vector2(10, -106 + crouch * 0.7 - jump)
	var hand_f: Vector2 = Vector2(30, -58 - jump).lerp(Vector2(46, -132 - jump), arm)
	var hand_b: Vector2 = Vector2(-26, -66 + crouch - jump * 0.9)
	var knee_f: Vector2 = Vector2(14, -26 + crouch * 0.4 - jump * 0.75)
	var foot_f: Vector2 = Vector2(10, -2 - jump * 0.55)
	var knee_b: Vector2 = Vector2(-14, -28 + crouch * 0.4 - jump * 0.8)
	var foot_b: Vector2 = Vector2(-18, -2 - jump * 0.45)
	_character(o, hip, sho, head, hand_f, hand_b, knee_f, foot_f, knee_b, foot_b, sin(_t * 7.0) * 3.0)

	var ball: Vector2
	var r: float = 18.0
	var contact: Vector2 = o + Vector2(52, -136 - 76)
	if u < 0.42:
		var tu: float = _eo(u / 0.42)
		ball = Vector2(lerpf(372.0, contact.x, tu), lerpf(96.0, contact.y, tu) - sin(tu * PI) * 30.0)
	elif u < 0.56:
		var su: float = _seg(u, 0.42, 0.56)
		ball = contact.lerp(Vector2(492, FLOOR_Y + 20), su * su)
		for k in range(1, 5):
			var pu: float = maxf(0.0, su - float(k) * 0.11)
			var pp: Vector2 = contact.lerp(Vector2(492, FLOOR_Y + 20), pu * pu)
			_draw_pixel_volleyball(pp, r * (1.0 - float(k) * 0.13), _t * 6.0, 0.30 - float(k) * 0.06)
		_draw_impact_star(contact, _seg(u, 0.42, 0.56))
	elif u < 0.84:
		var bu: float = _seg(u, 0.56, 0.84)
		ball = Vector2(lerpf(492.0, 548.0, bu), FLOOR_Y + 20.0 - sin(bu * PI) * 54.0)
		if bu < 0.25:
			_draw_impact_star(Vector2(492, FLOOR_Y + 22), bu / 0.25)
	else:
		ball = Vector2(548, FLOOR_Y + 20)
	_draw_pixel_volleyball(ball, r, _t * 6.0, 1.0)


func _draw_dig_scene() -> void:
	# 강타 -> 몸 완전히 던지는 다이빙 디그(수평 몸/한 손 뻗기/슬라이딩)
	# -> 공이 높이 튀어 화면 중앙에 박히고 링과 함께 머묾 (로딩 연출)
	var u: float = fmod(_t, CYCLE) / CYCLE
	var dive: float = _eo(_seg(u, 0.26, 0.40)) # 0=준비 1=수평 다이빙
	var recover: float = _seg(u, 0.88, 1.0)
	var d: float = dive * (1.0 - recover)
	var o: Vector2 = Vector2(196.0 + d * 58.0, FLOOR_Y + 28)
	# 슬라이딩 자국 + 속도선
	if d > 0.25:
		draw_rect(Rect2(178, FLOOR_Y + 31, d * 120.0, 4.5), Color(1, 1, 1, 0.55))
		draw_rect(Rect2(186, FLOOR_Y + 37, d * 92.0, 3.0), Color(1, 1, 1, 0.35))
		for i in range(4):
			var ly: float = FLOOR_Y - 34.0 + float(i * 13)
			draw_line(Vector2(150 - float(i * 9), ly), Vector2(150 + d * 74.0, ly), Color(1, 1, 1, 0.55), 2.6)
	# 준비 자세 -> 수평 다이빙 자세 보간
	var hip: Vector2 = Vector2(0, -50).lerp(Vector2(-6, -26), d)
	var sho: Vector2 = Vector2(8, -80).lerp(Vector2(34, -30), d)
	var head: Vector2 = Vector2(12, -102).lerp(Vector2(56, -38), d)
	var hand_f: Vector2 = Vector2(34, -46).lerp(Vector2(96, -18), d) # 한 손 쭉 뻗기
	var hand_b: Vector2 = Vector2(-24, -62).lerp(Vector2(30, -8), d)
	var knee_f: Vector2 = Vector2(16, -25).lerp(Vector2(-34, -18), d)
	var foot_f: Vector2 = Vector2(12, -2).lerp(Vector2(-66, -26), d)
	var knee_b: Vector2 = Vector2(-14, -27).lerp(Vector2(-38, -30), d)
	var foot_b: Vector2 = Vector2(-18, -2).lerp(Vector2(-74, -12), d)
	_character(o, hip, sho, head, hand_f, hand_b, knee_f, foot_f, knee_b, foot_b, -d * 8.0 + sin(_t * 8.0) * 2.0)

	var r: float = 18.0
	var hands: Vector2 = o + Vector2(100, -20)
	var center: Vector2 = Vector2(320, 138)
	var ball: Vector2
	if u < 0.40:
		var fu: float = u / 0.40
		ball = Vector2(572, 66).lerp(hands, fu * fu)
		for k in range(1, 5):
			var pu: float = maxf(0.0, fu - float(k) * 0.10)
			var pp: Vector2 = Vector2(572, 66).lerp(hands, pu * pu)
			_draw_pixel_volleyball(pp, r * (1.0 - float(k) * 0.13), -_t * 7.0, 0.30 - float(k) * 0.06)
	elif u < 0.62:
		# 디그 성공: 공이 높이 튀어 중앙으로
		var du: float = _seg(u, 0.40, 0.62)
		ball = hands.lerp(center, _eo(du))
		ball.y -= sin(du * PI) * 66.0
		if u < 0.52:
			_draw_impact_star(hands, _seg(u, 0.40, 0.52))
	else:
		# 중앙에 박힘: 살짝 눌렸다 자리잡고 링/균열과 함께 펄스
		var eu: float = _seg(u, 0.62, 0.72)
		var squash: float = sin(eu * PI) * 0.16
		ball = center + Vector2(0, sin(_t * 3.2) * 2.0)
		if eu < 1.0:
			_draw_impact_star(center, eu)
		# 박힌 자리 링 2겹 (로딩 펄스)
		for ring in range(2):
			var rp: float = fmod(_t * 0.55 + float(ring) * 0.5, 1.0)
			var rr: float = r + 6.0 + rp * 30.0
			draw_arc(ball, rr, 0.0, TAU, 48, Color(1, 1, 1, (1.0 - rp) * 0.65), 3.0)
		# 균열선
		for k in range(6):
			var ka: float = TAU * float(k) / 6.0 + 0.4
			var kd: Vector2 = Vector2(cos(ka), sin(ka))
			draw_line(ball + kd * (r + 2.0), ball + kd * (r + 11.0), Color(1, 1, 1, 0.8), 2.4)
		_draw_pixel_volleyball(ball, r * (1.0 + squash), -2.2, 1.0)
		return
	_draw_pixel_volleyball(ball, r, -_t * 7.0, 1.0)


func _draw_title_scene() -> void:
	var bob: float = sin(_t * 1.6) * 4.0
	var o: Vector2 = Vector2(150, FLOOR_Y + 28)
	_character(o, Vector2(-6, -26), Vector2(34, -30), Vector2(56, -38),
		Vector2(96, -18), Vector2(30, -8), Vector2(-34, -18), Vector2(-66, -26),
		Vector2(-38, -30), Vector2(-74, -12), sin(_t * 2.4) * 3.0)
	_draw_pixel_volleyball(Vector2(502, 168 + bob), 46.0, _t * 0.7, 1.0)


func _draw_impact_star(center: Vector2, u: float) -> void:
	if u < 0.0 or u > 1.0:
		return
	var a: float = 1.0 - u
	var sr: float = 12.0 + u * 36.0
	draw_circle(center, 8.0 * a, Color(1, 1, 1, a))
	for k in range(10):
		var ka: float = TAU * float(k) / 10.0
		var kd: Vector2 = Vector2(cos(ka), sin(ka))
		draw_line(center + kd * 5.0, center + kd * sr, Color("#FFD166", a), 3.2)


func _draw_pixel_volleyball(center: Vector2, r: float, spin: float, alpha: float) -> void:
	# 셀 1.0px 고밀도: 패널 곡선 3밴드 + 솔기 + 음영 + 하이라이트
	var step: float = 1.0 if r > 24.0 else 1.1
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
			if dist <= r + 0.8:
				var col: Color
				if dist > r - 1.8:
					col = NAVY
				else:
					var rx: float = (px_c * cs - py_c * sn) / maxf(1.0, r)
					var ry: float = (px_c * sn + py_c * cs) / maxf(1.0, r)
					var band: float = ry + rx * 0.45 + sin(rx * 2.6) * 0.16
					var band2: float = rx - ry * 0.35 + cos(ry * 2.2) * 0.10
					if absf(band + 0.30) < 0.045 or absf(band - 0.32) < 0.045 or absf(band2 + 0.55) < 0.04:
						col = NAVY
					elif band < -0.30:
						col = Color("#2B4C9B")
					elif band > 0.32:
						col = CORAL
					elif band2 < -0.55:
						col = Color("#2B4C9B")
					else:
						col = Color.WHITE
					# 구면 음영 + 하이라이트
					var shade: float = clampf((px_c / r) * 0.16 + (py_c / r) * 0.10, -0.18, 0.26)
					col = col.darkened(shade) if shade > 0.0 else col.lightened(-shade)
					if Vector2(px_c, py_c).distance_to(Vector2(-r * 0.38, -r * 0.42)) < r * 0.20:
						col = col.lightened(0.35)
				col.a = alpha
				draw_rect(Rect2(roundf(center.x + x), roundf(center.y + y), step, step), col)
			x += step
		y += step
