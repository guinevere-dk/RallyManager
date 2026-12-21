class_name SeasonSimulator
extends RefCounted

## 11단계 주간 순환 루프(ux_step 1~11), 8개 구단 리그 시뮬레이션, 재정·파산 방어,
## 시즌·비시즌 이벤트 트리거 및 2군 유스 콜업을 처리하는 순수 메타 로직 클래스 (UI 참조 금지)

const REGULAR_SEASON_WEEKS: int = 14
const MAX_SEASON_EVENTS: int = 5
const MIN_ROSTER_FOR_INJURY_EVENT: int = 8
const MIN_ROSTER_HARD_FLOOR: int = 7
const YOUTH_TRAINEE_WAGE: int = 10

const STAT_KEYS: Array[String] = [
	"srv", "pwr", "tec", "set",
	"rcv", "blk", "dig",
	"jmp", "spd", "sta",
	"vis", "foc", "clt", "cmp"
]

const KOREAN_PLAYER_NAMES: Array[String] = [
	"윤서준", "강태풍", "박거산", "이현우", "최민재", "정하늘", "김수호", "송지훈", "오진혁", "한도윤",
	"서진우", "임시현", "조민성", "신유찬", "백승호", "장태양", "권혁진", "유재민", "문성현", "차승우",
	"도건우", "류태양", "배진수", "황지호", "안준서", "남궁현", "송민규", "허재원", "강동현", "김민석",
	"박준혁", "이지훈", "최우성", "정우진", "한지민", "신우빈", "오세훈", "백지훈", "장민혁", "조현수",
	"서태웅", "황태산", "차민호", "권지성", "노승우", "진태호", "마동욱", "구본혁", "나성범", "석주일",
	"양현종", "전준우", "하주석", "표지훈", "변진수", "탁우영", "방시혁", "엄태구", "우원재", "반도현"
]

var _data_manager: Object = null


func _init() -> void:
	_get_dm()


func _get_dm() -> Object:
	if _data_manager != null:
		return _data_manager
	var main_loop: MainLoop = Engine.get_main_loop()
	if main_loop is SceneTree:
		var tree: SceneTree = main_loop as SceneTree
		if tree.root != null:
			_data_manager = tree.root.get_node_or_null("DataManager")
	return _data_manager


## 창단 시나리오에 따라 8개 구단 전체가 포함된 초기 SaveState 생성
func create_new_save_state(scenario_id: String = "rebuild_dynasty", club_name: String = "와일드카드 VC", league_division: String = "women") -> Dictionary:
	var div: String = LeagueRosterDB.normalize_division(league_division)
	var div_label: String = LeagueRosterDB.get_division_label(div)
	var scenario: Dictionary = _get_scenario(scenario_id)
	var initial_funds: int = int(scenario.get("initial_funds", 3500))
	var base_ovr: int = int(scenario.get("base_ovr", 69))
	var avg_age: int = int(scenario.get("avg_age", 23))
	var s_rookies: int = int(scenario.get("s_potential_rookies", 2))
	var unlocked_pbs: Array = scenario.get("unlocked_playbooks", ["pb_open_basic", "pb_quick_a"]) as Array

	var used_names: Dictionary = {}
	var player_roster: Dictionary = _build_club_roster("home", base_ovr, avg_age, s_rookies, div, used_names)
	var real_clubs: Array[Dictionary] = LeagueRosterDB.get_clubs_for_division(div)
	var real_club_map: Dictionary = {}
	for rc in real_clubs:
		real_club_map[str(rc.get("id", ""))] = rc

	var clubs_list: Array[Dictionary] = _get_clubs_list()
	var club_ids: Array[String] = []
	var standings: Array[Dictionary] = []
	var ai_clubs: Dictionary = {}

	for c_dict in clubs_list:
		var cid: String = str(c_dict.get("id", ""))
		var rc: Dictionary = real_club_map.get(cid, {}) as Dictionary
		var cname: String = club_name if cid == "home" else (str(rc.get("name", c_dict.get("name", cid))) if not rc.is_empty() else str(c_dict.get("name", cid)))
		club_ids.append(cid)
		standings.append({
			"club_id": cid,
			"name": cname,
			"wins": 0,
			"losses": 0,
			"sets_won": 0,
			"sets_lost": 0,
			"points": 0
		})
		if cid != "home":
			var ai_ovr: int = int(rc.get("base_ovr", c_dict.get("base_ovr", 74)))
			var ai_tier: String = str(rc.get("ai_tier", c_dict.get("ai_tier", "mid")))
			var ai_roster: Dictionary = _build_real_ai_club_roster(cid, rc, ai_ovr, div, used_names) if not rc.is_empty() else _build_club_roster(cid, ai_ovr, 25, 0, div, used_names)
			ai_clubs[cid] = {
				"name": cname,
				"ai_tier": ai_tier,
				"base_ovr": ai_ovr,
				"funds": int(c_dict.get("funds", 14000)),
				"primary_color": str(rc.get("primary_color", c_dict.get("primary_color", "#DC2626"))),
				"secondary_color": str(rc.get("secondary_color", c_dict.get("secondary_color", "#FCA5A5"))),
				"starter_ids": ai_roster["starter_ids"],
				"libero_id": ai_roster["libero_id"],
				"bench_ids": ai_roster["bench_ids"],
				"players": ai_roster["players"]
			}

	var schedule: Array[Dictionary] = generate_round_robin_schedule(club_ids)

	return {
		"save_meta": {
			"slot_id": 1,
			"schema_version": "1.5.1",
			"scenario_id": scenario_id,
			"league_division": div,
			"season": 1,
			"week": 1,
			"ux_step": 4,
			"phase": "regular",
			"events_triggered_this_season": 0,
			"events_triggered_this_week": 0,
			"youth_seq": 0,
			"last_saved_utc": ""
		},
		"club_status": {
			"club_id": "home",
			"club_name": club_name,
			"funds": initial_funds,
			"owner_trust": 75,
			"fa_ban_weeks_left": 0,
			"scouting_facility_level": 1,
			"max_coach_slots": 4,
			"bailout_count": 0,
			"training_done_this_week": false,
			"active_match_buff_id": "",
			"unlocked_playbooks": unlocked_pbs.duplicate(),
			"season_goal": _make_season_goal(scenario_id, 1),
			"coaches": {
				"head": {"id": "c_head_c", "role": "head", "grade": "C", "name": "박기본", "wage": 25, "signing_fee": 200, "unlock_playbook_id": ""},
				"offense": null,
				"defense": null,
				"fitness": null
			}
		},
		"roster_management": player_roster,
		"league_state": {
			"standings": standings,
			"schedule": schedule,
			"ai_clubs": ai_clubs
		},
		"narrative_and_analytics": {
			"nemesis_player_ids": [],
			"recent_news_feed": [
				"[창단] %s '%s' 시나리오로 %s 구단의 새 시즌이 시작되었습니다!" % [div_label, str(scenario.get("name", scenario_id)), club_name]
			],
			"opponent_heatmap_logs": {},
			"season_player_stats": {},
			"hall_of_fame": []
		}
	}


## 8개 구단 14라운드(2바퀴 홈/어웨이) 풀리그 대진표 생성 (Circle Method)
func generate_round_robin_schedule(club_ids: Array[String]) -> Array[Dictionary]:
	var teams: Array[String] = club_ids.duplicate()
	var n: int = teams.size()
	var schedule: Array[Dictionary] = []
	if n < 2 or n % 2 != 0:
		return schedule

	var leg_rounds: int = n - 1
	var half: int = n / 2
	var first_leg: Array[Dictionary] = []
	for r in range(leg_rounds):
		var round_num: int = r + 1
		for i in range(half):
			var t1: String = teams[i]
			var t2: String = teams[n - 1 - i]
			var h_id: String = t1 if ((r + i) % 2 == 0) else t2
			var a_id: String = t2 if h_id == t1 else t1
			var m_row: Dictionary = {
				"round": round_num,
				"home_id": h_id,
				"away_id": a_id,
				"completed": false,
				"set_score": ""
			}
			first_leg.append(m_row)
			schedule.append(m_row)
		var last: String = str(teams.pop_back())
		teams.insert(1, last)

	# 2바퀴(8~14라운드): 홈/어웨이 반전 리턴 매치
	for m1 in first_leg:
		schedule.append({
			"round": int(m1["round"]) + leg_rounds,
			"home_id": str(m1["away_id"]),
			"away_id": str(m1["home_id"]),
			"completed": false,
			"set_score": ""
		})

	return schedule


func get_available_roster_count(state: Dictionary) -> int:
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var count: int = 0
	for pid_var in players.keys():
		var p: Dictionary = players[pid_var] as Dictionary
		if int(p.get("unavailable_matches", 0)) <= 0:
			count += 1
	return count


func get_total_roster_count(state: Dictionary) -> int:
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	return players.size()


## 주간 맞춤 훈련 실행 (스탯 성장, 피로도 조정 및 다음 경기 버프 부여)
func run_weekly_training(state: Dictionary, focus_type: String = "balanced") -> Dictionary:
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var coaches: Dictionary = club.get("coaches", {}) as Dictionary

	var target_stats: Array[String] = []
	var stamina_delta: float = -4.0
	if focus_type == "offense":
		target_stats = ["pwr", "tec", "set"]
	elif focus_type == "defense":
		target_stats = ["rcv", "blk", "dig"]
	elif focus_type == "serve_target":
		target_stats = ["srv", "foc", "vis"]
	elif focus_type == "recovery":
		target_stats = []
		stamina_delta = 20.0
	else:
		target_stats = ["pwr", "rcv", "spd", "cmp"]

	var has_off_coach: bool = coaches.get("offense", null) != null
	var has_def_coach: bool = coaches.get("defense", null) != null
	var has_fit_coach: bool = coaches.get("fitness", null) != null
	if has_fit_coach and stamina_delta < 0.0:
		stamina_delta *= 0.6

	var total_gains: int = 0
	var starters: Array = roster.get("starter_ids", []) as Array
	var libero_id: String = str(roster.get("libero_id", ""))
	var cur_week: int = int((state.get("save_meta", {}) as Dictionary).get("week", 1))
	for pid_var in players.keys():
		var pid: String = str(pid_var)
		var p: Dictionary = players[pid] as Dictionary
		var p_stats: Dictionary = p.get("stats", {}) as Dictionary
		var sta_val: float = float(p_stats.get("sta", 72))
		var is_main: bool = starters.has(pid) or (pid == libero_id)
		if stamina_delta < 0.0:
			if is_main:
				var fatigue: float = absf(stamina_delta) * clampf(1.38 - sta_val / 135.0, 0.55, 1.38) + float(abs(pid.hash() + cur_week * 17) % 6)
				p["stamina"] = clampf(float(p.get("stamina", 100.0)) - fatigue, 45.0, 100.0)
			else:
				p["stamina"] = clampf(float(p.get("stamina", 100.0)) + 2.0, 95.0, 100.0)
		else:
			p["stamina"] = clampf(float(p.get("stamina", 100.0)) + stamina_delta, 45.0, 100.0)
		if int(p.get("unavailable_matches", 0)) > 0 or target_stats.is_empty():
			continue

		var age: int = int(p.get("age", 24))
		var pot: String = str(p.get("potential", "B"))
		var cap: int = _get_potential_cap(pot)
		var growth_chance: float = 0.65 if age <= 23 else (0.45 if age <= 29 else 0.25)
		if focus_type == "offense" and has_off_coach:
			growth_chance += 0.15
		elif focus_type == "defense" and has_def_coach:
			growth_chance += 0.15

		var stats: Dictionary = p.get("stats", {}) as Dictionary
		for sk in target_stats:
			var cur_val: int = int(stats.get(sk, 65))
			if cur_val < cap and randf() < growth_chance:
				var gain: int = 2 if (pot == "S" and age <= 22 and randf() < 0.35) else 1
				stats[sk] = mini(cap, cur_val + gain)
				total_gains += gain

	var reserve_gains: int = 0
	var reserves: Dictionary = roster.get("reserves", {}) as Dictionary
	for rpid_var in reserves.keys():
		var rp: Dictionary = reserves[rpid_var] as Dictionary
		rp["stamina"] = 100.0
		if int(rp.get("unavailable_matches", 0)) > 0 or target_stats.is_empty():
			continue
		var r_age: int = int(rp.get("age", 20))
		var r_pot: String = str(rp.get("potential", "B"))
		var r_cap: int = _get_potential_cap(r_pot)
		var r_base_chance: float = 0.65 if r_age <= 23 else (0.45 if r_age <= 29 else 0.25)
		var r_growth_chance: float = r_base_chance * 0.30
		var r_stats: Dictionary = rp.get("stats", {}) as Dictionary
		for sk in target_stats:
			var cur_rv: int = int(r_stats.get(sk, 60))
			if cur_rv < r_cap and randf() < r_growth_chance:
				r_stats[sk] = mini(r_cap, cur_rv + 1)
				reserve_gains += 1
	total_gains += reserve_gains

	club["training_done_this_week"] = true
	club["active_match_buff_id"] = "buff_" + focus_type

	return {
		"focus": focus_type,
		"total_stat_gains": total_gains,
		"reserve_stat_gains": reserve_gains,
		"buff_id": str(club["active_match_buff_id"])
	}


