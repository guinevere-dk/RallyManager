class_name MatchDirector
extends Node

## 실전 경기 씬(MatchView.tscn)에 배치되는 컨트롤러 노드
## 순수 연산 객체인 MatchEngine(RefCounted)을 소유하며,
## 배속(1x / 2x / 3x) 시간 제어와 FM 스타일 수석코치 터치라인 조언 발동을 담당합니다.

signal coach_advice_triggered(badge: String, message: String, action_id: String)

var engine: MatchEngine = MatchEngine.new()
var playback_speed: float = 0.0  # 0.0: 일시정지, 1.0: 1x, 2.0: 2x, 3.0: 3x
var rally_interval_sec: float = 2.6
var wait_check: Callable = Callable()
var _elapsed_timer: float = 0.0
var _last_advice_key: String = ""
var last_advice_meta: Dictionary = {}
var _advice_set_num: int = -1
var _ds_activate_advised_this_set: bool = false
var _ds_reverse_advised_this_set: bool = false
var _last_tactic_advice_rally: int = -10
var _last_tactic_advice_kind: String = ""


func _process(delta: float) -> void:
	if playback_speed <= 0.0 or engine.is_match_over:
		return
	if wait_check.is_valid() and bool(wait_check.call()):
		return

	_elapsed_timer += delta * playback_speed
	if _elapsed_timer >= rally_interval_sec:
		_elapsed_timer = 0.0
		engine.simulate_single_rally()
		_evaluate_touchline_advice()


func set_speed(new_speed: float) -> void:
	playback_speed = new_speed


func reset_advice_state() -> void:
	_last_advice_key = ""
	last_advice_meta = {}
	_advice_set_num = engine.set_num if engine != null else -1
	_ds_activate_advised_this_set = false
	_ds_reverse_advised_this_set = false
	_last_tactic_advice_rally = -10
	_last_tactic_advice_kind = ""


func evaluate_touchline_advice() -> void:
	_evaluate_touchline_advice()


