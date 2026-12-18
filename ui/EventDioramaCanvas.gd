class_name EventDioramaCanvas
extends Control

## 주간·경기후 팀 이벤트 상황별 2D 픽셀 디오라마 애니메이션 캔버스 (640x360 도트 감성)

var _event_id: String = ""
var _t: float = 0.0
var _team_col: Color = Color("#2563EB")
var _actors: Array[Dictionary] = []
var _font_bold: Font = ThemePreset.create_korean_font(true)


func _init(min_h: float = 82.0) -> void:
	custom_minimum_size = Vector2(0.0, min_h)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true


func configure(evt: Dictionary, state: Dictionary) -> void:
	_event_id = str(evt.get("id", ""))
	_t = 0.0
	_actors.clear()

	var vis_team: Dictionary = ThemePreset.resolve_club_visual(state, "home")
	_team_col = vis_team.get("primary", Color("#2563EB")) as Color

	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var starters: Array = roster.get("starter_ids", []) as Array

	var setter_p: Dictionary = _find_player_by_pos(players, starters, ["S"])
	var mb_p: Dictionary = _find_player_by_pos(players, starters, ["MB"])
	var ace_p: Dictionary = _find_player_by_pos(players, starters, ["OP", "OH"])
	var vet_p: Dictionary = _find_oldest_player(players, starters)
	var young_p: Dictionary = _find_youngest_player(players, starters, str(vet_p.get("id", "")))

	if _event_id == "evt_setter_mb_friction":
		_actors = [setter_p, mb_p]
	elif _event_id == "evt_ace_ankle_sprain":
		_actors = [ace_p]
	elif _event_id == "evt_veteran_video_meeting":
		_actors = [vet_p, young_p, setter_p]
	elif _event_id == "evt_road_trip_fatigue":
		_actors = [ace_p, setter_p, mb_p]
	elif _event_id == "evt_postseason_media_pressure":
		_actors = [ace_p]
	else:
		_actors = [ace_p, setter_p]

	queue_redraw()


func _find_player_by_pos(players: Dictionary, starters: Array, positions: Array[String]) -> Dictionary:
	for sid_var in starters:
		var sid: String = str(sid_var)
		var p: Dictionary = players.get(sid, {}) as Dictionary
		if not p.is_empty() and positions.has(str(p.get("pos", ""))):
			return p
	for pid_var in players.keys():
		var p2: Dictionary = players[pid_var] as Dictionary
		if positions.has(str(p2.get("pos", ""))):
			return p2
	for sid_var2 in starters:
		var p3: Dictionary = players.get(str(sid_var2), {}) as Dictionary
		if not p3.is_empty():
			return p3
	return {}


func _find_oldest_player(players: Dictionary, starters: Array) -> Dictionary:
	var best: Dictionary = {}
	var best_age: int = -1
	for sid_var in starters:
		var p: Dictionary = players.get(str(sid_var), {}) as Dictionary
		if int(p.get("age", 20)) > best_age:
			best_age = int(p.get("age", 20))
			best = p
	return best


func _find_youngest_player(players: Dictionary, starters: Array, exclude_id: String) -> Dictionary:
	var best: Dictionary = {}
	var best_age: int = 999
	for sid_var in starters:
		var sid: String = str(sid_var)
		if sid == exclude_id:
			continue
		var p: Dictionary = players.get(sid, {}) as Dictionary
		if not p.is_empty() and int(p.get("age", 25)) < best_age:
			best_age = int(p.get("age", 25))
			best = p
	return best


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	queue_redraw()


func _draw_actor(p: Dictionary, pos: Vector2, dir_x: float, pose: String, scale_v: float, override_col: Color = Color(0, 0, 0, 0), anim_off: float = 0.0) -> void:
	var vis: Dictionary = CourtRenderer.resolve_player_visual(p) if not p.is_empty() else {}
	var jersey: Color = override_col if override_col.a > 0.1 else _team_col
	var skin_c: Color = vis.get("skin_col", Color("#F6C9A5")) as Color
	var hair_c: Color = vis.get("hair_col", Color("#1E2430")) as Color
	var hair_s: int = int(vis.get("hair_style", 1))
	var acc_s: int = int(vis.get("accessory", 0))
	CourtRenderer.draw_sd_character_sprite(
		self, pos, jersey, jersey.darkened(0.28), Color("#FFFDF7"),
		Color("#1E1624"), skin_c, hair_c, dir_x, pose, scale_v,
		hair_s, acc_s, _t + anim_off, true, -1, 1.0, vis
	)