## 현재 주차의 플레이어 구단 경기 1회 헤드리스 시뮬레이션
func run_player_match_headless(state: Dictionary) -> Dictionary:
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var week: int = int(meta.get("week", 1))
	var league: Dictionary = state.get("league_state", {}) as Dictionary
	var schedule: Array = league.get("schedule", []) as Array

	var match_entry: Dictionary = {}
	for m_var in schedule:
		var m: Dictionary = m_var as Dictionary
		if int(m.get("round", 0)) == week and (str(m.get("home_id", "")) == "home" or str(m.get("away_id", "")) == "home"):
			match_entry = m
			break

	if match_entry.is_empty():
		return {"ok": false, "message": "이번 주차 플레이어 대진이 없습니다."}

	# 가용 선수 부족 시 2군 유스 자동 콜업으로 6인 미달 원천 방지
	while get_available_roster_count(state) < MIN_ROSTER_HARD_FLOOR:
		call_up_youth_trainee(state, "OH")

	var player_lineup: Dictionary = _build_active_lineup(state.get("roster_management", {}) as Dictionary)
	var h_id: String = str(match_entry["home_id"])
	var a_id: String = str(match_entry["away_id"])
	var opp_id: String = a_id if h_id == "home" else h_id
	var ai_clubs: Dictionary = league.get("ai_clubs", {}) as Dictionary
	var opp_club: Dictionary = ai_clubs.get(opp_id, {}) as Dictionary

	var combined_db: Dictionary = {}
	var p_players: Dictionary = (state["roster_management"] as Dictionary).get("players", {}) as Dictionary
	for k in p_players.keys():
		combined_db[k] = (p_players[k] as Dictionary).duplicate(true)
	var o_players: Dictionary = opp_club.get("players", {}) as Dictionary
	for k in o_players.keys():
		combined_db[k] = (o_players[k] as Dictionary).duplicate(true)

	# 훈련 버프 임시 반영
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var buff_id: String = str(club.get("active_match_buff_id", ""))
	if buff_id != "":
		for pid_var in p_players.keys():
			var p_entry: Dictionary = combined_db[pid_var] as Dictionary
			var st: Dictionary = p_entry.get("stats", {}) as Dictionary
			if buff_id == "buff_offense":
				st["pwr"] = int(st.get("pwr", 70)) + 2
			elif buff_id == "buff_defense":
				st["rcv"] = int(st.get("rcv", 70)) + 2
			elif buff_id == "buff_serve_target":
				st["srv"] = int(st.get("srv", 70)) + 2

	var eng: MatchEngine = MatchEngine.new()
	if h_id == "home":
		eng.setup_match(
			combined_db,
			player_lineup["starter_ids"], str(player_lineup["libero_id"]), player_lineup["bench_ids"],
			opp_club.get("starter_ids", []), str(opp_club.get("libero_id", "")), opp_club.get("bench_ids", []),
			"home"
		)
	else:
		eng.setup_match(
			combined_db,
			opp_club.get("starter_ids", []), str(opp_club.get("libero_id", "")), opp_club.get("bench_ids", []),
			player_lineup["starter_ids"], str(player_lineup["libero_id"]), player_lineup["bench_ids"],
			"home"
		)

	# P1 #5: 플레이북·수석코치 등급을 헤드리스 엔진에도 동일 반영
	var club_s: Dictionary = state.get("club_status", {}) as Dictionary
	var coaches_hl: Dictionary = club_s.get("coaches", {}) as Dictionary
	var tac_cfg: Dictionary = state.get("tactics_and_playbook", {}) as Dictionary
	var ul_pbs: Array = (tac_cfg.get("unlocked_playbooks", ["pb_quick_a", "pb_open_basic"]) as Array).duplicate()
	var hc_obj: Variant = coaches_hl.get("head", null)
	var hc_grade: String = str((hc_obj as Dictionary).get("grade", "")) if hc_obj is Dictionary else ""
	var oc_obj: Variant = coaches_hl.get("offense", null)
	if oc_obj is Dictionary:
		var oc_pb: String = str((oc_obj as Dictionary).get("unlock_playbook_id", ""))
		if oc_pb != "" and not ul_pbs.has(oc_pb):
			ul_pbs.append(oc_pb)
	var side_key_p: String = "home" if h_id == "home" else "away"
	eng.unlocked_playbooks[side_key_p] = ul_pbs
	eng.head_coach_grade[side_key_p] = hc_grade

	var sim_res: Dictionary = eng.simulate_full_match_headless()
	var h_sets: int = int(sim_res.get("home_sets", 0))
	var a_sets: int = int(sim_res.get("away_sets", 0))
	var winner_side: String = str(sim_res.get("winner", "home"))
	# 경기 후 선수 체력(stamina)·특성 진화(traits/clutch_plays_accum)를 로스터에 반영 (소프트락 방지: 최저 55.0)
	for pid_st_var in p_players.keys():
		var pid_st: String = str(pid_st_var)
		if eng.players_db.has(pid_st):
			var p_dst: Dictionary = p_players[pid_st_var] as Dictionary
			var p_src: Dictionary = eng.players_db[pid_st] as Dictionary
			if p_src.has("stamina"):
				p_dst["stamina"] = clampf(float(p_src.get("stamina", p_dst.get("stamina", 100.0))), 55.0, 100.0)
			if p_src.has("traits"):
				p_dst["traits"] = (p_src.get("traits", []) as Array).duplicate()
			if p_src.has("clutch_plays_accum"):
				p_dst["clutch_plays_accum"] = int(p_src.get("clutch_plays_accum", 0))
			p_players[pid_st_var] = p_dst
	var winner_club_id: String = h_id if winner_side == "home" else a_id
	var player_is_home: bool = (h_id == "home")
	var player_sets_v: int = h_sets if player_is_home else a_sets
	var opp_sets_v: int = a_sets if player_is_home else h_sets

	var box_home: Array[Dictionary] = []
	var box_away: Array[Dictionary] = []
	var best_away: Dictionary = {}
	var best_away_score: float = -1.0
	var team_h: Dictionary = {"pts": 0, "atk_att": 0, "atk_kill": 0, "atk_err": 0, "rcv_att": 0, "rcv_good": 0, "rcv_err": 0, "blk": 0, "srv_ace": 0, "srv_err": 0, "dig_ok": 0}
	var team_a: Dictionary = {"pts": 0, "atk_att": 0, "atk_kill": 0, "atk_err": 0, "rcv_att": 0, "rcv_good": 0, "rcv_err": 0, "blk": 0, "srv_ace": 0, "srv_err": 0, "dig_ok": 0}
	for pid_var in eng.player_match_stats.keys():
		var pid: String = str(pid_var)
		var pd: Dictionary = eng.players_db.get(pid, {}) as Dictionary
		var row_raw: Dictionary = eng.player_match_stats[pid_var] as Dictionary
		var is_player_p: bool = p_players.has(pid)
		var t_acc: Dictionary = team_h if is_player_p else team_a
		var pts: int = int(row_raw.get("pts", 0))
		var atk_att: int = int(row_raw.get("atk_att", 0))
		var atk_kill: int = int(row_raw.get("atk_kill", 0))
		var atk_err: int = int(row_raw.get("atk_err", 0))
		var rcv_att: int = int(row_raw.get("rcv_att", 0))
		var rcv_good: int = int(row_raw.get("rcv_good", 0))
		var rcv_err: int = int(row_raw.get("rcv_err", 0))
		var blk_v: int = int(row_raw.get("blk", 0))
		var ace_v: int = int(row_raw.get("srv_ace", 0))
		var srv_err: int = int(row_raw.get("srv_err", 0))
		var dig_v: int = int(row_raw.get("dig_ok", 0))
		var ast_v: int = int(row_raw.get("ast", 0))
		t_acc["pts"] = int(t_acc["pts"]) + pts
		t_acc["atk_att"] = int(t_acc["atk_att"]) + atk_att
		t_acc["atk_kill"] = int(t_acc["atk_kill"]) + atk_kill
		t_acc["atk_err"] = int(t_acc["atk_err"]) + atk_err
		t_acc["rcv_att"] = int(t_acc["rcv_att"]) + rcv_att
		t_acc["rcv_good"] = int(t_acc["rcv_good"]) + rcv_good
		t_acc["rcv_err"] = int(t_acc["rcv_err"]) + rcv_err
		t_acc["blk"] = int(t_acc["blk"]) + blk_v
		t_acc["srv_ace"] = int(t_acc["srv_ace"]) + ace_v
		t_acc["srv_err"] = int(t_acc["srv_err"]) + srv_err
		t_acc["dig_ok"] = int(t_acc["dig_ok"]) + dig_v
		var entry: Dictionary = {
			"id": pid,
			"name": str(pd.get("name", pid)),
			"pos": str(pd.get("pos", "OH")),
			"pts": pts,
			"atk_att": atk_att,
			"atk_kill": atk_kill,
			"atk_err": atk_err,
			"atk_pct": roundi(float(atk_kill) / float(maxi(1, atk_att)) * 100.0) if atk_att > 0 else 0,
			"rcv_att": rcv_att,
			"rcv_good": rcv_good,
			"rcv_err": rcv_err,
			"rcv_pct": roundi(float(rcv_good) / float(maxi(1, rcv_att)) * 100.0) if rcv_att > 0 else 0,
			"blk": blk_v,
			"srv_ace": ace_v,
			"srv_err": srv_err,
			"err": atk_err + rcv_err + srv_err,
			"dig_ok": dig_v,
			"ast": ast_v,
			"is_away": not is_player_p,
			"player_data": pd.duplicate(true)
		}
		if is_player_p:
			box_home.append(entry)
		else:
			box_away.append(entry)
			var a_sc: float = float(pts) + float(blk_v + ace_v) * 0.5
			if a_sc > best_away_score:
				best_away_score = a_sc
				best_away = entry

	for t_dict in [team_h, team_a]:
		var aa: int = int(t_dict["atk_att"])
		var ra: int = int(t_dict["rcv_att"])
		t_dict["atk_pct"] = roundi(float(int(t_dict["atk_kill"])) / float(maxi(1, aa)) * 100.0) if aa > 0 else 0
		t_dict["rcv_pct"] = roundi(float(int(t_dict["rcv_good"])) / float(maxi(1, ra)) * 100.0) if ra > 0 else 0
		t_dict["total_err"] = int(t_dict["atk_err"]) + int(t_dict["rcv_err"]) + int(t_dict["srv_err"])

	box_home.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa: int = int(a.get("pts", 0)) * 10 + int(a.get("blk", 0)) + int(a.get("srv_ace", 0)) + int(a.get("dig_ok", 0))
		var sb: int = int(b.get("pts", 0)) * 10 + int(b.get("blk", 0)) + int(b.get("srv_ace", 0)) + int(b.get("dig_ok", 0))
		return sa > sb
	)
	var player_won_flag: bool = (winner_club_id == "home")
	var mvp_p: Dictionary = box_home[0] if (player_won_flag and not box_home.is_empty()) else (best_away if not best_away.is_empty() else (box_home[0] if not box_home.is_empty() else {}))

	return {
		"ok": true,
		"round": week,
		"home_id": h_id,
		"away_id": a_id,
		"home_sets": h_sets,
		"away_sets": a_sets,
		"player_sets": player_sets_v,
		"opp_sets": opp_sets_v,
		"opp_name": str(opp_club.get("name", opp_id)),
		"winner_club_id": winner_club_id,
		"player_won": player_won_flag,
		"was_five_set": (h_sets + a_sets == 5),
		"set_history": sim_res.get("set_history", []),
		"boxscore_home": box_home,
		"boxscore_away": box_away,
		"opp_id": opp_id,
		"team_stats_home": team_h,
		"team_stats_away": team_a,
		"mvp_player": mvp_p,
		"growth_signals_player": (sim_res.get("growth_signals", {}) as Dictionary).get("home" if player_is_home else "away", {}),
		"growth_signals_opp": (sim_res.get("growth_signals", {}) as Dictionary).get("away" if player_is_home else "home", {})
	}


