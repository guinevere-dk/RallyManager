class_name LeagueRosterDB
extends RefCounted

## 남녀 프로배구 오마주 선수 아키타입 데이터베이스 (UI 참조 금지 순수 데이터)
## 실제 선수 실명/등번호를 사용하지 않고 스타일·별명 기반 오마주 캐릭터와 세부 능력치 보정치를 제공합니다.

const WOMEN_ARCHETYPES: Array[Dictionary] = [
	# --- OH (아웃사이드 히터, 10명) ---
	{"name": "김여제", "nickname": "식빵여제", "pos": "OH", "stat_offsets": {"pwr": 8, "tec": 9, "clt": 10, "rcv": 5, "vis": 7}, "traits": ["clutch_heart", "mood_maker"], "hair": 4},
	{"name": "강소라", "nickname": "소라포", "pos": "OH", "stat_offsets": {"pwr": 7, "srv": 6, "rcv": 4, "jmp": 5}, "traits": ["block_killer"], "hair": 2},
	{"name": "박정아라", "nickname": "클러치박", "pos": "OH", "stat_offsets": {"clt": 11, "pwr": 6, "blk": 6, "cmp": 7}, "traits": ["clutch_heart"], "hair": 4},
	{"name": "이소영진", "nickname": "소영선배", "pos": "OH", "stat_offsets": {"rcv": 8, "dig": 7, "tec": 6, "cmp": 6}, "traits": ["mood_maker"], "hair": 5},
	{"name": "표승주아", "nickname": "살림꾼", "pos": "OH", "stat_offsets": {"rcv": 7, "dig": 5, "foc": 7, "srv": 4}, "traits": [], "hair": 2},
	{"name": "정지윤서", "nickname": "고공폭격", "pos": "OH", "stat_offsets": {"pwr": 8, "jmp": 8, "blk": 5, "rcv": -4}, "traits": ["block_killer"], "hair": 4},
	{"name": "한송희", "nickname": "윙블로커", "pos": "OH", "stat_offsets": {"blk": 8, "tec": 5, "rcv": 5, "vis": 5}, "traits": [], "hair": 3},
	{"name": "유서연하", "nickname": "날쌘돌이", "pos": "OH", "stat_offsets": {"spd": 8, "tec": 7, "rcv": 6, "dig": 5}, "traits": [], "hair": 4},
	{"name": "권민지혜", "nickname": "강타루키", "pos": "OH", "stat_offsets": {"pwr": 7, "jmp": 7, "srv": 5, "cmp": -3}, "traits": ["glass_mental"], "hair": 1},
	{"name": "산타나린", "nickname": "테크니션", "pos": "OH", "stat_offsets": {"tec": 9, "rcv": 7, "vis": 6, "dig": 4}, "traits": [], "hair": 5},

	# --- OP (아포짓 스파이커, 7명) ---
	{"name": "메가트론", "nickname": "아시아특급", "pos": "OP", "stat_offsets": {"pwr": 10, "jmp": 9, "srv": 7, "blk": 5}, "traits": ["clutch_heart"], "hair": 5},
	{"name": "야스민하", "nickname": "대포알", "pos": "OP", "stat_offsets": {"pwr": 11, "srv": 10, "jmp": 7, "sta": -4}, "traits": ["block_killer"], "hair": 4},
	{"name": "문정원서", "nickname": "서브여왕", "pos": "OP", "stat_offsets": {"srv": 12, "rcv": 8, "dig": 7, "foc": 7}, "traits": ["onepoint_server"], "hair": 4},
	{"name": "김희진아", "nickname": "올라운드포", "pos": "OP", "stat_offsets": {"pwr": 7, "blk": 6, "srv": 5, "vis": 5}, "traits": [], "hair": 2},
	{"name": "벨라소피", "nickname": "쌍포에이스", "pos": "OP", "stat_offsets": {"pwr": 9, "tec": 7, "clt": 7, "sta": 5}, "traits": ["clutch_heart"], "hair": 3},
	{"name": "황연주리", "nickname": "꽃사슴", "pos": "OP", "stat_offsets": {"tec": 8, "vis": 8, "srv": 6, "cmp": 6}, "traits": ["onepoint_server"], "hair": 4},
	{"name": "모마레아", "nickname": "강심장외인", "pos": "OP", "stat_offsets": {"pwr": 10, "jmp": 8, "clt": 9, "foc": 5}, "traits": ["clutch_heart"], "hair": 4},

	# --- MB (미들 블로커, 8명) ---
	{"name": "양거탑", "nickname": "거미손", "pos": "MB", "stat_offsets": {"blk": 12, "vis": 8, "tec": 7, "jmp": 4}, "traits": ["block_killer"], "hair": 4},
	{"name": "이다현서", "nickname": "이동공격수", "pos": "MB", "stat_offsets": {"spd": 10, "jmp": 8, "blk": 7, "pwr": 5}, "traits": ["mood_maker"], "hair": 4},
	{"name": "김수지아", "nickname": "배구교과서", "pos": "MB", "stat_offsets": {"blk": 9, "vis": 8, "cmp": 8, "srv": 5}, "traits": [], "hair": 3},
	{"name": "박은진솔", "nickname": "빠른속공", "pos": "MB", "stat_offsets": {"spd": 8, "blk": 8, "jmp": 6, "foc": 5}, "traits": [], "hair": 5},
	{"name": "정호영란", "nickname": "하이타워", "pos": "MB", "stat_offsets": {"blk": 10, "jmp": 9, "pwr": 6, "cmp": -3}, "traits": ["block_killer"], "hair": 4},
	{"name": "배유나희", "nickname": "베테랑미들", "pos": "MB", "stat_offsets": {"tec": 8, "vis": 7, "blk": 7, "dig": 5}, "traits": [], "hair": 3},
	{"name": "이주아린", "nickname": "탄력속공", "pos": "MB", "stat_offsets": {"jmp": 9, "spd": 8, "blk": 6, "sta": 5}, "traits": ["mood_maker"], "hair": 2},
	{"name": "최정민서", "nickname": "수비형미들", "pos": "MB", "stat_offsets": {"blk": 8, "dig": 6, "foc": 6, "srv": 4}, "traits": [], "hair": 4},

	# --- S (세터, 6명) ---
	{"name": "이다솜", "nickname": "왼손마술사", "pos": "S", "stat_offsets": {"set": 10, "vis": 9, "spd": 6, "blk": 4}, "traits": [], "hair": 4},
	{"name": "김다인서", "nickname": "현대야전", "pos": "S", "stat_offsets": {"set": 9, "cmp": 8, "foc": 7, "dig": 5}, "traits": ["clutch_heart"], "hair": 4},
	{"name": "염혜선희", "nickname": "명품토스", "pos": "S", "stat_offsets": {"set": 10, "vis": 8, "srv": 6, "sta": 6}, "traits": ["mood_maker"], "hair": 3},
	{"name": "안혜진아", "nickname": "서브세터", "pos": "S", "stat_offsets": {"srv": 9, "set": 8, "dig": 6, "spd": 5}, "traits": ["onepoint_server"], "hair": 2},
	{"name": "김지원연", "nickname": "돌파세터", "pos": "S", "stat_offsets": {"set": 8, "spd": 8, "vis": 7, "cmp": 5}, "traits": [], "hair": 5},
	{"name": "이윤정하", "nickname": "정교한손", "pos": "S", "stat_offsets": {"set": 9, "foc": 7, "dig": 6, "vis": 6}, "traits": [], "hair": 4},

	# --- L (리베로, 5명) ---
	{"name": "임명옥희", "nickname": "철벽수비", "pos": "L", "stat_offsets": {"rcv": 12, "dig": 12, "cmp": 9, "spd": 7}, "traits": ["clutch_heart"], "hair": 3},
	{"name": "김연견서", "nickname": "거미줄디그", "pos": "L", "stat_offsets": {"dig": 12, "spd": 9, "rcv": 8, "foc": 7}, "traits": ["mood_maker"], "hair": 4},
	{"name": "오지영하", "nickname": "파이팅디거", "pos": "L", "stat_offsets": {"dig": 10, "rcv": 9, "sta": 8, "clt": 6}, "traits": ["mood_maker"], "hair": 2},
	{"name": "노란별", "nickname": "슈퍼세이버", "pos": "L", "stat_offsets": {"dig": 11, "spd": 8, "rcv": 8, "vis": 5}, "traits": [], "hair": 5},
	{"name": "한다혜린", "nickname": "안정리시브", "pos": "L", "stat_offsets": {"rcv": 11, "foc": 8, "dig": 8, "cmp": 6}, "traits": [], "hair": 4}
]

