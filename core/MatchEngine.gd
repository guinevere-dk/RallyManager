class_name MatchEngine
extends RefCounted

## 픽셀 발리볼 매니저 - 순수 연산 매치 엔진 (GDD v1.5 & 아키텍처 개선안 반영)
## SceneTree(Node)에 의존하지 않는 경량 RefCounted 클래스로 설계되어,
## AI 구단 간 고속 헤드리스(Headless) 시뮬레이션과 실전 매치 모두에서 동일하게 작동합니다.

signal rally_scored(winner_team: String, home_score: int, away_score: int, reason: String)
signal rally_choreography_ready(steps: Array)
signal callout_emitted(team: String, channel: String, player_id: String, text: String, style: String)
signal shake_triggered(team: String, player_id: String, shake_gauge: int)
signal set_finished(set_num: int, winner_team: String, home_sets: int, away_sets: int)
signal match_finished(winner_team: String, home_sets: int, away_sets: int)
signal ai_tactical_event(team: String, action: String, message: String)

var regular_set_points: int = 25
var final_set_points: int = 15
var min_point_diff: int = 2
var shake_threshold: int = 70
var debuff_floor_cap: float = 0.72
var sideout_shake_relief: int = -15

var set_num: int = 1
var home_sets: int = 0
var away_sets: int = 0
var home_score: int = 0
var away_score: int = 0
var serving_team: String = "home"
var _first_serving_team: String = "home"  # 1세트 첫 서브 팀 (세트마다 교대)
var is_match_over: bool = false

var home_timeouts: int = 2
var away_timeouts: int = 2
var home_streak: int = 0
var away_streak: int = 0

var home_timeout_buff: Dictionary = {"type": "", "rallies_left": 0}
var away_timeout_buff: Dictionary = {"type": "", "rallies_left": 0}

var tactics: Dictionary = {
	"serve": "auto",   # auto | power | target
	"attack": "auto",  # auto | cross | straight
	"block": "auto",   # auto | commit | delay
	"receive": "auto"  # auto | stable (수석코치 조언 전환용)
}
## 팀별 동적 AI 전술 상태 (P1 #6: 상대 AI 인매치 서브/공격/블록/에이스 집중 마크 대응)
var ai_tactics: Dictionary = {
	"home": {"serve": "auto", "attack": "auto", "block": "auto", "ace_focus": ""},
	"away": {"serve": "auto", "attack": "auto", "block": "auto", "ace_focus": ""}
}
## 팀별 감독 성향·전력 프로파일 (strong/mid/weak · tactical/aggressive/defensive/balanced)
var ai_team_profiles: Dictionary = {
	"home": {"tier": "mid", "coach_style": "balanced", "club_name": "홈 팀"},
	"away": {"tier": "mid", "coach_style": "tactical", "club_name": "상대 팀"}
}
var last_ai_bubble_text: Dictionary = {"home": "", "away": ""}
## 세트별 리시브 효율 추적(상대 AI 수비 교체 판단용) & 조언/에이스 연속 득점 추적
var _set_rcv_stats: Dictionary = {}
var home_rcv_loss_streak: int = 0
var home_atk_block_loss_streak: int = 0
var hot_attacker_streak: Dictionary = {
	"home": {"pid": "", "count": 0},
	"away": {"pid": "", "count": 0}
}
var _ai_ds_used_this_set: Dictionary = {"home": false, "away": false}
var _ai_last_tactic_rally: Dictionary = {"home": -10, "away": -10}
var _rally_last_scorer: String = ""
var _rally_home_rcv_trouble: bool = false
var _rally_home_atk_trouble: bool = false
## 팀별 해금 플레이북 및 수석코치 등급 (P1 #5)
var unlocked_playbooks: Dictionary = {
	"home": ["pb_quick_a", "pb_open_basic"],
	"away": ["pb_quick_a", "pb_open_basic"]
}
var head_coach_grade: Dictionary = {"home": "", "away": ""}
var _set5_court_changed: bool = false

var home_rot: RotationManager = RotationManager.new()
var away_rot: RotationManager = RotationManager.new()
var players_db: Dictionary = {}

var _pending_choreography: Array[Dictionary] = []

var set_history: Array[Dictionary] = []
var shake_events_this_set: int = 0
var total_shake_events: int = 0
var player_match_stats: Dictionary = {}
## 성장 보너스 신호: 전술 성공 횟수 + 약점 공략 성공 세트 집합 (세트당 1회 제한)
var growth_signals: Dictionary = {
	"home": {"tactic_hits": 0, "weakness_sets": {}},
	"away": {"tactic_hits": 0, "weakness_sets": {}}
}
var _set_start_stats: Dictionary = {}
## 속공 위협 누적(심리전): 진짜 속공을 쓸수록 상대 중앙 블로커가 페이크에 잘 속는다
var decoy_threat: Dictionary = {"home": 0.0, "away": 0.0}
## AI 자동 작전타임/선수교체 관리 대상 팀 (실전 매치 기본: away=true, home=false / 헤드리스 AI전은 양 팀)
var ai_managed_teams: Dictionary = {"home": false, "away": true}
var _rally_counter: int = 0
var _ai_last_sub_rally: Dictionary = {"home": -10, "away": -10}
var _ai_last_timeout_rally: Dictionary = {"home": -10, "away": -10}
## 규칙 중 난이도 발동 통계 (검증 및 경기 리포트용)
var rule_event_counts: Dictionary = {
	"back_attack": 0,
	"setter_dump": 0,
	"block_cover": 0,
	"ai_timeout": 0,
	"ai_sub": 0,
	"ai_double_switch": 0,
	"advanced_playbook": 0,
	"trait_evolution": 0,
	"fault_net_touch": 0,
	"fault_double_contact": 0,
	"fault_four_hit": 0,
	"set5_court_change": 0
}
var _data_manager: Object = null


func _init() -> void:
	var main_loop: MainLoop = Engine.get_main_loop()
	if main_loop is SceneTree:
		var tree: SceneTree = main_loop as SceneTree
		if tree.root != null:
			var dm: Object = tree.root.get_node_or_null("DataManager")
			if dm != null and dm.has_method("get_const"):
				_data_manager = dm
				regular_set_points = int(dm.call("get_const", "regular_set_points", 25))
				final_set_points = int(dm.call("get_const", "final_set_points", 15))
				min_point_diff = int(dm.call("get_const", "min_point_diff", 2))
				shake_threshold = int(dm.call("get_const", "shake_trigger_threshold", 70))
				debuff_floor_cap = float(dm.call("get_const", "combined_debuff_floor", 0.72))
				sideout_shake_relief = int(dm.call("get_const", "sideout_shake_relief", -15))


## 경기 초기화 (플레이어 vs 상대 로스터 바인딩)
func setup_match(
	p_players_db: Dictionary,
	h_starters: Array,
	h_libero: String,
	h_bench: Array,
	a_starters: Array,
	a_libero: String,
	a_bench: Array = [],
	initial_serving_team: String = "home"
) -> void:
	players_db = p_players_db.duplicate(true)
	for pid_var in players_db.keys():
		var pid: String = str(pid_var)
		var p: Dictionary = players_db[pid] as Dictionary
		if not p.has("stamina"):
			p["stamina"] = 100.0
		if not p.has("shake_gauge"):
			p["shake_gauge"] = 0
		if not p.has("traits"):
			p["traits"] = []

	home_rot.setup(h_starters, h_libero, h_bench)
	away_rot.setup(a_starters, a_libero, a_bench)

	set_num = 1
	home_sets = 0
	away_sets = 0
	home_score = 0
	away_score = 0
	if initial_serving_team == "random":
		serving_team = "home" if randf() < 0.5 else "away"
	else:
		serving_team = initial_serving_team if (initial_serving_team == "home" or initial_serving_team == "away") else "home"
	_first_serving_team = serving_team
	_set5_court_changed = false
	is_match_over = false
	home_timeouts = 2
	away_timeouts = 2
	home_streak = 0
	away_streak = 0
	home_timeout_buff = {"type": "", "rallies_left": 0}
	away_timeout_buff = {"type": "", "rallies_left": 0}
	set_history.clear()
	shake_events_this_set = 0
	total_shake_events = 0
	player_match_stats.clear()
	growth_signals = {
		"home": {"tactic_hits": 0, "weakness_sets": {}},
		"away": {"tactic_hits": 0, "weakness_sets": {}}
	}
	decoy_threat = {"home": 0.0, "away": 0.0}
	_rally_counter = 0
	_ai_last_sub_rally = {"home": -10, "away": -10}
	_ai_last_timeout_rally = {"home": -10, "away": -10}
	_ai_last_tactic_rally = {"home": -10, "away": -10}
	_ai_ds_used_this_set = {"home": false, "away": false}
	_set_rcv_stats.clear()
	home_rcv_loss_streak = 0
	home_atk_block_loss_streak = 0
	hot_attacker_streak = {
		"home": {"pid": "", "count": 0},
		"away": {"pid": "", "count": 0}
	}
	last_ai_bubble_text = {"home": "", "away": ""}
	_rally_last_scorer = ""
	_rally_home_rcv_trouble = false
	_rally_home_atk_trouble = false
	ai_tactics = {
		"home": {"serve": "auto", "attack": "auto", "block": "auto", "ace_focus": ""},
		"away": {"serve": "auto", "attack": "auto", "block": "auto", "ace_focus": ""}
	}
	if not tactics.has("receive"):
		tactics["receive"] = "auto"
	rule_event_counts = {
		"back_attack": 0,
		"setter_dump": 0,
		"block_cover": 0,
		"ai_timeout": 0,
		"ai_sub": 0,
		"ai_double_switch": 0,
		"advanced_playbook": 0,
		"trait_evolution": 0,
		"fault_net_touch": 0,
		"fault_double_contact": 0,
		"fault_four_hit": 0,
		"set5_court_change": 0
	}
	for pid_var in players_db.keys():
		var pid: String = str(pid_var)
		player_match_stats[pid] = _new_stat_row()
	_set_start_stats = player_match_stats.duplicate(true)


## 작전타임 발동 (세트당 2회, 흔들림 초기화 및 4대 긴급 지시 버프 적용)
func call_timeout(team: String, instruction: String = "mental_care") -> bool:
	if is_match_over:
		return false
	if team == "home":
		if home_timeouts <= 0:
			return false
		home_timeouts -= 1
		away_streak = 0
		home_timeout_buff = {"type": instruction, "rallies_left": 6}
		_apply_timeout_reset(home_rot, instruction == "mental_care")
		return true
	if team == "away":
		if away_timeouts <= 0:
			return false
		away_timeouts -= 1
		home_streak = 0
		away_timeout_buff = {"type": instruction, "rallies_left": 6}
		_apply_timeout_reset(away_rot, instruction == "mental_care")
		return true
	return false


## 팀 전력·감독 성향 프로파일 설정 (강팀/전략형·공격형·수비형·밸런스형)
func set_team_profile(team: String, tier: String, coach_style: String = "", club_name: String = "") -> void:
	if team != "home" and team != "away":
		return
	var norm_tier: String = tier.strip_edges().to_lower()
	if not (norm_tier in ["strong", "mid", "weak"]):
		norm_tier = "mid"
	var norm_style: String = coach_style.strip_edges().to_lower()
	if not (norm_style in ["tactical", "aggressive", "defensive", "balanced"]):
		if norm_tier == "strong":
			norm_style = "tactical"
		elif norm_tier == "weak":
			norm_style = "defensive"
		else:
			norm_style = "aggressive" if (abs(club_name.hash()) % 2 == 0) else "balanced"
	ai_team_profiles[team] = {
		"tier": norm_tier,
		"coach_style": norm_style,
		"club_name": club_name if club_name != "" else ("홈 팀" if team == "home" else "상대 팀")
	}


## 상대팀 작전타임 요청 시 우리 팀 대응 지시 적용 (본인 작전타임 횟수 미차감)
func apply_timeout_response(team: String, instruction: String = "mental_care") -> void:
	if is_match_over:
		return
	if team == "home":
		home_timeout_buff = {"type": instruction, "rallies_left": 6}
		_apply_timeout_reset(home_rot, instruction == "mental_care")
	elif team == "away":
		away_timeout_buff = {"type": instruction, "rallies_left": 6}
		_apply_timeout_reset(away_rot, instruction == "mental_care")


func _apply_timeout_reset(rot: RotationManager, recover_stamina: bool) -> void:
	var team_ids: Array[String] = []
	for pid in rot.starter_ids:
		team_ids.append(pid)
	if rot.libero_id != "":
		team_ids.append(rot.libero_id)
	for pid in rot.bench_ids:
		team_ids.append(pid)

	for pid in team_ids:
		if not players_db.has(pid):
			continue
		var p: Dictionary = players_db[pid] as Dictionary
		p["shake_gauge"] = 0
		if recover_stamina:
			p["stamina"] = minf(100.0, float(p.get("stamina", 100.0)) + 10.0)