## 플레이어 경기 정산 + 나머지 3개 AI 대진 헤드리스 시뮬레이션 + 주급/파산 체크
func settle_week_matches_and_finances(state: Dictionary, player_result: Dictionary) -> Dictionary:
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var week: int = int(meta.get("week", 1))
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var league: Dictionary = state.get("league_state", {}) as Dictionary
	var schedule: Array = league.get("schedule", []) as Array
	var ai_clubs: Dictionary = league.get("ai_clubs", {}) as Dictionary

	# 1. 플레이어 경기 결과 반영
	var ph_id: String = str(player_result.get("home_id", ""))
	var pa_id: String = str(player_result.get("away_id", ""))
	var ph_sets: int = int(player_result.get("home_sets", 0))
	var pa_sets: int = int(player_result.get("away_sets", 0))
	for m_var in schedule:
		var m: Dictionary = m_var as Dictionary
		if int(m.get("round", 0)) == week and str(m.get("home_id", "")) == ph_id and str(m.get("away_id", "")) == pa_id:
			m["completed"] = true
			m["set_score"] = "%d:%d" % [ph_sets, pa_sets]
			break
	_apply_match_to_standings(league, ph_id, pa_id, ph_sets, pa_sets)

	# 2. 나머지 3개 AI 대진 일괄 시뮬레이션
	var ai_results: Array[Dictionary] = []
	for m_var in schedule:
		var m: Dictionary = m_var as Dictionary
		if int(m.get("round", 0)) != week or bool(m.get("completed", false)):
			continue
		var h_id: String = str(m.get("home_id", ""))
		var a_id: String = str(m.get("away_id", ""))
		if h_id == "home" or a_id == "home":
			continue
		var h_club: Dictionary = ai_clubs.get(h_id, {}) as Dictionary
		var a_club: Dictionary = ai_clubs.get(a_id, {}) as Dictionary
		if h_club.is_empty() or a_club.is_empty():
			continue

		var combined_db: Dictionary = {}
		var hp: Dictionary = h_club.get("players", {}) as Dictionary
		for k in hp.keys():
			combined_db[k] = (hp[k] as Dictionary).duplicate(true)
		var ap: Dictionary = a_club.get("players", {}) as Dictionary
		for k in ap.keys():
			combined_db[k] = (ap[k] as Dictionary).duplicate(true)

		var ai_eng: MatchEngine = MatchEngine.new()
		ai_eng.setup_match(
			combined_db,
			h_club.get("starter_ids", []), str(h_club.get("libero_id", "")), h_club.get("bench_ids", []),
			a_club.get("starter_ids", []), str(a_club.get("libero_id", "")), a_club.get("bench_ids", []),
			"home"
		)
		var ai_res: Dictionary = ai_eng.simulate_full_match_headless()
		var hs: int = int(ai_res.get("home_sets", 0))
		var as_val: int = int(ai_res.get("away_sets", 0))
		m["completed"] = true
		m["set_score"] = "%d:%d" % [hs, as_val]
		_apply_match_to_standings(league, h_id, a_id, hs, as_val)
		_apply_growth_from_engine(hp, ap, ai_eng, hs > as_val)
		ai_results.append({
			"home_id": h_id,
			"away_id": a_id,
			"home_sets": hs,
			"away_sets": as_val
		})

	_sort_standings(league)

	# 3. 결장 잔여 경기수 차감 및 경기 전용 버프 해제
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var total_player_wages: int = 0
	for pid_var in players.keys():
		var p: Dictionary = players[pid_var] as Dictionary
		total_player_wages += int(p.get("wage", 20))
		var unavail: int = int(p.get("unavailable_matches", 0))
		if unavail > 0:
			p["unavailable_matches"] = maxi(0, unavail - 1)
	var reserves: Dictionary = roster.get("reserves", {}) as Dictionary
	for rpid_var in reserves.keys():
		var rp: Dictionary = reserves[rpid_var] as Dictionary
		total_player_wages += maxi(5, roundi(float(rp.get("wage", 14)) * 0.5))
		rp["stamina"] = 100.0
	club["active_match_buff_id"] = ""

	# 4. 코치 주급 + 입장·수당 정산
	var total_coach_wages: int = 0
	var coaches: Dictionary = club.get("coaches", {}) as Dictionary
	for role_var in coaches.keys():
		var c_val: Variant = coaches[role_var]
		if typeof(c_val) == TYPE_DICTIONARY:
			total_coach_wages += int((c_val as Dictionary).get("wage", 0))

	var is_player_home: bool = (ph_id == "home")
	var player_won: bool = bool(player_result.get("player_won", false))
	var ticket_income: int = 280 if is_player_home else 120
	var match_bonus: int = 220 if player_won else 40
	var total_income: int = ticket_income + match_bonus
	var total_wages: int = total_player_wages + total_coach_wages
	var net_delta: int = total_income - total_wages
	club["funds"] = int(club.get("funds", 0)) + net_delta

	# 5. 경기 뉴스 생성
	var opp_id: String = pa_id if ph_id == "home" else ph_id
	var opp_name: String = str((ai_clubs.get(opp_id, {}) as Dictionary).get("name", opp_id))
	var p_score_str: String = "%d:%d" % [ph_sets, pa_sets] if ph_id == "home" else "%d:%d" % [pa_sets, ph_sets]
	var tpl_key: String = "match_win" if player_won else "match_loss"
	var tpl: String = _get_news_template(tpl_key, "[{week}R] {home_name} vs {away_name} ({score})")
	_append_news(state, tpl.format({
		"week": week,
		"home_name": str(club.get("club_name", "와일드카드 VC")),
		"away_name": opp_name,
		"score": p_score_str
	}))

	# 6. 파산 시 구단주 긴급 지원 검사
	var bailout: Dictionary = check_and_apply_bailout(state)

	return {
		"ai_matches_simulated": ai_results.size(),
		"ai_results": ai_results,
		"income": total_income,
		"wages": total_wages,
		"net_delta": net_delta,
		"funds_after": int(club["funds"]),
		"bailout": bailout
	}


## 자금 0 미만 파산 시 구단주 긴급 지원(+3,000만 원, 신뢰도 -25, FA 1주 제한)
func check_and_apply_bailout(state: Dictionary) -> Dictionary:
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var policy: Dictionary = _get_const("bailout_policy", {
		"trigger_below_funds": 0,
		"emergency_grant": 3000,
		"owner_trust_penalty": -25,
		"fa_ban_weeks": 1
	}) as Dictionary

	var threshold: int = int(policy.get("trigger_below_funds", 0))
	var cur_funds: int = int(club.get("funds", 0))
	if cur_funds >= threshold:
		return {"triggered": false, "funds_after": cur_funds}

	var grant: int = int(policy.get("emergency_grant", 3000))
	var trust_pen: int = int(policy.get("owner_trust_penalty", -25))
	var ban_weeks: int = int(policy.get("fa_ban_weeks", 1))

	club["funds"] = cur_funds + grant
	club["owner_trust"] = maxi(0, int(club.get("owner_trust", 75)) + trust_pen)
	club["fa_ban_weeks_left"] = int(club.get("fa_ban_weeks_left", 0)) + ban_weeks
	club["bailout_count"] = int(club.get("bailout_count", 0)) + 1

	var tpl: String = _get_news_template("bailout", "[긴급 수혈] {team_name} +{grant}만 원 지원")
	_append_news(state, tpl.format({
		"team_name": str(club.get("club_name", "와일드카드 VC")),
		"grant": grant
	}))

	return {
		"triggered": true,
		"grant": grant,
		"funds_after": int(club["funds"]),
		"owner_trust": int(club["owner_trust"]),
		"fa_ban_weeks_left": int(club["fa_ban_weeks_left"])
	}


## 주당 35~45% 확률(시즌 최대 5회) 팀 이벤트 추첨 (가용 로스터 8명 미만 시 부상 결장 차단)
func roll_season_event(state: Dictionary, target_ux_step: int, was_five_set: bool = false, force_trigger: bool = false) -> Dictionary:
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var season_cnt: int = int(meta.get("events_triggered_this_season", 0))
	var week_cnt: int = int(meta.get("events_triggered_this_week", 0))
	var cur_week: int = int(meta.get("week", 1))
	if not force_trigger:
		if target_ux_step == 4 and cur_week < 2:
			return {}
		if season_cnt >= MAX_SEASON_EVENTS or week_cnt >= 1:
			return {}
		if randf() >= 0.40:
			return {}

	var pool: Array[Dictionary] = _get_event_pool(target_ux_step)
	var avail_roster: int = get_available_roster_count(state)
	var candidates: Array[Dictionary] = []

	for evt in pool:
		var cond: Dictionary = evt.get("trigger_conditions", {}) as Dictionary
		var min_req: int = int(cond.get("min_available_roster", 6))
		if avail_roster < min_req:
			continue
		if bool(cond.get("after_five_set_match", false)) and not was_five_set:
			continue
		if cur_week < int(cond.get("min_week", 1)):
			continue
		candidates.append(evt)

	if candidates.is_empty():
		return {}

	var chosen: Dictionary = candidates[randi() % candidates.size()].duplicate(true)
	if not force_trigger:
		meta["events_triggered_this_season"] = season_cnt + 1
		meta["events_triggered_this_week"] = week_cnt + 1
	return chosen


