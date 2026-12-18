extends Control

## ux_step 9 (라커룸: 카이로소프트식 픽셀 라커룸 장면 · 6인 대형 SD 선발 · 전술 보드 자석 · 벤치 착석 줄 · 1:1 교체) -> ux_step 10 (매치 인트로) -> MatchView(11)

const INK_OUTLINE: Color = Color("#2C3E55")
const WOOD_OUTLINE: Color = Color("#7A6248")
const FONT_TITLE: int = 15
const FONT_NAME: int = 14
const FONT_SUB: int = 10
const BTN_SUB_H: float = 24.0
const BTN_HERO_H: float = 28.0
const POS_COLORS: Dictionary = {
	"S": Color("#B08949"),
	"OP": Color("#AD6B5C"),
	"OH": Color("#547D9F"),
	"MB": Color("#4F8575"),
	"L": Color("#8E627A")
}

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)
var _font_px: Font = ThemePreset.create_pixel_font(true)

var _scene_canvas: _LockerSceneCanvas = null
var _btn_rot: _KairoGameButton = null
var _btn_rec: _KairoGameButton = null
var _btn_back: _KairoGameButton = null
var _start_btn: _KairoGameButton = null
var _intro_skip_toggle_btn: _KairoGameButton = null
var _detail_modal: PlayerDetailModal = PlayerDetailModal.new()

var _selected_slot: int = -1
var _selected_bench_id: String = ""
var _bench_scroll_x: float = 0.0
var _bench_max_scroll_x: float = 0.0
var _bench_pointer_down: bool = false
var _bench_dragging: bool = false
var _bench_drag_start_x: float = 0.0
var _bench_scroll_start: float = 0.0
var _bench_drag_suppress_until_ms: int = 0

var _stage_ref: Control = null
var _intro_overlay: _MatchIntroCanvas = _MatchIntroCanvas.new()
var _intro_skip_btn: Button = Button.new()
var _intro_auto_skip_btn: Button = Button.new()
var _intro_active: bool = false
var _intro_elapsed: float = 0.0
const MATCH_INTRO_DURATION: float = 4.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_active_career()
	_build_ui()
	_refresh_locker()


func _ensure_active_career() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null and (gs.get("current_state") as Dictionary).is_empty():
		gs.call("new_career", "rebuild_dynasty", 1, "와일드카드 VC")


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	if _intro_active:
		_intro_elapsed += dt
		_intro_overlay.step_time(dt)
		if _intro_elapsed >= MATCH_INTRO_DURATION:
			_finish_match_intro()
		return
	if _scene_canvas != null and not _detail_modal.visible:
		_scene_canvas.step_anim(dt)


func _screen_to_stage(global_pt: Vector2) -> Vector2:
	if _stage_ref != null:
		return _stage_ref.get_global_transform_with_canvas().affine_inverse() * global_pt
	return global_pt


func _input(event: InputEvent) -> void:
	if _intro_active or _detail_modal.visible or _scene_canvas == null:
		_bench_pointer_down = false
		_bench_dragging = false
		return

	var bench_zone: Rect2 = Rect2(6.0, 254.0, 628.0, 68.0)
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		var lp: Vector2 = _screen_to_stage(mb.position)
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and bench_zone.has_point(lp) and _bench_max_scroll_x > 1.0:
				_bench_pointer_down = true
				_bench_dragging = false
				_bench_drag_start_x = lp.x
				_bench_scroll_start = _bench_scroll_x
			elif not mb.pressed:
				if _bench_dragging:
					_bench_drag_suppress_until_ms = Time.get_ticks_msec() + 180
					get_viewport().set_input_as_handled()
				_bench_pointer_down = false
				_bench_dragging = false
		elif mb.pressed and bench_zone.has_point(lp) and _bench_max_scroll_x > 1.0:
			if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN or mb.button_index == MOUSE_BUTTON_WHEEL_RIGHT:
				_set_bench_scroll(_bench_scroll_x + 42.0)
				get_viewport().set_input_as_handled()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_LEFT:
				_set_bench_scroll(_bench_scroll_x - 42.0)
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _bench_pointer_down:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var lp_m: Vector2 = _screen_to_stage(mm.position)
		var dx: float = lp_m.x - _bench_drag_start_x
		if not _bench_dragging and absf(dx) >= 6.0:
			_bench_dragging = true
			_bench_drag_suppress_until_ms = Time.get_ticks_msec() + 240
		if _bench_dragging:
			_set_bench_scroll(_bench_scroll_start - dx)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		var lp_t: Vector2 = _screen_to_stage(st.position)
		if st.pressed and bench_zone.has_point(lp_t) and _bench_max_scroll_x > 1.0:
			_bench_pointer_down = true
			_bench_dragging = false
			_bench_drag_start_x = lp_t.x
			_bench_scroll_start = _bench_scroll_x
		elif not st.pressed:
			if _bench_dragging:
				_bench_drag_suppress_until_ms = Time.get_ticks_msec() + 180
				get_viewport().set_input_as_handled()
			_bench_pointer_down = false
			_bench_dragging = false
	elif event is InputEventScreenDrag and _bench_pointer_down:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		var lp_d: Vector2 = _screen_to_stage(sd.position)
		var dx2: float = lp_d.x - _bench_drag_start_x
		if not _bench_dragging and absf(dx2) >= 6.0:
			_bench_dragging = true
			_bench_drag_suppress_until_ms = Time.get_ticks_msec() + 240
		if _bench_dragging:
			_set_bench_scroll(_bench_scroll_start - dx2)
			get_viewport().set_input_as_handled()


func _set_bench_scroll(val: float) -> void:
	_bench_scroll_x = clampf(val, 0.0, _bench_max_scroll_x)
	if _scene_canvas != null:
		_scene_canvas.bench_scroll_x = _bench_scroll_x
		_scene_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not _intro_active:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var m_pos: Vector2 = (event as InputEventMouseButton).position
		if _intro_auto_skip_btn.is_visible_in_tree() and _intro_auto_skip_btn.get_global_rect().has_point(m_pos):
			return
		_finish_match_intro()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		var t_pos: Vector2 = (event as InputEventScreenTouch).position
		if _intro_auto_skip_btn.is_visible_in_tree() and _intro_auto_skip_btn.get_global_rect().has_point(t_pos):
			return
		_finish_match_intro()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed:
		_finish_match_intro()
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var stage: Control = ThemePreset.attach_responsive_stage(self, Color("#0D1B38"))
	_stage_ref = stage

	# 1. 풀-씬 픽셀 라커룸 캔버스 (사물함 + 나무 코트 바닥 + 대형 SD 6인 + 전술 보드 자석 + 착석 벤치 7인)
	_scene_canvas = _LockerSceneCanvas.new()
	_scene_canvas.position = Vector2(0.0, 0.0)
	_scene_canvas.size = Vector2(640.0, 360.0)
	_scene_canvas.starter_clicked.connect(_on_starter_clicked)
	_scene_canvas.bench_clicked.connect(_on_bench_clicked)
	_scene_canvas.opponent_clicked.connect(_on_opponent_clicked)
	_scene_canvas.empty_clicked.connect(_on_empty_clicked)
	stage.add_child(_scene_canvas)

	# 2. 상단 보조 버튼 3종 — 둥근 3D 어두운 남색 그라데이션 (위계 2단계, 84x24, r=8, 48dp 터치 영역)
	_btn_rot = _KairoGameButton.new("rotate", _font_bold)
	_btn_rot.text = "로테이션"
	_btn_rot.position = Vector2(364.0, 4.0)
	_btn_rot.size = Vector2(84.0, BTN_SUB_H)
	InputHandler.ensure_touch_target(_btn_rot, 84.0, BTN_SUB_H)
	_apply_kairo_game_button(_btn_rot, Color("#3E5D82"), Color("#21354E"), Color("#111D2D"), Color("#F1F5F9"), FONT_SUB, 8.0, 4.0, 0.22)
	_btn_rot.pressed.connect(_on_rotate_pressed)
	stage.add_child(_btn_rot)

	_btn_rec = _KairoGameButton.new("star", _font_bold)
	_btn_rec.text = "추천 배치"
	_btn_rec.position = Vector2(456.0, 4.0)
	_btn_rec.size = Vector2(84.0, BTN_SUB_H)
	InputHandler.ensure_touch_target(_btn_rec, 84.0, BTN_SUB_H)
	_apply_kairo_game_button(_btn_rec, Color("#3E5D82"), Color("#21354E"), Color("#111D2D"), Color("#F1F5F9"), FONT_SUB, 8.0, 4.0, 0.22)
	_btn_rec.pressed.connect(_on_recommend_lineup_pressed)
	stage.add_child(_btn_rec)

	_btn_back = _KairoGameButton.new("door", _font_bold)
	_btn_back.text = "허브로"
	_btn_back.position = Vector2(548.0, 4.0)
	_btn_back.size = Vector2(84.0, BTN_SUB_H)
	InputHandler.ensure_touch_target(_btn_back, 84.0, BTN_SUB_H)
	_apply_kairo_game_button(_btn_back, Color("#394D65"), Color("#1F2D3E"), Color("#101924"), Color("#E2E8F0"), FONT_SUB, 8.0, 4.0, 0.18)
	_btn_back.pressed.connect(func() -> void:
		var sm_bk: Object = get_node_or_null("/root/SoundManager")
		if sm_bk != null:
			sm_bk.call("play_click")
		var gs_b: Object = get_node_or_null("/root/GameState")
		if gs_b != null and gs_b.has_method("change_scene_smooth"):
			gs_b.call("change_scene_smooth", "res://ui/Views/HubView.tscn")
		else:
			get_tree().change_scene_to_file("res://ui/Views/HubView.tscn")
	)
	stage.add_child(_btn_back)

	# 3. 하단 액션 도크 — 위계 1단계 Hero CTA [경기 출전!] (크고 밝은 주황 그라데이션, r=10, 4px 3D 립) + 위계 3단계 토글 (더 약한 슬레이트)
	_start_btn = _KairoGameButton.new("ball", _font_bold)
	_start_btn.position = Vector2(224.0, 327.0)
	_start_btn.size = Vector2(248.0, 30.0)
	_start_btn.text = "경기 출전!"
	InputHandler.ensure_touch_target(_start_btn, 248.0, 30.0)
	_apply_kairo_game_button(_start_btn, Color("#FF9B3D"), Color("#E0530A"), Color("#8F2B04"), Color("#FFFFFF"), FONT_TITLE, 10.0, 4.0, 0.36)
	_start_btn.pressed.connect(_start_match_intro)
	stage.add_child(_start_btn)

	_intro_skip_toggle_btn = _KairoGameButton.new("film", _font_bold)
	_intro_skip_toggle_btn.position = Vector2(488.0, 332.0)
	_intro_skip_toggle_btn.size = Vector2(144.0, BTN_SUB_H)
	InputHandler.ensure_touch_target(_intro_skip_toggle_btn, 144.0, BTN_SUB_H)
	_intro_skip_toggle_btn.pressed.connect(_toggle_auto_skip_intro)
	stage.add_child(_intro_skip_toggle_btn)

	# 4. 매치데이 선수단 입장 연출 오버레이 (Step 10: 4초 풀 연출 — 기존 연출 그대로 유지)
	_intro_overlay.position = Vector2(0, 0)
	_intro_overlay.size = Vector2(640, 360)
	_intro_overlay.visible = false
	_intro_overlay.z_index = 40
	_intro_overlay.sfx_callback = Callable(self, "_on_intro_sfx")
	stage.add_child(_intro_overlay)

	_intro_skip_btn.position = Vector2(536, 10)
	_intro_skip_btn.size = Vector2(94, 28)
	_intro_skip_btn.text = "스킵 ▶▶"
	InputHandler.ensure_touch_target(_intro_skip_btn, 92.0, 28.0)
	_intro_skip_btn.add_theme_font_override("font", _font_bold)
	_intro_skip_btn.add_theme_font_size_override("font_size", 9)
	ThemePreset.apply_button_theme(_intro_skip_btn, preset, true, true, false)
	_intro_skip_btn.pressed.connect(func() -> void:
		var snd: Object = get_node_or_null("/root/SoundManager")
		if snd != null:
			snd.call("play_click")
		_finish_match_intro()
	)
	_intro_overlay.add_child(_intro_skip_btn)

	_intro_auto_skip_btn.position = Vector2(12, 324)
	_intro_auto_skip_btn.size = Vector2(174, 26)
	InputHandler.ensure_touch_target(_intro_auto_skip_btn, 170.0, 26.0)
	_intro_auto_skip_btn.add_theme_font_override("font", _font_bold)
	_intro_auto_skip_btn.add_theme_font_size_override("font_size", 8)
	_intro_auto_skip_btn.pressed.connect(_toggle_auto_skip_intro)
	_intro_overlay.add_child(_intro_auto_skip_btn)
	_refresh_intro_skip_toggles()

	# 5. SD 선수 상세 능력치 팝업
	stage.add_child(_detail_modal)


