extends Control

## 로딩(main.gd)과 타이틀(TitleView) 공유 배경 캔버스.
## 애니메이션 2종: "spike"(기본 스파이크), "dig"(몸 던져 디그 -> 공이 화면 중앙에 박힘).
## "title": 같은 캐릭터/공이 정착하는 타이틀 장면 (로딩 끝 자세에서 이어짐).
## 캐릭터/공은 셀 1.25px 고밀도 래스터(캡슐 SDF 샘플링)로 그려
## 큰 화면에서도 픽셀이 적나라하지 않게 디테일(머리결/번호/주름/얼굴/신발)을 넣는다.

var mode: String = "title"
var sfx_callback: Callable = Callable()

var _t: float = 0.0
var _hit_sfx_cycle: int = -1
var _carry_mode: String = ""
var _carry_u: float = 0.0
var _settle: float = 1.0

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
		_settle = minf(1.0, _settle + delta / 0.95)
		queue_redraw()


## 로딩에서 넘어올 때: 같은 시간축/자세에서 타이틀 구도로 정착시킨다.
func begin_title(from_mode: String, from_time: float) -> void:
	mode = "title"
	_carry_mode = from_mode
	_t = from_time
	_carry_u = fmod(from_time, CYCLE) / CYCLE
	_settle = 0.0 if from_mode in ["spike", "dig"] else 1.0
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
# 스파이크/디그/타이틀 모두 이 한 캐릭터를 쓴다 (같은 디자인/셀 밀도/음영).
func _character(o: Vector2, hip: Vector2, sho: Vector2, head: Vector2,
		hand_f: Vector2, elbow_f: Vector2, hand_b: Vector2, elbow_b: Vector2,
		knee_f: Vector2, foot_f: Vector2, knee_b: Vector2, foot_b: Vector2,
		pony_sway: float, shadow_scale: float = 1.0) -> void:
	# 그림자 (점프 높이에 따라 작아지고 옅어짐)
	var sh: PackedVector2Array = PackedVector2Array()
	for i in range(24):
		var a: float = TAU * float(i) / 24.0
		sh.append(Vector2(o.x, FLOOR_Y + 30.0) + Vector2(cos(a) * 40.0 * shadow_scale, sin(a) * 7.5 * shadow_scale))
	draw_colored_polygon(sh, Color(0.35, 0.2, 0.05, 0.26 * shadow_scale))
	var jersey: Color = CORAL
	var parts: Array = []
	# 포니테일 (뒤)
	var pony_tip: Vector2 = head + Vector2(-34.0 + pony_sway, 6.0)
	parts.append([head + Vector2(-10, -12), head + Vector2(-26, -8 + pony_sway * 0.4), 8.5, HAIR])
	parts.append([head + Vector2(-24, -8 + pony_sway * 0.4), pony_tip, 6.0, HAIR])
	parts.append([pony_tip, pony_tip + Vector2(-8, 7), 3.6, HAIR])
	# 뒷팔 (소매+피부, 팔꿈치 포함) / 뒷다리
	parts.append([sho + Vector2(-3, 3), elbow_b, 6.2, jersey.darkened(0.18)])
	parts.append([elbow_b, hand_b, 5.6, SKIN])
	parts.append([hand_b, hand_b + Vector2(3, 1), 5.0, SKIN])
	parts.append([hip + Vector2(-3, 2), knee_b, 7.6, SKIN])
	parts.append([knee_b, foot_b, 6.0, SKIN])
	# 앞다리
	parts.append([hip + Vector2(4, 2), knee_f, 7.8, SKIN])
	parts.append([knee_f, foot_f, 6.2, SKIN])
	# 쇼츠 + 다리 밴드
	parts.append([hip + Vector2(-4, -3), hip + Vector2(6, 5), 11.5, NAVY])
	parts.append([hip.lerp(knee_f, 0.30), hip.lerp(knee_f, 0.42), 8.6, NAVY])
	parts.append([hip.lerp(knee_b, 0.30), hip.lerp(knee_b, 0.42), 8.4, NAVY])
	# 목 + 몸통 유니폼
	parts.append([sho + Vector2(2, -4), head + Vector2(0, 10), 6.0, SKIN])
	parts.append([hip, sho, 14.5, jersey])
	parts.append([sho + Vector2(-2, -2), sho + Vector2(5, 3), 12.5, jersey])
	# 앞팔 (소매+피부)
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
	_px(o, head.x - 8.0, head.y + 3.0, 3.4, 4.6, SKIN.darkened(0.08)) # 귀
	# 얼굴: 눈(하이라이트 포함)/입/볼터치
	for ex in [head.x + 1.0, head.x + 10.5]:
		_px(o, ex, head.y - 1.0, 3.0, 5.4, NAVY)
		_px(o, ex + 0.6, head.y - 0.2, 1.3, 1.6, Color.WHITE)
	_px(o, head.x + 5.0, head.y + 7.5, 4.6, 1.8, Color("#B8543F"))
	_px(o, head.x - 3.0, head.y + 5.0, 5.0, 2.6, Color(1, 0.62, 0.55, 0.55))
	_px(o, head.x + 12.5, head.y + 5.0, 4.4, 2.6, Color(1, 0.62, 0.55, 0.55))
	# 유니폼 디테일은 몸통 축 기준으로 배치 (다이빙/점프 자세에서도 따라감)
	var torso: Vector2 = (sho - hip).normalized()
	var perp: Vector2 = Vector2(-torso.y, torso.x)
	var mid: Vector2 = hip.lerp(sho, 0.55)
	draw_line(o + sho - perp * 9.0 - torso * 4.0, o + sho + perp * 10.0 - torso * 4.0, Color.WHITE, 2.6)
	for i in range(3):
		var wp: Vector2 = hip.lerp(sho, 0.30 + float(i) * 0.20)
		draw_line(o + wp - perp * 9.0, o + wp - perp * 2.0 + torso * 3.0, jersey.darkened(0.30), 1.6)
	var num: Array = ["111", "001", "010", "010", "010"]
	for ry in range(5):
		for rx in range(3):
			if num[ry][rx] == "1":
				var np: Vector2 = mid + perp * (2.0 + float(rx) * 2.6) + torso * (8.0 - float(ry) * 2.6)
				_px(o, np.x, np.y, 2.6, 2.6, Color.WHITE)
	# 무릎보호대 양쪽 + 양말 + 신발(줄무늬)
	_px(o, knee_f.x - 5.5, knee_f.y - 3.0, 11.0, 6.5, NAVY)
	_px(o, knee_b.x - 5.5, knee_b.y - 3.0, 11.0, 6.5, NAVY)
	_px(o, foot_f.x - 4.0, foot_f.y - 7.0, 8.0, 4.0, Color.WHITE)
	_px(o, foot_b.x - 4.0, foot_b.y - 7.0, 8.0, 4.0, Color.WHITE)
	for f in [foot_f, foot_b]:
		_px(o, f.x - 6.0, f.y - 3.4, 15.0, 4.6, Color.WHITE)
		_px(o, f.x - 6.0, f.y + 0.4, 15.0, 2.2, CORAL)
		_px(o, f.x + 1.0, f.y - 3.4, 2.4, 4.6, NAVY)
		_px(o, f.x + 5.0, f.y - 3.4, 2.4, 4.6, NAVY)