## 유효 능력치 계산 (체력 + 흔들림 복합 하한선 0.72 보장 + 승부처 보너스)
func get_effective_stat(pid: String, stat_key: String) -> float:
	var p: Dictionary = players_db.get(pid, {}) as Dictionary
	if p.is_empty():
		return 50.0

	var stats: Dictionary = p.get("stats", {}) as Dictionary
	var base: float = float(stats.get(stat_key, 50))
	var stam: float = float(p.get("stamina", 100.0))
	var shake: int = int(p.get("shake_gauge", 0))

	var m_stam: float = 1.00
	if stam >= 80.0:
		m_stam = 1.03
	elif stam >= 60.0:
		m_stam = 1.00
	elif stam >= 40.0:
		m_stam = 0.90
	else:
		m_stam = 0.75

	var target_pts: int = final_set_points if set_num == 5 else regular_set_points
	var is_clutch: bool = (home_score >= target_pts - 1 or away_score >= target_pts - 1)
	var has_clutch_heart: bool = _player_has_trait(pid, "clutch_heart")

	var m_ment: float = 0.80 if (shake >= shake_threshold and not (is_clutch and has_clutch_heart)) else 1.00
	var combined_mult: float = maxf(debuff_floor_cap, m_stam * m_ment)

	if is_clutch:
		var clt: float = float(stats.get("clt", 70))
		combined_mult *= (1.0 + 0.08 * (clt / 100.0))
		if has_clutch_heart:
			var trait_data: Dictionary = _get_trait_data("clutch_heart")
			combined_mult *= float(trait_data.get("clutch_stat_mult", 1.06))

	var is_home_p: bool = _is_player_on_team(pid, "home")
	var team_buff: Dictionary = home_timeout_buff if is_home_p else away_timeout_buff
	if int(team_buff.get("rallies_left", 0)) > 0:
		var b_type: String = str(team_buff.get("type", ""))
		if b_type == "receive_defense" and (stat_key == "rcv" or stat_key == "dig"):
			combined_mult *= 1.18
		elif b_type == "wing_ace" and (stat_key == "pwr" or stat_key == "tec"):
			combined_mult *= 1.17
		elif b_type == "block_wall" and stat_key == "blk":
			combined_mult *= 1.22
		elif b_type == "mental_care" and (stat_key == "cmp" or stat_key == "foc"):
			combined_mult *= 1.18

	# 체력이 충만한 교체 선수(>= 88)는 지친 상대 코트(평균 < 80) 상대로 탄력 보너스
	var opp_court: Array[String] = _get_court("away" if is_home_p else "home")
	if stam >= 88.0 and not opp_court.is_empty():
		var opp_stam_sum: float = 0.0
		for op_id in opp_court:
			opp_stam_sum += float((players_db.get(op_id, {}) as Dictionary).get("stamina", 100.0))
		if (opp_stam_sum / float(opp_court.size())) < 80.0:
			combined_mult *= 1.05

	return base * combined_mult


## AI 구단 간 리그 경기용 고속 일괄 시뮬레이션 (렌더링 없이 즉시 최종 결과 반환)
func simulate_full_match_headless() -> Dictionary:
	var prev_home_ai: bool = bool(ai_managed_teams.get("home", false))
	ai_managed_teams["home"] = true
	var safety: int = 0
	while not is_match_over and safety < 1200:
		safety += 1
		simulate_single_rally()
	ai_managed_teams["home"] = prev_home_ai
	return {
		"growth_signals": get_growth_signals(),
		"winner": "home" if home_sets == 3 else "away",
		"home_sets": home_sets,
		"away_sets": away_sets,
		"rallies_played": safety,
		"set_history": set_history.duplicate(true),
		"total_shake_events": total_shake_events,
		"rule_event_counts": rule_event_counts.duplicate(true)
	}


