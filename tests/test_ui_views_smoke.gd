extends SceneTree

## 3-B단계 전체 UI 뷰 씬 로드·인스턴스화·ux_step 1~11 전환 스모크 테스트
## 실행: godot_console --headless --path . -s res://tests/test_ui_views_smoke.gd

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run_smoke")


func _run_smoke() -> void:
	print("============================================================")
	print("[PVM Smoke Test] Phase 3-B All UI Views & 11-Step Wiring")
	print("============================================================")

	var gs: Object = root.get_node_or_null("GameState")
	_assert(gs != null, "GameState Autoload 누락")
	var sm: Object = root.get_node_or_null("SoundManager")
	_assert(sm != null, "SoundManager Autoload 누락")
	if gs == null or sm == null:
		_finish_fail()
		return

	# SoundManager 프로시저럴 16비트 SFX & 음소거 토글 무결성 점검
	sm.call("play_click")
	sm.call("play_serve", 1.0)
	sm.call("play_receive", 2.0)
	sm.call("play_spike", 1.0)
	sm.call("play_block", 1.0)
	sm.call("play_whistle")
	sm.call("play_score", true)
	sm.call("play_score", false)
	var toggled: bool = bool(sm.call("toggle_mute"))
	_assert(toggled == true, "SoundManager.toggle_mute() 상태 전이 실패")
	sm.call("set_muted", false)
	_assert(not bool(sm.call("is_muted")), "SoundManager.set_muted(false) 복원 실패")
	print("  [PASS] SoundManager Autoload & 7종 프로시저럴 SFX / 음소거 검증")

	gs.call("new_career", "rebuild_dynasty", 1, "블루 스톰 VC")

	var scenes: Array[String] = [
		"res://ui/Views/TitleView.tscn",
		"res://ui/Views/HubView.tscn",
		"res://ui/Views/ScoutingView.tscn",
		"res://ui/Views/LockerRoomView.tscn",
		"res://ui/Views/MatchView.tscn",
		"res://ui/Views/PostMatchView.tscn",
		"res://ui/Views/MarketView.tscn",
		"res://ui/Views/DraftView.tscn"
	]

	for sc_path in scenes:
		var packed: PackedScene = load(sc_path) as PackedScene
		_assert(packed != null, "씬 로드 실패: %s" % sc_path)
		if packed == null:
			continue
		var inst: Node = packed.instantiate()
		_assert(inst != null, "씬 인스턴스화 실패: %s" % sc_path)
		root.add_child(inst)
		await process_frame
		inst.queue_free()
		await process_frame
		print("  [PASS] Loaded & mounted: %s" % sc_path)

	# ux_step 라우터 검증
	var expected_routes: Dictionary = {
		1: "res://ui/Views/PostMatchView.tscn",
		2: "res://ui/Views/PostMatchView.tscn",
		3: "res://ui/Views/PostMatchView.tscn",
		4: "res://ui/Views/HubView.tscn",
		5: "res://ui/Views/ScoutingView.tscn",
		6: "res://ui/Views/ScoutingView.tscn",
		7: "res://ui/Views/ScoutingView.tscn",
		8: "res://ui/Views/HubView.tscn",
		9: "res://ui/Views/LockerRoomView.tscn",
		10: "res://ui/Views/LockerRoomView.tscn",
		11: "res://ui/Views/MatchView.tscn"
	}
	for step_var in expected_routes.keys():
		var step: int = int(step_var)
		gs.call("advance_ux_step", step)
		var routed: String = str(gs.call("get_scene_path_for_current_state"))
		_assert(routed == str(expected_routes[step_var]), "ux_step %d 라우팅 오류: %s" % [step, routed])

	if not _failures.is_empty():
		_finish_fail()
		return

	print("------------------------------------------------------------")
	print("[ALL PASSED] 8개 UI 뷰 씬 로드 & ux_step 1~11 라우팅 무결성 확인 (크래시 0건)")
	print("------------------------------------------------------------")
	quit(0)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)


func _finish_fail() -> void:
	print("[FAIL] 스모크 테스트 실패:")
	for f in _failures:
		print("  - %s" % f)
	quit(1)
