extends Node

## SaveState.json 직렬화, 스키마 검증, 버전 마이그레이션 및 정수 타입 정규화를 담당하는 전역 싱글톤
## Project Settings -> Globals(Autoload)에 'SaveManager'로 등록됩니다.

const SAVE_SCHEMA_VERSION: String = "1.5.1"
const SETTINGS_PATH: String = "user://settings.json"
const DEFAULT_SETTINGS: Dictionary = {
	"sfx_muted": false,
	"sfx_volume": 0.65,
	"bgm_muted": false,
	"bgm_volume": 0.45,
	"match_speed": 1.0,
	"locale": "ko"
}
const REQUIRED_ROOT_KEYS: Array[String] = [
	"save_meta",
	"club_status",
	"roster_management",
	"league_state",
	"narrative_and_analytics"
]


func get_save_path(slot_id: int = 1) -> String:
	return "user://save_slot_%d.json" % clampi(slot_id, 1, 99)


func has_save(slot_id: int = 1) -> bool:
	return FileAccess.file_exists(get_save_path(slot_id))


func delete_save(slot_id: int = 1) -> bool:
	var path: String = get_save_path(slot_id)
	if not FileAccess.file_exists(path):
		return false
	var err: Error = DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return err == OK


func get_slot_summary(slot_id: int) -> Dictionary:
	var sid: int = clampi(slot_id, 1, 99)
	if not has_save(sid):
		return {"exists": false, "slot_id": sid}
	var data: Dictionary = load_game(sid)
	if data.is_empty():
		return {"exists": false, "slot_id": sid}
	var meta: Dictionary = data.get("save_meta", {}) as Dictionary
	var club: Dictionary = data.get("club_status", {}) as Dictionary
	var league: Dictionary = data.get("league_state", {}) as Dictionary
	var standings: Array = league.get("standings", []) as Array
	var wins: int = 0
	var losses: int = 0
	var rank: int = 1
	for idx in range(standings.size()):
		var r: Dictionary = standings[idx] as Dictionary
		if str(r.get("club_id", "")) == "home":
			wins = int(r.get("wins", 0))
			losses = int(r.get("losses", 0))
			rank = idx + 1
			break
	var div_key: String = str(meta.get("league_division", "women"))
	return {
		"exists": true,
		"slot_id": sid,
		"club_name": str(club.get("club_name", "홈 구단")),
		"division": div_key,
		"season": int(meta.get("season", 1)),
		"week": int(meta.get("week", 1)),
		"ux_step": int(meta.get("ux_step", 4)),
		"phase": str(meta.get("phase", "regular")),
		"wins": wins,
		"losses": losses,
		"rank": rank,
		"funds": int(club.get("funds", 0)),
		"last_saved_utc": str(meta.get("last_saved_utc", ""))
	}


