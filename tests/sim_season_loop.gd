extends SceneTree

## 2단계 메타 루프, 세이브/로드 무결성, 8개 구단 리그, 소프트락 방어 및 공정 AI 드래프트 검증 스위트
## 실행: godot_console --headless --path . -s res://tests/sim_season_loop.gd

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run_all_tests")


func _run_all_tests() -> void:
	seed(20261128)
	print("============================================================")
	print("[PVM Test Suite] Phase 2 Meta Loop & Save/Load Verification")
	print("============================================================")

	var dm: Object = root.get_node_or_null("DataManager")
	var sm: Object = root.get_node_or_null("SaveManager")
	var gs: Object = root.get_node_or_null("GameState")
	_assert(dm != null and sm != null and gs != null, "DataManager, SaveManager, GameState Autoload가 모두 등록되어야 합니다.")
	if not _failures.is_empty():
		_abort_with_failures()
		return

	var t1_report: Dictionary = _test_rebuild_dynasty_full_season(sm, gs)
	var t2_report: Dictionary = _test_softlock_protections(gs)
	var t3_report: Dictionary = _test_ai_draft_fog_and_order(t1_report.get("draft_logs", []) as Array)

	if not _failures.is_empty():
		_abort_with_failures()
		return

	print("\n------------------------------------------------------------")
	print("[2단계 최종 헤드리스 검증 리포트]")
	print("------------------------------------------------------------")
	print("1. '재건의 명가(하드)' 1시즌 완주 & ux_step 1~11 세이브/로드:")
	print("   - 초기 자금 %d만 원 / S급 19세 유망주 %d명 확인" % [int(t1_report["init_funds"]), int(t1_report["s_rookies_found"])])
	print("   - 정규리그 %d주차(56경기: 플레이어 %d + AI %d) 완주 | 크래시 0건" % [SeasonSimulator.REGULAR_SEASON_WEEKS, int(t1_report["player_matches"]), int(t1_report["ai_matches"])])
	print("   - 최종 순위표 승/패 합계: %d승 %d패 | 시즌 이벤트 발동: %d회(상한 5회)" % [int(t1_report["total_wins"]), int(t1_report["total_losses"]), int(t1_report["season_events"])])
	print("   - ux_step 1~11 전 구간 세이브/로드 왕복 검증: %d/%d회 무결성 PASS" % [int(t1_report["save_roundtrips"]), int(t1_report["save_roundtrips"])])
	print("   - 비시즌 이벤트 %d건 + 스카우팅 5회(6회차 차단) + 역순 드래프트 8픽 + 차기 시즌(S%d) 진입 완료" % [
		int(t1_report["offseason_events"]),
		int(t1_report["next_season"])
	])
	print("2. 경제·로스터 소프트락 방어 테스트:")
	print("   - 파산 긴급 지원(+%d만 원, 신뢰도 %d -> %d, FA 제한 %d주): PASS" % [
		int(t2_report["bailout_grant"]),
		int(t2_report["trust_before"]),
		int(t2_report["trust_after"]),
		int(t2_report["fa_ban_weeks"])
	])
	print("   - FA 영입 제한 중 영입 차단: PASS | 7인 로스터 방출 시도 차단: PASS")
	print("   - 7인 로스터 부상 이벤트 100회 강제 추첨 발동 횟수: %d/100회 (완전 차단 PASS)" % int(t2_report["injury_triggers_at_7"]))
	print("   - 2군 유스 콜업(주급 %d만 원, 로스터 7->%d명) 후 부상 이벤트 재허용: PASS | 코치 4슬롯 고용/해고: PASS" % [
		int(t2_report["youth_wage"]),
		int(t2_report["roster_after_youth"])
	])
	print("3. 신인 드래프트 AI 스카우팅 오차(±15%) & 역순 지명:")
	print("   - 역순 지명 순서(8위->1위) 일치: PASS")
	print("   - AI 지명 감사 샘플 %d건 (드래프트 7건 + 독립 검증 100건): 오차 범위 [%.4f, +%.4f] (전수 ±0.15 이내 PASS)" % [
		int(t3_report["audited_count"]),
		float(t3_report["min_noise"]),
		float(t3_report["max_noise"])
	])
	print("------------------------------------------------------------")
	print("[ALL PASSED] 2단계 메타 루프·세이브/로드·소프트락·드래프트 검증 완료!")
	quit(0)