const MEN_ARCHETYPES: Array[Dictionary] = [
	# --- OH (아웃사이드 히터, 10명) ---
	{"name": "정지석진", "nickname": "올라운더", "pos": "OH", "stat_offsets": {"pwr": 8, "rcv": 8, "blk": 7, "srv": 7}, "traits": ["clutch_heart"], "hair": 3},
	{"name": "허수봉우", "nickname": "스카이봉", "pos": "OH", "stat_offsets": {"pwr": 9, "jmp": 10, "srv": 8, "clt": 7}, "traits": ["block_killer"], "hair": 1},
	{"name": "레오나르", "nickname": "폭격기", "pos": "OH", "stat_offsets": {"pwr": 12, "jmp": 11, "srv": 9, "clt": 8}, "traits": ["clutch_heart"], "hair": 6},
	{"name": "나경복희", "nickname": "타점왕", "pos": "OH", "stat_offsets": {"pwr": 9, "jmp": 8, "srv": 7, "vis": 5}, "traits": [], "hair": 3},
	{"name": "곽승석진", "nickname": "리시브장인", "pos": "OH", "stat_offsets": {"rcv": 10, "dig": 9, "tec": 7, "cmp": 8}, "traits": ["mood_maker"], "hair": 2},
	{"name": "전광인수", "nickname": "만능날개", "pos": "OH", "stat_offsets": {"rcv": 8, "pwr": 7, "dig": 7, "foc": 6}, "traits": [], "hair": 1},
	{"name": "김지한결", "nickname": "영건에이스", "pos": "OH", "stat_offsets": {"pwr": 8, "jmp": 8, "srv": 6, "spd": 6}, "traits": [], "hair": 3},
	{"name": "송명근호", "nickname": "파워윙", "pos": "OH", "stat_offsets": {"pwr": 9, "srv": 6, "jmp": 6, "rcv": -3}, "traits": ["glass_mental"], "hair": 2},
	{"name": "임성진우", "nickname": "밸런스윙", "pos": "OH", "stat_offsets": {"rcv": 7, "tec": 7, "srv": 6, "dig": 5}, "traits": [], "hair": 3},
	{"name": "바야르산", "nickname": "몽골특급", "pos": "OH", "stat_offsets": {"pwr": 10, "jmp": 10, "blk": 6, "sta": 6}, "traits": ["block_killer"], "hair": 1},

	# --- OP (아포짓 스파이커, 7명) ---
	{"name": "문성민혁", "nickname": "왼손대포", "pos": "OP", "stat_offsets": {"pwr": 11, "srv": 10, "clt": 8, "jmp": 6}, "traits": ["clutch_heart"], "hair": 1},
	{"name": "임동혁진", "nickname": "토종거포", "pos": "OP", "stat_offsets": {"pwr": 10, "jmp": 9, "tec": 6, "blk": 6}, "traits": ["block_killer"], "hair": 3},
	{"name": "박철우성", "nickname": "베테랑포", "pos": "OP", "stat_offsets": {"tec": 9, "pwr": 8, "cmp": 9, "clt": 8}, "traits": ["clutch_heart"], "hair": 2},
	{"name": "비예나스", "nickname": "고공레이저", "pos": "OP", "stat_offsets": {"pwr": 10, "tec": 8, "srv": 7, "sta": 8}, "traits": ["clutch_heart"], "hair": 3},
	{"name": "러셀리온", "nickname": "강서브폭격", "pos": "OP", "stat_offsets": {"srv": 12, "pwr": 10, "jmp": 7, "cmp": -3}, "traits": ["onepoint_server"], "hair": 6},
	{"name": "카일론", "nickname": "고공망치", "pos": "OP", "stat_offsets": {"pwr": 11, "jmp": 9, "blk": 7, "foc": 4}, "traits": [], "hair": 1},
	{"name": "조재성호", "nickname": "스핀서버", "pos": "OP", "stat_offsets": {"srv": 9, "pwr": 7, "spd": 6, "tec": 5}, "traits": ["onepoint_server"], "hair": 2},

	# --- MB (미들 블로커, 8명) ---
	{"name": "신영석산", "nickname": "통곡의벽", "pos": "MB", "stat_offsets": {"blk": 12, "jmp": 8, "pwr": 7, "vis": 6}, "traits": ["block_killer"], "hair": 1},
	{"name": "최민호산", "nickname": "속공장인", "pos": "MB", "stat_offsets": {"blk": 9, "spd": 8, "pwr": 7, "foc": 6}, "traits": [], "hair": 2},
	{"name": "김규민석", "nickname": "스마트월", "pos": "MB", "stat_offsets": {"blk": 9, "vis": 8, "srv": 6, "tec": 5}, "traits": [], "hair": 3},
	{"name": "박상하늘", "nickname": "리딩블록", "pos": "MB", "stat_offsets": {"blk": 10, "vis": 7, "cmp": 6, "jmp": 5}, "traits": ["block_killer"], "hair": 2},
	{"name": "이상현호", "nickname": "점프미들", "pos": "MB", "stat_offsets": {"jmp": 10, "blk": 8, "spd": 7, "pwr": 5}, "traits": [], "hair": 1},
	{"name": "박진우성", "nickname": "철옹성", "pos": "MB", "stat_offsets": {"blk": 9, "sta": 7, "foc": 6, "dig": 4}, "traits": [], "hair": 6},
	{"name": "김민재혁", "nickname": "파워속공", "pos": "MB", "stat_offsets": {"pwr": 8, "jmp": 9, "blk": 8, "srv": 5}, "traits": ["mood_maker"], "hair": 3},
	{"name": "진성태호", "nickname": "투지미들", "pos": "MB", "stat_offsets": {"blk": 8, "sta": 8, "srv": 5, "clt": 5}, "traits": [], "hair": 1},

	# --- S (세터, 6명) ---
	{"name": "한선수현", "nickname": "국대야전", "pos": "S", "stat_offsets": {"set": 12, "vis": 10, "cmp": 9, "foc": 8}, "traits": ["clutch_heart"], "hair": 3},
	{"name": "황택의진", "nickname": "강서브세터", "pos": "S", "stat_offsets": {"srv": 10, "set": 9, "vis": 8, "pwr": 5}, "traits": ["onepoint_server"], "hair": 1},
	{"name": "유광우진", "nickname": "백전노장", "pos": "S", "stat_offsets": {"set": 10, "vis": 9, "cmp": 9, "dig": 5}, "traits": [], "hair": 2},
	{"name": "한태준호", "nickname": "차세대야전", "pos": "S", "stat_offsets": {"set": 9, "spd": 8, "dig": 7, "vis": 7}, "traits": ["mood_maker"], "hair": 3},
	{"name": "노재욱성", "nickname": "장신세터", "pos": "S", "stat_offsets": {"set": 8, "blk": 7, "jmp": 6, "vis": 7}, "traits": [], "hair": 2},
	{"name": "이민규진", "nickname": "템포마스터", "pos": "S", "stat_offsets": {"set": 9, "spd": 7, "foc": 7, "cmp": 6}, "traits": [], "hair": 1},

	# --- L (리베로, 5명) ---
	{"name": "여오현수", "nickname": "월드디거", "pos": "L", "stat_offsets": {"dig": 13, "rcv": 11, "spd": 9, "cmp": 10}, "traits": ["mood_maker"], "hair": 2},
	{"name": "정민수호", "nickname": "고공디거", "pos": "L", "stat_offsets": {"dig": 11, "rcv": 10, "foc": 8, "spd": 7}, "traits": [], "hair": 1},
	{"name": "박경민재", "nickname": "빛속수비", "pos": "L", "stat_offsets": {"spd": 10, "dig": 11, "rcv": 9, "vis": 6}, "traits": ["clutch_heart"], "hair": 3},
	{"name": "오은렬진", "nickname": "허슬리베로", "pos": "L", "stat_offsets": {"dig": 10, "sta": 9, "rcv": 9, "clt": 6}, "traits": ["mood_maker"], "hair": 6},
	{"name": "조국기찬", "nickname": "안정수비", "pos": "L", "stat_offsets": {"rcv": 10, "dig": 9, "cmp": 8, "foc": 7}, "traits": [], "hair": 2}
]


