class_name MatchDirector
extends Node

## 실전 경기 씬(MatchView.tscn)에 배치되는 컨트롤러 노드
## 순수 연산 객체인 MatchEngine(RefCounted)을 소유하며,
## 배속(1x / 2x / 3x) 시간 제어와 FM 스타일 수석코치 터치라인 조언 발동을 담당합니다.

signal coach_advice_triggered(badge: String, message: String, action_id: String)

var engine: MatchEngine = MatchEngine.new()
var playback_speed: float = 0.0  # 0.0: 일시정지, 1.0: 1x, 2.0: 2x, 3.0: 3x
var rally_interval_sec: float = 2.6
var _elapsed_timer: float = 0.0
var _last_advice_key: String = ""


func _process(delta: float) -> void:
	if playback_speed <= 0.0 or engine.is_match_over:
		return

	_elapsed_timer += delta * playback_speed
	if _elapsed_timer >= rally_interval_sec:
		_elapsed_timer = 0.0
		engine.simulate_single_rally()
		_evaluate_touchline_advice()


func set_speed(new_speed: float) -> void:
	playback_speed = new_speed


## FM 스타일 비차단형 수석코치 터치라인 조언 조건 검사
func _evaluate_touchline_advice() -> void:
	if engine.away_streak >= 3 and engine.away_streak % 3 == 0:
		var key: String = "streak_%d_%d" % [engine.set_num, engine.away_streak]
		if _last_advice_key != key:
			_last_advice_key = key
			emit_signal(
				"coach_advice_triggered",
				"🚨 %d연속 실점" % engine.away_streak,
				"상대 기세가 올랐습니다! 작전타임으로 흐름을 끊거나 공격 코스를 전환하세요.",
				"timeout_or_straight"
			)
		return

	# 더블 스위치 타이밍 포착
	var ds_eval: Dictionary = engine.home_rot.evaluate_double_switch_state(engine.players_db)
	if bool(ds_eval.get("recommend_now", false)):
		var ds_mode: String = str(ds_eval.get("mode", ""))
		var ds_key: String = "ds_%d_%s" % [engine.set_num, ds_mode]
		if _last_advice_key != ds_key:
			_last_advice_key = ds_key
			var msg: String = (
				"주전 세터가 전위에 진입했습니다. 더블 스위치를 가동할까요?"
				if ds_mode == "ACTIVATE"
				else "백업 세터가 후위로 복귀했습니다. 주전 역교체를 실행할까요?"
			)
			emit_signal("coach_advice_triggered", "🔄 교체 타이밍", msg, "double_switch")