func _test_rebuild_dynasty_full_season(sm: Object, gs: Object) -> Dictionary:
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	var ai: AiDirector = gs.get("ai_director") as AiDirector

	var state: Dictionary = gs.call("new_career", "rebuild_dynasty", 1, "블루 스톰 VC") as Dictionary
	var init_funds: int = int((state["club_status"] as Dictionary)["funds"])
	_assert(init_funds == 3500, "재건의 명가 초기 자금은 3500이어야 합니다. 실제: %d" % init_funds)

	var players: Dictionary = (state["roster_management"] as Dictionary)["players"] as Dictionary
	var s_rookies_found: int = 0
	for pid_var in players.keys():
		var p: Dictionary = players[pid_var] as Dictionary
		if str(p.get("potential", "")) == "S" and int(p.get("age", 99)) == 19:
			s_rookies_found += 1
	_assert(s_rookies_found == 2, "재건의 명가 시나리오는 S급 19세 유망주 2명으로 시작해야 합니다. 실제: %d" % s_rookies_found)

	var roundtrips: int = 0
	var player_matches: int = 0
	var ai_matches: int = 0

	for w in range(1, SeasonSimulator.REGULAR_SEASON_WEEKS + 1):
		_assert(int((state["save_meta"] as Dictionary)["week"]) == w, "주차 불일치: 기대 %d" % w)

		# 4 -> 5 -> 6 -> 7 -> 8 -> 9 -> 10 -> 11 -> 1 -> 2 -> 3 -> 4 전체 ux_step 순환
		# 4: 메인 홈 (Phase A) - 주간 팀 이벤트 체크
		_verify_step_save_load(sm, gs, 4)
		roundtrips += 1
		var evt4: Dictionary = sim.roll_season_event(state, 4, false, false)
		if not evt4.is_empty():
			sim.apply_event_choice(state, evt4, 0)

		# 5: 전략 분석
		_verify_step_save_load(sm, gs, 5)
		roundtrips += 1

		# 6: 팀 연습 연출
		_verify_step_save_load(sm, gs, 6)
		roundtrips += 1
		sim.run_weekly_training(state, "balanced")

		# 7: 연습 결과 확인
		_verify_step_save_load(sm, gs, 7)
		roundtrips += 1

		# 8: 메인 홈 (Phase B)
		_verify_step_save_load(sm, gs, 8)
		roundtrips += 1

		# 9: 라커룸
		_verify_step_save_load(sm, gs, 9)
		roundtrips += 1

		# 10: 매치 인트로
		_verify_step_save_load(sm, gs, 10)
		roundtrips += 1

		# 11: 실전 경기 진행
		_verify_step_save_load(sm, gs, 11)
		roundtrips += 1
		var p_match_res: Dictionary = sim.run_player_match_headless(state)
		_assert(bool(p_match_res.get("ok", false)), "%d주차 플레이어 경기 실행 실패" % w)
		player_matches += 1

		# 1: 경기 종료
		_verify_step_save_load(sm, gs, 1)
		roundtrips += 1

		# 2: 경기 결과 확인 (나머지 3개 AI 대진 시뮬레이션 + 순위/주급 정산)
		var settle_res: Dictionary = sim.settle_week_matches_and_finances(state, p_match_res)
		ai_matches += int(settle_res.get("ai_matches_simulated", 0))
		_assert(int(settle_res.get("ai_matches_simulated", 0)) == 3, "%d주차 AI 경기는 3경기여야 합니다." % w)
		_verify_step_save_load(sm, gs, 2)
		roundtrips += 1

		# 3: 뉴스·팀 소식 (경기 후 이벤트 체크)
		var evt3: Dictionary = sim.roll_season_event(state, 3, bool(p_match_res.get("was_five_set", false)), false)
		if not evt3.is_empty():
			sim.apply_event_choice(state, evt3, 0)
		_verify_step_save_load(sm, gs, 3)
		roundtrips += 1

		# 다음 주차 전진
		var adv_res: Dictionary = sim.advance_to_next_week(state)
		if w < SeasonSimulator.REGULAR_SEASON_WEEKS:
			_assert(not bool(adv_res.get("season_ended", true)), "%d주차 후 시즌이 조기 종료되면 안 됩니다." % w)
		else:
			_assert(bool(adv_res.get("season_ended", false)), "14주차 종료 후 비시즌으로 전환되어야 합니다.")

	# 리그 56경기 완료 및 순위표 정합성 검증
	var league: Dictionary = state["league_state"] as Dictionary
	var standings: Array = league["standings"] as Array
	var total_wins: int = 0
	var total_losses: int = 0
	for row_var in standings:
		var row: Dictionary = row_var as Dictionary
		total_wins += int(row["wins"])
		total_losses += int(row["losses"])
	_assert(total_wins == 56 and total_losses == 56, "8구단 14라운드 총 승/패는 각각 56이어야 합니다. (승:%d, 패:%d)" % [total_wins, total_losses])

	var season_events: int = int((state["save_meta"] as Dictionary)["events_triggered_this_season"])
	_assert(season_events <= 5, "시즌 이벤트 상한(5회) 초과: %d" % season_events)

	# 비시즌 이벤트 3건 + 트라이아웃 스카우팅 5회 + 역순 드래프트 검증
	var off_res: Array[Dictionary] = sim.run_offseason_events(state, 3)
	var bonus_tickets: int = 0
	for orow in off_res:
		bonus_tickets += int(orow.get("scouting_tickets_bonus", 0))

	var draft_state: Dictionary = ai.generate_draft_class(1, 16, 0)
	var prospects: Array = draft_state["prospects"] as Array
	for i in range(5):
		var s_res: Dictionary = ai.scout_prospect(draft_state, str((prospects[i] as Dictionary)["id"]))
		_assert(bool(s_res.get("ok", false)), "%d회차 스카우팅 실패" % (i + 1))
	var over_scout: Dictionary = ai.scout_prospect(draft_state, str((prospects[5] as Dictionary)["id"]))
	_assert(not bool(over_scout.get("ok", true)), "기본 조사권 5회 소진 후 6회차 스카우팅은 차단되어야 합니다.")

	var expected_reverse: Array[String] = ai.get_reverse_draft_order(state)
	_assert(expected_reverse.size() == 8, "드래프트 순서는 8개 구단이어야 합니다.")
	_assert(expected_reverse[0] == str((standings[7] as Dictionary)["club_id"]) and expected_reverse[7] == str((standings[0] as Dictionary)["club_id"]), "역순 드래프트 순서(8위->1위) 불일치")

	var draft_res: Dictionary = ai.execute_rookie_draft(state, draft_state)
	_assert(bool(draft_res.get("ok", false)), "신인 드래프트 실행 실패")
	var draft_logs: Array = draft_res.get("pick_logs", []) as Array
	_assert(draft_logs.size() == 8, "1라운드 드래프트 지명은 8픽이어야 합니다.")

	var next_res: Dictionary = sim.start_next_season(state)
	_assert(int(next_res.get("season", 0)) == 2, "차기 시즌(2시즌) 진입 실패")
	_verify_step_save_load(sm, gs, 4)
	roundtrips += 1

	return {
		"init_funds": init_funds,
		"s_rookies_found": s_rookies_found,
		"player_matches": player_matches,
		"ai_matches": ai_matches,
		"total_wins": total_wins,
		"total_losses": total_losses,
		"season_events": season_events,
		"save_roundtrips": roundtrips,
		"offseason_events": off_res.size(),
		"draft_logs": draft_logs,
		"next_season": int(next_res.get("season", 2))
	}


