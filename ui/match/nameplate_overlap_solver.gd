class_name NameplateOverlapSolver
extends RefCounted

## 3-2단계 코트 위 선수 이름표 겹침 회피 솔버
## - 평상시 이름표 알파 0.72 (경량 미니 Pill), 활성(공 터치/선택) 선수만 1.0 강조
## - Y축 오름차순 정렬 후 X축이 겹치는 이름표만 최소 간격으로 아래로 미세 이동

const MIN_VERTICAL_GAP: float = 2.0  # 640x360 기준 (1280x720 표시 4px)
const NORMAL_ALPHA: float = 0.72
const ACTIVE_ALPHA: float = 1.0


static func resolve_overlaps(plates: Array[Control], active_plate: Control = null) -> void:
	var visible_plates: Array[Control] = []
	for plate in plates:
		if is_instance_valid(plate) and plate.visible:
			var is_active: bool = (plate == active_plate)
			plate.modulate.a = ACTIVE_ALPHA if is_active else NORMAL_ALPHA
			plate.z_index = 20 if is_active else 10
			visible_plates.append(plate)

	visible_plates.sort_custom(func(a: Control, b: Control) -> bool:
		return a.position.y < b.position.y
	)

	for i in range(1, visible_plates.size()):
		var cur: Control = visible_plates[i]
		for j in range(i):
			var prev: Control = visible_plates[j]
			if _rects_overlap_x(prev.get_rect(), cur.get_rect()):
				var min_y: float = prev.position.y + prev.size.y + MIN_VERTICAL_GAP
				if cur.position.y < min_y:
					cur.position.y = min_y


## CourtRenderer._draw() 전용 경량 Dictionary 리스트 솔버
## 각 항목 형식: {"pid": String, "rect": Rect2, "team": String, "role": String, "text": String, "active": bool, "alpha": float}
static func resolve_rect_overlaps(items: Array[Dictionary], active_pid: String = "", selected_pid: String = "", clamp_min_y: float = 82.0, clamp_max_y: float = 280.0) -> void:
	for item in items:
		var pid: String = str(item.get("pid", ""))
		var is_act: bool = (pid != "" and (pid == active_pid or pid == selected_pid))
		item["active"] = is_act
		item["alpha"] = ACTIVE_ALPHA if is_act else NORMAL_ALPHA

	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra: Rect2 = a["rect"] as Rect2
		var rb: Rect2 = b["rect"] as Rect2
		if is_equal_approx(ra.position.y, rb.position.y):
			return ra.position.x < rb.position.x
		return ra.position.y < rb.position.y
	)

	for i in range(1, items.size()):
		var cur_r: Rect2 = items[i]["rect"] as Rect2
		for j in range(i):
			var prev_r: Rect2 = items[j]["rect"] as Rect2
			if _rects_overlap_x(prev_r, cur_r):
				var min_y: float = prev_r.position.y + prev_r.size.y + MIN_VERTICAL_GAP
				if cur_r.position.y < min_y and cur_r.position.y + cur_r.size.y + MIN_VERTICAL_GAP > prev_r.position.y:
					cur_r.position.y = minf(min_y, clamp_max_y - cur_r.size.y)
		cur_r.position.y = clampf(cur_r.position.y, clamp_min_y, clamp_max_y - cur_r.size.y)
		items[i]["rect"] = cur_r


static func _rects_overlap_x(a: Rect2, b: Rect2) -> bool:
	return a.position.x < (b.position.x + b.size.x) and (a.position.x + a.size.x) > b.position.x