## 1회 랠리 판정 실행 (5단계 랠리 상태 머신)
func simulate_single_rally() -> Dictionary:
	if is_match_over:
		return {}

	_pending_choreography.clear()
	_rally_last_scorer = ""
	_rally_home_rcv_trouble = false
	_rally_home_atk_trouble = false
	var atk_team: String = serving_team
	var def_team: String = "away" if atk_team == "home" else "home"
	var atk_court: Array[String] = _get_court(atk_team)
	var def_court: Array[String] = _get_court(def_team)
	if atk_court.is_empty() or def_court.is_empty():
		is_match_over = true
		return {}
	var action_counts: Dictionary = {}
	var shaken_this_rally: Dictionary = {}

	# --- [1단계: 서브 (Serve)] ---
	var server_id: String = atk_court[0]
	_record_action(action_counts, server_id)
	var server: Dictionary = players_db[server_id] as Dictionary
	var server_stats: Dictionary = server.get("stats", {}) as Dictionary

	var atk_team_tac: Dictionary = _get_team_tactics(atk_team)
	var srv_tac: String = str(atk_team_tac.get("serve", "auto"))
	var srv_bonus: float = 0.0
	var err_bonus: float = 0.0
	if srv_tac == "power":
		srv_bonus = 10.0 if atk_team == "home" else 8.0
		err_bonus = 0.06
	elif srv_tac == "target":
		srv_bonus = 5.0
		err_bonus = -0.02

	if bool(server.get("onepoint_ready", false)):
		var onepoint_bonus: float = 12.0
		var onepoint_err: float = -0.03
		if _player_has_trait(server_id, "onepoint_server"):
			var op_data: Dictionary = _get_trait_data("onepoint_server")
			onepoint_bonus = float(op_data.get("first_sub_serve_bonus", 18))
			onepoint_err = float(op_data.get("first_sub_err_reduce", -0.05))
		srv_bonus += onepoint_bonus
		err_bonus += onepoint_err
		server["onepoint_ready"] = false

	var eff_srv: float = get_effective_stat(server_id, "srv") + srv_bonus
	var foc: float = float(server_stats.get("foc", 70))
	var stam_err: float = 0.07 if float(server.get("stamina", 100.0)) < 40.0 else 0.0
	var err_prob: float = maxf(0.02, 0.11 - foc * 0.0007 + err_bonus + stam_err)

	if randf() < err_prob:
		_stat_inc(server_id, "srv_err")
		_pending_choreography.append({
			"type": "serve",
			"team": atk_team,
			"channel": "offense",
			"actor": server_id,
			"target_team": def_team,
			"target_actor": "",
			"outcome": "error",
			"callout_text": "서브 범실!",
			"callout_style": "bad"
		})
		_emit_callout(atk_team, "offense", server_id, "서브 범실!", "bad")
		return _finish_rally(def_team, "%s 서브 범실" % str(server.get("name", server_id)), action_counts, shaken_this_rally)

	# --- [2단계: 리시브 포메이션 및 리시브 판정 (Receive)] ---
	var def_setter_id: String = _find_setter_on_court(def_court)
	var serve_tac: String = str(tactics.get("serve", "auto")) if atk_team == "home" else "auto"
	var formation: Dictionary = _build_receive_formation(def_court, def_setter_id)
	var rcv_pick: Dictionary = _select_serve_receiver(def_court, formation, def_setter_id, serve_tac)
	var receiver_id: String = str(rcv_pick.get("receiver_id", def_court[4]))
	var rcv_formation_ids: Array[String] = formation.get("receivers", []) as Array[String]
	var formation_bonus: float = float(formation.get("formation_bonus", 0.0))
	var seam_pen: float = float(rcv_pick.get("seam_penalty", 0.0))

	_record_action(action_counts, receiver_id)
	_stat_inc(receiver_id, "rcv_att")
	_record_set_rcv(receiver_id, "att")
	var rcv_stable_bonus: float = 7.0 if (def_team == "home" and str(tactics.get("receive", "auto")) == "stable") else 0.0
	var raw_r_diff: float = (
		get_effective_stat(receiver_id, "rcv") * 0.75
		+ get_effective_stat(receiver_id, "spd") * 0.15
		+ get_effective_stat(receiver_id, "cmp") * 0.10
		+ formation_bonus
		+ seam_pen
		+ rcv_stable_bonus
	) - eff_srv
	var r_val: float = raw_r_diff * 0.65 + _rand_norm(11.5)

	_pending_choreography.append({
		"type": "serve",
		"team": atk_team,
		"channel": "offense",
		"actor": server_id,
		"target_team": def_team,
		"target_actor": receiver_id,
		"receive_formation": rcv_formation_ids,
		"outcome": "ace" if r_val <= -24.0 else "ok",
		"callout_text": "",
		"callout_style": ""
	})

	if r_val <= -24.0:
		if atk_team == "home" and str(tactics.get("serve", "auto")) != "auto":
			_growth_tactic_hit("home")
		if atk_team == "away" or str(tactics.get("serve", "auto")) == "target":
			_growth_weakness_hit(atk_team)
		_stat_inc(receiver_id, "rcv_err")
		_record_set_rcv(receiver_id, "err")
		if def_team == "home":
			_rally_home_rcv_trouble = true
		_rally_last_scorer = server_id
		_stat_inc(server_id, "srv_ace")
		_stat_inc(server_id, "pts")
		_pending_choreography.append({
			"type": "receive",
			"team": def_team,
			"channel": "defense",
			"actor": receiver_id,
			"target_team": def_team,
			"target_actor": "",
			"grade": "err",
			"callout_text": "리시브 튕김!!",
			"callout_style": "bad"
		})
		_emit_callout(def_team, "defense", receiver_id, "리시브 튕김!!", "bad")
		_add_shake(def_team, receiver_id, 38, shaken_this_rally)
		return _finish_rally(atk_team, "%s 서브 에이스!!" % str(server.get("name", server_id)), action_counts, shaken_this_rally)

	var pass_grade: String = _classify_receive_grade(r_val)
	var rcv_is_emergency: bool = (receiver_id == def_setter_id)
	var next_setter_id: String = _pick_emergency_setter(def_court, receiver_id) if rcv_is_emergency else def_setter_id
	var rcv_txt: String = "세터 1구 리시브!" if rcv_is_emergency else "완벽 A패스!"
	var rcv_sty: String = "good"
	if pass_grade == "C":
		if def_team == "home":
			_rally_home_rcv_trouble = true
		if atk_team == "home" and str(tactics.get("serve", "auto")) == "target" and r_val <= 2.5:
			_growth_weakness_hit("home")
		rcv_txt = "세터 리시브 흔들림!" if rcv_is_emergency else "C패스 · 리시브 흔들림!"
		rcv_sty = "warn"
		_emit_callout(def_team, "defense", receiver_id, rcv_txt, rcv_sty)
		_add_shake(def_team, receiver_id, 14, shaken_this_rally)
	elif pass_grade == "B":
		rcv_txt = "세터 1구 연결!" if rcv_is_emergency else "B패스 · 안정 연결"
		rcv_sty = "routine"
		_stat_inc(receiver_id, "rcv_good")
		_record_set_rcv(receiver_id, "good")
		_emit_callout(def_team, "defense", receiver_id, rcv_txt, rcv_sty)
	else:
		_stat_inc(receiver_id, "rcv_good")
		_record_set_rcv(receiver_id, "good")
		_emit_callout(def_team, "defense", receiver_id, rcv_txt, rcv_sty)

	_pending_choreography.append({
		"type": "receive",
		"team": def_team,
		"channel": "defense",
		"actor": receiver_id,
		"target_team": def_team,
		"target_actor": next_setter_id,
		"is_emergency_set": rcv_is_emergency,
		"grade": pass_grade,
		"callout_text": rcv_txt,
		"callout_style": rcv_sty
	})

	# 공수 전환 루프
	var cur_off_team: String = def_team
	var cur_def_team: String = atk_team
	var loop_count: int = 0
	var pending_setter_id: String = next_setter_id
	var pending_is_emergency_set: bool = rcv_is_emergency

	while loop_count < 30:
		loop_count += 1
		var off_court: Array[String] = _get_court(cur_off_team)
		var def_court_now: Array[String] = _get_court(cur_def_team)

		# --- [3단계: 토스, 세터 덤프 & 작전 이행 (Set / Setter Dump)] ---
		var is_oos_set: bool = pending_is_emergency_set
		var setter_id: String = pending_setter_id if (pending_setter_id != "" and off_court.has(pending_setter_id)) else _find_setter_on_court(off_court)
		pending_setter_id = ""
		pending_is_emergency_set = false
		_record_action(action_counts, setter_id)

		var setter_slot: int = off_court.find(setter_id)
		var setter_is_front: bool = setter_slot in [1, 2, 3]
		var setter_data: Dictionary = players_db.get(setter_id, {}) as Dictionary
		var setter_pos: String = str(setter_data.get("pos", ""))

		# --- 세터 덤프 (2단 페인트): 전위 세터 + A패스 + 정상 세팅 시에만 합법 (FIVB 13.2.2/13.2.3) ---
		if not is_oos_set and pass_grade == "A" and setter_is_front and setter_pos == "S":
			var dump_prob: float = clampf(
				0.11 + (get_effective_stat(setter_id, "vis") + get_effective_stat(setter_id, "tec") - 150.0) * 0.0025,
				0.06,
				0.22
			)
			if randf() < dump_prob:
				rule_event_counts["setter_dump"] = int(rule_event_counts.get("setter_dump", 0)) + 1
				_stat_inc(setter_id, "atk_att")
				var dump_err_prob: float = clampf(0.055 - get_effective_stat(setter_id, "tec") * 0.0003, 0.02, 0.06)
				var dump_tip_zone: String = "zone_2_tip" if randf() < 0.5 else "zone_4_tip"
				var dump_def_info: Dictionary = _resolve_defense_position(
					def_court_now, "setter_dump", false, false, false, 12.0, cur_def_team, dump_tip_zone
				)
				var tip_defender_id: String = str(dump_def_info.get("defender_id", def_court_now[1]))
				var tip_cov: String = str(dump_def_info.get("coverage_state", "open"))

				if randf() < dump_err_prob:
					_stat_inc(setter_id, "atk_err")
					_pending_choreography.append({
						"type": "spike",
						"team": cur_off_team,
						"channel": "offense",
						"actor": setter_id,
						"target_team": cur_def_team,
						"target_actor": "",
						"is_setter_dump": true,
						"attack_zone": "setter_dump",
						"defense_zone": dump_tip_zone,
						"coverage_state": tip_cov,
						"blockers": [],
						"outcome": "out",
						"callout_text": "세터 덤프 라인 아웃!",
						"callout_style": "bad"
					})
					_emit_callout(cur_off_team, "offense", setter_id, "세터 덤프 라인 아웃!", "bad")
					_add_shake(cur_off_team, setter_id, 24, shaken_this_rally)
					return _finish_rally(cur_def_team, "%s 세터 덤프 범실" % str(setter_data.get("name", setter_id)), action_counts, shaken_this_rally)

				_record_action(action_counts, tip_defender_id)
				var dump_atk: float = (
					get_effective_stat(setter_id, "tec") * 0.45
					+ get_effective_stat(setter_id, "vis") * 0.35
					+ get_effective_stat(setter_id, "spd") * 0.20
				) + 7.5 + _rand_norm(7.5)
				var def_dump_tac: Dictionary = _get_team_tactics(cur_def_team)
				var read_blk_bonus: float = 11.0 if str(def_dump_tac.get("block", "auto")) == "delay" else 0.0
				var tip_dig_pwr: float = (
					get_effective_stat(tip_defender_id, "vis") * 0.40
					+ get_effective_stat(tip_defender_id, "spd") * 0.35
					+ get_effective_stat(tip_defender_id, "dig") * 0.25
				) + read_blk_bonus + float(dump_def_info.get("dig_bonus", 0.0))
				var dump_kill_prob: float = clampf(
					0.54 + (dump_atk - tip_dig_pwr) * 0.0065 + float(dump_def_info.get("kill_delta", 0.0)),
					0.32,
					0.78
				)
				var dump_d_val: float = tip_dig_pwr - dump_atk + _rand_norm(6.0)
				if randf() < dump_kill_prob:
					_growth_tactic_hit(cur_off_team)
					_stat_inc(setter_id, "atk_kill")
					_stat_inc(setter_id, "pts")
					_rally_last_scorer = setter_id
					_pending_choreography.append({
						"type": "spike",
						"team": cur_off_team,
						"channel": "offense",
						"actor": setter_id,
						"target_team": cur_def_team,
						"target_actor": tip_defender_id,
						"is_setter_dump": true,
						"attack_zone": "setter_dump",
						"defense_zone": dump_tip_zone,
						"coverage_state": tip_cov,
						"blockers": [],
						"outcome": "kill",
						"callout_text": "기습 세터 덤프!!",
						"callout_style": "super"
					})
					_emit_callout(cur_off_team, "offense", setter_id, "기습 세터 덤프!!", "super")
					return _finish_rally(cur_off_team, "%s 기습 세터 덤프 득점!!" % str(setter_data.get("name", setter_id)), action_counts, shaken_this_rally)

				# 팁 커버 성공 -> 수비 팀 반격 전환
				_stat_inc(tip_defender_id, "dig_ok")
				var dump_next_setter_raw: String = _find_setter_on_court(def_court_now)
				var dump_dig_emg: bool = (tip_defender_id == dump_next_setter_raw)
				var dump_next_setter: String = _pick_emergency_setter(def_court_now, tip_defender_id) if dump_dig_emg else dump_next_setter_raw
				var tip_dig_txt: String = "세터 덤프 간파! 디그!"
				_pending_choreography.append({
					"type": "spike",
					"team": cur_off_team,
					"channel": "offense",
					"actor": setter_id,
					"target_team": cur_def_team,
					"target_actor": tip_defender_id,
					"is_setter_dump": true,
					"attack_zone": "setter_dump",
					"defense_zone": dump_tip_zone,
					"coverage_state": tip_cov,
					"blockers": [],
					"outcome": "dug",
					"callout_text": "기습 세터 덤프!",
					"callout_style": "good"
				})
				_pending_choreography.append({
					"type": "dig",
					"team": cur_def_team,
					"channel": "defense",
					"actor": tip_defender_id,
					"target_team": cur_def_team,
					"target_actor": dump_next_setter,
					"is_emergency_set": dump_dig_emg,
					"defense_zone": dump_tip_zone,
					"callout_text": tip_dig_txt,
					"callout_style": "good"
				})
				_emit_callout(cur_def_team, "defense", tip_defender_id, tip_dig_txt, "good")
				pass_grade = _classify_dig_grade(dump_d_val)
				pending_setter_id = dump_next_setter
				pending_is_emergency_set = dump_dig_emg
				var tmp_dump: String = cur_off_team
				cur_off_team = cur_def_team
				cur_def_team = tmp_dump
				continue

		var front_attackers: Array[String] = []
		for f_idx in [1, 2, 3]:
			var f_pid: String = off_court[f_idx]
			var f_pos: String = str((players_db.get(f_pid, {}) as Dictionary).get("pos", "OH"))
			if f_pid != setter_id and f_pos != "L":
				front_attackers.append(f_pid)

		# --- 백어택 후보 탐색 (후위 1·5·6번 자리 OH/OP, 리베로·MB·세터 제외, A/B패스 정상 토스 시) ---
		var back_attackers: Array[String] = []
		if not is_oos_set and (pass_grade == "A" or pass_grade == "B"):
			for b_idx in [0, 5, 4]:
				var b_pid: String = off_court[b_idx]
				var b_pos: String = str((players_db.get(b_pid, {}) as Dictionary).get("pos", "OH"))
				if b_pid != setter_id and (b_pos == "OH" or b_pos == "OP"):
					back_attackers.append(b_pid)

		if front_attackers.is_empty():
			for cand_pid in off_court:
				var cand_pos: String = str((players_db.get(cand_pid, {}) as Dictionary).get("pos", "OH"))
				if cand_pid != setter_id and cand_pos != "L":
					front_attackers.append(cand_pid)
					break
		if front_attackers.is_empty():
			front_attackers.append(off_court[1] if off_court[1] != setter_id else off_court[2])

		# C패스 / 이단 연결에서는 속공(MB) 제외하고 사이드 하이볼 오픈 우선
		var selectable_front: Array[String] = front_attackers
		if is_oos_set or pass_grade == "C":
			var wing_front: Array[String] = []
			for fa in front_attackers:
				if str((players_db.get(fa, {}) as Dictionary).get("pos", "OH")) != "MB":
					wing_front.append(fa)
			if not wing_front.is_empty():
				selectable_front = wing_front

		var is_back_attack: bool = false
		var spiker_id: String = ""
		var back_atk_chance: float = 0.34 if setter_is_front else 0.16
		if not back_attackers.is_empty() and randf() < back_atk_chance:
			is_back_attack = true
			spiker_id = back_attackers[randi() % back_attackers.size()]
			rule_event_counts["back_attack"] = int(rule_event_counts.get("back_attack", 0)) + 1
		else:
			spiker_id = selectable_front[randi() % selectable_front.size()]

		var spiker: Dictionary = players_db[spiker_id] as Dictionary
		var spiker_pos: String = str(spiker.get("pos", "OH"))
		var is_quick_attack: bool = (not is_oos_set and not is_back_attack and spiker_pos == "MB" and pass_grade == "A")

		var pb_id: String = "pb_quick_a" if is_quick_attack else "pb_open_basic"
		var is_adv_pb: bool = false
		if not is_oos_set and not is_back_attack and (pass_grade == "A" or pass_grade == "B"):
			var team_pbs: Array = unlocked_playbooks.get(cur_off_team, ["pb_quick_a", "pb_open_basic"]) as Array
			var s_set_eff: float = get_effective_stat(setter_id, "set")
			var s_vis_eff: float = get_effective_stat(setter_id, "vis")
			var spk_spd_eff: float = get_effective_stat(spiker_id, "spd")
			if spiker_pos == "MB" and team_pbs.has("pb_slide_attack") and spk_spd_eff >= 76.0 and s_vis_eff >= 68.0 and randf() < 0.55:
				pb_id = "pb_slide_attack"
				is_adv_pb = true
			elif (spiker_pos == "OH" or spiker_pos == "OP") and team_pbs.has("pb_b_to_c_fake") and s_set_eff >= 70.0 and s_vis_eff >= 66.0 and randf() < 0.42:
				pb_id = "pb_b_to_c_fake"
				is_adv_pb = true
		if is_adv_pb:
			rule_event_counts["advanced_playbook"] = int(rule_event_counts.get("advanced_playbook", 0)) + 1
		var pb: Dictionary = _get_playbook_data(pb_id)
		var default_diff: float = 26.0 if is_quick_attack else (22.0 if is_back_attack else 16.0)
		var d_play: float = float(pb.get("difficulty", default_diff)) if not is_back_attack else 22.0
		var pb_atk_bonus: float = float(pb.get("attack_bonus", 10.0 if is_quick_attack else 0.0)) if not is_back_attack else 6.0
		var pb_blk_factor: float = float(pb.get("block_split_factor", 0.95 if is_quick_attack else 1.12)) if not is_back_attack else 0.98

		var coach_bonus: float = _get_head_coach_bonus(cur_off_team)
		var pass_pen: float = 0.0 if pass_grade == "A" else (-12.0 if pass_grade == "B" else -32.0)
		var oos_pen: float = -10.0 if is_oos_set else 0.0
		var x_set: float = (
			get_effective_stat(setter_id, "set") * 0.60
			+ get_effective_stat(setter_id, "vis") * 0.40
		) + coach_bonus + pass_pen + oos_pen - d_play + _rand_norm(8.5)

		var tactic_ok: bool = x_set >= 0.0
		# P1 #9: 흔들린 이단 연결/C패스에서 드물게 더블 컨택 반칙 발생
		if (is_oos_set or pass_grade == "C") and not tactic_ok and randf() < 0.035:
			rule_event_counts["fault_double_contact"] = int(rule_event_counts.get("fault_double_contact", 0)) + 1
			_stat_inc(setter_id, "atk_err")
			_emit_callout(cur_off_team, "offense", setter_id, "더블 컨택 반칙!", "bad")
			_add_shake(cur_off_team, setter_id, 18, shaken_this_rally)
			return _finish_rally(cur_def_team, "%s 더블 컨택 반칙" % str((players_db.get(setter_id, {}) as Dictionary).get("name", setter_id)), action_counts, shaken_this_rally)
		var set_txt: String = ""
		if is_oos_set:
			set_txt = "이단 연결 토스!" if tactic_ok else "긴급 이단 연결!"
		elif not tactic_ok:
			set_txt = "작전 불발 → 2단 연결!"
		elif pb_id == "pb_slide_attack":
			set_txt = "외발 이동공격 토스!"
		elif pb_id == "pb_b_to_c_fake":
			set_txt = "B-to-C 시간차 페이크!"
		elif is_back_attack:
			set_txt = "파이프 백어택 토스!" if spiker_pos == "OH" else "라이트 백어택 토스!"
		elif is_quick_attack:
			set_txt = "A속공 토스!"
		else:
			set_txt = "오픈 토스!"
		var set_sty: String = "warn" if not tactic_ok else ("routine" if is_oos_set else "good")

		# --- 속공 페이크: 사이드/백어택 공격 시 전위 MB가 페이크 점프로 중앙 블로커 유혹 ---
		var decoy_id: String = ""
		var decoy_lured: bool = false
		var central_blocker_id: String = def_court_now[2]
		if tactic_ok and not is_oos_set and not is_quick_attack and str((players_db.get(central_blocker_id, {}) as Dictionary).get("pos", "")) != "L":
			for fa_id in front_attackers:
				if fa_id != spiker_id and str((players_db.get(fa_id, {}) as Dictionary).get("pos", "")) == "MB":
					decoy_id = fa_id
					break
		if decoy_id != "":
			var fake_val: float = get_effective_stat(decoy_id, "tec") * 0.40 + get_effective_stat(decoy_id, "jmp") * 0.30 + get_effective_stat(decoy_id, "vis") * 0.30
			var read_val: float = get_effective_stat(central_blocker_id, "vis") * 0.50 + get_effective_stat(central_blocker_id, "foc") * 0.50
			var lure_prob: float = clampf(0.38 + (fake_val - read_val) * 0.006 + float(decoy_threat.get(cur_off_team, 0.0)) * 0.04, 0.15, 0.75)
			decoy_lured = randf() < lure_prob
			if decoy_lured:
				_growth_tactic_hit(cur_off_team)  # 페이크 성공 = 전술 성공
			decoy_threat[cur_off_team] = maxf(0.0, float(decoy_threat.get(cur_off_team, 0.0)) - 0.15)
		if is_quick_attack and tactic_ok:
			# 진짜 속공: 다음 페이크 유혹 확률 누적 상승
			decoy_threat[cur_off_team] = minf(2.4, float(decoy_threat.get(cur_off_team, 0.0)) + 0.6)

		_emit_callout(cur_off_team, "offense", setter_id, set_txt, set_sty)
		_pending_choreography.append({
			"type": "set",
			"team": cur_off_team,
			"channel": "offense",
			"actor": setter_id,
			"target_team": cur_off_team,
			"target_actor": spiker_id,
			"is_emergency_set": is_oos_set,
			"is_back_attack": is_back_attack,
			"pass_grade": pass_grade,
			"tactic_ok": tactic_ok,
			"decoy_id": decoy_id,
			"decoy_lured": decoy_lured,
			"central_blocker": central_blocker_id,
			"callout_text": set_txt,
			"callout_style": set_sty
		})

		# --- [4단계: 스파이크 vs 블로킹 + 블록 커버 (Attack & Block & Cover)] ---
		_record_action(action_counts, spiker_id)
		_stat_inc(spiker_id, "atk_att")
		var trait_atk_bonus: float = 0.0
		if _player_has_trait(spiker_id, "block_killer"):
			trait_atk_bonus = float(_get_trait_data("block_killer").get("attack_bonus", 8.0))

		var atk_val: float = (
			get_effective_stat(spiker_id, "pwr") * 0.50
			+ get_effective_stat(spiker_id, "tec") * 0.25
			+ get_effective_stat(spiker_id, "jmp") * 0.15
			+ get_effective_stat(spiker_id, "vis") * 0.10
		) + ((5.0 + pb_atk_bonus * 0.65) if tactic_ok else -6.0) + trait_atk_bonus + _rand_norm(9.0)

		var blockers_list: Array = []
		for b_idx in [1, 2, 3]:
			var b_cand: String = def_court_now[b_idx]
			if str((players_db.get(b_cand, {}) as Dictionary).get("pos", "")) != "L":
				blockers_list.append(b_cand)
		var off_team_tac: Dictionary = _get_team_tactics(cur_off_team)
		var atk_tac: String = str(off_team_tac.get("attack", "auto"))
		var is_straight: bool = (atk_tac == "straight" and not is_quick_attack and not is_back_attack)
		var is_cross: bool = (atk_tac == "cross" and not is_quick_attack and not is_back_attack)
		var attack_zone: String = _resolve_attack_zone(off_court, spiker_id, spiker_pos, is_back_attack, is_quick_attack, is_straight, is_cross)

		var err_angle: float = (0.030 if is_straight else 0.0) + (0.014 if is_back_attack else 0.0)
		var atk_err_prob: float = clampf(
			0.095 - (get_effective_stat(spiker_id, "tec") + get_effective_stat(spiker_id, "foc")) / 550.0 + err_angle,
			0.045,
			0.145
		)

		if randf() < atk_err_prob:
			_stat_inc(spiker_id, "atk_err")
			if cur_off_team == "home":
				_rally_home_atk_trouble = true
			var is_four_hit: bool = (is_oos_set or pass_grade == "C") and randf() < 0.22
			var err_callout: String = "포히트(4타) 범실!" if is_four_hit else ("백어택 라인 아웃!" if is_back_attack else "공격 라인 아웃!")
			var err_reason: String = "%s 포히트 범실" % str(spiker.get("name", spiker_id)) if is_four_hit else "%s 공격 범실" % str(spiker.get("name", spiker_id))
			if is_four_hit:
				rule_event_counts["fault_four_hit"] = int(rule_event_counts.get("fault_four_hit", 0)) + 1
			_pending_choreography.append({
				"type": "spike",
				"team": cur_off_team,
				"channel": "offense",
				"actor": spiker_id,
				"target_team": cur_def_team,
				"target_actor": "",
				"is_back_attack": is_back_attack,
				"attack_zone": attack_zone,
				"blockers": blockers_list,
				"decoy_id": decoy_id,
				"decoy_lured": decoy_lured,
				"central_blocker": central_blocker_id,
				"outcome": "out",
				"callout_text": err_callout,
				"callout_style": "bad"
			})
			_emit_callout(cur_off_team, "offense", spiker_id, err_callout, "bad")
			_add_shake(cur_off_team, spiker_id, 30, shaken_this_rally)
			return _finish_rally(cur_def_team, err_reason, action_counts, shaken_this_rally)

		var blk_sum: float = 0.0
		var blk_count: int = 0
		var weak_blk_found: bool = false
		for b_pid_var in blockers_list:
			var b_pid: String = str(b_pid_var)
			blk_count += 1
			_record_action(action_counts, b_pid)
			var b_stat: float = get_effective_stat(b_pid, "blk")
			if b_stat < 55.0:
				weak_blk_found = true
			blk_sum += b_stat * 0.65 + get_effective_stat(b_pid, "jmp") * 0.35

		if is_straight and weak_blk_found:
			atk_val += 16.0

		var blk_mult: float = pb_blk_factor if tactic_ok else 1.12
		if decoy_id != "":
			# 유혹 성공: 중앙 블로커가 페이크에 묶여 원블로킹 / 실패: 투블로킹 완성
			blk_mult *= 0.80 if decoy_lured else 1.04
		var def_team_tac: Dictionary = _get_team_tactics(cur_def_team)
		if str(def_team_tac.get("block", "auto")) == "commit" and (is_quick_attack or pb_id == "pb_slide_attack"):
			blk_mult *= 1.15
		var ace_focus_pid: String = str(def_team_tac.get("ace_focus", ""))
		if ace_focus_pid != "":
			if ace_focus_pid == spiker_id:
				blk_mult *= 1.12
			else:
				blk_mult *= 0.96
		# P1 #9: 드문 블로커 네트 터치 반칙
		if not blockers_list.is_empty() and randf() < 0.018:
			var nt_pid: String = str(blockers_list[0])
			var nt_name: String = str((players_db.get(nt_pid, {}) as Dictionary).get("name", nt_pid))
			rule_event_counts["fault_net_touch"] = int(rule_event_counts.get("fault_net_touch", 0)) + 1
			_emit_callout(cur_def_team, "defense", nt_pid, "네트 터치 반칙!", "bad")
			_add_shake(cur_def_team, nt_pid, 16, shaken_this_rally)
			return _finish_rally(cur_off_team, "%s 네트 터치 반칙" % nt_name, action_counts, shaken_this_rally)
		var blk_val: float = (blk_sum / float(maxi(1, blk_count))) * blk_mult + _rand_norm(9.0)
		var delta_net: float = (atk_val - blk_val) * 0.72

		if delta_net <= -20.0:
			var lead_blocker_id: String = str(blockers_list[0]) if not blockers_list.is_empty() else def_court_now[2]
			var lead_blocker_name: String = str((players_db.get(lead_blocker_id, {}) as Dictionary).get("name", lead_blocker_id))

			# --- 블록 커버 (Block Cover): 공격 팀 동료가 블로킹 리바운드를 걷어내어 재공격 연결 ---
			var cover_pid: String = _pick_block_cover_player(off_court, spiker_id)
			if cover_pid != "":
				var cover_skill: float = (
					get_effective_stat(cover_pid, "dig") * 0.45
					+ get_effective_stat(cover_pid, "spd") * 0.30
					+ get_effective_stat(cover_pid, "vis") * 0.25
				)
				var blk_pwr_lead: float = get_effective_stat(lead_blocker_id, "blk")
				var severity_pen: float = 0.14 if delta_net <= -30.0 else 0.0
				var long_rally_pen: float = maxf(0.0, float(loop_count - 10) * 0.04)
				var cover_prob: float = clampf(0.32 + (cover_skill - blk_pwr_lead) * 0.0045 - severity_pen - long_rally_pen, 0.10, 0.50)
				if randf() < cover_prob:
					rule_event_counts["block_cover"] = int(rule_event_counts.get("block_cover", 0)) + 1
					_record_action(action_counts, cover_pid)
					_stat_inc(cover_pid, "dig_ok")
					var cov_setter_raw: String = _find_setter_on_court(off_court)
					var cov_is_emg: bool = (cover_pid == cov_setter_raw)
					var cov_next_setter: String = _pick_emergency_setter(off_court, cover_pid) if cov_is_emg else cov_setter_raw
					var cov_txt: String = "블록 커버 성공! 재공격!"
					_pending_choreography.append({
						"type": "spike",
						"team": cur_off_team,
						"channel": "offense",
						"actor": spiker_id,
						"target_team": cur_def_team,
						"target_actor": lead_blocker_id,
						"lead_blocker": lead_blocker_id,
						"cover_actor": cover_pid,
						"is_back_attack": is_back_attack,
						"attack_zone": attack_zone,
						"blockers": blockers_list,
						"decoy_id": decoy_id,
						"decoy_lured": decoy_lured,
						"central_blocker": central_blocker_id,
						"outcome": "block_covered",
						"callout_team": cur_def_team,
						"callout_actor": lead_blocker_id,
						"callout_text": "블록 터치!",
						"callout_style": "good"
					})
					_pending_choreography.append({
						"type": "dig",
						"team": cur_off_team,
						"channel": "defense",
						"actor": cover_pid,
						"target_team": cur_off_team,
						"target_actor": cov_next_setter,
						"is_emergency_set": cov_is_emg,
						"is_block_cover": true,
						"callout_text": cov_txt,
						"callout_style": "good"
					})
					_emit_callout(cur_off_team, "defense", cover_pid, cov_txt, "good")
					pass_grade = "B" if (cover_skill >= 78.0 and randf() < 0.55) else "C"
					pending_setter_id = cov_next_setter
					pending_is_emergency_set = cov_is_emg
					continue

			if is_quick_attack and (cur_def_team == "away" or str(tactics.get("block", "auto")) == "commit"):
				_growth_tactic_hit(cur_def_team)
			if cur_off_team == "home":
				_rally_home_atk_trouble = true
			_rally_last_scorer = lead_blocker_id
			_stat_inc(lead_blocker_id, "blk")
			_stat_inc(lead_blocker_id, "pts")
			_pending_choreography.append({
				"type": "spike",
				"team": cur_off_team,
				"channel": "offense",
				"actor": spiker_id,
				"target_team": cur_def_team,
				"target_actor": lead_blocker_id,
				"lead_blocker": lead_blocker_id,
				"is_back_attack": is_back_attack,
				"attack_zone": attack_zone,
				"blockers": blockers_list,
				"decoy_id": decoy_id,
				"decoy_lured": decoy_lured,
				"central_blocker": central_blocker_id,
				"outcome": "blocked",
				"callout_team": cur_def_team,
				"callout_actor": lead_blocker_id,
				"callout_text": "셧아웃 블로킹!!",
				"callout_style": "super"
			})
			_emit_callout(cur_def_team, "offense", lead_blocker_id, "셧아웃 블로킹!!", "super")
			_add_shake(cur_off_team, spiker_id, 35, shaken_this_rally)
			return _finish_rally(cur_def_team, "%s 셧아웃 블로킹!!" % lead_blocker_name, action_counts, shaken_this_rally)

		var touch_mult: float = 0.76 if delta_net <= 0.0 else (1.04 if delta_net > 20.0 else 0.92)

		# --- [5단계: 수비 포지션·구역 판정 & 디그 전환 (Defense Position & Dig)] ---
		var def_info: Dictionary = _resolve_defense_position(
			def_court_now, attack_zone, decoy_lured, is_straight, weak_blk_found, delta_net, cur_def_team
		)
		var defense_zone: String = str(def_info.get("defense_zone", "zone_6"))
		var coverage_state: String = str(def_info.get("coverage_state", "seam"))
		var digger_id: String = str(def_info.get("defender_id", def_court_now[4]))
		_record_action(action_counts, digger_id)

		var incoming_pwr: float = maxf(10.0, atk_val * touch_mult)
		var delay_bonus: float = 12.0 if (cur_def_team == "home" and str(tactics.get("block", "auto")) == "delay") else 0.0
		var dig_pwr: float = (
			get_effective_stat(digger_id, "dig") * 0.65
			+ get_effective_stat(digger_id, "spd") * 0.20
			+ get_effective_stat(digger_id, "vis") * 0.15
		) + delay_bonus + float(def_info.get("dig_bonus", 0.0))
		var kill_prob: float = clampf(
			0.56 + (incoming_pwr - dig_pwr) * 0.0050 + float(def_info.get("kill_delta", 0.0)),
			0.40,
			0.75
		)
		if loop_count > 6:
			kill_prob = minf(0.95, kill_prob + float(loop_count - 6) * 0.07)  # 장기 랠리 피로: 임의 득점 대신 자연 종료 유도
		var d_val: float = dig_pwr - incoming_pwr + _rand_norm(6.0)

		if randf() >= kill_prob:
			if str(_get_team_tactics(cur_def_team).get("block", "auto")) == "delay":
				_growth_tactic_hit(cur_def_team)
			_stat_inc(digger_id, "dig_ok")
			var dig_grade: String = _classify_dig_grade(d_val)
			var dig_txt: String = "발 디그!! 슈퍼 세이브!" if dig_grade == "C" else ("완벽 A디그! 반격!" if dig_grade == "A" else "디그 성공! 반격!")
			var dig_sty: String = "super" if dig_grade == "C" else "good"
			var dig_setter_id: String = _find_setter_on_court(def_court_now)
			var dig_is_emergency: bool = (digger_id == dig_setter_id)
			var next_setter: String = _pick_emergency_setter(def_court_now, digger_id) if dig_is_emergency else dig_setter_id
			_pending_choreography.append({
				"type": "spike",
				"team": cur_off_team,
				"channel": "offense",
				"actor": spiker_id,
				"target_team": cur_def_team,
				"target_actor": digger_id,
				"is_back_attack": is_back_attack,
				"attack_zone": attack_zone,
				"defense_zone": defense_zone,
				"coverage_state": coverage_state,
				"blockers": blockers_list,
				"decoy_id": decoy_id,
				"decoy_lured": decoy_lured,
				"central_blocker": central_blocker_id,
				"outcome": "dug",
				"callout_text": "",
				"callout_style": ""
			})
			_pending_choreography.append({
				"type": "dig",
				"team": cur_def_team,
				"channel": "defense",
				"actor": digger_id,
				"target_team": cur_def_team,
				"target_actor": next_setter,
				"is_emergency_set": dig_is_emergency,
				"defense_zone": defense_zone,
				"grade": dig_grade,
				"callout_text": dig_txt,
				"callout_style": dig_sty
			})
			_emit_callout(cur_def_team, "defense", digger_id, dig_txt, dig_sty)
			pass_grade = dig_grade
			pending_setter_id = next_setter
			pending_is_emergency_set = dig_is_emergency
			var tmp: String = cur_off_team
			cur_off_team = cur_def_team
			cur_def_team = tmp
		else:
			if tactic_ok or is_straight or is_back_attack:
				_growth_tactic_hit(cur_off_team)
			if weak_blk_found and (is_straight or cur_off_team == "away"):
				_growth_weakness_hit(cur_off_team)
			_rally_last_scorer = spiker_id
			_stat_inc(spiker_id, "atk_kill")
			_stat_inc(spiker_id, "pts")
			if setter_id != "" and setter_id != spiker_id:
				_stat_inc(setter_id, "ast")
			var move_label: String = "스파이크"
			if is_back_attack:
				move_label = "파이프 백어택" if spiker_pos == "OH" else "백어택"
			elif is_quick_attack:
				move_label = "A속공"
			elif is_straight:
				move_label = "스트레이트"
			elif is_cross:
				move_label = "크로스"
			_pending_choreography.append({
				"type": "spike",
				"team": cur_off_team,
				"channel": "offense",
				"actor": spiker_id,
				"target_team": cur_def_team,
				"target_actor": digger_id,
				"is_back_attack": is_back_attack,
				"attack_zone": attack_zone,
				"defense_zone": defense_zone,
				"coverage_state": coverage_state,
				"blockers": blockers_list,
				"decoy_id": decoy_id,
				"decoy_lured": decoy_lured,
				"central_blocker": central_blocker_id,
				"outcome": "kill",
				"callout_text": "%s 강타!" % move_label,
				"callout_style": "super" if (is_quick_attack or is_back_attack) else "good"
			})
			return _finish_rally(cur_off_team, "%s %s 득점!" % [str(spiker.get("name", spiker_id)), move_label], action_counts, shaken_this_rally)

	return _finish_rally(cur_off_team, "장기 랠리 끝 득점!", action_counts, shaken_this_rally)