func _draw_volleyball(pos: Vector2, r: float = 5.5) -> void:
	draw_circle(pos, r + 1.2, Color("#0F172A"))
	draw_circle(pos, r, Color("#FFFFFF"))
	draw_rect(Rect2(pos.x - r * 0.65, pos.y - r * 0.45, r * 0.65, r * 0.9), Color("#2563EB"))
	draw_rect(Rect2(pos.x, pos.y - r * 0.25, r * 0.65, r * 0.7), Color("#FACC15"))


func _draw_mini_bubble(anchor: Vector2, txt: String, accent: Color) -> void:
	var sz: Vector2 = _font_bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
	var pw: float = maxf(20.0, sz.x + 10.0)
	var ph: float = 14.0
	var rx: float = clampf(anchor.x - pw * 0.5, 4.0, maxf(4.0, size.x - pw - 4.0))
	var ry: float = maxf(4.0, anchor.y - ph)
	draw_rect(Rect2(rx, ry, pw, ph), Color("#FFFDF7"))
	draw_rect(Rect2(rx, ry, 2.5, ph), accent)
	draw_rect(Rect2(rx, ry, pw, ph), Color("#0F172A"), false, 1.0)
	draw_string(_font_bold, Vector2(rx + 5.0, ry + 10.5), txt, HORIZONTAL_ALIGNMENT_LEFT, pw - 6.0, 8, Color("#0F172A"))


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 8.0 or h <= 8.0:
		return

	if _event_id == "evt_setter_mb_friction":
		_draw_scene_friction(w, h)
	elif _event_id == "evt_ace_ankle_sprain":
		_draw_scene_injury(w, h)
	elif _event_id == "evt_road_trip_fatigue":
		_draw_scene_fatigue(w, h)
	elif _event_id == "evt_rival_trash_talk":
		_draw_scene_rival_talk(w, h)
	elif _event_id == "evt_veteran_video_meeting":
		_draw_scene_video_meeting(w, h)
	elif _event_id == "evt_postseason_media_pressure":
		_draw_scene_media_pressure(w, h)
	else:
		_draw_scene_default(w, h)

	draw_rect(Rect2(0.0, 0.0, w, h), Color("#0F172A"), false, 1.5)


func _draw_gym_backdrop(w: float, h: float) -> void:
	var floor_y: float = roundf(h * 0.56)
	draw_rect(Rect2(0.0, 0.0, w, floor_y), Color("#1E293B"))
	draw_rect(Rect2(0.0, floor_y - 10.0, w, 10.0), Color("#334155"))
	for wx in range(18, int(w), 48):
		draw_rect(Rect2(float(wx), 8.0, 26.0, 14.0), Color("#38BDF822"))
		draw_rect(Rect2(float(wx), 8.0, 26.0, 14.0), Color("#64748B55"), false, 1.0)
	draw_rect(Rect2(0.0, floor_y, w, h - floor_y), Color("#DF9E57"))
	draw_rect(Rect2(0.0, floor_y + 12.0, w, 10.0), Color("#D28E47"))
	draw_line(Vector2(0.0, floor_y), Vector2(w, floor_y), Color("#FFFDF7"), 1.5)


