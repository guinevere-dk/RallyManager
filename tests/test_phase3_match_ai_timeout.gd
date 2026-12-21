extends SceneTree

## Phase 3 정밀 검증 스위트:
## 1) 서브 존(엔드라인 외곽 ±28px) 강제 고정 + 클램프 예외 + 도착 확인(<6px) / 1.2s 타임아웃 안전 스냅 (1세트 중반 & 2~5세트 시작)
## 2) 수석코치 더블 스위치 스마트 트리거 (14점+, ±3점, 잔여 4회+, 세트당 1회) & 주전 복귀 1회 & 초반 전술 조언 분산
## 3) 상대 AI 감독 능동적 개입 (작전타임, 체력<=55% 교체, OH 리시브 교체, 원포인트 서버, 전략형 더블 스위치, 에이스 집중 블로킹, 강서브 모험)
## 4) 홈·원정 작전타임 연출 시퀀스 (1x 자동 전환, 부저 API, 양팀 반원 집합 move_toward, 터치 스킵, 대응 지시 미차감, 0.6s RESET_WALK 복귀)

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)


func _initialize() -> void:
	create_timer(20.0).timeout.connect(func() -> void:
		push_error("[FAIL] test_phase3_match_ai_timeout timed out")
		quit(1)
	)
	call_deferred("_run_all")


func _run_all() -> void:
	print("============================================================")
	print("[Phase 3 QA] Serve Zone / Smart DS / Opponent AI / Timeout Seq")
	print("============================================================")

	await _test_1_serve_zone_and_sets()
	_test_2_smart_double_switch_and_early_tactics()
	_test_3_opponent_ai_coach_interventions()
	await _test_4_timeout_sequence_home_and_away()

	if not _failures.is_empty():
		print("\n[FAIL] Phase 3 검증 실패 (%d건):" % _failures.size())
		for f in _failures:
			print("  - %s" % f)
		quit(1)
		return

	print("\n[ALL PASSED] Phase 3 모든 명세 검증 통과!")
	quit(0)


func _build_test_db() -> Dictionary:
	var tpls: Dictionary = {
		"1": {"pos": "S", "traits": [], "stats": {"srv": 74, "pwr": 58, "tec": 78, "set": 85, "rcv": 60, "blk": 54, "dig": 70, "jmp": 64, "spd": 76, "sta": 82, "vis": 85, "foc": 80, "clt": 78, "cmp": 80}},
		"2": {"pos": "OH", "traits": [], "stats": {"srv": 80, "pwr": 86, "tec": 78, "set": 55, "rcv": 72, "blk": 74, "dig": 70, "jmp": 85, "spd": 80, "sta": 82, "vis": 74, "foc": 78, "clt": 84, "cmp": 76}},
		"3": {"pos": "MB", "traits": ["block_killer"], "stats": {"srv": 70, "pwr": 80, "tec": 68, "set": 50, "rcv": 48, "blk": 86, "dig": 52, "jmp": 85, "spd": 72, "sta": 78, "vis": 68, "foc": 76, "clt": 74, "cmp": 74}},
		"4": {"pos": "OP", "traits": ["clutch_heart"], "stats": {"srv": 84, "pwr": 88, "tec": 75, "set": 52, "rcv": 54, "blk": 78, "dig": 60, "jmp": 85, "spd": 76, "sta": 80, "vis": 73, "foc": 75, "clt": 84, "cmp": 72}},
		"5": {"pos": "OH", "traits": [], "stats": {"srv": 74, "pwr": 78, "tec": 80, "set": 60, "rcv": 70, "blk": 70, "dig": 74, "jmp": 80, "spd": 81, "sta": 83, "vis": 78, "foc": 72, "clt": 68, "cmp": 70}},
		"6": {"pos": "MB", "traits": [], "stats": {"srv": 68, "pwr": 76, "tec": 72, "set": 50, "rcv": 48, "blk": 80, "dig": 52, "jmp": 81, "spd": 76, "sta": 80, "vis": 70, "foc": 74, "clt": 70, "cmp": 73}},
		"L": {"pos": "L", "traits": ["mood_maker"], "stats": {"srv": 40, "pwr": 40, "tec": 82, "set": 75, "rcv": 88, "blk": 30, "dig": 90, "jmp": 55, "spd": 89, "sta": 90, "vis": 84, "foc": 86, "clt": 81, "cmp": 85}},
		"BS": {"pos": "S", "traits": [], "stats": {"srv": 77, "pwr": 60, "tec": 72, "set": 78, "rcv": 62, "blk": 62, "dig": 66, "jmp": 66, "spd": 76, "sta": 88, "vis": 76, "foc": 76, "clt": 72, "cmp": 74}},
		"BOP": {"pos": "OP", "traits": ["onepoint_server"], "stats": {"srv": 92, "pwr": 84, "tec": 72, "set": 50, "rcv": 52, "blk": 75, "dig": 58, "jmp": 82, "spd": 78, "sta": 92, "vis": 70, "foc": 74, "clt": 80, "cmp": 75}},
		"BOH": {"pos": "OH", "traits": [], "stats": {"srv": 76, "pwr": 78, "tec": 76, "set": 54, "rcv": 86, "blk": 71, "dig": 84, "jmp": 80, "spd": 80, "sta": 92, "vis": 74, "foc": 75, "clt": 76, "cmp": 78}}
	}
	var db: Dictionary = {}
	for prefix in ["h", "a"]:
		for suffix_v in tpls.keys():
			var sfx: String = str(suffix_v)
			var row: Dictionary = (tpls[sfx] as Dictionary).duplicate(true)
			row["name"] = "%s_%s" % [prefix.to_upper(), sfx]
			row["stamina"] = 100.0
			row["shake_gauge"] = 0
			db[prefix + sfx] = row
	return db


