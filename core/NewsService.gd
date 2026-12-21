class_name NewsService
extends RefCounted

## 6장면 스포츠 신문·뉴스 자동 생성 및 아카이브 관리 순수 로직 클래스 (UI 참조 금지)
## 모든 기사는 실제 게임 상태(순위·연승/연패·박스스코어·성장·이적·결산)에서만 파생됩니다.

const ARCHIVE_LIMIT: int = 40

const PRESS_TONE_META: Dictionary = {
	"passionate": {"label": "열정적", "color": "#F9691A"},
	"calm": {"label": "침착함", "color": "#22B8CF"},
	"provocative": {"label": "도발적", "color": "#E04848"},
	"humble": {"label": "겸손함", "color": "#2FB36D"}
}

const BYLINES: Array[String] = [
	"박지훈 배구전문기자",
	"김서윤 스포츠부 기자",
	"이도현 현장취재기자"
]

const TPL_WEEKLY_TOP: Array[String] = [
	"{club}, 선두권 질주… '{opp}'전서 1위 굳히기 도전",
	"\"빈틈없는 전력\" {club} ({wins}승 {losses}패), {week}주차 빅매치 출격",
	"리그 정상 노리는 {club}, '{opp}' 넘고 독주 체제 열까",
	"팬심 달구는 {club} 상승세… {week}R 상대 '{opp}' 경계 경보",
	"우승 후보 {club}, 승점 {pts}점 확보 속 {week}주차 승부수"
]

const TPL_WEEKLY_MID: Array[String] = [
	"치열한 4강 PO 싸움… {club}, '{opp}'전 반드시 잡는다",
	"중위권 대혼전! {rank}위 {club}, {week}주차 반등 분수령",
	"\"{opp} 잡고 상위권 도약\" {club}, 전술 재정비 돌입",
	"봄배구 티켓 향해… {club}({wins}승 {losses}패), 1승이 절실한 {week}주차",
	"기세 탄 {club}, '{opp}' 원정/홈 일전서 승점 3점 정조준"
]

const TPL_WEEKLY_LOW: Array[String] = [
	"반전 노리는 {club}, {week}주차 '{opp}'전서 분위기 쇄신 선전포고",
	"\"포기는 없다\" {rank}위 {club}, 신예·벤치 총동원 반격 예고",
	"연패 탈출 걸린 한판… {club}, '{opp}' 상대로 첫 승·반등 노린다",
	"위기 속 빛난 투혼… {club}, 전열 가다듬고 {week}R 승부",
	"언더독의 반란 꿈꾼다! {club}, '{opp}' 약점 공략 특명"
]

const TPL_MATCH_WIN: Array[String] = [
	"{club}, {opp}에 {score} 완승… 주간 승점 챙기며 미소",
	"공수 밸런스 폭발! {club}, {opp} 제압({score})하고 1승 추가",
	"{mvp} 맹활약! {club}, 치열한 승부 끝 {opp} 꺾고 승전고",
	"\"준비된 전술 통했다\" {club}, {opp} 상대로 값진 {score} 승리",
	"코트 지배한 {club}, {opp} 추격 따돌리며 {score} 승부 마침표"
]

const TPL_MATCH_COMEBACK: Array[String] = [
	"[5세트 혈투] {club}, {opp} 상대로 풀세트 끝 극적 승리({score})!",
	"손에 땀을 쥔 명승부! {club}, {score} 대역전 드라마 완성",
	"끝날 때까지 끝나지 않았다… {club}, {mvp} 앞세워 {opp} 격침({score})",
	"배구 묘미 폭발한 {week}R! {club}, 5세트 집중력으로 {opp} 제압",
	"\"정신력으로 버텼다\" {club}, 혈전 끝 {opp} 넘어 승점 확보"
]

const TPL_MATCH_LOSS: Array[String] = [
	"아쉬운 패배… {club}, {opp}에 {score} 석패하며 다음 기회 기약",
	"고비 못 넘긴 {club}, {opp} 벽에 막혀 {score} 패",
	"{opp}의 화력에 밀린 {club}({score}), 리시브·범실 보완 숙제",
	"끝까지 맞섰으나… {club}, {opp}전 {score} 패배 속 개선점 확인",
	"\"{next_msg}\" {club}, {opp}전 패배 딛고 재정비 선언"
]

const TPL_TRANSFER_SIGN: Array[String] = [
	"[FA 속보] {club}, 즉시전력 [{pos}] {name}(OVR {ovr}) 전격 영입!",
	"{club}, 전력 보강 승부수… {name} 영입에 계약금 {amount}만 원 투자",
	"\"우승 퍼즐 맞췄다\" {club}, FA 시장서 {name}({pos}) 품에 안아",
	"스토브리그 달군 {club}, 베테랑/신예 {name} 합류로 스쿼드 강화",
	"구단 전폭 지원! {club}, {name} 영입 완료하며 새 전력 구상"
]

const TPL_TRANSFER_DRAFT: Array[String] = [
	"[드래프트 속보] {club}, 신인 [{pos}] {name}(잠재력 {pot}) 2군 지명!",
	"미래 에이스 확보! {club}, 트라이아웃서 {name} 호명",
	"\"육성 시스템 가동\" {club}, 차세대 재목 {name} 선택",
	"팬들이 반긴 픽… {club}, 신인 드래프트서 {name}({pos}) 낙점",
	"1년 뒤가 기대된다! {club}, 유망주 {name} 품으며 2군 강화"
]

const TPL_TRANSFER_SELL: Array[String] = [
	"[이적 속보] {club}, {name}({pos}) 트레이드·매각 (+{amount}만 원 확보)",
	"샐러리캡 숨통 튼 {club}, {name} 이적 성사하며 실탄 장전",
	"\"새 도전을 응원\" {name}, {club} 떠나 타 구단으로 새 둥지",
	"재정 건전화 택한 {club}, {name} 방출·매각 통해 +{amount}만 원 확보",
	"스쿼드 슬림화 단행… {club}, {name} 정리 후 추가 영입 채비"
]

const TPL_INTERVIEW_BREAKOUT: Array[String] = [
	"\"{name}\"의 도약: \"매일 100개씩 리시브·스파이크 가다듬은 결과\"",
	"급성장 {name}(OVR {ovr}), \"팬들 응원에 보답하는 주전 되겠다\"",
	"코치진 극찬한 {name}({pos}), \"팀 승리가 우선… 더 높은 타점 노려\"",
	"신예/핵심 {name} 인터뷰: \"훈련장에서 흘린 땀, 코트서 증명할 것\"",
	"\"{club}의 미래\" {name}, \"다가오는 {opp}전에서도 기세 이어가겠다\""
]

const TPL_LEAGUE_RACE: Array[String] = [
	"[리그 판도] 1위 {leader}({l_rec}) 선두 질주… 4강 커트라인 치열",
	"득점·블로킹 타이틀 경쟁 점화! 각 구단 에이스 자존심 대결",
	"봄배구 향방 안갯속… 상위 {top_c}개 팀 승점 차 불과 {gap}점",
	"{leader} 독주 막을 대항마는? 중위권 연쇄 맞대결 주목",
	"정규리그 종반 레이스, 세트득실 하나에 순위표 요동"
]


static func _pick_tpl(pool: Array[String], seed_val: int) -> String:
	if pool.is_empty():
		return ""
	return pool[posmod(seed_val, pool.size())]


static func _calc_ovr(p: Dictionary) -> int:
	return GrowthSystem.calc_ovr(p)


static func _club_display_name(state: Dictionary, cid: String) -> String:
	if cid == "home":
		return str((state.get("club_status", {}) as Dictionary).get("club_name", "홈 구단"))
	var ai_clubs: Dictionary = (state.get("league_state", {}) as Dictionary).get("ai_clubs", {}) as Dictionary
	return str((ai_clubs.get(cid, {}) as Dictionary).get("name", cid))


static func _sorted_standings_copy(state: Dictionary) -> Array[Dictionary]:
	var raw: Array = (state.get("league_state", {}) as Dictionary).get("standings", []) as Array
	var out: Array[Dictionary] = []
	for r_var in raw:
		if typeof(r_var) == TYPE_DICTIONARY:
			out.append((r_var as Dictionary).duplicate(true))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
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
	return out