func _verify_step_save_load(sm: Object, gs: Object, target_step: int) -> void:
	var ok_adv: bool = bool(gs.call("advance_ux_step", target_step))
	_assert(ok_adv, "ux_step %d 전이 및 저장 실패" % target_step)
	var cur: Dictionary = gs.get("current_state") as Dictionary
	var loaded: Dictionary = sm.call("load_game", 1) as Dictionary
	_assert(not loaded.is_empty(), "ux_step %d 재로드 결과 비어 있음" % target_step)
	if loaded.is_empty():
		return

	var c_meta: Dictionary = cur["save_meta"] as Dictionary
	var l_meta: Dictionary = loaded["save_meta"] as Dictionary
	_assert(int(l_meta["ux_step"]) == target_step, "로드 ux_step 불일치: %d != %d" % [int(l_meta["ux_step"]), target_step])
	_assert(int(l_meta["week"]) == int(c_meta["week"]), "로드 week 불일치")
	_assert(int(l_meta["season"]) == int(c_meta["season"]), "로드 season 불일치")
	_assert(int((loaded["club_status"] as Dictionary)["funds"]) == int((cur["club_status"] as Dictionary)["funds"]), "로드 funds 불일치")
	_assert(((loaded["league_state"] as Dictionary)["standings"] as Array).size() == 8, "로드 standings 8개 구단 불일치")
	_assert(((loaded["roster_management"] as Dictionary)["players"] as Dictionary).size() == ((cur["roster_management"] as Dictionary)["players"] as Dictionary).size(), "로드 players 수 불일치")