## FM 스타일 비차단형 수석코치 터치라인 조언 조건 검사
func _evaluate_touchline_advice() -> void:
	if engine == null or engine.is_match_over:
		return
	if engine.set_num != _advice_set_num:
		_advice_set_num = engine.set_num
		_ds_activate_advised_this_set = false
		_ds_reverse_advised_this_set = false
		_last_tactic_advice_rally = -10
		_last_tactic_advice_kind = ""
		_last_advice_key = ""

	# 1) 3연속 실점 시 작전타임/공격 전환 제안 (전 구간 우선)
	if engine.away_streak >= 3 and engine.away_streak % 3 == 0:
		var key: String = "streak_%d_%d" % [engine.set_num, engine.away_streak]
		if _last_advice_key != key:
			_last_advice_key = key
			last_advice_meta = {
				"kind": "timeout_or_straight",
				"set_num": engine.set_num,
				"streak": engine.away_streak
			}
			var streak_msg: String = (
				"감독님, %d연속 실점입니다! 작전타임이나 공격 전환을 할까요?" % engine.away_streak
				if engine.home_timeouts > 0
				else "감독님, %d연속 실점입니다! 공격 코스를 전환해 흐름을 끊을까요?" % engine.away_streak
			)
			emit_signal(
				"coach_advice_triggered",
				"💡 수석코치 조언",
				streak_msg,
				"timeout_or_straight"
			)
		return

	# 2) 더블 스위치 스마트 트리거 (초반 남발 방지 · 세트당 투입 1회 / 복귀 1회)
	var ds_eval: Dictionary = engine.home_rot.evaluate_double_switch_state(engine.players_db)
	var ds_mode: String = str(ds_eval.get("mode", ""))
	var ds_enabled: bool = bool(ds_eval.get("enabled", false))
	var ds_recommend: bool = bool(ds_eval.get("recommend_now", false))
	var max_score: int = maxi(engine.home_score, engine.away_score)
	var score_diff: int = absi(engine.home_score - engine.away_score)
	var rem_subs: int = engine.home_rot.get_remaining_subs()

	if ds_mode == "REVERSE" and engine.home_rot.is_double_switched:
		if ds_enabled and ds_recommend and not _ds_reverse_advised_this_set:
			_ds_reverse_advised_this_set = true
			_last_advice_key = "ds_rev_%d" % engine.set_num
			last_advice_meta = {
				"kind": "double_switch",
				"set_num": engine.set_num,
				"ds_mode": "REVERSE"
			}
			emit_signal(
				"coach_advice_triggered",
				"💡 수석코치 조언",
				"감독님, 백업 세터가 후위로 돌아왔습니다. 주전으로 복귀시킬까요?",
				"double_switch"
			)
			return
	elif ds_mode == "ACTIVATE" and not engine.home_rot.is_double_switched:
		var ds_smart_ok: bool = (
			ds_enabled
			and ds_recommend
			and max_score >= 14
			and score_diff <= 3
			and rem_subs >= 4
			and not _ds_activate_advised_this_set
		)
		if ds_smart_ok:
			_ds_activate_advised_this_set = true
			_last_advice_key = "ds_act_%d" % engine.set_num
			last_advice_meta = {
				"kind": "double_switch",
				"set_num": engine.set_num,
				"ds_mode": "ACTIVATE"
			}
			emit_signal(
				"coach_advice_triggered",
				"💡 수석코치 조언",
				"감독님, 승부처에 세터가 전위로 올라왔어요. 지금 더블 스위치를 가동할까요?",
				"double_switch"
			)
			return

	# 3) 교체권 미소모 전술 변경 조언 풀 (세트 초반 0~13점 중심 & 리시브/공격 막힘 즉시 대응)
	var set_rally_num: int = engine.home_score + engine.away_score
	if engine.home_rcv_loss_streak >= 2 and str(engine.tactics.get("receive", "auto")) != "stable":
		var rcv_key: String = "tac_rcv_%d_%d" % [engine.set_num, engine.home_rcv_loss_streak]
		if _last_advice_key != rcv_key:
			_last_tactic_advice_rally = set_rally_num
			_last_tactic_advice_kind = "tactic_stable_receive"
			_last_advice_key = rcv_key
			last_advice_meta = {"kind": "tactic_stable_receive", "set_num": engine.set_num}
			emit_signal(
				"coach_advice_triggered",
				"💡 전술 조언",
				"감독님, 상대 강서브에 연속 실점 중이에요! 안정 리시브로 전환할까요?",
				"tactic_stable_receive"
			)
			return

	if engine.home_atk_block_loss_streak >= 2:
		var atk_key: String = "tac_atk_%d_%d" % [engine.set_num, engine.home_atk_block_loss_streak]
		if _last_advice_key != atk_key:
			var cur_atk: String = str(engine.tactics.get("attack", "auto"))
			var next_atk: String = "cross" if cur_atk == "straight" else "straight"
			var next_kor: String = "크로스" if next_atk == "cross" else "스트레이트"
			_last_tactic_advice_rally = set_rally_num
			_last_tactic_advice_kind = "tactic_switch_attack"
			_last_advice_key = atk_key
			last_advice_meta = {"kind": "tactic_switch_attack", "set_num": engine.set_num, "target_attack": next_atk}
			emit_signal(
				"coach_advice_triggered",
				"💡 전술 조언",
				"감독님, 공격이 연속으로 막히고 있어요! [%s] 루트로 전환할까요?" % next_kor,
				"tactic_switch_attack"
			)
			return

	if max_score <= 13 and set_rally_num >= 3 and (set_rally_num - _last_tactic_advice_rally) >= 4:
			var a_court: Array[String] = engine.away_rot.get_active_court_ids(engine.players_db, engine.serving_team == "away")
			var away_weak_rcv: bool = false
			for bi in [0, 4, 5]:
				if bi < a_court.size():
					var ap: Dictionary = engine.players_db.get(a_court[bi], {}) as Dictionary
					if int(ap.get("shake_gauge", 0)) >= 35 or engine.get_effective_stat(a_court[bi], "rcv") < 68.0:
						away_weak_rcv = true
						break
			if away_weak_rcv and str(engine.tactics.get("serve", "auto")) != "target" and _last_tactic_advice_kind != "tactic_target_serve":
				_last_tactic_advice_rally = set_rally_num
				_last_tactic_advice_kind = "tactic_target_serve"
				_last_advice_key = "tac_srv_%d_%d" % [engine.set_num, set_rally_num]
				last_advice_meta = {"kind": "tactic_target_serve", "set_num": engine.set_num}
				emit_signal(
					"coach_advice_triggered",
					"💡 전술 조언",
					"감독님, 상대 리시브 빈틈이 보여요! 교체 없이 [목적타 서브]로 흔들까요?",
					"tactic_target_serve"
				)
				return
			if float(engine.decoy_threat.get("away", 0.0)) >= 1.0 and str(engine.tactics.get("block", "auto")) != "commit" and _last_tactic_advice_kind != "tactic_commit_block":
				_last_tactic_advice_rally = set_rally_num
				_last_tactic_advice_kind = "tactic_commit_block"
				_last_advice_key = "tac_blk_%d_%d" % [engine.set_num, set_rally_num]
				last_advice_meta = {"kind": "tactic_commit_block", "set_num": engine.set_num}
				emit_signal(
					"coach_advice_triggered",
					"💡 전술 조언",
					"감독님, 상대 속공 위협이 커요! [선점 블로킹]으로 중앙을 막아볼까요?",
					"tactic_commit_block"
				)
				return
			if engine.away_streak >= 2 and str(engine.tactics.get("block", "auto")) != "delay" and _last_tactic_advice_kind != "tactic_read_block":
				_last_tactic_advice_rally = set_rally_num
				_last_tactic_advice_kind = "tactic_read_block"
				_last_advice_key = "tac_rblk_%d_%d" % [engine.set_num, set_rally_num]
				last_advice_meta = {"kind": "tactic_read_block", "set_num": engine.set_num}
				emit_signal(
					"coach_advice_triggered",
					"💡 전술 조언",
					"감독님, 초반 흐름이 흔들려요! [리딩 블로킹]으로 수비를 안정시킬까요?",
					"tactic_read_block"
				)
				return

	# 4) 주전 체력 저하 교체 제안 (벤치에 체력 75%+ 선수 존재 시)
	if engine.home_rot.subs_used_this_set < engine.home_rot.max_subs_per_set:
		var has_fresh_bench: bool = false
		for bid in engine.home_rot.bench_ids:
			var bp: Dictionary = engine.players_db.get(bid, {}) as Dictionary
			if str(bp.get("pos", "OH")) != "L" and float(bp.get("stamina", 100.0)) >= 75.0:
				has_fresh_bench = true
				break
		if has_fresh_bench:
			var h_court: Array[String] = engine.home_rot.get_active_court_ids(engine.players_db, engine.serving_team == "home")
			var low_pid: String = ""
			var low_stam: float = 48.0
			for pid in h_court:
				var p: Dictionary = engine.players_db.get(pid, {}) as Dictionary
				if str(p.get("pos", "OH")) == "L":
					continue
				var st: float = float(p.get("stamina", 100.0))
				if st < low_stam:
					low_stam = st
					low_pid = pid
			if low_pid != "":
				var s_key: String = "low_stam_%d_%s" % [engine.set_num, low_pid]
				if _last_advice_key != s_key:
					_last_advice_key = s_key
					last_advice_meta = {
						"kind": "open_sub",
						"set_num": engine.set_num,
						"target_pid": low_pid
					}
					var low_name: String = str((engine.players_db.get(low_pid, {}) as Dictionary).get("name", low_pid))
					emit_signal(
						"coach_advice_triggered",
						"💡 수석코치 조언",
						"감독님, %s 체력이 떨어졌어요(%.0f%%). 벤치 선수로 교체할까요?" % [low_name, low_stam],
						"open_sub"
					)


