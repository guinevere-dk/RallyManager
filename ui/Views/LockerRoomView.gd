extends Control

## ux_step 9 (라커룸: 6:6 로테이션 회전·벤치 1:1 교체·수석코치 추천 배치) -> ux_step 10 (1.5초 OOO vs OOO 매치 인트로) -> MatchView(11)

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)

var _home_emblem: ClubEmblem = ClubEmblem.new(16.0)
var _away_emblem: ClubEmblem = ClubEmblem.new(16.0)
var _away_title_lbl: Label = Label.new()
var _matchup_hint_lbl: Label = Label.new()
var _home_grid: GridContainer = GridContainer.new()
var _away_grid: GridContainer = GridContainer.new()
var _bench_hbox: HBoxContainer = HBoxContainer.new()
var _selected_slot: int = -1
var _start_btn: Button = Button.new()
var _detail_modal: PlayerDetailModal = PlayerDetailModal.new()

var _intro_overlay: _MatchIntroCanvas = _MatchIntroCanvas.new()
var _intro_active: bool = false
var _intro_elapsed: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_active_career()
	_build_ui()
	_refresh_locker()


func _ensure_active_career() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null and (gs.get("current_state") as Dictionary).is_empty():
		gs.call("new_career", "rebuild_dynasty", 1, "블루 스톰 VC")


func _process(delta: float) -> void:
	if not _intro_active:
		return
	_intro_elapsed += delta
	_intro_overlay.queue_redraw()
	if _intro_elapsed >= 1.5:
		_finish_match_intro()


