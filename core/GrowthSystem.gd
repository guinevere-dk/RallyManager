class_name GrowthSystem
extends RefCounted

## 선수 성장 시스템 (FM 벤치마킹 설계안 2026-12-17 기준)
## 경기 액션 XP + 실수 페널티 상한 + 나이 배수 + 잠재력 감쇠 + 레벨업 스탯 분배.
## MatchEngine.player_match_stats 행(row)을 입력으로 받으므로 엔진 수정 없이 연동 가능.
## 선수 Dictionary에 "growth" 필드를 추가한다: {xp:int, level:int, trend:String}
## 기존 세이브에 growth가 없으면 ensure_growth()가 기본값으로 초기화한다.

const XP_PER_LEVEL: int = 700  # 경기당 액션 XP 합계(~350) 기준. 설계안 100은 시즌 OVR +11로 과성장해 조정
const MIN_MATCH_XP: int = 10
const MISTAKE_CAP_RATIO: float = 0.40
const STAT_CAP: int = 96
const STAT_FLOOR: int = 30
const TACTIC_HIT_THRESHOLD: int = 3  # 경기 중 전술 성공 횟수가 이 이상이면 tactic 보너스 1회

# 액션 성공 XP (설계안 테이블)
const ACTION_XP: Dictionary = {
	"srv_ace": 28,   # 서브 에이스
	"blk": 26,       # 블로킹 득점
	"quick_kill": 22, # 속공·시간차 (엔진 미구분 시 atk_kill로 대체)
	"atk_kill": 18,  # 스파이크 득점
	"dig_ok": 10,    # 디그 성공
	"rcv_good": 10,  # 리시브 성공
	"ast": 9,        # 세터 어시스트 (엔진에 ast 추가 시 사용)
}

# 실수 페널티 (음수)
const MISTAKE_XP: Dictionary = {
	"atk_err": -5,   # 공격 범실 (차단 -6은 엔진 미구분)
	"srv_err": -6,   # 서브 미스
	"rcv_err": -6,   # 리시브 붕괴
}

# 결과·전술 보너스
const BONUS_XP: Dictionary = {
	"set_win": 20,
	"match_win": 60,
	"match_loss": 10,      # 패배 위로 XP
	"tactic": 35,          # 전술 지시 달성 (주전 공통)
	"weakness": 25,        # 약점 공략 성공 (세트당 1회 제한은 호출 측)
	"mvp_set": 25,
	"mvp_match": 50,
	"playoff": 150,
	"champion": 300,
}

# 잠재력 등급별 PA 상한 (OVR 기준)
const POTENTIAL_CAP: Dictionary = {
	"S": 93, "A": 87, "B": 81, "C": 75,
}

# 레벨업 스탯 분배 가중치 (포지션별, 합 100)
const LEVELUP_WEIGHTS: Dictionary = {
	"OH": {"pwr": 30, "tec": 15, "rcv": 20, "dig": 10, "jmp": 10, "spd": 8, "srv": 7},
	"OP": {"pwr": 35, "srv": 15, "blk": 12, "jmp": 13, "tec": 15, "spd": 10},
	"MB": {"blk": 32, "jmp": 18, "pwr": 15, "spd": 13, "srv": 10, "tec": 12},
	"S": {"set": 35, "vis": 25, "dig": 12, "srv": 10, "cmp": 10, "spd": 8},
	"L": {"rcv": 32, "dig": 30, "spd": 18, "cmp": 12, "vis": 8},
}

# 노쇠 하락 순서: 신체 -> 기술 -> 멘탈 유지
const DECLINE_STATS: Array[String] = ["jmp", "spd", "sta", "pwr", "srv"]


static func ensure_growth(p: Dictionary) -> Dictionary:
	if not p.has("growth") or typeof(p["growth"]) != TYPE_DICTIONARY:
		p["growth"] = {"xp": 0, "level": 1, "trend": "-"}
	var g: Dictionary = p["growth"] as Dictionary
	g["xp"] = int(g.get("xp", 0))
	g["level"] = maxi(1, int(g.get("level", 1)))
	return g