## 이벤트 선택지 효과 반영 (부상 결장 시에도 7인 소프트락 2중 방어)
func apply_event_choice(state: Dictionary, event_data: Dictionary, choice_index: int) -> Dictionary:
	var choices: Array = event_data.get("choices", []) as Array
	if choices.is_empty():
		return {"ok": false}
	var idx: int = clampi(choice_index, 0, choices.size() - 1)
	var choice: Dictionary = choices[idx] as Dictionary
	var effects: Dictionary = choice.get("effects", {}) as Dictionary

	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary

	var target_pid: String = _pick_target_player_id(roster, str(effects.get("stat_target", "")))
	var target_name: String = str((players.get(target_pid, {}) as Dictionary).get("name", "에이스"))

	if effects.has("funds_delta"):
		club["funds"] = int(club.get("funds", 0)) + int(effects["funds_delta"])
	if effects.has("owner_trust_delta"):
		club["owner_trust"] = clampi(int(club.get("owner_trust", 75)) + int(effects["owner_trust_delta"]), 0, 100)

	if effects.has("target_unavailable_matches") and target_pid != "":
		# 2중 안전장치: 가용 로스터가 7명 이하로 떨어질 수 있으면 결장을 적용하지 않음
		if get_available_roster_count(state) >= MIN_ROSTER_FOR_INJURY_EVENT:
			var tp: Dictionary = players[target_pid] as Dictionary
			tp["unavailable_matches"] = int(tp.get("unavailable_matches", 0)) + int(effects["target_unavailable_matches"])
			if effects.has("post_recovery_cmp_bonus"):
				var tst: Dictionary = tp.get("stats", {}) as Dictionary
				tst["cmp"] = mini(99, int(tst.get("cmp", 70)) + int(effects["post_recovery_cmp_bonus"]))

	if effects.has("stat_key") and effects.has("stat_delta") and target_pid != "":
		var tp2: Dictionary = players[target_pid] as Dictionary
		var st2: Dictionary = tp2.get("stats", {}) as Dictionary
		var sk: String = str(effects["stat_key"])
		st2[sk] = clampi(int(st2.get(sk, 70)) + int(effects["stat_delta"]), 30, 99)

	if effects.has("team_stat_key") and effects.has("team_stat_delta"):
		var tsk: String = str(effects["team_stat_key"])
		var tsd: int = int(effects["team_stat_delta"])
		for pid_var in players.keys():
			var st3: Dictionary = (players[pid_var] as Dictionary).get("stats", {}) as Dictionary
			st3[tsk] = clampi(int(st3.get(tsk, 70)) + tsd, 30, 99)

	if effects.has("young_stat_key") and effects.has("young_stat_delta"):
		var ysk: String = str(effects["young_stat_key"])
		var ysd: int = int(effects["young_stat_delta"])
		for pid_var in players.keys():
			var yp: Dictionary = players[pid_var] as Dictionary
			if int(yp.get("age", 25)) <= 23:
				var yst: Dictionary = yp.get("stats", {}) as Dictionary
				yst[ysk] = clampi(int(yst.get(ysk, 70)) + ysd, 30, 99)

	if effects.has("team_stamina_delta"):
		var sd: float = float(effects["team_stamina_delta"])
		for pid_var in players.keys():
			var p: Dictionary = players[pid_var] as Dictionary
			p["stamina"] = clampf(float(p.get("stamina", 100.0)) + sd, 40.0, 100.0)

	if effects.has("stamina_delta") and target_pid != "":
		var tp3: Dictionary = players[target_pid] as Dictionary
		tp3["stamina"] = clampf(float(tp3.get("stamina", 100.0)) + float(effects["stamina_delta"]), 40.0, 100.0)

	# 누락됐던 이벤트 효과 반영: target_stat_mult / injury_risk / bench_foc_delta / young_clt_delta / shake_relief
	if effects.has("target_stat_mult") and target_pid != "":
		var tp_m: Dictionary = players[target_pid] as Dictionary
		var st_m: Dictionary = tp_m.get("stats", {}) as Dictionary
		var mult_v: float = float(effects["target_stat_mult"])
		if mult_v > 0.0 and mult_v < 1.0:
			var penalty_pts: int = maxi(1, roundi((1.0 - mult_v) * 18.0))
			for mk in ["pwr", "jmp", "spd"]:
				st_m[mk] = clampi(int(st_m.get(mk, 70)) - penalty_pts, 30, 99)
	if effects.has("injury_risk") and target_pid != "":
		var risk_v: float = float(effects["injury_risk"])
		if risk_v > 0.0 and randf() < risk_v and get_available_roster_count(state) >= MIN_ROSTER_FOR_INJURY_EVENT:
			var tp_ir: Dictionary = players[target_pid] as Dictionary
			tp_ir["unavailable_matches"] = int(tp_ir.get("unavailable_matches", 0)) + 1
	if effects.has("bench_stat_key") or effects.has("bench_foc_delta"):
		var b_key: String = str(effects.get("bench_stat_key", "foc"))
		var b_delta: int = int(effects.get("bench_foc_delta", effects.get("bench_stat_delta", 0)))
		var bench_ids_ev: Array = roster.get("bench_ids", []) as Array
		for bid_var in bench_ids_ev:
			var bid: String = str(bid_var)
			if players.has(bid):
				var bp: Dictionary = players[bid] as Dictionary
				var bst: Dictionary = bp.get("stats", {}) as Dictionary
				bst[b_key] = clampi(int(bst.get(b_key, 70)) + b_delta, 30, 99)
	if effects.has("young_clt_delta"):
		var yc_d: int = int(effects["young_clt_delta"])
		for pid_yc in players.keys():
			var yp_c: Dictionary = players[pid_yc] as Dictionary
			if int(yp_c.get("age", 25)) <= 23:
				var yst_c: Dictionary = yp_c.get("stats", {}) as Dictionary
				yst_c["clt"] = clampi(int(yst_c.get("clt", 70)) + yc_d, 30, 99)
	if bool(effects.get("shake_relief", false)):
		for pid_sr in players.keys():
			var sp_r: Dictionary = players[pid_sr] as Dictionary
			var sst_r: Dictionary = sp_r.get("stats", {}) as Dictionary
			sst_r["cmp"] = clampi(int(sst_r.get("cmp", 70)) + 2, 30, 99)

	var news_tpl: String = str(choice.get("news_template", ""))
	if news_tpl != "":
		_append_news(state, news_tpl.format({
			"team_name": str(club.get("club_name", "와일드카드 VC")),
			"player_name": target_name
		}))

	return {
		"ok": true,
		"event_id": str(event_data.get("id", "")),
		"choice_label": str(choice.get("label", "")),
		"scouting_tickets_bonus": int(effects.get("scouting_tickets_bonus", 0))
	}


## 로스터 7명 미만 방어용 2군 유스 연습생 긴급 콜업 (계약금 0원 / 주급 10만 원 / C급)
func call_up_youth_trainee(state: Dictionary, preferred_pos: String = "OH") -> Dictionary:
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var bench: Array = roster.get("bench_ids", []) as Array

	var seq: int = int(meta.get("youth_seq", 0)) + 1
	meta["youth_seq"] = seq
	var pid: String = "home_youth_%d" % seq
	var pname: String = "유스연습생 %d호" % seq
	var pos: String = preferred_pos if preferred_pos in ["S", "OH", "OP", "MB", "L"] else "OH"

	var div: String = str(meta.get("league_division", "women"))
	var pdata: Dictionary = _make_player_dict(pid, 90 + seq, pname, pos, 18, "C", YOUTH_TRAINEE_WAGE, 60, [], {}, div)
	players[pid] = pdata
	bench.append(pid)
	roster["bench_ids"] = bench

	var tpl: String = _get_news_template("youth_callup", "[2군 콜업] {team_name}, {player_name} 긴급 승격")
	_append_news(state, tpl.format({
		"team_name": str(club.get("club_name", "와일드카드 VC")),
		"player_name": pname
	}))

	return {"ok": true, "player_id": pid, "player": pdata}


## 다음 주차로 전진 (14주차 완료 시 비시즌 전환)
func advance_to_next_week(state: Dictionary) -> Dictionary:
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	club["training_done_this_week"] = false
	meta["events_triggered_this_week"] = 0

	var ban_left: int = int(club.get("fa_ban_weeks_left", 0))
	if ban_left > 0:
		club["fa_ban_weeks_left"] = ban_left - 1

	var next_week: int = int(meta.get("week", 1)) + 1
	if next_week > REGULAR_SEASON_WEEKS:
		var league: Dictionary = state.get("league_state", {}) as Dictionary
		_sort_standings(league)
		var standings: Array = league.get("standings", []) as Array
		if not standings.is_empty():
			var champ_name: String = str((standings[0] as Dictionary).get("name", ""))
			var tpl: String = _get_news_template("season_champion", "[시즌 결산] {champion_name} 정규리그 1위!")
			_append_news(state, tpl.format({"champion_name": champ_name}))
		init_playoff_bracket(state)
		var po: Dictionary = league.get("playoffs", {}) as Dictionary
		var in_po: bool = (po.get("seeds", []) as Array).has("home")
		if in_po:
			meta["phase"] = "playoff"
		else:
			resolve_remaining_playoffs(state)
			meta["phase"] = "season_end"
		return {"season_ended": true, "week": int(meta["week"]), "in_playoffs": in_po}

	meta["week"] = next_week
	return {"season_ended": false, "week": next_week}


func _make_season_goal(scenario_id: String, season_num: int) -> Dictionary:
	if scenario_id == "balanced_midtable" or season_num >= 3:
		return {
			"id": "top2_po",
			"label": "정규리그 2위 이내 (플레이오프 직행)",
			"target_rank": 2,
			"bonus_funds": 1500
		}
	return {
		"id": "top4_po",
		"label": "정규리그 4위 이내 (포스트시즌 진출)",
		"target_rank": 4,
		"bonus_funds": 1200
	}


func accumulate_match_stats(state: Dictionary, match_result: Dictionary) -> void:
	var box: Array = match_result.get("boxscore_home", []) as Array
	if box.is_empty():
		return
	var narr: Dictionary = state.get("narrative_and_analytics", {}) as Dictionary
	# 이중 적립 방지: PostMatchView의 settled 플래그와 별개로, 경기 키를 state에 기록해
	# 재진입/재호출/세이브 복원 시에도 시즌 스탯과 성장 XP가 두 번 쌓이지 않게 한다.
	var meta_g: Dictionary = state.get("save_meta", {}) as Dictionary
	var match_key: String = "%d:%d:%s:%s:%s" % [
		int(meta_g.get("season", 1)), int(match_result.get("round", meta_g.get("week", 0))),
		str(match_result.get("home_id", "")), str(match_result.get("away_id", "")),
		"po" if bool(match_result.get("is_playoff", false)) else "reg"]
	var applied: Dictionary = narr.get("growth_applied_matches", {}) as Dictionary
	if bool(match_result.get("growth_applied", false)) or applied.has(match_key):
		return
	applied[match_key] = true
	narr["growth_applied_matches"] = applied
	match_result["growth_applied"] = true
	var sstats: Dictionary = narr.get("season_player_stats", {}) as Dictionary
	for row_var in box:
		var row: Dictionary = row_var as Dictionary
		var pid: String = str(row.get("id", ""))
		if pid == "":
			continue
		var cur: Dictionary = sstats.get(pid, {"pts": 0, "atk_kill": 0, "atk_att": 0, "rcv_good": 0, "rcv_att": 0, "blk": 0, "srv_ace": 0, "dig_ok": 0}) as Dictionary
		for sk in ["pts", "atk_kill", "atk_att", "rcv_good", "rcv_att", "blk", "srv_ace", "dig_ok"]:
			cur[sk] = int(cur.get(sk, 0)) + int(row.get(sk, 0))
		sstats[pid] = cur
	narr["season_player_stats"] = sstats
	state["narrative_and_analytics"] = narr
	_apply_match_growth(state, match_result)


