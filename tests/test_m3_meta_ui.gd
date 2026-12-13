extends SceneTree

## M3 검증: 3슬롯 세이브/로드/삭제 · 환경 설정 영속화 · SaveSlotModal · SettingsModal · GuideModal · HallOfFameModal

func _fail(msg: String) -> void:
	push_error("[FAIL] " + msg)
	quit(1)


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var sm: Object = root.get_node_or_null("SaveManager")
	var gs: Object = root.get_node_or_null("GameState")
	if sm == null or gs == null:
		_fail("SaveManager or GameState missing")
		return

	var prev_settings: Dictionary = sm.call("load_settings") as Dictionary

	# 1. 3슬롯 저장/요약/삭제 테스트 (슬롯 2·3에 독립 구단 저장 후 정리)
	gs.call("new_career", "rebuild_dynasty", 2, "테스트 슬롯2 VC", "women")
	gs.call("new_career", "balanced_midtable", 3, "테스트 슬롯3 VC", "men")
	var slots: Array[Dictionary] = sm.call("list_save_slots", 3) as Array[Dictionary]
	if slots.size() != 3:
		_fail("list_save_slots(3) size != 3")
		return
	if not bool(slots[1].get("exists", false)) or str(slots[1].get("club_name", "")) != "테스트 슬롯2 VC":
		_fail("Slot 2 summary mismatch: " + str(slots[1]))
		return
	if not bool(slots[2].get("exists", false)) or str(slots[2].get("division", "")) != "men":
		_fail("Slot 3 division mismatch: " + str(slots[2]))
		return

	# 2. 환경 설정 저장/로드 왕복 검증
	var updated: Dictionary = gs.call("apply_and_save_settings", {"sfx_muted": true, "match_speed": 1.5}) as Dictionary
	if not bool(updated.get("sfx_muted", false)) or not is_equal_approx(float(updated.get("match_speed", 1.0)), 1.5):
		_fail("apply_and_save_settings failed")
		return
	var reloaded: Dictionary = sm.call("load_settings") as Dictionary
	if not bool(reloaded.get("sfx_muted", false)) or not is_equal_approx(float(reloaded.get("match_speed", 1.0)), 1.5):
		_fail("load_settings persistence failed")
		return

	# 3. 4대 모달 인스턴스화 & 오픈 검증
	var slot_m: SaveSlotModal = SaveSlotModal.new()
	root.add_child(slot_m)
	slot_m.open_for_load()
	if not slot_m.visible:
		_fail("SaveSlotModal did not open")
		return
	slot_m.queue_free()

	var set_m: SettingsModal = SettingsModal.new()
	root.add_child(set_m)
	set_m.open(true)
	if not set_m.visible:
		_fail("SettingsModal did not open")
		return
	set_m.queue_free()

	var guide_m: GuideModal = GuideModal.new()
	root.add_child(guide_m)
	guide_m.open(1)
	if not guide_m.visible:
		_fail("GuideModal did not open")
		return
	guide_m.queue_free()

	var hof_m: HallOfFameModal = HallOfFameModal.new()
	root.add_child(hof_m)
	var st: Dictionary = gs.get("current_state") as Dictionary
	(st["narrative_and_analytics"] as Dictionary)["hall_of_fame"] = [{
		"season": 1, "champion_id": "home", "champion_name": "테스트 슬롯3 VC",
		"player_rank": 1, "player_record": "6승 1패",
		"mvp_name": "김에이스", "mvp_club": "테스트 슬롯3 VC", "goal_achieved": true
	}]
	hof_m.open(st)
	if not hof_m.visible:
		_fail("HallOfFameModal did not open")
		return
	hof_m.queue_free()

	# 정리
	sm.call("delete_save", 2)
	sm.call("delete_save", 3)
	gs.call("apply_and_save_settings", prev_settings)

	print("[ALL PASSED] M3 3슬롯 세이브·설정·가이드·명예의 전당 모달 검증 완료!")
	quit(0)