# ---------- 포즈 (스파이크/디그/타이틀 공유) ----------
func _mk_pose(o: Vector2, hip: Vector2, sho: Vector2, head: Vector2,
		hf: Vector2, ef: Vector2, hb: Vector2, eb: Vector2,
		kf: Vector2, ff: Vector2, kb: Vector2, fb: Vector2,
		pony: float, shadow: float = 1.0) -> Dictionary:
	return {"o": o, "hip": hip, "sho": sho, "head": head, "hf": hf, "ef": ef,
		"hb": hb, "eb": eb, "kf": kf, "ff": ff, "kb": kb, "fb": fb,
		"pony": pony, "shadow": shadow}


func _lerp_pose(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var out: Dictionary = {}
	for key in a.keys():
		if a[key] is Vector2:
			out[key] = (a[key] as Vector2).lerp(b[key] as Vector2, k)
		else:
			out[key] = lerpf(float(a[key]), float(b[key]), k)
	return out


func _draw_pose(p: Dictionary) -> void:
	_character(p["o"], p["hip"], p["sho"], p["head"], p["hf"], p["ef"],
		p["hb"], p["eb"], p["kf"], p["ff"], p["kb"], p["fb"],
		float(p["pony"]), float(p["shadow"]))


func _pose_ready(o: Vector2, bob: float = 0.0) -> Dictionary:
	return _mk_pose(o, Vector2(0, -50 + bob), Vector2(7, -82 + bob), Vector2(11, -104 + bob),
		Vector2(30, -52 + bob), Vector2(20, -66 + bob), Vector2(-25, -58 + bob), Vector2(-16, -70 + bob),
		Vector2(15, -25), Vector2(13, -2), Vector2(-14, -26), Vector2(-18, -2), sin(_t * 2.4) * 2.0)


func _pose_dig(d: float) -> Dictionary:
	# 준비 자세 -> 수평 다이빙 자세 보간 (디그/타이틀 정착 공용)
	var o: Vector2 = Vector2(196.0 + d * 58.0, FLOOR_Y + 28)
	return _mk_pose(o,
		Vector2(0, -50).lerp(Vector2(-6, -26), d),
		Vector2(8, -80).lerp(Vector2(34, -30), d),
		Vector2(12, -102).lerp(Vector2(56, -38), d),
		Vector2(34, -46).lerp(Vector2(96, -18), d),
		Vector2(24, -62).lerp(Vector2(66, -24), d),
		Vector2(-24, -62).lerp(Vector2(30, -8), d),
		Vector2(-14, -74).lerp(Vector2(6, -18), d),
		Vector2(16, -25).lerp(Vector2(-34, -18), d),
		Vector2(12, -2).lerp(Vector2(-66, -26), d),
		Vector2(-14, -27).lerp(Vector2(-38, -30), d),
		Vector2(-18, -2).lerp(Vector2(-74, -12), d),
		-d * 8.0 + sin(_t * 8.0) * 2.0)


func _pose_spike(u: float) -> Dictionary:
	# 디그와 같은 캐릭터로 다시 그린 스파이크:
	# 준비 -> 웅크림 -> 도움닫기 -> 점프(팔 뒤로 젖힘) -> 타격 -> 팔로스루 -> 착지 -> 회복
	var y: float = FLOOR_Y + 28
	var keys: Array = [
		[0.00, _mk_pose(Vector2(204, y), Vector2(0, -50), Vector2(7, -82), Vector2(11, -104),
			Vector2(30, -52), Vector2(20, -66), Vector2(-25, -58), Vector2(-16, -70),
			Vector2(15, -25), Vector2(13, -2), Vector2(-14, -26), Vector2(-18, -2), 0.0)],
		[0.18, _mk_pose(Vector2(212, y), Vector2(-3, -40), Vector2(10, -68), Vector2(15, -90),
			Vector2(28, -38), Vector2(16, -54), Vector2(-30, -44), Vector2(-18, -58),
			Vector2(20, -20), Vector2(14, -2), Vector2(-16, -20), Vector2(-20, -2), 2.0)],
		[0.30, _mk_pose(Vector2(226, y), Vector2(0, -54), Vector2(9, -86), Vector2(13, -108),
			Vector2(-24, -96), Vector2(-8, -92), Vector2(28, -64), Vector2(16, -76),
			Vector2(24, -28), Vector2(28, -6), Vector2(-18, -30), Vector2(-30, -14), -6.0, 0.9)],
		[0.38, _mk_pose(Vector2(234, y), Vector2(2, -122), Vector2(8, -154), Vector2(13, -176),
			Vector2(-18, -188), Vector2(2, -176), Vector2(34, -126), Vector2(20, -140),
			Vector2(18, -92), Vector2(8, -64), Vector2(-12, -96), Vector2(-28, -76), -10.0, 0.55)],
		[0.42, _mk_pose(Vector2(234, y), Vector2(4, -124), Vector2(12, -156), Vector2(17, -178),
			Vector2(52, -198), Vector2(34, -182), Vector2(30, -122), Vector2(18, -138),
			Vector2(20, -94), Vector2(12, -66), Vector2(-10, -98), Vector2(-24, -78), -8.0, 0.52)],
		[0.52, _mk_pose(Vector2(238, y), Vector2(6, -106), Vector2(16, -136), Vector2(22, -158),
			Vector2(48, -132), Vector2(36, -150), Vector2(24, -106), Vector2(14, -122),
			Vector2(22, -78), Vector2(16, -48), Vector2(-8, -82), Vector2(-22, -58), -4.0, 0.65)],
		[0.70, _mk_pose(Vector2(242, y), Vector2(2, -42), Vector2(12, -72), Vector2(17, -94),
			Vector2(38, -52), Vector2(26, -64), Vector2(-24, -50), Vector2(-14, -62),
			Vector2(20, -21), Vector2(16, -2), Vector2(-15, -21), Vector2(-19, -2), 3.0)],
		[0.86, _mk_pose(Vector2(232, y), Vector2(0, -50), Vector2(7, -82), Vector2(11, -104),
			Vector2(30, -52), Vector2(20, -66), Vector2(-25, -58), Vector2(-16, -70),
			Vector2(15, -25), Vector2(13, -2), Vector2(-14, -26), Vector2(-18, -2), 0.0)],
		[1.00, _mk_pose(Vector2(204, y), Vector2(0, -50), Vector2(7, -82), Vector2(11, -104),
			Vector2(30, -52), Vector2(20, -66), Vector2(-25, -58), Vector2(-16, -70),
			Vector2(15, -25), Vector2(13, -2), Vector2(-14, -26), Vector2(-18, -2), 0.0)],
	]
	for i in range(keys.size() - 1):
		var a_u: float = keys[i][0]
		var b_u: float = keys[i + 1][0]
		if u >= a_u and u <= b_u:
			var k: float = _seg(u, a_u, b_u)
			k = k * k * (3.0 - 2.0 * k)
			return _lerp_pose(keys[i][1], keys[i + 1][1], k)
	return keys[keys.size() - 1][1]


func _spike_contact() -> Vector2:
	return Vector2(234, FLOOR_Y + 28) + Vector2(60, -202)


func _spike_ball(u: float) -> Vector2:
	var contact: Vector2 = _spike_contact()
	if u < 0.42:
		var tu: float = _eo(u / 0.42)
		return Vector2(lerpf(372.0, contact.x, tu), lerpf(96.0, contact.y, tu) - sin(tu * PI) * 30.0)
	if u < 0.56:
		var su: float = _seg(u, 0.42, 0.56)
		return contact.lerp(Vector2(492, FLOOR_Y + 20), su * su)
	if u < 0.84:
		var bu: float = _seg(u, 0.56, 0.84)
		return Vector2(lerpf(492.0, 548.0, bu), FLOOR_Y + 20.0 - sin(bu * PI) * 54.0)
	return Vector2(548, FLOOR_Y + 20)


func _draw_spike_scene() -> void:
	var u: float = fmod(_t, CYCLE) / CYCLE
	# 도움닫기 속도선 / 착지 먼지 (디그의 속도선과 같은 언어)
	if u > 0.20 and u < 0.40:
		for i in range(3):
			var ly: float = FLOOR_Y - 30.0 + float(i * 16)
			draw_line(Vector2(150 - float(i * 10), ly), Vector2(150 + _seg(u, 0.20, 0.40) * 60.0, ly), Color(1, 1, 1, 0.5), 2.6)
	if u > 0.68 and u < 0.86:
		var du: float = _seg(u, 0.68, 0.86)
		for i in range(5):
			var dx: float = 242.0 + (float(i) - 2.0) * (10.0 + du * 16.0)
			draw_circle(Vector2(dx, FLOOR_Y + 30.0 - du * 6.0), 3.5 + du * 4.0, Color(1, 1, 1, (1.0 - du) * 0.5))
	_draw_pose(_pose_spike(u))

	var r: float = 18.0
	var contact: Vector2 = _spike_contact()
	var ball: Vector2 = _spike_ball(u)
	if u >= 0.42 and u < 0.56:
		var su: float = _seg(u, 0.42, 0.56)
		for k in range(1, 5):
			var pu: float = maxf(0.0, su - float(k) * 0.11)
			_draw_pixel_volleyball(_spike_ball(0.42 + pu * 0.14), r * (1.0 - float(k) * 0.13), _t * 6.0, 0.30 - float(k) * 0.06)
		_draw_impact_star(contact, su)
	elif u >= 0.56 and u < 0.63:
		_draw_impact_star(Vector2(492, FLOOR_Y + 22), _seg(u, 0.56, 0.63))
	_draw_pixel_volleyball(ball, r, _t * 6.0, 1.0)


func _draw_dig_scene() -> void:
	# 강타 -> 몸 완전히 던지는 다이빙 디그(수평 몸/한 손 뻗기/슬라이딩)
	# -> 공이 높이 튀어 화면 중앙에 박히고 링과 함께 머묾 (로딩 연출)
	var u: float = fmod(_t, CYCLE) / CYCLE
	var dive: float = _eo(_seg(u, 0.26, 0.40)) # 0=준비 1=수평 다이빙
	var recover: float = _seg(u, 0.88, 1.0)
	var d: float = dive * (1.0 - recover)
	var o: Vector2 = Vector2(196.0 + d * 58.0, FLOOR_Y + 28) # 슬라이딩 자국 기준점
	# 슬라이딩 자국 + 속도선
	if d > 0.25:
		draw_rect(Rect2(178, FLOOR_Y + 31, d * 120.0, 4.5), Color(1, 1, 1, 0.55))
		draw_rect(Rect2(186, FLOOR_Y + 37, d * 92.0, 3.0), Color(1, 1, 1, 0.35))
		for i in range(4):
			var ly: float = FLOOR_Y - 34.0 + float(i * 13)
			draw_line(Vector2(150 - float(i * 9), ly), Vector2(150 + d * 74.0, ly), Color(1, 1, 1, 0.55), 2.6)
	_draw_pose(_pose_dig(d))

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


func _dig_ball(u: float) -> Vector2:
	var hands: Vector2 = Vector2(254.0, FLOOR_Y + 28) + Vector2(100, -20)
	if u < 0.40:
		var fu: float = u / 0.40
		return Vector2(572, 66).lerp(hands, fu * fu)
	if u < 0.62:
		var du: float = _seg(u, 0.40, 0.62)
		var b: Vector2 = hands.lerp(Vector2(320, 138), _eo(du))
		b.y -= sin(du * PI) * 66.0
		return b
	return Vector2(320, 138)


func _draw_title_scene() -> void:
	# 로딩 끝 장면에서 같은 캐릭터/공이 타이틀 구도로 정착한다.
	# 정착 후: 왼쪽 준비 자세 캐릭터(잔잔한 바운스) + 오른쪽 박힌 공(펄스 링).
	var k: float = _settle * _settle * (3.0 - 2.0 * _settle)
	var bob: float = sin(_t * 1.6) * 3.0
	var title_pose: Dictionary = _pose_ready(Vector2(148, FLOOR_Y + 28), bob)
	# 한 손을 살짝 들어 인사하는 타이틀 포즈
	title_pose["hf"] = Vector2(34, -118 + bob + sin(_t * 2.6) * 4.0)
	title_pose["ef"] = Vector2(24, -96 + bob)
	var title_ball: Vector2 = Vector2(502, 172 + bob)
	var pose: Dictionary = title_pose
	var ball: Vector2 = title_ball
	var ball_r: float = 34.0
	if k < 1.0 and _carry_mode == "spike":
		pose = _lerp_pose(_pose_spike(_carry_u), title_pose, k)
		ball = _spike_ball(_carry_u).lerp(title_ball, k)
		ball_r = lerpf(18.0, 34.0, k)
	elif k < 1.0 and _carry_mode == "dig":
		var d0: float = _eo(_seg(_carry_u, 0.26, 0.40)) * (1.0 - _seg(_carry_u, 0.88, 1.0))
		pose = _lerp_pose(_pose_dig(d0), title_pose, k)
		ball = _dig_ball(_carry_u).lerp(title_ball, k)
		ball_r = lerpf(18.0, 34.0, k)
	_draw_pose(pose)
	# 박힌 공의 펄스 링/균열 (디그 로딩과 같은 연출 언어, 정착할수록 또렷해짐)
	for ring in range(2):
		var rp: float = fmod(_t * 0.55 + float(ring) * 0.5, 1.0)
		var rr: float = ball_r + 6.0 + rp * 26.0
		draw_arc(ball, rr, 0.0, TAU, 48, Color(1, 1, 1, (1.0 - rp) * 0.55 * k), 3.0)
	for kk in range(6):
		var ka: float = TAU * float(kk) / 6.0 + 0.4
		var kd: Vector2 = Vector2(cos(ka), sin(ka))
		draw_line(ball + kd * (ball_r + 2.0), ball + kd * (ball_r + 10.0), Color(1, 1, 1, 0.7 * k), 2.4)
	_draw_pixel_volleyball(ball, ball_r, _t * 0.7, 1.0)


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