func _draw_scene_friction(w: float, h: float) -> void:
	_draw_gym_backdrop(w, h)
	var cx: float = roundf(w * 0.5)
	var foot_y: float = h - 10.0
	# 네트 기둥
	draw_line(Vector2(cx, 12.0), Vector2(cx, h - 22.0), Color("#FFFFFF88"), 1.5)
	for ny in range(16, int(h) - 24, 6):
		draw_line(Vector2(cx - 18.0, float(ny)), Vector2(cx + 18.0, float(ny)), Color("#FFFFFF33"), 1.0)

	var p_s: Dictionary = _actors[0] if _actors.size() > 0 else {}
	var p_m: Dictionary = _actors[1] if _actors.size() > 1 else {}
	var shake: float = sin(_t * 14.0) * 1.4
	var hop_s: float = -absf(sin(_t * 5.0)) * 3.0
	var hop_m: float = -absf(sin(_t * 5.0 + 1.4)) * 3.0

	_draw_actor(p_s, Vector2(cx - 56.0 + shake, foot_y + hop_s), 1.0, "set", 1.75, Color(0, 0, 0, 0), 0.0)
	_draw_actor(p_m, Vector2(cx + 56.0 - shake, foot_y + hop_m), -1.0, "block", 1.75, Color(0, 0, 0, 0), 0.7)

	# 엇나간 토스 배구공 궤적
	var cycle: float = fmod(_t * 0.9, 1.0)
	var bx: float = lerpf(cx - 42.0, cx + 96.0, cycle)
	var by: float = lerpf(foot_y - 26.0, foot_y - 4.0, cycle) - sin(cycle * PI) * 26.0
	_draw_volleyball(Vector2(bx, by), 4.8)

	# 언쟁 말풍선 번갈아 점멸
	if int(_t * 2.2) % 2 == 0:
		_draw_mini_bubble(Vector2(cx - 56.0, foot_y - 42.0), "타이밍 빨라!", Color("#EF4444"))
		_draw_mini_bubble(Vector2(cx + 56.0, foot_y - 42.0), "?!", Color("#F59E0B"))
	else:
		_draw_mini_bubble(Vector2(cx - 56.0, foot_y - 42.0), "!!", Color("#F59E0B"))
		_draw_mini_bubble(Vector2(cx + 56.0, foot_y - 42.0), "토스가 낮아!", Color("#EF4444"))


func _draw_scene_injury(w: float, h: float) -> void:
	_draw_gym_backdrop(w, h)
	var cx: float = roundf(w * 0.5)
	var foot_y: float = h - 10.0

	# 파란 트레이닝 매트 + 구급상자
	draw_rect(Rect2(cx - 72.0, foot_y - 8.0, 144.0, 11.0), Color("#1D4ED8"))
	draw_rect(Rect2(cx - 72.0, foot_y - 8.0, 144.0, 11.0), Color("#0F172A"), false, 1.0)
	draw_rect(Rect2(cx + 42.0, foot_y - 19.0, 18.0, 13.0), Color("#F8FAFC"))
	draw_rect(Rect2(cx + 42.0, foot_y - 19.0, 18.0, 13.0), Color("#0F172A"), false, 1.0)
	draw_rect(Rect2(cx + 49.0, foot_y - 16.0, 4.0, 8.0), Color("#EF4444"))
	draw_rect(Rect2(cx + 47.0, foot_y - 14.0, 8.0, 4.0), Color("#EF4444"))

	# 에이스(발목 아이싱) + 팀 트레이너
	var ace: Dictionary = _actors[0] if _actors.size() > 0 else {}
	_draw_actor(ace, Vector2(cx - 26.0, foot_y), 1.0, "receive", 1.80, Color(0, 0, 0, 0), 0.0)
	# 팀 트레이너
	CourtRenderer.draw_sd_character_sprite(
		self, Vector2(cx + 18.0, foot_y), Color("#0F766E"), Color("#115E59"), Color("#FFFFFF"),
		Color("#1E1624"), Color("#F6C9A5"), Color("#334155"), -1.0, "idle", 1.72, 2, 2, _t, true
	)

	# 발목 아이싱 얼음팩 깜빡임 + 경고 아이콘
	var pulse: float = 0.55 + 0.45 * sin(_t * 6.5)
	draw_circle(Vector2(cx - 22.0, foot_y - 3.0), 6.0 + pulse * 2.0, Color(0.22, 0.74, 0.97, 0.35 * pulse))
	draw_rect(Rect2(cx - 26.0, foot_y - 6.0, 7.0, 5.0), Color("#E0F2FE"))
	draw_rect(Rect2(cx - 26.0, foot_y - 6.0, 7.0, 5.0), Color("#0284C7"), false, 1.0)
	_draw_mini_bubble(Vector2(cx - 26.0, foot_y - 42.0), "발목 아이싱 중", Color("#EF4444"))