func _unhandled_input(event: InputEvent) -> void:
	if not _intro_active:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_finish_match_intro()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_finish_match_intro()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed:
		_finish_match_intro()
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var stage: Control = ThemePreset.attach_responsive_stage(self, Color("#EAF4FF"))

	# 1. 상단 브로드캐스트 바 (y: 0..40)
	var top_panel: PanelContainer = PanelContainer.new()
	top_panel.position = Vector2(0, 0)
	top_panel.size = Vector2(640, 40)
	top_panel.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#06B6D4")))
	stage.add_child(top_panel)

	var top_hbox: HBoxContainer = HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 6)
	top_panel.add_child(top_hbox)

	var title_lbl: Label = Label.new()
	title_lbl.text = "라커룸 — 6:6 로테이션 & 선발 라인업"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(title_lbl, "heading", 11)
	title_lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
	top_hbox.add_child(title_lbl)

	var btn_rot: Button = Button.new()
	btn_rot.text = "로테이션 회전 ↻"
	InputHandler.ensure_touch_target(btn_rot, 96.0, 24.0)
	btn_rot.add_theme_font_override("font", _font_bold)
	btn_rot.add_theme_font_size_override("font_size", 9)
	_style_button(btn_rot, false)
	btn_rot.pressed.connect(_on_rotate_pressed)
	top_hbox.add_child(btn_rot)

	var btn_rec: Button = Button.new()
	btn_rec.text = "수석코치 추천 배치"
	InputHandler.ensure_touch_target(btn_rec, 110.0, 24.0)
	btn_rec.add_theme_font_override("font", _font_bold)
	btn_rec.add_theme_font_size_override("font_size", 9)
	_style_button(btn_rec, false)
	btn_rec.pressed.connect(_on_recommend_lineup_pressed)
	top_hbox.add_child(btn_rec)

	var btn_back: Button = Button.new()
	btn_back.text = "허브로"
	InputHandler.ensure_touch_target(btn_back, 56.0, 24.0)
	btn_back.add_theme_font_override("font", _font_bold)
	btn_back.add_theme_font_size_override("font_size", 9)
	_style_button(btn_back, false)
	btn_back.pressed.connect(func() -> void:
		var gs_b: Object = get_node_or_null("/root/GameState")
		if gs_b != null and gs_b.has_method("change_scene_smooth"):
			gs_b.call("change_scene_smooth", "res://ui/Views/HubView.tscn")
		else:
			get_tree().change_scene_to_file("res://ui/Views/HubView.tscn")
	)
	top_hbox.add_child(btn_back)

	# 2. 전위 매치업 힌트 바 (y: 44..66)
	_matchup_hint_lbl.position = Vector2(8, 44)
	_matchup_hint_lbl.size = Vector2(624, 20)
	_matchup_hint_lbl.add_theme_font_override("font", _font_bold)
	_matchup_hint_lbl.add_theme_font_size_override("font_size", 8)
	_matchup_hint_lbl.add_theme_color_override("font_color", Color("#B45309"))
	stage.add_child(_matchup_hint_lbl)

	# 3. 좌우 6:6 코트 보드 (y: 66..244)
	var board_hbox: HBoxContainer = HBoxContainer.new()
	board_hbox.position = Vector2(8, 66)
	board_hbox.size = Vector2(624, 178)
	board_hbox.add_theme_constant_override("separation", 10)
	stage.add_child(board_hbox)

	var home_panel: PanelContainer = PanelContainer.new()
	home_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset, Color("#FFFDF7F5"), Color("#0284C7")))
	board_hbox.add_child(home_panel)

	var hv: VBoxContainer = VBoxContainer.new()
	hv.add_theme_constant_override("separation", 4)
	home_panel.add_child(hv)

	var h_hdr: HBoxContainer = HBoxContainer.new()
	h_hdr.add_theme_constant_override("separation", 5)
	hv.add_child(h_hdr)
	h_hdr.add_child(_home_emblem)

	var h_title: Label = Label.new()
	h_title.text = "우리 팀 선발 6인 (좌: 후위 5·6·1 | 우: 전위 4·3·2)"
	h_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_title.add_theme_font_override("font", _font_bold)
	h_title.add_theme_font_size_override("font_size", 8)
	h_title.add_theme_color_override("font_color", Color("#0284C7"))
	h_hdr.add_child(h_title)

	_home_grid.columns = 2
	_home_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_home_grid.add_theme_constant_override("h_separation", 4)
	_home_grid.add_theme_constant_override("v_separation", 4)
	hv.add_child(_home_grid)

	var away_panel: PanelContainer = PanelContainer.new()
	away_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	away_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset, Color("#FFFDF7F5"), Color("#E11D48")))
	board_hbox.add_child(away_panel)

	var av: VBoxContainer = VBoxContainer.new()
	av.add_theme_constant_override("separation", 4)
	away_panel.add_child(av)

	var a_hdr: HBoxContainer = HBoxContainer.new()
	a_hdr.add_theme_constant_override("separation", 5)
	av.add_child(a_hdr)
	a_hdr.add_child(_away_emblem)

	_away_title_lbl.text = "상대 예상 라인업 (스카우팅: 전위 블로킹만 공개)"
	_away_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_away_title_lbl.add_theme_font_override("font", _font_bold)
	_away_title_lbl.add_theme_font_size_override("font_size", 8)
	_away_title_lbl.add_theme_color_override("font_color", Color("#BE123C"))
	a_hdr.add_child(_away_title_lbl)

	_away_grid.columns = 2
	_away_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_away_grid.add_theme_constant_override("h_separation", 4)
	_away_grid.add_theme_constant_override("v_separation", 4)
	av.add_child(_away_grid)

	# 4. 벤치 교체 바 (y: 248..310)
	var bench_panel: PanelContainer = PanelContainer.new()
	bench_panel.position = Vector2(8, 248)
	bench_panel.size = Vector2(624, 62)
	bench_panel.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	stage.add_child(bench_panel)

	var bv: VBoxContainer = VBoxContainer.new()
	bv.add_theme_constant_override("separation", 2)
	bench_panel.add_child(bv)

	var b_lbl: Label = Label.new()
	b_lbl.text = "벤치 대기 선수 (클릭 시 선택된 선발 슬롯과 1:1 교체)"
	b_lbl.add_theme_font_override("font", _font_bold)
	b_lbl.add_theme_font_size_override("font_size", 8)
	b_lbl.add_theme_color_override("font_color", Color("#64748B"))
	bv.add_child(b_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bv.add_child(scroll)

	_bench_hbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_bench_hbox)

	# 5. 하단 경기 출전 CTA (y: 316..352)
	_start_btn.position = Vector2(150, 316)
	_start_btn.size = Vector2(340, 36)
	_start_btn.text = "경기 출전 ▶"
	InputHandler.ensure_touch_target(_start_btn, 340.0, 34.0)
	_start_btn.add_theme_font_override("font", _font_bold)
	_start_btn.add_theme_font_size_override("font_size", 10)
	_style_button(_start_btn, true)
	_start_btn.pressed.connect(_start_match_intro)
	stage.add_child(_start_btn)

	# 6. 매치 인트로 연출 오버레이 (Step 10)
	_intro_overlay.position = Vector2(0, 0)
	_intro_overlay.size = Vector2(640, 360)
	_intro_overlay.visible = false
	stage.add_child(_intro_overlay)

	# 7. SD 선수 상세 능력치 팝업
	stage.add_child(_detail_modal)