func _growth_tactic_hit(team: String) -> void:
	var sig: Dictionary = growth_signals.get(team, {}) as Dictionary
	sig["tactic_hits"] = int(sig.get("tactic_hits", 0)) + 1
	growth_signals[team] = sig


func _growth_weakness_hit(team: String) -> void:
	var sig: Dictionary = growth_signals.get(team, {}) as Dictionary
	var sets_hit: Dictionary = sig.get("weakness_sets", {}) as Dictionary
	sets_hit[set_num] = true  # 세트당 1회 제한: 같은 세트 재달성은 무시
	sig["weakness_sets"] = sets_hit
	growth_signals[team] = sig


## 성장 보너스 판정용 신호 요약: {home:{tactic_hits, weakness_count}, away:{...}}
func get_growth_signals() -> Dictionary:
	var out: Dictionary = {}
	for team in ["home", "away"]:
		var sig: Dictionary = growth_signals.get(team, {}) as Dictionary
		out[team] = {
			"tactic_hits": int(sig.get("tactic_hits", 0)),
			"weakness_count": (sig.get("weakness_sets", {}) as Dictionary).size()
		}
	return out


func _finish_rally(winner_team: String, reason: String, action_counts: Dictionary, shaken_this_rally: Dictionary) -> Dictionary:
	for pid_var in players_db.keys():
		var pid: String = str(pid_var)
		var p: Dictionary = players_db[pid] as Dictionary
		var p_stats: Dictionary = p.get("stats", {}) as Dictionary
		var n_act: int = mini(3, int(action_counts.get(pid, 0)))
		if n_act > 0:
			var sta: float = float(p_stats.get("sta", 75))
			var cost: float = (1.1 + 0.55 * float(n_act)) * (1.30 - sta / 150.0)
			p["stamina"] = maxf(20.0, float(p.get("stamina", 100.0)) - cost)

		if not shaken_this_rally.has(pid):
			var cmp: float = float(p_stats.get("cmp", 70))
			_recover_shake(pid, int(5.0 + cmp / 10.0))

	var win_court: Array[String] = _get_court(winner_team)
	var has_mood_maker: bool = false
	for pid in win_court:
		if _player_has_trait(pid, "mood_maker"):
			has_mood_maker = true
			break
	var extra_relief: int = int(_get_trait_data("mood_maker").get("team_shake_relief_on_point", -8)) if has_mood_maker else 0
	for pid in win_court:
		_recover_shake(pid, abs(sideout_shake_relief + extra_relief))

	if int(home_timeout_buff.get("rallies_left", 0)) > 0:
		home_timeout_buff["rallies_left"] = int(home_timeout_buff["rallies_left"]) - 1
	if int(away_timeout_buff.get("rallies_left", 0)) > 0:
		away_timeout_buff["rallies_left"] = int(away_timeout_buff["rallies_left"]) - 1

	var is_sideout: bool = (serving_team != winner_team)
	var loser_team: String = "away" if winner_team == "home" else "home"
	if winner_team == "home":
		home_score += 1
		home_streak += 1
		away_streak = 0
		home_rcv_loss_streak = 0
		home_atk_block_loss_streak = 0
	else:
		away_score += 1
		away_streak += 1
		home_streak = 0
		if _rally_home_rcv_trouble or reason.find("에이스") != -1 or reason.find("리시브") != -1:
			home_rcv_loss_streak += 1
		else:
			home_rcv_loss_streak = 0
		if _rally_home_atk_trouble or reason.find("블로킹") != -1 or reason.find("공격 범실") != -1 or reason.find("포히트") != -1:
			home_atk_block_loss_streak += 1
		else:
			home_atk_block_loss_streak = 0

	if _rally_last_scorer != "":
		var cur_hot: Dictionary = hot_attacker_streak.get(winner_team, {"pid": "", "count": 0}) as Dictionary
		if str(cur_hot.get("pid", "")) == _rally_last_scorer:
			cur_hot["count"] = int(cur_hot.get("count", 0)) + 1
		else:
			cur_hot = {"pid": _rally_last_scorer, "count": 1}
		hot_attacker_streak[winner_team] = cur_hot
	else:
		hot_attacker_streak[winner_team] = {"pid": "", "count": 0}
	hot_attacker_streak[loser_team] = {"pid": "", "count": 0}

	if is_sideout:
		serving_team = winner_team
		if winner_team == "home":
			home_rot.rotate_clockwise()
		else:
			away_rot.rotate_clockwise()

	# P1 #8: 클러치 랠리 활약 시 유리멘탈 -> 강심장 진화 판정
	var target_pts_now: int = final_set_points if set_num == 5 else regular_set_points
	var is_clutch_rally: bool = (home_score >= target_pts_now - 5 or away_score >= target_pts_now - 5 or (home_score >= 12 and abs(home_score - away_score) <= 2))
	if is_clutch_rally:
		for c_pid in win_court:
			if int(action_counts.get(c_pid, 0)) > 0 and _player_has_trait(c_pid, "glass_mental"):
				var cp: Dictionary = players_db[c_pid] as Dictionary
				cp["clutch_plays_accum"] = int(cp.get("clutch_plays_accum", 0)) + 1
				if int(cp["clutch_plays_accum"]) >= 3:
					var t_arr: Array = cp.get("traits", []) as Array
					t_arr.erase("glass_mental")
					if not t_arr.has("clutch_heart"):
						t_arr.append("clutch_heart")
					cp["traits"] = t_arr
					rule_event_counts["trait_evolution"] = int(rule_event_counts.get("trait_evolution", 0)) + 1
					_emit_callout(winner_team, "offense", c_pid, "각성! 유리멘탈 → 강심장!", "super")

	_pending_choreography.append({
		"type": "score",
		"winner": winner_team,
		"home_score": home_score,
		"away_score": away_score,
		"reason": reason,
		"is_out": (reason.find("범실") != -1 or reason.find("라인 아웃") != -1)
	})
	emit_signal("rally_choreography_ready", _pending_choreography.duplicate(true))
	_pending_choreography.clear()
	emit_signal("rally_scored", winner_team, home_score, away_score, reason)
	_rally_counter += 1
	# P1 #9: 5세트 8점 선착 코트 체인지 알림
	if set_num == 5 and not _set5_court_changed and (home_score == 8 or away_score == 8):
		_set5_court_changed = true
		rule_event_counts["set5_court_change"] = int(rule_event_counts.get("set5_court_change", 0)) + 1
		emit_signal("ai_tactical_event", "home", "court_change", "5세트 8점 도달! 코트 체인지!")
	_check_set_and_match_end()
	if not is_match_over and (home_score + away_score > 0):
		_evaluate_ai_match_management(reason)
		for t_key in ["home", "away"]:
			if bool(ai_managed_teams.get(t_key, false)):
				_update_ai_tactics(t_key)

	return {
		"winner": winner_team,
		"home_score": home_score,
		"away_score": away_score,
		"reason": reason
	}