## 경기 1회 성장 XP 적립: 홈 + 상대 AI 구단 동일 적용 (노출은 홈만)
func _apply_match_growth(state: Dictionary, match_result: Dictionary) -> void:
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var home_players: Dictionary = roster.get("players", {}) as Dictionary
	var mvp_id: String = str((match_result.get("mvp_player", {}) as Dictionary).get("id", ""))
	var player_won: bool = bool(match_result.get("player_won", false))
	var sig_player: Dictionary = match_result.get("growth_signals_player", {}) as Dictionary
	var sig_opp: Dictionary = match_result.get("growth_signals_opp", {}) as Dictionary
	match_result["growth_report_home"] = _apply_growth_rows(home_players, match_result.get("boxscore_home", []) as Array, player_won, mvp_id, GrowthSystem.bonus_keys_from_signals(sig_player))
	match_result["growth_bonus_player"] = {
		"tactic_hits": int(sig_player.get("tactic_hits", 0)),
		"tactic_achieved": int(sig_player.get("tactic_hits", 0)) >= GrowthSystem.TACTIC_HIT_THRESHOLD,
		"weakness_count": int(sig_player.get("weakness_count", 0))
	}
	var opp_id: String = str(match_result.get("opp_id", ""))
	if opp_id == "":
		var hid: String = str(match_result.get("home_id", ""))
		opp_id = str(match_result.get("away_id", "")) if hid == "home" else hid
	var ai_clubs: Dictionary = (state.get("league_state", {}) as Dictionary).get("ai_clubs", {}) as Dictionary
	var opp_players: Dictionary = (ai_clubs.get(opp_id, {}) as Dictionary).get("players", {}) as Dictionary
	if not opp_players.is_empty():
		_apply_growth_rows(opp_players, match_result.get("boxscore_away", []) as Array, not player_won, mvp_id, GrowthSystem.bonus_keys_from_signals(sig_opp))


## 반환: 선수별 성장 리포트 Array (PostMatchView XP 게이지용, 홈 노출)
func _apply_growth_rows(players: Dictionary, rows: Array, won: bool, mvp_id: String, extra_bonus: Array = []) -> Array:
	var report: Array = []
	for row_var in rows:
		var row: Dictionary = row_var as Dictionary
		var pid: String = str(row.get("id", ""))
		if pid == "" or not players.has(pid):
			continue
		var played: bool = false
		for ak in ["atk_att", "rcv_att", "blk", "srv_ace", "srv_err", "dig_ok", "ast"]:
			if int(row.get(ak, 0)) > 0:
				played = true
				break
		if not played:
			continue
		var bonus: Array = ["match_win" if won else "match_loss"]
		bonus.append_array(extra_bonus)
		if pid == mvp_id:
			bonus.append("mvp_match")
		var p: Dictionary = players[pid] as Dictionary
		var calc: Dictionary = GrowthSystem.calc_match_xp(p, row, bonus, true)
		var applied: Dictionary = GrowthSystem.apply_xp(p, int(calc.get("final_xp", 0)))
		players[pid] = p
		var gr: Dictionary = GrowthSystem.ensure_growth(p)
		report.append({
			"id": pid, "name": str(p.get("name", pid)),
			"xp_gained": int(applied.get("gained", 0)),
			"levels_up": int(applied.get("levels_up", 0)),
			"stat_ups": applied.get("stat_ups", {}),
			"level": int(gr.get("level", 1)), "xp": int(gr.get("xp", 0)),
			"xp_per_level": GrowthSystem.XP_PER_LEVEL,
			"trend": str(gr.get("trend", "-")), "bonus_keys": bonus.duplicate()
		})
	return report


## AI 대 AI 헤드리스 경기 성장 적립 (정규리그 타 구단 + 플레이오프 AI 경기)
func _apply_growth_from_engine(h_players: Dictionary, a_players: Dictionary, eng: MatchEngine, home_won: bool) -> void:
	var best_pid: String = ""
	var best_score: float = -1.0
	for pid_var in eng.player_match_stats.keys():
		var r: Dictionary = eng.player_match_stats[pid_var] as Dictionary
		var sc: float = float(int(r.get("pts", 0))) + float(int(r.get("blk", 0)) + int(r.get("srv_ace", 0))) * 0.5
		if sc > best_score:
			best_score = sc
			best_pid = str(pid_var)
	var sigs: Dictionary = eng.get_growth_signals()
	for side in [[h_players, home_won, "home"], [a_players, not home_won, "away"]]:
		var players: Dictionary = side[0] as Dictionary
		var rows: Array = []
		for pid_var in players.keys():
			var row: Dictionary = (eng.player_match_stats.get(pid_var, {}) as Dictionary).duplicate()
			row["id"] = str(pid_var)
			rows.append(row)
		_apply_growth_rows(players, rows, bool(side[1]), best_pid, GrowthSystem.bonus_keys_from_signals(sigs.get(str(side[2]), {}) as Dictionary))


func _get_club_display_name(state: Dictionary, cid: String) -> String:
	if cid == "home":
		return str((state.get("club_status", {}) as Dictionary).get("club_name", "홈 구단"))
	var ai_clubs: Dictionary = (state.get("league_state", {}) as Dictionary).get("ai_clubs", {}) as Dictionary
	return str((ai_clubs.get(cid, {}) as Dictionary).get("name", cid))


func _sim_club_match_headless(state: Dictionary, h_id: String, a_id: String) -> Dictionary:
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var ai_clubs: Dictionary = (state.get("league_state", {}) as Dictionary).get("ai_clubs", {}) as Dictionary
	var h_data: Dictionary = _build_active_lineup(roster) if h_id == "home" else (ai_clubs.get(h_id, {}) as Dictionary)
	var a_data: Dictionary = _build_active_lineup(roster) if a_id == "home" else (ai_clubs.get(a_id, {}) as Dictionary)
	var h_players: Dictionary = (roster.get("players", {}) as Dictionary) if h_id == "home" else (h_data.get("players", {}) as Dictionary)
	var a_players: Dictionary = (roster.get("players", {}) as Dictionary) if a_id == "home" else (a_data.get("players", {}) as Dictionary)

	var combined_db: Dictionary = {}
	for k in h_players.keys():
		combined_db[k] = (h_players[k] as Dictionary).duplicate(true)
	for k in a_players.keys():
		combined_db[k] = (a_players[k] as Dictionary).duplicate(true)

	var eng: MatchEngine = MatchEngine.new()
	eng.setup_match(
		combined_db,
		h_data.get("starter_ids", []), str(h_data.get("libero_id", "")), h_data.get("bench_ids", []),
		a_data.get("starter_ids", []), str(a_data.get("libero_id", "")), a_data.get("bench_ids", []),
		"home"
	)
	var res: Dictionary = eng.simulate_full_match_headless()
	var hs: int = int(res.get("home_sets", 3))
	var as_val: int = int(res.get("away_sets", 1))
	_apply_growth_from_engine(h_players, a_players, eng, hs > as_val)
	return {"home_sets": hs, "away_sets": as_val, "winner_id": h_id if hs > as_val else a_id}


func init_playoff_bracket(state: Dictionary) -> Dictionary:
	var league: Dictionary = state.get("league_state", {}) as Dictionary
	_sort_standings(league)
	var standings: Array = league.get("standings", []) as Array
	var seeds: Array[String] = []
	for i in range(mini(4, standings.size())):
		seeds.append(str((standings[i] as Dictionary).get("club_id", "")))
	if seeds.size() < 4:
		return {}
	var po: Dictionary = {
		"seeds": seeds,
		"semi": {
			"round_key": "semi",
			"round_label": "준플레이오프 (3위 vs 4위)",
			"home_id": seeds[2],
			"away_id": seeds[3],
			"home_sets": 0,
			"away_sets": 0,
			"winner_id": "",
			"done": false
		},
		"po": {
			"round_key": "po",
			"round_label": "플레이오프 (2위 vs 준PO 승자)",
			"home_id": seeds[1],
			"away_id": "",
			"home_sets": 0,
			"away_sets": 0,
			"winner_id": "",
			"done": false
		},
		"final": {
			"round_key": "final",
			"round_label": "챔피언결정전 (1위 vs PO 승자)",
			"home_id": seeds[0],
			"away_id": "",
			"home_sets": 0,
			"away_sets": 0,
			"winner_id": "",
			"done": false
		},
		"champion_id": "",
		"finished": false
	}
	league["playoffs"] = po
	return advance_playoff_ai_until_player_or_done(state)


func _current_playoff_stage_key(po: Dictionary) -> String:
	for k in ["semi", "po", "final"]:
		var r: Dictionary = po.get(k, {}) as Dictionary
		if not r.is_empty() and not bool(r.get("done", false)):
			return k
	return ""


func _advance_bracket_after_round(state: Dictionary, po: Dictionary, r_key: String, win_id: String, hs: int, as_val: int) -> void:
	var league: Dictionary = state.get("league_state", {}) as Dictionary
	var round_d: Dictionary = po.get(r_key, {}) as Dictionary
	round_d["home_sets"] = hs
	round_d["away_sets"] = as_val
	round_d["winner_id"] = win_id
	round_d["done"] = true
	po[r_key] = round_d

	var hn: String = _get_club_display_name(state, str(round_d.get("home_id", "")))
	var an: String = _get_club_display_name(state, str(round_d.get("away_id", "")))
	var wn: String = _get_club_display_name(state, win_id)
	_append_news(state, "[포스트시즌] %s — %s (%d:%d) %s (%s 진출)" % [str(round_d.get("round_label", "")), hn, hs, as_val, an, wn])

	if r_key == "semi":
		var next_po: Dictionary = po.get("po", {}) as Dictionary
		next_po["away_id"] = win_id
		po["po"] = next_po
	elif r_key == "po":
		var next_fn: Dictionary = po.get("final", {}) as Dictionary
		next_fn["away_id"] = win_id
		po["final"] = next_fn
	elif r_key == "final":
		po["champion_id"] = win_id
		po["finished"] = true
	league["playoffs"] = po


func advance_playoff_ai_until_player_or_done(state: Dictionary) -> Dictionary:
	var league: Dictionary = state.get("league_state", {}) as Dictionary
	var po: Dictionary = league.get("playoffs", {}) as Dictionary
	if po.is_empty():
		return po
	while not bool(po.get("finished", false)):
		var rk: String = _current_playoff_stage_key(po)
		if rk == "":
			po["finished"] = true
			break
		var r: Dictionary = po.get(rk, {}) as Dictionary
		var hid: String = str(r.get("home_id", ""))
		var aid: String = str(r.get("away_id", ""))
		if hid == "" or aid == "":
			break
		if hid == "home" or aid == "home":
			break
		var sim_r: Dictionary = _sim_club_match_headless(state, hid, aid)
		_advance_bracket_after_round(state, po, rk, str(sim_r["winner_id"]), int(sim_r["home_sets"]), int(sim_r["away_sets"]))
	if bool(po.get("finished", false)):
		finalize_season_awards(state)
	return po


func get_active_playoff_player_match(state: Dictionary) -> Dictionary:
	var po: Dictionary = advance_playoff_ai_until_player_or_done(state)
	if po.is_empty() or bool(po.get("finished", false)):
		return {}
	var rk: String = _current_playoff_stage_key(po)
	if rk == "":
		return {}
	var r: Dictionary = po.get(rk, {}) as Dictionary
	var hid: String = str(r.get("home_id", ""))
	var aid: String = str(r.get("away_id", ""))
	if hid != "home" and aid != "home":
		return {}
	return {
		"round_key": rk,
		"round_label": str(r.get("round_label", "포스트시즌")),
		"home_id": hid,
		"away_id": aid,
		"opp_id": aid if hid == "home" else hid
	}