## 첫 실행 검증용 데모 매치 구동기
func start_demo_match(speed: float = 1.0) -> void:
	randomize()
	var demo_db: Dictionary = {
		"h1": {"name": "이다솜", "nickname": "왼손마술사", "pos": "S", "stamina": 100.0, "shake_gauge": 0, "traits": [], "appearance": {"hair": 4, "skin": 2}, "stats": {"srv": 74, "pwr": 58, "tec": 78, "set": 88, "rcv": 60, "blk": 56, "dig": 70, "jmp": 65, "spd": 76, "sta": 80, "vis": 87, "foc": 80, "clt": 78, "cmp": 82}},
		"h2": {"name": "김여제", "nickname": "식빵여제", "pos": "OH", "stamina": 100.0, "shake_gauge": 0, "traits": ["clutch_heart", "mood_maker"], "appearance": {"hair": 4, "skin": 1}, "stats": {"srv": 83, "pwr": 89, "tec": 86, "set": 58, "rcv": 78, "blk": 74, "dig": 74, "jmp": 85, "spd": 80, "sta": 84, "vis": 82, "foc": 82, "clt": 90, "cmp": 84}},
		"h3": {"name": "양거탑", "nickname": "거미손", "pos": "MB", "stamina": 100.0, "shake_gauge": 0, "traits": ["block_killer"], "appearance": {"hair": 4, "skin": 3}, "stats": {"srv": 70, "pwr": 80, "tec": 76, "set": 52, "rcv": 48, "blk": 90, "dig": 54, "jmp": 83, "spd": 70, "sta": 78, "vis": 78, "foc": 76, "clt": 74, "cmp": 76}},
		"h4": {"name": "메가트론", "nickname": "아시아특급", "pos": "OP", "stamina": 100.0, "shake_gauge": 0, "traits": ["clutch_heart"], "appearance": {"hair": 5, "skin": 2}, "stats": {"srv": 85, "pwr": 90, "tec": 75, "set": 52, "rcv": 55, "blk": 78, "dig": 60, "jmp": 88, "spd": 77, "sta": 79, "vis": 72, "foc": 75, "clt": 84, "cmp": 72}},
		"h5": {"name": "표승주아", "nickname": "살림꾼", "pos": "OH", "stamina": 100.0, "shake_gauge": 0, "traits": ["glass_mental"], "appearance": {"hair": 2, "skin": 1}, "stats": {"srv": 75, "pwr": 76, "tec": 82, "set": 62, "rcv": 83, "blk": 68, "dig": 78, "jmp": 77, "spd": 81, "sta": 84, "vis": 78, "foc": 76, "clt": 64, "cmp": 58}},
		"h6": {"name": "이다현서", "nickname": "이동공격수", "pos": "MB", "stamina": 100.0, "shake_gauge": 0, "traits": ["mood_maker"], "appearance": {"hair": 4, "skin": 2}, "stats": {"srv": 70, "pwr": 77, "tec": 74, "set": 52, "rcv": 50, "blk": 82, "dig": 56, "jmp": 84, "spd": 84, "sta": 82, "vis": 74, "foc": 76, "clt": 72, "cmp": 75}},
		"hL": {"name": "임명옥희", "nickname": "철벽수비", "pos": "L", "stamina": 100.0, "shake_gauge": 0, "traits": ["clutch_heart"], "appearance": {"hair": 3, "skin": 3}, "stats": {"srv": 40, "pwr": 40, "tec": 82, "set": 76, "rcv": 91, "blk": 30, "dig": 92, "jmp": 55, "spd": 89, "sta": 90, "vis": 85, "foc": 88, "clt": 84, "cmp": 88}},
		"hBS": {"name": "김지원연", "nickname": "돌파세터", "pos": "S", "stamina": 100.0, "shake_gauge": 0, "traits": [], "appearance": {"hair": 5, "skin": 1}, "stats": {"srv": 76, "pwr": 62, "tec": 72, "set": 78, "rcv": 62, "blk": 62, "dig": 66, "jmp": 68, "spd": 79, "sta": 88, "vis": 77, "foc": 76, "clt": 72, "cmp": 74}},
		"hBOP": {"name": "문정원서", "nickname": "서브여왕", "pos": "OP", "stamina": 100.0, "shake_gauge": 0, "traits": ["onepoint_server"], "appearance": {"hair": 4, "skin": 2}, "stats": {"srv": 89, "pwr": 80, "tec": 74, "set": 52, "rcv": 74, "blk": 72, "dig": 70, "jmp": 79, "spd": 78, "sta": 90, "vis": 72, "foc": 78, "clt": 80, "cmp": 75}},
		"a1": {"name": "김다인서(단신)", "nickname": "현대야전", "pos": "S", "stamina": 100.0, "shake_gauge": 0, "traits": ["clutch_heart"], "appearance": {"hair": 4, "skin": 1}, "stats": {"srv": 74, "pwr": 52, "tec": 84, "set": 87, "rcv": 64, "blk": 42, "dig": 72, "jmp": 58, "spd": 82, "sta": 82, "vis": 86, "foc": 82, "clt": 76, "cmp": 80}},
		"a2": {"name": "강소라", "nickname": "소라포", "pos": "OH", "stamina": 100.0, "shake_gauge": 0, "traits": ["block_killer"], "appearance": {"hair": 2, "skin": 2}, "stats": {"srv": 84, "pwr": 88, "tec": 74, "set": 50, "rcv": 68, "blk": 75, "dig": 65, "jmp": 85, "spd": 78, "sta": 80, "vis": 70, "foc": 74, "clt": 82, "cmp": 70}},
		"a3": {"name": "정호영란", "nickname": "하이타워", "pos": "MB", "stamina": 100.0, "shake_gauge": 0, "traits": ["block_killer"], "appearance": {"hair": 4, "skin": 3}, "stats": {"srv": 69, "pwr": 79, "tec": 68, "set": 48, "rcv": 46, "blk": 88, "dig": 50, "jmp": 86, "spd": 72, "sta": 78, "vis": 66, "foc": 75, "clt": 73, "cmp": 75}},
		"a4": {"name": "야스민하", "nickname": "대포알", "pos": "OP", "stamina": 100.0, "shake_gauge": 0, "traits": ["block_killer"], "appearance": {"hair": 4, "skin": 4}, "stats": {"srv": 87, "pwr": 91, "tec": 75, "set": 50, "rcv": 52, "blk": 80, "dig": 56, "jmp": 86, "spd": 75, "sta": 76, "vis": 73, "foc": 74, "clt": 85, "cmp": 71}},
		"a5": {"name": "권민지혜", "nickname": "강타루키", "pos": "OH", "stamina": 100.0, "shake_gauge": 0, "traits": ["glass_mental"], "appearance": {"hair": 1, "skin": 1}, "stats": {"srv": 74, "pwr": 79, "tec": 76, "set": 58, "rcv": 58, "blk": 70, "dig": 68, "jmp": 82, "spd": 80, "sta": 82, "vis": 74, "foc": 70, "clt": 68, "cmp": 62}},
		"a6": {"name": "박은진솔", "nickname": "빠른속공", "pos": "MB", "stamina": 100.0, "shake_gauge": 0, "traits": [], "appearance": {"hair": 5, "skin": 2}, "stats": {"srv": 68, "pwr": 76, "tec": 72, "set": 50, "rcv": 48, "blk": 81, "dig": 52, "jmp": 82, "spd": 79, "sta": 80, "vis": 70, "foc": 74, "clt": 70, "cmp": 72}},
		"aL": {"name": "김연견서", "nickname": "거미줄디그", "pos": "L", "stamina": 100.0, "shake_gauge": 0, "traits": ["mood_maker"], "appearance": {"hair": 4, "skin": 2}, "stats": {"srv": 40, "pwr": 42, "tec": 80, "set": 74, "rcv": 87, "blk": 30, "dig": 90, "jmp": 56, "spd": 89, "sta": 88, "vis": 82, "foc": 86, "clt": 80, "cmp": 84}}
	}

	engine.setup_match(demo_db, ["h1", "h4", "h3", "h2", "h5", "h6"], "hL", ["hBS", "hBOP"], ["a1", "a4", "a3", "a2", "a5", "a6"], "aL")
	print("\n🏐 [MatchDirector] Godot 4 실전 매치 엔진 가동! (배속: %.1fx)\n" % speed)

	engine.callout_emitted.connect(func(team: String, ch: String, pid: String, txt: String, _sty: String) -> void:
		var pname: String = str((engine.players_db.get(pid, {}) as Dictionary).get("name", pid))
		print("  💬 [%s/%s] %s: %s" % [team.to_upper(), ch, pname, txt])
	)
	engine.rally_scored.connect(func(winner: String, h: int, a: int, reason: String) -> void:
		print("🏅 [%s 득점] %s --> 스코어 %d : %d" % [winner.to_upper(), reason, h, a])
	)
	engine.set_finished.connect(func(s_num: int, winner: String, hs: int, as_score: int) -> void:
		print("🎉 제 %d세트 종료! 승자: %s (세트 스코어 %d : %d)" % [s_num, winner.to_upper(), hs, as_score])
	)
	coach_advice_triggered.connect(func(badge: String, msg: String, _act: String) -> void:
		print("🧢 [수석코치 터치라인 조언] %s - %s" % [badge, msg])
	)

	set_speed(speed)
