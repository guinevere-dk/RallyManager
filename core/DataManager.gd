extends Node

## 게임 부팅 시 res://data/MasterData.json을 파싱하여 메모리에 캐싱하는 전역 싱글톤
## Project Settings -> Globals(Autoload)에 'DataManager'라는 이름으로 등록하여 사용합니다.

const MASTER_DATA_PATH: String = "res://data/MasterData.json"

var raw_data: Dictionary = {}
var constants: Dictionary = {}
var playbooks: Dictionary = {}
var traits: Dictionary = {}
var events: Array[Dictionary] = []
var offseason_events: Array[Dictionary] = []
var clubs: Array[Dictionary] = []
var clubs_by_id: Dictionary = {}
var scenarios: Dictionary = {}
var news_templates: Dictionary = {}
var coach_pool: Array[Dictionary] = []


func _ready() -> void:
	load_master_data()


func load_master_data() -> void:
	if not FileAccess.file_exists(MASTER_DATA_PATH):
		push_warning("[DataManager] MasterData.json 파일을 찾을 수 없어 기본 상수를 사용합니다.")
		_apply_fallback_constants()
		return

	var file: FileAccess = FileAccess.open(MASTER_DATA_PATH, FileAccess.READ)
	if file == null:
		push_warning("[DataManager] MasterData.json 파일을 열 수 없어 기본 상수를 사용합니다.")
		_apply_fallback_constants()
		return

	var json_text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(json_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("[DataManager] MasterData.json 파싱 실패! JSON 형식을 확인하세요.")
		_apply_fallback_constants()
		return

	raw_data = parsed as Dictionary
	constants = raw_data.get("engine_constants", {}) as Dictionary
	traits = raw_data.get("traits", {}) as Dictionary
	scenarios = raw_data.get("scenarios", {}) as Dictionary
	news_templates = raw_data.get("news_templates", {}) as Dictionary

	playbooks.clear()
	var pb_list: Variant = raw_data.get("playbooks", [])
	if typeof(pb_list) == TYPE_ARRAY:
		for pb_var in (pb_list as Array):
			if typeof(pb_var) == TYPE_DICTIONARY:
				var pb: Dictionary = pb_var as Dictionary
				if pb.has("id"):
					playbooks[str(pb["id"])] = pb

	events.clear()
	var evt_list: Variant = raw_data.get("events", [])
	if typeof(evt_list) == TYPE_ARRAY:
		for evt_var in (evt_list as Array):
			if typeof(evt_var) == TYPE_DICTIONARY:
				events.append(evt_var as Dictionary)

	offseason_events.clear()
	var off_list: Variant = raw_data.get("offseason_events", [])
	if typeof(off_list) == TYPE_ARRAY:
		for off_var in (off_list as Array):
			if typeof(off_var) == TYPE_DICTIONARY:
				offseason_events.append(off_var as Dictionary)

	clubs.clear()
	clubs_by_id.clear()
	var club_list: Variant = raw_data.get("clubs", [])
	if typeof(club_list) == TYPE_ARRAY:
		for c_var in (club_list as Array):
			if typeof(c_var) == TYPE_DICTIONARY:
				var club: Dictionary = c_var as Dictionary
				clubs.append(club)
				if club.has("id"):
					clubs_by_id[str(club["id"])] = club

	coach_pool.clear()
	var c_list: Variant = raw_data.get("coach_pool", [])
	if typeof(c_list) == TYPE_ARRAY:
		for coach_var in (c_list as Array):
			if typeof(coach_var) == TYPE_DICTIONARY:
				coach_pool.append(coach_var as Dictionary)

	print("[DataManager] 마스터 데이터 로드 완료 (스키마 v%s, 구단 %d개, 플레이북 %d종, 시즌/비시즌 이벤트 %d/%d종)" % [
		str(raw_data.get("schema_version", "1.0")),
		clubs.size(),
		playbooks.size(),
		events.size(),
		offseason_events.size()
	])


func get_const(key: String, default_val: Variant) -> Variant:
	return constants.get(key, default_val)


func get_playbook(pb_id: String) -> Dictionary:
	var val: Variant = playbooks.get(pb_id, {})
	if typeof(val) == TYPE_DICTIONARY:
		return val as Dictionary
	return {}


func get_trait(trait_id: String) -> Dictionary:
	var val: Variant = traits.get(trait_id, {})
	if typeof(val) == TYPE_DICTIONARY:
		return val as Dictionary
	return {}


func get_event_pool(ux_step: int = -1) -> Array[Dictionary]:
	if ux_step < 0:
		return events.duplicate()
	var filtered: Array[Dictionary] = []
	for evt in events:
		if int(evt.get("ux_step", -1)) == ux_step:
			filtered.append(evt)
	return filtered


func get_offseason_events() -> Array[Dictionary]:
	return offseason_events.duplicate()


func get_clubs() -> Array[Dictionary]:
	return clubs.duplicate()


func get_club(club_id: String) -> Dictionary:
	var val: Variant = clubs_by_id.get(club_id, {})
	if typeof(val) == TYPE_DICTIONARY:
		return val as Dictionary
	return {}


func get_scenario(scenario_id: String) -> Dictionary:
	var val: Variant = scenarios.get(scenario_id, {})
	if typeof(val) == TYPE_DICTIONARY:
		return val as Dictionary
	return {}


func get_all_scenarios() -> Dictionary:
	return scenarios.duplicate(true)


func get_news_template(key: String, default_tpl: String = "") -> String:
	return str(news_templates.get(key, default_tpl))


func get_coach_pool(role_filter: String = "") -> Array[Dictionary]:
	if role_filter == "":
		return coach_pool.duplicate()
	var filtered: Array[Dictionary] = []
	for c in coach_pool:
		if str(c.get("role", "")) == role_filter:
			filtered.append(c)
	return filtered


func _apply_fallback_constants() -> void:
	constants = {
		"regular_set_points": 25,
		"final_set_points": 15,
		"min_point_diff": 2,
		"max_subs_per_set": 6,
		"double_switch_roundtrip_subs": 4,
		"shake_trigger_threshold": 70,
		"combined_debuff_floor": 0.72,
		"sideout_shake_relief": -15,
		"bailout_policy": {
			"trigger_below_funds": 0,
			"emergency_grant": 3000,
			"owner_trust_penalty": -25,
			"fa_ban_weeks": 1
		}
	}