static func _build_mini_standings(standings: Array[Dictionary]) -> Array[Dictionary]:
	var mini_st: Array[Dictionary] = []
	for i in range(mini(5, standings.size())):
		var sr: Dictionary = standings[i]
		mini_st.append({
			"rank": i + 1,
			"name": str(sr.get("name", "")),
			"wins": int(sr.get("wins", 0)),
			"losses": int(sr.get("losses", 0)),
			"points": int(sr.get("points", 0)),
			"is_home": str(sr.get("club_id", "")) == "home"
		})
	return mini_st


static func _find_player_rank_row(state: Dictionary) -> Dictionary:
	var standings: Array[Dictionary] = _sorted_standings_copy(state)
	for idx in range(standings.size()):
		var r: Dictionary = standings[idx]
		if str(r.get("club_id", "")) == "home":
			return {"rank": idx + 1, "row": r}
	return {"rank": 4, "row": {"wins": 0, "losses": 0, "points": 0}}


static func _find_next_opponent_name(state: Dictionary, week: int) -> String:
	var schedule: Array = (state.get("league_state", {}) as Dictionary).get("schedule", []) as Array
	for m_var in schedule:
		var m: Dictionary = m_var as Dictionary
		if int(m.get("round", 0)) == week:
			var hid: String = str(m.get("home_id", ""))
			var aid: String = str(m.get("away_id", ""))
			if hid == "home":
				return _club_display_name(state, aid)
			if aid == "home":
				return _club_display_name(state, hid)
	return "리그 라이벌"


## 장면 1(주간 신문) + 장면 4(선수 인터뷰) + 장면 5(리그 동향) 통합 발행
static func generate_weekly_issue(state: Dictionary) -> Dictionary:
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var season: int = int(meta.get("season", 1))
	var week: int = int(meta.get("week", 1))
	var issue_key: String = "s%d_w%d" % [season, week]

	var standings: Array[Dictionary] = _sorted_standings_copy(state)
	var opp_name: String = _find_next_opponent_name(state, week)
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var club_name: String = str(club.get("club_name", "와일드카드 VC"))

	var narr: Dictionary = state.get("narrative_and_analytics", {}) as Dictionary
	var last_p_quote: String = str(narr.get("last_press_quote", "")).strip_edges()
	var last_p_tone: String = str(narr.get("last_press_tone", "")).strip_edges()
	var last_p_tone_lbl: String = str(narr.get("last_press_tone_label", "")).strip_edges()
	var last_p_opp: String = str(narr.get("last_press_opp_name", "")).strip_edges()
	var last_p_season: int = int(narr.get("last_press_season", -1))
	var last_p_week: int = int(narr.get("last_press_week", -1))
	var has_recent_press: bool = (last_p_quote != "" and last_p_season == season and last_p_week >= week - 1 and last_p_week <= week)
	if has_recent_press and last_p_tone_lbl == "" and PRESS_TONE_META.has(last_p_tone):
		last_p_tone_lbl = str((PRESS_TONE_META[last_p_tone] as Dictionary).get("label", ""))

	var archive: Array = narr.get("newspaper_archive", []) as Array
	for item_var in archive:
		var item: Dictionary = item_var as Dictionary
		if str(item.get("archive_key", "")) == issue_key:
			# 최신 실제 순위표 & 다음 경기 정보 동기화
			item["mini_standings"] = _build_mini_standings(standings)
			item["next_match_preview"] = "다음 경기: %s vs %s (%d라운드)" % [club_name, opp_name, week]
			if has_recent_press:
				item["director_quote"] = last_p_quote
				item["director_tone"] = last_p_tone
				item["director_tone_label"] = last_p_tone_lbl
				item["director_quote_caption"] = "%s전 직후 감독 [%s] 발언" % [last_p_opp if last_p_opp != "" else "직전 경기", last_p_tone_lbl if last_p_tone_lbl != "" else "공식"]
				if not str(item.get("headline", "")).begins_with("[감독 발언]"):
					item["headline"] = _format_press_front_headline(club_name, last_p_quote, last_p_tone_lbl, str(item.get("headline", "")))
			narr["last_newspaper_key"] = issue_key
			state["narrative_and_analytics"] = narr
			return item

	var rank_info: Dictionary = _find_player_rank_row(state)
	var rank_v: int = int(rank_info["rank"])
	var p_row: Dictionary = rank_info["row"] as Dictionary
	var p_wins: int = int(p_row.get("wins", 0))
	var p_losses: int = int(p_row.get("losses", 0))
	var p_pts: int = int(p_row.get("points", 0))

	var lead_pool: Array[String] = TPL_WEEKLY_MID
	if rank_v <= 2:
		lead_pool = TPL_WEEKLY_TOP
	elif rank_v >= 6:
		lead_pool = TPL_WEEKLY_LOW
	var seed_base: int = season * 31 + week * 17 + p_wins * 7
	var headline: String = _pick_tpl(lead_pool, seed_base).format({
		"club": club_name, "opp": opp_name, "wins": p_wins, "losses": p_losses,
		"week": week, "rank": rank_v, "pts": p_pts
	})
	if has_recent_press:
		headline = _format_press_front_headline(club_name, last_p_quote, last_p_tone_lbl, headline)
	var lead_body: String = "시즌 %d · %d주차를 맞은 %s(현재 %d위 · %d승 %d패)이 %s과 맞대결을 앞두고 전력 점검에 나섰습니다.\n전력 분석실 히트맵과 코치진 맞춤 훈련 선택이 이번 라운드 승부처가 될 전망입니다." % [
		season, week, club_name, rank_v, p_wins, p_losses, opp_name
	]

	# 기사 1: 팀 동향
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var art_team: Dictionary = {
		"tag": "팀 동향",
		"title": "%s 주간 체크: 자금 %d만 원 · 신뢰도 %d" % [club_name, int(club.get("funds", 0)), int(club.get("owner_trust", 75))],
		"body": "가용 1군 선수 %d명이 다음 상대 %s전 출격 준비를 마쳤습니다." % [players.size(), opp_name]
	}

	# 기사 2: 장면 5 — 리그 동향 & 타이틀·PO 경우의 수
	var leader_name: String = str(standings[0].get("name", club_name)) if not standings.is_empty() else club_name
	var l_w: int = int(standings[0].get("wins", 0)) if not standings.is_empty() else 0
	var l_l: int = int(standings[0].get("losses", 0)) if not standings.is_empty() else 0
	var gap_pts: int = 0
	if standings.size() >= 4:
		gap_pts = maxi(0, int(standings[0].get("points", 0)) - int(standings[3].get("points", 0)))
	var po_note: String = ""
	if week >= 10:
		var fourth_pts: int = int(standings[3].get("points", 0)) if standings.size() >= 4 else 0
		var rem_games: int = maxi(0, SeasonSimulator.REGULAR_SEASON_WEEKS - week + 1)
		if rank_v <= 4:
			po_note = " 잔여 %d경기 중 승점 추가 시 4강 PO 자력 진출이 유력합니다." % rem_games
		else:
			po_note = " 4위(승점 %d점)와의 격차를 좁히기 위해 전승 레이스가 필요합니다." % fourth_pts
	var race_title: String = _pick_tpl(TPL_LEAGUE_RACE, seed_base + 3).format({
		"leader": leader_name, "l_rec": "%d승 %d패" % [l_w, l_l], "top_c": 4, "gap": gap_pts
	})
	var sstats: Dictionary = narr.get("season_player_stats", {}) as Dictionary
	var top_scorer_name: String = ""
	var top_pts: int = 0
	for pid_var in sstats.keys():
		var pts_v: int = int((sstats[pid_var] as Dictionary).get("pts", 0))
		if pts_v > top_pts:
			top_pts = pts_v
			top_scorer_name = str((players.get(pid_var, {}) as Dictionary).get("name", ""))
	var race_body: String = "현재 선두 %s(%d승 %d패)와 4위권 격차는 승점 %d점입니다.%s" % [leader_name, l_w, l_l, gap_pts, po_note]
	if top_scorer_name != "":
		race_body += " 우리 팀 최다 득점은 %s(누적 %d득점)입니다." % [top_scorer_name, top_pts]
	var art_league: Dictionary = {
		"tag": "리그 동향",
		"title": race_title,
		"body": race_body
	}

	# 기사 3: 장면 4 — 선수 스포트라이트 / 인터뷰 (주 1회 이하, 실제 로스터 기반)
	var star_p: Dictionary = _pick_spotlight_player(players)
	var art_interview: Dictionary = {}
	if not star_p.is_empty():
		var s_name: String = str(star_p.get("name", "선수"))
		var s_pos: String = str(star_p.get("pos", "OH"))
		var s_ovr: int = _calc_ovr(star_p)
		var it_title: String = _pick_tpl(TPL_INTERVIEW_BREAKOUT, seed_base + 5).format({
			"name": s_name, "pos": s_pos, "ovr": s_ovr, "club": club_name, "opp": opp_name
		})
		var init_ovr: int = int(star_p.get("initial_ovr", s_ovr))
		var ovr_gain: int = s_ovr - init_ovr
		var reason_tag: String = ("초기 OVR 대비 +%d 성장 돌파!" % ovr_gain) if (week > 1 and ovr_gain > 0 and ovr_gain <= 12) else ("만 %d세 영건의 패기!" % int(star_p.get("age", 21)))
		art_interview = {
			"tag": "선수 인터뷰",
			"title": it_title,
			"body": "[%s] %s (%s)가 다가오는 %s전을 앞두고 \"훈련에서 준비한 호흡을 코트 위에서 반드시 증명하겠다\"며 각오를 밝혔습니다." % [s_pos, s_name, reason_tag, opp_name]
		}

	var mini_st: Array[Dictionary] = _build_mini_standings(standings)

	var issue_no: int = maxi(1, (season - 1) * 16 + week)
	var byline: String = _pick_tpl(BYLINES, seed_base + 1)
	var photo_caption: String = (
		"▲ [%s] %s · %dR 출격 대기" % [str(star_p.get("pos", "OH")), str(star_p.get("name", "")), week]
		if not star_p.is_empty() else
		"▲ %s 선수단 · %dR 출격 준비" % [club_name, week]
	)

	var issue: Dictionary = {
		"archive_key": issue_key,
		"kind": "weekly",
		"season": season,
		"week": week,
		"issue_no": issue_no,
		"byline": byline,
		"club_name": club_name,
		"date_tag": "SEASON %d · WEEK %d" % [season, week],
		"badge": "S%d·W%d 주간호" % [season, week],
		"headline": headline,
		"lead_body": lead_body,
		"photo_player": star_p.duplicate(true) if not star_p.is_empty() else {},
		"photo_caption": photo_caption,
		"articles": [art_team, art_league] + ([art_interview] if not art_interview.is_empty() else []),
		"mini_standings": mini_st,
		"next_match_preview": "다음 경기: %s vs %s (%d라운드)" % [club_name, opp_name, week],
		"director_quote": last_p_quote if has_recent_press else "",
		"director_tone": last_p_tone if has_recent_press else "",
		"director_tone_label": last_p_tone_lbl if has_recent_press else "",
		"director_quote_caption": ("%s전 직후 감독 [%s] 발언" % [last_p_opp if last_p_opp != "" else "직전 경기", last_p_tone_lbl if last_p_tone_lbl != "" else "공식"]) if has_recent_press else ""
	}

	_archive_push(state, issue)
	narr = state.get("narrative_and_analytics", {}) as Dictionary
	narr["last_newspaper_key"] = issue_key
	state["narrative_and_analytics"] = narr
	return issue