func _refresh_locker() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null or _scene_canvas == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var starters: Array = roster.get("starter_ids", []) as Array
	var bench: Array = roster.get("bench_ids", []) as Array

	var club_name: String = str(club.get("club_name", "와일드카드 VC"))
	var home_vis: Dictionary = ThemePreset.resolve_club_visual(state, "home", club_name)

	var opp_id: String = str(gs.call("get_current_week_opponent_id"))
	var opp: Dictionary = gs.call("get_opponent_club_dict", opp_id) as Dictionary
	var opp_name: String = str(opp.get("name", "상대 구단"))
	var opp_players: Dictionary = opp.get("players", {}) as Dictionary
	var opp_starters: Array = opp.get("starter_ids", []) as Array
	var opp_vis: Dictionary = ThemePreset.resolve_club_visual(state, opp_id, opp_name)

	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var can_play: bool = (str(meta.get("phase", "regular")) == "regular" and int(meta.get("ux_step", 4)) >= 8)
	_start_btn.disabled = not can_play
	_start_btn.text = "경기 출전!" if can_play else "분석·훈련 후 출전 가능"
	if can_play:
		_apply_kairo_game_button(_start_btn, Color("#FF6B1A"), Color("#B83808"), Color("#8F2B04"), Color("#FFFFFF"), FONT_TITLE, 10.0, 4.0, 0.36)
	else:
		_apply_kairo_game_button(_start_btn, Color("#4E6F99"), Color("#2D486B"), Color("#1E3557"), Color("#CBD5E1"), FONT_SUB, 8.0, 4.0, 0.18)

	if _selected_bench_id != "" and not bench.has(_selected_bench_id):
		_selected_bench_id = ""

	# 팀 전체 명단 기준 (머리 모양+색) 중복 0건 고정 외모 배정
	var team_visuals: Dictionary = CourtRenderer.resolve_team_visuals(players)
	CourtRenderer.resolve_team_visuals(opp_players)

	# 선발 6인 데이터 패키징 (슬롯 인덱스 0..5)
	var starter_items: Array[Dictionary] = []
	for s_idx in range(mini(6, starters.size())):
		var pid: String = str(starters[s_idx])
		var p: Dictionary = players.get(pid, {}) as Dictionary
		starter_items.append({
			"slot_idx": s_idx,
			"pid": pid,
			"player": p,
			"short_name": _short_name(str(p.get("name", pid))),
			"pos": str(p.get("pos", "OH")),
			"stamina": roundi(float(p.get("stamina", 100.0))),
			"level": int(GrowthSystem.ensure_growth(p.duplicate(true)).get("level", 1)),
			"unavail": int(p.get("unavailable_matches", 0)),
			"vis": team_visuals.get(pid, CourtRenderer.resolve_player_visual(p))
		})

	# 상대 예상 라인업 6인 + 전위 최약 블로커 계산
	var min_opp_blk: int = 999
	var weak_slot_idx: int = 1
	var opp_items: Array[Dictionary] = []
	for a_idx in range(mini(6, opp_starters.size())):
		var apid: String = str(opp_starters[a_idx])
		var ap: Dictionary = opp_players.get(apid, {}) as Dictionary
		var blk_v: int = int((ap.get("stats", {}) as Dictionary).get("blk", 70))
		var is_front: bool = (a_idx == 1 or a_idx == 2 or a_idx == 3)
		if is_front and blk_v < min_opp_blk:
			min_opp_blk = blk_v
			weak_slot_idx = a_idx
		opp_items.append({
			"slot_idx": a_idx,
			"pid": apid,
			"player": ap,
			"short_name": _short_name(str(ap.get("name", apid))),
			"pos": str(ap.get("pos", "OH")),
			"blk": blk_v,
			"is_front": is_front
		})
	if min_opp_blk == 999:
		min_opp_blk = 70

	# 벤치 선수 리스트 패키징 (7명이 한 줄 착석, 8명 이상은 좌우 드래그 스크롤)
	var bench_items: Array[Dictionary] = []
	for b_var in bench:
		var bid: String = str(b_var)
		var bp: Dictionary = players.get(bid, {}) as Dictionary
		bench_items.append({
			"pid": bid,
			"player": bp,
			"short_name": _short_name(str(bp.get("name", bid))),
			"pos": str(bp.get("pos", "OH")),
			"stamina": roundi(float(bp.get("stamina", 100.0))),
			"level": int(GrowthSystem.ensure_growth(bp.duplicate(true)).get("level", 1)),
			"unavail": int(bp.get("unavailable_matches", 0)),
			"vis": team_visuals.get(bid, CourtRenderer.resolve_player_visual(bp))
		})

	var status_msg: String = "터치=교체 선택 · 재터치=상세"
	var status_mode: String = "idle"
	if _selected_bench_id != "":
		var sel_bp: Dictionary = players.get(_selected_bench_id, {}) as Dictionary
		status_msg = "%s → 선발 터치(교체)/재터치(상세)" % _short_name(str(sel_bp.get("name", "")))
		status_mode = "bench"
	elif _selected_slot >= 0 and _selected_slot < starters.size():
		var sel_sp: Dictionary = players.get(str(starters[_selected_slot]), {}) as Dictionary
		status_msg = "%s → 벤치 터치(교체)/재터치(상세)" % _short_name(str(sel_sp.get("name", "")))
		status_mode = "starter"

	var bench_stride: float = 89.0
	var visible_w: float = 623.0
	var total_bench_w: float = maxf(visible_w, float(bench_items.size()) * bench_stride)
	_bench_max_scroll_x = maxf(0.0, total_bench_w - visible_w)
	_bench_scroll_x = clampf(_bench_scroll_x, 0.0, _bench_max_scroll_x)

	_scene_canvas.configure({
		"club_name": club_name,
		"home_prim": home_vis["primary"] as Color,
		"home_sec": home_vis["secondary"] as Color,
		"home_letter": str(home_vis["letter"]),
		"opp_name": opp_name,
		"opp_prim": opp_vis["primary"] as Color,
		"opp_sec": opp_vis["secondary"] as Color,
		"opp_letter": str(opp_vis["letter"]),
		"starters": starter_items,
		"opponents": opp_items,
		"bench": bench_items,
		"weak_slot_idx": weak_slot_idx,
		"weak_blk": min_opp_blk,
		"selected_slot": _selected_slot,
		"selected_bench_id": _selected_bench_id,
		"status_msg": status_msg,
		"status_mode": status_mode,
		"bench_scroll_x": _bench_scroll_x,
		"bench_max_scroll_x": _bench_max_scroll_x
	})


func _on_starter_clicked(slot_idx: int, player_data: Dictionary) -> void:
	var sm_s: Object = get_node_or_null("/root/SoundManager")
	if sm_s != null:
		sm_s.call("play_click")
	if _selected_bench_id != "":
		_swap_slot_with_bench(slot_idx, _selected_bench_id)
	elif _selected_slot == slot_idx:
		_detail_modal.open_player(player_data, false)
	else:
		_selected_slot = slot_idx
		_refresh_locker()


func _on_bench_clicked(bench_id: String, unavail: int, player_data: Dictionary) -> void:
	if Time.get_ticks_msec() < _bench_drag_suppress_until_ms:
		return
	var sm_b: Object = get_node_or_null("/root/SoundManager")
	if sm_b != null:
		sm_b.call("play_click")
	if unavail > 0:
		_detail_modal.open_player(player_data, false)
		return
	if _selected_slot >= 0:
		_swap_slot_with_bench(_selected_slot, bench_id)
	elif _selected_bench_id == bench_id:
		_detail_modal.open_player(player_data, false)
	else:
		_selected_bench_id = bench_id
		_refresh_locker()


func _on_empty_clicked() -> void:
	if _selected_slot >= 0 or _selected_bench_id != "":
		_selected_slot = -1
		_selected_bench_id = ""
		_refresh_locker()


func _on_opponent_clicked(opp_player_data: Dictionary) -> void:
	var sm_o: Object = get_node_or_null("/root/SoundManager")
	if sm_o != null:
		sm_o.call("play_click")
	_detail_modal.open_player(opp_player_data, true)


func _swap_slot_with_bench(slot_idx: int, bench_id: String) -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var starters: Array = roster.get("starter_ids", []) as Array
	var bench: Array = roster.get("bench_ids", []) as Array
	if slot_idx < 0 or slot_idx >= starters.size() or not bench.has(bench_id):
		return
	var b_idx: int = bench.find(bench_id)
	var out_id: String = str(starters[slot_idx])
	starters[slot_idx] = bench_id
	if b_idx != -1:
		bench[b_idx] = out_id
	else:
		bench.erase(bench_id)
		bench.append(out_id)
	roster["starter_ids"] = starters
	roster["bench_ids"] = bench
	_selected_slot = -1
	_selected_bench_id = ""
	gs.call("save_current")
	_refresh_locker()


func _on_rotate_pressed() -> void:
	var sm_r: Object = get_node_or_null("/root/SoundManager")
	if sm_r != null:
		sm_r.call("play_click")
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var starters: Array = roster.get("starter_ids", []) as Array
	if starters.size() >= 6:
		var first: String = str(starters.pop_front())
		starters.push_back(first)
		roster["starter_ids"] = starters
		gs.call("save_current")
		_refresh_locker()


func _on_recommend_lineup_pressed() -> void:
	var sm_rc: Object = get_node_or_null("/root/SoundManager")
	if sm_rc != null:
		sm_rc.call("play_click")
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var desired_roles: Array[String] = ["S", "OP", "MB", "OH", "OH", "MB"]
	var used_ids: Array[String] = []
	var new_starters: Array[String] = []

	for role in desired_roles:
		var best_pid: String = ""
		var best_score: int = -1
		for pid_var in players.keys():
			var pid: String = str(pid_var)
			if used_ids.has(pid):
				continue
			var p: Dictionary = players[pid] as Dictionary
			if str(p.get("pos", "")) != role or int(p.get("unavailable_matches", 0)) > 0:
				continue
			var pwr_sum: int = int((p.get("stats", {}) as Dictionary).get("pwr", 60)) + int((p.get("stats", {}) as Dictionary).get("rcv", 60)) + int((p.get("stats", {}) as Dictionary).get("set", 60))
			if pwr_sum > best_score:
				best_score = pwr_sum
				best_pid = pid
		if best_pid != "":
			used_ids.append(best_pid)
			new_starters.append(best_pid)

	if new_starters.size() == 6:
		var libero_id: String = str(roster.get("libero_id", ""))
		var new_bench: Array[String] = []
		for pid_var in players.keys():
			var pid: String = str(pid_var)
			if not used_ids.has(pid) and pid != libero_id:
				new_bench.append(pid)
		roster["starter_ids"] = new_starters
		roster["bench_ids"] = new_bench
		_selected_slot = -1
		_selected_bench_id = ""
		gs.call("save_current")
		_refresh_locker()


func _is_auto_skip_intro() -> bool:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null:
		var us: Dictionary = gs.get("user_settings") as Dictionary
		return bool(us.get("skip_match_intro", false))
	return false


func _toggle_auto_skip_intro() -> void:
	var snd: Object = get_node_or_null("/root/SoundManager")
	if snd != null:
		snd.call("play_click")
	var next_v: bool = not _is_auto_skip_intro()
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null:
		gs.call("apply_and_save_settings", {"skip_match_intro": next_v})
	_refresh_intro_skip_toggles()


func _refresh_intro_skip_toggles() -> void:
	var skip_on: bool = _is_auto_skip_intro()
	if _intro_skip_toggle_btn != null:
		_intro_skip_toggle_btn.text = "입장연출: 스킵" if skip_on else "입장연출: ON"
		if skip_on:
			_apply_kairo_game_button(_intro_skip_toggle_btn, Color("#2E3D4F"), Color("#1E2937"), Color("#121A24"), Color("#94A3B8"), FONT_SUB, 8.0, 3.0, 0.10)
		else:
			_apply_kairo_game_button(_intro_skip_toggle_btn, Color("#354961"), Color("#223244"), Color("#131E2A"), Color("#CBD5E1"), FONT_SUB, 8.0, 3.0, 0.14)
	_intro_auto_skip_btn.text = "☑ 다음부터 입장 자동 스킵" if skip_on else "☐ 다음부터 입장 자동 스킵"
	ThemePreset.apply_header_button_theme(_intro_auto_skip_btn, preset, skip_on, Color("#0284C7"))


func _on_intro_sfx(tag: String) -> void:
	var snd: Object = get_node_or_null("/root/SoundManager")
	if snd == null:
		return
	if tag == "cheer":
		snd.call("play_cheer")
	elif tag == "whistle":
		snd.call("play_whistle")


func _start_match_intro() -> void:
	var sm_go: Object = get_node_or_null("/root/SoundManager")
	if sm_go != null:
		sm_go.call("play_click")
	var gs: Object = get_node_or_null("/root/GameState")
	if _is_auto_skip_intro():
		if gs != null:
			gs.call("advance_ux_step", 11)
		get_tree().change_scene_to_file("res://ui/Views/MatchView.tscn")
		return

	if gs != null:
		gs.call("advance_ux_step", 10)
		var state: Dictionary = gs.get("current_state") as Dictionary
		var club: Dictionary = state.get("club_status", {}) as Dictionary
		var roster: Dictionary = state.get("roster_management", {}) as Dictionary
		var players: Dictionary = roster.get("players", {}) as Dictionary
		var starters: Array = roster.get("starter_ids", []) as Array
		var club_name: String = str(club.get("club_name", "와일드카드 VC"))
		var opp_id: String = str(gs.call("get_current_week_opponent_id"))
		var opp: Dictionary = gs.call("get_opponent_club_dict", opp_id) as Dictionary
		var opp_players: Dictionary = opp.get("players", {}) as Dictionary
		var opp_starters: Array = opp.get("starter_ids", []) as Array

		var h_vis: Dictionary = ThemePreset.resolve_club_visual(state, "home", club_name)
		var a_vis: Dictionary = ThemePreset.resolve_club_visual(state, opp_id, str(opp.get("name", "상대 구단")))

		var h_vis_map: Dictionary = CourtRenderer.resolve_team_visuals(players)
		var a_vis_map: Dictionary = CourtRenderer.resolve_team_visuals(opp_players)

		var h_list: Array[Dictionary] = []
		var h_ids: Array = starters if not starters.is_empty() else players.keys()
		for sid_var in h_ids:
			if h_list.size() >= 6:
				break
			var sid: String = str(sid_var)
			var p: Dictionary = players.get(sid, {}) as Dictionary
			h_list.append({
				"name": _short_name(str(p.get("name", sid))),
				"pos": str(p.get("pos", "OH")),
				"vis": h_vis_map.get(sid, CourtRenderer.resolve_player_visual(p))
			})
		var a_list: Array[Dictionary] = []
		var a_ids: Array = opp_starters if not opp_starters.is_empty() else opp_players.keys()
		for aid_var in a_ids:
			if a_list.size() >= 6:
				break
			var aid: String = str(aid_var)
			var ap: Dictionary = opp_players.get(aid, {}) as Dictionary
			a_list.append({
				"name": _short_name(str(ap.get("name", aid))),
				"pos": str(ap.get("pos", "OH")),
				"vis": a_vis_map.get(aid, CourtRenderer.resolve_player_visual(ap))
			})

		_intro_overlay.configure_matchup(
			club_name, str(opp.get("name", "상대 구단")),
			h_vis["primary"] as Color, h_vis["secondary"] as Color, str(h_vis["letter"]),
			a_vis["primary"] as Color, a_vis["secondary"] as Color, str(a_vis["letter"]),
			h_list, a_list
		)
	_refresh_intro_skip_toggles()
	_intro_elapsed = 0.0
	_intro_active = true
	_intro_overlay.visible = true