func _draw_scene_fatigue(w: float, h: float) -> void:
	_draw_gym_backdrop(w, h)
	var foot_y: float = h - 10.0
	# 벤치 의자
	draw_rect(Rect2(28.0, foot_y - 16.0, w - 56.0, 8.0), Color("#475569"))
	draw_rect(Rect2(28.0, foot_y - 16.0, w - 56.0, 8.0), Color("#0F172A"), false, 1.0)

	var xs: Array[float] = [w * 0.25, w * 0.50, w * 0.75]
	for i in range(3):
		var p: Dictionary = _actors[i] if i < _actors.size() else {}
		var breath: float = sin(_t * 2.4 + float(i) * 1.1) * 1.5
		_draw_actor(p, Vector2(xs[i], foot_y + breath), 1.0 if i < 2 else -1.0, "receive", 1.68, Color(0, 0, 0, 0), float(i) * 0.4)
		# 떨어지는 땀방울 픽셀
		var drop_u: float = fmod(_t * 1.4 + float(i) * 0.33, 1.0)
		var dx: float = xs[i] + 13.0
		var dy: float = foot_y - 36.0 + drop_u * 14.0
		draw_rect(Rect2(dx, dy, 2.5, 4.0), Color(0.22, 0.74, 0.97, 1.0 - drop_u))
		# 피로 배터리 바
		draw_rect(Rect2(xs[i] - 11.0, foot_y - 46.0, 22.0, 5.0), Color("#0F172A"))
		draw_rect(Rect2(xs[i] - 10.0, foot_y - 45.0, 7.0, 3.0), Color("#EF4444"))


func _draw_scene_rival_talk(w: float, h: float) -> void:
	var cx: float = roundf(w * 0.5)
	draw_rect(Rect2(0.0, 0.0, w, h), Color("#18181B"))
	# 라이벌 팀 스폰서 월
	for gx in range(10, int(w) - 10, 56):
		for gy in range(8, int(h) - 24, 22):
			draw_rect(Rect2(float(gx), float(gy), 48.0, 16.0), Color("#3F1220"))
			draw_rect(Rect2(float(gx), float(gy), 48.0, 16.0), Color("#9F1239"), false, 1.0)

	var foot_y: float = h - 10.0
	var bob: float = -absf(sin(_t * 4.5)) * 2.0
	# 도발하는 라이벌 감독
	CourtRenderer.draw_sd_character_sprite(
		self, Vector2(cx - 28.0, foot_y + bob), Color("#E11D48"), Color("#881337"), Color("#FACC15"),
		Color("#1E1624"), Color("#EAB38A"), Color("#451A03"), 1.0, "block", 1.85, 1, 0, _t, true
	)
	# 방송 마이크 스탠드
	draw_line(Vector2(cx + 8.0, foot_y), Vector2(cx + 8.0, foot_y - 24.0), Color("#94A3B8"), 2.0)
	draw_rect(Rect2(cx + 5.0, foot_y - 28.0, 6.0, 5.0), Color("#F8FAFC"))

	# 카메라 플래시 반짝임
	var fl_a: float = maxf(0.0, sin(_t * 7.5))
	if fl_a > 0.72:
		var fx: float = cx + 68.0
		var fy: float = 28.0
		draw_rect(Rect2(fx - 6.0, fy - 1.0, 12.0, 2.0), Color(1.0, 0.98, 0.85, fl_a))
		draw_rect(Rect2(fx - 1.0, fy - 6.0, 2.0, 12.0), Color(1.0, 0.98, 0.85, fl_a))

	var msg: String = "우리 블로킹 못 뚫어!" if (int(_t * 0.7) % 2 == 0) else "이번 라운드는 완승!"
	_draw_mini_bubble(Vector2(cx + 42.0, foot_y - 44.0), msg, Color("#E11D48"))