func _test_softlock_protections(gs: Object) -> Dictionary:
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	var ai: AiDirector = gs.get("ai_director") as AiDirector
	var state: Dictionary = sim.create_new_save_state("rebuild_dynasty", "소프트락 테스트 VC")

	# 1. 경제 파산 -> 구단주 긴급 지원(+3,000만 원, 신뢰도 -25, FA 1주 제한)
	var club: Dictionary = state["club_status"] as Dictionary
	var trust_before: int = int(club["owner_trust"])
	club["funds"] = -450
	var bailout_res: Dictionary = sim.check_and_apply_bailout(state)
	_assert(bool(bailout_res.get("triggered", false)), "자금 0 미만 시 구단주 긴급 지원이 발동해야 합니다.")
	_assert(int(club["funds"]) == 2550, "긴급 지원금 +3000 반영 오류: %d" % int(club["funds"]))
	_assert(int(club["owner_trust"]) == trust_before - 25, "신뢰도 -25 하락 오류")
	_assert(int(club["fa_ban_weeks_left"]) >= 1, "FA 영입 제한 1주 미적용")

	var fa_pool: Array[Dictionary] = ai.generate_fa_pool(1, 3)
	var blocked_fa: Dictionary = ai.sign_fa_player(state, fa_pool[0])
	_assert(not bool(blocked_fa.get("ok", true)), "FA 영입 제한 패널티 중에는 FA 영입이 차단되어야 합니다.")

	# 2. 로스터 7인 축소 -> 방출 차단 & 부상 결장 이벤트 0건 차단 & 2군 유스 콜업 복구
	var roster: Dictionary = state["roster_management"] as Dictionary
	var bench_copy: Array = (roster["bench_ids"] as Array).duplicate()
	for bid_var in bench_copy:
		var rel_res: Dictionary = ai.release_player(state, str(bid_var))
		_assert(bool(rel_res.get("ok", false)), "벤치 방출 실패: %s" % str(bid_var))

	_assert(sim.get_total_roster_count(state) == 7, "테스트용 로스터 7인 축소 실패")
	var starter_0: String = str((roster["starter_ids"] as Array)[0])
	var rel_blocked: Dictionary = ai.release_player(state, starter_0)
	_assert(not bool(rel_blocked.get("ok", true)), "7인 로스터에서 추가 방출이 차단되어야 합니다.")

	var injury_triggers_at_7: int = 0
	for _i in range(100):
		var evt: Dictionary = sim.roll_season_event(state, 3, true, true)
		if str(evt.get("id", "")) == "evt_ace_ankle_sprain":
			injury_triggers_at_7 += 1
	_assert(injury_triggers_at_7 == 0, "7인 로스터에서는 부상 결장 이벤트가 0회여야 합니다. 실제: %d" % injury_triggers_at_7)

	# 2군 유스 콜업 -> 8명 복구 및 부상 이벤트 pool 재개방 확인
	var callup_res: Dictionary = sim.call_up_youth_trainee(state, "OH")
	_assert(bool(callup_res.get("ok", false)), "2군 유스 콜업 실패")
	var youth_wage: int = int((callup_res["player"] as Dictionary).get("wage", 0))
	var roster_after_youth: int = sim.get_total_roster_count(state)
	_assert(roster_after_youth == 8 and youth_wage == 10, "유스 콜업 후 8인 및 주급 10만원 확인 실패")

	var injury_seen_at_8: bool = false
	for _j in range(50):
		var evt8: Dictionary = sim.roll_season_event(state, 3, true, true)
		if str(evt8.get("id", "")) == "evt_ace_ankle_sprain":
			injury_seen_at_8 = true
			break
	_assert(injury_seen_at_8, "8인 로스터 복구 후에는 부상 결장 이벤트가 다시 후보 풀에 포함되어야 합니다.")

	# 3. 코치 4슬롯 고용/해고 검증
	var dm: Object = root.get_node_or_null("DataManager")
	var coaches_pool: Array = dm.call("get_coach_pool", "offense") as Array
	_assert(not coaches_pool.is_empty(), "공격 코치 풀 비어 있음")
	var hire_res: Dictionary = ai.hire_coach(state, "offense", coaches_pool[0] as Dictionary, 4)
	_assert(bool(hire_res.get("ok", false)), "코치 고용 실패")
	var fire_res: Dictionary = ai.fire_coach(state, "offense")
	_assert(bool(fire_res.get("ok", false)), "코치 해고 실패")

	return {
		"bailout_grant": int(bailout_res.get("grant", 0)),
		"trust_before": trust_before,
		"trust_after": int(club["owner_trust"]),
		"fa_ban_weeks": int(club["fa_ban_weeks_left"]),
		"injury_triggers_at_7": injury_triggers_at_7,
		"youth_wage": youth_wage,
		"roster_after_youth": roster_after_youth
	}