func _finish_match_intro() -> void:
	if not _intro_active:
		return
	_intro_active = false
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null:
		gs.call("advance_ux_step", 11)
	get_tree().change_scene_to_file("res://ui/Views/MatchView.tscn")


func _short_name(full_name: String) -> String:
	var parts: PackedStringArray = full_name.split(" ")
	return parts[parts.size() - 1] if parts.size() > 1 else full_name


func _apply_kairo_game_button(
	btn: _KairoGameButton,
	top_col: Color,
	bot_col: Color,
	lip_col: Color,
	text_col: Color,
	font_sz: int,
	radius: float = 8.0,
	lip_h: float = 4.0,
	shine_alpha: float = 0.24
) -> void:
	var empty_sb: StyleBoxEmpty = StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty_sb)
	btn.add_theme_stylebox_override("hover", empty_sb)
	btn.add_theme_stylebox_override("pressed", empty_sb)
	btn.add_theme_stylebox_override("disabled", empty_sb)
	btn.add_theme_stylebox_override("focus", empty_sb)
	btn.add_theme_color_override("font_color", Color(0.0, 0.0, 0.0, 0.0))
	btn.add_theme_color_override("font_hover_color", Color(0.0, 0.0, 0.0, 0.0))
	btn.add_theme_color_override("font_pressed_color", Color(0.0, 0.0, 0.0, 0.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.0, 0.0, 0.0, 0.0))
	btn.configure_style(top_col, bot_col, lip_col, text_col, font_sz, radius, lip_h, shine_alpha)