static func normalize_division(division: String) -> String:
	return "men" if division == "men" else "women"


static func get_division_label(division: String) -> String:
	return "남자부 리그" if normalize_division(division) == "men" else "여자부 리그"


static func get_archetypes(division: String) -> Array[Dictionary]:
	return MEN_ARCHETYPES if normalize_division(division) == "men" else WOMEN_ARCHETYPES


static func get_default_hair(division: String, seed_idx: int) -> int:
	var women_pool: Array[int] = [4, 5, 2, 4, 3, 1]
	var men_pool: Array[int] = [1, 3, 2, 6, 1, 3]
	var pool: Array[int] = men_pool if normalize_division(division) == "men" else women_pool
	return pool[absi(seed_idx) % pool.size()]


static func pick_archetype(division: String, pos: String, seed_idx: int, used_names: Dictionary = {}) -> Dictionary:
	var pool: Array[Dictionary] = get_archetypes(division)
	var matches: Array[Dictionary] = []
	for a in pool:
		if str(a.get("pos", "")) == pos:
			matches.append(a)
	if matches.is_empty():
		matches = pool

	var start: int = absi(seed_idx) % matches.size()
	for offset in range(matches.size()):
		var cand: Dictionary = matches[(start + offset) % matches.size()]
		var cname: String = str(cand.get("name", ""))
		if not used_names.has(cname):
			used_names[cname] = true
			return cand.duplicate(true)

	# 8개 구단 + FA/신인으로 동일 포지션 풀이 소진되면 변형 접미사 대신 다른 엔트리에 넘버링 최소화(별명 유지)
	var fallback: Dictionary = matches[start].duplicate(true)
	var base_name: String = str(fallback.get("name", "선수"))
	var suffix_idx: int = 2
	while used_names.has("%s%d" % [base_name, suffix_idx]) and suffix_idx < 20:
		suffix_idx += 1
	fallback["name"] = "%s%d" % [base_name, suffix_idx] if used_names.has(base_name) else base_name
	used_names[str(fallback["name"])] = true
	return fallback


static func apply_archetype_to_stats(base_stats: Dictionary, archetype: Dictionary) -> Dictionary:
	var out: Dictionary = base_stats.duplicate(true)
	if archetype.is_empty():
		return out
	var offsets: Dictionary = archetype.get("stat_offsets", {}) as Dictionary
	for k_var in offsets.keys():
		var sk: String = str(k_var)
		var cur_v: int = int(out.get(sk, 65))
		var delta: int = int(offsets.get(sk, 0))
		out[sk] = clampi(cur_v + delta, 35, 97)
	return out