func _test_1_serve_zone_and_sets() -> void:
	print("\n[1] 서브 존(±28px) 강제 고정 & 도착 확인 / 타임아웃 스냅 검증")
	var eng: MatchEngine = MatchEngine.new()
	eng.setup_match(_build_test_db(), ["h1", "h4", "h3", "h2", "h5", "h6"], "hL", ["hBS", "hBOP", "hBOH"], ["a1", "a4", "a3", "a2", "a5", "a6"], "aL", ["aBS", "aBOP", "aBOH"], "home")
	var cr: CourtRenderer = CourtRenderer.new()
	root.add_child(cr)
	cr.bind_engine(eng)
	cr.set_playback_speed(1.0)
	await process_frame

	# Home / Away serve_zone_pos가 엔드라인 바깥 정확히 ±28px인지 확인
	var h_end: Vector2 = cr._court_point(-1.0, 0.80)
	var h_sz: Vector2 = cr.get_serve_zone_pos("home")
	_assert(is_equal_approx(h_sz.x, h_end.x - 28.0), "홈 serve_zone_pos는 엔드라인 -28px이어야 함 (실제 %.2f vs %.2f)" % [h_sz.x, h_end.x - 28.0])

	var a_end: Vector2 = cr._court_point(1.0, 0.20)
	var a_sz: Vector2 = cr.get_serve_zone_pos("away")
	_assert(is_equal_approx(a_sz.x, a_end.x + 28.0), "원정 serve_zone_pos는 엔드라인 +28px이어야 함 (실제 %.2f vs %.2f)" % [a_sz.x, a_end.x + 28.0])

	# 서버가 코트 내부(x=0 근처)에 있는 상태에서 serve 비트가 시작되면 즉시 토스하지 않고 대기해야 함
	cr.reset_positions_for_new_set()
	var h_srv_pid: String = eng.home_rot.get_active_court_ids(eng.players_db, true)[0]
	cr._player_norm_pos[h_srv_pid] = Vector2(-0.18, 0.72)  # 강제로 코트 안쪽에 배치
	var fake_serve_step: Array[Dictionary] = [{
		"type": "serve", "team": "home", "channel": "offense",
		"actor": h_srv_pid, "target_team": "away", "target_actor": "a5",
		"outcome": "ok", "callout_text": "", "callout_style": ""
	}]
	cr._on_rally_choreography_ready(fake_serve_step)
	_assert(cr.is_serve_ready_waiting(), "코트 안에 있는 서버는 serve_zone_pos 도착 전까지 서브 대기해야 함")
	_assert(not bool(cr.get("_beat_launched")), "도착 전 서브 발사 금지")

	# 1.2초 타임아웃 전에는 이동 진행, 최대 1.2초 초과 시 serve_zone_pos로 안전 스냅 후 루틴 개시
	for _i in range(8):
		cr._process(0.05)
	var mid_pt: Vector2 = cr._find_player_screen_pos("home", h_srv_pid)
	_assert(mid_pt.x < cr._court_point(-0.18, 0.72).x - 20.0, "대기 중 서버가 엔드라인 외곽으로 걸어 이동해야 함")

	# 강제 1.2s 타임아웃 스냅 검증 (아주 먼 위치에 다시 묶어도 1.2s 내 스냅)
	cr._player_norm_pos[h_srv_pid] = Vector2(-0.10, 0.20)
	cr._serve_ready_wait_timer = 1.18
	cr._process(0.05)
	_assert(not cr.is_serve_ready_waiting(), "1.2초 타임아웃 시 서브 대기가 해제되어야 함")
	var snapped_pt: Vector2 = cr._find_player_screen_pos("home", h_srv_pid)
	_assert(snapped_pt.distance_to(h_sz) < 6.0, "타임아웃 시 serve_zone_pos로 안전 스냅되어야 함 (dist=%.2f)" % snapped_pt.distance_to(h_sz))

	# 안티오버랩 클램프에서 서버가 코트 안쪽으로 밀리지 않는지 확인
	var court_h: Array[String] = eng.home_rot.get_active_court_ids(eng.players_db, true)
	cr._player_norm_pos[h_srv_pid] = cr.get_serve_zone_norm("home")
	cr._player_norm_pos[court_h[4]] = cr.get_serve_zone_norm("home") + Vector2(0.05, 0.0)
	cr._apply_team_anti_overlap(court_h, "home", "", [], h_srv_pid)
	var after_ao_pt: Vector2 = cr._find_player_screen_pos("home", h_srv_pid)
	_assert(after_ao_pt.distance_to(h_sz) < 1.0, "서버는 코트 내부 클램프/밀어내기에서 예외 처리되어야 함 (dist=%.2f)" % after_ao_pt.distance_to(h_sz))

	# 1세트 중반 & 2~5세트 시작 시 모두 엔드라인 외곽 서브 검증
	for s_num in [1, 2, 3, 4, 5]:
		eng.set_num = s_num
		eng.serving_team = "home" if (s_num % 2 == 1) else "away"
		cr.start_opening_ready_beat(0.5, s_num, "SET %d" % s_num, false)
		var srv_team: String = eng.serving_team
		var srv_court: Array[String] = eng.home_rot.get_active_court_ids(eng.players_db, true) if srv_team == "home" else eng.away_rot.get_active_court_ids(eng.players_db, true)
		var spid: String = srv_court[0]
		var spt: Vector2 = cr._find_player_screen_pos(srv_team, spid)
		var expect_sz: Vector2 = cr.get_serve_zone_pos(srv_team)
		_assert(spt.distance_to(expect_sz) < 2.0, "%d세트 시작 시 %s 서버가 serve_zone_pos에 있어야 함 (dist=%.2f)" % [s_num, srv_team, spt.distance_to(expect_sz)])
		if srv_team == "home":
			_assert(spt.x < cr._court_point(-1.0, 0.80).x - 20.0, "%d세트 홈 서버가 엔드라인 바깥에 있어야 함" % s_num)
		else:
			_assert(spt.x > cr._court_point(1.0, 0.20).x + 20.0, "%d세트 원정 서버가 엔드라인 바깥에 있어야 함" % s_num)

	# 1세트 중반 점수(12:11) + 로테이션 후 원정 서버 테스트
	eng.set_num = 1
	eng.home_score = 12
	eng.away_score = 11
	eng.serving_team = "away"
	eng.away_rot.rotate_clockwise()
	cr._player_norm_pos[eng.away_rot.get_active_court_ids(eng.players_db, true)[0]] = Vector2(0.25, 0.50)
	cr.start_reset_walk(0.60)
	for _r in range(30):
		cr._process(0.04)
	var mid_srv_pid: String = eng.away_rot.get_active_court_ids(eng.players_db, true)[0]
	var mid_srv_pt: Vector2 = cr._find_player_screen_pos("away", mid_srv_pid)
	_assert(mid_srv_pt.distance_to(a_sz) < 6.0, "1세트 중반 RESET_WALK 후 원정 서버가 serve_zone_pos에 도착해야 함 (dist=%.2f)" % mid_srv_pt.distance_to(a_sz))

	cr.queue_free()
	await process_frame
	print("  [PASS] 서브 존(±28px) · 클램프 예외 · 도착 확인 · 1.2s 스냅 · 1~5세트 전환 검증")