## ---------------------------------------------------------------------------
## 3D 둥근 그라데이션 게임 버튼 (반경 >= 8px · 3~4px 입체 하단 그림자 · 눌림 하강 애니메이션 · 아이콘+볼드 글자 균일 정렬)
## ---------------------------------------------------------------------------
class _KairoGameButton extends Button:
	var icon_kind: String = ""
	var _font_b: Font = null
	var _top_col: Color = Color("#3E5D82")
	var _bot_col: Color = Color("#21354E")
	var _lip_col: Color = Color("#111D2D")
	var _text_col: Color = Color("#FFFFFF")
	var _font_sz: int = 10
	var _radius: float = 8.0
	var _lip_h: float = 4.0
	var _shine_alpha: float = 0.24
	var _hovered: bool = false
	var _press_t: float = 0.0
	var _press_tween: Tween = null

	func _init(p_icon: String = "", p_font: Font = null) -> void:
		icon_kind = p_icon
		_font_b = p_font if p_font != null else ThemePreset.create_korean_font(true)
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		alignment = HORIZONTAL_ALIGNMENT_CENTER
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button_down.connect(_on_press_down)
		button_up.connect(_on_press_up)
		mouse_entered.connect(func() -> void:
			_hovered = true
			queue_redraw()
		)
		mouse_exited.connect(func() -> void:
			_hovered = false
			_on_press_up()
		)

	func configure_style(
		top_col: Color,
		bot_col: Color,
		lip_col: Color,
		text_col: Color,
		font_sz: int,
		radius: float,
		lip_h: float,
		shine_alpha: float
	) -> void:
		_top_col = top_col
		_bot_col = bot_col
		_lip_col = lip_col
		_text_col = text_col
		_font_sz = font_sz
		_radius = maxf(8.0, radius)
		_lip_h = clampf(lip_h, 3.0, 4.0)
		_shine_alpha = shine_alpha
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			pivot_offset = size * 0.5

	func _has_point(point: Vector2) -> bool:
		var pad_x: float = maxf(0.0, (48.0 - size.x) * 0.5)
		var pad_y: float = maxf(0.0, (48.0 - size.y) * 0.5)
		return Rect2(-pad_x, -pad_y, size.x + pad_x * 2.0, size.y + pad_y * 2.0).has_point(point)

	func _set_press_t(v: float) -> void:
		_press_t = v
		queue_redraw()

	func _on_press_down() -> void:
		if disabled:
			return
		pivot_offset = size * 0.5
		if _press_tween != null and _press_tween.is_valid():
			_press_tween.kill()
		_press_tween = create_tween().set_parallel(true)
		_press_tween.tween_property(self, "scale", Vector2(0.96, 0.96), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_press_tween.tween_method(Callable(self, "_set_press_t"), _press_t, 1.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		var sm: Object = get_node_or_null("/root/SoundManager")
		if sm != null and sm.has_method("play_click"):
			sm.call("play_click")

	func _on_press_up() -> void:
		pivot_offset = size * 0.5
		if _press_tween != null and _press_tween.is_valid():
			_press_tween.kill()
		_press_tween = create_tween().set_parallel(true)
		_press_tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_press_tween.tween_method(Callable(self, "_set_press_t"), _press_t, 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	func _build_round_rect_poly(rect: Rect2, r: float) -> PackedVector2Array:
		var rad: float = minf(r, minf(rect.size.x * 0.5, rect.size.y * 0.5))
		var pts: PackedVector2Array = PackedVector2Array()
		var corners: Array = [
			{"cx": rect.position.x + rect.size.x - rad, "cy": rect.position.y + rad, "a0": -PI * 0.5, "a1": 0.0},
			{"cx": rect.position.x + rect.size.x - rad, "cy": rect.position.y + rect.size.y - rad, "a0": 0.0, "a1": PI * 0.5},
			{"cx": rect.position.x + rad, "cy": rect.position.y + rect.size.y - rad, "a0": PI * 0.5, "a1": PI},
			{"cx": rect.position.x + rad, "cy": rect.position.y + rad, "a0": PI, "a1": PI * 1.5}
		]
		for c in corners:
			var cx: float = float(c["cx"])
			var cy: float = float(c["cy"])
			var a0: float = float(c["a0"])
			var a1: float = float(c["a1"])
			for s_i in range(6):
				var ang: float = lerpf(a0, a1, float(s_i) / 5.0)
				pts.append(Vector2(cx + cos(ang) * rad, cy + sin(ang) * rad))
		return pts

	func _draw_vertical_gradient_round_rect(rect: Rect2, r: float, c_top: Color, c_bot: Color) -> void:
		var rad: float = minf(r, minf(rect.size.x * 0.5, rect.size.y * 0.5))
		var steps: int = maxi(4, int(ceilf(rect.size.y)))
		for i in range(steps):
			var y0: float = rect.position.y + float(i)
			var y1: float = minf(rect.position.y + rect.size.y, y0 + 1.0)
			if y1 <= y0:
				continue
			var mid_y: float = (y0 + y1) * 0.5
			var dy: float = 0.0
			if mid_y < rect.position.y + rad:
				dy = (rect.position.y + rad) - mid_y
			elif mid_y > rect.position.y + rect.size.y - rad:
				dy = mid_y - (rect.position.y + rect.size.y - rad)
			var inset: float = rad - sqrt(maxf(0.0, rad * rad - dy * dy))
			var t_g: float = clampf((mid_y - rect.position.y) / maxf(1.0, rect.size.y), 0.0, 1.0)
			draw_rect(Rect2(rect.position.x + inset, y0, maxf(0.0, rect.size.x - inset * 2.0), y1 - y0 + 0.2), c_top.lerp(c_bot, t_g))

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var press_drop: float = _press_t * (_lip_h - 1.0)
		var cur_lip: float = maxf(1.0, _lip_h - press_drop)
		var face_h: float = maxf(12.0, h - _lip_h)
		var face_y: float = press_drop
		var r_eff: float = minf(_radius, face_h * 0.5)

		# 1. 부드러운 바닥 접지 드롭 섀도우 (눌리면 줄어듦)
		var amb_a: float = lerpf(0.34, 0.14, _press_t)
		var amb_rect: Rect2 = Rect2(1.0, face_y + cur_lip + 1.5, w - 2.0, face_h)
		draw_colored_polygon(_build_round_rect_poly(amb_rect, r_eff), Color(0.04, 0.07, 0.13, amb_a))

		# 2. 두꺼운 3~4px 입체 하단 립 (눌리면 줄면서 버튼이 내려감)
		var lip_col: Color = Color("#334155") if disabled else _lip_col
		var lip_rect: Rect2 = Rect2(0.0, face_y + cur_lip, w, face_h)
		draw_colored_polygon(_build_round_rect_poly(lip_rect, r_eff), lip_col)

		# 3. 위가 밝고 아래가 어두운 그라데이션 둥근 면
		var c_top: Color = Color("#64748B") if disabled else (_top_col.lightened(0.08) if _hovered else _top_col)
		var c_bot: Color = Color("#475569") if disabled else (_bot_col.lightened(0.05) if _hovered else _bot_col)
		var face_rect: Rect2 = Rect2(0.0, face_y, w, face_h)
		_draw_vertical_gradient_round_rect(face_rect, r_eff, c_top, c_bot)

		# 상단 글로시 하이라이트 + 외곽선
		if not disabled:
			var hi_rect: Rect2 = Rect2(r_eff * 0.6, face_y + 1.5, maxf(0.0, w - r_eff * 1.2), 2.0)
			draw_rect(hi_rect, Color(1.0, 1.0, 1.0, _shine_alpha))
		var poly_face: PackedVector2Array = _build_round_rect_poly(face_rect, r_eff)
		poly_face.append(poly_face[0])
		draw_polyline(poly_face, Color(1.0, 1.0, 1.0, _shine_alpha * 0.55), 1.0, true)

		# 4. 아이콘 + 일정 간격(6px) + 굵은 글자 중앙 정렬
		var icon_w: float = 12.0 if icon_kind == "ball" else 10.0
		var gap: float = 6.0
		var txt_sz: Vector2 = _font_b.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _font_sz)
		var total_w: float = icon_w + gap + txt_sz.x
		var start_x: float = floorf((w - total_w) * 0.5)
		var ix: float = start_x + icon_w * 0.5
		var iy: float = face_y + floorf(face_h * 0.5)
		var ic: Color = Color("#CBD5E1") if disabled else _text_col

		if icon_kind == "rotate":
			draw_rect(Rect2(ix - 4.0, iy - 4.0, 8.0, 2.0), ic)
			draw_rect(Rect2(ix - 5.0, iy - 2.0, 2.0, 5.0), ic)
			draw_rect(Rect2(ix - 4.0, iy + 3.0, 7.0, 2.0), ic)
			draw_rect(Rect2(ix + 3.0, iy - 3.0, 2.0, 4.0), ic)
			draw_rect(Rect2(ix + 1.0, iy - 1.0, 6.0, 2.0), ic)
		elif icon_kind == "star":
			draw_rect(Rect2(ix - 1.0, iy - 5.0, 2.0, 10.0), ic)
			draw_rect(Rect2(ix - 5.0, iy - 1.0, 10.0, 2.0), ic)
			draw_rect(Rect2(ix - 3.0, iy - 3.0, 6.0, 6.0), ic)
		elif icon_kind == "door":
			draw_rect(Rect2(ix - 4.0, iy - 1.0, 9.0, 2.0), ic)
			draw_rect(Rect2(ix - 2.0, iy - 3.0, 2.0, 6.0), ic)
			draw_rect(Rect2(ix - 4.0, iy - 2.0, 2.0, 4.0), ic)
		elif icon_kind == "ball":
			draw_circle(Vector2(ix, iy), 6.0, WOOD_OUTLINE)
			draw_circle(Vector2(ix, iy), 5.0, Color("#FFFDF7"))
			draw_rect(Rect2(ix - 3.0, iy - 4.0, 5.0, 3.0), Color("#547D9F"))
			draw_rect(Rect2(ix + 1.0, iy - 2.0, 3.0, 4.0), Color("#F59E0B"))
			draw_rect(Rect2(ix - 4.0, iy + 1.0, 5.0, 3.0), Color("#F59E0B"))
			draw_rect(Rect2(ix - 2.0, iy - 1.0, 4.0, 1.0), WOOD_OUTLINE)
			draw_rect(Rect2(ix, iy - 3.0, 1.0, 6.0), WOOD_OUTLINE)
		elif icon_kind == "film":
			draw_rect(Rect2(ix - 5.0, iy - 4.0, 10.0, 8.0), ic)
			draw_rect(Rect2(ix - 3.0, iy - 2.0, 6.0, 4.0), Color("#233245"))
			draw_rect(Rect2(ix - 1.0, iy - 1.0, 2.0, 2.0), Color("#E2E8F0"))

		var tx: float = start_x + icon_w + gap
		var ty: float = face_y + floorf((face_h + float(_font_sz) * 0.72) * 0.5)
		draw_string(_font_b, Vector2(tx, ty + 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _font_sz, Color(0.06, 0.10, 0.18, 0.55))
		draw_string(_font_b, Vector2(tx, ty), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _font_sz, ic)


## ---------------------------------------------------------------------------
## 카이로소프트식 풀-씬 픽셀 라커룸 캔버스 (640x360)
## 장소: 사물함 뒷벽 + 나무 코트 바닥 + 벽걸이 자석 전술 보드 + 전경 원목 벤치
## 주인공: 96px(2x) 대형 SD 선발 6인 + 나무 벤치 착석 7인
## ---------------------------------------------------------------------------
class _LockerSceneCanvas extends Control:
	signal starter_clicked(slot_idx: int, player_data: Dictionary)
	signal bench_clicked(bench_id: String, unavail: int, player_data: Dictionary)
	signal opponent_clicked(opp_player_data: Dictionary)
	signal empty_clicked()

	const BENCH_STRIDE: float = 88.0
	const BENCH_ORIGIN_X: float = 52.0
	const STARTER_LAYOUT: Array[Dictionary] = [
		{"slot": 4, "x": 76.0, "y": 112.0, "row": "back"},
		{"slot": 5, "x": 208.0, "y": 112.0, "row": "back"},
		{"slot": 0, "x": 340.0, "y": 112.0, "row": "back"},
		{"slot": 3, "x": 76.0, "y": 208.0, "row": "front"},
		{"slot": 2, "x": 208.0, "y": 208.0, "row": "front"},
		{"slot": 1, "x": 340.0, "y": 208.0, "row": "front"}
	]
	const OPP_MAGNET_LAYOUT: Array[Dictionary] = [
		{"slot": 1, "x": 472.0, "y": 108.0},
		{"slot": 2, "x": 532.0, "y": 108.0},
		{"slot": 3, "x": 592.0, "y": 108.0},
		{"slot": 0, "x": 472.0, "y": 168.0},
		{"slot": 5, "x": 532.0, "y": 168.0},
		{"slot": 4, "x": 592.0, "y": 168.0}
	]
	const DIGIT_PIXELS: Dictionary = {
		1: ["010", "110", "010", "010", "111"],
		2: ["111", "001", "111", "100", "111"],
		3: ["111", "001", "111", "001", "111"],
		4: ["101", "101", "111", "001", "001"],
		5: ["111", "100", "111", "001", "111"],
		6: ["111", "100", "111", "101", "111"]
	}

	var _data: Dictionary = {}
	var _t: float = 0.0
	var bench_scroll_x: float = 0.0
	var _font_r: Font = ThemePreset.create_korean_font(false)
	var _font_b: Font = ThemePreset.create_korean_font(true)
	var _font_px: Font = ThemePreset.create_pixel_font(true)

	var _starter_hit_rects: Array[Dictionary] = []
	var _bench_hit_rects: Array[Dictionary] = []
	var _opp_hit_rects: Array[Dictionary] = []

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mouse_filter = Control.MOUSE_FILTER_STOP

	func configure(d: Dictionary) -> void:
		_data = d
		bench_scroll_x = float(d.get("bench_scroll_x", 0.0))
		queue_redraw()

	func step_anim(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var hit: bool = false
		var pt: Vector2 = Vector2.ZERO
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				hit = true
				pt = mb.position
		elif event is InputEventScreenTouch:
			var st: InputEventScreenTouch = event as InputEventScreenTouch
			if st.pressed:
				hit = true
				pt = st.position
		if not hit:
			return

		for i in range(_starter_hit_rects.size() - 1, -1, -1):
			var sh: Dictionary = _starter_hit_rects[i]
			var body_r: Rect2 = sh["body_rect"] as Rect2
			if body_r.has_point(pt):
				starter_clicked.emit(int(sh["slot_idx"]), sh["player"] as Dictionary)
				accept_event()
				return

		for oh in _opp_hit_rects:
			var or_rect: Rect2 = oh["rect"] as Rect2
			if or_rect.has_point(pt):
				opponent_clicked.emit(oh["player"] as Dictionary)
				accept_event()
				return

		for bh in _bench_hit_rects:
			var bb_rect: Rect2 = bh["body_rect"] as Rect2
			if bb_rect.has_point(pt):
				bench_clicked.emit(str(bh["pid"]), int(bh["unavail"]), bh["player"] as Dictionary)
				accept_event()
				return

		empty_clicked.emit()

	func _draw() -> void:
		_starter_hit_rects.clear()
		_bench_hit_rects.clear()
		_opp_hit_rects.clear()

		_draw_locker_wall()
		_draw_wood_court_floor()
		_draw_tactical_board()
		_draw_home_starters()
		_draw_wooden_bench_and_players()
		_draw_vignette()
		_draw_top_led_header()
		_draw_bottom_arcade_dock()

	func _draw_ellipse_fill(center: Vector2, rx: float, ry: float, col: Color) -> void:
		var pts: PackedVector2Array = PackedVector2Array()
		for i in range(20):
			var ang: float = TAU * float(i) / 20.0
			pts.append(Vector2(center.x + cos(ang) * rx, center.y + sin(ang) * ry))
		draw_colored_polygon(pts, col)

	func _draw_round_rect(rect: Rect2, r: float, fill_col: Color, border_col: Color = Color(0, 0, 0, 0), border_w: float = 1.0) -> void:
		var rad: float = minf(r, minf(rect.size.x * 0.5, rect.size.y * 0.5))
		var pts: PackedVector2Array = PackedVector2Array()
		var corners: Array = [
			{"cx": rect.position.x + rect.size.x - rad, "cy": rect.position.y + rad, "a0": -PI * 0.5, "a1": 0.0},
			{"cx": rect.position.x + rect.size.x - rad, "cy": rect.position.y + rect.size.y - rad, "a0": 0.0, "a1": PI * 0.5},
			{"cx": rect.position.x + rad, "cy": rect.position.y + rect.size.y - rad, "a0": PI * 0.5, "a1": PI},
			{"cx": rect.position.x + rad, "cy": rect.position.y + rad, "a0": PI, "a1": PI * 1.5}
		]
		for c in corners:
			var cx: float = float(c["cx"])
			var cy: float = float(c["cy"])
			var a0: float = float(c["a0"])
			var a1: float = float(c["a1"])
			for s_i in range(5):
				var ang: float = lerpf(a0, a1, float(s_i) / 4.0)
				pts.append(Vector2(cx + cos(ang) * rad, cy + sin(ang) * rad))
		draw_colored_polygon(pts, fill_col)
		if border_col.a > 0.01:
			var outline: PackedVector2Array = pts.duplicate()
			outline.append(pts[0])
			draw_polyline(outline, border_col, border_w, true)

	func _draw_round_pos_badge(center: Vector2, radius: float, fill_col: Color, border_col: Color, pos_label: String) -> void:
		draw_circle(Vector2(center.x + 1.0, center.y + 2.0), radius, Color(0.06, 0.09, 0.15, 0.34))
		draw_circle(center, radius, fill_col)
		draw_circle(Vector2(center.x, center.y - radius * 0.32), radius * 0.56, Color(1.0, 1.0, 1.0, 0.20))
		draw_arc(center, radius, 0.0, TAU, 24, border_col, 1.2)
		draw_string(
			_font_b,
			Vector2(center.x - radius, center.y + 4.0),
			pos_label,
			HORIZONTAL_ALIGNMENT_CENTER,
			radius * 2.0,
			FONT_SUB,
			Color("#FFFFFF")
		)

	func _draw_jersey_digit(cx: float, cy: float, digit: int) -> void:
		var rows: Array = DIGIT_PIXELS.get(digit, DIGIT_PIXELS[1]) as Array
		var x0: float = roundf(cx - 1.5)
		var y0: float = roundf(cy - 2.5)
		for r in range(rows.size()):
			var line_s: String = str(rows[r])
			for c in range(line_s.length()):
				if line_s.substr(c, 1) == "1":
					draw_rect(Rect2(x0 + float(c) + 1.0, y0 + float(r) + 1.0, 1.0, 1.0), Color("#153560"))
					draw_rect(Rect2(x0 + float(c), y0 + float(r), 1.0, 1.0), Color("#FFFFFF"))

	func _draw_top_led_header() -> void:
		# 헤더 아래 소프트 드롭 섀도우 (깊이감)
		draw_rect(Rect2(0.0, 32.0, 640.0, 4.0), Color(0.05, 0.08, 0.14, 0.22))
		draw_rect(Rect2(0.0, 36.0, 640.0, 3.0), Color(0.05, 0.08, 0.14, 0.09))
		# 30% 구조 패널: 상하 그라데이션 슬레이트 네이비 헤더 (y: 0..32)
		for hy in range(0, 32, 4):
			var ht: float = float(hy) / 28.0
			draw_rect(Rect2(0.0, float(hy), 640.0, 4.0), Color("#365273").lerp(Color("#253B54"), ht))
		for ly in range(4, 28, 4):
			for lx in range(8, 632, 8):
				draw_rect(Rect2(float(lx), float(ly), 2.0, 1.0), Color(1.0, 1.0, 1.0, 0.05))
		draw_rect(Rect2(0.0, 30.0, 640.0, 2.0), Color("#6C8CAE"))
		draw_rect(Rect2(0.0, 31.0, 640.0, 1.0), INK_OUTLINE)

		var hp: Color = _data.get("home_prim", Color("#547D9F")) as Color
		var hs: Color = _data.get("home_sec", Color("#9CB7CE")) as Color
		var hl: String = str(_data.get("home_letter", "W"))
		var club_n: String = str(_data.get("club_name", "와일드카드 VC"))
		ThemePreset.draw_club_emblem(self, Vector2(20.0, 16.0), 10.0, hp.lerp(Color("#475569"), 0.25), hs, hl, _font_px)

		draw_string(_font_b, Vector2(37.0, 22.0), "%s 라커룸" % club_n, HORIZONTAL_ALIGNMENT_LEFT, 280.0, FONT_TITLE, Color("#122133"))
		draw_string(_font_b, Vector2(36.0, 21.0), "%s 라커룸" % club_n, HORIZONTAL_ALIGNMENT_LEFT, 280.0, FONT_TITLE, Color("#F8FAFC"))

	func _draw_locker_wall() -> void:
		# 60% 중립 배경: 그라데이션 석고 벽 + 브러시드 메탈 질감 라커 (단색 면 금지)
		for wy_g in range(32, 92, 4):
			var wt: float = float(wy_g - 32) / 56.0
			draw_rect(Rect2(0.0, float(wy_g), 640.0, 4.0), Color("#EAECE6").lerp(Color("#EFE8D8"), wt))
		# 미세 수직 벽면 패널링 & 석고 질감
		for wx in range(0, 640, 32):
			draw_rect(Rect2(float(wx), 32.0, 1.0, 56.0), Color(0.55, 0.58, 0.60, 0.12))
			draw_rect(Rect2(float(wx) + 1.0, 32.0, 1.0, 56.0), Color(1.0, 1.0, 1.0, 0.18))
		for wy in range(38, 88, 6):
			for wx_d in range((wy * 7) % 24, 640, 24):
				draw_rect(Rect2(float(wx_d), float(wy), 8.0, 1.0), Color(0.68, 0.64, 0.56, 0.14))

		# 천장 조명 & 은은한 원뿔 빛줄기
		for lx in [128.0, 304.0]:
			draw_colored_polygon(PackedVector2Array([
				Vector2(lx - 22.0, 36.0), Vector2(lx + 22.0, 36.0),
				Vector2(lx + 54.0, 88.0), Vector2(lx - 54.0, 88.0)
			]), Color(1.0, 0.98, 0.90, 0.14))
			draw_rect(Rect2(lx - 24.0, 32.0, 48.0, 4.0), Color("#8090A0"))
			draw_rect(Rect2(lx - 20.0, 34.0, 40.0, 2.0), Color("#FFFDF9"))

		# 좌측 페넌트 + 우측 벽시계
		draw_colored_polygon(PackedVector2Array([
			Vector2(4.0, 44.0), Vector2(16.0, 48.0), Vector2(4.0, 52.0)
		]), Color("#94A3B8"))
		draw_line(Vector2(4.0, 42.0), Vector2(4.0, 56.0), WOOD_OUTLINE, 1.2)
		draw_rect(Rect2(6.0, 46.0, 4.0, 4.0), Color("#E2E8F0"))

		draw_rect(Rect2(401.0, 42.0, 16.0, 16.0), Color(0.15, 0.20, 0.28, 0.18))
		draw_rect(Rect2(400.0, 40.0, 16.0, 16.0), Color("#7B8B9C"))
		draw_rect(Rect2(401.0, 41.0, 14.0, 14.0), Color("#FAF8F2"))
		draw_rect(Rect2(407.0, 43.0, 2.0, 5.0), Color("#475569"))
		draw_rect(Rect2(407.0, 47.0, 4.0, 2.0), Color("#94A3B8"))

		# 브러시드 메탈 질감 미스트 슬레이트 사물함 6칸 + 바닥/우측 그림자
		var locker_w: float = 60.0
		var locker_h: float = 48.0
		var locker_x0: float = 20.0
		var locker_y0: float = 40.0
		var hp: Color = _data.get("home_prim", Color("#547D9F")) as Color
		var soft_jersey: Color = hp.lerp(Color("#CBD5E1"), 0.45)
		var l_hi: Color = Color("#DFE7ED")
		var l_sh: Color = Color("#93A3B1")

		draw_rect(Rect2(locker_x0 + 3.0, locker_y0 + 3.0, locker_w * 6.0 + 11.0, locker_h + 2.0), Color(0.16, 0.20, 0.26, 0.20))
		draw_rect(Rect2(locker_x0 - 1.0, locker_y0 - 1.0, locker_w * 6.0 + 12.0, locker_h + 2.0), Color("#7C8E9F"))
		draw_rect(Rect2(locker_x0, locker_y0, locker_w * 6.0 + 10.0, locker_h), l_sh)

		for i in range(6):
			var lx: float = locker_x0 + 2.0 + float(i) * (locker_w + 1.0)
			var is_open: bool = (i == 1 or i == 4)
			if is_open:
				# 내부 깊이 그라데이션 + 그림자
				for oy in range(0, int(locker_h) - 2, 4):
					var ot: float = float(oy) / (locker_h - 2.0)
					draw_rect(Rect2(lx, locker_y0 + 1.0 + float(oy), locker_w - 2.0, 4.0), Color("#758594").lerp(Color("#8E9EA9"), ot))
				draw_rect(Rect2(lx, locker_y0 + 1.0, locker_w - 2.0, 4.0), Color(0.10, 0.14, 0.20, 0.26))
				draw_rect(Rect2(lx + 4.0, locker_y0 + 10.0, locker_w - 10.0, 2.0), Color("#E2E8F0"))
				var jx: float = lx + 16.0
				var jy: float = locker_y0 + 13.0
				draw_rect(Rect2(jx - 3.0, jy, 22.0, 7.0), soft_jersey)
				draw_rect(Rect2(jx, jy + 2.0, 16.0, 14.0), soft_jersey)
				draw_rect(Rect2(jx + 4.0, jy + 4.0, 8.0, 3.0), Color("#E2E8F0"))
				draw_rect(Rect2(lx + 6.0, locker_y0 + 34.0, 18.0, 6.0), Color("#F8FAFC"))
				draw_rect(Rect2(lx + 6.0, locker_y0 + 36.0, 18.0, 2.0), Color("#CBD5E1"))
				draw_rect(Rect2(lx + 34.0, locker_y0 + 31.0, 9.0, 9.0), Color("#F8FAFC"))
				draw_rect(Rect2(lx + 34.0, locker_y0 + 35.0, 9.0, 2.0), Color("#94A3B8"))
				draw_rect(Rect2(lx + locker_w - 6.0, locker_y0 + 1.0, 4.0, locker_h - 2.0), l_hi)
			else:
				# 수직 메탈 광택 그라데이션 + 수평 브러시드 메탈 결
				for my_s in range(0, int(locker_h) - 2, 4):
					var mt: float = float(my_s) / (locker_h - 2.0)
					draw_rect(Rect2(lx, locker_y0 + 1.0 + float(my_s), locker_w - 2.0, 4.0), Color("#D2DCE4").lerp(Color("#B1C0CC"), mt))
				for g_y in range(4, int(locker_h) - 4, 6):
					draw_rect(Rect2(lx + 4.0, locker_y0 + float(g_y), locker_w - 10.0, 1.0), Color(1.0, 1.0, 1.0, 0.14))
					draw_rect(Rect2(lx + 8.0, locker_y0 + float(g_y) + 2.0, locker_w - 18.0, 1.0), Color(0.35, 0.42, 0.50, 0.10))
				draw_rect(Rect2(lx, locker_y0 + 1.0, locker_w - 2.0, 2.0), l_hi)
				draw_rect(Rect2(lx, locker_y0 + 1.0, 2.0, locker_h - 2.0), l_hi)
				draw_rect(Rect2(lx + locker_w - 4.0, locker_y0 + 1.0, 2.0, locker_h - 2.0), l_sh)
				draw_rect(Rect2(lx, locker_y0 + locker_h - 3.0, locker_w - 2.0, 2.0), Color("#8E9FAE"))
				for v_i in range(3):
					var vy: float = locker_y0 + 8.0 + float(v_i) * 4.0
					draw_rect(Rect2(lx + 10.0, vy, locker_w - 22.0, 2.0), Color("#8B9CAE"))
					draw_rect(Rect2(lx + 10.0, vy + 2.0, locker_w - 22.0, 1.0), l_hi)
				draw_rect(Rect2(lx + 20.0, locker_y0 + 22.0, 18.0, 6.0), Color("#F8FAFC"))
				draw_rect(Rect2(lx + 20.0, locker_y0 + 22.0, 18.0, 6.0), Color("#8C9EAE"), false, 1.0)
				draw_rect(Rect2(lx + locker_w - 11.0, locker_y0 + 29.0, 4.0, 8.0), Color("#F8FAFC"))
				draw_rect(Rect2(lx + locker_w - 10.0, locker_y0 + 31.0, 2.0, 4.0), Color("#7F91A3"))

		# 사물함 위 소품
		draw_rect(Rect2(44.0, 32.0, 28.0, 8.0), Color("#94A3B8"))
		draw_rect(Rect2(44.0, 32.0, 28.0, 8.0), Color("#64748B"), false, 1.0)
		draw_rect(Rect2(50.0, 35.0, 16.0, 2.0), Color("#E2E8F0"))
		draw_rect(Rect2(268.0, 32.0, 6.0, 8.0), Color("#B8C7D4"))
		draw_rect(Rect2(276.0, 33.0, 6.0, 7.0), Color("#B6CFC4"))

		# 오크 걸레받이 y: 88..92
		draw_rect(Rect2(0.0, 88.0, 640.0, 4.0), Color("#C2A784"))
		draw_rect(Rect2(0.0, 88.0, 640.0, 1.0), Color("#DDD0B8"))
		draw_rect(Rect2(0.0, 91.0, 640.0, 1.0), Color("#927756"))

	func _draw_wood_court_floor() -> void:
		# 60% 중립 배경: 입체 나뭇결·판재 톤 변화·광택이 살아있는 페일 오크 나무 바닥 (y: 92..292)
		var plank_h: float = 16.0
		var y_cur: float = 92.0
		var row_i: int = 0
		while y_cur < 292.0:
			var c_top: Color = Color("#EFE6D3") if (row_i % 2 == 0) else Color("#E9DEC7")
			var c_bot: Color = Color("#E1D4BA") if (row_i % 2 == 0) else Color("#DACBA9")
			if row_i >= 9:
				c_top = Color("#E1D5BC") if (row_i % 2 == 0) else Color("#DACCB0")
				c_bot = Color("#D2C2A2") if (row_i % 2 == 0) else Color("#CBB996")
			# 판재 상하 광택 4단 그라데이션
			for band in range(4):
				var bt: float = float(band) / 3.0
				draw_rect(Rect2(0.0, y_cur + float(band) * 4.0, 640.0, 4.0), c_top.lerp(c_bot, bt))
			draw_rect(Rect2(0.0, y_cur, 640.0, 1.0), Color(0.99, 0.97, 0.93, 0.62))
			draw_rect(Rect2(0.0, y_cur + plank_h - 1.0, 640.0, 1.0), Color("#C2B192"))
			var seam_off: float = float((row_i * 48) % 88)
			var sx: float = seam_off
			var seg_i: int = 0
			while sx < 640.0:
				# 개별 판재 미세 톤 변주 (단색 느낌 제거)
				if ((row_i + seg_i) % 3) == 0:
					draw_rect(Rect2(sx + 1.0, y_cur + 1.0, 86.0, plank_h - 2.0), Color(0.65, 0.54, 0.38, 0.06))
				elif ((row_i + seg_i) % 3) == 1:
					draw_rect(Rect2(sx + 1.0, y_cur + 1.0, 86.0, plank_h - 2.0), Color(1.0, 0.98, 0.92, 0.08))
				# 이음매 & 입체 베벨
				draw_rect(Rect2(sx, y_cur + 1.0, 1.0, plank_h - 2.0), Color("#C2B192"))
				draw_rect(Rect2(sx + 1.0, y_cur + 1.0, 1.0, plank_h - 2.0), Color(1.0, 0.98, 0.94, 0.35))
				# 다층 나뭇결 결선 + 옹이 포인트
				draw_rect(Rect2(sx + 8.0, y_cur + 4.0, 26.0, 1.0), Color(0.64, 0.54, 0.39, 0.24))
				draw_rect(Rect2(sx + 20.0, y_cur + 7.0, 34.0, 1.0), Color(0.68, 0.58, 0.42, 0.16))
				draw_rect(Rect2(sx + 46.0, y_cur + 11.0, 24.0, 1.0), Color(0.99, 0.97, 0.91, 0.42))
				if ((row_i * 5 + seg_i * 3) % 7) == 0:
					draw_rect(Rect2(sx + 38.0, y_cur + 6.0, 5.0, 2.0), Color(0.62, 0.51, 0.36, 0.25))
				sx += 88.0
				seg_i += 1
			y_cur += plank_h
			row_i += 1

		# 벽면 아래 바닥 접지 앰비언트 오클루전 그림자 + 중앙 체육관 조명 풀
		draw_rect(Rect2(0.0, 92.0, 640.0, 4.0), Color(0.32, 0.26, 0.18, 0.16))
		draw_rect(Rect2(0.0, 96.0, 640.0, 5.0), Color(0.32, 0.26, 0.18, 0.07))
		_draw_ellipse_fill(Vector2(212.0, 174.0), 185.0, 72.0, Color(1.0, 0.98, 0.91, 0.13))

		# 우리 팀 코트 구역 (x: 8..416 -> 우측 전술 보드 x=432와 정확히 16px 그룹 간격)
		var paint_c: Color = Color(1.0, 0.995, 0.98, 0.66)
		draw_rect(Rect2(8.0, 96.0, 408.0, 152.0), paint_c, false, 2.0)
		draw_rect(Rect2(8.0, 148.0, 408.0, 2.0), paint_c)
		draw_string(_font_r, Vector2(16.0, 108.0), "후위", HORIZONTAL_ALIGNMENT_LEFT, 36.0, FONT_SUB, Color("#857560"))
		draw_string(_font_r, Vector2(16.0, 160.0), "전위", HORIZONTAL_ALIGNMENT_LEFT, 36.0, FONT_SUB, Color("#857560"))

	func _draw_tactical_board() -> void:
		# 30% 구조 패널: 우측 전술 보드 + 2중 소프트 패널 그림자 + 칠판 그라데이션 질감
		var bx: float = 432.0
		var by: float = 40.0
		var bw: float = 200.0
		var bh: float = 208.0

		draw_rect(Rect2(bx + 5.0, by + 7.0, bw, bh), Color(0.14, 0.11, 0.08, 0.14))
		draw_rect(Rect2(bx + 2.0, by + 4.0, bw, bh), Color(0.14, 0.11, 0.08, 0.24))
		draw_rect(Rect2(bx, by, bw, bh), Color("#6E583E"))
		draw_rect(Rect2(bx + 1.0, by + 1.0, bw - 2.0, bh - 2.0), Color("#B89A72"))
		draw_rect(Rect2(bx + 2.0, by + 2.0, bw - 4.0, 2.0), Color("#DFC9A4"))
		# 칠판 상하 슬레이트 그라데이션 + 분필 얼룩 질감
		for sby in range(0, int(bh) - 8, 8):
			var st_g: float = float(sby) / (bh - 8.0)
			draw_rect(Rect2(bx + 4.0, by + 4.0 + float(sby), bw - 8.0, 8.0), Color("#3B6159").lerp(Color("#2A4842"), st_g))
		draw_rect(Rect2(bx + 4.0, by + 4.0, bw - 8.0, 3.0), Color(0.05, 0.12, 0.10, 0.24))

		for cy in range(int(by) + 12, int(by + bh) - 8, 12):
			for cx in range(int(bx) + 12, int(bx + bw) - 8, 16):
				if ((cx * 3 + cy * 5) % 4) == 0:
					draw_rect(Rect2(float(cx), float(cy), 4.0, 1.0), Color(0.92, 0.97, 0.95, 0.08))

		var opp_n: String = str(_data.get("opp_name", "상대 구단"))
		var opp_p: Color = (_data.get("opp_prim", Color("#9E5D66")) as Color).lerp(Color("#64748B"), 0.25)
		var opp_s: Color = _data.get("opp_sec", Color("#CBD5E1")) as Color
		var opp_l: String = str(_data.get("opp_letter", "A"))
		ThemePreset.draw_club_emblem(self, Vector2(bx + 16.0, by + 16.0), 8.0, opp_p, opp_s, opp_l, _font_px)
		draw_string(_font_b, Vector2(bx + 28.0, by + 20.0), opp_n, HORIZONTAL_ALIGNMENT_LEFT, 160.0, FONT_SUB, Color("#E8F1EE"))

		var cx0: float = bx + 8.0
		var cy0: float = by + 28.0
		var cw: float = bw - 16.0
		var ch: float = 128.0
		draw_rect(Rect2(cx0, cy0, cw, 2.0), Color("#D6CB8E"))
		draw_rect(Rect2(cx0, cy0, cw, ch), Color(0.94, 0.97, 0.96, 0.35), false, 1.0)
		var atk_y: float = cy0 + 72.0
		var dx: float = cx0 + 4.0
		while dx < cx0 + cw - 4.0:
			draw_rect(Rect2(dx, atk_y, 6.0, 1.0), Color(0.94, 0.97, 0.96, 0.34))
			dx += 10.0

		draw_string(_font_r, Vector2(cx0 + 4.0, cy0 + 12.0), "전위", HORIZONTAL_ALIGNMENT_LEFT, cw - 8.0, FONT_SUB, Color("#CBDAD5"))
		draw_string(_font_r, Vector2(cx0 + 4.0, atk_y + 12.0), "후위", HORIZONTAL_ALIGNMENT_LEFT, cw - 8.0, FONT_SUB, Color("#B4CAC3"))

		var opp_items: Array = _data.get("opponents", []) as Array
		var weak_idx: int = int(_data.get("weak_slot_idx", 1))
		for spec in OPP_MAGNET_LAYOUT:
			var s_i: int = int(spec["slot"])
			var mx: float = float(spec["x"])
			var my: float = float(spec["y"])
			var item: Dictionary = {}
			for cand in opp_items:
				var cd: Dictionary = cand as Dictionary
				if int(cd.get("slot_idx", -1)) == s_i:
					item = cd
					break
			if item.is_empty():
				continue

			var is_front: bool = bool(item.get("is_front", false))
			var is_weak: bool = (is_front and s_i == weak_idx)
			var pos_s: String = str(item.get("pos", "OH"))
			var s_name: String = str(item.get("short_name", ""))

			if is_weak:
				var pulse: float = 0.72 + 0.24 * sin(_t * 4.5)
				draw_rect(Rect2(mx - 22.0, my - 12.0, 44.0, 40.0), Color(0.96, 0.62, 0.04, pulse), false, 1.5)
				draw_string(_font_b, Vector2(mx - 22.0, my - 14.0), "약점", HORIZONTAL_ALIGNMENT_CENTER, 44.0, FONT_SUB, Color("#FBBF24"))

			var m_col: Color = Color("#9F5E68") if is_front else Color("#587896")
			draw_circle(Vector2(mx + 1.5, my + 2.0), 10.0, Color(0.05, 0.12, 0.10, 0.36))
			draw_circle(Vector2(mx, my), 10.0, m_col)
			draw_circle(Vector2(mx, my - 3.5), 5.0, Color(1.0, 1.0, 1.0, 0.18))
			draw_arc(Vector2(mx, my), 10.0, 0.0, TAU, 20, Color("#243E38"), 1.0)

			draw_string(_font_b, Vector2(mx - 12.0, my + 4.0), pos_s, HORIZONTAL_ALIGNMENT_CENTER, 24.0, FONT_SUB, Color("#F8FAFC"))
			draw_string(_font_r, Vector2(mx - 28.0, my + 22.0), s_name, HORIZONTAL_ALIGNMENT_CENTER, 56.0, FONT_SUB, Color("#DDECE8"))

			_opp_hit_rects.append({
				"rect": Rect2(mx - 24.0, my - 16.0, 48.0, 48.0),
				"player": item["player"]
			})

		# 하단 메모 (스탯 숫자 3축 분리 + 그림자)
		var nx: float = bx + 8.0
		var ny: float = by + 164.0
		var nw: float = bw - 16.0
		var nh: float = 36.0
		draw_rect(Rect2(nx + 2.0, ny + 3.0, nw, nh), Color(0.05, 0.12, 0.10, 0.28))
		draw_rect(Rect2(nx, ny, nw, nh), Color("#F6F1DF"))
		draw_rect(Rect2(nx, ny, nw, 3.0), Color("#E2D6B2"))
		draw_rect(Rect2(nx + 8.0, ny + 20.0, nw - 16.0, 1.0), Color("#E3D8BC"))
		draw_rect(Rect2(nx + nw * 0.5 - 3.0, ny - 3.0, 6.0, 6.0), Color("#7F674A"))
		draw_rect(Rect2(nx + nw * 0.5 - 2.0, ny - 2.0, 4.0, 4.0), Color("#DC2626"))

		var weak_blk: int = int(_data.get("weak_blk", 70))
		draw_string(_font_r, Vector2(nx + 8.0, ny + 15.0), "약점 %d번 · BLK" % [weak_idx + 1], HORIZONTAL_ALIGNMENT_LEFT, 112.0, FONT_SUB, Color("#786B58"))
		draw_string(_font_b, Vector2(nx + nw - 48.0, ny + 16.0), "%d" % weak_blk, HORIZONTAL_ALIGNMENT_RIGHT, 40.0, FONT_NAME, Color("#B91C1C"))
		draw_string(_font_r, Vector2(nx + 8.0, ny + 31.0), "자석 터치=상대 상세", HORIZONTAL_ALIGNMENT_LEFT, nw - 16.0, FONT_SUB, Color("#8A7D6A"))

		draw_rect(Rect2(bx + 8.0, by + bh - 4.0, bw - 16.0, 4.0), Color("#CBD5E1"))
		draw_rect(Rect2(bx + 8.0, by + bh - 4.0, bw - 16.0, 1.0), Color("#F8FAFC"))
		draw_rect(Rect2(bx + 8.0, by + bh, bw - 16.0, 1.0), Color("#7F674A"))

	func _draw_home_starters() -> void:
		# 주인공: 우리 팀 선발 6인 (타원 그림자 + 부드러운 1~2px idle 호흡 + 반투명 어두운 유리 이름표 + 흰 글자)
		var starters: Array = _data.get("starters", []) as Array
		var sel_slot: int = int(_data.get("selected_slot", -1))
		var sel_bid: String = str(_data.get("selected_bench_id", ""))
		var hp: Color = _data.get("home_prim", Color("#3B82C4")) as Color
		var hs: Color = _data.get("home_sec", Color("#93C5FD")) as Color

		for spec in STARTER_LAYOUT:
			var s_idx: int = int(spec["slot"])
			var fx: float = float(spec["x"])
			var fy: float = float(spec["y"])
			var item: Dictionary = {}
			for cand in starters:
				var cd: Dictionary = cand as Dictionary
				if int(cd.get("slot_idx", -1)) == s_idx:
					item = cd
					break
			if item.is_empty():
				continue

			var is_sel: bool = (s_idx == sel_slot)
			var awaiting_swap: bool = (sel_bid != "")
			var pos_s: String = str(item.get("pos", "OH"))
			var s_name: String = str(item.get("short_name", ""))
			var stam: int = int(item.get("stamina", 100))
			var unavail: int = int(item.get("unavail", 0))
			var vis: Dictionary = item.get("vis", {}) as Dictionary

			if is_sel:
				var p_grow: float = roundf(sin(_t * 6.0) * 2.0)
				_draw_ellipse_fill(Vector2(fx, fy + 1.0), 30.0 + p_grow, 7.5, Color("#F9731655"))
				draw_arc(Vector2(fx, fy + 1.0), 22.0, 0.0, TAU, 24, Color("#F97316"), 1.5)
			elif awaiting_swap:
				var pulse_a: float = 0.45 + 0.30 * sin(_t * 5.0 + float(s_idx))
				_draw_ellipse_fill(Vector2(fx, fy + 1.0), 26.0, 6.5, Color(0.33, 0.49, 0.62, pulse_a * 0.40))

			var j_col: Color = Color("#4F8575") if pos_s == "L" else hp
			var skin_c: Color = vis.get("skin_col", Color("#F4C49B")) as Color
			var hair_c: Color = vis.get("hair_col", Color("#1F2430")) as Color
			var hair_s: int = int(vis.get("hair_style", 0))
			var acc_s: int = int(vis.get("accessory", 0))
			var pose_s: String = "set" if is_sel else "idle"
			var hop_sel: float = roundf(-absf(sin(_t * 6.0)) * 3.0) if is_sel else 0.0
			var idle_hop: float = roundf(sin((_t + float(s_idx) * 0.75) * 2.1) * 1.6) if pose_s == "idle" else 0.0

			CourtRenderer.draw_sd_character_sprite(
				self,
				Vector2(fx, fy + hop_sel),
				j_col,
				j_col.darkened(0.26),
				hs,
				INK_OUTLINE,
				skin_c,
				hair_c,
				1.0,
				pose_s,
				2.45,
				hair_s,
				acc_s,
				_t + float(s_idx) * 0.75,
				true,
				-1,
				1.65,
				vis
			)

			_draw_jersey_digit(fx, fy + hop_sel + idle_hop - 21.0, s_idx + 1)

			# 반투명 어두운 이름표 (흰 상자 제거 -> 반투명 짙은 슬레이트 + 흰 글자 + 소프트 그림자)
			var nw: float = 92.0
			var nh: float = 28.0
			var nx: float = roundf(fx - 32.0)
			var ny: float = roundf(fy + 4.0)
			var tag_bg: Color = Color(0.32, 0.14, 0.05, 0.88) if is_sel else (Color(0.11, 0.21, 0.34, 0.84) if awaiting_swap else Color(0.08, 0.13, 0.21, 0.80))
			var tag_bd: Color = Color("#F97316") if is_sel else (Color("#7DD3FC") if awaiting_swap else Color(1.0, 1.0, 1.0, 0.22))

			_draw_round_rect(Rect2(nx + 1.0, ny + 3.0, nw, nh), 6.0, Color(0.04, 0.06, 0.10, 0.30))
			_draw_round_rect(Rect2(nx, ny, nw, nh), 6.0, tag_bg, tag_bd, 1.5 if (is_sel or awaiting_swap) else 1.0)
			draw_rect(Rect2(nx + 5.0, ny + 1.0, nw - 10.0, 1.0), Color(1.0, 1.0, 1.0, 0.18))

			var p_col: Color = POS_COLORS.get(pos_s, Color("#547D9F")) as Color
			var badge_c: Vector2 = Vector2(roundf(fx - 48.0), ny + 14.0)
			if is_sel:
				draw_arc(badge_c, 14.0, 0.0, TAU, 24, Color("#F59E0B"), 2.0)
			_draw_round_pos_badge(badge_c, 12.0, p_col, Color("#F97316") if is_sel else Color(1.0, 1.0, 1.0, 0.38), pos_s)

			var name_txt: String = "%s Lv.%d" % [s_name, int(item.get("level", 1))] + ("!" if unavail > 0 else "")
			var name_col: Color = Color("#FCA5A5") if unavail > 0 else Color("#FFFFFF")
			draw_string(_font_b, Vector2(nx + 4.0, ny + 15.0), name_txt, HORIZONTAL_ALIGNMENT_CENTER, nw - 8.0, FONT_NAME, Color(0.02, 0.04, 0.08, 0.65))
			draw_string(_font_b, Vector2(nx + 4.0, ny + 14.0), name_txt, HORIZONTAL_ALIGNMENT_CENTER, nw - 8.0, FONT_NAME, name_col)

			var gx: float = nx + 8.0
			var gy: float = ny + 19.0
			var gw: float = nw - 16.0
			var st_ratio: float = clampf(float(stam) / 100.0, 0.0, 1.0)
			var st_col: Color = Color("#52B788") if stam >= 65 else (Color("#E9B44C") if stam >= 40 else Color("#EF4444"))
			_draw_round_rect(Rect2(gx, gy, gw, 5.0), 2.5, Color(0.03, 0.05, 0.09, 0.65), Color(1.0, 1.0, 1.0, 0.16), 1.0)
			var fill_w: float = maxf(0.0, roundf((gw - 2.0) * st_ratio))
			if fill_w > 0.0:
				draw_rect(Rect2(gx + 1.0, gy + 1.0, fill_w, 3.0), st_col)

			_starter_hit_rects.append({
				"slot_idx": s_idx,
				"player": item["player"],
				"body_rect": Rect2(fx - 60.0, fy - 64.0, 120.0, 96.0)
			})

	func _draw_wooden_bench_and_players() -> void:
		# 30% 구조 패널: 월넛 벤치 + 바닥 드롭 그림자 + 타원 착석 그림자 + 반투명 어두운 벤치 명찰
		draw_rect(Rect2(10.0, 286.0, 620.0, 8.0), Color(0.14, 0.10, 0.06, 0.20))
		var bench_y: float = 276.0
		for post_x in [16.0, 212.0, 412.0, 612.0]:
			draw_rect(Rect2(post_x, 264.0, 4.0, 12.0), Color("#7D8A97"))
			draw_rect(Rect2(post_x + 1.0, 264.0, 2.0, 12.0), Color("#CBD5E1"))
		draw_rect(Rect2(8.0, 264.0, 624.0, 6.0), Color("#BFA07A"))
		draw_rect(Rect2(8.0, 264.0, 624.0, 2.0), Color("#DFC9A6"))
		draw_rect(Rect2(8.0, 264.0, 624.0, 6.0), Color("#735C41"), false, 1.0)

		for by_s in range(0, 12, 3):
			var bt: float = float(by_s) / 9.0
			draw_rect(Rect2(8.0, bench_y + float(by_s), 624.0, 3.0), Color("#D8BC96").lerp(Color("#B29169"), bt))
		draw_rect(Rect2(8.0, bench_y, 624.0, 2.0), Color("#E8D6B8"))
		draw_rect(Rect2(8.0, bench_y, 624.0, 12.0), Color("#735C41"), false, 1.0)
		for bx_g in range(16, 624, 48):
			draw_rect(Rect2(float(bx_g), bench_y + 4.0, 22.0, 1.0), Color(0.55, 0.42, 0.28, 0.28))
			draw_rect(Rect2(float(bx_g) + 24.0, bench_y + 7.0, 16.0, 1.0), Color(0.95, 0.89, 0.78, 0.34))

		for ay_s in range(0, 36, 6):
			var at: float = float(ay_s) / 30.0
			draw_rect(Rect2(8.0, 288.0 + float(ay_s), 624.0, 6.0), Color("#9E8260").lerp(Color("#876D4D"), at))
		draw_rect(Rect2(8.0, 288.0, 624.0, 3.0), Color(0.18, 0.13, 0.08, 0.26))
		for leg_x in [16.0, 212.0, 412.0, 612.0]:
			draw_rect(Rect2(leg_x, 288.0, 12.0, 36.0), Color("#856B4B"))
			draw_rect(Rect2(leg_x + 2.0, 288.0, 2.0, 36.0), Color("#AE926C"))
			draw_rect(Rect2(leg_x, 288.0, 12.0, 36.0), Color("#695238"), false, 1.0)

		var bench_items: Array = _data.get("bench", []) as Array
		var sel_slot: int = int(_data.get("selected_slot", -1))
		var sel_bid: String = str(_data.get("selected_bench_id", ""))
		var hp: Color = _data.get("home_prim", Color("#3B82C4")) as Color
		var hs: Color = _data.get("home_sec", Color("#93C5FD")) as Color

		var count: int = bench_items.size()
		var stride: float = BENCH_STRIDE if count > 7 else (624.0 / maxf(1.0, float(maxi(count, 7))))
		var start_x: float = BENCH_ORIGIN_X if count > 7 else (8.0 + stride * 0.5)

		for idx in range(count):
			var item: Dictionary = bench_items[idx] as Dictionary
			var bx: float = roundf(start_x + float(idx) * stride - bench_scroll_x)
			if bx < -40.0 or bx > 680.0:
				continue

			var bid: String = str(item.get("pid", ""))
			var pos_s: String = str(item.get("pos", "OH"))
			var s_name: String = str(item.get("short_name", ""))
			var stam: int = int(item.get("stamina", 100))
			var unavail: int = int(item.get("unavail", 0))
			var vis: Dictionary = item.get("vis", {}) as Dictionary
			var is_sel: bool = (bid == sel_bid)
			var ready_swap: bool = (sel_slot >= 0 and unavail <= 0 and not is_sel)

			if is_sel:
				_draw_ellipse_fill(Vector2(bx, bench_y + 6.0), 20.0, 5.0, Color("#F97316AA"))
			elif ready_swap:
				var pa: float = 0.45 + 0.30 * sin(_t * 5.0 + float(idx))
				_draw_ellipse_fill(Vector2(bx, bench_y + 6.0), 19.0, 4.5, Color(0.33, 0.55, 0.72, pa * 0.55))
			else:
				_draw_ellipse_fill(Vector2(bx, bench_y + 6.0), 16.0, 4.2, Color(0.11, 0.07, 0.04, 0.38))

			var j_col: Color = Color("#4F8575") if pos_s == "L" else hp
			var skin_c: Color = vis.get("skin_col", Color("#F4C49B")) as Color
			var hair_c: Color = vis.get("hair_col", Color("#1F2430")) as Color
			var hair_s: int = int(vis.get("hair_style", 0))
			var acc_s: int = int(vis.get("accessory", 0))
			var sit_bob: float = roundf(sin(_t * 2.1 + float(idx) * 0.85) * 1.1)
			var seat_y: float = 288.0 + (roundf(-absf(sin(_t * 7.0)) * 2.0) if is_sel else sit_bob)

			CourtRenderer.draw_sd_character_sprite(
				self,
				Vector2(bx, seat_y),
				j_col,
				j_col.darkened(0.26),
				hs,
				INK_OUTLINE,
				skin_c,
				hair_c,
				1.0,
				"set" if is_sel else "idle",
				1.48,
				hair_s,
				acc_s,
				_t + float(idx) * 0.6,
				false,
				-1,
				1.55,
				vis
			)

			draw_rect(Rect2(bx - 5.0, 288.0, 4.0, 3.0), Color("#F8FAFC"))
			draw_rect(Rect2(bx + 1.0, 288.0, 4.0, 3.0), Color("#F8FAFC"))
			draw_rect(Rect2(bx - 5.0, 290.0, 4.0, 1.0), Color("#94A3B8"))
			draw_rect(Rect2(bx + 1.0, 290.0, 4.0, 1.0), Color("#94A3B8"))

			if is_sel:
				var ay: float = 248.0 + roundf(sin(_t * 8.0) * 2.0)
				draw_colored_polygon(PackedVector2Array([
					Vector2(bx - 5.0, ay), Vector2(bx + 5.0, ay), Vector2(bx, ay + 5.0)
				]), Color("#F59E0B"))

			# 반투명 어두운 벤치 명찰 (흰/베이지 박스 제거 -> 반투명 짙은 슬레이트 + 흰 글자)
			var tw: float = 60.0
			var th: float = 24.0
			var tx: float = roundf(bx - 16.0)
			var ty: float = 294.0
			var t_bg: Color = Color(0.32, 0.14, 0.05, 0.86) if is_sel else (Color(0.11, 0.21, 0.34, 0.80) if ready_swap else Color(0.09, 0.13, 0.21, 0.74))
			var t_bd: Color = Color("#F97316") if is_sel else (Color("#7DD3FC") if ready_swap else Color(1.0, 1.0, 1.0, 0.18))
			_draw_round_rect(Rect2(tx + 1.0, ty + 2.0, tw, th), 5.0, Color(0.04, 0.06, 0.10, 0.30))
			_draw_round_rect(Rect2(tx, ty, tw, th), 5.0, t_bg, t_bd, 1.5 if (is_sel or ready_swap) else 1.0)
			draw_rect(Rect2(tx + 5.0, ty + 1.0, tw - 10.0, 1.0), Color(1.0, 1.0, 1.0, 0.16))

			var pc_raw: Color = POS_COLORS.get(pos_s, Color("#547D9F")) as Color
			var pc_soft: Color = pc_raw.lerp(Color("#64748B"), 0.18)
			var b_badge_c: Vector2 = Vector2(roundf(bx - 28.0), ty + 12.0)
			_draw_round_pos_badge(b_badge_c, 10.0, pc_soft, Color(1.0, 1.0, 1.0, 0.30), pos_s)

			var b_name: String = "%s Lv.%d" % [s_name, int(item.get("level", 1))] + ("!" if unavail > 0 else "")
			var b_col: Color = Color("#FCA5A5") if unavail > 0 else Color("#F8FAFC")
			draw_string(_font_b, Vector2(tx + 4.0, ty + 13.0), b_name, HORIZONTAL_ALIGNMENT_CENTER, tw - 8.0, FONT_SUB, Color(0.02, 0.04, 0.08, 0.55))
			draw_string(_font_b, Vector2(tx + 4.0, ty + 12.0), b_name, HORIZONTAL_ALIGNMENT_CENTER, tw - 8.0, FONT_SUB, b_col)

			var st_r: float = clampf(float(stam) / 100.0, 0.0, 1.0)
			var st_c: Color = Color("#52B788") if stam >= 65 else (Color("#E9B44C") if stam >= 40 else Color("#EF4444"))
			_draw_round_rect(Rect2(tx + 6.0, ty + 16.0, tw - 12.0, 4.0), 2.0, Color(0.03, 0.05, 0.09, 0.62), Color(1.0, 1.0, 1.0, 0.14), 1.0)
			var bf_w: float = maxf(0.0, roundf((tw - 14.0) * st_r))
			if bf_w > 0.0:
				draw_rect(Rect2(tx + 7.0, ty + 17.0, bf_w, 2.0), st_c)

			_bench_hit_rects.append({
				"pid": bid,
				"unavail": unavail,
				"player": item["player"],
				"body_rect": Rect2(bx - 42.0, 256.0, 84.0, 68.0)
			})

		var max_sc: float = float(_data.get("bench_max_scroll_x", 0.0))
		if max_sc > 1.0:
			if bench_scroll_x > 2.0:
				draw_rect(Rect2(4.0, 272.0, 16.0, 20.0), Color("#2F4866D8"))
				draw_string(_font_px, Vector2(4.0, 286.0), "◀", HORIZONTAL_ALIGNMENT_CENTER, 16.0, FONT_SUB, Color("#F8FAFC"))
			if bench_scroll_x < max_sc - 2.0:
				draw_rect(Rect2(620.0, 272.0, 16.0, 20.0), Color("#2F4866D8"))
				draw_string(_font_px, Vector2(620.0, 286.0), "▶", HORIZONTAL_ALIGNMENT_CENTER, 16.0, FONT_SUB, Color("#F8FAFC"))

	func _draw_vignette() -> void:
		# 화면 가장자리 비네팅 (중앙 선발 6인과 경기 출전 CTA로 시선 집중)
		for step in range(6):
			var t_v: float = float(6 - step) / 6.0
			var alpha: float = t_v * t_v * 0.17
			var band: float = 11.0
			var inset: float = float(step) * band
			var vc: Color = Color(0.04, 0.07, 0.13, alpha)
			draw_rect(Rect2(inset, 32.0, band, 292.0), vc)
			draw_rect(Rect2(640.0 - inset - band, 32.0, band, 292.0), vc)
			draw_rect(Rect2(0.0, 32.0 + float(step) * 5.0, 640.0, 5.0), Color(0.04, 0.07, 0.13, alpha * 0.80))
			draw_rect(Rect2(0.0, 324.0 - float(step + 1) * 6.0, 640.0, 6.0), Color(0.04, 0.07, 0.13, alpha * 0.90))

	func _draw_bottom_arcade_dock() -> void:
		# 도크 상단 소프트 그림자 + 그라데이션 슬레이트 도크 (y: 324..360)
		draw_rect(Rect2(0.0, 320.0, 640.0, 4.0), Color(0.05, 0.08, 0.14, 0.22))
		for dy_g in range(324, 360, 4):
			var dt_g: float = float(dy_g - 324) / 32.0
			draw_rect(Rect2(0.0, float(dy_g), 640.0, 4.0), Color("#344F6F").lerp(Color("#22364E"), dt_g))
		draw_rect(Rect2(0.0, 324.0, 640.0, 2.0), Color("#6C8CAE"))
		for dy in range(328, 356, 4):
			for dx in range(8, 632, 8):
				draw_rect(Rect2(float(dx), float(dy), 2.0, 1.0), Color(1.0, 1.0, 1.0, 0.05))

		# 좌측 차분한 보조 안내 바 (둥근 반투명 다크 바)
		var mode: String = str(_data.get("status_mode", "idle"))
		var msg: String = str(_data.get("status_msg", "터치=교체 선택 · 재터치=상세"))
		var box_bg: Color = Color(0.09, 0.15, 0.24, 0.75) if mode == "idle" else Color(0.14, 0.24, 0.38, 0.88)
		var box_bd: Color = Color("#F59E0B") if mode != "idle" else Color(1.0, 1.0, 1.0, 0.16)
		_draw_round_rect(Rect2(8.0, 332.0, 200.0, BTN_SUB_H), 8.0, box_bg, box_bd, 1.0)
		draw_circle(Vector2(18.0, 344.0), 2.5, Color("#F59E0B") if mode != "idle" else Color("#94A3B8"))
		draw_string(_font_r, Vector2(26.0, 348.0), msg, HORIZONTAL_ALIGNMENT_LEFT, 174.0, FONT_SUB, Color("#E2E8F0"))



## ---------------------------------------------------------------------------
## 매치데이 4초 풀 선수단 입장 세리머니 캔버스
## 0.0~1.4s 터널 입장 -> 1.4~2.5s 네트 도열 & 인사 -> 2.5~3.55s 로테이션 전개 -> 3.55~4.0s 개시 휘슬
## ---------------------------------------------------------------------------
class _MatchIntroCanvas extends Control:
	var home_name: String = "와일드카드 VC"
	var away_name: String = "상대 구단"
	var home_prim: Color = Color("#2563EB")
	var home_sec: Color = Color("#38BDF8")
	var home_letter: String = "W"
	var away_prim: Color = Color("#E11D48")
	var away_sec: Color = Color("#FDA4AF")
	var away_letter: String = "A"
	var home_roster: Array[Dictionary] = []
	var away_roster: Array[Dictionary] = []
	var sfx_callback: Callable = Callable()

	var _t: float = 0.0
	var _cheer_played: bool = false
	var _whistle_played: bool = false
	var _font_b: Font = ThemePreset.create_korean_font(true)
	var _font_px: Font = ThemePreset.create_pixel_font(true)

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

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
		home_roster = h_list
		away_roster = a_list
		_t = 0.0
		_cheer_played = false
		_whistle_played = false
		queue_redraw()

	func step_time(dt: float) -> void:
		_t += dt
		if not _cheer_played and _t >= 0.35:
			_cheer_played = true
			if sfx_callback.is_valid():
				sfx_callback.call("cheer")
		if not _whistle_played and _t >= 3.50:
			_whistle_played = true
			if sfx_callback.is_valid():
				sfx_callback.call("whistle")
		queue_redraw()

	func _ease_out(x: float) -> float:
		var c: float = clampf(x, 0.0, 1.0)
		return 1.0 - pow(1.0 - c, 3.0)

	func _ease_in_out(x: float) -> float:
		var c: float = clampf(x, 0.0, 1.0)
		return c * c * (3.0 - 2.0 * c)

	func _draw() -> void:
		# 1. 아레나 스타디움 배경 & 관중석 & 카메라 플래시
		draw_rect(Rect2(0.0, 0.0, 640.0, 360.0), Color("#0F1A30"))
		draw_rect(Rect2(0.0, 0.0, 640.0, 96.0), Color("#091122"))
		for r_i in range(3):
			var sy: float = 52.0 + float(r_i) * 14.0
			draw_rect(Rect2(0.0, sy, 640.0, 2.0), Color("#1E2F52"))
			for c_i in range(28):
				var cx: float = 12.0 + float(c_i) * 23.0 + float(r_i % 2) * 11.0
				var bob: float = absf(sin(_t * 6.0 + float(c_i) * 0.7)) * 2.0
				var fan_col: Color = home_prim.darkened(0.35) if cx < 320.0 else away_prim.darkened(0.35)
				draw_rect(Rect2(cx, sy - 6.0 - bob, 7.0, 6.0), fan_col)
				var fl: float = sin(_t * 9.5 + float(c_i) * 2.3 + float(r_i) * 1.7)
				if fl > 0.94:
					draw_rect(Rect2(cx - 2.0, sy - 8.0, 11.0, 2.0), Color("#FEF08A"))
					draw_rect(Rect2(cx + 2.0, sy - 12.0, 2.0, 10.0), Color("#FEF08A"))

		# 2. 좌/우 선수 입장 터널 아치
		draw_rect(Rect2(0.0, 118.0, 28.0, 178.0), Color("#060B16"))
		draw_rect(Rect2(28.0, 118.0, 4.0, 178.0), home_sec)
		draw_rect(Rect2(612.0, 118.0, 28.0, 178.0), Color("#060B16"))
		draw_rect(Rect2(608.0, 118.0, 4.0, 178.0), away_sec)

		# 3. 브로드캐스트 배구 코트 바닥 (y=114..314)
		draw_rect(Rect2(32.0, 114.0, 576.0, 200.0), Color("#1E3A5F"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(72.0, 126.0), Vector2(568.0, 126.0),
			Vector2(606.0, 304.0), Vector2(34.0, 304.0)
		]), Color("#D69E5C"))
		for stripe_i in range(5):
			var by: float = 132.0 + float(stripe_i) * 34.0
			draw_rect(Rect2(68.0 - float(stripe_i) * 6.0, by, 504.0 + float(stripe_i) * 12.0, 14.0), Color(0.75, 0.50, 0.25, 0.30))

		# 코트 라인 (외곽선 + 어택라인 + 중앙선)
		var l_col: Color = Color("#FFFDF7")
		draw_line(Vector2(72.0, 126.0), Vector2(568.0, 126.0), l_col, 2.0)
		draw_line(Vector2(34.0, 304.0), Vector2(606.0, 304.0), l_col, 2.5)
		draw_line(Vector2(72.0, 126.0), Vector2(34.0, 304.0), l_col, 2.5)
		draw_line(Vector2(568.0, 126.0), Vector2(606.0, 304.0), l_col, 2.5)
		draw_line(Vector2(236.0, 126.0), Vector2(226.0, 304.0), Color(1.0, 1.0, 1.0, 0.72), 2.0)
		draw_line(Vector2(404.0, 126.0), Vector2(414.0, 304.0), Color(1.0, 1.0, 1.0, 0.72), 2.0)
		draw_line(Vector2(320.0, 126.0), Vector2(320.0, 304.0), l_col, 2.5)

		# 양쪽 코트 바닥 팀 로고: 인사 단계에 코트가 비어 보이지 않게 크게 표시
		# 입장 중 페이드인 -> 인사(1.4~2.5s) 최대 -> 포지션 전개 때 옅어짐
		var emblem_alpha: float = 0.0
		if _t < 1.40:
			emblem_alpha = _ease_out(clampf(_t / 1.10, 0.0, 1.0)) * 0.55
		elif _t < 2.50:
			emblem_alpha = 0.92
		elif _t < 3.55:
			emblem_alpha = lerpf(0.92, 0.30, _ease_in_out(clampf((_t - 2.50) / 1.05, 0.0, 1.0)))
		else:
			emblem_alpha = 0.30
		var emblem_scale: float = 0.82 + 0.18 * _ease_out(clampf(_t / 1.40, 0.0, 1.0))
		_draw_court_floor_emblem(Vector2(178.0, 214.0), home_prim, home_sec, home_letter, home_name, emblem_alpha, emblem_scale)
		_draw_court_floor_emblem(Vector2(462.0, 214.0), away_prim, away_sec, away_letter, away_name, emblem_alpha, emblem_scale)

		# 중앙 네트 (입장 연출의 중심 축)
		draw_rect(Rect2(318.0, 102.0, 4.0, 206.0), Color("#E2E8F0"))
		for ny in range(114, 302, 10):
			draw_rect(Rect2(314.0, float(ny), 12.0, 1.0), Color(0.95, 0.98, 1.0, 0.45))
		draw_rect(Rect2(316.0, 96.0, 8.0, 8.0), Color("#EF4444"))
		draw_rect(Rect2(316.0, 302.0, 8.0, 8.0), Color("#1E293B"))

		# 스위핑 스포트라이트 빔
		var sweep: float = sin(_t * 2.4) * 38.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(170.0, 0.0), Vector2(210.0, 0.0),
			Vector2(260.0 + sweep, 310.0), Vector2(120.0 + sweep, 310.0)
		]), Color(home_sec.r, home_sec.g, home_sec.b, 0.12))
		draw_colored_polygon(PackedVector2Array([
			Vector2(430.0, 0.0), Vector2(470.0, 0.0),
			Vector2(520.0 - sweep, 310.0), Vector2(380.0 - sweep, 310.0)
		]), Color(away_sec.r, away_sec.g, away_sec.b, 0.12))

		# 4. 양 팀 실제 선발 6명(총 12명) 4단계 입장 코레오그래피 렌더링
		_draw_team_entrance("home", home_roster, home_prim, home_sec)
		_draw_team_entrance("away", away_roster, away_prim, away_sec)

		# 5. 네트 인사 단계 말풍선 (1.55s ~ 2.45s)
		if _t >= 1.55 and _t < 2.48:
			_draw_speech_bubble(Vector2(214.0, 136.0), "잘 부탁합니다!", home_prim)
			_draw_speech_bubble(Vector2(426.0, 136.0), "좋은 승부 합시다!", away_prim)
		elif _t >= 2.85 and _t < 3.55:
			var short_club: String = home_name.split(" ")[0] if home_name.strip_edges() != "" else "와일드카드"
			_draw_speech_bubble(Vector2(176.0, 146.0), "%s 파이팅!" % short_club, home_prim)

		# 6. 상단 매치데이 브로드캐스트 배너 (우측 스킵 버튼과 겹치지 않게 x=12..524 배치)
		var hdr_slide: float = _ease_out(clampf(_t / 0.40, 0.0, 1.0))
		var hdr_y: float = lerpf(-44.0, 8.0, hdr_slide)
		draw_rect(Rect2(12.0, hdr_y, 514.0, 34.0), Color("#091122E6"))
		draw_rect(Rect2(12.0, hdr_y, 232.0, 3.0), home_sec)
		draw_rect(Rect2(294.0, hdr_y, 232.0, 3.0), away_sec)
		draw_rect(Rect2(12.0, hdr_y + 32.0, 514.0, 2.0), Color("#38BDF8"))
		ThemePreset.draw_club_emblem(self, Vector2(32.0, hdr_y + 17.0), 11.0, home_prim, home_sec, home_letter, _font_px)
		draw_string(_font_b, Vector2(48.0, hdr_y + 22.0), home_name, HORIZONTAL_ALIGNMENT_LEFT, 188.0, 11, Color("#FFFFFF"))
		draw_string(_font_px, Vector2(246.0, hdr_y + 23.0), "VS", HORIZONTAL_ALIGNMENT_CENTER, 46.0, 13, Color("#FACC15"))
		draw_string(_font_b, Vector2(296.0, hdr_y + 22.0), away_name, HORIZONTAL_ALIGNMENT_RIGHT, 192.0, 11, Color("#FFFFFF"))
		ThemePreset.draw_club_emblem(self, Vector2(506.0, hdr_y + 17.0), 11.0, away_prim, away_sec, away_letter, _font_px)

		# 7. 페이즈 자막 & 하단 진행 바 + 터치 스킵 안내
		var phase_txt: String = "선수단 입장 중..."
		if _t >= 3.50:
			phase_txt = "SET 1 · PLAY BALL!"
		elif _t >= 2.50:
			phase_txt = "선발 로테이션 포지션 전개"
		elif _t >= 1.40:
			phase_txt = "양 팀 네트 앞 상호 인사"

		draw_rect(Rect2(0.0, 316.0, 640.0, 44.0), Color("#091122E0"))
		draw_rect(Rect2(0.0, 316.0, 640.0 * clampf(_t / 4.0, 0.0, 1.0), 3.0), Color("#38BDF8"))
		draw_string(_font_b, Vector2(196.0, 336.0), phase_txt, HORIZONTAL_ALIGNMENT_CENTER, 248.0, 10, Color("#FACC15"))
		draw_string(_font_b, Vector2(196.0, 352.0), "화면 터치 또는 우측 상단 [스킵] 클릭 시 즉시 경기 시작", HORIZONTAL_ALIGNMENT_CENTER, 248.0, 8, Color("#CBD5E1"))

		# 8. 마지막 0.5초 개시 컷인 배너 ("SET 1 · PLAY BALL!")
		if _t >= 3.50:
			var fu: float = _ease_out(clampf((_t - 3.50) / 0.22, 0.0, 1.0))
			var bh: float = 52.0 * fu
			draw_rect(Rect2(0.0, 180.0 - bh * 0.5, 640.0, bh), Color(0.04, 0.08, 0.16, 0.88 * fu))
			draw_rect(Rect2(0.0, 180.0 - bh * 0.5, 640.0, 3.0), Color("#38BDF8"))
			draw_rect(Rect2(0.0, 180.0 + bh * 0.5 - 3.0, 640.0, 3.0), Color("#FACC15"))
			if fu > 0.45:
				draw_string(_font_px, Vector2(0.0, 188.0), "SET 1  ·  PLAY BALL!", HORIZONTAL_ALIGNMENT_CENTER, 640.0, 18, Color("#FFFFFF"))

	func _draw_court_floor_emblem(center: Vector2, prim: Color, sec: Color, letter: String, team_name: String, alpha: float, scl: float) -> void:
		if alpha <= 0.01:
			return
		# 코트 바닥에 칠한 로고처럼 원근으로 눌린 타원 엠블럼
		var rx: float = 74.0 * scl
		var ry: float = 40.0 * scl
		var pulse: float = 1.0 + sin(_t * 3.2) * 0.015
		rx *= pulse
		ry *= pulse
		# 외곽 링 (팀 세컨드 컬러)
		var outer_pts: PackedVector2Array = PackedVector2Array()
		var inner_pts: PackedVector2Array = PackedVector2Array()
		for seg in range(36):
			var ang: float = TAU * float(seg) / 36.0
			outer_pts.append(center + Vector2(cos(ang) * rx, sin(ang) * ry))
			inner_pts.append(center + Vector2(cos(ang) * rx * 0.86, sin(ang) * ry * 0.86))
		draw_colored_polygon(outer_pts, Color(sec.r, sec.g, sec.b, alpha * 0.85))
		draw_colored_polygon(inner_pts, Color(prim.r, prim.g, prim.b, alpha * 0.78))
		# 방패 실루엣 (바닥 페인팅 느낌으로 반투명)
		var sh_w: float = rx * 0.52
		var sh_h: float = ry * 1.45
		var shield_pts: PackedVector2Array = PackedVector2Array([
			center + Vector2(-sh_w, -sh_h * 0.62),
			center + Vector2(0.0, -sh_h * 0.78),
			center + Vector2(sh_w, -sh_h * 0.62),
			center + Vector2(sh_w * 0.88, sh_h * 0.10),
			center + Vector2(0.0, sh_h * 0.72),
			center + Vector2(-sh_w * 0.88, sh_h * 0.10)
		])
		draw_colored_polygon(shield_pts, Color(0.05, 0.08, 0.16, alpha * 0.42))
		# 이니셜 크게
		var letter_sz: int = int(44.0 * scl)
		draw_string(_font_px, center + Vector2(-60.0, 14.0 * scl), letter, HORIZONTAL_ALIGNMENT_CENTER, 120.0, letter_sz, Color(1.0, 1.0, 1.0, alpha))
		# 팀명 (엠블럼 아래)
		var short_name: String = team_name.split(" ")[0] if team_name.strip_edges() != "" else team_name
		draw_string(_font_b, center + Vector2(-90.0, ry + 16.0), short_name, HORIZONTAL_ALIGNMENT_CENTER, 180.0, 11, Color(1.0, 1.0, 1.0, alpha * 0.95))
		# 배구공 점 3개 장식 (상단 아치)
		for dot_i in range(3):
			var dot_ang: float = -PI * 0.5 + (float(dot_i) - 1.0) * 0.55
			var dot_pos: Vector2 = center + Vector2(cos(dot_ang) * rx * 0.70, sin(dot_ang) * ry * 0.70)
			draw_circle(dot_pos, 3.2, Color(1.0, 1.0, 1.0, alpha * 0.85))

	func _draw_team_entrance(team: String, roster: Array[Dictionary], prim: Color, sec: Color) -> void:
		var is_home: bool = (team == "home")
		var dir_x: float = 1.0 if is_home else -1.0
		var count: int = mini(6, roster.size())
		if count == 0:
			count = 6

		# 로테이션 6개 포지션 최종 목표 (전위 3명 + 후위 3명) - Godot 4 엄격 타입 Array[Vector2] 안전 분기
		var form_pts: Array[Vector2] = []
		if is_home:
			form_pts = [
				Vector2(126.0, 268.0), # 0: 후위 우
				Vector2(246.0, 266.0), # 1: 전위 우
				Vector2(248.0, 212.0), # 2: 전위 중
				Vector2(252.0, 158.0), # 3: 전위 좌
				Vector2(138.0, 160.0), # 4: 후위 좌
				Vector2(118.0, 214.0)  # 5: 후위 중
			]
		else:
			form_pts = [
				Vector2(514.0, 160.0),
				Vector2(394.0, 162.0),
				Vector2(392.0, 214.0),
				Vector2(388.0, 266.0),
				Vector2(502.0, 268.0),
				Vector2(522.0, 212.0)
			]

		# Y-정렬용 버퍼 (위쪽 선수가 먼저 그려지도록)
		var draw_items: Array[Dictionary] = []
		for i in range(count):
			var net_y: float = 152.0 + float(i) * 26.5
			var net_pos: Vector2 = Vector2(272.0 if is_home else 368.0, net_y)
			var tunnel_pos: Vector2 = Vector2(-22.0 if is_home else 662.0, 210.0 + (float(i) - 2.5) * 14.0)
			var target_form: Vector2 = form_pts[i]

			var pos: Vector2 = net_pos
			var pose: String = "idle"
			var hop: float = 0.0

			if _t < 1.40:
				# Phase 1: 터널에서 순차 조깅 입장
				var stagger: float = float(i) * 0.10
				var u: float = _ease_out(clampf((_t - stagger) / 0.80, 0.0, 1.0))
				pos = tunnel_pos.lerp(net_pos, u)
				if u > 0.0 and u < 0.99:
					hop = -absf(sin(_t * 16.0 + float(i))) * 6.0
					pose = "idle"
			elif _t < 2.50:
				# Phase 2: 네트 앞 도열 -> 동시 인사(receive 숙임) -> 파이팅(block)
				pos = net_pos
				var bu: float = _t - 1.40
				if bu >= 0.25 and bu < 0.72:
					pose = "receive"
				elif bu >= 0.72 and bu < 1.05:
					pose = "block"
					hop = -absf(sin((bu - 0.72) * 14.0)) * 5.0
				else:
					pose = "idle"
			else:
				# Phase 3: 선발 포지션으로 산개 이동 후 파이팅 점프
				var fu: float = _ease_in_out(clampf((_t - 2.50) / 0.82, 0.0, 1.0))
				pos = net_pos.lerp(target_form, fu)
				if fu < 0.98:
					hop = -absf(sin(_t * 15.0 + float(i) * 1.1)) * 5.0
					pose = "idle"
				elif _t >= 3.30 and _t < 3.62:
					pose = "block"
					hop = -absf(sin((_t - 3.30) * 12.0)) * 7.0
				else:
					pose = "idle"

			var entry: Dictionary = roster[i] if i < roster.size() else {}
			draw_items.append({
				"idx": i,
				"pos": pos,
				"hop": hop,
				"pose": pose,
				"entry": entry
			})

		draw_items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return (a["pos"] as Vector2).y < (b["pos"] as Vector2).y
		)

		for it in draw_items:
			var p_pos: Vector2 = it["pos"] as Vector2
			var hop_y: float = float(it["hop"])
			var p_pose: String = str(it["pose"])
			var entry: Dictionary = it["entry"] as Dictionary
			var vis: Dictionary = entry.get("vis", {}) as Dictionary
			var skin_c: Color = vis.get("skin_col", Color("#F6C9A5")) as Color
			var hair_c: Color = vis.get("hair_col", Color("#1E2430")) as Color
			var hair_s: int = int(vis.get("hair_style", int(it["idx"]) % 8))
			var acc_s: int = int(vis.get("accessory", 0))
			var h_scale: float = float(vis.get("height_scale", 1.0))
			var p_pos_code: String = str(entry.get("pos", "OH"))
			var p_name: String = str(entry.get("name", ""))
			var j_col: Color = Color("#F59E0B") if p_pos_code == "L" else prim

			CourtRenderer.draw_sd_character_sprite(
				self, p_pos + Vector2(0.0, hop_y),
				j_col, j_col.darkened(0.28), sec, Color("#1E1624"),
				skin_c, hair_c, dir_x, p_pose, 1.50 * h_scale,
				hair_s, acc_s, _t + float(it["idx"]) * 0.4, true, -1, 1.0, vis
			)
			# 이름표 (네트 도열~포지션 전개 중 깔끔하게 표시)
			if p_name != "" and p_pos.x > 16.0 and p_pos.x < 624.0:
				var tag: String = "%s %s" % [p_pos_code, p_name]
				var tw: float = _font_b.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 8.0
				draw_rect(Rect2(roundf(p_pos.x - tw * 0.5), roundf(p_pos.y + 3.0), tw, 11.0), Color(0.06, 0.09, 0.16, 0.80))
				draw_string(_font_b, Vector2(roundf(p_pos.x - tw * 0.5) + 4.0, roundf(p_pos.y + 11.0)), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#F8FAFC"))

	func _draw_speech_bubble(anchor: Vector2, txt: String, accent: Color) -> void:
		var tw: float = _font_b.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 14.0
		var bx: float = roundf(anchor.x - tw * 0.5)
		var by: float = roundf(anchor.y - 18.0)
		draw_rect(Rect2(bx, by, tw, 16.0), Color("#FFFDF7"))
		draw_rect(Rect2(bx, by, tw, 16.0), accent, false, 1.5)
		draw_string(_font_b, Vector2(bx + 7.0, by + 11.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#0F172A"))