static func _format_press_front_headline(club_name: String, quote: String, tone_label: String, fallback_hl: String) -> String:
	var q_trim: String = quote.strip_edges()
	if q_trim == "":
		return fallback_hl
	if q_trim.length() > 30:
		q_trim = q_trim.left(30) + "…"
	var tag: String = ("[%s] " % tone_label) if tone_label != "" else ""
	return "[감독 발언] %s%s \"%s\"" % [tag, club_name, q_trim]


static func get_press_tone_meta(tone_key: String) -> Dictionary:
	return (PRESS_TONE_META.get(tone_key, {"label": "침착함", "color": "#22B8CF"}) as Dictionary).duplicate()


static func _pick_spotlight_player(players: Dictionary) -> Dictionary:
	var best_p: Dictionary = {}
	var best_score: int = -999
	for pid_var in players.keys():
		var p: Dictionary = players[pid_var] as Dictionary
		var ovr: int = _calc_ovr(p)
		var init_ovr: int = int(p.get("initial_ovr", ovr))
		var age_v: int = int(p.get("age", 25))
		var sc: int = (ovr - init_ovr) * 10 + (22 - age_v)
		if sc > best_score:
			best_score = sc
			best_p = p
	return best_p


## 장면 2: 경기 후 기사 자동 생성 (승패 요인 1개 + standout 1명 + 패자 선전 1줄)
static func generate_postmatch_article(state: Dictionary, match_result: Dictionary) -> Dictionary:
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var season: int = int(meta.get("season", 1))
	var week: int = int(match_result.get("round", meta.get("week", 1)))
	var is_po: bool = bool(match_result.get("is_playoff", false))
	var po_rk: String = str(match_result.get("playoff_round_key", ""))
	var art_key: String = ("post_s%d_po_%s" % [season, po_rk]) if is_po else ("post_s%d_w%d" % [season, week])

	var narr: Dictionary = state.get("narrative_and_analytics", {}) as Dictionary
	var existing_arch: Array = narr.get("newspaper_archive", []) as Array
	for item_var in existing_arch:
		var item: Dictionary = item_var as Dictionary
		if str(item.get("archive_key", "")) == art_key:
			return item

	var club_name: String = _club_display_name(state, "home")
	var opp_name: String = str(match_result.get("opp_name", "상대 구단"))
	var won: bool = bool(match_result.get("player_won", false))
	var p_sets: int = int(match_result.get("player_sets", match_result.get("home_sets", 0)))
	var o_sets: int = int(match_result.get("opp_sets", match_result.get("away_sets", 0)))
	var score_str: String = "%d:%d" % [p_sets, o_sets]
	var was_five: bool = bool(match_result.get("was_five_set", false)) or (p_sets + o_sets == 5)

	var mvp: Dictionary = match_result.get("mvp_player", {}) as Dictionary
	var mvp_name: String = str(mvp.get("name", "에이스"))
	var mvp_pts: int = int(mvp.get("pts", 0))
	var mvp_atk: int = int(mvp.get("atk_pct", 0))
	var mvp_blk: int = int(mvp.get("blk", 0))

	var box_home: Array = match_result.get("boxscore_home", []) as Array
	var tot_blk: int = 0
	var tot_ace: int = 0
	var tot_kill: int = 0
	var tot_att: int = 0
	var top_home_name: String = "주전 선수단"
	var top_home_pts: int = -1
	for r_var in box_home:
		var r: Dictionary = r_var as Dictionary
		tot_blk += int(r.get("blk", 0))
		tot_ace += int(r.get("srv_ace", 0))
		tot_kill += int(r.get("atk_kill", 0))
		tot_att += int(r.get("atk_att", 0))
		if int(r.get("pts", 0)) > top_home_pts:
			top_home_pts = int(r.get("pts", 0))
			top_home_name = str(r.get("name", top_home_name))

	var team_atk_pct: int = roundi(float(tot_kill) / float(maxi(1, tot_att)) * 100.0) if tot_att > 0 else 45
	var seed_v: int = season * 19 + week * 11 + p_sets * 3 + o_sets

	var tpl_pool: Array[String] = TPL_MATCH_COMEBACK if (won and was_five) else (TPL_MATCH_WIN if won else TPL_MATCH_LOSS)
	var hl: String = _pick_tpl(tpl_pool, seed_v).format({
		"club": club_name, "opp": opp_name, "score": score_str, "mvp": mvp_name,
		"week": week, "next_msg": "다음 경기 반등 다짐"
	})

	var line1: String = "팀 공격성공률 %d%% · 블로킹 %d개 · 서브에이스 %d개로 승부가 갈렸습니다." % [team_atk_pct, tot_blk, tot_ace]
	var line2: String = "수훈 선수 %s이(가) %d득점(공격 %d%% · 블록 %d)으로 코트를 지배했습니다." % [mvp_name, mvp_pts, mvp_atk, mvp_blk]
	var line3: String = ""
	if won:
		line3 = "%s 역시 1~2세트 끈질긴 디그와 반격으로 끝까지 추격하는 저력을 보였습니다." % opp_name
	else:
		line3 = "패배 속에서도 %s(%d득점)을 중심으로 한 %s의 투지는 다음 라운드 희망을 남겼습니다." % [top_home_name, maxi(0, top_home_pts), club_name]

	var mvp_pd: Dictionary = mvp.get("player_data", {}) as Dictionary
	var article: Dictionary = {
		"archive_key": art_key,
		"kind": "postmatch",
		"season": season,
		"week": week,
		"issue_no": maxi(1, (season - 1) * 10 + week),
		"byline": _pick_tpl(BYLINES, seed_v + 2),
		"club_name": club_name,
		"badge": ("S%d·PO 리포트" % season) if is_po else ("S%d·%dR 리포트" % [season, week]),
		"headline": hl,
		"lead_body": "%s\n%s\n%s" % [line1, line2, line3],
		"director_quote": str(match_result.get("director_quote", "")),
		"director_tone": str(match_result.get("director_tone", "")),
		"director_tone_label": str(match_result.get("director_tone_label", "")),
		"mvp_player": mvp.duplicate(true),
		"photo_player": mvp_pd.duplicate(true),
		"photo_caption": "▲ %s전 수훈 %s (%d득점)" % [opp_name, mvp_name, mvp_pts]
	}
	_archive_push(state, article)
	return article