## 첫 실행 검증용 데모 매치 구동기 (여자 1부 서울 썬더킥스 vs 수원 스카이라인즈)
func start_demo_match(speed: float = 1.0) -> void:
	randomize()
	var w_clubs: Array[Dictionary] = LeagueRosterDB.get_clubs_for_division("women")
	var demo_db: Dictionary = {}
	var a_bench_ids: Array[String] = []
	if w_clubs.size() >= 2:
		var h_list: Array = (w_clubs[0] as Dictionary).get("players", []) as Array
		var a_list: Array = (w_clubs[1] as Dictionary).get("players", []) as Array
		# 서울 썬더킥스 (0:카밀라OP, 1:나리사OH, 2:오하윤OH, 3:신나래OH, 4:지원아S, 5:한가온MB, 6:윤세라MB, 7:진수아L, 11:노사랑S)
		var h_map: Dictionary = {"h1": 4, "h4": 0, "h3": 5, "h2": 1, "h5": 2, "h6": 6, "hL": 7, "hBS": 11, "hBOP": 3}
		for k_var in h_map.keys():
			var idx: int = int(h_map[k_var])
			if idx < h_list.size():
				demo_db[str(k_var)] = LeagueRosterDB.build_player_from_entry(str(k_var), idx + 1, h_list[idx] as Dictionary, "women", 76)
		# 수원 스카이라인즈 (0:테일러OH, 1:사리나OP, 2:채수아OH, 3:윤다인S, 4:유나린MB, 5:연견아L, 6:벤치, 7:벤치, 8:윤희수MB)
		var a_map: Dictionary = {"a1": 3, "a4": 1, "a3": 4, "a2": 0, "a5": 2, "a6": 8, "aL": 5}
		for ak_var in a_map.keys():
			var a_idx: int = int(a_map[ak_var])
			if a_idx < a_list.size():
				var ap: Dictionary = LeagueRosterDB.build_player_from_entry(str(ak_var), a_idx + 1, a_list[a_idx] as Dictionary, "women", 75)
				if str(ak_var) == "a1":
					(ap["stats"] as Dictionary)["blk"] = 44
				demo_db[str(ak_var)] = ap
		# 어웨이 벤치(aBS: 백업 세터, aBOP: 백업 공격수) 구성 -> AI 교체/더블스위치 활성화
		var a_used: Array[int] = [0, 1, 2, 3, 4, 5, 8]
		for idx_b in range(a_list.size()):
			if a_used.has(idx_b):
				continue
			var entry_b: Dictionary = a_list[idx_b] as Dictionary
			var b_pos: String = str(entry_b.get("pos", "OH"))
			if b_pos == "S" and not demo_db.has("aBS"):
				demo_db["aBS"] = LeagueRosterDB.build_player_from_entry("aBS", idx_b + 1, entry_b, "women", 72)
				a_bench_ids.append("aBS")
				a_used.append(idx_b)
			elif (b_pos == "OP" or b_pos == "OH") and not demo_db.has("aBOP"):
				demo_db["aBOP"] = LeagueRosterDB.build_player_from_entry("aBOP", idx_b + 1, entry_b, "women", 73)
				a_bench_ids.append("aBOP")
				a_used.append(idx_b)
			if demo_db.has("aBS") and demo_db.has("aBOP"):
				break
		if not demo_db.has("aBS"):
			demo_db["aBS"] = {"name": "김예린", "nickname": "수원백업", "pos": "S", "stamina": 100.0, "shake_gauge": 0, "traits": [], "appearance": {"skin": 1, "hair": 3, "hair_color": 0, "accessory": 0}, "stats": {"srv": 74, "pwr": 58, "tec": 74, "set": 78, "rcv": 60, "blk": 60, "dig": 68, "jmp": 66, "spd": 76, "sta": 86, "vis": 78, "foc": 76, "clt": 72, "cmp": 76}}
			a_bench_ids.append("aBS")
		if not demo_db.has("aBOP"):
			demo_db["aBOP"] = {"name": "박서연", "nickname": "원포인트", "pos": "OP", "stamina": 100.0, "shake_gauge": 0, "traits": ["onepoint_server"], "appearance": {"skin": 1, "hair": 2, "hair_color": 1, "accessory": 0}, "stats": {"srv": 84, "pwr": 80, "tec": 75, "set": 52, "rcv": 60, "blk": 74, "dig": 64, "jmp": 82, "spd": 78, "sta": 88, "vis": 72, "foc": 76, "clt": 78, "cmp": 76}}
			a_bench_ids.append("aBOP")
	else:
		demo_db = {
			"h1": {"name": "지원아", "nickname": "안정야전", "pos": "S", "stamina": 100.0, "shake_gauge": 0, "traits": [], "appearance": {"skin": 1, "hair": 3, "hair_color": 0, "accessory": 0}, "stats": {"srv": 74, "pwr": 58, "tec": 78, "set": 88, "rcv": 60, "blk": 56, "dig": 70, "jmp": 65, "spd": 76, "sta": 80, "vis": 87, "foc": 80, "clt": 78, "cmp": 82}},
			"h2": {"name": "나리사", "nickname": "방콕날개", "pos": "OH", "stamina": 100.0, "shake_gauge": 0, "traits": ["mood_maker"], "appearance": {"skin": 2, "hair": 3, "hair_color": 0, "accessory": 0}, "stats": {"srv": 80, "pwr": 84, "tec": 84, "set": 58, "rcv": 82, "blk": 72, "dig": 78, "jmp": 83, "spd": 82, "sta": 84, "vis": 80, "foc": 82, "clt": 84, "cmp": 82}},
			"h3": {"name": "한가온", "nickname": "속공여제", "pos": "MB", "stamina": 100.0, "shake_gauge": 0, "traits": ["block_killer"], "appearance": {"skin": 1, "hair": 1, "hair_color": 1, "accessory": 0}, "stats": {"srv": 76, "pwr": 82, "tec": 78, "set": 52, "rcv": 48, "blk": 86, "dig": 54, "jmp": 84, "spd": 78, "sta": 80, "vis": 76, "foc": 78, "clt": 76, "cmp": 76}},
			"h4": {"name": "카밀라", "nickname": "천점여제", "pos": "OP", "stamina": 100.0, "shake_gauge": 0, "traits": ["clutch_heart", "onepoint_server"], "appearance": {"skin": 3, "hair": 3, "hair_color": 0, "accessory": 0}, "stats": {"srv": 88, "pwr": 92, "tec": 82, "set": 54, "rcv": 50, "blk": 78, "dig": 60, "jmp": 88, "spd": 76, "sta": 82, "vis": 76, "foc": 80, "clt": 90, "cmp": 82}},
			"h5": {"name": "오하윤", "nickname": "상승날개", "pos": "OH", "stamina": 100.0, "shake_gauge": 0, "traits": [], "appearance": {"skin": 0, "hair": 3, "hair_color": 0, "accessory": 0}, "stats": {"srv": 75, "pwr": 80, "tec": 78, "set": 60, "rcv": 79, "blk": 76, "dig": 76, "jmp": 79, "spd": 79, "sta": 82, "vis": 76, "foc": 78, "clt": 76, "cmp": 74}},
			"h6": {"name": "윤세라", "nickname": "블로킹벽", "pos": "MB", "stamina": 100.0, "shake_gauge": 0, "traits": ["block_killer"], "appearance": {"skin": 1, "hair": 1, "hair_color": 0, "accessory": 0}, "stats": {"srv": 70, "pwr": 77, "tec": 74, "set": 52, "rcv": 50, "blk": 89, "dig": 56, "jmp": 84, "spd": 78, "sta": 82, "vis": 74, "foc": 80, "clt": 78, "cmp": 76}},
			"hL": {"name": "진수아", "nickname": "의리리베로", "pos": "L", "stamina": 100.0, "shake_gauge": 0, "traits": ["mood_maker"], "appearance": {"skin": 1, "hair": 3, "hair_color": 0, "accessory": 0}, "stats": {"srv": 40, "pwr": 40, "tec": 82, "set": 76, "rcv": 90, "blk": 30, "dig": 92, "jmp": 55, "spd": 89, "sta": 90, "vis": 85, "foc": 88, "clt": 82, "cmp": 86}},
			"hBS": {"name": "노사랑", "nickname": "더블스위치", "pos": "S", "stamina": 100.0, "shake_gauge": 0, "traits": [], "appearance": {"skin": 1, "hair": 3, "hair_color": 0, "accessory": 0}, "stats": {"srv": 76, "pwr": 62, "tec": 74, "set": 78, "rcv": 62, "blk": 66, "dig": 66, "jmp": 68, "spd": 76, "sta": 86, "vis": 77, "foc": 76, "clt": 72, "cmp": 74}},
			"hBOP": {"name": "신나래", "nickname": "슈퍼조커", "pos": "OH", "stamina": 100.0, "shake_gauge": 0, "traits": ["onepoint_server", "mood_maker"], "appearance": {"skin": 1, "hair": 3, "hair_color": 0, "accessory": 0}, "stats": {"srv": 84, "pwr": 78, "tec": 80, "set": 56, "rcv": 82, "blk": 66, "dig": 84, "jmp": 82, "spd": 86, "sta": 88, "vis": 78, "foc": 80, "clt": 84, "cmp": 82}},
			"a1": {"name": "윤다인", "nickname": "수원야전", "pos": "S", "stamina": 100.0, "shake_gauge": 0, "traits": ["clutch_heart"], "appearance": {"skin": 1, "hair": 3, "hair_color": 0, "accessory": 0}, "stats": {"srv": 74, "pwr": 52, "tec": 84, "set": 87, "rcv": 64, "blk": 44, "dig": 72, "jmp": 58, "spd": 82, "sta": 82, "vis": 86, "foc": 82, "clt": 76, "cmp": 80}},
			"a2": {"name": "테일러", "nickname": "코비윙", "pos": "OH", "stamina": 100.0, "shake_gauge": 0, "traits": ["clutch_heart"], "appearance": {"skin": 3, "hair": 3, "hair_color": 0, "accessory": 1}, "stats": {"srv": 86, "pwr": 89, "tec": 82, "set": 52, "rcv": 74, "blk": 78, "dig": 74, "jmp": 88, "spd": 84, "sta": 84, "vis": 76, "foc": 78, "clt": 84, "cmp": 78}},
			"a3": {"name": "유나린", "nickname": "베테랑미들", "pos": "MB", "stamina": 100.0, "shake_gauge": 0, "traits": ["block_killer"], "appearance": {"skin": 1, "hair": 2, "hair_color": 0, "accessory": 0}, "stats": {"srv": 69, "pwr": 79, "tec": 76, "set": 50, "rcv": 46, "blk": 88, "dig": 52, "jmp": 84, "spd": 72, "sta": 76, "vis": 72, "foc": 78, "clt": 78, "cmp": 80}},
			"a4": {"name": "사리나", "nickname": "인니특급", "pos": "OP", "stamina": 100.0, "shake_gauge": 0, "traits": ["clutch_heart"], "appearance": {"skin": 2, "hair": 3, "hair_color": 0, "accessory": 1}, "stats": {"srv": 85, "pwr": 89, "tec": 77, "set": 52, "rcv": 54, "blk": 80, "dig": 60, "jmp": 88, "spd": 78, "sta": 80, "vis": 74, "foc": 76, "clt": 86, "cmp": 78}},
			"a5": {"name": "채수아", "nickname": "고공폭격", "pos": "OH", "stamina": 100.0, "shake_gauge": 0, "traits": [], "appearance": {"skin": 1, "hair": 3, "hair_color": 1, "accessory": 0}, "stats": {"srv": 76, "pwr": 84, "tec": 78, "set": 58, "rcv": 72, "blk": 74, "dig": 72, "jmp": 84, "spd": 80, "sta": 82, "vis": 74, "foc": 74, "clt": 78, "cmp": 72}},
			"a6": {"name": "윤희수", "nickname": "올라운드포", "pos": "MB", "stamina": 100.0, "shake_gauge": 0, "traits": [], "appearance": {"skin": 1, "hair": 1, "hair_color": 0, "accessory": 0}, "stats": {"srv": 72, "pwr": 78, "tec": 74, "set": 52, "rcv": 52, "blk": 80, "dig": 56, "jmp": 80, "spd": 74, "sta": 78, "vis": 72, "foc": 76, "clt": 74, "cmp": 76}},
			"aL": {"name": "연견아", "nickname": "거미줄디그", "pos": "L", "stamina": 100.0, "shake_gauge": 0, "traits": ["mood_maker"], "appearance": {"skin": 1, "hair": 3, "hair_color": 0, "accessory": 0}, "stats": {"srv": 40, "pwr": 42, "tec": 80, "set": 74, "rcv": 86, "blk": 30, "dig": 90, "jmp": 56, "spd": 86, "sta": 86, "vis": 82, "foc": 86, "clt": 80, "cmp": 84}},
			"aBS": {"name": "김예린", "nickname": "수원백업", "pos": "S", "stamina": 100.0, "shake_gauge": 0, "traits": [], "appearance": {"skin": 1, "hair": 3, "hair_color": 0, "accessory": 0}, "stats": {"srv": 74, "pwr": 58, "tec": 74, "set": 78, "rcv": 60, "blk": 60, "dig": 68, "jmp": 66, "spd": 76, "sta": 86, "vis": 78, "foc": 76, "clt": 72, "cmp": 76}},
			"aBOP": {"name": "박서연", "nickname": "원포인트", "pos": "OP", "stamina": 100.0, "shake_gauge": 0, "traits": ["onepoint_server"], "appearance": {"skin": 1, "hair": 2, "hair_color": 1, "accessory": 0}, "stats": {"srv": 84, "pwr": 80, "tec": 75, "set": 52, "rcv": 60, "blk": 74, "dig": 64, "jmp": 82, "spd": 78, "sta": 88, "vis": 72, "foc": 76, "clt": 78, "cmp": 76}}
		}
		a_bench_ids = ["aBS", "aBOP"]

	engine.setup_match(demo_db, ["h1", "h4", "h3", "h2", "h5", "h6"], "hL", ["hBS", "hBOP"], ["a1", "a4", "a3", "a2", "a5", "a6"], "aL", a_bench_ids)
	var h_club_name: String = str((w_clubs[0] as Dictionary).get("name", "서울 썬더킥스")) if w_clubs.size() >= 1 else "서울 썬더킥스"
	var a_club_name: String = str((w_clubs[1] as Dictionary).get("name", "수원 스카이라인즈")) if w_clubs.size() >= 2 else "수원 스카이라인즈"
	var a_club_tier: String = str((w_clubs[1] as Dictionary).get("ai_tier", "strong")) if w_clubs.size() >= 2 else "strong"
	engine.set_team_profile("home", "mid", "balanced", h_club_name)
	engine.set_team_profile("away", a_club_tier, "tactical" if a_club_tier == "strong" else "", a_club_name)
	reset_advice_state()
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
