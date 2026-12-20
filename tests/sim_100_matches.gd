extends SceneTree

## 1단계 코어 엔진 헤드리스 자동 검증 및 100경기 밸런스 시뮬레이션 스위트
## 실행: godot_console --headless --path . -s res://tests/sim_100_matches.gd

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run_suite")


func _run_suite() -> void:
	print("============================================================")
	print("[PVM Test Suite] Phase 1 Core Engine Headless Verification")
	print("============================================================")

	_test_immutable_rules()
	if not _failures.is_empty():
		print("\n[FAIL] 단위 불변 규칙 검증 실패:")
		for f in _failures:
			print("  - %s" % f)
		quit(1)
		return

	print("\n[PASS] 모든 불변 규칙 단위 검증 통과 (0.72 하한선 / 리베로 MB 예외 / 더블 스위치 4회 / 6회 한도)\n")

	var sim_ok: bool = _run_100_balanced_matches()
	if not sim_ok or not _failures.is_empty():
		print("\n[FAIL] 100경기 시뮬레이션 중 오류 발생:")
		for f in _failures:
			print("  - %s" % f)
		quit(1)
		return

	print("\n[ALL PASSED] 1단계 코어 엔진 검증 완료!")
	quit(0)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)


func _test_immutable_rules() -> void:
	# 1. DataManager Autoload 확인
	var dm: Object = root.get_node_or_null("DataManager")
	_assert(dm != null, "DataManager Autoload 노드가 /root에 존재해야 합니다.")
	if dm != null:
		_assert(is_equal_approx(float(dm.call("get_const", "combined_debuff_floor", 0.0)), 0.72), "MasterData combined_debuff_floor == 0.72")
		_assert(int(dm.call("get_const", "max_subs_per_set", 0)) == 6, "MasterData max_subs_per_set == 6")
		_assert(int(dm.call("get_const", "shake_trigger_threshold", 0)) == 70, "MasterData shake_trigger_threshold == 70")

	# 2. 복합 디버프 하한선 0.72 검증 (탈진 0.75 * 흔들림 0.80 = 0.60 -> 0.72 보정)
	var db: Dictionary = _build_balanced_db()
	var eng: MatchEngine = MatchEngine.new()
	eng.setup_match(db, ["h1", "h4", "h3", "h2", "h5", "h6"], "hL", ["hBS", "hBOP", "hBOH"], ["a1", "a4", "a3", "a2", "a5", "a6"], "aL", ["aBS", "aBOP", "aBOH"])
	(eng.players_db["h2"] as Dictionary)["stamina"] = 20.0
	(eng.players_db["h2"] as Dictionary)["shake_gauge"] = 90
	(eng.players_db["h2"] as Dictionary)["stats"]["pwr"] = 100
	var eff_pwr: float = eng.get_effective_stat("h2", "pwr")
	_assert(eff_pwr >= 72.0 - 0.001 and is_equal_approx(eff_pwr, 72.0), "복합 디버프 하한선 0.72 위반: %.4f" % eff_pwr)

	# 3. 리베로 MB 1번 자리 서브 차례 예외 검증
	var rot: RotationManager = RotationManager.new()
	# slot 0 (1번 자리) = h3(MB), slot 5 (6번 자리) = h6(MB)
	rot.setup(["h3", "h4", "h1", "h2", "h5", "h6"], "hL", ["hBS", "hBOP", "hBOH"])
	var serving_court: Array[String] = rot.get_active_court_ids(db, true)
	_assert(serving_court[0] == "h3", "1번 자리 본인 팀 서브 차례일 때 MB(h3)가 유지되어야 합니다. 실제: %s" % serving_court[0])
	_assert(serving_court[5] == "hL", "6번 자리 후위 MB(h6)는 리베로(hL)로 교체되어야 합니다. 실제: %s" % serving_court[5])
	var receiving_court: Array[String] = rot.get_active_court_ids(db, false)
	_assert(receiving_court[0] == "hL", "리시브 차례일 때 1번 자리 MB(h3)는 리베로(hL)로 교체되어야 합니다. 실제: %s" % receiving_court[0])
	_assert(receiving_court[5] == "h6", "리베로는 코트에 1명만 투입되므로 6번 자리 MB(h6)는 유지되어야 합니다. 실제: %s" % receiving_court[5])

	# 4. 더블 스위치 왕복 4회 + 주전 OH 미오염 + 세트당 6회 한도 방어 검증
	rot.setup(["h1", "h4", "h3", "h2", "h5", "h6"], "hL", ["hBS", "hBOP", "hBOH"])
	# h1(S)는 slot 0에 있으므로 rotate_clockwise로 전위(slot 1..3) 진입 확인
	rot.rotate_clockwise() # [h4, h3, h2, h5, h6, h1] -> 5번 회전해 h1을 전위로
	rot.setup(["h5", "h1", "h3", "h2", "h4", "h6"], "hL", ["hBS", "hBOP", "hBOH"])
	var eval_act: Dictionary = rot.evaluate_double_switch_state(db)
	_assert(bool(eval_act.get("recommend_now", false)), "주전 세터 전위 시 더블 스위치 권장 플래그가 켜져야 합니다.")
	var res_ds1: Dictionary = rot.toggle_double_switch(db)
	_assert(bool(res_ds1.get("ok", false)) and rot.subs_used_this_set == 2 and rot.is_double_switched, "더블 스위치 투입 실패")
	_assert(rot.starter_ids[1] == "hBOP" and rot.starter_ids[4] == "hBS", "더블 스위치 투입 슬롯 매칭 오류")

	var res_ds2: Dictionary = rot.toggle_double_switch(db)
	_assert(bool(res_ds2.get("ok", false)) and rot.subs_used_this_set == 4 and not rot.is_double_switched, "더블 스위치 역교체 실패")
	_assert(rot.starter_ids[1] == "h1" and rot.starter_ids[4] == "h4" and rot.starter_ids[3] == "h2", "역교체 후 원 주전 복귀 및 OH 보존 실패")

	var res_sub5: Dictionary = rot.substitute_one_to_one(db, 3, "hBOH")
	_assert(bool(res_sub5.get("ok", false)) and rot.subs_used_this_set == 5, "5회차 1:1 교체 실패")
	var res_sub6: Dictionary = rot.substitute_one_to_one(db, 3, "h2")
	_assert(bool(res_sub6.get("ok", false)) and rot.subs_used_this_set == 6, "6회차 1:1 교체 실패")
	var res_sub7: Dictionary = rot.substitute_one_to_one(db, 3, "hBOH")
	_assert(not bool(res_sub7.get("ok", true)) and rot.subs_used_this_set == 6, "7회차 초과 1:1 교체가 차단되어야 합니다.")
	var res_ds_over: Dictionary = rot.toggle_double_switch(db)
	_assert(not bool(res_ds_over.get("ok", true)) and rot.subs_used_this_set == 6, "교체 6회 소진 후 더블 스위치가 차단되어야 합니다.")

	# 더블 스위치 중 잔여 교체 부족(5/6) 역교체 차단 + FIVB 15.6 재교체 제한 테스트
	var db_extra: Dictionary = db.duplicate(true)
	db_extra["hBMB"] = (db["h6"] as Dictionary).duplicate(true)
	db_extra["hBMB"]["name"] = "H_BMB"
	rot.setup(["h5", "h1", "h3", "h2", "h4", "h6"], "hL", ["hBS", "hBOP", "hBOH", "hBMB"])
	_assert(rot.subs_used_this_set == 0 and not rot.is_double_switched, "새 세트 초기화 실패")
	rot.toggle_double_switch(db_extra) # 2회
	rot.substitute_one_to_one(db_extra, 3, "hBOH") # 3회 (h2 -> hBOH)
	rot.substitute_one_to_one(db_extra, 3, "h2")   # 4회 (hBOH -> h2 원주전 복귀)
	var res_reentry_blocked: Dictionary = rot.substitute_one_to_one(db_extra, 3, "hBOH") # FIVB 15.6 재투입 금지!
	_assert(not bool(res_reentry_blocked.get("ok", true)) and rot.subs_used_this_set == 4, "FIVB 15.6 퇴장한 교체 선수 재투입이 차단되어야 합니다.")
	rot.substitute_one_to_one(db_extra, 2, "hBMB") # 5회 (h3 -> hBMB 합법 교체)
	var eval_blocked: Dictionary = rot.evaluate_double_switch_state(db_extra)
	_assert(not bool(eval_blocked.get("enabled", true)), "잔여 교체 1회일 때 더블 스위치 역교체가 비활성화되어야 합니다.")
	var res_rev_blocked: Dictionary = rot.toggle_double_switch(db_extra)
	_assert(not bool(res_rev_blocked.get("ok", true)) and rot.subs_used_this_set == 5, "잔여 교체 부족 시 역교체 차단 실패")