## 경기 후 코치진 데이터 분석지 생성 (실제 팀/개인 스탯 기반 강점·약점·코치 코멘트)
static func build_postmatch_analysis(state: Dictionary, match_result: Dictionary) -> Dictionary:
	var h_stats: Dictionary = (match_result.get("team_stats_home", {}) as Dictionary).duplicate(true)
	var a_stats: Dictionary = (match_result.get("team_stats_away", {}) as Dictionary).duplicate(true)
	var box_home: Array = match_result.get("boxscore_home", []) as Array

	var top_name: String = "주전 선수단"
	var top_pts: int = 0
	var top_atk_pct: int = 0
	if h_stats.is_empty():
		var pts: int = 0
		var atk_att: int = 0
		var atk_kill: int = 0
		var rcv_att: int = 0
		var rcv_good: int = 0
		var blk: int = 0
		var ace: int = 0
		for r_var in box_home:
			var r: Dictionary = r_var as Dictionary
			pts += int(r.get("pts", 0))
			atk_att += int(r.get("atk_att", 0))
			atk_kill += int(r.get("atk_kill", 0))
			rcv_att += int(r.get("rcv_att", 0))
			rcv_good += int(r.get("rcv_good", 0))
			blk += int(r.get("blk", 0))
			ace += int(r.get("srv_ace", 0))
		h_stats = {
			"pts": pts,
			"atk_att": atk_att,
			"atk_kill": atk_kill,
			"atk_err": 0,
			"atk_pct": roundi(float(atk_kill) / float(maxi(1, atk_att)) * 100.0) if atk_att > 0 else 44,
			"rcv_att": rcv_att,
			"rcv_good": rcv_good,
			"rcv_err": 0,
			"rcv_pct": roundi(float(rcv_good) / float(maxi(1, rcv_att)) * 100.0) if rcv_att > 0 else 58,
			"blk": blk,
			"srv_ace": ace,
			"srv_err": 0,
			"dig_ok": maxi(4, rcv_good / 2),
			"total_err": maxi(4, roundi(float(atk_att) * 0.08))
		}

	for r_var in box_home:
		var r: Dictionary = r_var as Dictionary
		var r_pts: int = int(r.get("pts", 0))
		if r_pts > top_pts:
			top_pts = r_pts
			top_name = str(r.get("name", top_name))
			top_atk_pct = int(r.get("atk_pct", 0))

	if a_stats.is_empty():
		var won_fb: bool = bool(match_result.get("player_won", false))
		a_stats = {
			"atk_pct": clampi(int(h_stats.get("atk_pct", 44)) + (-5 if won_fb else 5), 28, 65),
			"rcv_pct": clampi(int(h_stats.get("rcv_pct", 56)) + (-4 if won_fb else 4), 35, 78),
			"blk": maxi(2, int(h_stats.get("blk", 5)) + (-2 if won_fb else 2)),
			"srv_ace": maxi(1, int(h_stats.get("srv_ace", 3)) + (-1 if won_fb else 1)),
			"dig_ok": maxi(4, int(h_stats.get("dig_ok", 8))),
			"total_err": maxi(4, int(h_stats.get("total_err", 8)) + (2 if won_fb else -2))
		}

	var h_atk: int = int(h_stats.get("atk_pct", 0))
	var a_atk: int = int(a_stats.get("atk_pct", 0))
	var h_rcv: int = int(h_stats.get("rcv_pct", 0))
	var a_rcv: int = int(a_stats.get("rcv_pct", 0))
	var h_blk: int = int(h_stats.get("blk", 0))
	var a_blk: int = int(a_stats.get("blk", 0))
	var h_ace: int = int(h_stats.get("srv_ace", 0))
	var a_ace: int = int(a_stats.get("srv_ace", 0))
	var h_err: int = int(h_stats.get("total_err", 0))
	var a_err: int = int(a_stats.get("total_err", 0))
	var h_dig: int = int(h_stats.get("dig_ok", 0))

	var won: bool = bool(match_result.get("player_won", false))
	var p_sets: int = int(match_result.get("player_sets", match_result.get("home_sets", 0)))
	var o_sets: int = int(match_result.get("opp_sets", match_result.get("away_sets", 0)))
	var opp_name: String = str(match_result.get("opp_name", "상대 구단"))

	# 가장 체력이 많이 소모된 주전 파악
	var tired_name: String = ""
	var min_stam: float = 100.0
	var roster_players: Dictionary = (state.get("roster_management", {}) as Dictionary).get("players", {}) as Dictionary
	for pid_var in roster_players.keys():
		var p: Dictionary = roster_players[pid_var] as Dictionary
		var st_v: float = float(p.get("stamina", 100.0))
		if st_v < min_stam:
			min_stam = st_v
			tired_name = str(p.get("name", ""))

	# 강점 도출 (최대 2개)
	var strengths: Array[String] = []
	if h_atk >= 46 or h_atk >= a_atk + 5:
		strengths.append("공격 결정력 우위: 공격성공률 %d%%(상대 %d%%)로 득점 루트가 매끄러웠습니다." % [h_atk, a_atk])
	if h_blk >= 6 or h_blk >= a_blk + 3:
		strengths.append("높이의 우위: 팀 블로킹 %d개(상대 %d개)로 상대 주포를 효과적으로 차단했습니다." % [h_blk, a_blk])
	if h_rcv >= 62 or h_rcv >= a_rcv + 6:
		strengths.append("안정된 서브리시브: 리시브 효율 %d%%(상대 %d%%)로 세트 플레이 전개가 살아났습니다." % [h_rcv, a_rcv])
	if h_ace >= 4 or h_ace >= a_ace + 2:
		strengths.append("강서브 압박: 서브에이스 %d개(상대 %d개)로 상대 리시브 라인을 흔들었습니다." % [h_ace, a_ace])
	if h_err <= 8 or h_err + 3 <= a_err:
		strengths.append("안정된 범실 관리: 팀 범실 %d개(상대 %d개)로 자멸 없이 집중력을 유지했습니다." % [h_err, a_err])
	if strengths.is_empty():
		if top_pts > 0:
			strengths.append("에이스 활약: %s가 %d득점(공격 %d%%)으로 공격의 중심을 지켜냈습니다." % [top_name, top_pts, top_atk_pct])
		else:
			strengths.append("팀 조직력: 끝까지 수비 디그(%d회)와 연결 플레이를 포기하지 않았습니다." % h_dig)
	if strengths.size() > 2:
		strengths.resize(2)

	# 약점 도출 (최대 2개) & 다음 주 추천 훈련 결정
	var weaknesses: Array[String] = []
	var rec_focus: String = "offense"
	var rec_text: String = "추천 훈련: 스트레이트 공략 훈련 (공격 결정력 극대화)"

	if h_rcv > 0 and (h_rcv < 52 or h_rcv + 7 <= a_rcv):
		weaknesses.append("리시브 흔들림: 리시브 효율 %d%%(상대 %d%%)로 이단 연결 비중이 높았습니다." % [h_rcv, a_rcv])
		rec_focus = "defense"
		rec_text = "추천 훈련: 리시브·수비 재정비 (리시브 안정 및 디그 보강)"
	if h_err >= 11 or h_err >= a_err + 4:
		weaknesses.append("범실 관리 필요: 팀 범실 %d개(상대 %d개)가 세트 승부처에서 부담이 됐습니다." % [h_err, a_err])
		if rec_focus == "offense":
			rec_focus = "defense"
			rec_text = "추천 훈련: 리시브·수비 재정비 (범실 억제 및 수비 밸런스)"
	if h_atk < 40 or h_atk + 6 <= a_atk:
		weaknesses.append("공격 효율 저하: 공격성공률 %d%%(상대 %d%%) — 코스 분산과 속공 활용이 필요합니다." % [h_atk, a_atk])
		rec_focus = "offense"
		rec_text = "추천 훈련: 스트레이트 공략 훈련 (공격 코스 다변화)"
	if h_blk <= 3 and a_blk >= h_blk + 3:
		weaknesses.append("블로킹 열세: 블로킹 %d개 vs 상대 %d개 — 중앙 블로킹 타이밍 보완이 필요합니다." % [h_blk, a_blk])
		rec_focus = "serve_target"
		rec_text = "추천 훈련: 목적타·블로킹 훈련 (상대 리시브 흔들기 + 블록 강화)"
	if min_stam < 58.0 and tired_name != "":
		weaknesses.append("후반 체력 부담: %s 체력 %d%% — 다음 경기는 7인 벤치 적극 로테이션을 권장합니다." % [tired_name, roundi(min_stam)])
	if weaknesses.is_empty():
		weaknesses.append("큰 약점은 없었으나 서브 에이스(%d개)·블로킹(%d개)의 세트 초반 주도권 유지가 과제입니다." % [h_ace, h_blk])
		rec_focus = "serve_target"
		rec_text = "추천 훈련: 목적타·블로킹 훈련 (강서브로 선제 주도권 확보)"
	if weaknesses.size() > 2:
		weaknesses.resize(2)

	# 구단 코치진 캐릭터별 데이터 기반 코멘트 생성
	var club: Dictionary = state.get("club_status", {}) as Dictionary
	var hired: Dictionary = club.get("coaches", {}) as Dictionary
	var coaches_out: Array[Dictionary] = []

	var head_line: String = ""
	if won:
		if p_sets + o_sets == 5:
			head_line = "%s전 5세트 혈투를 %d:%d로 잡아냈습니다! 공격 %d%%와 승부처 집중력이 결정적이었습니다." % [opp_name, p_sets, o_sets, h_atk]
		else:
			head_line = "%s를 %d:%d로 제압했습니다. 공격 %d%% · 블로킹 %d개로 경기 주도권을 확실히 쥐었습니다." % [opp_name, p_sets, o_sets, h_atk, h_blk]
	else:
		head_line = "%s전 %d:%d 패배는 아쉽지만, 범실(%d개)과 리시브(%d%%)를 다듬으면 충분히 설욕할 수 있습니다." % [opp_name, p_sets, o_sets, h_err, h_rcv]

	coaches_out.append({
		"role": "head",
		"role_label": "수석코치",
		"name": "수석코치",
		"coach_data": {"id": "chief_assistant", "name": "수석코치"},
		"line": head_line
	})

	var off_c: Variant = hired.get("offense", null)
	var off_data: Dictionary = (off_c as Dictionary) if typeof(off_c) == TYPE_DICTIONARY else {"id": "analyst_offense", "name": "전력분석 코치"}
	var off_line: String = ""
	if h_atk >= 45:
		off_line = "%s(%d득점)을 축으로 공격성공률 %d%%를 기록했습니다. 다음 경기에서도 빠른 윙·속공 조합을 유지합시다." % [top_name, top_pts, h_atk]
	else:
		off_line = "팀 공격성공률이 %d%%에 머물렀습니다. 상대 블로커가 몰릴 때 스트레이트·후위 공격 전환이 필요합니다." % h_atk
	coaches_out.append({
		"role": "offense",
		"role_label": "공격 코치" if typeof(off_c) == TYPE_DICTIONARY else "전력분석",
		"name": str(off_data.get("name", "공격 코치")),
		"coach_data": off_data,
		"line": off_line
	})

	var def_c: Variant = hired.get("defense", null)
	var fit_c: Variant = hired.get("fitness", null)
	var third_role: String = "defense"
	var third_label: String = "수비·체력"
	var third_data: Dictionary = {"id": "analyst_defense", "name": "수비·컨디션 코치"}
	if typeof(def_c) == TYPE_DICTIONARY:
		third_role = "defense"
		third_label = "수비 코치"
		third_data = def_c as Dictionary
	elif typeof(fit_c) == TYPE_DICTIONARY:
		third_role = "fitness"
		third_label = "피지컬 코치"
		third_data = fit_c as Dictionary

	var third_line: String = ""
	if third_role == "fitness" or (min_stam < 60.0 and tired_name != ""):
		third_line = "디그 %d회·블로킹 %d개로 버텼으나 %s 체력이 %d%%까지 내려갔습니다. 주간 회복과 벤치 활용을 챙겨야 합니다." % [h_dig, h_blk, tired_name if tired_name != "" else "주전진", roundi(min_stam)]
	elif h_rcv >= 60:
		third_line = "리시브 효율 %d%% · 블로킹 %d개 · 디그 %d회로 수비 조직력이 매우 탄탄했습니다." % [h_rcv, h_blk, h_dig]
	else:
		third_line = "리시브 효율 %d%%(상대 %d%%), 서브에이스 %d개를 기록했습니다. 목적타 대비 리시브 대형 점검이 필요합니다." % [h_rcv, a_rcv, h_ace]
	coaches_out.append({
		"role": third_role,
		"role_label": third_label,
		"name": str(third_data.get("name", "수비 코치")),
		"coach_data": third_data,
		"line": third_line
	})

	return {
		"home_stats": h_stats,
		"away_stats": a_stats,
		"strengths": strengths,
		"weaknesses": weaknesses,
		"recommended_focus": rec_focus,
		"recommendation": rec_text,
		"coaches": coaches_out,
		"top_scorer_name": top_name,
		"top_scorer_pts": top_pts,
		"top_scorer_atk_pct": top_atk_pct
	}


