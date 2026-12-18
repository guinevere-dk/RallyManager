extends SceneTree

## GrowthSystem 단위 테스트. 실행: godot --headless --script tests/test_growth_system.gd
## (프로젝트 루트에서 실행, core/GrowthSystem.gd가 res://core/에 있어야 함)

var _fail: int = 0


func _check(name: String, cond: bool) -> void:
	if cond:
		print("PASS ", name)
	else:
		_fail += 1
		push_error("FAIL " + name)


func _make_player(age: int, pot: String, ovr: int, pos: String = "OH") -> Dictionary:
	var st: Dictionary = {}
	for sk in ["srv", "pwr", "tec", "set", "rcv", "blk", "dig", "jmp", "spd", "sta", "vis", "foc", "clt", "cmp"]:
		st[sk] = ovr
	return {"name": "테스트", "pos": pos, "age": age, "potential": pot, "stats": st}


func _init() -> void:
	# 나이 배수
	_check("age 20 = 1.45", is_equal_approx(GrowthSystem.age_multiplier(20), 1.45))
	_check("age 24 = 1.20", is_equal_approx(GrowthSystem.age_multiplier(24), 1.20))
	_check("age 28 = 0.70", is_equal_approx(GrowthSystem.age_multiplier(28), 0.70))
	_check("age 31 = 0.30", is_equal_approx(GrowthSystem.age_multiplier(31), 0.30))
	_check("age 35 = 0.10", is_equal_approx(GrowthSystem.age_multiplier(35), 0.10))

	# 잠재력 감쇠: S급 상한 93, OVR 70 -> gap 23 -> 1.00
	_check("pot S ovr70 = 1.00", is_equal_approx(GrowthSystem.potential_factor(_make_player(20, "S", 70)), 1.00))
	# C급 상한 75, OVR 74 -> gap 1 -> 0.12
	_check("pot C ovr74 = 0.12", is_equal_approx(GrowthSystem.potential_factor(_make_player(24, "C", 74)), 0.12))

	# 액션 XP + 페널티 상한: 스파이크 5개(90) + 범실 10개(-50) -> 페널티는 -36까지만
	var p: Dictionary = _make_player(24, "B", 75)
	var row: Dictionary = {"atk_kill": 5, "atk_err": 10}
	var res: Dictionary = GrowthSystem.calc_match_xp(p, row, [])
	_check("action_xp 90", int(res["action_xp"]) == 90)
	_check("penalty capped -36", int(res["penalty"]) == -36)

	# 출전 최소 +10: 아무것도 못 해도 final >= 10 * 배수
	var res2: Dictionary = GrowthSystem.calc_match_xp(p, {}, [])
	_check("min xp floor", int(res2["final_xp"]) >= 1)

	# 미출전 0
	var res3: Dictionary = GrowthSystem.calc_match_xp(p, {"atk_kill": 5}, [], false)
	_check("not played = 0", int(res3["final_xp"]) == 0)

	# 보너스: 승리 +60
	var res4: Dictionary = GrowthSystem.calc_match_xp(p, {}, ["match_win"])
	_check("win bonus 60", int(res4["bonus_xp"]) == 60)

	# 레벨업: 1900 XP -> 2레벨, 잔여 500
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var p2: Dictionary = _make_player(20, "S", 70)
	var applied: Dictionary = GrowthSystem.apply_xp(p2, 1900, rng)
	_check("levels_up 2", int(applied["levels_up"]) == 2)
	_check("xp remainder 500", int((p2["growth"] as Dictionary)["xp"]) == 500)
	_check("level 3", int((p2["growth"] as Dictionary)["level"]) == 3)

	# 기존 세이브 호환: growth 없는 선수
	var p3: Dictionary = _make_player(26, "A", 78)
	GrowthSystem.ensure_growth(p3)
	_check("ensure_growth default", int((p3["growth"] as Dictionary)["level"]) == 1)

	# 추세 화살표
	_check("trend young S", GrowthSystem.trend_arrow(_make_player(20, "S", 70)) == "▲▲")
	_check("trend old", GrowthSystem.trend_arrow(_make_player(33, "B", 78)) == "▼")

	# 노쇠: 29세 하락 없음, 34세 하락 있음
	_check("decline 29 none", GrowthSystem.apply_season_decline(_make_player(29, "B", 78), rng).is_empty())
	_check("decline 34 some", not GrowthSystem.apply_season_decline(_make_player(34, "B", 78), rng).is_empty())

	if _fail == 0:
		print("ALL TESTS PASSED")
	else:
		push_error("%d tests failed" % _fail)
	quit(_fail)
