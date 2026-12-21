extends SceneTree

## 실제 입력 이벤트(push_input 마우스 클릭) 기반 모달 버튼 클릭 & 경기 12인 유기적 랠리 모션 QA 스위트

func _fail(msg: String) -> void:
	push_error("[FAIL] " + msg)
	quit(1)


func _find_button_by_text(node: Node, text_sub: String) -> Button:
	if node is Button:
		var b: Button = node as Button
		if b.visible and not b.disabled and b.text.find(text_sub) != -1:
			return b
	for ch in node.get_children():
		var found: Button = _find_button_by_text(ch, text_sub)
		if found != null:
			return found
	return null


func _click_control_center(ctrl: Control) -> void:
	var r: Rect2 = ctrl.get_global_rect()
	var pt: Vector2 = r.position + r.size * 0.5
	var ev_down: InputEventMouseButton = InputEventMouseButton.new()
	ev_down.button_index = MOUSE_BUTTON_LEFT
	ev_down.pressed = true
	ev_down.position = pt
	ev_down.global_position = pt
	root.push_input(ev_down)
	await process_frame

	var ev_up: InputEventMouseButton = InputEventMouseButton.new()
	ev_up.button_index = MOUSE_BUTTON_LEFT
	ev_up.pressed = false
	ev_up.position = pt
	ev_up.global_position = pt
	root.push_input(ev_up)
	await process_frame
	await process_frame


func _initialize() -> void:
	create_timer(10.0).timeout.connect(func() -> void:
		push_error("[FAIL] test_modal_click_qa timed out")
		quit(1)
	)
	call_deferred("_run_test")