func _test_2_smart_double_switch_and_early_tactics() -> void:
	print("\n[2] 수석코치 더블 스위치 스마트 트리거 & 초반 전술 조언 분산 검증")
	var md: MatchDirector = MatchDirector.new()
	var eng: MatchEngine = md.engine
	eng.setup_match(_build_test_db(), ["h5", "h1", "h3", "h2", "h4", "h6"], "hL", ["hBS", "hBOP", "hBOH"], ["a1", "a4", "a3", "a2", "a5", "a6"], "aL", ["aBS", "aBOP", "aBOH"], "home")
	var advices: Array[Dictionary] = []
	md.coach_advice_triggered.connect(func(badge: String, msg: String, act: String) -> void:
		advices.append({"badge": badge, "msg": msg, "action": act, "meta": md.last_advice_meta.duplicate(true)})
	)

	# 2-A) 초반(5:4, 세터 전위 h1=slot1): 더블 스위치 제안 절대 금지!
	eng.home_score = 5
	eng.away_score = 4
	md.evaluate_touchline_advice()
	for a in advices:
		_assert(str(a["action"]) != "double_switch", "세트 초반(5:4)에 더블 스위치 제안 금지!")

	# 2-B) 초반 강서브 연속 실점 -> 안정 리시브 전환 조언 발동 (교체권 미소모)
	eng.home_rcv_loss_streak = 2
	md.evaluate_touchline_advice()
	_assert(not advices.is_empty() and str(advices[-1]["action"]) == "tactic_stable_receive", "초반 강서브 연속 실점 시 안정 리시브 조언이 나와야 함")
	eng.home_rcv_loss_streak = 0

	# 2-C) 초반 공격 막힘 연속 실점 -> 공격 루트 변경 조언 발동
	eng.home_score = 8
	eng.away_score = 7
	eng.home_atk_block_loss_streak = 2
	md.evaluate_touchline_advice()
	_assert(str(advices[-1]["action"]) == "tactic_switch_attack", "공격 막힘 연속 실점 시 공격 루트 변경 조언이 나와야 함")
	eng.home_atk_block_loss_streak = 0

	# 2-D) 14점 이상이지만 점수 차 4점 이상(16:12) -> 더블 스위치 제안 금지
	eng.home_score = 16
	eng.away_score = 12
	var cnt_before: int = advices.size()
	md.evaluate_touchline_advice()
	for i in range(cnt_before, advices.size()):
		_assert(str(advices[i]["action"]) != "double_switch", "점수 차 ±3 초과(16:12) 시 더블 스위치 제안 금지!")

	# 2-E) 14점 이상 + ±3점 + 남은 교체 < 4회(subs_used=3) -> 더블 스위치 제안 금지
	eng.home_score = 15
	eng.away_score = 14
	eng.home_rot.subs_used_this_set = 3
	cnt_before = advices.size()
	md.evaluate_touchline_advice()
	for i in range(cnt_before, advices.size()):
		_assert(str(advices[i]["action"]) != "double_switch", "남은 교체 3회(<4) 시 더블 스위치 제안 금지!")

	# 2-F) 14점+ & ±3점 이내 & 잔여 교체 4회+ & 세트당 제안 0회 -> 더블 스위치 투입 제안 정확히 1회 발동!
	eng.home_rot.subs_used_this_set = 2
	md.evaluate_touchline_advice()
	_assert(str(advices[-1]["action"]) == "double_switch" and str((advices[-1]["meta"] as Dictionary).get("ds_mode", "")) == "ACTIVATE", "조건 충족 시 더블 스위치 ACTIVATE 제안 발동해야 함")

	# 같은 세트 내 2회차 재제안 차단 확인
	cnt_before = advices.size()
	md.evaluate_touchline_advice()
	_assert(advices.size() == cnt_before, "세트당 더블 스위치 ACTIVATE 제안은 최대 1회여야 함")

	# 2-G) 더블 스위치 발동 후 백업 세터가 후위로 돌아왔을 때 주전 복귀 제안 1회만 노출
	eng.home_rot.subs_used_this_set = 0
	var ds_ok: Dictionary = eng.home_rot.toggle_double_switch(eng.players_db)
	_assert(bool(ds_ok.get("ok", false)), "테스트용 더블 스위치 실행 성공해야 함")
	# 백업 세터(hBS)가 후위(slot 0,4,5)에 오도록 회전 확인 (이미 slot 4에 있음!)
	md.evaluate_touchline_advice()
	_assert(str(advices[-1]["action"]) == "double_switch" and str((advices[-1]["meta"] as Dictionary).get("ds_mode", "")) == "REVERSE", "백업 세터 후위 복귀 시 REVERSE 제안 1회 노출해야 함")
	cnt_before = advices.size()
	md.evaluate_touchline_advice()
	_assert(advices.size() == cnt_before, "주전 복귀 REVERSE 제안은 세트당 1회만 노출해야 함")

	md.free()
	print("  [PASS] 더블 스위치 스마트 조건(14점+ · ±3점 · 잔여4+ · 세트당 1회) & 초반 전술 분산 검증")


