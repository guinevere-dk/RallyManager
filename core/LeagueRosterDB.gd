class_name LeagueRosterDB
extends RefCounted

## 남녀 프로배구 오마주 로스터 & 아키타입 DB (data/RosterData.json 기반, UI 참조 금지)
## 여자 1부 7팀(105명) + 남자 1부 7팀(105명) + 드래프트 풀(여자 16 / 남자 18) = 총 244명 수록

const ROSTER_DATA_PATH: String = "res://data/RosterData.json"

static var _loaded: bool = false
static var _cache: Dictionary = {}

# 홈 구단 창단용 오마주 보조 풀 (7개 기존 구단 주전과 겹치지 않는 창단 로스터)
const HOME_WOMEN_EXTRA: Array[Dictionary] = [
	{"name": "김서연", "nickname": "신생에이스", "pos": "OH", "age": 22, "appearance": {"body": "tall", "skin": 0, "hair": 3, "hair_color": 0, "accessory": 0, "arm_sleeve": true, "face_type": 2, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"pwr": 3, "tec": 2, "clt": 2, "rcv": 2, "srv": 2, "jmp": 3}, "traits": ["clutch_heart"], "display_traits": ["신생에이스"], "bio": "창단 팀 공격의 선봉에 서는 젊은 날개 공격수"},
	{"name": "이채원", "nickname": "블루캐논", "pos": "OP", "age": 24, "appearance": {"body": "tall", "skin": 0, "hair": 9, "hair_color": 3, "accessory": 0, "arm_sleeve": true, "face_type": 2, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"pwr": 4, "srv": 3, "jmp": 3, "blk": 1}, "traits": ["onepoint_server"], "display_traits": ["블루캐논"], "bio": "강력한 백어택과 스파이크 서브를 구사하는 아포짓"},
	{"name": "박지현", "nickname": "스마트야전", "pos": "S", "age": 23, "appearance": {"body": "avg", "skin": 1, "hair": 11, "hair_color": 1, "accessory": 0, "arm_sleeve": false, "face_type": 1, "hair_pin": true, "knee_pad": false, "curated": true}, "stat_offsets": {"tec": 3, "vis": 4, "set": 4, "cmp": 3, "dig": 2}, "traits": ["mood_maker"], "display_traits": ["스마트야전"], "bio": "빠른 세트 플레이로 팀 공격 템포를 조율하는 세터"},
	{"name": "정민서", "nickname": "아이언월", "pos": "MB", "age": 25, "appearance": {"body": "tall", "skin": 1, "hair": 6, "hair_color": 0, "accessory": 0, "arm_sleeve": false, "face_type": 2, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"blk": 4, "jmp": 3, "pwr": 2, "spd": 1}, "traits": ["block_killer"], "display_traits": ["아이언월"], "bio": "높은 타점의 리딩 블로킹으로 중앙을 지키는 미들블로커"},
	{"name": "최유진", "nickname": "허슬리베로", "pos": "L", "age": 24, "appearance": {"body": "compact", "skin": 1, "hair": 7, "hair_color": 2, "accessory": 0, "arm_sleeve": false, "face_type": 0, "hair_pin": true, "knee_pad": true, "curated": true}, "stat_offsets": {"rcv": 4, "dig": 4, "spd": 4, "cmp": 3, "srv": -5, "pwr": -3, "blk": -5}, "traits": ["mood_maker"], "display_traits": ["허슬리베로"], "bio": "코트 전역을 커버하며 디그를 걷어 올리는 수비 사령관"},
	{"name": "송하은", "nickname": "수비형날개", "pos": "OH", "age": 26, "appearance": {"body": "avg", "skin": 0, "hair": 12, "hair_color": 0, "accessory": 0, "arm_sleeve": false, "face_type": 3, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"rcv": 3, "dig": 3, "tec": 2, "cmp": 2}, "traits": [], "display_traits": ["수비안정"], "bio": "안정적인 리시브로 세터의 볼 배급을 돕는 살림꾼 OH"},
	{"name": "유아라", "nickname": "이동속공", "pos": "MB", "age": 22, "appearance": {"body": "tall", "skin": 1, "hair": 10, "hair_color": 4, "accessory": 0, "arm_sleeve": false, "face_type": 0, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"spd": 3, "jmp": 3, "blk": 2, "pwr": 2}, "traits": [], "display_traits": ["이동공격"], "bio": "기동력 있는 외발 이동공격이 강점인 젊은 미들"},
	{"name": "한지효", "nickname": "서브스페셜", "pos": "OP", "age": 21, "appearance": {"body": "avg", "skin": 0, "hair": 8, "hair_color": 6, "accessory": 0, "arm_sleeve": true, "face_type": 2, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"srv": 4, "pwr": 2, "foc": 2}, "traits": ["onepoint_server"], "display_traits": ["원포인트서버"], "bio": "교체 투입 시 강한 플로터·스파이크 서브로 흐름을 흔드는 조커"},
	{"name": "강보민", "nickname": "백업야전", "pos": "S", "age": 20, "appearance": {"body": "avg", "skin": 0, "hair": 13, "hair_color": 1, "accessory": 0, "arm_sleeve": false, "face_type": 1, "hair_pin": false, "knee_pad": false, "curated": true}, "stat_offsets": {"set": 2, "vis": 2, "spd": 2}, "traits": [], "display_traits": ["더블스위치"], "bio": "더블 스위치와 경기 막판 템포 변화를 책임지는 백업 세터"},
	{"name": "신혜주", "nickname": "유망날개", "pos": "OH", "age": 19, "appearance": {"body": "slim", "skin": 1, "hair": 9, "hair_color": 2, "accessory": 0, "arm_sleeve": false, "face_type": 0, "hair_pin": true, "knee_pad": true, "curated": true}, "stat_offsets": {"pwr": 2, "jmp": 3, "srv": 1}, "traits": ["glass_mental"], "display_traits": ["타점잠재력"], "bio": "탄력과 파워를 겸비했으나 큰 경기 경험 축적이 필요한 신예"},
	{"name": "오서현", "nickname": "수비조커", "pos": "OH", "age": 23, "appearance": {"body": "compact", "skin": 0, "hair": 6, "hair_color": 2, "accessory": 0, "arm_sleeve": false, "face_type": 1, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"rcv": 3, "dig": 3, "spd": 2}, "traits": [], "display_traits": ["원포인트수비"], "bio": "후위 리시브 안정화가 필요할 때 투입되는 수비 특화 윙"},
	{"name": "윤다슬", "nickname": "높이벽", "pos": "MB", "age": 24, "appearance": {"body": "tall", "skin": 2, "hair": 3, "hair_color": 2, "accessory": 0, "arm_sleeve": false, "face_type": 2, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"blk": 3, "jmp": 3, "pwr": 1}, "traits": ["block_killer"], "display_traits": ["원포인트블록"], "bio": "상대 주포를 묶기 위해 전위 투입되는 장신 백업 미들"},
	{"name": "조하린", "nickname": "속공조커", "pos": "MB", "age": 20, "appearance": {"body": "tall", "skin": 0, "hair": 11, "hair_color": 3, "accessory": 0, "arm_sleeve": false, "face_type": 0, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"spd": 3, "blk": 2, "sta": 3}, "traits": [], "display_traits": ["이동속공"], "bio": "빠른 스텝으로 이동공격과 추격 블로킹을 소화하는 미들"},
	{"name": "배소영", "nickname": "세컨드리베로", "pos": "L", "age": 22, "appearance": {"body": "compact", "skin": 1, "hair": 13, "hair_color": 0, "accessory": 1, "arm_sleeve": false, "face_type": 3, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"dig": 4, "rcv": 2, "spd": 3, "srv": -5, "pwr": -3, "blk": -5}, "traits": ["mood_maker"], "display_traits": ["디그스페셜"], "bio": "디그 상황에서 뛰어난 반사신경을 보여주는 백업 리베로"}
]