# 포지션별 OVR 가중치 (합 100) — 리베로/세터 등 비공격 포지션 왜곡 방지
const OVR_WEIGHTS: Dictionary = {
	"OH": {"pwr": 25, "tec": 14, "rcv": 18, "dig": 10, "jmp": 10, "spd": 8, "srv": 8, "blk": 7},
	"OP": {"pwr": 28, "srv": 14, "blk": 12, "jmp": 14, "tec": 14, "spd": 10, "dig": 8},
	"MB": {"blk": 30, "jmp": 18, "pwr": 16, "spd": 12, "srv": 10, "tec": 8, "cmp": 6},
	"S": {"set": 34, "vis": 22, "dig": 10, "srv": 10, "cmp": 10, "spd": 8, "blk": 6},
	"L": {"rcv": 34, "dig": 30, "spd": 16, "cmp": 12, "vis": 8},
}


static func calc_ovr_float(p: Dictionary) -> float:
	var st: Dictionary = p.get("stats", {}) as Dictionary
	var pos_key: String = str(p.get("pos", "OH"))
	var weights: Dictionary = OVR_WEIGHTS.get(pos_key, {}) as Dictionary
	if weights.is_empty():
		var sum_fallback: float = 0.0
		for sk in ["pwr", "rcv", "set", "blk", "srv", "spd"]:
			sum_fallback += float(st.get(sk, 70))
		return sum_fallback / 6.0
	var weighted_sum: float = 0.0
	var weight_total: float = 0.0
	for sk_var in weights.keys():
		var sk: String = str(sk_var)
		var w: float = float(weights[sk_var])
		weighted_sum += float(st.get(sk, 68)) * w
		weight_total += w
	return weighted_sum / maxf(1.0, weight_total)


static func calc_ovr(p: Dictionary) -> int:
	return roundi(calc_ovr_float(p))


static func age_multiplier(age: int) -> float:
	if age <= 21:
		return 1.45
	if age <= 25:
		return 1.20
	if age <= 29:
		return 0.70
	if age <= 32:
		return 0.30
	return 0.10


static func potential_factor(p: Dictionary) -> float:
	var cap: int = int(POTENTIAL_CAP.get(str(p.get("potential", "B")), 81))
	var gap: int = cap - calc_ovr(p)
	if gap >= 16:
		return 1.00
	if gap >= 9:
		return 0.80
	if gap >= 4:
		return 0.45
	return 0.12


## 엔진 성장 신호(growth_signals 한쪽)를 보너스 키 목록으로 변환.
## sig = {tactic_hits:int, weakness_count:int} (weakness_count는 세트당 1회 제한이 이미 적용된 세트 수)
## tactic은 임계치 이상이면 1회(+35), weakness는 달성 세트 수만큼(+25 x N, 최대 5세트).
static func bonus_keys_from_signals(sig: Dictionary) -> Array:
	var keys: Array = []
	if int(sig.get("tactic_hits", 0)) >= TACTIC_HIT_THRESHOLD:
		keys.append("tactic")
	var wk: int = clampi(int(sig.get("weakness_count", 0)), 0, 5)
	for i in range(wk):
		keys.append("weakness")
	return keys


## 경기 1회분 XP 계산. row = MatchEngine.player_match_stats[pid]
## bonus_keys = ["match_win", "tactic", ...] 해당 보너스 키 목록
## 반환: {action_xp, penalty, bonus_xp, final_xp}
static func calc_match_xp(p: Dictionary, row: Dictionary, bonus_keys: Array, played: bool = true) -> Dictionary:
	var action_xp: int = 0
	for k_var in ACTION_XP.keys():
		var k: String = str(k_var)
		action_xp += int(row.get(k, 0)) * int(ACTION_XP[k])
	var penalty_raw: int = 0
	for k_var in MISTAKE_XP.keys():
		var k: String = str(k_var)
		penalty_raw += int(row.get(k, 0)) * int(MISTAKE_XP[k])
	# 실수 페널티는 성공 XP의 40%까지만 차감 (유망주 보호)
	var penalty: int = maxi(penalty_raw, -int(floor(float(action_xp) * MISTAKE_CAP_RATIO)))
	var bonus_xp: int = 0
	for bk_var in bonus_keys:
		bonus_xp += int(BONUS_XP.get(str(bk_var), 0))
	var raw: int = action_xp + penalty + bonus_xp
	var match_xp: int = maxi(MIN_MATCH_XP, raw) if played else 0
	var final_xp: int = roundi(float(match_xp) * age_multiplier(int(p.get("age", 24))) * potential_factor(p))
	return {"action_xp": action_xp, "penalty": penalty, "bonus_xp": bonus_xp, "final_xp": final_xp}