func _refresh_locker() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var starters: Array = roster.get("starter_ids", []) as Array
	var bench: Array = roster.get("bench_ids", []) as Array

	var opp_id: String = str(gs.call("get_current_week_opponent_id"))
	var opp: Dictionary = gs.call("get_opponent_club_dict", opp_id) as Dictionary
	var opp_players: Dictionary = opp.get("players", {}) as Dictionary
	var opp_starters: Array = opp.get("starter_ids", []) as Array
	var opp_vis: Dictionary = ThemePreset.resolve_club_visual(state, opp_id, str(opp.get("name", "상대")))
	var opp_prim: Color = opp_vis["primary"] as Color
	var opp_sec: Color = opp_vis["secondary"] as Color
	_home_emblem.configure_from_state(state, "home")
	_away_emblem.configure_from_state(state, opp_id, str(opp.get("name", "상대")))
	_away_title_lbl.text = "%s 예상 라인업 (스카우팅: 전위 블로킹만 공개)" % str(opp.get("name", "상대"))

	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var can_play: bool = (str(meta.get("phase", "regular")) == "regular" and int(meta.get("ux_step", 4)) >= 8)
	_start_btn.disabled = not can_play
	_start_btn.text = "경기 출전 ▶" if can_play else "주간 분석·훈련 완료 후 경기 출전 가능 (선수단 열람 모드)"
	ThemePreset.apply_button_theme(_start_btn, preset, can_play, true, true)

	ThemePreset.clear_children(_home_grid)
	ThemePreset.clear_children(_away_grid)
	ThemePreset.clear_children(_bench_hbox)

	# 우리 코트 2열 배치: (후위5, 전위4), (후위6, 전위3), (후위1, 전위2)
	var home_order: Array[int] = [4, 3, 5, 2, 0, 1]
	for s_idx in home_order:
		if s_idx >= starters.size():
			continue
		var pid: String = str(starters[s_idx])
		var p: Dictionary = players.get(pid, {}) as Dictionary
		var unavail: int = int(p.get("unavailable_matches", 0))
		var is_sel: bool = (s_idx == _selected_slot)

		var slot_card: PanelContainer = PanelContainer.new()
		slot_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slot_card.add_theme_stylebox_override("panel", ThemePreset.make_card_style(is_sel))
		_home_grid.add_child(slot_card)

		var slot_row: HBoxContainer = HBoxContainer.new()
		slot_row.add_theme_constant_override("separation", 4)
		slot_card.add_child(slot_row)

		var portrait: SdPortrait = SdPortrait.new(28.0)
		portrait.configure_player(p, false, "idle")
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		portrait.portrait_clicked.connect(func(d: Dictionary) -> void: _detail_modal.open_player(d, false))
		slot_row.add_child(portrait)

		var btn: Button = Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.text = "%d[%s] %s\n체%d%%%s" % [
			s_idx + 1,
			str(p.get("pos", "OH")),
			_short_name(str(p.get("name", pid))),
			roundi(float(p.get("stamina", 100.0))),
			" [결장]" if unavail > 0 else ""
		]
		btn.add_theme_font_override("font", _font_bold)
		btn.add_theme_font_size_override("font_size", 8)
		ThemePreset.apply_button_theme(btn, preset, is_sel, true, false)
		var chosen_slot: int = s_idx
		btn.pressed.connect(func() -> void:
			_selected_slot = -1 if _selected_slot == chosen_slot else chosen_slot
			_refresh_locker()
		)
		slot_row.add_child(btn)

	# 상대 코트 2열 배치: (전위2, 후위1), (전위3, 후위6), (전위4, 후위5)
	var away_order: Array[int] = [1, 0, 2, 5, 3, 4]
	for a_idx in away_order:
		var a_card: PanelContainer = PanelContainer.new()
		a_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		a_card.add_theme_stylebox_override("panel", ThemePreset.make_card_style(false))
		_away_grid.add_child(a_card)

		var a_row: HBoxContainer = HBoxContainer.new()
		a_row.add_theme_constant_override("separation", 4)
		a_card.add_child(a_row)

		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lbl.add_theme_font_override("font", ThemePreset.create_stat_font(false))
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", Color("#1E293B"))
		if a_idx < opp_starters.size():
			var apid: String = str(opp_starters[a_idx])
			var ap: Dictionary = opp_players.get(apid, {}) as Dictionary
			var blk_v: int = int((ap.get("stats", {}) as Dictionary).get("blk", 70))
			var a_portrait: SdPortrait = SdPortrait.new(28.0)
			a_portrait.configure_player(ap, true, "idle", opp_prim, opp_sec)
			a_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			a_portrait.portrait_clicked.connect(func(d: Dictionary) -> void: _detail_modal.open_player(d, true))
			a_row.add_child(a_portrait)
			lbl.text = "%d[%s] %s\n블록 %d" % [
				a_idx + 1,
				str(ap.get("pos", "OH")),
				_short_name(str(ap.get("name", apid))),
				blk_v
			]
		a_row.add_child(lbl)

	# 전위 매치업 힌트 계산
	var min_opp_blk: int = 999
	var weak_slot_num: int = 2
	for f_idx in [1, 2, 3]:
		if f_idx < opp_starters.size():
			var ap: Dictionary = opp_players.get(str(opp_starters[f_idx]), {}) as Dictionary
			var bv: int = int((ap.get("stats", {}) as Dictionary).get("blk", 70))
			if bv < min_opp_blk:
				min_opp_blk = bv
				weak_slot_num = f_idx + 1
	_matchup_hint_lbl.text = "전위 매치업 분석: 상대 전위 %d번 자리 블로킹(%d)이 가장 낮습니다 — 우측/좌측 주포 배치 시 유리!" % [weak_slot_num, min_opp_blk]

	# 벤치 선수 리스트
	for b_var in bench:
		var bid: String = str(b_var)
		var bp: Dictionary = players.get(bid, {}) as Dictionary
		var unavail_b: int = int(bp.get("unavailable_matches", 0))
		var b_card: PanelContainer = PanelContainer.new()
		b_card.add_theme_stylebox_override("panel", ThemePreset.make_card_style(false))
		_bench_hbox.add_child(b_card)

		var b_row: HBoxContainer = HBoxContainer.new()
		b_row.add_theme_constant_override("separation", 4)
		b_card.add_child(b_row)

		var b_portrait: SdPortrait = SdPortrait.new(26.0)
		b_portrait.configure_player(bp, false, "idle")
		b_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b_portrait.portrait_clicked.connect(func(d: Dictionary) -> void: _detail_modal.open_player(d, false))
		b_row.add_child(b_portrait)

		var b_btn: Button = Button.new()
		b_btn.text = "[%s] %s%s" % [str(bp.get("pos", "OH")), _short_name(str(bp.get("name", bid))), " (결장)" if unavail_b > 0 else ""]
		b_btn.disabled = (unavail_b > 0 or _selected_slot < 0)
		b_btn.tooltip_text = "먼저 교체할 선발 슬롯을 선택하세요" if _selected_slot < 0 else "선택한 선발 슬롯과 1:1 교체"
		InputHandler.ensure_touch_target(b_btn, 84.0, 24.0)
		b_btn.add_theme_font_override("font", _font_bold)
		b_btn.add_theme_font_size_override("font_size", 8)
		_style_button(b_btn, _selected_slot >= 0 and unavail_b <= 0)
		var chosen_bid: String = bid
		b_btn.pressed.connect(func() -> void: _swap_starter_with_bench(chosen_bid))
		b_row.add_child(b_btn)