## 경기 종료 직후 1~2문항 공식 기자회견 생성 (실제 경기 결과/스탯/MVP 기반)
static func generate_postmatch_press_conference(state: Dictionary, match_result: Dictionary, analysis: Dictionary) -> Dictionary:
	var club_name: String = _club_display_name(state, "home")
	var opp_name: String = str(match_result.get("opp_name", "상대 구단"))
	var won: bool = bool(match_result.get("player_won", false))
	var p_sets: int = int(match_result.get("player_sets", match_result.get("home_sets", 0)))
	var o_sets: int = int(match_result.get("opp_sets", match_result.get("away_sets", 0)))
	var was_five: bool = bool(match_result.get("was_five_set", false)) or (p_sets + o_sets == 5)
	var h_stats: Dictionary = analysis.get("home_stats", {}) as Dictionary
	var h_atk: int = int(h_stats.get("atk_pct", 45))
	var h_rcv: int = int(h_stats.get("rcv_pct", 55))
	var h_blk: int = int(h_stats.get("blk", 4))
	var h_err: int = int(h_stats.get("total_err", 8))

	var mvp: Dictionary = match_result.get("mvp_player", {}) as Dictionary
	var mvp_name: String = str(mvp.get("name", analysis.get("top_scorer_name", "주전 에이스")))
	var mvp_pts: int = int(mvp.get("pts", analysis.get("top_scorer_pts", 12)))
	var mvp_is_home: bool = not bool(mvp.get("is_away", false))

	var questions: Array[Dictionary] = []

	# Q1: 경기 총평 질문 (FM식 어조 뱃지: passionate / calm / provocative / humble)
	if won and was_five:
		questions.append({
			"reporter": "박지훈 배구전문기자 · RALLY SPORTS DAILY",
			"question": "\"감독님, %s와의 5세트 풀세트 혈투 끝에 %d:%d 극적 승리를 거뒀습니다. 승부처에서 어떤 점을 가장 강조하셨나요?\"" % [opp_name, p_sets, o_sets],
			"choices": [
				{
					"tone": "passionate",
					"tone_label": "열정적",
					"label": "끝까지 흔들리지 않은 선수들의 투지가 승리 비결입니다!",
					"quote": "끝까지 포기하지 않은 선수들의 투지가 5세트 대역전을 만들었습니다.",
					"memo": "박지훈 기자 메모: 뜨거운 라커룸 에너지, 1면 제목감!",
					"morale_delta": 6,
					"trust_delta": 1,
					"rival_delta": 2,
					"stamina_delta": 3
				},
				{
					"tone": "calm",
					"tone_label": "침착함",
					"label": "준비한 전술과 교체 카드가 정확히 적중했습니다.",
					"quote": "승부처에서 준비한 전술과 교체 타이밍이 정확히 맞아떨어졌습니다.",
					"memo": "박지훈 기자 메모: 냉철한 벤치 운영을 높게 평가.",
					"morale_delta": 1,
					"trust_delta": 3,
					"rival_delta": 0,
					"stamina_delta": 1
				},
				{
					"tone": "provocative",
					"tone_label": "도발적",
					"label": "%s도 강했지만 마지막에 버티는 힘은 우리만의 것입니다." % opp_name,
					"quote": "%s를 상대로 뒷심의 차이를 확실히 증명한 경기였습니다." % opp_name,
					"memo": "박지훈 기자 메모: %s 벤치가 발끈할 만한 도발성 멘트!" % opp_name,
					"morale_delta": 4,
					"trust_delta": 1,
					"rival_delta": 12,
					"stamina_delta": 0
				},
				{
					"tone": "humble",
					"tone_label": "겸손함",
					"label": "팬들 응원 덕분입니다. 다음 경기도 차분히 준비하겠습니다.",
					"quote": "팬들의 열띤 응원 덕분에 마지막까지 집중력을 지킬 수 있었습니다.",
					"memo": "박지훈 기자 메모: 모범적인 인터뷰, 구단 이미지 상승.",
					"morale_delta": 2,
					"trust_delta": 2,
					"rival_delta": -2,
					"stamina_delta": 3
				}
			]
		})
	elif won:
		questions.append({
			"reporter": "박지훈 배구전문기자 · RALLY SPORTS DAILY",
			"question": "\"%s전 %d:%d 승리 축하드립니다! 공격성공률 %d%%·블로킹 %d개를 기록했는데, 오늘 경기력을 평가해 주시겠습니까?\"" % [opp_name, p_sets, o_sets, h_atk, h_blk],
			"choices": [
				{
					"tone": "passionate",
					"tone_label": "열정적",
					"label": "완벽한 팀워크였습니다! 모든 공을 선수들에게 돌립니다.",
					"quote": "코트 안팎의 모든 선수들이 한마음으로 만든 값진 승리였습니다.",
					"memo": "박지훈 기자 메모: 선수단 사기를 한껏 끌어올리는 발언.",
					"morale_delta": 5,
					"trust_delta": 1,
					"rival_delta": 0,
					"stamina_delta": 3
				},
				{
					"tone": "provocative",
					"tone_label": "도발적",
					"label": "우승을 향한 %s의 저력을 %s 앞에 증명했습니다." % [club_name, opp_name],
					"quote": "우리 팀이 왜 우승 후보인지 코트 위에서 확실히 증명했습니다.",
					"memo": "박지훈 기자 메모: 리그 라이벌 구도를 뜨겁게 달굴 한마디!",
					"morale_delta": 4,
					"trust_delta": 2,
					"rival_delta": 10,
					"stamina_delta": 0
				},
				{
					"tone": "calm",
					"tone_label": "침착함",
					"label": "데이터대로 흐름을 잡았지만 범실(%d개)은 바로 점검합니다." % h_err,
					"quote": "승리에 안주하지 않고 오늘 나온 세부 과제까지 확실히 보완하겠습니다.",
					"memo": "박지훈 기자 메모: 차분한 분석가 면모, 프런트 만족도↑",
					"morale_delta": 0,
					"trust_delta": 3,
					"rival_delta": 0,
					"stamina_delta": 1
				},
				{
					"tone": "humble",
					"tone_label": "겸손함",
					"label": "운도 따랐습니다. %s의 경기력도 충분히 인상적이었습니다." % opp_name,
					"quote": "상대에게 배울 점도 많았습니다. 겸손한 자세로 다음을 준비하겠습니다.",
					"memo": "박지훈 기자 메모: 품격 있는 승리 소감으로 기록.",
					"morale_delta": 2,
					"trust_delta": 2,
					"rival_delta": -3,
					"stamina_delta": 2
				}
			]
		})
	else:
		questions.append({
			"reporter": "김서윤 스포츠부 기자 · RALLY SPORTS DAILY",
			"question": "\"아쉽게 %s에 %d:%d로 패했습니다. 리시브 %d%%·범실 %d개가 나왔는데, 가장 아쉬웠던 부분은 무엇인가요?\"" % [opp_name, p_sets, o_sets, h_rcv, h_err],
			"choices": [
				{
					"tone": "humble",
					"tone_label": "겸손함",
					"label": "전술 준비가 부족했던 제 책임입니다. 반드시 반등하겠습니다.",
					"quote": "오늘 패배는 전적으로 감독의 책임입니다. 다음 경기에서 반드시 반등하겠습니다.",
					"memo": "김서윤 기자 메모: 정면으로 책임을 진 리더십에 긍정 평가.",
					"morale_delta": 2,
					"trust_delta": 3,
					"rival_delta": 0,
					"stamina_delta": 1
				},
				{
					"tone": "passionate",
					"tone_label": "열정적",
					"label": "선수들은 끝까지 잘 싸웠습니다! 다음 라운드엔 꼭 이깁니다.",
					"quote": "결과는 아쉽지만 선수들의 투지는 훌륭했습니다. 다시 뜨겁게 일어서겠습니다.",
					"memo": "김서윤 기자 메모: 선수단을 감싸는 열정적 태도 기록.",
					"morale_delta": 5,
					"trust_delta": 0,
					"rival_delta": 3,
					"stamina_delta": 3
				},
				{
					"tone": "calm",
					"tone_label": "침착함",
					"label": "드러난 약점을 수치로 확인했습니다. 훈련으로 바로 수정합니다.",
					"quote": "패배에서 분명한 교훈을 얻었습니다. 다음 주 훈련부터 확실히 바꾸겠습니다.",
					"memo": "김서윤 기자 메모: 흔들림 없는 실리적 진단으로 메모.",
					"morale_delta": 1,
					"trust_delta": 2,
					"rival_delta": 0,
					"stamina_delta": 2
				},
				{
					"tone": "provocative",
					"tone_label": "도발적",
					"label": "다음번 %s전에서는 오늘의 빚을 확실하게 갚아주겠습니다." % opp_name,
					"quote": "다음 맞대결에서는 %s가 전혀 다른 팀을 만나게 될 겁니다." % opp_name,
					"memo": "김서윤 기자 메모: 설욕전 예고! 라이벌전 관심 급상승.",
					"morale_delta": 3,
					"trust_delta": -1,
					"rival_delta": 14,
					"stamina_delta": 0
				}
			]
		})

	# Q2: 데이터/수훈 선수 스포트라이트 질문
	if won and mvp_is_home:
		questions.append({
			"reporter": "이도현 현장취재기자 · RALLY TV",
			"question": "\"오늘 %d득점으로 MVP에 선정된 %s 선수의 활약이 눈부셨습니다. 다음 라운드 운영 계획은 어떻게 되시나요?\"" % [mvp_pts, mvp_name],
			"choices": [
				{
					"tone": "passionate",
					"tone_label": "열정적",
					"label": "%s의 뜨거운 기세를 몰아 공격 템포를 더 끌어올립니다!" % mvp_name,
					"quote": "%s의 좋은 감각을 살려 다음 라운드에서도 공격적인 배구를 펼치겠습니다." % mvp_name,
					"memo": "이도현 기자 메모: 에이스 전폭 신뢰 발언 체크!",
					"morale_delta": 4,
					"trust_delta": 2,
					"rival_delta": 2,
					"stamina_delta": 0
				},
				{
					"tone": "calm",
					"tone_label": "침착함",
					"label": "주전과 벤치 자원을 고루 활용해 시즌 체력을 관리하겠습니다.",
					"quote": "긴 시즌을 대비해 벤치 자원까지 고르게 기용하며 팀 컨디션을 관리하겠습니다.",
					"memo": "이도현 기자 메모: 장기 레이스를 내다본 로테이션 구상.",
					"morale_delta": 2,
					"trust_delta": 2,
					"rival_delta": 0,
					"stamina_delta": 3
				},
				{
					"tone": "humble",
					"tone_label": "겸손함",
					"label": "%s 뒤에서 버틴 수비·리시브 동료들이 진짜 숨은 공신입니다." % mvp_name,
					"quote": "에이스 뒤에서 궂은일을 해준 모든 동료들이 함께 만든 결과입니다.",
					"memo": "이도현 기자 메모: 팀 전체 결속을 강조한 발언.",
					"morale_delta": 4,
					"trust_delta": 1,
					"rival_delta": -1,
					"stamina_delta": 2
				}
			]
		})
	else:
		var top_weak: String = str((analysis.get("weaknesses", ["조직력 보완"]) as Array)[0]) if not (analysis.get("weaknesses", []) as Array).is_empty() else "수비와 범실 관리"
		var short_weak: String = top_weak.split(":")[0]
		questions.append({
			"reporter": "이도현 현장취재기자 · RALLY TV",
			"question": "\"다가오는 주간 훈련에서는 '%s' 보완이 핵심으로 보입니다. 팬들에게 한 말씀 부탁드립니다.\"" % short_weak,
			"choices": [
				{
					"tone": "calm",
					"tone_label": "침착함",
					"label": "코치진과 데이터를 정밀 분석해 확실히 달라진 경기를 보이겠습니다.",
					"quote": "코치진과 전력 분석을 마쳤습니다. 다음 경기에서는 확실히 달라진 모습을 보여드리겠습니다.",
					"memo": "이도현 기자 메모: 데이터 기반 보완 계획에 신뢰감 형성.",
					"morale_delta": 1,
					"trust_delta": 3,
					"rival_delta": 0,
					"stamina_delta": 0
				},
				{
					"tone": "humble",
					"tone_label": "겸손함",
					"label": "선수단 컨디션 회복과 자신감 회복을 최우선으로 챙기겠습니다.",
					"quote": "선수들이 자신감을 되찾고 최고의 컨디션으로 코트에 설 수 있도록 돕겠습니다.",
					"memo": "이도현 기자 메모: 따뜻한 관리형 리더십으로 보도 예정.",
					"morale_delta": 4,
					"trust_delta": 1,
					"rival_delta": -1,
					"stamina_delta": 3
				},
				{
					"tone": "provocative",
					"tone_label": "도발적",
					"label": "우리 약점을 파고들 생각이라면 다음엔 역공을 각오하십시오.",
					"quote": "분석은 끝났습니다. 우리 팀을 쉽게 본 상대는 다음 경기에서 후회할 것입니다.",
					"memo": "이도현 기자 메모: 자신감 넘치는 선전포고 헤드라인 확보!",
					"morale_delta": 3,
					"trust_delta": 0,
					"rival_delta": 10,
					"stamina_delta": 0
				}
			]
		})

	return {
		"club_name": club_name,
		"opp_name": opp_name,
		"won": won,
		"questions": questions
	}