func _run_100_balanced_matches() -> bool:
	seed(20261128)
	var base_db: Dictionary = _build_balanced_db()

	var total_matches: int = 100
	var home_wins: int = 0
	var away_wins: int = 0
	var total_sets: int = 0
	var regular_sets: int = 0
	var close_20_23_sets: int = 0
	var deuce_regular_sets: int = 0
	var fifth_sets: int = 0
	var close_fifth_sets: int = 0

	var total_shake_events: int = 0
	var total_rallies: int = 0
	var max_subs_observed: int = 0
	var sub_cap_violations: int = 0
	var total_ds_activations: int = 0
	var total_ds_reverses: int = 0
	var total_one_to_one_subs: int = 0
	var over_cap_blocked_count: int = 0

	for m_idx in range(total_matches):
		var eng: MatchEngine = MatchEngine.new()
		var first_srv: String = "home" if (m_idx % 2 == 0) else "away"
		eng.setup_match(
			base_db,
			["h1", "h4", "h3", "h2", "h5", "h6"], "hL", ["hBS", "hBOP", "hBOH"],
			["a1", "a4", "a3", "a2", "a5", "a6"], "aL", ["aBS", "aBOP", "aBOH"],
			first_srv
		)
		# 균형 전력 헤드리스 벤치마크: 양 팀 대칭 AI 타임아웃/교체 관리 활성화
		eng.ai_managed_teams["home"] = true
		eng.ai_managed_teams["away"] = true

		var safety: int = 0
		var prev_set_num: int = 1
		var over_cap_tested_this_set: bool = false

		while not eng.is_match_over and safety < 1200:
			safety += 1
			if eng.set_num != prev_set_num:
				prev_set_num = eng.set_num
				over_cap_tested_this_set = false

			# 양 팀 로테이션 매니저 실전 스트레스 테스트 (더블 스위치 + 1:1 교체 + 6회 초과 방어)
			for rot in [eng.home_rot, eng.away_rot]:
				var ds_eval: Dictionary = rot.evaluate_double_switch_state(eng.players_db)
				if bool(ds_eval.get("recommend_now", false)):
					var mode_str: String = str(ds_eval.get("mode", ""))
					var ds_res: Dictionary = rot.toggle_double_switch(eng.players_db)
					if bool(ds_res.get("ok", false)):
						if mode_str == "ACTIVATE":
							total_ds_activations += 1
						else:
							total_ds_reverses += 1
				elif not rot.is_double_switched and rot.subs_used_this_set == 4 and (eng.home_score >= 16 or eng.away_score >= 16):
					# 왕복 4회 이후 1:1 OH 교체 2회로 정확히 6회 한도 도달 테스트
					var bench_oh: String = rot._find_bench_by_pos(eng.players_db, "OH")
					if bench_oh != "":
						var s_res: Dictionary = rot.substitute_one_to_one(eng.players_db, 3, bench_oh)
						if bool(s_res.get("ok", false)):
							total_one_to_one_subs += 1

				if rot.subs_used_this_set == 6 and not over_cap_tested_this_set:
					over_cap_tested_this_set = true
					if not rot.bench_ids.is_empty():
						var extra_res: Dictionary = rot.substitute_one_to_one(eng.players_db, 3, rot.bench_ids[0])
						if bool(extra_res.get("ok", false)):
							sub_cap_violations += 1
						else:
							over_cap_blocked_count += 1

				max_subs_observed = maxi(max_subs_observed, rot.subs_used_this_set)
				if rot.subs_used_this_set > 6:
					sub_cap_violations += 1

			eng.simulate_single_rally()

			for rot in [eng.home_rot, eng.away_rot]:
				max_subs_observed = maxi(max_subs_observed, rot.subs_used_this_set)
				if rot.subs_used_this_set > 6:
					sub_cap_violations += 1

		total_rallies += safety
		total_shake_events += eng.total_shake_events
		if eng.home_sets == 3:
			home_wins += 1
		else:
			away_wins += 1

		for s_info in eng.set_history:
			total_sets += 1
			var s_num: int = int(s_info.get("set_num", 1))
			var hs: int = int(s_info.get("home_score", 0))
			var as_val: int = int(s_info.get("away_score", 0))
			var hi: int = maxi(hs, as_val)
			var lo: int = mini(hs, as_val)

			if s_num < 5:
				regular_sets += 1
				if hi == 25 and lo >= 20 and lo <= 23:
					close_20_23_sets += 1
				elif hi > 25:
					deuce_regular_sets += 1
			else:
				fifth_sets += 1
				if (hi == 15 and lo >= 12) or hi > 15:
					close_fifth_sets += 1

	var close_20_23_pct: float = (float(close_20_23_sets) / float(maxi(1, regular_sets))) * 100.0
	var deuce_pct: float = (float(deuce_regular_sets) / float(maxi(1, regular_sets))) * 100.0
	var combined_close_reg_pct: float = (float(close_20_23_sets + deuce_regular_sets) / float(maxi(1, regular_sets))) * 100.0
	var fifth_close_pct: float = (float(close_fifth_sets) / float(maxi(1, fifth_sets))) * 100.0
	var shake_per_set: float = float(total_shake_events) / float(maxi(1, total_sets))

	print("------------------------------------------------------------")
	print("[100경기 균형 전력 시뮬레이션 리포트] (Seed: 20261128)")
	print("------------------------------------------------------------")
	print("• 총 경기 수: %d경기 | 홈 %d승 vs 어웨이 %d승 | 총 %d세트 (5세트 %d회) | 총 %d랠리" % [
		total_matches, home_wins, away_wins, total_sets, fifth_sets, total_rallies
	])
	print("• ① 평균 세트 접전 비율:")
	print("   - 정규 세트(1~4세트 %d세트) 중 25:20~25:23 접전: %d세트 (%.1f%%)" % [regular_sets, close_20_23_sets, close_20_23_pct])
	print("   - 정규 세트 듀스(26:24 이상) 접전: %d세트 (%.1f%%)" % [deuce_regular_sets, deuce_pct])
	print("   - 정규 세트 전체 접전(20점 이상 도달) 합계: %d/%d세트 (%.1f%%)" % [close_20_23_sets + deuce_regular_sets, regular_sets, combined_close_reg_pct])
	print("   - 5세트 접전(15:12 이상/듀스): %d/%d세트 (%.1f%%)" % [close_fifth_sets, fifth_sets, fifth_close_pct])
	print("• ② 세트당 '흔들림(멘탈 붕괴)' 발동 빈도:")
	print("   - 총 흔들림 발동: %d회 / %d세트 => 세트당 평균 %.3f회" % [total_shake_events, total_sets, shake_per_set])
	print("• ③ 교체 6회 한도 초과 버그 검증:")
	print("   - 세트당 최대 관측 교체 수: %d회 (한도: 6회)" % max_subs_observed)
	print("   - 더블 스위치 투입 %d회 / 역교체 %d회 / 1:1 교체 %d회" % [total_ds_activations, total_ds_reverses, total_one_to_one_subs])
	print("   - 의도적 6회 초과 교체 시도 차단: %d건 | 한도 초과 버그: %d건" % [over_cap_blocked_count, sub_cap_violations])
	print("------------------------------------------------------------")

	_assert(sub_cap_violations == 0, "교체 6회 한도 초과 버그 %d건 발생!" % sub_cap_violations)
	return sub_cap_violations == 0