func _swap_starter_with_bench(bench_id: String) -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var starters: Array = roster.get("starter_ids", []) as Array
	var bench: Array = roster.get("bench_ids", []) as Array
	if _selected_slot < 0 or _selected_slot >= starters.size() or not bench.has(bench_id):
		return
	var out_id: String = str(starters[_selected_slot])
	starters[_selected_slot] = bench_id
	bench.erase(bench_id)
	bench.append(out_id)
	roster["starter_ids"] = starters
	roster["bench_ids"] = bench
	gs.call("save_current")
	_refresh_locker()


func _on_rotate_pressed() -> void:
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
		gs.call("save_current")
		_refresh_locker()


func _start_match_intro() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null:
		gs.call("advance_ux_step", 10)
		var state: Dictionary = gs.get("current_state") as Dictionary
		var club_name: String = str((state.get("club_status", {}) as Dictionary).get("club_name", "블루 스톰 VC"))
		var opp_id: String = str(gs.call("get_current_week_opponent_id"))
		var opp: Dictionary = gs.call("get_opponent_club_dict", opp_id) as Dictionary
		_intro_overlay.home_name = club_name
		_intro_overlay.away_name = str(opp.get("name", "상대 구단"))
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


func _style_button(btn: Button, is_active: bool) -> void:
	ThemePreset.apply_button_theme(btn, preset, is_active, false, false)