func _test_3_opponent_ai_coach_interventions() -> void:
	print("\n[3] 상대 AI 감독 능동적 개입(작전타임/교체/OH수비/원포인트/더블스위치/전술변경) 검증")
	var eng: MatchEngine = MatchEngine.new()
	var events: Array[Dictionary] = []
	eng.ai_tactical_event.connect(func(team: String, action: String, msg: String) -> void:
		events.append({"team": team, "action": action, "msg": msg, "bubble": str(eng.last_ai_bubble_text.get(team, ""))})
	)

	# 3-A) 18점+ 2~3점 차 열세 시 승부수 작전타임
	eng.setup_match(_build_test_db(), ["h1", "h4", "h3", "h2", "h5", "h6"], "hL", ["hBS", "hBOP", "hBOH"], ["a5", "a1", "a3", "a2", "a4", "a6"], "aL", ["aBS", "aBOP", "aBOH"], "away")
	eng.set_team_profile("away", "strong", "tactical", "수원 스카이라인즈")
	eng.home_score = 20
	eng.away_score = 18
	eng.home_streak = 1
	eng._rally_counter = 20
	eng._evaluate_ai_team_management("away", "카밀라 스파이크 득점!")
	_assert(eng.away_timeouts == 1 and not events.is_empty() and str(events[-1]["action"]) == "timeout", "18점+ 2점 차 열세 시 상대 AI 승부수 작전타임 발동해야 함")

	# 3-B) 4연속 실점 흐름 차단 작전타임
	eng.home_streak = 4
	eng._rally_counter = 25
	eng._evaluate_ai_team_management("away", "서브 에이스!!")
	_assert(eng.away_timeouts == 0, "4연속 실점 시 상대 AI 2번째 작전타임 발동해야 함")

	# 3-C) 주전 체력 55% 이하 벤치 교체 (세터 후위 배치로 체력 교체 경로 단독 검증)
	events.clear()
	eng._rally_counter = 30
	eng.away_rot.rotate_clockwise()
	eng.away_rot.rotate_clockwise()
	eng.away_rot.rotate_clockwise()
	eng._ai_ds_used_this_set["away"] = true
	(eng.players_db["a2"] as Dictionary)["stamina"] = 54.0
	eng._evaluate_ai_team_management("away", "스파이크 득점")
	_assert(not events.is_empty() and str(events[-1]["action"]) == "sub", "주전 체력 55% 이하 시 상대 AI 벤치 교체 발동해야 함")

	# 3-D) 리시브 효율 급락 OH 수비 전문 교체
	var eng2: MatchEngine = MatchEngine.new()
	var ev2: Array[Dictionary] = []
	eng2.ai_tactical_event.connect(func(team: String, action: String, msg: String) -> void:
		ev2.append({"team": team, "action": action, "msg": msg})
	)
	eng2.setup_match(_build_test_db(), ["h1", "h4", "h3", "h2", "h5", "h6"], "hL", ["hBS", "hBOP", "hBOH"], ["a1", "a4", "a3", "a2", "a5", "a6"], "aL", ["aBS", "aBOP", "aBOH"], "away")
	eng2.set_team_profile("away", "strong", "tactical", "수원 스카이라인즈")
	eng2._set_rcv_stats["a5"] = {"att": 4, "good": 1, "err": 2} # 25% 효율 급락
	eng2._rally_counter = 10
	eng2._evaluate_ai_team_management("away", "리시브 튕김")
	_assert(not ev2.is_empty() and str(ev2[-1]["msg"]).find("수비 교체") != -1, "리시브 급락 OH는 수비 전문 교체되어야 함")

	# 3-E) 18점+ 승부처 원포인트 서버 투입
	var eng3: MatchEngine = MatchEngine.new()
	var ev3: Array[Dictionary] = []
	eng3.ai_tactical_event.connect(func(team: String, action: String, msg: String) -> void:
		ev3.append({"team": team, "action": action, "msg": msg})
	)
	eng3.setup_match(_build_test_db(), ["h1", "h4", "h3", "h2", "h5", "h6"], "hL", ["hBS", "hBOP", "hBOH"], ["a2", "a4", "a3", "a1", "a5", "a6"], "aL", ["aBOP"], "away")
	eng3.set_team_profile("away", "strong", "tactical", "수원 스카이라인즈")
	eng3.home_score = 19
	eng3.away_score = 19
	eng3.serving_team = "away"
	eng3._rally_counter = 38
	eng3._evaluate_ai_team_management("away", "사이드아웃")
	_assert(not ev3.is_empty() and str(ev3[-1]["msg"]).find("원포인트 서버") != -1, "18점+ 승부처 원포인트 서버 투입 발동해야 함")

	# 3-F) 강팀/전략형 감독 후반 접전 더블 스위치
	var eng4: MatchEngine = MatchEngine.new()
	var ds_triggered: Array[bool] = [false]
	eng4.ai_tactical_event.connect(func(_t: String, action: String, _m: String) -> void:
		if action == "double_switch":
			ds_triggered[0] = true
	)
	for trial in range(12):
		eng4.setup_match(_build_test_db(), ["h1", "h4", "h3", "h2", "h5", "h6"], "hL", ["hBS", "hBOP", "hBOH"], ["a5", "a1", "a3", "a2", "a4", "a6"], "aL", ["aBS", "aBOP", "aBOH"], "home")
		eng4.set_team_profile("away", "strong", "tactical", "수원 스카이라인즈")
		eng4.home_score = 18
		eng4.away_score = 17
		eng4._rally_counter = 20
		eng4._evaluate_ai_team_management("away", "득점")
		if ds_triggered[0]:
			break
	_assert(ds_triggered[0], "강팀/전략형 상대 감독은 후반 접전에서 더블 스위치를 실행해야 함")

	# 3-G) 전술 변경: 에이스 연속 득점 집중 블로킹 + 열세 시 강서브 모험
	var eng5: MatchEngine = MatchEngine.new()
	var tac_msgs: Array[String] = []
	eng5.ai_tactical_event.connect(func(_t: String, action: String, msg: String) -> void:
		if action == "tactic":
			tac_msgs.append(msg)
	)
	eng5.setup_match(_build_test_db(), ["h1", "h4", "h3", "h2", "h5", "h6"], "hL", ["hBS", "hBOP", "hBOH"], ["a1", "a4", "a3", "a2", "a5", "a6"], "aL", ["aBS", "aBOP", "aBOH"], "home")
	eng5.set_team_profile("away", "strong", "tactical", "수원 스카이라인즈")
	eng5.home_score = 10
	eng5.away_score = 8
	eng5.hot_attacker_streak["home"] = {"pid": "h4", "count": 2}
	eng5._rally_counter = 10
	eng5._update_ai_tactics("away")
	_assert(str((eng5.ai_tactics["away"] as Dictionary).get("ace_focus", "")) == "h4", "연속 득점 공격수(h4)를 에이스 집중 블로킹 대상으로 지정해야 함")
	_assert(str((eng5.ai_tactics["away"] as Dictionary).get("serve", "")) == "power", "열세 시 강서브 모험으로 전환해야 함")
	_assert(not tac_msgs.is_empty() and tac_msgs[0].find("집중 블로킹") != -1, "전술 변경 시 ai_tactical_event('tactic') 알림을 발행해야 함")
	_assert(str(eng5.last_ai_bubble_text.get("away", "")) != "", "상대 감독 짧은 말풍선 텍스트가 설정되어야 함")

	# 3-H) 다음 전술 변경 알림: 강서브 모험 전환 확인
	eng5.hot_attacker_streak["home"] = {"pid": "", "count": 0}
	eng5.ai_tactics["away"]["serve"] = "auto"
	eng5._rally_counter = 15
	eng5._update_ai_tactics("away")
	_assert(tac_msgs.size() >= 2 and tac_msgs[-1].find("강서브 모험") != -1, "열세 강서브 모험 전환 알림이 발행되어야 함")

	print("  [PASS] 상대 AI 감독 전 유형 개입(작전타임·체력교체·OH수비교체·원포인트·더블스위치·집중블로킹·강서브) 검증")