func _check_set_and_match_end() -> void:
	var target_pts: int = final_set_points if set_num == 5 else regular_set_points
	if (home_score >= target_pts or away_score >= target_pts) and abs(home_score - away_score) >= min_point_diff:
		var set_winner: String = "home" if home_score > away_score else "away"
		if set_winner == "home":
			home_sets += 1
		else:
			away_sets += 1

		var set_summary: Dictionary = _build_set_summary_snapshot(set_num, set_winner, home_score, away_score)
		set_history.append({
			"set_num": set_num,
			"home_score": home_score,
			"away_score": away_score,
			"winner": set_winner,
			"shake_events": shake_events_this_set,
			"summary": set_summary
		})
		_set_start_stats = player_match_stats.duplicate(true)
		emit_signal("set_finished", set_num, set_winner, home_sets, away_sets)

		if home_sets == 3 or away_sets == 3:
			is_match_over = true
			var match_winner: String = "home" if home_sets == 3 else "away"
			emit_signal("match_finished", match_winner, home_sets, away_sets)
			return

		set_num += 1
		# 세트마다 첫 서브권 교대 (실제 규칙은 세트마다 토스, 게임에서는 교대로 단순화)
		serving_team = _first_serving_team if set_num % 2 == 1 else ("away" if _first_serving_team == "home" else "home")
		home_score = 0
		away_score = 0
		home_streak = 0
		away_streak = 0
		home_timeouts = 2
		away_timeouts = 2
		home_timeout_buff = {"type": "", "rallies_left": 0}
		away_timeout_buff = {"type": "", "rallies_left": 0}
		shake_events_this_set = 0
		_ai_last_sub_rally = {"home": -10, "away": -10}
		_ai_last_timeout_rally = {"home": -10, "away": -10}
		_ai_last_tactic_rally = {"home": -10, "away": -10}
		_ai_ds_used_this_set = {"home": false, "away": false}
		_set_rcv_stats.clear()
		home_rcv_loss_streak = 0
		home_atk_block_loss_streak = 0
		hot_attacker_streak = {
			"home": {"pid": "", "count": 0},
			"away": {"pid": "", "count": 0}
		}
		tactics["receive"] = "auto"
		ai_tactics = {
			"home": {"serve": "auto", "attack": "auto", "block": "auto", "ace_focus": ""},
			"away": {"serve": "auto", "attack": "auto", "block": "auto", "ace_focus": ""}
		}
		home_rot.reset_for_new_set()
		away_rot.reset_for_new_set()
		for pid_var in players_db.keys():
			var pid: String = str(pid_var)
			var p: Dictionary = players_db[pid] as Dictionary
			p["stamina"] = minf(100.0, float(p.get("stamina", 100.0)) + 20.0)
			p["shake_gauge"] = 0


func _get_court(team: String) -> Array[String]:
	var court: Array[String]
	if team == "home":
		court = home_rot.get_active_court_ids(players_db, serving_team == "home")
	else:
		court = away_rot.get_active_court_ids(players_db, serving_team == "away")
	# 리베로 서브·블록 금지(19.3.1.3) 가드: 벤치 L이 선발로 들어와 로테이션으로
	# 전위(2·3·4번)나 서브 자리(1번, 서브 팀일 때)에 오면 후위 비리베로와 자리 맞교환
	if court.size() == 6:
		for idx in [1, 2, 3, 0]:
			if idx == 0 and team != serving_team:
				continue
			if str((players_db.get(court[idx], {}) as Dictionary).get("pos", "")) != "L":
				continue
			for back_idx in [4, 5]:
				if str((players_db.get(court[back_idx], {}) as Dictionary).get("pos", "")) != "L":
					var tmp_pid: String = court[idx]
					court[idx] = court[back_idx]
					court[back_idx] = tmp_pid
					break
	return court


func _find_setter_on_court(court_ids: Array[String]) -> String:
	for pid in court_ids:
		var p: Dictionary = players_db.get(pid, {}) as Dictionary
		if str(p.get("pos", "")) == "S":
			return pid
	return court_ids[0]


func _pick_emergency_setter(court_ids: Array[String], first_touch_pid: String) -> String:
	# 세터가 1구(리시브/디그)를 처리했을 때 가장 인접한 아군 2~3명 중 랜덤으로 이단 연결 담당자 선택
	var adjacency: Dictionary = {
		0: [5, 1, 2, 4, 3],
		1: [2, 0, 5, 3, 4],
		2: [1, 3, 5, 0, 4],
		3: [2, 4, 5, 1, 0],
		4: [5, 3, 2, 0, 1],
		5: [0, 4, 2, 1, 3]
	}
	var idx: int = court_ids.find(first_touch_pid)
	var order: Array = adjacency.get(idx, [5, 0, 4, 1, 2, 3]) as Array
	var nearest: Array[String] = []
	for slot_var in order:
		var s_idx: int = int(slot_var)
		if s_idx >= 0 and s_idx < court_ids.size():
			var cand_pid: String = court_ids[s_idx]
			var cand_pos: String = str((players_db.get(cand_pid, {}) as Dictionary).get("pos", ""))
			var is_back_slot: bool = (s_idx == 0 or s_idx == 4 or s_idx == 5)
			# FIVB 19.3.1.4: 리베로는 후위(어택라인 뒤)에서 언더핸드 이단 연결 허용
			if cand_pid != "" and cand_pid != first_touch_pid and (cand_pos != "L" or is_back_slot) and not nearest.has(cand_pid):
				nearest.append(cand_pid)
				if nearest.size() >= 2:
					break
	if not nearest.is_empty():
		return nearest[randi() % nearest.size()]
	for pid in court_ids:
		if pid != first_touch_pid and str((players_db.get(pid, {}) as Dictionary).get("pos", "")) != "L":
			return pid
	for pid in court_ids:
		if pid != first_touch_pid:
			return pid
	return court_ids[0] if not court_ids.is_empty() else first_touch_pid