func record_playoff_player_result(state: Dictionary, player_won: bool, p_sets: int, o_sets: int) -> Dictionary:
	var league: Dictionary = state.get("league_state", {}) as Dictionary
	var po: Dictionary = league.get("playoffs", {}) as Dictionary
	var rk: String = _current_playoff_stage_key(po)
	if rk == "":
		return po
	var r: Dictionary = po.get(rk, {}) as Dictionary
	var hid: String = str(r.get("home_id", ""))
	var aid: String = str(r.get("away_id", ""))
	var win_id: String = "home" if player_won else (aid if hid == "home" else hid)
	var hs: int = p_sets if hid == "home" else o_sets
	var as_val: int = o_sets if hid == "home" else p_sets
	_advance_bracket_after_round(state, po, rk, win_id, hs, as_val)
	return advance_playoff_ai_until_player_or_done(state)


func resolve_remaining_playoffs(state: Dictionary) -> Dictionary:
	var league: Dictionary = state.get("league_state", {}) as Dictionary
	var po: Dictionary = league.get("playoffs", {}) as Dictionary
	if po.is_empty():
		init_playoff_bracket(state)
		po = league.get("playoffs", {}) as Dictionary
	while not bool(po.get("finished", false)):
		var rk: String = _current_playoff_stage_key(po)
		if rk == "":
			po["finished"] = true
			break
		var r: Dictionary = po.get(rk, {}) as Dictionary
		var hid: String = str(r.get("home_id", ""))
		var aid: String = str(r.get("away_id", ""))
		var sim_r: Dictionary = _sim_club_match_headless(state, hid, aid)
		_advance_bracket_after_round(state, po, rk, str(sim_r["winner_id"]), int(sim_r["home_sets"]), int(sim_r["away_sets"]))
	finalize_season_awards(state)
	return po


func _calc_player_ovr(p: Dictionary) -> float:
	return GrowthSystem.calc_ovr_float(p)


## 시즌 종료 보너스: 플레이오프 진출 구단 전원 playoff, 우승 구단 champion 추가.
## finalize_season_awards의 season_awards 중복 가드 안에서만 호출되어 1회만 지급된다.
## 노쇠는 start_next_season의 _apply_aging_to_roster가 이미 처리하므로 여기서 중복 적용하지 않는다.
func _apply_season_growth_bonus(state: Dictionary, po: Dictionary, champ_id: String) -> void:
	var league: Dictionary = state.get("league_state", {}) as Dictionary
	var ai_clubs: Dictionary = league.get("ai_clubs", {}) as Dictionary
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var seeds: Array = po.get("seeds", []) as Array
	var club_ids: Array = seeds.duplicate()
	if champ_id != "" and not club_ids.has(champ_id):
		club_ids.append(champ_id)
	for cid_var in club_ids:
		var cid: String = str(cid_var)
		var players: Dictionary = (roster.get("players", {}) as Dictionary) if cid == "home" else ((ai_clubs.get(cid, {}) as Dictionary).get("players", {}) as Dictionary)
		var bonus_keys: Array = ["playoff"]
		if cid == champ_id:
			bonus_keys.append("champion")
		var bonus_xp: int = 0
		for bk in bonus_keys:
			bonus_xp += int(GrowthSystem.BONUS_XP.get(str(bk), 0))
		for pid_var in players.keys():
			var p: Dictionary = players[pid_var] as Dictionary
			var scaled: int = roundi(float(bonus_xp) * GrowthSystem.age_multiplier(int(p.get("age", 24))) * GrowthSystem.potential_factor(p))
			GrowthSystem.apply_xp(p, scaled)
			players[pid_var] = p


func finalize_season_awards(state: Dictionary) -> Dictionary:
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var season_num: int = int(meta.get("season", 1))
	var league: Dictionary = state.get("league_state", {}) as Dictionary
	var existing: Dictionary = league.get("season_awards", {}) as Dictionary
	if not existing.is_empty() and int(existing.get("season", 0)) == season_num:
		meta["phase"] = "season_end"
		return existing

	_sort_standings(league)
	var standings: Array = league.get("standings", []) as Array
	var po: Dictionary = league.get("playoffs", {}) as Dictionary
	var reg_first: String = str((standings[0] as Dictionary).get("club_id", "home")) if not standings.is_empty() else "home"
	var champ_id: String = str(po.get("champion_id", reg_first))
	if champ_id == "":
		champ_id = reg_first
	var champ_name: String = _get_club_display_name(state, champ_id)

	var p_rank: int = standings.size()
	var p_wins: int = 0
	var p_losses: int = 0
	for idx in range(standings.size()):
		var row: Dictionary = standings[idx] as Dictionary
		if str(row.get("club_id", "")) == "home":
			p_rank = idx + 1
			p_wins = int(row.get("wins", 0))
			p_losses = int(row.get("losses", 0))
			break

	var narr: Dictionary = state.get("narrative_and_analytics", {}) as Dictionary
	var sstats: Dictionary = narr.get("season_player_stats", {}) as Dictionary
	var candidates: Array[Dictionary] = []

	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var h_players: Dictionary = roster.get("players", {}) as Dictionary
	var h_name: String = _get_club_display_name(state, "home")
	for pid_var in h_players.keys():
		var pid: String = str(pid_var)
		var pd: Dictionary = h_players[pid_var] as Dictionary
		var ovr: float = _calc_player_ovr(pd)
		var pos_h: String = str(pd.get("pos", "OH"))
		var ss: Dictionary = sstats.get(pid, {}) as Dictionary
		var def_mult: float = 2.65 if (pos_h == "OH" or pos_h == "OP") else (1.55 if pos_h == "MB" else (0.55 if pos_h == "S" else 0.0))
		var pts: int = int(ss.get("pts", roundi(ovr * def_mult)))
		var blk_v: int = int(ss.get("blk", roundi(float((pd.get("stats", {}) as Dictionary).get("blk", 65)) * 0.34)))
		var ace_v: int = int(ss.get("srv_ace", roundi(float((pd.get("stats", {}) as Dictionary).get("srv", 65)) * 0.26)))
		candidates.append({
			"id": pid,
			"name": str(pd.get("name", pid)),
			"pos": pos_h,
			"club_id": "home",
			"club_name": h_name,
			"ovr": roundi(ovr),
			"pts": pts,
			"blk": blk_v,
			"srv_ace": ace_v,
			"score": ovr + float(pts) * 0.35 + float(blk_v) * 0.8 + float(ace_v) * 1.0,
			"player_data": pd.duplicate(true)
		})

	var ai_clubs: Dictionary = league.get("ai_clubs", {}) as Dictionary
	for cid_var in ai_clubs.keys():
		var cid: String = str(cid_var)
		var ac: Dictionary = ai_clubs[cid_var] as Dictionary
		var cname: String = str(ac.get("name", cid))
		var ap_dict: Dictionary = ac.get("players", {}) as Dictionary
		for pid_var in ap_dict.keys():
			var pid: String = str(pid_var)
			var pd: Dictionary = ap_dict[pid_var] as Dictionary
			var ovr: float = _calc_player_ovr(pd)
			var pos_a: String = str(pd.get("pos", "OH"))
			var pst: Dictionary = pd.get("stats", {}) as Dictionary
			var mult_a: float = 2.85 if (pos_a == "OH" or pos_a == "OP") else (1.65 if pos_a == "MB" else (0.55 if pos_a == "S" else 0.0))
			var pts: int = roundi(ovr * mult_a)
			var blk_v: int = roundi(float(pst.get("blk", 65)) * 0.36)
			var ace_v: int = roundi(float(pst.get("srv", 65)) * 0.28)
			candidates.append({
				"id": pid,
				"name": str(pd.get("name", pid)),
				"pos": pos_a,
				"club_id": cid,
				"club_name": cname,
				"ovr": roundi(ovr),
				"pts": pts,
				"blk": blk_v,
				"srv_ace": ace_v,
				"score": ovr + float(pts) * 0.35 + float(blk_v) * 0.8 + float(ace_v) * 1.0,
				"player_data": pd.duplicate(true)
			})

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("score", 0.0)) > float(b.get("score", 0.0))
	)

	var mvp: Dictionary = candidates[0] if not candidates.is_empty() else {}
	for c in candidates:
		if str(c.get("club_id", "")) == champ_id:
			mvp = c
			break

	var best7: Array[Dictionary] = []
	var used_ids: Dictionary = {}
	var slots_req: Array[String] = ["OH", "OH", "MB", "MB", "OP", "S", "L"]
	for req_pos in slots_req:
		var picked: Dictionary = {}
		for c in candidates:
			var cid_p: String = str(c.get("id", ""))
			if used_ids.has(cid_p):
				continue
			if str(c.get("pos", "")) == req_pos:
				picked = c
				break
		if picked.is_empty():
			for c in candidates:
				var cid_p: String = str(c.get("id", ""))
				if not used_ids.has(cid_p):
					picked = c
					break
		if not picked.is_empty():
			used_ids[str(picked["id"])] = true
			best7.append(picked)

	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var goal: Dictionary = club.get("season_goal", _make_season_goal(str(meta.get("scenario_id", "rebuild_dynasty")), season_num)) as Dictionary
	var target_rank: int = int(goal.get("target_rank", 4))
	var bonus_funds: int = int(goal.get("bonus_funds", 1200))
	var goal_achieved: bool = (p_rank <= target_rank) or (champ_id == "home")
	if goal_achieved:
		club["funds"] = int(club.get("funds", 0)) + bonus_funds
		club["owner_trust"] = clampi(int(club.get("owner_trust", 75)) + 10, 0, 100)
	else:
		club["owner_trust"] = clampi(int(club.get("owner_trust", 75)) - 5, 0, 100)

	var awards: Dictionary = {
		"season": season_num,
		"champion_id": champ_id,
		"champion_name": champ_name,
		"player_won_championship": (champ_id == "home"),
		"player_rank": p_rank,
		"player_wins": p_wins,
		"player_losses": p_losses,
		"mvp": mvp,
		"best7": best7,
		"goal": goal,
		"goal_achieved": goal_achieved,
		"bonus_awarded": bonus_funds if goal_achieved else 0
	}
	league["season_awards"] = awards
	_apply_season_growth_bonus(state, po, champ_id)

	var hof: Array = narr.get("hall_of_fame", []) as Array
	hof.append({
		"season": season_num,
		"division": LeagueRosterDB.normalize_division(str(meta.get("league_division", "women"))),
		"champion_id": champ_id,
		"champion_name": champ_name,
		"player_club": h_name,
		"player_rank": p_rank,
		"player_record": "%d승 %d패" % [p_wins, p_losses],
		"mvp_name": str(mvp.get("name", "-")),
		"mvp_club": str(mvp.get("club_name", "-")),
		"goal_achieved": goal_achieved
	})
	narr["hall_of_fame"] = hof
	state["narrative_and_analytics"] = narr
	meta["phase"] = "season_end"
	_append_news(state, "[챔피언 결정] %s 시즌%d 통합 우승! MVP: %s (%s)" % [champ_name, season_num, str(mvp.get("name", "-")), str(mvp.get("club_name", "-"))])
	return awards