class _MatchIntroCanvas extends Control:
	var home_name: String = "블루 스톰 VC"
	var away_name: String = "레드 피닉스"
	var _font_b: Font = ThemePreset.create_korean_font(true)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(0, 0, size.x, size.y), Color("#EAF4FFF5"))
		draw_colored_polygon(PackedVector2Array([Vector2(0, 72), Vector2(340, 72), Vector2(290, 276), Vector2(0, 276)]), Color("#38BDF866"))
		draw_colored_polygon(PackedVector2Array([Vector2(340, 72), Vector2(640, 72), Vector2(640, 276), Vector2(290, 276)]), Color("#FB718566"))

		var anim_t: float = float(Time.get_ticks_msec()) * 0.001
		CourtRenderer.draw_sd_character_sprite(
			self, Vector2(180, 240),
			Color("#2563EB"), Color("#1E3A8A"), Color("#FFFFFF"), Color("#131E33"),
			Color("#F6C9A5"), Color("#1E2430"), 1.0, "spike", 2.3,
			6, 1, anim_t
		)
		CourtRenderer.draw_sd_character_sprite(
			self, Vector2(460, 240),
			Color("#E11D48"), Color("#9F1239"), Color("#FDE047"), Color("#3B1020"),
			Color("#EAB38A"), Color("#5C3622"), -1.0, "block", 2.3,
			2, 2, anim_t + 0.7
		)

		draw_string(_font_b, Vector2(64, 118), home_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#0369A1"))
		draw_string(_font_b, Vector2(298, 178), "VS", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#EA580C"))
		draw_string(_font_b, Vector2(410, 118), away_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#BE123C"))
		draw_string(_font_b, Vector2(205, 326), "MATCH DAY INTRO — 클릭 시 즉시 경기 시작", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#1E293B"))
