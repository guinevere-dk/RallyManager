extends SceneTree

## M2 검증: 6장면 스포츠 신문/뉴스(NewsService), 선택지 반영, 아카이브 세이브/로드 무결성, NewspaperModal

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("[FAIL] " + msg)
		_failures.append(msg)


func _assert_no_placeholder(txt: String, tag: String) -> void:
	_assert(txt.strip_edges() != "", tag + " 본문/제목 비어있음")
	_assert(not ("{" in txt and "}" in txt), tag + " 치환 안 된 변수 발견: " + txt)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var gs: Object = root.get_node_or_null("GameState")
	var sm: Object = root.get_node_or_null("SaveManager")
	_assert(gs != null and sm != null, "GameState/SaveManager Autoload 존재")
	if gs == null or sm == null:
		quit(1)
		return

	var state: Dictionary = gs.call("new_career", "rebuild_dynasty", 1, "프레스 테스트", "women") as Dictionary
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator

	# 장면 1 + 4 + 5: 주간 신문 발행 (플레이어 성장 & 5주차 PO 경우의 수 포함)
	(state["save_meta"] as Dictionary)["week"] = 5
	var players: Dictionary = (state["roster_management"] as Dictionary)["players"] as Dictionary
	var first_p: Dictionary = players.values()[0] as Dictionary
	first_p["initial_ovr"] = 60
	var issue: Dictionary = NewsService.generate_weekly_issue(state)
	_assert_no_placeholder(str(issue.get("headline", "")), "장면1 주간 헤드라인")
	_assert_no_placeholder(str(issue.get("lead_body", "")), "장면1 리드 본문")
	var arts: Array = issue.get("articles", []) as Array
	_assert(arts.size() == 3, "주간 기사 3종 생성(팀/리그/인터뷰): got=%d" % arts.size())
	var interview_dict: Dictionary = {}
	for a_var in arts:
		var art: Dictionary = a_var as Dictionary
		_assert_no_placeholder(str(art.get("title", "")), "주간 기사 제목")
		_assert_no_placeholder(str(art.get("body", "")), "주간 기사 본문")
		if art.has("interview"):
			interview_dict = art["interview"] as Dictionary
	_assert(not interview_dict.is_empty(), "장면4 선수 인터뷰 포함 확인")

	# 인터뷰 선택지 반영 테스트
	var trust_before: int = int((state["club_status"] as Dictionary)["owner_trust"])
	var fb: String = NewsService.apply_news_choice(state, interview_dict, 0)
	_assert(fb != "" and bool(interview_dict.get("answered", false)), "인터뷰 선택지 반영 확인")
	_assert(int((state["club_status"] as Dictionary)["owner_trust"]) == mini(100, trust_before + 2), "인터뷰 신뢰 +2 반영")

	# 장면 2: 경기 후 3줄 기사
	var post_art: Dictionary = NewsService.generate_postmatch_article(state, {
		"round": 5, "player_won": true, "player_sets": 3, "opp_sets": 2, "was_five_set": true,
		"opp_name": "서울 썬더킥스",
		"mvp_player": {"name": str(first_p.get("name", "에이스")), "pts": 26, "atk_pct": 54, "blk": 3},
		"boxscore_home": [{"name": str(first_p.get("name", "에이스")), "pts": 26, "atk_kill": 21, "atk_att": 39, "blk": 3, "srv_ace": 2}]
	})
	_assert_no_placeholder(str(post_art.get("headline", "")), "장면2 경기 후 헤드라인")
	_assert((str(post_art.get("lead_body", "")).split("\n")).size() >= 3, "장면2 3줄 본문 구성")

	# 장면 3: 이적·드래프트 속보 + 기자회견 선택지
	var brk: Dictionary = NewsService.generate_transfer_breaking(state, "fa_sign", first_p, 650)
	_assert_no_placeholder(str(brk.get("headline", "")), "장면3 속보 헤드라인")
	_assert((brk.get("choices", []) as Array).size() == 2, "장면3 코멘트 선택지 2종")

	# 장면 6: 시즌 결산 특집호
	sim.init_playoff_bracket(state)
	sim.resolve_remaining_playoffs(state)
	var sp: Dictionary = NewsService.generate_season_special_issue(state)
	_assert_no_placeholder(str(sp.get("headline", "")), "장면6 특집호 헤드라인")
	_assert_no_placeholder(str(sp.get("lead_body", "")), "장면6 특집호 본문")

	# 아카이브 세이브/로드 영속성 검증
	var arch_before: int = NewsService.get_archive(state).size()
	_assert(arch_before >= 4, "아카이브 4건 이상 누적 (got=%d)" % arch_before)
	gs.call("save_current")
	_assert(bool(gs.call("load_career", 1)), "세이브 로드 복원 성공")
	var loaded_state: Dictionary = gs.get("current_state") as Dictionary
	var arch_after: int = NewsService.get_archive(loaded_state).size()
	_assert(arch_after == arch_before, "세이브/로드 후 아카이브 수 일치 (%d == %d)" % [arch_after, arch_before])

	# NewspaperModal UI 인스턴스화 & 3모드 오픈 확인
	var modal: NewspaperModal = NewspaperModal.new()
	root.add_child(modal)
	modal.open_issue(issue, loaded_state)
	await process_frame
	_assert(modal.visible, "NewspaperModal 주간 신문 오픈")
	modal.call("_switch_tab", "archive")
	await process_frame
	modal.open_breaking(brk, loaded_state)
	await process_frame
	_assert(modal.visible, "NewspaperModal 속보 오픈")
	modal.queue_free()
	await process_frame

	if _failures.is_empty():
		print("[ALL PASSED] M2 6장면 신문·인터뷰·속보·특집호·아카이브 & NewspaperModal 검증 완료! (archive=%d)" % arch_before)
		quit(0)
	else:
		print("[FAIL] %d건 실패" % _failures.size())
		quit(1)