const HOME_MEN_EXTRA: Array[Dictionary] = [
	{"name": "김태훈", "nickname": "블루에이스", "pos": "OH", "age": 23, "appearance": {"body": "tall", "skin": 1, "hair": 0, "hair_color": 0, "accessory": 0, "arm_sleeve": true, "face_type": 2, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"pwr": 3, "jmp": 3, "rcv": 2, "clt": 2}, "traits": ["clutch_heart"], "display_traits": ["블루에이스"], "bio": "높은 타점의 직선·대각 스파이크로 득점을 이끄는 주포"},
	{"name": "이도윤", "nickname": "고공아포짓", "pos": "OP", "age": 25, "appearance": {"body": "tall", "skin": 2, "hair": 2, "hair_color": 1, "accessory": 0, "arm_sleeve": true, "face_type": 2, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"pwr": 4, "srv": 4, "jmp": 3, "blk": 2}, "traits": ["onepoint_server"], "display_traits": ["스핀서버"], "bio": "강력한 스핀 서브와 라이트 백어택을 책임지는 아포짓"},
	{"name": "박현서", "nickname": "야전사령관", "pos": "S", "age": 24, "appearance": {"body": "avg", "skin": 0, "hair": 1, "hair_color": 0, "accessory": 0, "arm_sleeve": false, "face_type": 1, "hair_pin": false, "knee_pad": false, "curated": true}, "stat_offsets": {"tec": 3, "vis": 4, "set": 4, "cmp": 3}, "traits": ["mood_maker"], "display_traits": ["안정토스"], "bio": "정교한 사이드·백토스로 공격수들의 타점을 살리는 세터"},
	{"name": "정우성", "nickname": "중앙방패", "pos": "MB", "age": 26, "appearance": {"body": "tall", "skin": 1, "hair": 13, "hair_color": 0, "accessory": 0, "arm_sleeve": false, "face_type": 2, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"blk": 4, "jmp": 3, "pwr": 2}, "traits": ["block_killer"], "display_traits": ["셧아웃전문"], "bio": "상대 세터의 손끝을 읽고 따라가는 리딩 블로커"},
	{"name": "최건우", "nickname": "철벽디거", "pos": "L", "age": 25, "appearance": {"body": "compact", "skin": 1, "hair": 0, "hair_color": 2, "accessory": 1, "arm_sleeve": false, "face_type": 0, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"rcv": 4, "dig": 4, "spd": 4, "cmp": 3, "srv": -5, "pwr": -3, "blk": -5}, "traits": ["mood_maker"], "display_traits": ["철벽디그"], "bio": "강타를 온몸으로 받아내 반격의 시발점이 되는 리베로"},
	{"name": "송민호", "nickname": "살림날개", "pos": "OH", "age": 27, "appearance": {"body": "avg", "skin": 1, "hair": 2, "hair_color": 2, "accessory": 0, "arm_sleeve": false, "face_type": 3, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"rcv": 3, "dig": 3, "tec": 2, "cmp": 2}, "traits": [], "display_traits": ["안정리시브"], "bio": "후위 리시브 라인을 탄탄히 받쳐주는 베테랑 레프트"},
	{"name": "유승현", "nickname": "빠른속공", "pos": "MB", "age": 22, "appearance": {"body": "tall", "skin": 0, "hair": 10, "hair_color": 1, "accessory": 0, "arm_sleeve": false, "face_type": 0, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"spd": 3, "jmp": 3, "blk": 2, "pwr": 2}, "traits": [], "display_traits": ["A속공"], "bio": "세터와의 빠른 호흡으로 중앙 A속공을 끊어 치는 미들"},
	{"name": "한재혁", "nickname": "강서버", "pos": "OP", "age": 21, "appearance": {"body": "tall", "skin": 0, "hair": 0, "hair_color": 6, "accessory": 0, "arm_sleeve": true, "face_type": 2, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"srv": 4, "pwr": 3, "foc": 2}, "traits": ["onepoint_server"], "display_traits": ["원포인트서버"], "bio": "노란 탈색 머리와 묵직한 강서브로 승부처에 나서는 조커"},
	{"name": "강시우", "nickname": "장신세터", "pos": "S", "age": 20, "appearance": {"body": "tall", "skin": 1, "hair": 2, "hair_color": 3, "accessory": 2, "arm_sleeve": false, "face_type": 1, "hair_pin": false, "knee_pad": false, "curated": true}, "stat_offsets": {"set": 2, "blk": 3, "vis": 2}, "traits": [], "display_traits": ["장신세터"], "bio": "블로킹 높이를 갖춘 장신 백업 세터"},
	{"name": "신재민", "nickname": "차세대포", "pos": "OH", "age": 19, "appearance": {"body": "tall", "skin": 0, "hair": 1, "hair_color": 2, "accessory": 0, "arm_sleeve": false, "face_type": 0, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"pwr": 3, "jmp": 3, "srv": 2}, "traits": ["glass_mental"], "display_traits": ["고공점프"], "bio": "폭발적인 점프력을 지녔지만 기복 극복이 과제인 영건"},
	{"name": "오준영", "nickname": "리시브조커", "pos": "OH", "age": 24, "appearance": {"body": "avg", "skin": 0, "hair": 13, "hair_color": 2, "accessory": 0, "arm_sleeve": false, "face_type": 1, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"rcv": 3, "dig": 3, "cmp": 2}, "traits": [], "display_traits": ["후위안정"], "bio": "후위 수비 라인이 흔들릴 때 투입되는 안정형 아웃사이드"},
	{"name": "윤도현", "nickname": "장신블로커", "pos": "MB", "age": 25, "appearance": {"body": "tall", "skin": 2, "hair": 0, "hair_color": 1, "accessory": 0, "arm_sleeve": false, "face_type": 2, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"blk": 3, "jmp": 3, "pwr": 2}, "traits": ["block_killer"], "display_traits": ["원포인트블록"], "bio": "높은 블로킹 타점으로 상대 날개를 압박하는 백업 미들"},
	{"name": "조민석", "nickname": "기동미들", "pos": "MB", "age": 21, "appearance": {"body": "tall", "skin": 1, "hair": 3, "hair_color": 0, "accessory": 0, "arm_sleeve": false, "face_type": 3, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"spd": 3, "blk": 2, "sta": 3}, "traits": [], "display_traits": ["속공백업"], "bio": "체력과 기동력이 뛰어난 로테이션 미들블로커"},
	{"name": "배지성", "nickname": "디그스페셜", "pos": "L", "age": 23, "appearance": {"body": "compact", "skin": 0, "hair": 1, "hair_color": 3, "accessory": 0, "arm_sleeve": false, "face_type": 0, "hair_pin": false, "knee_pad": true, "curated": true}, "stat_offsets": {"dig": 4, "rcv": 3, "spd": 3, "srv": -5, "pwr": -3, "blk": -5}, "traits": ["mood_maker"], "display_traits": ["세컨드리베로"], "bio": "강타 수비 전환에 능한 투지 넘치는 백업 리베로"}
]


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(ROSTER_DATA_PATH):
		push_warning("[LeagueRosterDB] %s 파일을 찾을 수 없습니다." % ROSTER_DATA_PATH)
		return
	var f: FileAccess = FileAccess.open(ROSTER_DATA_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		_cache = parsed as Dictionary


static func normalize_division(division: String) -> String:
	return "men" if division == "men" else "women"


static func get_division_label(division: String) -> String:
	return "남자부 리그" if normalize_division(division) == "men" else "여자부 리그"


static func get_clubs_for_division(division: String) -> Array[Dictionary]:
	_ensure_loaded()
	var key: String = "men_clubs" if normalize_division(division) == "men" else "women_clubs"
	var raw: Array = _cache.get(key, []) as Array
	var out: Array[Dictionary] = []
	for item in raw:
		if typeof(item) == TYPE_DICTIONARY:
			out.append((item as Dictionary).duplicate(true))
	return out


static func get_draft_pool(division: String) -> Array[Dictionary]:
	_ensure_loaded()
	var key: String = "draft_men" if normalize_division(division) == "men" else "draft_women"
	var raw: Array = _cache.get(key, []) as Array
	var out: Array[Dictionary] = []
	for item in raw:
		if typeof(item) == TYPE_DICTIONARY:
			out.append((item as Dictionary).duplicate(true))
	return out


static func get_fa_candidate_entries(division: String) -> Array[Dictionary]:
	_ensure_loaded()
	var clubs: Array[Dictionary] = get_clubs_for_division(division)
	var out: Array[Dictionary] = []
	# 각 구단의 로테이션·백업 자원(인덱스 7..14)을 우선 FA 후보로 추출하고 부족 시 전체 풀 보충
	for c in clubs:
		var plist: Array = c.get("players", []) as Array
		for i in range(7, plist.size()):
			var p: Dictionary = (plist[i] as Dictionary).duplicate(true)
			out.append(p)
	for c in clubs:
		var plist2: Array = c.get("players", []) as Array
		for i in range(mini(7, plist2.size())):
			out.append((plist2[i] as Dictionary).duplicate(true))
	return out


static func get_home_extra_pool(division: String) -> Array[Dictionary]:
	return (HOME_MEN_EXTRA if normalize_division(division) == "men" else HOME_WOMEN_EXTRA).duplicate(true)


static func get_default_hair(division: String, seed_idx: int) -> int:
	var women_pool: Array[int] = [3, 6, 7, 8, 9, 10, 11, 12, 13]
	var men_pool: Array[int] = [0, 1, 2, 13, 10, 3]
	var pool: Array[int] = men_pool if normalize_division(division) == "men" else women_pool
	return pool[absi(seed_idx) % pool.size()]


static func grade_to_base_ovr(grade: String) -> int:
	if grade == "S":
		return 80
	if grade == "A":
		return 75
	if grade == "B":
		return 70
	return 65


static func apply_archetype_to_stats(base_stats: Dictionary, archetype: Dictionary) -> Dictionary:
	var out: Dictionary = base_stats.duplicate(true)
	if archetype.is_empty():
		return out
	var offsets: Dictionary = archetype.get("stat_offsets", {}) as Dictionary
	for k_var in offsets.keys():
		var sk: String = str(k_var)
		var cur_v: int = int(out.get(sk, 65))
		var delta: int = roundi(float(offsets.get(sk, 0)) * 1.2)
		out[sk] = clampi(cur_v + delta, 30, 96)
	return out


static func build_player_from_entry(
	pid: String,
	num: int,
	entry: Dictionary,
	division: String,
	base_ovr_override: int = -1,
	pot_override: String = "",
	wage_override: int = -1
) -> Dictionary:
	var div: String = normalize_division(division)
	var pname: String = str(entry.get("name", "선수"))
	var pos: String = str(entry.get("pos", "OH"))
	var grade: String = str(entry.get("grade", "B"))
	var pot: String = pot_override if pot_override != "" else str(entry.get("potential", "B"))
	var age: int = int(entry.get("age", 24))
	var ovr: int = base_ovr_override if base_ovr_override > 0 else grade_to_base_ovr(grade)
	var wage: int = wage_override if wage_override > 0 else maxi(14, ovr - 45)

	var st: Dictionary = {}
	for sk in ["srv", "pwr", "tec", "set", "rcv", "blk", "dig", "jmp", "spd", "sta", "vis", "foc", "clt", "cmp"]:
		st[sk] = clampi(ovr + randi_range(-2, 2), 38, 94)

	if pos == "S":
		st["set"] = clampi(ovr + 8, 50, 95)
		st["vis"] = clampi(ovr + 6, 50, 94)
		st["blk"] = clampi(ovr - 10, 35, 86)
	elif pos == "MB":
		st["blk"] = clampi(ovr + 8, 50, 95)
		st["jmp"] = clampi(ovr + 6, 50, 94)
		st["rcv"] = clampi(ovr - 14, 35, 80)
	elif pos == "OP":
		st["pwr"] = clampi(ovr + 8, 50, 95)
		st["srv"] = clampi(ovr + 5, 50, 94)
		st["rcv"] = clampi(ovr - 10, 35, 82)
	elif pos == "OH":
		st["pwr"] = clampi(ovr + 4, 45, 94)
		st["rcv"] = clampi(ovr + 4, 45, 94)
		st["tec"] = clampi(ovr + 4, 45, 94)
	elif pos == "L":
		st["rcv"] = clampi(ovr + 10, 55, 96)
		st["dig"] = clampi(ovr + 11, 55, 96)
		st["spd"] = clampi(ovr + 8, 55, 95)
		st["pwr"] = 40
		st["blk"] = 30
		st["srv"] = 40

	st = apply_archetype_to_stats(st, entry)
	# 리베로라도 '서베로' 등 특화 서브가 아니라면 공격/블록 상한 제한
	if pos == "L":
		st["pwr"] = mini(int(st["pwr"]), 48)
		st["blk"] = mini(int(st["blk"]), 40)
		var off_dict: Dictionary = entry.get("stat_offsets", {}) as Dictionary
		if int(off_dict.get("srv", 0)) <= 0:
			st["srv"] = mini(int(st["srv"]), 46)

	var eng_traits: Array[String] = []
	for tv in (entry.get("traits", []) as Array):
		var ts: String = str(tv)
		if ts != "" and not eng_traits.has(ts):
			eng_traits.append(ts)

	var disp_traits: Array[String] = []
	for dv in (entry.get("display_traits", []) as Array):
		disp_traits.append(str(dv))

	var app_src: Dictionary = (entry.get("appearance", {}) as Dictionary) if typeof(entry.get("appearance", {})) == TYPE_DICTIONARY else {}
	var app_out: Dictionary = {
		"body": str(app_src.get("body", "avg")),
		"skin": clampi(int(app_src.get("skin", (num % 2))), 0, 3),
		"hair": clampi(int(app_src.get("hair", get_default_hair(div, num))), 0, 13),
		"hair_color": clampi(int(app_src.get("hair_color", 0)), 0, 9),
		"accessory": clampi(int(app_src.get("accessory", 0)), 0, 2),
		"arm_sleeve": bool(app_src.get("arm_sleeve", false)),
		"curated": bool(app_src.get("curated", false))
	}
	if app_src.has("face_type"):
		app_out["face_type"] = clampi(int(app_src.get("face_type", 0)), 0, 3)
	if app_src.has("hair_pin"):
		app_out["hair_pin"] = bool(app_src.get("hair_pin", false))
	if app_src.has("knee_pad"):
		app_out["knee_pad"] = bool(app_src.get("knee_pad", true))

	return {
		"id": pid,
		"num": num,
		"name": pname,
		"nickname": str(entry.get("nickname", "")),
		"look_desc": str(entry.get("look_desc", "")),
		"division": div,
		"grade": grade,
		"initial_ovr": ovr,
		"pos": pos,
		"age": age,
		"potential": pot,
		"wage": wage,
		"bio": str(entry.get("bio", "")),
		"display_traits": disp_traits,
		"stamina": 100.0,
		"shake_gauge": 0,
		"unavailable_matches": 0,
		"clutch_plays_accum": 0,
		"traits": eng_traits,
		"stats": st,
		"appearance": app_out
	}


## 시즌 선수 풀 2단계 업데이트 확장 포인트 (세이브 호환 ID Append 방식)
## - 1차 정규 확정 (FA 종료 직후): 8개 구단 기본 로스터 + FA/자유신분 풀 확정
## - 2차 중간 추가 업데이트 (시즌 중 1회): 신인 드래프트 지명자 + 외부 영입(외국인·아시아쿼터·실업 특채 등)
##   신규 선수를 기존 선수 ID를 덮어쓰지 않고 신규 ID만 추가(Append)해 진행 중인 세이브와 충돌하지 않게 병합합니다.
static func append_external_players(
	state_players_db: Dictionary,
	new_entries: Array[Dictionary],
	division: String,
	id_prefix: String = "ext"
) -> Array[String]:
	var added_ids: Array[String] = []
	var div: String = normalize_division(division)
	var next_idx: int = state_players_db.size() + 1
	for entry in new_entries:
		var raw_id: String = str(entry.get("id", "")).strip_edges()
		var pid: String = raw_id if raw_id != "" else ("%s_%s_%d" % [id_prefix, div, next_idx])
		if state_players_db.has(pid):
			# 기존 세이브에 존재하는 ID는 절대 덮어쓰지 않고 건너뜀 (세이브 호환 보장)
			continue
		var player_num: int = int(entry.get("num", next_idx))
		var built: Dictionary = build_player_from_entry(pid, player_num, entry, div)
		state_players_db[pid] = built
		added_ids.append(pid)
		next_idx += 1
	return added_ids