func _record_action(counts: Dictionary, pid: String) -> void:
	counts[pid] = int(counts.get(pid, 0)) + 1


func _add_shake(team: String, pid: String, delta: int, shaken_this_rally: Dictionary) -> void:
	if not players_db.has(pid) or delta <= 0:
		return
	var effective_delta: int = delta
	if _player_has_trait(pid, "glass_mental"):
		var mult: float = float(_get_trait_data("glass_mental").get("shake_gain_mult", 1.50))
		effective_delta = roundi(float(delta) * mult)

	var p: Dictionary = players_db[pid] as Dictionary
	var prev: int = int(p.get("shake_gauge", 0))
	var next_val: int = clampi(prev + effective_delta, 0, 100)
	p["shake_gauge"] = next_val
	shaken_this_rally[pid] = true

	if prev < shake_threshold and next_val >= shake_threshold:
		shake_events_this_set += 1
		total_shake_events += 1
		emit_signal("shake_triggered", team, pid, next_val)
		_emit_callout(team, "defense", pid, "멘탈 흔들림!", "bad")


func _recover_shake(pid: String, relief_amount: int) -> void:
	if not players_db.has(pid) or relief_amount <= 0:
		return
	var p: Dictionary = players_db[pid] as Dictionary
	var cur: int = int(p.get("shake_gauge", 0))
	p["shake_gauge"] = clampi(cur - relief_amount, 0, 100)


func _emit_callout(team: String, channel: String, pid: String, text: String, style: String) -> void:
	emit_signal("callout_emitted", team, channel, pid, text, style)


func _rand_norm(std_dev: float = 6.0) -> float:
	var u1: float = maxf(0.0001, randf())
	var u2: float = randf()
	return sqrt(-2.0 * log(u1)) * cos(TAU * u2) * std_dev


func _player_has_trait(pid: String, trait_id: String) -> bool:
	var p: Dictionary = players_db.get(pid, {}) as Dictionary
	var p_traits: Variant = p.get("traits", [])
	if typeof(p_traits) != TYPE_ARRAY:
		return false
	for t_var in (p_traits as Array):
		var t_str: String = str(t_var)
		if t_str == trait_id or t_str == ("trait_" + trait_id):
			return true
	return false


func _get_trait_data(trait_id: String) -> Dictionary:
	if _data_manager != null and _data_manager.has_method("get_trait"):
		return _data_manager.call("get_trait", trait_id) as Dictionary
	return {}


func _get_playbook_data(pb_id: String) -> Dictionary:
	if _data_manager != null and _data_manager.has_method("get_playbook"):
		return _data_manager.call("get_playbook", pb_id) as Dictionary
	return {}


func _is_player_on_team(pid: String, team: String) -> bool:
	var rot: RotationManager = home_rot if team == "home" else away_rot
	return rot.starter_ids.has(pid) or rot.libero_id == pid or rot.bench_ids.has(pid)


func _new_stat_row() -> Dictionary:
	return {
		"pts": 0, "atk_att": 0, "atk_kill": 0, "atk_err": 0,
		"rcv_att": 0, "rcv_good": 0, "rcv_err": 0,
		"blk": 0, "srv_ace": 0, "srv_err": 0, "dig_ok": 0, "ast": 0
	}


func _stat_inc(pid: String, key: String, delta: int = 1) -> void:
	if not player_match_stats.has(pid):
		player_match_stats[pid] = _new_stat_row()
	var row: Dictionary = player_match_stats[pid] as Dictionary
	row[key] = int(row.get(key, 0)) + delta


func _record_set_rcv(pid: String, kind: String) -> void:
	if pid == "":
		return
	if not _set_rcv_stats.has(pid):
		_set_rcv_stats[pid] = {"att": 0, "good": 0, "err": 0}
	var row: Dictionary = _set_rcv_stats[pid] as Dictionary
	row[kind] = int(row.get(kind, 0)) + 1
	_set_rcv_stats[pid] = row


func get_player_set_rcv_efficiency(pid: String) -> Dictionary:
	var row: Dictionary = _set_rcv_stats.get(pid, {"att": 0, "good": 0, "err": 0}) as Dictionary
	var att: int = int(row.get("att", 0))
	var good: int = int(row.get("good", 0))
	var errs: int = int(row.get("err", 0))
	var pct: float = (float(good) / float(att)) if att > 0 else 1.0
	return {"att": att, "good": good, "err": errs, "eff": pct}


func get_player_match_stat_summary(pid: String) -> Dictionary:
	var row: Dictionary = player_match_stats.get(pid, {}) as Dictionary
	var pts: int = int(row.get("pts", 0))
	var atk_att: int = int(row.get("atk_att", 0))
	var atk_kill: int = int(row.get("atk_kill", 0))
	var rcv_att: int = int(row.get("rcv_att", 0))
	var rcv_good: int = int(row.get("rcv_good", 0))
	var blk: int = int(row.get("blk", 0))
	var srv_ace: int = int(row.get("srv_ace", 0))
	var errs: int = int(row.get("atk_err", 0)) + int(row.get("srv_err", 0)) + int(row.get("rcv_err", 0))
	var atk_pct: float = (float(atk_kill) / float(atk_att) * 100.0) if atk_att > 0 else -1.0
	var rcv_pct: float = (float(rcv_good) / float(rcv_att) * 100.0) if rcv_att > 0 else -1.0
	return {
		"pts": pts,
		"atk_att": atk_att,
		"atk_kill": atk_kill,
		"atk_pct": atk_pct,
		"rcv_att": rcv_att,
		"rcv_good": rcv_good,
		"rcv_pct": rcv_pct,
		"blk": blk,
		"srv_ace": srv_ace,
		"err": errs,
		"dig_ok": int(row.get("dig_ok", 0))
	}


func format_player_live_stat_line(pid: String) -> String:
	var s: Dictionary = get_player_match_stat_summary(pid)
	var atk_str: String = ("공 %d%%" % roundi(float(s["atk_pct"]))) if float(s["atk_pct"]) >= 0.0 else "공 -"
	var rcv_str: String = ("리 %d%%" % roundi(float(s["rcv_pct"]))) if float(s["rcv_pct"]) >= 0.0 else "리 -"
	var parts: Array[String] = ["%d득" % int(s["pts"]), atk_str, rcv_str]
	if int(s["blk"]) > 0:
		parts.append("블 %d" % int(s["blk"]))
	return " | ".join(parts)


func _build_set_summary_snapshot(s_num: int, winner: String, h_sc: int, a_sc: int) -> Dictionary:
	var h_aa: int = 0
	var h_ak: int = 0
	var h_ra: int = 0
	var h_rg: int = 0
	var h_blk: int = 0
	var a_aa: int = 0
	var a_ak: int = 0
	var a_ra: int = 0
	var a_rg: int = 0
	var a_blk: int = 0
	var mvp_name: String = "-"
	var mvp_pts: int = -1

	for pid_var in player_match_stats.keys():
		var pid: String = str(pid_var)
		var cur: Dictionary = player_match_stats[pid] as Dictionary
		var prev: Dictionary = _set_start_stats.get(pid, {}) as Dictionary
		var d_pts: int = maxi(0, int(cur.get("pts", 0)) - int(prev.get("pts", 0)))
		var d_aa: int = maxi(0, int(cur.get("atk_att", 0)) - int(prev.get("atk_att", 0)))
		var d_ak: int = maxi(0, int(cur.get("atk_kill", 0)) - int(prev.get("atk_kill", 0)))
		var d_ra: int = maxi(0, int(cur.get("rcv_att", 0)) - int(prev.get("rcv_att", 0)))
		var d_rg: int = maxi(0, int(cur.get("rcv_good", 0)) - int(prev.get("rcv_good", 0)))
		var d_blk: int = maxi(0, int(cur.get("blk", 0)) - int(prev.get("blk", 0)))
		if _is_player_on_team(pid, "home"):
			h_aa += d_aa
			h_ak += d_ak
			h_ra += d_ra
			h_rg += d_rg
			h_blk += d_blk
			if d_pts > mvp_pts:
				mvp_pts = d_pts
				mvp_name = str((players_db.get(pid, {}) as Dictionary).get("name", pid))
		else:
			a_aa += d_aa
			a_ak += d_ak
			a_ra += d_ra
			a_rg += d_rg
			a_blk += d_blk

	return {
		"set_num": s_num,
		"winner": winner,
		"home_score": h_sc,
		"away_score": a_sc,
		"home_atk_pct": roundi(float(h_ak) / float(maxi(1, h_aa)) * 100.0) if h_aa > 0 else 0,
		"away_atk_pct": roundi(float(a_ak) / float(maxi(1, a_aa)) * 100.0) if a_aa > 0 else 0,
		"home_rcv_pct": roundi(float(h_rg) / float(maxi(1, h_ra)) * 100.0) if h_ra > 0 else 0,
		"away_rcv_pct": roundi(float(a_rg) / float(maxi(1, a_ra)) * 100.0) if a_ra > 0 else 0,
		"home_blk": h_blk,
		"away_blk": a_blk,
		"mvp_name": mvp_name,
		"mvp_pts": maxi(0, mvp_pts)
	}


func get_last_set_summary() -> Dictionary:
	if set_history.is_empty():
		return {}
	var last_row: Dictionary = set_history[set_history.size() - 1] as Dictionary
	return (last_row.get("summary", {}) as Dictionary).duplicate(true)


## --- [규칙 중 난이도: 리시브 포메이션 · 리시브 단계 · 수비 포지션/판정 · 블록 커버 · AI 교체/타임아웃] ---

## 3인 리시브 포메이션 구성 (리베로 + OH 2인 우선, 세터·MB 은폐)
func _build_receive_formation(def_court: Array[String], def_setter_id: String) -> Dictionary:
	var receivers: Array[String] = []
	var has_lib: bool = false
	var oh_count: int = 0

	# 1순위: 리베로 (L)
	for pid in def_court:
		if str((players_db.get(pid, {}) as Dictionary).get("pos", "")) == "L":
			receivers.append(pid)
			has_lib = true
			break

	# 2순위: 아웃사이드 히터 (OH, 전위/후위 불문 리시브 라인 가담)
	for pid in def_court:
		if receivers.size() >= 3:
			break
		if pid == def_setter_id or receivers.has(pid):
			continue
		if str((players_db.get(pid, {}) as Dictionary).get("pos", "")) == "OH":
			receivers.append(pid)
			oh_count += 1

	# 3순위: 3인 미만이면 비세터 중 리시브 능력치 상위 보충
	if receivers.size() < 3:
		var fallback_cands: Array[String] = []
		for pid in def_court:
			if pid != def_setter_id and not receivers.has(pid):
				fallback_cands.append(pid)
		fallback_cands.sort_custom(func(a: String, b: String) -> bool:
			return get_effective_stat(a, "rcv") > get_effective_stat(b, "rcv")
		)
		for cand in fallback_cands:
			if receivers.size() >= 3:
				break
			receivers.append(cand)

	var hidden_setter: bool = not receivers.has(def_setter_id)
	if receivers.is_empty() and not def_court.is_empty():
		receivers.append(def_court[0])
		hidden_setter = (receivers[0] != def_setter_id)

	var weakest_id: String = receivers[0]
	var min_rcv: float = 999.0
	for rpid in receivers:
		var rv: float = get_effective_stat(rpid, "rcv")
		if rv < min_rcv:
			min_rcv = rv
			weakest_id = rpid

	var f_bonus: float = 1.0
	if not hidden_setter:
		f_bonus = -2.5
	elif has_lib and oh_count >= 2:
		f_bonus = 3.0

	return {
		"receivers": receivers,
		"weakest": weakest_id,
		"formation_bonus": f_bonus,
		"hidden_setter": hidden_setter
	}


## 서브 착지 리시버 선택 (리베로 회피 가중치 + 포메이션 틈새/세터 강제 1구 변수)
func _select_serve_receiver(def_court: Array[String], formation: Dictionary, def_setter_id: String, serve_tac: String) -> Dictionary:
	var receivers: Array[String] = formation.get("receivers", []) as Array[String]
	if receivers.is_empty():
		var fb: String = def_court[4] if def_court.size() > 4 else def_court[0]
		return {"receiver_id": fb, "seam_penalty": 0.0, "is_seam": false}

	if serve_tac == "target":
		# 목적타 서브: 포메이션 내 최저 리시버 집중 공략 (12% 확률로 은폐된 세터 쪽 단타 교란)
		if randf() < 0.12 and def_setter_id != "" and def_court.has(def_setter_id):
			return {"receiver_id": def_setter_id, "seam_penalty": -3.0, "is_seam": true}
		return {"receiver_id": str(formation.get("weakest", receivers[0])), "seam_penalty": -3.5, "is_seam": false}

	var roll: float = randf()
	if roll < 0.04 and def_setter_id != "" and def_court.has(def_setter_id):
		# 4% 확률: 짧은 서브/사각 지대로 은폐된 세터가 1구 강제 처리
		return {"receiver_id": def_setter_id, "seam_penalty": -2.0, "is_seam": false}

	var is_seam: bool = (roll >= 0.04 and roll < 0.12)
	var seam_pen: float = -4.5 if is_seam else 0.0

	# 일반 서브는 리베로를 피하고 OH/일반 리시버 쪽으로 더 자주 향함
	var weights: Array[float] = []
	var w_sum: float = 0.0
	for rpid in receivers:
		var r_pos: String = str((players_db.get(rpid, {}) as Dictionary).get("pos", "OH"))
		var w: float = 0.22 if r_pos == "L" else 0.42
		weights.append(w)
		w_sum += w

	var pick_r: float = randf() * maxf(0.001, w_sum)
	var acc: float = 0.0
	var chosen: String = receivers[0]
	for i in range(receivers.size()):
		acc += weights[i]
		if pick_r <= acc:
			chosen = receivers[i]
			break

	return {"receiver_id": chosen, "seam_penalty": seam_pen, "is_seam": is_seam}


