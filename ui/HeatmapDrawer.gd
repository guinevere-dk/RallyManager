class_name HeatmapDrawer
extends Control

## 전력분석실 코트 히트맵 & 주 공격 코스 화살표 동적 드로잉 노드 (_draw() 기반)

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_bold: Font = ThemePreset.create_korean_font(true)
var _font_reg: Font = ThemePreset.create_korean_font(false)

var opponent_name: String = "상대 구단"
var weak_zones: Array[Dictionary] = []
var attack_vectors: Array[Dictionary] = []
var briefing_lines: Array[String] = []
var explain_banner: String = ""


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func set_opponent_club(opp_club: Dictionary) -> void:
	opponent_name = str(opp_club.get("name", "상대 구단"))
	weak_zones.clear()
	attack_vectors.clear()
	briefing_lines.clear()

	var players: Dictionary = opp_club.get("players", {}) as Dictionary
	var starters: Array = opp_club.get("starter_ids", []) as Array
	var libero_id: String = str(opp_club.get("libero_id", ""))

	# 1. 상대 후위 리시브 취약 구역 산출 (rcv 스탯이 낮은 후위/리시버 위치)
	var slot_coords: Array[Vector2] = [
		Vector2(0.76, 0.78), # 1번 자리 (우측 후위)
		Vector2(0.78, 0.50), # 6번 자리 (중앙 후위)
		Vector2(0.76, 0.22)  # 5번 자리 (좌측 후위)
	]
	var slot_indices: Array[int] = [0, 5, 4]
	var worst_rcv_name: String = "후위 수비수"
	var worst_rcv_val: int = 999

	for i in range(slot_indices.size()):
		var s_idx: int = slot_indices[i]
		if s_idx >= starters.size():
			continue
		var pid: String = str(starters[s_idx])
		var p: Dictionary = players.get(pid, {}) as Dictionary
		var pos_str: String = str(p.get("pos", "OH"))
		if pos_str == "MB" and libero_id != "" and players.has(libero_id):
			p = players.get(libero_id, {}) as Dictionary
		var rcv: int = int((p.get("stats", {}) as Dictionary).get("rcv", 70))
		var fail_rate: float = clampf(float(102 - rcv) / 100.0, 0.14, 0.52)
		if rcv < worst_rcv_val:
			worst_rcv_val = rcv
			worst_rcv_name = "%s(%s)" % [str(p.get("name", pid)), str(p.get("pos", "OH"))]
		if fail_rate >= 0.26 or i == 0:
			weak_zones.append({
				"nx": slot_coords[i].x,
				"ny": slot_coords[i].y,
				"fail_rate": fail_rate,
				"label": "%d%%" % roundi(fail_rate * 100.0)
			})

	# 2. 상대 전위 블로킹 약점 탐색
	var weak_blk_name: String = ""
	var min_blk: int = 999
	for f_idx in [1, 2, 3]:
		if f_idx >= starters.size():
			continue
		var pid: String = str(starters[f_idx])
		var p: Dictionary = players.get(pid, {}) as Dictionary
		var blk_v: int = int((p.get("stats", {}) as Dictionary).get("blk", 70))
		if blk_v < min_blk:
			min_blk = blk_v
			weak_blk_name = "%s(%s)" % [str(p.get("name", pid)), str(p.get("pos", "S"))]

	# 3. 주 공격 코스 화살표 생성 (상대 진영 우 -> 우리 진영 좌)
	var op_pwr: int = 75
	var oh_pwr: int = 75
	for sid_var in starters:
		var p: Dictionary = players.get(str(sid_var), {}) as Dictionary
		var pwr: int = int((p.get("stats", {}) as Dictionary).get("pwr", 70))
		if str(p.get("pos", "")) == "OP":
			op_pwr = pwr
		elif str(p.get("pos", "")) == "OH":
			oh_pwr = maxi(oh_pwr, pwr)

	var cross_ratio: float = 0.64 if op_pwr >= oh_pwr else 0.56
	var str_ratio: float = 1.0 - cross_ratio
	attack_vectors.append({
		"from": Vector2(0.58, 0.22),
		"to": Vector2(0.18, 0.78),
		"ratio": cross_ratio,
		"label": "OP 크로스 %d%%" % roundi(cross_ratio * 100.0),
		"color": Color("#F59E0B")
	})
	attack_vectors.append({
		"from": Vector2(0.58, 0.78),
		"to": Vector2(0.16, 0.76),
		"ratio": str_ratio,
		"label": "OH 직선 %d%%" % roundi(str_ratio * 100.0),
		"color": Color("#38BDF8")
	})

	briefing_lines.append("• 리시브 약점: %s (실패 위험 높음 → 목적타 서브 유효)" % worst_rcv_name)
	briefing_lines.append("• 전위 블록 구멍: %s (블로킹 %d → 스트레이트 공략 유리)" % [weak_blk_name, min_blk])
	briefing_lines.append("• 주 공격 패턴: OP 크로스(%d%%) 비중이 높아 좌측 후위 수비 대비 필요" % roundi(cross_ratio * 100.0))
	explain_banner = "왜 약한가: 후위 %s 리시브 %d → 목적타 서브 · 전위 %s(블록 %d) 공략" % [
		worst_rcv_name, worst_rcv_val, weak_blk_name, min_blk
	]

	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 10.0 or h <= 10.0:
		return

	# 패널 배경 (깔끔한 화이트 스튜디오 카드 + 브로드캐스트 상단 바)
	draw_rect(Rect2(0, 0, w, h), Color("#FFFFFF"))
	draw_rect(Rect2(0, 0, w, 24), Color("#0F1B30"))
	draw_rect(Rect2(0, 23, w, 2), Color("#06B6D4"))
	draw_rect(Rect2(0, 0, w, h), Color("#CBD5E1"), false, 1.0)

	draw_string(_font_bold, Vector2(10, 16), "전력 분석 히트맵 · %s" % opponent_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#FFFFFF"))

	# 코트 영역 (좌: 우리 수비 코트 / 우: 상대 리시브·공격 코트)
	var pad_x: float = 16.0
	var top_y: float = 34.0
	var court_w: float = w - pad_x * 2.0
	var court_h: float = h - 82.0
	var court_rect: Rect2 = Rect2(pad_x, top_y, court_w, court_h)

	# 화사한 코랄 에이프런 & 밝은 우드 코트 바닥
	draw_rect(Rect2(pad_x - 6, top_y - 6, court_w + 12, court_h + 12), Color("#E87A5D"))
	draw_rect(court_rect, Color("#E2A45E"))
	for i in range(6):
		if i % 2 == 1:
			draw_rect(Rect2(pad_x, top_y + court_h * float(i) / 6.0, court_w, court_h / 6.0), Color("#DA9952"))

	# 전위 어택존
	var net_x: float = pad_x + court_w * 0.5
	var atk_w: float = court_w * 0.17
	draw_rect(Rect2(net_x - atk_w, top_y, atk_w * 2.0, court_h), Color("#D28E47"))

	# 코트 라인
	draw_rect(court_rect, Color("#FFFDF7"), false, 2.0)
	draw_line(Vector2(net_x - atk_w, top_y), Vector2(net_x - atk_w, top_y + court_h), Color("#FFFDF7"), 1.5)
	draw_line(Vector2(net_x + atk_w, top_y), Vector2(net_x + atk_w, top_y + court_h), Color("#FFFDF7"), 1.5)
	draw_line(Vector2(net_x, top_y - 4), Vector2(net_x, top_y + court_h + 4), Color("#FFFDF7"), 3.0)

	draw_string(_font_bold, Vector2(pad_x + 6, top_y + 13), "OUR COURT", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#FFFDF7EE"))
	draw_string(_font_bold, Vector2(net_x + 8, top_y + 13), "OPPONENT", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#FFFDF7EE"))

	# 1. 상대 리시브 취약 구역 붉은 히트맵
	for wz in weak_zones:
		var pt: Vector2 = Vector2(
			pad_x + float(wz["nx"]) * court_w,
			top_y + float(wz["ny"]) * court_h
		)
		var r_base: float = 14.0 + float(wz["fail_rate"]) * 26.0
		draw_circle(pt, r_base, Color(0.94, 0.27, 0.27, 0.30))
		draw_circle(pt, r_base * 0.65, Color(0.94, 0.27, 0.27, 0.48))
		draw_arc(pt, r_base, 0.0, TAU, 20, Color("#DC2626"), 1.4)
		draw_string(_font_bold, pt + Vector2(-11, 4), str(wz["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#FFFFFF"))

	# 2. 주 공격 코스 화살표
	for vec in attack_vectors:
		var f_pt: Vector2 = Vector2(
			pad_x + float((vec["from"] as Vector2).x) * court_w,
			top_y + float((vec["from"] as Vector2).y) * court_h
		)
		var t_pt: Vector2 = Vector2(
			pad_x + float((vec["to"] as Vector2).x) * court_w,
			top_y + float((vec["to"] as Vector2).y) * court_h
		)
		var col: Color = vec["color"] as Color
		draw_line(f_pt, t_pt, col, 2.5)
		var dir: Vector2 = (t_pt - f_pt).normalized()
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		var arrow_poly: PackedVector2Array = PackedVector2Array([
			t_pt,
			t_pt - dir * 9.0 + perp * 4.5,
			t_pt - dir * 9.0 - perp * 4.5
		])
		draw_colored_polygon(arrow_poly, col)

		var mid_pt: Vector2 = f_pt.lerp(t_pt, 0.42)
		var lbl: String = str(vec["label"])
		var tw: float = _font_bold.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 8.0
		draw_rect(Rect2(mid_pt.x - tw * 0.5, mid_pt.y - 7, tw, 14), Color("#FFFDF7F5"))
		draw_rect(Rect2(mid_pt.x - tw * 0.5, mid_pt.y - 7, tw, 14), col, false, 1.5)
		draw_string(_font_bold, Vector2(mid_pt.x - tw * 0.5 + 4, mid_pt.y + 3), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1E293B"))

	# 설명 가능한 전술 1줄 배너 + 하단 범례 (두꺼운 좌측 보더 제거 -> 깔끔한 앰버 틴트 카드)
	if explain_banner != "":
		var ban_r: Rect2 = Rect2(pad_x - 2.0, h - 41.0, court_w + 4.0, 17.0)
		draw_rect(ban_r, Color("#FFFBEB"))
		draw_rect(ban_r, Color("#FCD34D"), false, 1.0)
		draw_string(_font_bold, Vector2(ban_r.position.x + 6.0, ban_r.position.y + 12.0), explain_banner, HORIZONTAL_ALIGNMENT_LEFT, int(ban_r.size.x - 10.0), 8, Color("#92400E"))

	draw_circle(Vector2(pad_x + 8, h - 13), 5.0, Color(0.94, 0.27, 0.27, 0.72))
	draw_string(_font_bold, Vector2(pad_x + 17, h - 9), "리시브 취약 구역(실패율)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#334155"))
	draw_line(Vector2(pad_x + 150, h - 13), Vector2(pad_x + 168, h - 13), Color("#F59E0B"), 2.5)
	draw_string(_font_bold, Vector2(pad_x + 173, h - 9), "주 공격 코스 화살표", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#334155"))