func _build_balanced_db() -> Dictionary:
	var templates: Dictionary = {
		"1": {"pos": "S", "traits": [], "stats": {"srv": 75, "pwr": 58, "tec": 78, "set": 85, "rcv": 60, "blk": 54, "dig": 70, "jmp": 64, "spd": 76, "sta": 82, "vis": 85, "foc": 80, "clt": 78, "cmp": 80}},
		"2": {"pos": "OH", "traits": [], "stats": {"srv": 82, "pwr": 86, "tec": 78, "set": 55, "rcv": 72, "blk": 74, "dig": 70, "jmp": 85, "spd": 80, "sta": 82, "vis": 74, "foc": 78, "clt": 84, "cmp": 76}},
		"3": {"pos": "MB", "traits": ["block_killer"], "stats": {"srv": 70, "pwr": 80, "tec": 68, "set": 50, "rcv": 48, "blk": 86, "dig": 52, "jmp": 85, "spd": 72, "sta": 78, "vis": 68, "foc": 76, "clt": 74, "cmp": 74}},
		"4": {"pos": "OP", "traits": ["clutch_heart"], "stats": {"srv": 84, "pwr": 88, "tec": 75, "set": 52, "rcv": 54, "blk": 78, "dig": 60, "jmp": 85, "spd": 76, "sta": 80, "vis": 73, "foc": 75, "clt": 84, "cmp": 72}},
		"5": {"pos": "OH", "traits": ["glass_mental"], "stats": {"srv": 74, "pwr": 78, "tec": 80, "set": 60, "rcv": 74, "blk": 70, "dig": 74, "jmp": 80, "spd": 81, "sta": 83, "vis": 78, "foc": 72, "clt": 68, "cmp": 62}},
		"6": {"pos": "MB", "traits": [], "stats": {"srv": 68, "pwr": 76, "tec": 72, "set": 50, "rcv": 48, "blk": 80, "dig": 52, "jmp": 81, "spd": 76, "sta": 80, "vis": 70, "foc": 74, "clt": 70, "cmp": 73}},
		"L": {"pos": "L", "traits": ["mood_maker"], "stats": {"srv": 40, "pwr": 40, "tec": 82, "set": 75, "rcv": 88, "blk": 30, "dig": 90, "jmp": 55, "spd": 89, "sta": 90, "vis": 84, "foc": 86, "clt": 81, "cmp": 85}},
		"BS": {"pos": "S", "traits": [], "stats": {"srv": 77, "pwr": 60, "tec": 72, "set": 78, "rcv": 62, "blk": 62, "dig": 66, "jmp": 66, "spd": 76, "sta": 88, "vis": 76, "foc": 76, "clt": 72, "cmp": 74}},
		"BOP": {"pos": "OP", "traits": ["onepoint_server"], "stats": {"srv": 85, "pwr": 84, "tec": 72, "set": 50, "rcv": 52, "blk": 75, "dig": 58, "jmp": 82, "spd": 78, "sta": 90, "vis": 70, "foc": 74, "clt": 80, "cmp": 75}},
		"BOH": {"pos": "OH", "traits": [], "stats": {"srv": 76, "pwr": 80, "tec": 76, "set": 54, "rcv": 75, "blk": 71, "dig": 74, "jmp": 80, "spd": 80, "sta": 88, "vis": 74, "foc": 75, "clt": 76, "cmp": 76}}
	}
	var db: Dictionary = {}
	for prefix in ["h", "a"]:
		for suffix_var in templates.keys():
			var suffix: String = str(suffix_var)
			var tpl: Dictionary = (templates[suffix] as Dictionary).duplicate(true)
			tpl["name"] = "%s_%s" % [prefix.to_upper(), suffix]
			tpl["stamina"] = 100.0
			tpl["shake_gauge"] = 0
			db[prefix + suffix] = tpl
	return db