## 비시즌 핵심 이벤트 최대 3건 실행
func run_offseason_events(state: Dictionary, count: int = 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = _get_offseason_events()
	var results: Array[Dictionary] = []
	if pool.is_empty():
		return results
	pool.shuffle()
	var take_n: int = mini(count, pool.size())
	for i in range(take_n):
		var evt: Dictionary = pool[i]
		var res: Dictionary = apply_event_choice(state, evt, 0)
		results.append(res)
	return results


## 에이징 커브 반영 후 다음 시즌(Season + 1) 개막 초기화
func start_next_season(state: Dictionary) -> Dictionary:
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var league: Dictionary = state.get("league_state", {}) as Dictionary

	_apply_aging_to_roster(roster)
	var ai_clubs: Dictionary = league.get("ai_clubs", {}) as Dictionary
	for cid_var in ai_clubs.keys():
		_apply_aging_to_roster(ai_clubs[cid_var] as Dictionary)

	# 자유신분(FA) 풀 에이징 및 자연 은퇴 제어 (2시즌 연속 무소속 + 34세 이상만 은퇴 -> 명예의 전당 기록)
	_process_free_agent_aging_and_retirement(state, league, int(meta.get("season", 1)))

	var next_season: int = int(meta.get("season", 1)) + 1
	meta["season"] = next_season
	meta["week"] = 1
	meta["ux_step"] = 4
	meta["phase"] = "regular"
	meta["events_triggered_this_season"] = 0
	meta["events_triggered_this_week"] = 0

	var club_ids: Array[String] = []
	var new_standings: Array[Dictionary] = []
	var ai_clubs_ref: Dictionary = league.get("ai_clubs", {}) as Dictionary
	var clubs_list: Array[Dictionary] = _get_clubs_list()
	var player_club_name: String = str((state.get("club_status", {}) as Dictionary).get("club_name", "와일드카드 VC"))
	for c_dict in clubs_list:
		var cid: String = str(c_dict.get("id", ""))
		var ai_entry: Dictionary = ai_clubs_ref.get(cid, {}) as Dictionary
		var cname: String = player_club_name if cid == "home" else str(ai_entry.get("name", c_dict.get("name", cid)))
		club_ids.append(cid)
		new_standings.append({
			"club_id": cid,
			"name": cname,
			"wins": 0,
			"losses": 0,
			"sets_won": 0,
			"sets_lost": 0,
			"points": 0
		})

	league["standings"] = new_standings
	league["schedule"] = generate_round_robin_schedule(club_ids)
	league["playoffs"] = {}
	league["season_awards"] = {}
	var narr: Dictionary = state.get("narrative_and_analytics", {}) as Dictionary
	narr["season_player_stats"] = {}
	narr["growth_applied_matches"] = {}
	state["narrative_and_analytics"] = narr
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	club["season_goal"] = _make_season_goal(str(meta.get("scenario_id", "rebuild_dynasty")), next_season)
	return {"season": next_season, "week": 1}


func _apply_aging_to_roster(roster: Dictionary) -> void:
	var players: Dictionary = roster.get("players", {}) as Dictionary
	for pid_var in players.keys():
		var p: Dictionary = players[pid_var] as Dictionary
		var next_age: int = int(p.get("age", 24)) + 1
		p["age"] = next_age
		p["unavailable_matches"] = 0
		p["stamina"] = 100.0
		if next_age >= 30:
			var st: Dictionary = p.get("stats", {}) as Dictionary
			for phys_key in ["jmp", "spd", "sta"]:
				st[phys_key] = maxi(40, int(st.get(phys_key, 70)) - 2)
		# 노쇠는 위 기존 에이징이 담당. 성장 추세 화살표만 새 나이 기준으로 갱신한다.
		var gr: Dictionary = GrowthSystem.ensure_growth(p)
		gr["trend"] = GrowthSystem.trend_arrow(p)
		p["growth"] = gr
		players[pid_var] = p


## 자유신분(FA) 풀 에이징 및 자연 은퇴 제어:
## 2시즌 연속 무소속 + 34세 이상인 경우에만 은퇴(명예의 전당 은퇴 목록 이동) 처리
func _process_free_agent_aging_and_retirement(state: Dictionary, league: Dictionary, finished_season: int) -> void:
	var fa_free: Array = league.get("fa_free_pool", []) as Array
	if fa_free.is_empty():
		return
	var narr: Dictionary = state.get("narrative_and_analytics", {}) as Dictionary
	var retired_hof: Array = narr.get("retired_hall_of_fame", []) as Array
	var survivors: Array = []
	for p_var in fa_free:
		if typeof(p_var) != TYPE_DICTIONARY:
			continue
		var p: Dictionary = (p_var as Dictionary).duplicate(true)
		var next_age: int = int(p.get("age", 24)) + 1
		var idle_seasons: int = int(p.get("free_agent_seasons", 0)) + 1
		p["age"] = next_age
		p["free_agent_seasons"] = idle_seasons
		p["unavailable_matches"] = 0
		p["stamina"] = 100.0
		if next_age >= 30:
			var st: Dictionary = p.get("stats", {}) as Dictionary
			for phys_key in ["jmp", "spd", "sta"]:
				st[phys_key] = maxi(40, int(st.get(phys_key, 70)) - 2)
		if idle_seasons >= 2 and next_age >= 34:
			retired_hof.append({
				"id": str(p.get("id", "")),
				"name": str(p.get("name", "")),
				"pos": str(p.get("pos", "OH")),
				"age": next_age,
				"season_retired": finished_season,
				"released_from": str(p.get("released_from", "FA")),
				"ovr": roundi(_calc_player_ovr(p))
			})
			_append_news(state, "[은퇴 공시] 자유신분 %s(%s·%d세), 현역 은퇴 (전당 등재)" % [str(p.get("name", "")), str(p.get("pos", "OH")), next_age])
		else:
			survivors.append(p)
	league["fa_free_pool"] = survivors
	narr["retired_hall_of_fame"] = retired_hof
	state["narrative_and_analytics"] = narr


func _build_active_lineup(roster: Dictionary) -> Dictionary:
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var starters: Array = (roster.get("starter_ids", []) as Array).duplicate()
	var libero_id: String = str(roster.get("libero_id", ""))
	var bench: Array = (roster.get("bench_ids", []) as Array).duplicate()

	var healthy_bench: Array[String] = []
	for b_var in bench:
		var bid: String = str(b_var)
		if int((players.get(bid, {}) as Dictionary).get("unavailable_matches", 0)) <= 0:
			healthy_bench.append(bid)

	for i in range(starters.size()):
		var sid: String = str(starters[i])
		if int((players.get(sid, {}) as Dictionary).get("unavailable_matches", 0)) > 0 and not healthy_bench.is_empty():
			var rep_id: String = str(healthy_bench.pop_front())
			starters[i] = rep_id
			bench.erase(rep_id)
			bench.append(sid)

	if libero_id != "" and int((players.get(libero_id, {}) as Dictionary).get("unavailable_matches", 0)) > 0:
		libero_id = ""

	return {
		"starter_ids": starters,
		"libero_id": libero_id,
		"bench_ids": bench
	}


func _apply_match_to_standings(league: Dictionary, h_id: String, a_id: String, h_sets: int, a_sets: int) -> void:
	var standings: Array = league.get("standings", []) as Array
	var h_won: bool = h_sets > a_sets
	var h_pts: int = 0
	var a_pts: int = 0
	if h_won:
		h_pts = 3 if a_sets <= 1 else 2
		a_pts = 1 if a_sets == 2 else 0
	else:
		a_pts = 3 if h_sets <= 1 else 2
		h_pts = 1 if h_sets == 2 else 0

	for row_var in standings:
		var row: Dictionary = row_var as Dictionary
		var cid: String = str(row.get("club_id", ""))
		if cid == h_id:
			row["sets_won"] = int(row.get("sets_won", 0)) + h_sets
			row["sets_lost"] = int(row.get("sets_lost", 0)) + a_sets
			row["points"] = int(row.get("points", 0)) + h_pts
			if h_won:
				row["wins"] = int(row.get("wins", 0)) + 1
			else:
				row["losses"] = int(row.get("losses", 0)) + 1
		elif cid == a_id:
			row["sets_won"] = int(row.get("sets_won", 0)) + a_sets
			row["sets_lost"] = int(row.get("sets_lost", 0)) + h_sets
			row["points"] = int(row.get("points", 0)) + a_pts
			if not h_won:
				row["wins"] = int(row.get("wins", 0)) + 1
			else:
				row["losses"] = int(row.get("losses", 0)) + 1


func _sort_standings(league: Dictionary) -> void:
	var standings: Array = league.get("standings", []) as Array
	standings.sort_custom(func(a_var: Variant, b_var: Variant) -> bool:
		var a: Dictionary = a_var as Dictionary
		var b: Dictionary = b_var as Dictionary
		var ap: int = int(a.get("points", 0))
		var bp: int = int(b.get("points", 0))
		if ap != bp:
			return ap > bp
		var aw: int = int(a.get("wins", 0))
		var bw: int = int(b.get("wins", 0))
		if aw != bw:
			return aw > bw
		var a_ratio: float = float(a.get("sets_won", 0)) / float(maxi(1, int(a.get("sets_lost", 0))))
		var b_ratio: float = float(b.get("sets_won", 0)) / float(maxi(1, int(b.get("sets_lost", 0))))
		if not is_equal_approx(a_ratio, b_ratio):
			return a_ratio > b_ratio
		return int(a.get("sets_won", 0)) > int(b.get("sets_won", 0))
	)
	league["standings"] = standings


func _build_real_ai_club_roster(cid: String, club_data: Dictionary, club_ovr: int, division: String, used_names: Dictionary) -> Dictionary:
	var raw_players: Array = club_data.get("players", []) as Array
	var players: Dictionary = {}
	var built_list: Array[Dictionary] = []
	for i in range(raw_players.size()):
		var entry: Dictionary = raw_players[i] as Dictionary
		var pid: String = "%s_%d" % [cid, i + 1]
		var grade: String = str(entry.get("grade", "B"))
		var g_ovr: int = LeagueRosterDB.grade_to_base_ovr(grade)
		var eff_ovr: int = clampi(roundi(float(club_ovr) * 0.45 + float(g_ovr) * 0.55), 64, 84)
		var built: Dictionary = LeagueRosterDB.build_player_from_entry(pid, i + 1, entry, division, eff_ovr)
		players[pid] = built
		used_names[str(built.get("name", ""))] = true
		built_list.append(built)

	# 코트 포지션 슬롯 [S, OP, MB, OH, OH, MB] + 리베로 L 선정
	var desired: Array[String] = ["S", "OP", "MB", "OH", "OH", "MB"]
	var starter_ids: Array[String] = []
	var assigned: Dictionary = {}
	for req_pos in desired:
		var pick_id: String = ""
		for p in built_list:
			var p_id: String = str(p["id"])
			if not assigned.has(p_id) and str(p["pos"]) == req_pos:
				pick_id = p_id
				break
		if pick_id == "" and req_pos == "OP":
			for p in built_list:
				var p_id: String = str(p["id"])
				if not assigned.has(p_id) and str(p["pos"]) == "OH":
					pick_id = p_id
					break
		if pick_id == "":
			for p in built_list:
				var p_id: String = str(p["id"])
				if not assigned.has(p_id) and str(p["pos"]) != "L":
					pick_id = p_id
					break
		if pick_id != "":
			assigned[pick_id] = true
			starter_ids.append(pick_id)

	var libero_id: String = ""
	for p in built_list:
		var p_id: String = str(p["id"])
		if not assigned.has(p_id) and str(p["pos"]) == "L":
			libero_id = p_id
			assigned[p_id] = true
			break

	var bench_ids: Array[String] = []
	for p in built_list:
		var p_id: String = str(p["id"])
		if not assigned.has(p_id):
			bench_ids.append(p_id)

	return {
		"starter_ids": starter_ids,
		"libero_id": libero_id,
		"bench_ids": bench_ids,
		"players": players
	}


func _build_club_roster(prefix: String, base_ovr: int, avg_age: int, s_rookies: int, division: String = "women", used_names: Dictionary = {}) -> Dictionary:
	# 프로 배구 표준 14인 출전 엔트리: 주전 6 + 주전 리베로 1 + 벤치 7(S, OP, OHx2, MBx2, L)
	var specs: Array[Dictionary] = [
		{"key": "1", "num": 1, "pos": "S", "name": "세터", "traits": []},
		{"key": "4", "num": 4, "pos": "OP", "name": "아포짓", "traits": ["clutch_heart"]},
		{"key": "3", "num": 3, "pos": "MB", "name": "미들1", "traits": ["block_killer"]},
		{"key": "2", "num": 2, "pos": "OH", "name": "아웃사이드1", "traits": []},
		{"key": "5", "num": 5, "pos": "OH", "name": "아웃사이드2", "traits": ["glass_mental"]},
		{"key": "6", "num": 6, "pos": "MB", "name": "미들2", "traits": []},
		{"key": "L", "num": 10, "pos": "L", "name": "리베로", "traits": ["mood_maker"]},
		{"key": "BS", "num": 11, "pos": "S", "name": "백업세터", "traits": []},
		{"key": "BOP", "num": 14, "pos": "OP", "name": "백업아포짓", "traits": ["onepoint_server"]},
		{"key": "BOH", "num": 12, "pos": "OH", "name": "백업레프트1", "traits": []},
		{"key": "BOH2", "num": 15, "pos": "OH", "name": "백업레프트2", "traits": []},
		{"key": "BMB1", "num": 16, "pos": "MB", "name": "백업미들1", "traits": ["block_killer"]},
		{"key": "BMB2", "num": 17, "pos": "MB", "name": "백업미들2", "traits": []},
		{"key": "BL", "num": 18, "pos": "L", "name": "백업리베로", "traits": ["mood_maker"]}
	]

	var home_pool: Array[Dictionary] = LeagueRosterDB.get_home_extra_pool(division)
	var used_home_idx: Dictionary = {}
	var players: Dictionary = {}
	var starter_ids: Array[String] = []
	var libero_id: String = ""
	var bench_ids: Array[String] = []
	var rookies_left: int = s_rookies

	for i in range(specs.size()):
		var sp: Dictionary = specs[i]
		var pid: String = "%s_%s" % [prefix, str(sp["key"])]
		var pos: String = str(sp["pos"])
		var pot: String = "B"
		var ovr: int = base_ovr - (3 if i >= 7 else 0)
		var arch: Dictionary = {}
		for hi in range(home_pool.size()):
			if not used_home_idx.has(hi) and str((home_pool[hi] as Dictionary).get("pos", "")) == pos:
				arch = (home_pool[hi] as Dictionary).duplicate(true)
				used_home_idx[hi] = true
				break
		if arch.is_empty():
			for hi in range(home_pool.size()):
				if not used_home_idx.has(hi):
					arch = (home_pool[hi] as Dictionary).duplicate(true)
					used_home_idx[hi] = true
					break

		var age: int = clampi(int(arch.get("age", avg_age + (i % 5) - 2)), 19, 34)
		if rookies_left > 0 and (pos == "OH" or pos == "OP") and i < 6:
			pot = "S"
			age = 19
			rookies_left -= 1
		elif i < 4:
			pot = "A"

		# 14인 엔트리 확장에 따른 주급 균형 유지 (벤치 자원은 합리적 백업 주급 적용)
		var wage: int = maxi(15, ovr - 45) if i < 7 else maxi(11, ovr - 54)
		var p_built: Dictionary = LeagueRosterDB.build_player_from_entry(pid, int(sp["num"]), arch, division, ovr, pot, wage)
		p_built["pos"] = pos
		p_built["age"] = age
		var sta_stat: float = float((p_built.get("stats", {}) as Dictionary).get("sta", 72))
		if i < 6 or i == 6:
			p_built["stamina"] = clampf(88.0 + (sta_stat - 65.0) * 0.25 + float(i % 4), 86.0, 98.0)
		else:
			p_built["stamina"] = clampf(97.0 + float(i % 4), 97.0, 100.0)
		used_names[str(p_built.get("name", ""))] = true
		players[pid] = p_built
		if i < 6:
			starter_ids.append(pid)
		elif i == 6:
			libero_id = pid
		else:
			bench_ids.append(pid)

	var reserves: Dictionary = {}
	var reserve_ids: Array[String] = []
	if prefix == "home":
		var res_specs: Array[Dictionary] = [
			{"pos": "S", "name": "고태현" if division == "men" else "고예은", "pot": "B", "ovr": 62, "age": 19, "bio": "2군에서 패스 정확도를 다듬는 세터 유망주"},
			{"pos": "OH", "name": "성시우" if division == "men" else "성시연", "pot": "A", "ovr": 63, "age": 18, "bio": "높은 성장 잠재력을 지닌 2군 날개 기대주"},
			{"pos": "OP", "name": "임도혁" if division == "men" else "임도희", "pot": "B", "ovr": 61, "age": 19, "bio": "백어택 파워를 키우고 있는 2군 아포짓"},
			{"pos": "MB", "name": "주현민" if division == "men" else "주하민", "pot": "C", "ovr": 60, "age": 20, "bio": "블로킹 타이밍을 연마 중인 2군 미들"},
			{"pos": "L", "name": "연지훈" if division == "men" else "연지아", "pot": "B", "ovr": 61, "age": 19, "bio": "디그 반응 속도를 끌어올리는 2군 리베로"}
		]
		for r_i in range(res_specs.size()):
			var rs: Dictionary = res_specs[r_i]
			var rpos: String = str(rs["pos"])
			var rpid: String = "home_res_%d" % (r_i + 1)
			var rp: Dictionary = LeagueRosterDB.build_player_from_entry(rpid, 51 + r_i, rs, division, int(rs["ovr"]), str(rs["pot"]), 14)
			reserves[rpid] = rp
			reserve_ids.append(rpid)

	return {
		"starter_ids": starter_ids,
		"libero_id": libero_id,
		"bench_ids": bench_ids,
		"players": players,
		"reserve_ids": reserve_ids,
		"reserves": reserves
	}


func _make_player_dict(pid: String, num: int, pname: String, pos: String, age: int, pot: String, wage: int, ovr: int, p_traits: Array, archetype: Dictionary = {}, division: String = "women") -> Dictionary:
	var st: Dictionary = {}
	for sk in STAT_KEYS:
		st[sk] = clampi(ovr + randi_range(-4, 4), 40, 95)

	if pos == "S":
		st["set"] = clampi(ovr + 10, 50, 96)
		st["vis"] = clampi(ovr + 8, 50, 95)
		st["blk"] = clampi(ovr - 12, 35, 85)
	elif pos == "MB":
		st["blk"] = clampi(ovr + 10, 50, 96)
		st["jmp"] = clampi(ovr + 7, 50, 95)
		st["rcv"] = clampi(ovr - 16, 35, 80)
	elif pos == "OP":
		st["pwr"] = clampi(ovr + 11, 50, 96)
		st["srv"] = clampi(ovr + 7, 50, 95)
		st["rcv"] = clampi(ovr - 12, 35, 82)
	elif pos == "OH":
		st["pwr"] = clampi(ovr + 5, 45, 95)
		st["rcv"] = clampi(ovr + 4, 45, 95)
		st["tec"] = clampi(ovr + 5, 45, 95)
	elif pos == "L":
		st["rcv"] = clampi(ovr + 13, 55, 96)
		st["dig"] = clampi(ovr + 14, 55, 96)
		st["spd"] = clampi(ovr + 10, 55, 95)
		st["pwr"] = 40
		st["blk"] = 30
		st["srv"] = 40

	if not archetype.is_empty():
		st = LeagueRosterDB.apply_archetype_to_stats(st, archetype)

	var merged_traits: Array[String] = []
	for t_v in p_traits:
		var ts: String = str(t_v)
		if ts != "" and not merged_traits.has(ts):
			merged_traits.append(ts)
	if not archetype.is_empty():
		for at_v in (archetype.get("traits", []) as Array):
			var ats: String = str(at_v)
			if ats != "" and not merged_traits.has(ats):
				merged_traits.append(ats)

	var hair_idx: int = int(archetype.get("hair", 0))
	if hair_idx <= 0:
		hair_idx = LeagueRosterDB.get_default_hair(division, num)

	return {
		"id": pid,
		"num": num,
		"name": pname,
		"nickname": str(archetype.get("nickname", "")),
		"division": LeagueRosterDB.normalize_division(division),
		"initial_ovr": ovr,
		"pos": pos,
		"age": age,
		"potential": pot,
		"wage": wage,
		"stamina": 100.0,
		"shake_gauge": 0,
		"unavailable_matches": 0,
		"clutch_plays_accum": 0,
		"traits": merged_traits,
		"stats": st,
		"appearance": {"body": "avg", "hair": hair_idx, "skin": (num % 3), "hair_color": (num % 5), "accessory": 0}
	}


func _pick_target_player_id(roster: Dictionary, target_pos: String) -> String:
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var starters: Array = roster.get("starter_ids", []) as Array
	if target_pos != "":
		for sid_var in starters:
			var sid: String = str(sid_var)
			if str((players.get(sid, {}) as Dictionary).get("pos", "")) == target_pos:
				return sid
	for sid_var in starters:
		var sid: String = str(sid_var)
		if int((players.get(sid, {}) as Dictionary).get("unavailable_matches", 0)) <= 0:
			return sid
	for pid_var in players.keys():
		return str(pid_var)
	return ""


func _get_potential_cap(pot: String) -> int:
	if pot == "S":
		return 95
	if pot == "A":
		return 88
	if pot == "B":
		return 82
	return 76


func _append_news(state: Dictionary, headline: String) -> void:
	if headline == "":
		return
	var narr: Dictionary = state.get("narrative_and_analytics", {}) as Dictionary
	var feed: Array = narr.get("recent_news_feed", []) as Array
	feed.push_front(headline)
	if feed.size() > 30:
		feed.resize(30)
	narr["recent_news_feed"] = feed
	state["narrative_and_analytics"] = narr


func _get_const(key: String, default_val: Variant) -> Variant:
	var dm: Object = _get_dm()
	if dm != null and dm.has_method("get_const"):
		return dm.call("get_const", key, default_val)
	return default_val


func _get_scenario(scenario_id: String) -> Dictionary:
	var dm: Object = _get_dm()
	if dm != null and dm.has_method("get_scenario"):
		return dm.call("get_scenario", scenario_id) as Dictionary
	return {}


func _get_clubs_list() -> Array[Dictionary]:
	var dm: Object = _get_dm()
	if dm != null and dm.has_method("get_clubs"):
		return dm.call("get_clubs") as Array[Dictionary]
	return []


func _get_event_pool(ux_step: int) -> Array[Dictionary]:
	var dm: Object = _get_dm()
	if dm != null and dm.has_method("get_event_pool"):
		return dm.call("get_event_pool", ux_step) as Array[Dictionary]
	return []


func _get_offseason_events() -> Array[Dictionary]:
	var dm: Object = _get_dm()
	if dm != null and dm.has_method("get_offseason_events"):
		return dm.call("get_offseason_events") as Array[Dictionary]
	return []


func _get_news_template(key: String, default_tpl: String) -> String:
	var dm: Object = _get_dm()
	if dm != null and dm.has_method("get_news_template"):
		return str(dm.call("get_news_template", key, default_tpl))
	return default_tpl