func list_save_slots(count: int = 3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sid in range(1, maxi(1, count) + 1):
		out.append(get_slot_summary(sid))
	return out


func save_settings(settings: Dictionary) -> bool:
	var payload: Dictionary = DEFAULT_SETTINGS.duplicate(true)
	for k in settings.keys():
		payload[k] = settings[k]
	var f: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return true


func load_settings() -> Dictionary:
	var out: Dictionary = DEFAULT_SETTINGS.duplicate(true)
	if not FileAccess.file_exists(SETTINGS_PATH):
		return out
	var f: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return out
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return out
	var d: Dictionary = parsed as Dictionary
	for k in DEFAULT_SETTINGS.keys():
		if d.has(k):
			out[k] = d[k]
	out["sfx_muted"] = bool(out.get("sfx_muted", false))
	out["sfx_volume"] = clampf(float(out.get("sfx_volume", 0.65)), 0.0, 1.0)
	out["bgm_muted"] = bool(out.get("bgm_muted", false))
	out["bgm_volume"] = clampf(float(out.get("bgm_volume", 0.45)), 0.0, 1.0)
	out["match_speed"] = clampf(float(out.get("match_speed", 1.0)), 0.5, 4.0)
	var loc_s: String = str(out.get("locale", "ko"))
	out["locale"] = loc_s if (loc_s == "ko" or loc_s == "en") else "ko"
	return out


func validate_save_state(data: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	for key in REQUIRED_ROOT_KEYS:
		if not data.has(key) or typeof(data[key]) != TYPE_DICTIONARY:
			errors.append("필수 루트 블록 누락 또는 형식 오류: %s" % key)

	if errors.is_empty():
		var meta: Dictionary = data["save_meta"] as Dictionary
		var ux_step: int = int(meta.get("ux_step", 0))
		if ux_step < 1 or ux_step > 11:
			errors.append("ux_step 범위 오류 (1~11): %d" % ux_step)
		if int(meta.get("season", 0)) < 1:
			errors.append("season 값은 1 이상이어야 합니다.")
		if int(meta.get("week", 0)) < 1:
			errors.append("week 값은 1 이상이어야 합니다.")

		var roster: Dictionary = data["roster_management"] as Dictionary
		if typeof(roster.get("players", null)) != TYPE_DICTIONARY:
			errors.append("roster_management.players 형식 오류")
		if typeof(roster.get("starter_ids", null)) != TYPE_ARRAY:
			errors.append("roster_management.starter_ids 형식 오류")

		var league: Dictionary = data["league_state"] as Dictionary
		if typeof(league.get("standings", null)) != TYPE_ARRAY:
			errors.append("league_state.standings 형식 오류")
		if typeof(league.get("schedule", null)) != TYPE_ARRAY:
			errors.append("league_state.schedule 형식 오류")
		if typeof(league.get("ai_clubs", null)) != TYPE_DICTIONARY:
			errors.append("league_state.ai_clubs 형식 오류")

	return {
		"ok": errors.is_empty(),
		"errors": errors
	}


func save_game(state: Dictionary, slot_id: int = 1) -> bool:
	if state.is_empty():
		push_error("[SaveManager] 빈 상태는 저장할 수 없습니다.")
		return false

	var payload: Dictionary = state.duplicate(true)
	var meta: Dictionary = payload.get("save_meta", {}) as Dictionary
	meta["slot_id"] = clampi(slot_id, 1, 99)
	meta["schema_version"] = SAVE_SCHEMA_VERSION
	meta["last_saved_utc"] = Time.get_datetime_string_from_system(true) + "Z"
	payload["save_meta"] = meta

	var check: Dictionary = validate_save_state(payload)
	if not bool(check.get("ok", false)):
		push_error("[SaveManager] 세이브 스키마 검증 실패: %s" % str(check.get("errors", [])))
		return false

	var path: String = get_save_path(slot_id)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("[SaveManager] 세이브 파일 열기 실패: %s" % path)
		return false

	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func load_game(slot_id: int = 1) -> Dictionary:
	var path: String = get_save_path(slot_id)
	if not FileAccess.file_exists(path):
		return {}

	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("[SaveManager] 세이브 파일 읽기 실패: %s" % path)
		return {}

	var text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("[SaveManager] 세이브 JSON 파싱 실패: %s" % path)
		return {}

	var data: Dictionary = _migrate_and_normalize(parsed as Dictionary)
	var check: Dictionary = validate_save_state(data)
	if not bool(check.get("ok", false)):
		push_error("[SaveManager] 로드된 세이브 스키마 손상: %s" % str(check.get("errors", [])))
		return {}

	return data


func _migrate_and_normalize(data: Dictionary) -> Dictionary:
	var out: Dictionary = data.duplicate(true)
	if out.has("save_meta") and typeof(out["save_meta"]) == TYPE_DICTIONARY:
		var meta: Dictionary = out["save_meta"] as Dictionary
		if not meta.has("schema_version") or str(meta["schema_version"]) == "1.5.0":
			meta["schema_version"] = SAVE_SCHEMA_VERSION
		for k in ["slot_id", "season", "week", "ux_step", "events_triggered_this_season", "events_triggered_this_week", "youth_seq"]:
			if meta.has(k):
				meta[k] = int(meta[k])

	if out.has("club_status") and typeof(out["club_status"]) == TYPE_DICTIONARY:
		var club: Dictionary = out["club_status"] as Dictionary
		for k in ["funds", "owner_trust", "fa_ban_weeks_left", "scouting_facility_level", "max_coach_slots", "bailout_count"]:
			if club.has(k):
				club[k] = int(club[k])
		if club.has("coaches") and typeof(club["coaches"]) == TYPE_DICTIONARY:
			var coaches: Dictionary = club["coaches"] as Dictionary
			for role_var in coaches.keys():
				var c_val: Variant = coaches[role_var]
				if typeof(c_val) == TYPE_DICTIONARY:
					var c_dict: Dictionary = c_val as Dictionary
					if c_dict.has("wage"):
						c_dict["wage"] = int(c_dict["wage"])
					if c_dict.has("signing_fee"):
						c_dict["signing_fee"] = int(c_dict["signing_fee"])

	if out.has("roster_management") and typeof(out["roster_management"]) == TYPE_DICTIONARY:
		_normalize_roster_block(out["roster_management"] as Dictionary)

	if out.has("league_state") and typeof(out["league_state"]) == TYPE_DICTIONARY:
		var league: Dictionary = out["league_state"] as Dictionary
		var standings_var: Variant = league.get("standings", [])
		if typeof(standings_var) == TYPE_ARRAY:
			for row_var in (standings_var as Array):
				if typeof(row_var) == TYPE_DICTIONARY:
					var row: Dictionary = row_var as Dictionary
					for k in ["wins", "losses", "sets_won", "sets_lost", "points"]:
						if row.has(k):
							row[k] = int(row[k])

		var sched_var: Variant = league.get("schedule", [])
		if typeof(sched_var) == TYPE_ARRAY:
			for m_var in (sched_var as Array):
				if typeof(m_var) == TYPE_DICTIONARY:
					var m: Dictionary = m_var as Dictionary
					if m.has("round"):
						m["round"] = int(m["round"])

		var ai_clubs_var: Variant = league.get("ai_clubs", {})
		if typeof(ai_clubs_var) == TYPE_DICTIONARY:
			var ai_clubs: Dictionary = ai_clubs_var as Dictionary
			for cid_var in ai_clubs.keys():
				var ac_val: Variant = ai_clubs[cid_var]
				if typeof(ac_val) == TYPE_DICTIONARY:
					var ac: Dictionary = ac_val as Dictionary
					if ac.has("funds"):
						ac["funds"] = int(ac["funds"])
					if ac.has("base_ovr"):
						ac["base_ovr"] = int(ac["base_ovr"])
					_normalize_roster_block(ac)

	return out


func _normalize_roster_block(roster: Dictionary) -> void:
	var players_var: Variant = roster.get("players", {})
	if typeof(players_var) != TYPE_DICTIONARY:
		return
	var players: Dictionary = players_var as Dictionary
	for pid_var in players.keys():
		var p_val: Variant = players[pid_var]
		if typeof(p_val) != TYPE_DICTIONARY:
			continue
		var p: Dictionary = p_val as Dictionary
		for k in ["num", "age", "wage", "unavailable_matches", "clutch_plays_accum", "shake_gauge"]:
			if p.has(k):
				p[k] = int(p[k])
		if p.has("stats") and typeof(p["stats"]) == TYPE_DICTIONARY:
			var stats: Dictionary = p["stats"] as Dictionary
			for sk_var in stats.keys():
				stats[sk_var] = int(stats[sk_var])
		if p.has("growth") and typeof(p["growth"]) == TYPE_DICTIONARY:
			var gr: Dictionary = p["growth"] as Dictionary
			gr["xp"] = int(gr.get("xp", 0))
			gr["level"] = maxi(1, int(gr.get("level", 1)))
			gr["trend"] = str(gr.get("trend", "-"))
		if p.has("appearance") and typeof(p["appearance"]) == TYPE_DICTIONARY:
			var app: Dictionary = p["appearance"] as Dictionary
			if app.has("hair"):
				app["hair"] = clampi(int(app["hair"]), 0, 13)
			if app.has("skin"):
				app["skin"] = clampi(int(app["skin"]), 0, 3)
			if app.has("hair_color"):
				app["hair_color"] = clampi(int(app["hair_color"]), 0, 9)
			if app.has("accessory"):
				app["accessory"] = clampi(int(app["accessory"]), 0, 2)
			if app.has("face_type"):
				app["face_type"] = clampi(int(app["face_type"]), 0, 3)