func _test_ai_draft_fog_and_order(season_draft_logs: Array) -> Dictionary:
	var ai: AiDirector = AiDirector.new()
	var audited_count: int = 0
	var min_noise: float = 1.0
	var max_noise: float = -1.0

	# 1. 실제 시즌 드래프트 7개 AI 픽 감사
	for row_var in season_draft_logs:
		var row: Dictionary = row_var as Dictionary
		if str(row.get("club_id", "")) == "home":
			continue
		var noise: float = float(row.get("noise", 0.0))
		var pub_avg: float = float(row.get("public_avg", 0.0))
		var eval_score: float = float(row.get("evaluated_score", 0.0))
		_assert(noise >= -0.15001 and noise <= 0.15001, "AI 드래프트 오차 범위 초과: %.5f" % noise)
		_assert(absf(eval_score - pub_avg * (1.0 + noise)) < 0.01, "AI 드래프트 평가 공식 불일치")
		min_noise = minf(min_noise, noise)
		max_noise = maxf(max_noise, noise)
		audited_count += 1

	# 2. 독립 100회 샘플 감사
	var draft_state: Dictionary = ai.generate_draft_class(99, 16, 0)
	var prospects: Array[Dictionary] = []
	for p_var in (draft_state["prospects"] as Array):
		prospects.append(p_var as Dictionary)

	for _k in range(100):
		var ev: Dictionary = ai.evaluate_ai_draft_pick(prospects)
		var n: float = float(ev.get("noise", 0.0))
		var p_avg: float = float(ev.get("public_avg", 0.0))
		var sc: float = float(ev.get("evaluated_score", 0.0))
		_assert(n >= -0.15001 and n <= 0.15001, "독립 AI 평가 오차 범위 초과: %.5f" % n)
		_assert(absf(sc - p_avg * (1.0 + n)) < 0.01, "독립 AI 평가 공식 불일치")
		min_noise = minf(min_noise, n)
		max_noise = maxf(max_noise, n)
		audited_count += 1

	return {
		"audited_count": audited_count,
		"min_noise": min_noise,
		"max_noise": max_noise
	}


func _abort_with_failures() -> void:
	print("\n[FAIL] 2단계 검증 실패 항목:")
	for f in _failures:
		print("  - %s" % f)
	quit(1)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
