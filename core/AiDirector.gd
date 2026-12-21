class_name AiDirector
extends RefCounted

## FA 영입·방출, 코치 4슬롯 관리, 신인 트라이아웃(스카우팅 조사권 5회) 및
## AI 구단 ±15% 스카우팅 오차 난수 기반 역순 신인 드래프트를 담당하는 순수 로직 클래스 (UI 참조 금지)

const DEFAULT_SCOUTING_TICKETS: int = 5
const AI_FOG_NOISE_LIMIT: float = 0.15
const MIN_ROSTER_SIZE: int = 7
const VALID_COACH_ROLES: Array[String] = ["head", "offense", "defense", "fitness"]

const FA_NAMES: Array[String] = [
	"한승우", "강도현", "김태완", "박서진", "이준표", "최동훈", "정지우", "송재현",
	"유승민", "장원준", "조성환", "백현준", "오태석", "권민호", "남지훈", "신동민"
]
const ROOKIE_NAMES: Array[String] = [
	"서주원", "이서진", "박시우", "김도현", "최예준", "정하준", "강은우", "윤지호",
	"한수현", "조유준", "백민우", "장선우", "오건희", "신재훈", "권태윤", "유도영",
	"문지성", "배현우", "노민재", "차현준", "황도윤", "안시우", "허민성", "도현우"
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


## FA 이적시장 후보 생성
func generate_fa_pool(season: int, count: int = 8, league_division: String = "women", exclude_names: Dictionary = {}) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	var positions: Array[String] = ["OH", "OP", "MB", "S", "L"]
	var pots: Array[String] = ["A", "B", "B", "C", "A", "B", "C", "S"]
	var used_names: Dictionary = exclude_names.duplicate()
	var div: String = LeagueRosterDB.normalize_division(league_division)
	var fa_entries: Array[Dictionary] = LeagueRosterDB.get_fa_candidate_entries(div)
	for i in range(count):
		var pot: String = pots[i % pots.size()]
		var req_pos: String = positions[i % positions.size()]
		var arch: Dictionary = {}
		var start_idx: int = absi(season * 7 + i * 5) % maxi(1, fa_entries.size())
		for off in range(fa_entries.size()):
			var cand: Dictionary = fa_entries[(start_idx + off) % fa_entries.size()]
			var cname: String = str(cand.get("name", ""))
			if not used_names.has(cname) and str(cand.get("pos", "")) == req_pos:
				arch = cand
				used_names[cname] = true
				break
		if arch.is_empty() and not fa_entries.is_empty():
			for off2 in range(fa_entries.size()):
				var cand2: Dictionary = fa_entries[(start_idx + off2) % fa_entries.size()]
				var cn2: String = str(cand2.get("name", ""))
				if not used_names.has(cn2):
					arch = cand2
					used_names[cn2] = true
					break
		if arch.is_empty() and not fa_entries.is_empty():
			arch = fa_entries[start_idx]

		var pos: String = str(arch.get("pos", req_pos))
		var base: int = 70
		var fee: int = 400
		var wage: int = 25
		var age: int = int(arch.get("age", randi_range(22, 31)))
		var req_trust: int = 0
		if pot == "S":
			base = randi_range(62, 65)
			fee = randi_range(1600, 1900)
			wage = 35
			age = mini(age, 21)
			req_trust = 80
		elif pot == "A":
			base = randi_range(74, 76)
			fee = randi_range(650, 850)
			wage = maxi(24, base - 45)
		elif pot == "B":
			base = randi_range(72, 74)
			fee = randi_range(450, 620)
			wage = maxi(20, base - 48)
		else:
			base = randi_range(66, 70)
			fee = randi_range(260, 400)
			wage = maxi(16, base - 50)
		var pid: String = "fa_s%d_%d" % [season, i + 1]
		var player: Dictionary = LeagueRosterDB.build_player_from_entry(pid, 30 + i, arch, div, base, pot, wage)
		player["pos"] = pos
		player["age"] = age
		player["signing_fee"] = fee
		player["req_owner_trust"] = req_trust
		pool.append(player)
	return pool


## FA 선수 영입 (구단주 긴급 지원 패널티 및 자금 확인)
func sign_fa_player(state: Dictionary, fa_player: Dictionary) -> Dictionary:
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var ban_weeks: int = int(club.get("fa_ban_weeks_left", 0))
	if ban_weeks > 0:
		return {"ok": false, "message": "구단주 긴급 지원 패널티로 FA 신규 영입이 %d주간 제한되어 있습니다." % ban_weeks}

	var req_trust: int = int(fa_player.get("req_owner_trust", 0))
	var cur_trust: int = int(club.get("owner_trust", 75))
	if req_trust > 0 and cur_trust < req_trust:
		return {"ok": false, "message": "구단 신뢰도(명성) %d 이상 필요합니다. (현재: %d)" % [req_trust, cur_trust]}

	var fee: int = int(fa_player.get("signing_fee", 300))
	var funds: int = int(club.get("funds", 0))
	if funds < fee:
		return {"ok": false, "message": "구단 자금이 부족합니다. (필요: %d만 원, 보유: %d만 원)" % [fee, funds]}

	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var bench: Array = roster.get("bench_ids", []) as Array

	var pid: String = str(fa_player.get("id", "fa_signed_%d" % (players.size() + 1)))
	var clean_player: Dictionary = fa_player.duplicate(true)
	clean_player.erase("signing_fee")
	clean_player.erase("req_owner_trust")
	clean_player.erase("free_agent_seasons")
	clean_player.erase("released_from")
	clean_player["id"] = pid

	# league_state.fa_free_pool 에 있던 자유신분 선수라면 영입 시 제거
	var league_s: Dictionary = state.get("league_state", {}) as Dictionary
	var fa_free_s: Array = league_s.get("fa_free_pool", []) as Array
	for idx in range(fa_free_s.size() - 1, -1, -1):
		if typeof(fa_free_s[idx]) == TYPE_DICTIONARY and str((fa_free_s[idx] as Dictionary).get("id", "")) == pid:
			fa_free_s.remove_at(idx)
	league_s["fa_free_pool"] = fa_free_s
	state["league_state"] = league_s

	club["funds"] = funds - fee
	players[pid] = clean_player
	bench.append(pid)
	roster["bench_ids"] = bench

	var tpl: String = _get_news_template("fa_sign", "[FA 영입] {team_name}, {player_name}({pos}) 영입")
	_append_news(state, tpl.format({
		"team_name": str(club.get("club_name", "와일드카드 VC")),
		"player_name": str(clean_player.get("name", pid)),
		"pos": str(clean_player.get("pos", "OH"))
	}))

	return {"ok": true, "player_id": pid, "funds_after": int(club["funds"])}


## 선수 방출 (최소 로스터 7인 소프트락 방어)
func release_player(state: Dictionary, player_id: String) -> Dictionary:
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	if not players.has(player_id):
		return {"ok": false, "message": "존재하지 않는 선수입니다."}

	if players.size() <= MIN_ROSTER_SIZE:
		return {"ok": false, "message": "최소 로스터(%d명) 미만으로 선수를 방출할 수 없습니다." % MIN_ROSTER_SIZE}

	var starters: Array = roster.get("starter_ids", []) as Array
	var bench: Array = roster.get("bench_ids", []) as Array
	var libero_id: String = str(roster.get("libero_id", ""))

	if player_id == libero_id:
		var backup_lib: String = ""
		for bid_var in bench:
			var bid: String = str(bid_var)
			if str((players.get(bid, {}) as Dictionary).get("pos", "")) == "L":
				backup_lib = bid
				break
		if backup_lib == "":
			return {"ok": false, "message": "대체 리베로 없이 주전 리베로를 방출할 수 없습니다."}
		bench.erase(backup_lib)
		roster["libero_id"] = backup_lib
	elif starters.has(player_id):
		if bench.is_empty():
			return {"ok": false, "message": "대체 가능한 벤치 선수가 없습니다."}
		var s_idx: int = starters.find(player_id)
		var sub_id: String = str(bench.pop_front())
		starters[s_idx] = sub_id
		roster["starter_ids"] = starters
		roster["bench_ids"] = bench
	else:
		bench.erase(player_id)
		roster["bench_ids"] = bench

	var released_player: Dictionary = (players[player_id] as Dictionary).duplicate(true)
	var pname: String = str(released_player.get("name", player_id))
	players.erase(player_id)
	# 방출 선수는 삭제하지 않고 자유신분(FA) 풀에 65% 할인 몸값으로 유지
	_move_player_to_free_agent_pool(state, released_player, str(club.get("club_name", "와일드카드 VC")))

	var tpl: String = _get_news_template("fa_release", "[방출 공시] {team_name}, {player_name} 방출")
	_append_news(state, tpl.format({
		"team_name": str(club.get("club_name", "와일드카드 VC")),
		"player_name": pname
	}))

	return {"ok": true, "released_id": player_id, "roster_count": players.size()}


## 방출/매각된 선수를 삭제하지 않고 자유신분(FA) 풀에 65% 할인 몸값으로 편입
func _move_player_to_free_agent_pool(state: Dictionary, p_data: Dictionary, from_club_name: String) -> void:
	if p_data.is_empty():
		return
	var league: Dictionary = state.get("league_state", {}) as Dictionary
	var fa_free: Array = league.get("fa_free_pool", []) as Array
	var pid: String = str(p_data.get("id", ""))
	if pid == "":
		return
	for existing_v in fa_free:
		if typeof(existing_v) == TYPE_DICTIONARY and str((existing_v as Dictionary).get("id", "")) == pid:
			return
	var orig_wage: int = maxi(10, int(p_data.get("wage", 20)))
	var orig_fee: int = int(p_data.get("signing_fee", estimate_sale_price(p_data)))
	p_data["wage"] = maxi(8, roundi(float(orig_wage) * 0.65))
	p_data["signing_fee"] = maxi(80, roundi(float(orig_fee) * 0.65))
	p_data["free_agent_seasons"] = 0
	p_data["released_from"] = from_club_name
	p_data["unavailable_matches"] = 0
	p_data["stamina"] = 100.0
	p_data["req_owner_trust"] = 0
	fa_free.append(p_data)
	league["fa_free_pool"] = fa_free
	state["league_state"] = league


## 2군 선수 1군 콜업 (승격)
func promote_from_reserve(state: Dictionary, player_id: String) -> Dictionary:
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var bench: Array = roster.get("bench_ids", []) as Array
	var reserves: Dictionary = roster.get("reserves", {}) as Dictionary
	var reserve_ids: Array = roster.get("reserve_ids", []) as Array
	if not reserves.has(player_id):
		return {"ok": false, "message": "2군 명단에 없는 선수입니다."}

	var rp: Dictionary = (reserves[player_id] as Dictionary).duplicate(true)
	reserves.erase(player_id)
	reserve_ids.erase(player_id)
	players[player_id] = rp
	bench.append(player_id)
	roster["reserves"] = reserves
	roster["reserve_ids"] = reserve_ids
	roster["bench_ids"] = bench

	var cname: String = str(club.get("club_name", "와일드카드 VC"))
	_append_news(state, "[1군 콜업] %s, 2군 %s(%s) 1군 승격" % [cname, str(rp.get("name", player_id)), str(rp.get("pos", "OH"))])
	return {"ok": true, "player_id": player_id, "player": rp}


## 1군 선수 2군 이동 (강등, 1군 최소 7인 유지)
func demote_to_reserve(state: Dictionary, player_id: String) -> Dictionary:
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	if not players.has(player_id):
		return {"ok": false, "message": "1군 로스터에 없는 선수입니다."}
	if players.size() <= MIN_ROSTER_SIZE:
		return {"ok": false, "message": "1군 최소 로스터(%d명) 미만으로 내릴 수 없습니다." % MIN_ROSTER_SIZE}

	var starters: Array = roster.get("starter_ids", []) as Array
	var bench: Array = roster.get("bench_ids", []) as Array
	var libero_id: String = str(roster.get("libero_id", ""))
	if player_id == libero_id:
		var backup_lib: String = ""
		for bid_var in bench:
			var bid: String = str(bid_var)
			if str((players.get(bid, {}) as Dictionary).get("pos", "")) == "L":
				backup_lib = bid
				break
		if backup_lib == "":
			return {"ok": false, "message": "대체 리베로 없이 주전 리베로를 2군으로 내릴 수 없습니다."}
		bench.erase(backup_lib)
		roster["libero_id"] = backup_lib
	elif starters.has(player_id):
		if bench.is_empty():
			return {"ok": false, "message": "대체 가능한 벤치 선수가 없습니다."}
		var s_idx: int = starters.find(player_id)
		var sub_id: String = str(bench.pop_front())
		starters[s_idx] = sub_id
		roster["starter_ids"] = starters
		roster["bench_ids"] = bench
	else:
		bench.erase(player_id)
		roster["bench_ids"] = bench

	var p_entry: Dictionary = (players[player_id] as Dictionary).duplicate(true)
	players.erase(player_id)
	if not roster.has("reserves"):
		roster["reserves"] = {}
	if not roster.has("reserve_ids"):
		roster["reserve_ids"] = []
	var reserves: Dictionary = roster["reserves"] as Dictionary
	var reserve_ids: Array = roster["reserve_ids"] as Array
	reserves[player_id] = p_entry
	reserve_ids.append(player_id)

	var cname: String = str(club.get("club_name", "와일드카드 VC"))
	_append_news(state, "[2군 말소] %s, %s(%s) 2군 이동" % [cname, str(p_entry.get("name", player_id)), str(p_entry.get("pos", "OH"))])
	return {"ok": true, "player_id": player_id, "roster_count": players.size()}


## 선수 이적 매각가 산출
func estimate_sale_price(p: Dictionary) -> int:
	var st: Dictionary = p.get("stats", {}) as Dictionary
	var keys: Array[String] = ["pwr", "rcv", "set", "blk", "srv", "dig", "spd"]
	var total: float = 0.0
	for sk in keys:
		total += float(st.get(sk, 65))
	var avg: float = total / float(keys.size())
	var pot: String = str(p.get("potential", "C"))
	var pot_bonus: int = 260 if pot == "S" else (140 if pot == "A" else (60 if pot == "B" else 0))
	var age: int = int(p.get("age", 24))
	var age_mod: int = 80 if age <= 22 else (-60 if age >= 30 else 0)
	return maxi(80, roundi((avg - 52.0) * 14.0) + pot_bonus + age_mod)


## 1군 또는 2군 선수 이적시장 매각 (자금 회수)
func sell_player(state: Dictionary, player_id: String, from_reserve: bool = false) -> Dictionary:
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var cname: String = str(club.get("club_name", "와일드카드 VC"))
	if from_reserve:
		var reserves: Dictionary = roster.get("reserves", {}) as Dictionary
		var reserve_ids: Array = roster.get("reserve_ids", []) as Array
		if not reserves.has(player_id):
			return {"ok": false, "message": "존재하지 않는 2군 선수입니다."}
		var rp: Dictionary = (reserves[player_id] as Dictionary).duplicate(true)
		var price: int = estimate_sale_price(rp)
		var pname: String = str(rp.get("name", player_id))
		reserves.erase(player_id)
		reserve_ids.erase(player_id)
		_move_player_to_free_agent_pool(state, rp, cname)
		club["funds"] = int(club.get("funds", 0)) + price
		_append_news(state, "[이적 매각] %s, 2군 %s 매각 (+%d만 원)" % [cname, pname, price])
		return {"ok": true, "price": price, "funds_after": int(club["funds"]), "player_name": pname}

	var players: Dictionary = roster.get("players", {}) as Dictionary
	if not players.has(player_id):
		return {"ok": false, "message": "존재하지 않는 1군 선수입니다."}
	var p: Dictionary = players[player_id] as Dictionary
	var price1: int = estimate_sale_price(p)
	var pname1: String = str(p.get("name", player_id))
	var rel_res: Dictionary = release_player(state, player_id)
	if not bool(rel_res.get("ok", false)):
		return rel_res
	club["funds"] = int(club.get("funds", 0)) + price1
	_append_news(state, "[이적 매각] %s, %s 매각 (+%d만 원)" % [cname, pname1, price1])
	return {"ok": true, "price": price1, "funds_after": int(club["funds"]), "player_name": pname1}


## 4인 코치 사단 고용 (2슬롯/4슬롯 제한 반영)
func hire_coach(state: Dictionary, role: String, coach_data: Dictionary, max_slots_override: int = -1) -> Dictionary:
	if not (role in VALID_COACH_ROLES):
		return {"ok": false, "message": "유효하지 않은 코치 역할: %s" % role}

	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var max_slots: int = max_slots_override if max_slots_override > 0 else int(club.get("max_coach_slots", 4))
	if max_slots <= 2 and (role == "defense" or role == "fitness"):
		return {"ok": false, "message": "기본 2슬롯 상태에서는 수석·공격 코치만 고용할 수 있습니다."}

	var fee: int = int(coach_data.get("signing_fee", 300))
	var funds: int = int(club.get("funds", 0))
	if funds < fee:
		return {"ok": false, "message": "코치 계약금이 부족합니다."}

	var coaches: Dictionary = club.get("coaches", {}) as Dictionary
	coaches[role] = coach_data.duplicate(true)
	club["coaches"] = coaches
	club["funds"] = funds - fee

	var unlock_pb: String = str(coach_data.get("unlock_playbook_id", ""))
	if unlock_pb != "":
		var unlocked: Array = club.get("unlocked_playbooks", []) as Array
		if not unlocked.has(unlock_pb):
			unlocked.append(unlock_pb)
			club["unlocked_playbooks"] = unlocked

	var tpl: String = _get_news_template("coach_hire", "[코칭스태프 보강] {team_name}, {grade}급 {role_name} '{coach_name}' 선임")
	_append_news(state, tpl.format({
		"team_name": str(club.get("club_name", "와일드카드 VC")),
		"grade": str(coach_data.get("grade", "B")),
		"role_name": _role_label(role),
		"coach_name": str(coach_data.get("name", "코치"))
	}))

	return {"ok": true, "role": role, "funds_after": int(club["funds"])}


func fire_coach(state: Dictionary, role: String) -> Dictionary:
	if not (role in VALID_COACH_ROLES):
		return {"ok": false, "message": "유효하지 않은 코치 역할: %s" % role}
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var coaches: Dictionary = club.get("coaches", {}) as Dictionary
	coaches[role] = null
	club["coaches"] = coaches
	return {"ok": true, "role": role}


## 비시즌 신인 트라이아웃 풀 생성 (전체 합본 명단 드래프트 풀 기반 · 기본 피지컬만 공개, 잠재력·특성은 비공개)
func generate_draft_class(season: int, count: int = 16, bonus_tickets: int = 0, league_division: String = "women") -> Dictionary:
	var prospects: Array[Dictionary] = []
	var div: String = LeagueRosterDB.normalize_division(league_division)
	var draft_entries: Array[Dictionary] = LeagueRosterDB.get_draft_pool(div)
	var actual_cnt: int = draft_entries.size() if (count <= 0 and not draft_entries.is_empty()) else (mini(count, draft_entries.size()) if not draft_entries.is_empty() else count)
	for i in range(actual_cnt):
		var arch: Dictionary = draft_entries[(i + (season - 1) * 3) % draft_entries.size()] if not draft_entries.is_empty() else {}
		var pot: String = str(arch.get("potential", "B"))
		var grade: String = str(arch.get("grade", "B"))
		var base_ovr: int = randi_range(66, 70)
		if pot == "S":
			base_ovr = randi_range(62, 65)
		elif grade == "A" or pot == "A":
			base_ovr = randi_range(73, 76)
		elif pot == "B":
			base_ovr = randi_range(70, 73)
		var pid: String = "rookie_s%d_%02d" % [season, i + 1]
		var p: Dictionary = LeagueRosterDB.build_player_from_entry(pid, 40 + i, arch, div, base_ovr, pot, 15)
		var st: Dictionary = p["stats"] as Dictionary
		var pub_avg: float = float(int(st["jmp"]) + int(st["spd"]) + int(st["sta"])) / 3.0
		p["public_stats"] = {
			"jmp": int(st["jmp"]),
			"spd": int(st["spd"]),
			"sta": int(st["sta"])
		}
		p["public_avg"] = pub_avg
		p["scouted"] = false
		p["drafted_by"] = ""
		prospects.append(p)

	return {
		"season": season,
		"scouting_tickets_left": DEFAULT_SCOUTING_TICKETS + maxi(0, bonus_tickets),
		"prospects": prospects,
		"pick_logs": []
	}


## 스카우팅 조사권 소모 (기본 5회 한도) — 잠재력과 숨겨진 고유 특성 해금
func scout_prospect(draft_state: Dictionary, prospect_id: String) -> Dictionary:
	var tickets: int = int(draft_state.get("scouting_tickets_left", 0))
	if tickets <= 0:
		return {"ok": false, "message": "스카우팅 조사권을 모두 소모했습니다."}

	var prospects: Array = draft_state.get("prospects", []) as Array
	for p_var in prospects:
		var p: Dictionary = p_var as Dictionary
		if str(p.get("id", "")) == prospect_id:
			if bool(p.get("scouted", false)):
				return {"ok": false, "message": "이미 정밀 스카우팅을 완료한 유망주입니다."}
			p["scouted"] = true
			draft_state["scouting_tickets_left"] = tickets - 1
			return {
				"ok": true,
				"prospect_id": prospect_id,
				"potential": str(p.get("potential", "C")),
				"traits": p.get("traits", []),
				"tickets_left": int(draft_state["scouting_tickets_left"])
			}

	return {"ok": false, "message": "유망주를 찾을 수 없습니다."}


## 정규리그 순위 역순(8위 -> 1위) 드래프트 지명 순서 반환
func get_reverse_draft_order(state: Dictionary) -> Array[String]:
	var league: Dictionary = state.get("league_state", {}) as Dictionary
	var standings: Array = league.get("standings", []) as Array
	var order: Array[String] = []
	for i in range(standings.size() - 1, -1, -1):
		var row: Dictionary = standings[i] as Dictionary
		order.append(str(row.get("club_id", "")))
	return order


## AI 공정 지명 공식: V_AI_pick = S_public_avg * (1 + epsilon_AI), epsilon_AI ~ U(-0.15, +0.15)
## 숨겨진 잠재력(potential)이나 특성(traits)은 절대 참조하지 않습니다.
func evaluate_ai_draft_pick(available_prospects: Array[Dictionary]) -> Dictionary:
	if available_prospects.is_empty():
		return {}

	var best_prospect: Dictionary = {}
	var best_pub: float = 0.0
	var best_noise: float = 0.0
	var best_score: float = -1.0

	for p in available_prospects:
		var pub_avg: float = float(p.get("public_avg", 60.0))
		var noise: float = randf_range(-AI_FOG_NOISE_LIMIT, AI_FOG_NOISE_LIMIT)
		var eval_score: float = pub_avg * (1.0 + noise)
		if eval_score > best_score:
			best_score = eval_score
			best_prospect = p
			best_pub = pub_avg
			best_noise = noise

	return {
		"prospect": best_prospect,
		"public_avg": best_pub,
		"noise": best_noise,
		"evaluated_score": best_score
	}


## 8개 구단 1라운드 역순 신인 드래프트 실행
func execute_rookie_draft(state: Dictionary, draft_state: Dictionary, player_pick_id: String = "") -> Dictionary:
	var order: Array[String] = get_reverse_draft_order(state)
	var prospects: Array = draft_state.get("prospects", []) as Array
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var league: Dictionary = state.get("league_state", {}) as Dictionary
	var ai_clubs: Dictionary = league.get("ai_clubs", {}) as Dictionary
	var pick_logs: Array = draft_state.get("pick_logs", []) as Array

	for pick_idx in range(order.size()):
		var cid: String = order[pick_idx]
		var available: Array[Dictionary] = []
		for p_var in prospects:
			var p: Dictionary = p_var as Dictionary
			if str(p.get("drafted_by", "")) == "":
				available.append(p)
		if available.is_empty():
			break

		var chosen: Dictionary = {}
		var used_pub: float = 0.0
		var used_noise: float = 0.0
		var used_score: float = 0.0

		if cid == "home":
			if player_pick_id != "":
				for av in available:
					if str(av.get("id", "")) == player_pick_id:
						chosen = av
						break
			if chosen.is_empty():
				# 플레이어 자동 지명 폴백: 스카우팅된 유망주 중 최고 잠재력 -> 공개 평균 순
				chosen = _pick_best_for_player(available)
			used_pub = float(chosen.get("public_avg", 60.0))
			used_score = used_pub
		else:
			var ai_eval: Dictionary = evaluate_ai_draft_pick(available)
			chosen = ai_eval.get("prospect", {}) as Dictionary
			used_pub = float(ai_eval.get("public_avg", 60.0))
			used_noise = float(ai_eval.get("noise", 0.0))
			used_score = float(ai_eval.get("evaluated_score", used_pub))

		if chosen.is_empty():
			continue

		chosen["drafted_by"] = cid
		var rookie_entry: Dictionary = chosen.duplicate(true)
		rookie_entry.erase("public_stats")
		rookie_entry.erase("public_avg")
		rookie_entry.erase("scouted")
		rookie_entry.erase("drafted_by")
		var rid: String = str(rookie_entry["id"])

		var team_name: String = ""
		if cid == "home":
			var roster: Dictionary = state.get("roster_management", {}) as Dictionary
			if not roster.has("reserves"):
				roster["reserves"] = {}
			if not roster.has("reserve_ids"):
				roster["reserve_ids"] = []
			(roster["reserves"] as Dictionary)[rid] = rookie_entry
			(roster["reserve_ids"] as Array).append(rid)
			team_name = str(club.get("club_name", "와일드카드 VC"))
		else:
			var ac: Dictionary = ai_clubs.get(cid, {}) as Dictionary
			if not ac.is_empty():
				(ac["players"] as Dictionary)[rid] = rookie_entry
				(ac["bench_ids"] as Array).append(rid)
				team_name = str(ac.get("name", cid))

		var log_row: Dictionary = {
			"pick_num": pick_idx + 1,
			"club_id": cid,
			"team_name": team_name,
			"prospect_id": rid,
			"pos": str(chosen.get("pos", "OH")),
			"public_avg": used_pub,
			"noise": used_noise,
			"evaluated_score": used_score,
			"hidden_potential": str(chosen.get("potential", "C"))
		}
		pick_logs.append(log_row)

		var tpl: String = _get_news_template("draft_pick", "[신인 드래프트] {team_name}, {pick_num}순위 {player_name}({pos}) 지명!")
		_append_news(state, tpl.format({
			"team_name": team_name,
			"pick_num": pick_idx + 1,
			"player_name": str(chosen.get("name", rid)),
			"pos": str(chosen.get("pos", "OH"))
		}))

	draft_state["pick_logs"] = pick_logs
	return {
		"ok": true,
		"order": order,
		"pick_logs": pick_logs
	}


func _pick_best_for_player(available: Array[Dictionary]) -> Dictionary:
	var best: Dictionary = available[0]
	var best_rank: float = -1.0
	var pot_bonus: Dictionary = {"S": 25.0, "A": 15.0, "B": 5.0, "C": 0.0}
	for p in available:
		var score: float = float(p.get("public_avg", 60.0))
		if bool(p.get("scouted", false)):
			score += float(pot_bonus.get(str(p.get("potential", "C")), 0.0))
		if score > best_rank:
			best_rank = score
			best = p
	return best


func _build_prospect_or_fa(pid: String, num: int, pname: String, pos: String, age: int, pot: String, wage: int, ovr: int, archetype: Dictionary = {}, division: String = "women") -> Dictionary:
	var st: Dictionary = {}
	for sk in SeasonSimulator.STAT_KEYS:
		st[sk] = clampi(ovr + randi_range(-6, 6), 40, 92)
	if pos == "S":
		st["set"] = clampi(ovr + 8, 50, 92)
		st["vis"] = clampi(ovr + 6, 50, 92)
	elif pos == "MB":
		st["blk"] = clampi(ovr + 8, 50, 92)
		st["jmp"] = clampi(ovr + 6, 50, 92)
	elif pos == "L":
		st["rcv"] = clampi(ovr + 10, 55, 92)
		st["dig"] = clampi(ovr + 10, 55, 92)
		st["pwr"] = 40
		st["blk"] = 30
		st["srv"] = 40

	if not archetype.is_empty():
		st = LeagueRosterDB.apply_archetype_to_stats(st, archetype)

	var p_traits: Array[String] = []
	if not archetype.is_empty():
		for at_v in (archetype.get("traits", []) as Array):
			var ats: String = str(at_v)
			if ats != "" and not p_traits.has(ats):
				p_traits.append(ats)
	if pot == "S" and randf() < 0.4 and not p_traits.has("glass_mental"):
		p_traits.append("glass_mental")
	elif p_traits.is_empty() and randf() < 0.25:
		p_traits.append("onepoint_server")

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
		"traits": p_traits,
		"stats": st,
		"appearance": {"body": "avg", "hair": hair_idx, "skin": (num % 3), "hair_color": (num % 5), "accessory": 0}
	}


func _role_label(role: String) -> String:
	if role == "head":
		return "수석코치"
	if role == "offense":
		return "공격 코치"
	if role == "defense":
		return "수비 코치"
	return "피지컬 코치"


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


func _get_news_template(key: String, default_tpl: String) -> String:
	var dm: Object = _get_dm()
	if dm != null and dm.has_method("get_news_template"):
		return str(dm.call("get_news_template", key, default_tpl))
	return default_tpl