## 리시브 단계 판정 (A: 완벽 / B: 안정 연결 / C: 흔들림)
func _classify_receive_grade(r_val: float) -> String:
	if r_val <= 2.5:
		return "C"
	if r_val <= 15.0:
		return "B"
	return "A"


## 디그 단계 판정 (A: 완벽 반격 / B: 안정 반격 / C: 발 디그·이단 연결)
func _classify_dig_grade(d_val: float) -> String:
	if d_val > 14.0:
		return "A"
	if d_val > 2.5:
		return "B"
	return "C"


## 공격 지점(코스) 산출
func _resolve_attack_zone(
	off_court: Array[String],
	spiker_id: String,
	spiker_pos: String,
	is_back_attack: bool,
	is_quick_attack: bool,
	is_straight: bool,
	is_cross: bool
) -> String:
	if is_quick_attack:
		return "center_quick"
	if is_back_attack:
		var b_slot: int = off_court.find(spiker_id)
		if b_slot == 0 or spiker_pos == "OP":
			return "back_right"
		return "back_pipe"

	var slot_idx: int = off_court.find(spiker_id)
	var is_right_wing: bool = (slot_idx == 1 or (slot_idx != 3 and spiker_pos == "OP"))
	if is_right_wing:
		if is_straight:
			return "right_line"
		if is_cross:
			return "right_cross"
		return "right_line" if randf() < 0.38 else "right_cross"

	if is_straight:
		return "left_line"
	if is_cross:
		return "left_cross"
	return "left_line" if randf() < 0.36 else "left_cross"


## 수비 포지션·구역 매핑 및 커버 판정 (리베로 5번 자리 고정 거점 반영)
func _resolve_defense_position(
	def_court: Array[String],
	attack_zone: String,
	decoy_lured: bool,
	is_straight: bool,
	weak_blk_found: bool,
	delta_net: float,
	def_team: String,
	forced_zone: String = ""
) -> Dictionary:
	# 후위 리베로 5번 자리(slot 4) 고정 스위치 매핑 (CourtRenderer와 동일)
	var zone_map: Dictionary = {
		"zone_1": def_court[0] if def_court.size() > 0 else "",
		"zone_2_tip": def_court[1] if def_court.size() > 1 else "",
		"zone_4_tip": def_court[3] if def_court.size() > 3 else "",
		"zone_5": def_court[4] if def_court.size() > 4 else "",
		"zone_6": def_court[5] if def_court.size() > 5 else ""
	}
	if def_court.size() >= 6:
		var lib_slot: int = -1
		for bi in [0, 4, 5]:
			if str((players_db.get(def_court[bi], {}) as Dictionary).get("pos", "")) == "L":
				lib_slot = bi
				break
		if lib_slot != -1 and lib_slot != 4:
			var orig_z5: String = def_court[4]
			zone_map["zone_5"] = def_court[lib_slot]
			if lib_slot == 0:
				zone_map["zone_1"] = orig_z5
			elif lib_slot == 5:
				zone_map["zone_6"] = orig_z5

	var defense_zone: String = forced_zone
	if defense_zone == "":
		match attack_zone:
			"left_line":
				defense_zone = "zone_1"
			"left_cross":
				defense_zone = "zone_5" if randf() < 0.68 else "zone_6"
			"right_line":
				defense_zone = "zone_5"
			"right_cross":
				defense_zone = "zone_1" if randf() < 0.65 else "zone_6"
			"center_quick":
				defense_zone = "zone_6" if randf() < 0.62 else "zone_5"
			"back_pipe":
				defense_zone = "zone_6" if randf() < 0.60 else "zone_5"
			"back_right":
				defense_zone = "zone_5" if randf() < 0.62 else "zone_1"
			"setter_dump":
				defense_zone = "zone_2_tip" if randf() < 0.5 else "zone_4_tip"
			_:
				defense_zone = "zone_6"

	var defender_id: String = str(zone_map.get(defense_zone, ""))
	if defender_id == "" and not def_court.is_empty():
		defender_id = def_court[4] if def_court.size() > 4 else def_court[0]

	var def_block_tac: String = str(tactics.get("block", "auto")) if def_team == "home" else "auto"
	var coverage_state: String = "seam"
	var dig_bonus: float = 0.0
	var kill_delta: float = 0.0

	if attack_zone == "setter_dump":
		if def_block_tac == "delay":
			coverage_state = "covered"
			dig_bonus = 6.0
			kill_delta = -0.05
		else:
			coverage_state = "open"
			dig_bonus = -7.0
			kill_delta = 0.06
	elif decoy_lured or (is_straight and weak_blk_found):
		# 원블로킹 틈새 / 약한 블로커 스트레이트 공략 -> 수비 빈틈(open)
		coverage_state = "open"
		dig_bonus = -9.0
		kill_delta = 0.07
	elif delta_net <= 6.0 or def_block_tac == "delay":
		# 2인 블로킹 코스 유도 성공 -> 수비수 정면(covered)
		coverage_state = "covered"
		dig_bonus = 7.0
		kill_delta = -0.05
	else:
		# 강타가 수비 구역 경계선(seam)을 파고듦
		coverage_state = "seam"
		dig_bonus = 0.0
		kill_delta = 0.0

	return {
		"defense_zone": defense_zone,
		"defender_id": defender_id,
		"coverage_state": coverage_state,
		"dig_bonus": dig_bonus,
		"kill_delta": kill_delta
	}


## 블록 커버 담당자 선택 (공격수 제외, 리베로·후위 수비수 우선)
func _pick_block_cover_player(off_court: Array[String], spiker_id: String) -> String:
	var best_pid: String = ""
	var best_score: float = -1.0
	for i in range(off_court.size()):
		var pid: String = off_court[i]
		if pid == "" or pid == spiker_id:
			continue
		var pos_s: String = str((players_db.get(pid, {}) as Dictionary).get("pos", "OH"))
		var role_w: float = 16.0 if pos_s == "L" else (6.0 if i in [0, 4, 5] else 0.0)
		var sc: float = get_effective_stat(pid, "dig") * 0.50 + get_effective_stat(pid, "spd") * 0.50 + role_w
		if sc > best_score:
			best_score = sc
			best_pid = pid
	return best_pid


## AI 교체 및 작전타임 통합 평가 (데드볼 시점 호출, FIVB 15.6 및 6회 한도 준수)
func _evaluate_ai_match_management(last_reason: String) -> void:
	for team in ["away", "home"]:
		if bool(ai_managed_teams.get(team, false)):
			_evaluate_ai_team_management(team, last_reason)