## 경기 후 기자회견 답변 효과 적용 (사기 / 구단주 신뢰 / 라이벌 긴장 / 체력)
static func apply_press_conference_choice(state: Dictionary, choice: Dictionary) -> Dictionary:
	var td: int = int(choice.get("trust_delta", 0))
	var sd: int = int(choice.get("stamina_delta", 0))
	var md: int = int(choice.get("morale_delta", 0))
	var rd: int = int(choice.get("rival_delta", 0))
	var tone_key: String = str(choice.get("tone", "calm"))
	var tone_meta: Dictionary = get_press_tone_meta(tone_key)
	var tone_lbl: String = str(choice.get("tone_label", tone_meta.get("label", "침착함")))
	var msgs: Array[String] = []
	var effects: Array[Dictionary] = []
	if md != 0:
		var players_m: Dictionary = (state.get("roster_management", {}) as Dictionary).get("players", {}) as Dictionary
		for pid_var in players_m.keys():
			var pm: Dictionary = players_m[pid_var] as Dictionary
			pm["morale"] = clampf(float(pm.get("morale", 75.0)) + float(md), 0.0, 100.0)
		msgs.append("사기 %+d" % md)
		effects.append({"label": "사기 %s" % ("▲" if md > 0 else "▼"), "color": "#2FB36D" if md > 0 else "#E04848"})
	if td != 0:
		var club: Dictionary = state.get("club_status", {}) as Dictionary
		club["owner_trust"] = clampi(int(club.get("owner_trust", 75)) + td, 0, 100)
		msgs.append("신뢰 %+d" % td)
		effects.append({"label": "신뢰 %s" % ("▲" if td > 0 else "▼"), "color": "#22B8CF" if td > 0 else "#E04848"})
	if rd != 0:
		var narr_r: Dictionary = state.get("narrative_and_analytics", {}) as Dictionary
		narr_r["rival_tension"] = clampi(int(narr_r.get("rival_tension", 20)) + rd, 0, 100)
		state["narrative_and_analytics"] = narr_r
		msgs.append("라이벌 %+d" % rd)
		effects.append({"label": "라이벌 %s" % ("▲" if rd > 0 else "▼"), "color": "#E04848" if rd > 0 else "#2FB36D"})
	if sd != 0:
		var players: Dictionary = (state.get("roster_management", {}) as Dictionary).get("players", {}) as Dictionary
		for pid_var in players.keys():
			var p: Dictionary = players[pid_var] as Dictionary
			p["stamina"] = minf(100.0, float(p.get("stamina", 100.0)) + float(sd))
		msgs.append("체력 +%d%%" % sd)
		effects.append({"label": "체력 ▲", "color": "#F5B731"})
	var fb: String = ", ".join(msgs) if not msgs.is_empty() else "기자회견 답변 완료"
	var q_txt: String = str(choice.get("quote", ""))
	var memo_txt: String = str(choice.get("memo", "기자단: 감독의 공식 발언을 기사에 반영합니다."))
	return {
		"feedback": fb,
		"quote": q_txt,
		"tone": tone_key,
		"tone_label": tone_lbl,
		"memo": memo_txt,
		"effects": effects
	}