func _test_4_timeout_sequence_home_and_away() -> void:
	print("\n[4] 홈·원정 작전타임 통합 연출 시퀀스 & 부저 & 터치 스킵 & RESET_WALK 검증")
	var sm: Object = root.get_node_or_null("SoundManager")
	_assert(sm != null and sm.has_method("play_timeout_buzzer"), "SoundManager.play_timeout_buzzer()가 존재해야 함")
	if sm != null and sm.has_method("play_timeout_buzzer"):
		sm.call("play_timeout_buzzer")

	var mv_scene: PackedScene = load("res://ui/Views/MatchView.tscn") as PackedScene
	var mv: Control = mv_scene.instantiate() as Control
	root.add_child(mv)
	await process_frame
	await process_frame

	var cr: CourtRenderer = mv.get("court_renderer") as CourtRenderer
	var md: MatchDirector = mv.get("director") as MatchDirector
	var banner: PanelContainer = mv.get("_to_seq_banner") as PanelContainer
	var popup: PanelContainer = mv.get("_timeout_popup") as PanelContainer
	var title_lbl: Label = mv.get("_timeout_title_lbl") as Label
	var ticker: Label = mv.get("_ticker_label") as Label

	# 4-A) 3x 배속 중 홈 작전타임 요청 -> 연출 구간 1x 자동 전환 + 중앙 배너 오픈 + 양팀 집합 애니메이션
	mv.call("_set_match_speed", 3.0)
	mv.call("_open_timeout_popup")
	_assert(bool(mv.get("_to_seq_active")) and str(mv.get("_to_seq_stage")) == "gather", "홈 작전타임 시 gather 단계로 진입해야 함")
	_assert(is_equal_approx(cr.playback_speed, 1.0), "3x 배속 중에도 작전타임 연출 구간은 1x로 자동 전환되어야 함")
	_assert(banner != null and banner.visible, "중앙 '⏱ 작전타임!' 배너가 표시되어야 함")

	var h_before: Dictionary = cr.get("_timeout_gather_pos").duplicate(true) as Dictionary
	_assert(h_before.size() == 12, "양 팀 12명 모두 감독 앞 집합 대상에 포함되어야 함 (실제 %d)" % h_before.size())
	for _f in range(12):
		cr._process(0.04)
	var h_after: Dictionary = cr.get("_timeout_gather_pos") as Dictionary
	var moved_cnt: int = 0
	for k in h_after.keys():
		if (h_after[k] as Vector2).distance_to(h_before[k] as Vector2) > 2.0:
			moved_cnt += 1
	_assert(moved_cnt >= 8, "집합 애니메이션으로 양 팀 선수들이 감독 앞으로 이동해야 함 (moved=%d)" % moved_cnt)

	# 화면 터치 스킵 -> 즉시 모달 오픈 & 배너 닫힘
	mv.call("_skip_timeout_gather_to_modal")
	_assert(not banner.visible and popup.visible, "터치 스킵 시 배너를 닫고 선택지 모달을 즉시 열어야 함")
	_assert(str(mv.get("_to_seq_stage")) == "modal", "스킵 후 modal 단계여야 함")

	# 홈 작전타임 지시 선택 -> home_timeouts 차감 + 0.6s RESET_WALK -> 완료 후 3x 배속 자동 복원
	var h_to_before: int = md.engine.home_timeouts
	mv.call("_execute_timeout_instruction", "receive_defense")
	_assert(md.engine.home_timeouts == h_to_before - 1, "홈 작전타임 지시 완료 시 home_timeouts가 1 차감되어야 함")
	_assert(str(mv.get("_to_seq_stage")) == "reset" and bool(cr.get("_reset_walk_active")), "지시 완료 후 RESET_WALK 복귀 단계로 진입해야 함")
	for _wf in range(20):
		cr._process(0.04)
		mv._process(0.04)
	_assert(not bool(mv.get("_to_seq_active")), "0.6초 복귀 완료 후 작전타임 시퀀스가 종료되어야 함")
	_assert(is_equal_approx(md.playback_speed, 3.0), "작전타임 종료 후 이전 배속(3x)으로 복원되어야 함")

	# 4-B) 상대팀(away) 작전타임 요청 -> 우리 팀 대응 지시 모달 & 본인 작전타임 미차감 검증
	var my_to_before: int = md.engine.home_timeouts
	md.engine.call_timeout("away", "mental_care")
	md.engine.last_ai_bubble_text["away"] = "작전타임! 흐름 끊자!"
	cr.flush_choreography()
	md.engine.emit_signal("ai_tactical_event", "away", "timeout", "상대 작전타임(3연속 실점 차단)! [멘탈 안정] (잔여 1회)")
	_assert(bool(mv.get("_to_seq_active")) and str(mv.get("_to_seq_team")) == "away", "상대 작전타임 시에도 통합 연출 시퀀스가 실행되어야 함")
	_assert(ticker.text.find("상대 작전타임") != -1, "PLAY 중계 바에 상대 작전타임 알림이 출력되어야 함")

	# 1.0초 경과 시 자동으로 모달 오픈
	for _gf in range(28):
		cr._process(0.04)
		mv._process(0.04)
	_assert(not banner.visible and popup.visible, "1.0초 후 배너가 닫히고 대응 지시 모달이 열려야 함")
	_assert(title_lbl.text == "상대팀 작전타임 요청 · 우리 팀 대응 지시", "상대팀 작전타임 모달 헤더 불일치: %s" % title_lbl.text)

	mv.call("_execute_timeout_instruction", "block_wall")
	_assert(md.engine.home_timeouts == my_to_before, "상대팀 작전타임 대응 지시는 우리 팀 작전타임 횟수를 차감하면 안 됨")
	_assert(str(md.engine.home_timeout_buff.get("type", "")) == "block_wall", "우리 팀 대응 지시 버프(block_wall)가 정상 적용되어야 함")

	mv.queue_free()
	await process_frame
	print("  [PASS] 부저음 · 중앙 배너 · 1x 전환 · 양팀 집합 애니메이션 · 터치 스킵 · 대응 지시(미차감) · 3x 복원 검증")