func _run_test() -> void:
	root.content_scale_size = Vector2i(640, 360)
	root.size = Vector2i(640, 360)

	var host: Control = Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var stage: Control = ThemePreset.attach_responsive_stage(host)
	await process_frame

	var sm: Object = root.get_node_or_null("SaveManager")
	var gs: Object = root.get_node_or_null("GameState")
	if sm == null or gs == null:
		_fail("SaveManager or GameState missing")
		return

	# 테스트용 더미 세이브 슬롯 2 생성
	gs.call("new_career", "rebuild_dynasty", 2, "QA 테스트 VC", "women")
	var dummy_state: Dictionary = gs.get("current_state") as Dictionary

	# 1. SettingsModal 클릭 & 닫기 + SFX/BGM 토글
	var settings_m: SettingsModal = SettingsModal.new()
	stage.add_child(settings_m)
	await process_frame
	settings_m.open(false)
	await process_frame
	await process_frame
	var s_close: Button = _find_button_by_text(settings_m, "닫기")
	if s_close == null:
		_fail("SettingsModal close button not found")
		return
	await _click_control_center(s_close)
	if settings_m.visible:
		_fail("SettingsModal [닫기] button click was blocked!")
		return
	settings_m.queue_free()
	await process_frame

	# 2. SaveSlotModal 열기 -> [닫기] 클릭 -> 다시 열기 -> [불러오기] 클릭
	var slot_m: SaveSlotModal = SaveSlotModal.new()
	stage.add_child(slot_m)
	await process_frame
	slot_m.open_for_load()
	await process_frame
	await process_frame
	var slot_close: Button = _find_button_by_text(slot_m, "닫기")
	if slot_close == null:
		_fail("SaveSlotModal close button not found")
		return
	await _click_control_center(slot_close)
	if slot_m.visible:
		_fail("SaveSlotModal [닫기] button click was blocked!")
		return

	var picked_slots: Array[int] = []
	slot_m.slot_selected.connect(func(sid: int) -> void:
		picked_slots.append(sid)
	)
	slot_m.open_for_load()
	await process_frame
	await process_frame
	var load_btn: Button = _find_button_by_text(slot_m, "불러오기")
	if load_btn == null:
		_fail("SaveSlotModal [불러오기] button not found")
		return
	await _click_control_center(load_btn)
	if picked_slots.is_empty():
		_fail("SaveSlotModal [불러오기] button click was blocked!")
		return
	slot_m.queue_free()
	await process_frame

	# 3. GuideModal, HallOfFameModal, UnlockModal, NewspaperModal, PlayerDetailModal 클릭 닫기 검증
	var guide_m: GuideModal = GuideModal.new()
	stage.add_child(guide_m)
	await process_frame
	guide_m.open()
	await process_frame
	await process_frame
	var g_close: Button = _find_button_by_text(guide_m, "닫기")
	if g_close == null:
		_fail("GuideModal close button not found")
		return
	await _click_control_center(g_close)
	if guide_m.visible:
		_fail("GuideModal [닫기] button click was blocked!")
		return
	guide_m.queue_free()

	var hof_m: HallOfFameModal = HallOfFameModal.new()
	stage.add_child(hof_m)
	await process_frame
	hof_m.open(dummy_state)
	await process_frame
	await process_frame
	var h_close: Button = _find_button_by_text(hof_m, "닫기")
	if h_close == null:
		_fail("HallOfFameModal close button not found")
		return
	await _click_control_center(h_close)
	if hof_m.visible:
		_fail("HallOfFameModal [닫기] button click was blocked!")
		return
	hof_m.queue_free()

	var unlock_m: UnlockModal = UnlockModal.new()
	stage.add_child(unlock_m)
	await process_frame
	unlock_m.open()
	await process_frame
	await process_frame
	var u_close: Button = _find_button_by_text(unlock_m, "닫기")
	if u_close == null:
		_fail("UnlockModal close button not found")
		return
	await _click_control_center(u_close)
	if unlock_m.visible:
		_fail("UnlockModal [닫기] button click was blocked!")
		return
	unlock_m.queue_free()

	var news_m: NewspaperModal = NewspaperModal.new()
	stage.add_child(news_m)
	await process_frame
	news_m.open_issue({"headline": "테스트 속보", "body": "본문", "subhead": "서브", "byline": "기자", "category": "속보", "section": "속보", "quote": "화이팅"}, dummy_state)
	await process_frame
	await process_frame
	var n_close: Button = _find_button_by_text(news_m, "닫기")
	if n_close == null:
		_fail("NewspaperModal close button not found")
		return
	await _click_control_center(n_close)
	if news_m.visible:
		_fail("NewspaperModal [닫기] button click was blocked!")
		return
	news_m.queue_free()

	var pd_m: PlayerDetailModal = PlayerDetailModal.new()
	stage.add_child(pd_m)
	await process_frame
	pd_m.open_player({"name": "QA선수", "pos": "OH", "num": 7, "age": 22, "pot": "A", "ovr": 78, "stats": {"pwr": 80, "tec": 76, "rcv": 75, "dig": 72, "set": 65, "srv": 74, "blk": 70, "spd": 76, "jmp": 78, "sta": 80, "vis": 72, "foc": 74, "clt": 75, "cmp": 76}}, false)
	await process_frame
	await process_frame
	var pd_close: Button = _find_button_by_text(pd_m, "X")
	if pd_close == null:
		_fail("PlayerDetailModal close button not found")
		return
	await _click_control_center(pd_close)
	if pd_m.visible:
		_fail("PlayerDetailModal [X] button click was blocked!")
		return
	pd_m.queue_free()

	sm.call("delete_save", 2)
	host.queue_free()
	await process_frame

	# 4. SoundManager 128스텝 장주기 루프 검증
	if SoundManager.MENU_MELODY.size() != 128 or SoundManager.MATCH_MELODY.size() != 128:
		_fail("BGM pattern must be 128 steps")
		return

	# 5. MatchEngine 랠리 안무 시퀀스 + CourtRenderer 12인 유기적 위치/공 이동 검증
	var mv_scene: PackedScene = load("res://ui/Views/MatchView.tscn") as PackedScene
	var mv: Control = mv_scene.instantiate() as Control
	root.add_child(mv)
	await process_frame
	await process_frame

	var cr: CourtRenderer = mv.get("court_renderer") as CourtRenderer
	var md: MatchDirector = mv.get("director") as MatchDirector
	if cr == null or md == null:
		_fail("MatchView court_renderer or director missing")
		return
	cr.set_playback_speed(1.0)
	md.set_speed(1.0)
	md.engine.simulate_single_rally()
	if not cr.is_choreography_busy():
		_fail("CourtRenderer did not queue rally choreography")
		return

	var pos_t0: Dictionary = cr.get("_player_norm_pos").duplicate(true) as Dictionary
	var ball_t0: Vector2 = cr.get("_ball_start").lerp(cr.get("_ball_target"), float(cr.get("_ball_t")))
	for _f in range(34):
		cr._process(0.04)
	var pos_t1: Dictionary = cr.get("_player_norm_pos") as Dictionary
	var ball_t1: Vector2 = cr.get("_ball_start").lerp(cr.get("_ball_target"), float(cr.get("_ball_t")))

	if pos_t1.size() < 12:
		_fail("Expected 12 players tracked in _player_norm_pos, got %d" % pos_t1.size())
		return
	var moved_players: int = 0
	for k in pos_t1.keys():
		if pos_t0.has(k):
			if (pos_t1[k] as Vector2).distance_to(pos_t0[k] as Vector2) > 0.005:
				moved_players += 1
		else:
			moved_players += 1
	if moved_players < 6:
		_fail("Expected organic player movement across court, moved=%d" % moved_players)
		return
	if ball_t0.distance_to(ball_t1) < 2.0:
		_fail("Expected dynamic ball flight during rally")
		return

	# 5-B. 일시정지/모달 오픈 상태(playback_speed = 0.0)일 때 랠리·점수 진행 완전 정지 검증
	cr.set_playback_speed(0.0)
	var paused_beat_t: float = float(cr.get("_beat_timer"))
	var paused_ball_t: float = float(cr.get("_ball_t"))
	var paused_h: int = md.engine.home_score
	var paused_a: int = md.engine.away_score
	var visual_finished_while_paused: Array[bool] = [false]
	cr.rally_visual_finished.connect(func() -> void: visual_finished_while_paused[0] = true)
	for _pf in range(60):
		cr._process(0.05)
	if not is_equal_approx(float(cr.get("_beat_timer")), paused_beat_t):
		_fail("CourtRenderer._beat_timer advanced while playback_speed == 0.0!")
		return
	if not is_equal_approx(float(cr.get("_ball_t")), paused_ball_t):
		_fail("CourtRenderer._ball_t advanced while playback_speed == 0.0!")
		return
	if visual_finished_while_paused[0] or md.engine.home_score != paused_h or md.engine.away_score != paused_a:
		_fail("Match progressed or rally_visual_finished fired while paused!")
		return

	cr.flush_choreography()
	mv.queue_free()
	await process_frame

	# 6. UpdateManager 오토로드 & main.tscn 로고 스플래시 업데이트 모달 + GameState 뒤로가기 종료 팝업 검증
	var um_node: Object = root.get_node_or_null("UpdateManager")
	if um_node == null:
		_fail("UpdateManager autoload missing")
		return
	um_node.call("check_for_update", true)
	var main_scene: PackedScene = load("res://main.tscn") as PackedScene
	var main_inst: Node = main_scene.instantiate()
	root.add_child(main_inst)
	await process_frame
	await process_frame
	main_inst.call("_on_update_available_detected", 99, true)
	await process_frame
	await process_frame
	var upd_modal: Control = main_inst.get("_update_modal") as Control
	if upd_modal == null or not upd_modal.visible:
		_fail("Main splash _update_modal did not open")
		return
	var later_btn: Button = _find_button_by_text(upd_modal, "나중에")
	if later_btn == null:
		_fail("Main splash update modal [나중에] button not found")
		return
	await _click_control_center(later_btn)
	if upd_modal.visible:
		_fail("Main splash update modal [나중에] button click was blocked!")
		return
	main_inst.queue_free()
	await process_frame

	# 7. Android 뒤로가기 -> TitleView에서 바로 종료하지 않고 종료 확인 팝업 오픈 & [취소] 클릭 검증
	var tv_scene: PackedScene = load("res://ui/Views/TitleView.tscn") as PackedScene
	var tv: Control = tv_scene.instantiate() as Control
	root.add_child(tv)
	current_scene = tv
	await process_frame
	if is_quit_on_go_back():
		_fail("quit_on_go_back must be false so Android back button does not immediately quit!")
		return
	var back_handled: bool = bool(gs.call("handle_back_request"))
	if not back_handled:
		_fail("GameState.handle_back_request() did not handle back on TitleView")
		return
	await process_frame
	var exit_layer: CanvasLayer = gs.get("_exit_layer") as CanvasLayer
	if exit_layer == null or not exit_layer.visible:
		_fail("Exit confirmation popup did not appear on TitleView back request!")
		return
	var cancel_btn: Button = _find_button_by_text(exit_layer, "취소")
	if cancel_btn == null:
		_fail("Exit confirmation [취소] button not found")
		return
	await _click_control_center(cancel_btn)
	if exit_layer.visible:
		_fail("Exit confirmation [취소] button click failed!")
		return
	tv.queue_free()
	await process_frame

	print("[ALL PASSED] 7종 모달+로고업데이트+뒤로가기종료팝업 실제 클릭 · 128스텝 BGM · 12인 유기적 랠리 안무 QA 통과!")
	quit(0)