## 경기 후 신문 기사에 감독 기자회견 발언 반영 (아카이브 + 다음 날 주간 신문 연동 저장)
static func set_postmatch_director_quote(state: Dictionary, match_result: Dictionary, quote: String, feedback: String = "", tone: String = "", tone_label: String = "") -> Dictionary:
	var article: Dictionary = generate_postmatch_article(state, match_result)
	var tone_lbl_eff: String = tone_label
	if tone_lbl_eff == "" and tone != "":
		tone_lbl_eff = str(get_press_tone_meta(tone).get("label", ""))
	if quote != "":
		article["director_quote"] = quote
		article["director_tone"] = tone
		article["director_tone_label"] = tone_lbl_eff
		var narr: Dictionary = state.get("narrative_and_analytics", {}) as Dictionary
		var meta: Dictionary = state.get("save_meta", {}) as Dictionary
		narr["last_press_quote"] = quote
		narr["last_press_tone"] = tone
		narr["last_press_tone_label"] = tone_lbl_eff
		narr["last_press_opp_name"] = str(match_result.get("opp_name", "상대 구단"))
		narr["last_press_season"] = int(meta.get("season", 1))
		narr["last_press_week"] = int(match_result.get("round", meta.get("week", 1)))
		state["narrative_and_analytics"] = narr
	if feedback != "":
		article["answered"] = true
		article["answer_feedback"] = feedback
	return article