func _draw_scene_video_meeting(w: float, h: float) -> void:
	draw_rect(Rect2(0.0, 0.0, w, h), Color("#1E293B"))
	var floor_y: float = roundf(h * 0.68)
	draw_rect(Rect2(0.0, floor_y, w, h - floor_y), Color("#334155"))

	# 전술 화이트보드 (좌측)
	var bx: float = 22.0
	var by: float = 10.0
	var bw: float = 92.0
	var bh: float = 42.0
	draw_rect(Rect2(bx, by, bw, bh), Color("#F8FAFC"))
	draw_rect(Rect2(bx, by, bw, bh), Color("#0284C7"), false, 2.0)
	draw_line(Vector2(bx + bw * 0.5, by + 4.0), Vector2(bx + bw * 0.5, by + bh - 4.0), Color("#94A3B8"), 1.0)
	# 움직이는 전술 화살표
	var prog: float = fmod(_t * 0.8, 1.0)
	var p0: Vector2 = Vector2(bx + 16.0, by + 30.0)
	var p1: Vector2 = Vector2(bx + 72.0, by + 14.0)
	draw_line(p0, p0.lerp(p1, prog), Color("#EF4444"), 2.0)
	draw_circle(p0, 3.0, Color("#2563EB"))
	draw_circle(p1, 3.0, Color("#F97316"))

	var foot_y: float = h - 8.0
	var vet: Dictionary = _actors[0] if _actors.size() > 0 else {}
	var yng: Dictionary = _actors[1] if _actors.size() > 1 else {}
	var p3: Dictionary = _actors[2] if _actors.size() > 2 else {}
	_draw_actor(vet, Vector2(138.0, foot_y), -1.0, "set", 1.75, Color(0, 0, 0, 0), 0.0)
	var nod: float = absf(sin(_t * 4.5)) * 1.5
	_draw_actor(yng, Vector2(214.0, foot_y + nod), -1.0, "idle", 1.68, Color(0, 0, 0, 0), 0.5)
	_draw_actor(p3, Vector2(268.0, foot_y + nod), -1.0, "idle", 1.68, Color(0, 0, 0, 0), 1.0)
	_draw_mini_bubble(Vector2(182.0, foot_y - 44.0), "빈 공간 공략!", Color("#0EA5E9"))


func _draw_scene_media_pressure(w: float, h: float) -> void:
	var cx: float = roundf(w * 0.5)
	draw_rect(Rect2(0.0, 0.0, w, h), Color("#0F172A"))
	# 스포트라이트 빔
	draw_colored_polygon(
		PackedVector2Array([Vector2(cx - 28.0, 0.0), Vector2(cx + 28.0, 0.0), Vector2(cx + 88.0, h), Vector2(cx - 88.0, h)]),
		Color("#38BDF81A")
	)
	var foot_y: float = h - 12.0
	var ace: Dictionary = _actors[0] if _actors.size() > 0 else {}
	_draw_actor(ace, Vector2(cx - 22.0, foot_y), 1.0, "idle", 1.78, Color(0, 0, 0, 0), 0.0)
	CourtRenderer.draw_sd_character_sprite(
		self, Vector2(cx + 24.0, foot_y), Color("#1E293B"), Color("#0F172A"), Color("#F97316"),
		Color("#1E1624"), Color("#F6C9A5"), Color("#1C1917"), -1.0, "idle", 1.78, 2, 0, _t, true
	)
	# 기자단 실루엣 + 연속 플래시
	draw_rect(Rect2(0.0, h - 10.0, w, 10.0), Color("#020617"))
	for i in range(6):
		var rx: float = (w / 7.0) * float(i + 1)
		draw_circle(Vector2(rx, h - 10.0), 4.0, Color("#1E293B"))
		var fl: float = sin(_t * 8.0 + float(i) * 1.9)
		if fl > 0.78:
			draw_rect(Rect2(rx - 5.0, h - 19.0, 10.0, 2.0), Color("#FEF08A"))
			draw_rect(Rect2(rx - 1.0, h - 23.0, 2.0, 10.0), Color("#FEF08A"))
	_draw_mini_bubble(Vector2(cx, 20.0), "우승 가능성은?", Color("#F59E0B"))


func _draw_scene_default(w: float, h: float) -> void:
	_draw_gym_backdrop(w, h)
	var cx: float = roundf(w * 0.5)
	var foot_y: float = h - 10.0
	var p0: Dictionary = _actors[0] if _actors.size() > 0 else {}
	var p1: Dictionary = _actors[1] if _actors.size() > 1 else {}
	_draw_actor(p0, Vector2(cx - 32.0, foot_y), 1.0, "idle", 1.75, Color(0, 0, 0, 0), 0.0)
	_draw_actor(p1, Vector2(cx + 32.0, foot_y), -1.0, "idle", 1.75, Color(0, 0, 0, 0), 0.5)
	_draw_volleyball(Vector2(cx, foot_y - 26.0 - absf(sin(_t * 4.0)) * 10.0), 4.8)