## XP를 선수에게 적용하고 레벨업 시 스탯 분배. rng는 테스트 재현용(선택).
## 반환: {gained, levels_up, stat_ups:{스탯:상승량}, ovr_before, ovr_after}
static func apply_xp(p: Dictionary, gained: int, rng: RandomNumberGenerator = null) -> Dictionary:
	var g: Dictionary = ensure_growth(p)
	var ovr_before: int = calc_ovr(p)
	g["xp"] = int(g["xp"]) + gained
	var levels_up: int = 0
	var stat_ups: Dictionary = {}
	while int(g["xp"]) >= XP_PER_LEVEL:
		g["xp"] = int(g["xp"]) - XP_PER_LEVEL
		g["level"] = int(g["level"]) + 1
		levels_up += 1
		var roll_up: float = rng.randf() if rng != null else randf()
		var ups: int = 2 if roll_up < 0.35 else 1
		for i in range(ups):
			var sk: String = _pick_levelup_stat(str(p.get("pos", "OH")), rng)
			var st: Dictionary = p.get("stats", {}) as Dictionary
			var cur: int = int(st.get(sk, 70))
			if cur < STAT_CAP:
				st[sk] = mini(STAT_CAP, cur + 1)
				stat_ups[sk] = int(stat_ups.get(sk, 0)) + 1
			p["stats"] = st
	g["trend"] = trend_arrow(p)
	p["growth"] = g
	return {
		"gained": gained, "levels_up": levels_up, "stat_ups": stat_ups,
		"ovr_before": ovr_before, "ovr_after": calc_ovr(p),
	}


static func _pick_levelup_stat(pos: String, rng: RandomNumberGenerator = null) -> String:
	var weights: Dictionary = LEVELUP_WEIGHTS.get(pos, LEVELUP_WEIGHTS["OH"]) as Dictionary
	var roll: int = (rng.randi_range(1, 100) if rng != null else randi_range(1, 100))
	var acc: int = 0
	for k_var in weights.keys():
		acc += int(weights[k_var])
		if roll <= acc:
			return str(k_var)
	return str(weights.keys()[0])


## 추세 화살표: ▲▲ 급성장 / ▲ 상승 / – 유지 / ▼ 하락
static func trend_arrow(p: Dictionary) -> String:
	var age: int = int(p.get("age", 24))
	var pot: String = str(p.get("potential", "B"))
	if age >= 30:
		return "▼"
	if age <= 23 and (pot == "S" or pot == "A") and potential_factor(p) >= 0.80:
		return "▲▲"
	if age <= 27 and potential_factor(p) >= 0.45:
		return "▲"
	return "-"


## 시즌 종료 노쇠 적용: 30세+ 신체 스탯 하락. 반환: 하락 내역
static func apply_season_decline(p: Dictionary, rng: RandomNumberGenerator = null) -> Dictionary:
	var age: int = int(p.get("age", 24))
	var drops: Dictionary = {}
	if age < 30:
		return drops
	var points: int = 1 if age <= 32 else 2
	var st: Dictionary = p.get("stats", {}) as Dictionary
	for i in range(points):
		var sk: String = DECLINE_STATS[(rng.randi_range(0, 2) if rng != null else randi_range(0, 2))]
		var cur: int = int(st.get(sk, 70))
		if cur > STAT_FLOOR:
			st[sk] = cur - 1
			drops[sk] = int(drops.get(sk, 0)) + 1
	p["stats"] = st
	var g: Dictionary = ensure_growth(p)
	g["trend"] = trend_arrow(p)
	p["growth"] = g
	return drops