func _evaluate_ai_team_management(team: String, last_reason: String) -> void:
	var rot: RotationManager = away_rot if team == "away" else home_rot
	var own_timeouts: int = away_timeouts if team == "away" else home_timeouts
	var opp_streak: int = home_streak if team == "away" else away_streak
	var own_score: int = away_score if team == "away" else home_score
	var opp_score: int = home_score if team == "away" else away_score
	var target_pts: int = final_set_points if set_num == 5 else regular_set_points
	var active_court: Array[String] = _get_court(team)

	var shaken_count: int = 0
	var stam_sum: float = 0.0
	for pid in active_court:
		var p: Dictionary = players_db.get(pid, {}) as Dictionary
		if int(p.get("shake_gauge", 0)) >= shake_threshold:
			shaken_count += 1
		stam_sum += float(p.get("stamina", 100.0))
	var avg_stam: float = stam_sum / float(maxi(1, active_court.size()))

	var prof: Dictionary = ai_team_profiles.get(team, {"tier": "mid", "coach_style": "balanced"}) as Dictionary
	var ai_tier: String = str(prof.get("tier", "mid"))
	var coach_style: String = str(prof.get("coach_style", "balanced"))
	var is_strong_or_tactical: bool = (ai_tier == "strong" or coach_style == "tactical")

	# 1) AI 작전타임 판단 (세트당 최대 2회, 최소 3랠리 쿨다운)
	var last_to_r: int = int(_ai_last_timeout_rally.get(team, -10))
	if own_timeouts > 0 and (_rally_counter - last_to_r) >= 3:
		var need_timeout: bool = false
		var to_reason_tag: String = "흐름 차단"
		var late_clutch_pt: int = 10 if set_num == 5 else 18
		if opp_streak >= 4:
			need_timeout = true
			to_reason_tag = "%d연속 실점 차단" % opp_streak
		elif opp_streak == 3:
			var streak3_prob: float = 0.80 if (coach_style == "tactical" or coach_style == "defensive") else 0.55
			if (own_score >= 14 or opp_score >= 14) or randf() < streak3_prob:
				need_timeout = true
				to_reason_tag = "3연속 실점 차단"
		elif (own_score >= late_clutch_pt or opp_score >= late_clutch_pt) and (opp_score - own_score) >= 2 and (opp_score - own_score) <= 3:
			need_timeout = true
			to_reason_tag = "후반 승부수"
		elif opp_score >= target_pts - 1 and opp_score > own_score and (opp_score - own_score) <= 3 and shaken_count >= 1:
			need_timeout = true
			to_reason_tag = "세트포인트 방어"

		if need_timeout:
			var instr: String = "wing_ace"
			var instr_kor: String = "공격 재정비"
			if shaken_count >= 1 or avg_stam < 58.0:
				instr = "mental_care"
				instr_kor = "멘탈 안정"
			elif last_reason.find("에이스") != -1 or last_reason.find("리시브") != -1:
				instr = "receive_defense"
				instr_kor = "리시브 강화"
			elif last_reason.find("스파이크") != -1 or last_reason.find("속공") != -1 or last_reason.find("백어택") != -1:
				instr = "block_wall"
				instr_kor = "블로킹 강화"

			if call_timeout(team, instr):
				_ai_last_timeout_rally[team] = _rally_counter
				rule_event_counts["ai_timeout"] = int(rule_event_counts.get("ai_timeout", 0)) + 1
				var rem_to: int = away_timeouts if team == "away" else home_timeouts
				var to_msg: String = "상대 작전타임(%s)! [%s] (잔여 %d회)" % [to_reason_tag, instr_kor, rem_to]
				last_ai_bubble_text[team] = "작전타임! 흐름 끊자!"
				emit_signal("ai_tactical_event", team, "timeout", to_msg)
				return

	# 2) AI 선수 교체 판단 (최소 3랠리 쿨다운, FIVB 15.6 재교체 제한 + 6회 한도 엄격 준수)
	var last_sub_r: int = int(_ai_last_sub_rally.get(team, -10))
	if rot.bench_ids.is_empty() or rot.get_remaining_subs() <= 0 or (_rally_counter - last_sub_r) < 3:
		return

	# 2-A) 더블 스위치 역교체 복귀 우선
	var ds_eval: Dictionary = rot.evaluate_double_switch_state(players_db)
	if rot.is_double_switched and bool(ds_eval.get("enabled", false)) and bool(ds_eval.get("recommend_now", false)):
		var rev_res: Dictionary = rot.toggle_double_switch(players_db)
		if bool(rev_res.get("ok", false)):
			_ai_last_sub_rally[team] = _rally_counter
			rule_event_counts["ai_double_switch"] = int(rule_event_counts.get("ai_double_switch", 0)) + 1
			last_ai_bubble_text[team] = "더블 스위치 복귀!"
			emit_signal("ai_tactical_event", team, "double_switch", "상대 더블 스위치 역교체! 주전 복귀")
			return

	# 2-B) 강팀/전략형 감독 후반 접전 더블 스위치 발동 (14점+, ±3점 이내, 잔여 교체 4회+, 세트당 1회)
	if not rot.is_double_switched and bool(ds_eval.get("enabled", false)) and bool(ds_eval.get("recommend_now", false)):
		var ds_score_ok: bool = (maxi(own_score, opp_score) >= 14) and (absi(own_score - opp_score) <= 3)
		if ds_score_ok and rot.get_remaining_subs() >= 4 and not bool(_ai_ds_used_this_set.get(team, false)):
			var ds_prob: float = 0.80 if is_strong_or_tactical else 0.25
			if randf() < ds_prob:
				var act_res: Dictionary = rot.toggle_double_switch(players_db)
				if bool(act_res.get("ok", false)):
					_ai_ds_used_this_set[team] = true
					_ai_last_sub_rally[team] = _rally_counter
					rule_event_counts["ai_double_switch"] = int(rule_event_counts.get("ai_double_switch", 0)) + 1
					last_ai_bubble_text[team] = "더블 스위치 투입!"
					emit_signal("ai_tactical_event", team, "double_switch", "상대 더블 스위치 발동! 전위 3공격수 전환")
					return

	# 2-C) 교체 투입 후 휴식한 원 주전 클러치 복귀 (FIVB 15.6 합법 복귀)
	if own_score >= 18 or opp_score >= 18:
		for slot_i in range(rot.starter_ids.size()):
			var cur_pid: String = rot.starter_ids[slot_i]
			if rot.sub_active_pairs.has(cur_pid):
				var orig_starter: String = str(rot.sub_active_pairs[cur_pid])
				if rot.bench_ids.has(orig_starter):
					var chk_re: Dictionary = rot.can_substitute_one_to_one(players_db, slot_i, orig_starter)
					if bool(chk_re.get("ok", false)):
						var cur_st: float = float((players_db.get(cur_pid, {}) as Dictionary).get("stamina", 100.0))
						var orig_st: float = float((players_db.get(orig_starter, {}) as Dictionary).get("stamina", 100.0))
						if cur_st < 72.0 or orig_st >= cur_st + 8.0:
							var re_res: Dictionary = rot.substitute_one_to_one(players_db, slot_i, orig_starter)
							if bool(re_res.get("ok", false)):
								_ai_last_sub_rally[team] = _rally_counter
								rule_event_counts["ai_sub"] = int(rule_event_counts.get("ai_sub", 0)) + 1
								var out_n: String = str((players_db.get(cur_pid, {}) as Dictionary).get("name", cur_pid))
								var in_n: String = str((players_db.get(orig_starter, {}) as Dictionary).get("name", orig_starter))
								last_ai_bubble_text[team] = "주전 복귀 투입!"
								emit_signal("ai_tactical_event", team, "sub", "상대 주전 복귀 교체: %s → %s" % [out_n, in_n])
								return

	# 2-D) 리시브 효율 급락한 OH 수비 전문 교체
	var weak_oh_slot: int = -1
	var worst_oh_eff: float = 1.0
	for slot_i in range(rot.starter_ids.size()):
		var oh_pid: String = rot.starter_ids[slot_i]
		var oh_p: Dictionary = players_db.get(oh_pid, {}) as Dictionary
		if str(oh_p.get("pos", "OH")) != "OH":
			continue
		var rcv_info: Dictionary = get_player_set_rcv_efficiency(oh_pid)
		var r_att: int = int(rcv_info.get("att", 0))
		var r_eff: float = float(rcv_info.get("eff", 1.0))
		var r_err: int = int(rcv_info.get("err", 0))
		if (r_att >= 3 and r_eff < 0.45) or (r_err >= 2 and r_eff <= 0.55):
			if r_eff < worst_oh_eff:
				worst_oh_eff = r_eff
				weak_oh_slot = slot_i
	if weak_oh_slot != -1:
		var out_oh_pid: String = rot.starter_ids[weak_oh_slot]
		var out_oh_rcv: float = get_effective_stat(out_oh_pid, "rcv")
		var best_def_bench: String = ""
		var best_def_rcv: float = out_oh_rcv + 2.0
		for bid in rot.bench_ids:
			var bp: Dictionary = players_db.get(bid, {}) as Dictionary
			var bpos: String = str(bp.get("pos", "OH"))
			if bpos != "OH" and bpos != "OP":
				continue
			if float(bp.get("stamina", 100.0)) < 65.0:
				continue
			var chk_d: Dictionary = rot.can_substitute_one_to_one(players_db, weak_oh_slot, bid)
			if not bool(chk_d.get("ok", false)):
				continue
			var b_rcv: float = get_effective_stat(bid, "rcv")
			if b_rcv > best_def_rcv:
				best_def_rcv = b_rcv
				best_def_bench = bid
		if best_def_bench != "":
			var d_res: Dictionary = rot.substitute_one_to_one(players_db, weak_oh_slot, best_def_bench)
			if bool(d_res.get("ok", false)):
				_ai_last_sub_rally[team] = _rally_counter
				rule_event_counts["ai_sub"] = int(rule_event_counts.get("ai_sub", 0)) + 1
				var out_dn: String = str((players_db.get(out_oh_pid, {}) as Dictionary).get("name", out_oh_pid))
				var in_dn: String = str((players_db.get(best_def_bench, {}) as Dictionary).get("name", best_def_bench))
				last_ai_bubble_text[team] = "수비 전문 OH 투입!"
				emit_signal("ai_tactical_event", team, "sub", "상대 수비 교체: %s → %s (리시브 %d%%)" % [out_dn, in_dn, roundi(worst_oh_eff * 100.0)])
				return

	# 2-E) 체력 55% 이하 또는 흔들림(>= 70) 주전 1:1 벤치 교체
	var worst_slot: int = -1
	var worst_urgency: float = 0.0
	for slot_i in range(rot.starter_ids.size()):
		var pid: String = rot.starter_ids[slot_i]
		var p: Dictionary = players_db.get(pid, {}) as Dictionary
		if str(p.get("pos", "OH")) == "L":
			continue
		var stam: float = float(p.get("stamina", 100.0))
		var shk: int = int(p.get("shake_gauge", 0))
		var urg: float = 0.0
		if stam <= 55.0:
			urg += (56.0 - stam) * 1.5
		if shk >= shake_threshold:
			urg += float(shk - shake_threshold + 18)
		if urg > worst_urgency:
			worst_urgency = urg
			worst_slot = slot_i

	if worst_slot != -1:
		var out_pid: String = rot.starter_ids[worst_slot]
		var out_pos: String = str((players_db.get(out_pid, {}) as Dictionary).get("pos", "OH"))
		var best_bench: String = ""
		var best_b_score: float = -1.0
		for bid in rot.bench_ids:
			var bp: Dictionary = players_db.get(bid, {}) as Dictionary
			var bpos: String = str(bp.get("pos", "OH"))
			if bpos == "L":
				continue
			var b_stam: float = float(bp.get("stamina", 100.0))
			if b_stam < 72.0:
				continue
			var chk: Dictionary = rot.can_substitute_one_to_one(players_db, worst_slot, bid)
			if not bool(chk.get("ok", false)):
				continue
			var pos_match: float = 30.0 if bpos == out_pos else (16.0 if (out_pos in ["OH", "OP"] and bpos in ["OH", "OP"]) else 0.0)
			if pos_match <= 0.0 and out_pos == "S":
				continue
			var b_score: float = pos_match + b_stam * 0.4
			if b_score > best_b_score:
				best_b_score = b_score
				best_bench = bid
		if best_bench != "":
			var sub_res: Dictionary = rot.substitute_one_to_one(players_db, worst_slot, best_bench)
			if bool(sub_res.get("ok", false)):
				_ai_last_sub_rally[team] = _rally_counter
				rule_event_counts["ai_sub"] = int(rule_event_counts.get("ai_sub", 0)) + 1
				var out_n2: String = str((players_db.get(out_pid, {}) as Dictionary).get("name", out_pid))
				var in_n2: String = str((players_db.get(best_bench, {}) as Dictionary).get("name", best_bench))
				last_ai_bubble_text[team] = "체력 보강 교체!"
				emit_signal("ai_tactical_event", team, "sub", "상대 선수 교체: %s → %s" % [out_n2, in_n2])
				return

	# 2-F) 후반 승부처 원포인트 서버 투입 (18점 이상, 본인 서브권, 잔여 2회 이상)
	if (own_score >= 18 or opp_score >= 18) and serving_team == team and rot.get_remaining_subs() >= 2 and not rot.starter_ids.is_empty():
		var srv_pid: String = rot.starter_ids[0]
		var srv_pos: String = str((players_db.get(srv_pid, {}) as Dictionary).get("pos", "OH"))
		if srv_pos != "S":
			var srv_stat: float = get_effective_stat(srv_pid, "srv")
			for bid in rot.bench_ids:
				if str((players_db.get(bid, {}) as Dictionary).get("pos", "OH")) == "L":
					continue
				var has_op_trait: bool = _player_has_trait(bid, "onepoint_server")
				var b_srv: float = get_effective_stat(bid, "srv")
				var qualifies_op: bool = (has_op_trait and b_srv > srv_stat + 4.0) or ((coach_style == "tactical" or coach_style == "aggressive") and b_srv >= srv_stat + 8.0)
				if not qualifies_op:
					continue
				var chk_op: Dictionary = rot.can_substitute_one_to_one(players_db, 0, bid)
				if bool(chk_op.get("ok", false)):
					var op_res: Dictionary = rot.substitute_one_to_one(players_db, 0, bid)
					if bool(op_res.get("ok", false)):
						_ai_last_sub_rally[team] = _rally_counter
						rule_event_counts["ai_sub"] = int(rule_event_counts.get("ai_sub", 0)) + 1
						var out_n3: String = str((players_db.get(srv_pid, {}) as Dictionary).get("name", srv_pid))
						var in_n3: String = str((players_db.get(bid, {}) as Dictionary).get("name", bid))
						last_ai_bubble_text[team] = "원포인트 서버 투입!"
						emit_signal("ai_tactical_event", team, "sub", "상대 원포인트 서버 투입: %s → %s" % [out_n3, in_n3])
						return


## 팀별 유효 전술 반환 (P1 #6: AI 관리 팀은 동적 ai_tactics 사용)
func _get_team_tactics(team: String) -> Dictionary:
	if bool(ai_managed_teams.get(team, false)):
		return ai_tactics.get(team, {"serve": "auto", "attack": "auto", "block": "auto"}) as Dictionary
	if team == "home":
		return tactics
	return ai_tactics.get(team, {"serve": "auto", "attack": "auto", "block": "auto"}) as Dictionary


## 상대 AI 인매치 동적 전술 판단 (P1 #6 + 에이스 집중 블로킹 / 강서브 모험 알림)
func _update_ai_tactics(team: String) -> void:
	var opp_team: String = "away" if team == "home" else "home"
	var own_sc: int = home_score if team == "home" else away_score
	var opp_sc: int = away_score if team == "home" else home_score
	var opp_court: Array[String] = _get_court(opp_team)
	var prof: Dictionary = ai_team_profiles.get(team, {"tier": "mid", "coach_style": "balanced"}) as Dictionary
	var coach_style: String = str(prof.get("coach_style", "balanced"))
	var prev_tac: Dictionary = (ai_tactics.get(team, {"serve": "auto", "attack": "auto", "block": "auto", "ace_focus": ""}) as Dictionary).duplicate()

	var has_weak_blk: bool = false
	var has_shaken_rcv: bool = false
	for idx in range(opp_court.size()):
		var op_id: String = opp_court[idx]
		var op: Dictionary = players_db.get(op_id, {}) as Dictionary
		var op_st: Dictionary = op.get("stats", {}) as Dictionary
		if idx in [1, 2, 3] and float(op_st.get("blk", 70)) < 58.0:
			has_weak_blk = true
		if idx in [0, 4, 5] and (int(op.get("shake_gauge", 0)) >= 40 or float(op_st.get("rcv", 70)) < 65.0):
			has_shaken_rcv = true

	var deficit_thr: int = 2 if (coach_style == "aggressive" or coach_style == "tactical") else 3
	var is_deficit: bool = (opp_sc - own_sc) >= deficit_thr
	var srv_mode: String = "power" if is_deficit else ("target" if has_shaken_rcv else ("power" if (own_sc - opp_sc >= 3) else "auto"))
	var atk_mode: String = "straight" if has_weak_blk else ("cross" if own_sc < opp_sc else "auto")

	var hot_info: Dictionary = hot_attacker_streak.get(opp_team, {"pid": "", "count": 0}) as Dictionary
	var hot_pid: String = str(hot_info.get("pid", ""))
	var hot_cnt: int = int(hot_info.get("count", 0))
	var ace_focus_pid: String = ""
	var blk_mode: String = "commit" if float(decoy_threat.get(opp_team, 0.0)) >= 1.0 else ("delay" if own_sc >= 15 and opp_sc >= 15 else "auto")
	if hot_cnt >= 2 and hot_pid != "" and opp_court.has(hot_pid):
		ace_focus_pid = hot_pid
		blk_mode = "commit"

	var next_tac: Dictionary = {"serve": srv_mode, "attack": atk_mode, "block": blk_mode, "ace_focus": ace_focus_pid}
	ai_tactics[team] = next_tac

	# 전술 변화 알림 (중계 바 PLAY + 상대 감독 짧은 말풍선, 3랠리 쿨다운)
	var last_tac_r: int = int(_ai_last_tactic_rally.get(team, -10))
	if (_rally_counter - last_tac_r) < 3:
		return
	var tactic_msg: String = ""
	var bubble_txt: String = ""
	if ace_focus_pid != "" and str(prev_tac.get("ace_focus", "")) != ace_focus_pid:
		var ace_name: String = str((players_db.get(ace_focus_pid, {}) as Dictionary).get("name", ace_focus_pid))
		tactic_msg = "상대 감독 전술 변경: [%s] 에이스 집중 블로킹 전환!" % ace_name
		bubble_txt = "%s 집중 마크!" % ace_name
	elif srv_mode == "power" and str(prev_tac.get("serve", "auto")) != "power" and is_deficit:
		tactic_msg = "상대 감독 전술 변경: 열세 타개 [강서브 모험] 전환!"
		bubble_txt = "강서브로 흔들어!"
	elif srv_mode == "target" and str(prev_tac.get("serve", "auto")) != "target":
		tactic_msg = "상대 감독 전술 변경: 리시브 약점 [목적타 서브] 전환!"
		bubble_txt = "약점 노려 목적타!"
	elif atk_mode == "straight" and str(prev_tac.get("attack", "auto")) != "straight":
		tactic_msg = "상대 감독 전술 변경: [스트레이트] 블로킹 공략 전환!"
		bubble_txt = "스트레이트 노려!"
	if tactic_msg != "":
		_ai_last_tactic_rally[team] = _rally_counter
		last_ai_bubble_text[team] = bubble_txt
		emit_signal("ai_tactical_event", team, "tactic", tactic_msg)


## 수석코치 등급별 작전 실행 보너스 (P1 #5)
func _get_head_coach_bonus(team: String) -> float:
	var g: String = str(head_coach_grade.get(team, ""))
	match g:
		"S":
			return 4.0
		"A":
			return 3.0
		"B":
			return 2.0
		"C":
			return 1.0
		_:
			return 0.0
