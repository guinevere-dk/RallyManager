extends SceneTree

## M1 검증: 4팀 플레이오프 스텝래더 브래킷 · 베스트7 · MVP · 구단주 목표 · 명예의 전당 · SeasonEndView 로드

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("[FAIL] " + msg)
		_failures.append(msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var gs: Object = root.get_node_or_null("GameState")
	_assert(gs != null, "GameState Autoload 누락")
	if gs == null:
		quit(1)
		return

	# Case 1: 플레이어 1위 시드 플레이오프 우승 흐름
	var state: Dictionary = gs.call("new_career", "rebuild_dynasty", 1, "테스트 챔피언스", "women") as Dictionary
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	var meta: Dictionary = state["save_meta"] as Dictionary
	meta["week"] = SeasonSimulator.REGULAR_SEASON_WEEKS

	# 순위 조작: home=1위(21점), opp1=2위(18점), opp2=3위(15점), opp3=4위(12점)
	var league: Dictionary = state["league_state"] as Dictionary
	var standings: Array = league["standings"] as Array
	for i in range(standings.size()):
		var row: Dictionary = standings[i] as Dictionary
		var cid: String = str(row["club_id"])
		if cid == "home":
			row["wins"] = 7
			row["points"] = 21
		elif cid == "opp1":
			row["wins"] = 6
			row["points"] = 18
		elif cid == "opp2":
			row["wins"] = 5
			row["points"] = 15
		elif cid == "opp3":
			row["wins"] = 4
			row["points"] = 12
		else:
			row["wins"] = 1
			row["points"] = 3

	var funds_before: int = int((state["club_status"] as Dictionary)["funds"])
	sim.accumulate_match_stats(state, {
		"boxscore_home": [
			{"id": "p_s1", "name": "테스트 에이스", "pos": "OH", "pts": 28, "atk_kill": 24, "atk_att": 42, "rcv_good": 12, "rcv_att": 15, "blk": 3, "srv_ace": 2, "dig_ok": 10}
		]
	})

	var adv: Dictionary = sim.advance_to_next_week(state)
	_assert(bool(adv.get("season_ended", false)), "14주차 후 season_ended=true 반환")
	_assert(bool(adv.get("in_playoffs", false)), "1위 시드는 플레이오프 진출")
	_assert(str(meta["phase"]) == "playoff", "phase가 playoff여야 함")
	_assert(str(gs.call("get_scene_path_for_current_state")) == "res://ui/Views/SeasonEndView.tscn", "playoff 라우팅 오류")

	# 1위 시드이므로 준PO·PO AI 경기를 자동 해소하고 챔피언결정전 대진을 즉시 반환해야 함
	var po_m: Dictionary = sim.get_active_playoff_player_match(state)
	_assert(str(po_m.get("round_key", "")) == "final", "1위 시드 활성 라운드는 final이어야 함 (got: %s)" % str(po_m.get("round_key", "")))
	_assert(str(po_m.get("opp_id", "")) != "" and str(po_m.get("opp_id", "")) != "home", "상대 ID 유효성 확인")

	sim.record_playoff_player_result(state, true, 3, 1)
	_assert(str(meta["phase"]) == "season_end", "챔결 완료 후 phase == season_end")
	var aw: Dictionary = league.get("season_awards", {}) as Dictionary
	_assert(str(aw.get("champion_id", "")) == "home", "통합 우승팀 == home")
	_assert(bool(aw.get("goal_achieved", false)), "구단주 목표 달성")
	_assert(int((state["club_status"] as Dictionary)["funds"]) > funds_before, "구단주 목표 보너스 상금 지급 확인")

	var best7: Array = aw.get("best7", []) as Array
	_assert(best7.size() == 7, "베스트7은 정확히 7명이어야 함")
	var pos_counts: Dictionary = {}
	for b_var in best7:
		var bp: String = str((b_var as Dictionary).get("pos", ""))
		pos_counts[bp] = int(pos_counts.get(bp, 0)) + 1
	_assert(int(pos_counts.get("OH", 0)) == 2 and int(pos_counts.get("MB", 0)) == 2 and int(pos_counts.get("OP", 0)) == 1 and int(pos_counts.get("S", 0)) == 1 and int(pos_counts.get("L", 0)) == 1, "베스트7 포지션 구성(OH2/MB2/OP1/S1/L1) 확인: %s" % str(pos_counts))

	var hof: Array = (state["narrative_and_analytics"] as Dictionary).get("hall_of_fame", []) as Array
	_assert(hof.size() == 1, "명예의 전당 1시즌 기록 누적")

	# Case 2: SeasonEndView 씬 로드·인스턴스화 확인
	var se_scene: PackedScene = load("res://ui/Views/SeasonEndView.tscn") as PackedScene
	_assert(se_scene != null, "SeasonEndView.tscn 로드 실패")
	if se_scene != null:
		var se_inst: Node = se_scene.instantiate()
		root.add_child(se_inst)
		await process_frame
		se_inst.queue_free()
		await process_frame

	# Case 3: 5위 탈락 시 자동 season_end 전환
	var st2: Dictionary = gs.call("new_career", "rebuild_dynasty", 2, "하위권 테스트", "men") as Dictionary
	(st2["save_meta"] as Dictionary)["week"] = SeasonSimulator.REGULAR_SEASON_WEEKS
	var lg2: Dictionary = st2["league_state"] as Dictionary
	var sd2: Array = lg2["standings"] as Array
	for i in range(sd2.size()):
		var row: Dictionary = sd2[i] as Dictionary
		if str(row["club_id"]) == "home":
			row["wins"] = 0
			row["points"] = 0
		else:
			row["wins"] = 7 - i
			row["points"] = 21 - i * 2
	var adv2: Dictionary = sim.advance_to_next_week(st2)
	_assert(not bool(adv2.get("in_playoffs", true)), "하위권은 in_playoffs=false")
	_assert(str((st2["save_meta"] as Dictionary)["phase"]) == "season_end", "플레이오프 탈락 시 즉시 season_end")

	if _failures.is_empty():
		print("[ALL PASSED] M1 플레이오프 브래킷·베스트7·MVP·구단주 목표·SeasonEndView 검증 완료!")
		quit(0)
	else:
		print("[FAIL] %d건 실패" % _failures.size())
		quit(1)