## 장면 3: 이적·드래프트·방출 속보 기사 + 구단주/언론 코멘트 선택지 2개
static func generate_transfer_breaking(state: Dictionary, action_type: String, player_data: Dictionary, amount: int = 0) -> Dictionary:
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var season: int = int(meta.get("season", 1))
	var week: int = int(meta.get("week", 1))
	var club_name: String = _club_display_name(state, "home")
	var pname: String = str(player_data.get("name", "선수"))
	var pos_s: String = str(player_data.get("pos", "OH"))
	var pot: String = str(player_data.get("potential", "B"))
	var ovr: int = _calc_ovr(player_data)

	var pool: Array[String] = TPL_TRANSFER_SIGN
	if action_type == "draft":
		pool = TPL_TRANSFER_DRAFT
	elif action_type == "sell":
		pool = TPL_TRANSFER_SELL

	var seed_v: int = season * 23 + week * 5 + pname.length() + ovr
	var hl: String = _pick_tpl(pool, seed_v).format({
		"club": club_name, "name": pname, "pos": pos_s, "ovr": ovr, "pot": pot, "amount": amount
	})
	var body_txt: String = ""
	if action_type == "draft":
		body_txt = "%s 구단이 미래 전력을 내다보고 [%s] %s(잠재력 %s급)을 2군 육성 자원으로 영입했습니다." % [club_name, pos_s, pname, pot]
	elif action_type == "sell":
		body_txt = "%s 구단이 선수단 재편과 재정 확충(+%d만 원)을 위해 %s의 이적을 마무리했습니다." % [club_name, amount, pname]
	else:
		body_txt = "%s 구단이 즉시전력감 [%s] %s(OVR %d) 영입에 합의하며 로스터 깊이를 더했습니다." % [club_name, pos_s, pname, ovr]

	var brk_key: String = "brk_s%d_w%d_%s_%s" % [season, week, action_type, str(player_data.get("id", pname))]
	var breaking: Dictionary = {
		"archive_key": brk_key,
		"kind": "breaking",
		"season": season,
		"week": week,
		"issue_no": maxi(1, (season - 1) * 10 + week),
		"byline": _pick_tpl(BYLINES, seed_v + 1),
		"club_name": club_name,
		"action_type": action_type,
		"badge": "긴급 속보",
		"headline": hl,
		"lead_body": body_txt,
		"player_data": player_data.duplicate(true),
		"photo_player": player_data.duplicate(true),
		"photo_caption": "▲ [%s] %s · %s 입단 기자회견" % [pos_s, pname, club_name],
		"answered": false,
		"answer_feedback": "",
		"choices": [
			{"label": "\"팀 우승을 위한 과감한 투자입니다\" (구단주 신뢰 +2)", "trust_delta": 2, "stamina_delta": 0},
			{"label": "\"기존 선수들과 시너지가 핵심입니다\" (선수단 사기/체력 +2)", "trust_delta": 0, "stamina_delta": 2}
		]
	}
	_archive_push(state, breaking)
	return breaking


## 장면 6: 시즌 결산 특집호 생성
static func generate_season_special_issue(state: Dictionary) -> Dictionary:
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var season: int = int(meta.get("season", 1))
	var sp_key: String = "special_s%d" % season
	var narr: Dictionary = state.get("narrative_and_analytics", {}) as Dictionary
	var archive: Array = narr.get("newspaper_archive", []) as Array
	for item_var in archive:
		var item: Dictionary = item_var as Dictionary
		if str(item.get("archive_key", "")) == sp_key:
			return item

	var league: Dictionary = state.get("league_state", {}) as Dictionary
	var aw: Dictionary = league.get("season_awards", {}) as Dictionary
	var champ_name: String = str(aw.get("champion_name", _club_display_name(state, "home")))
	var mvp: Dictionary = aw.get("mvp", {}) as Dictionary
	var mvp_name: String = str(mvp.get("name", "-"))
	var mvp_club: String = str(mvp.get("club_name", champ_name))
	var hof: Array = narr.get("hall_of_fame", []) as Array

	var hl: String = "[시즌 %d 특집호] '%s' 통합 우승! 시즌 MVP %s 영예" % [season, champ_name, mvp_name]
	var body_txt: String = "대장정의 막이 내렸습니다. %s이 챔피언결정전 정상에 섰고, %s(%s)이 시즌 MVP를 차지했습니다.\n구단 최종 정규 %d위(%d승 %d패) · 통산 명예의 전당 등재 %d시즌." % [
		champ_name, mvp_name, mvp_club,
		int(aw.get("player_rank", 1)), int(aw.get("player_wins", 0)), int(aw.get("player_losses", 0)),
		hof.size()
	]
	var special: Dictionary = {
		"archive_key": sp_key,
		"kind": "special",
		"season": season,
		"week": 8,
		"issue_no": season * 10 + 9,
		"byline": "배구부 특별취재팀",
		"club_name": _club_display_name(state, "home"),
		"badge": "S%d 특집호" % season,
		"headline": hl,
		"lead_body": body_txt,
		"photo_caption": "▲ 시즌 %d 우승 %s" % [season, champ_name]
	}
	_archive_push(state, special)
	return special


static func apply_news_choice(state: Dictionary, container: Dictionary, choice_idx: int) -> String:
	var choices: Array = container.get("choices", []) as Array
	if choices.is_empty():
		return ""
	var idx: int = clampi(choice_idx, 0, choices.size() - 1)
	var ch: Dictionary = choices[idx] as Dictionary
	var td: int = int(ch.get("trust_delta", 0))
	var sd: int = int(ch.get("stamina_delta", 0))
	var msgs: Array[String] = []
	if td != 0:
		var club: Dictionary = state.get("club_status", {}) as Dictionary
		club["owner_trust"] = clampi(int(club.get("owner_trust", 75)) + td, 0, 100)
		msgs.append("구단주 신뢰도 %+d" % td)
	if sd != 0:
		var players: Dictionary = (state.get("roster_management", {}) as Dictionary).get("players", {}) as Dictionary
		for pid_var in players.keys():
			var p: Dictionary = players[pid_var] as Dictionary
			p["stamina"] = minf(100.0, float(p.get("stamina", 100.0)) + float(sd))
		msgs.append("선수단 체력 +%d%%" % sd)
	var fb: String = "반영 완료: %s" % (", ".join(msgs) if not msgs.is_empty() else "인터뷰 답변 완료")
	container["answered"] = true
	container["answer_feedback"] = fb
	return fb


static func _archive_push(state: Dictionary, entry: Dictionary) -> void:
	var narr: Dictionary = state.get("narrative_and_analytics", {}) as Dictionary
	var archive: Array = narr.get("newspaper_archive", []) as Array
	var a_key: String = str(entry.get("archive_key", ""))
	if a_key != "":
		for item_var in archive:
			if str((item_var as Dictionary).get("archive_key", "")) == a_key:
				return
	archive.push_front(entry)
	if archive.size() > ARCHIVE_LIMIT:
		archive.resize(ARCHIVE_LIMIT)
	narr["newspaper_archive"] = archive
	state["narrative_and_analytics"] = narr


static func get_archive(state: Dictionary) -> Array[Dictionary]:
	var narr: Dictionary = state.get("narrative_and_analytics", {}) as Dictionary
	var raw: Array = narr.get("newspaper_archive", []) as Array
	var out: Array[Dictionary] = []
	for item_var in raw:
		if typeof(item_var) == TYPE_DICTIONARY:
			out.append(item_var as Dictionary)
	return out
