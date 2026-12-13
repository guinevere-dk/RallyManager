extends Node

## 현재 활성 SaveState 보관, 11단계 ux_step(1~11) 상태 전이 및 저장 트리거를 총괄하는 전역 싱글톤
## Project Settings -> Globals(Autoload)에 'GameState'로 등록됩니다.

signal ux_step_changed(prev_step: int, next_step: int, week: int, season: int)
signal state_saved(slot_id: int, ux_step: int)
signal bailout_triggered(grant_amount: int, new_funds: int, owner_trust: int, fa_ban_weeks: int)
signal weekly_event_triggered(event_data: Dictionary)
signal news_added(headline: String)

var current_state: Dictionary = {}
var active_slot_id: int = 1
var auto_save_enabled: bool = true
var user_settings: Dictionary = {}

var simulator: SeasonSimulator = SeasonSimulator.new()
var ai_director: AiDirector = AiDirector.new()

var last_match_result: Dictionary = {}
var active_draft_state: Dictionary = {}
var fa_pool_cache: Array[Dictionary] = []
var market_initial_tab: String = ""


func new_career(scenario_id: String = "rebuild_dynasty", slot_id: int = 1, club_name: String = "블루 스톰 VC", league_division: String = "women") -> Dictionary:
	active_slot_id = clampi(slot_id, 1, 99)
	current_state = simulator.create_new_save_state(scenario_id, club_name, league_division)
	last_match_result = {}
	active_draft_state = {}
	fa_pool_cache.clear()
	if auto_save_enabled:
		save_current()
	return current_state


func load_career(slot_id: int = 1) -> bool:
	var sm: Object = _get_save_manager()
	if sm == null:
		return false
	var loaded: Dictionary = sm.call("load_game", slot_id) as Dictionary
	if loaded.is_empty():
		return false
	active_slot_id = clampi(slot_id, 1, 99)
	current_state = loaded
	last_match_result = {}
	active_draft_state = {}
	fa_pool_cache.clear()
	return true


func save_current() -> bool:
	if current_state.is_empty():
		return false
	var sm: Object = _get_save_manager()
	if sm == null:
		return false
	var ok: bool = bool(sm.call("save_game", current_state, active_slot_id))
	if ok:
		emit_signal("state_saved", active_slot_id, get_ux_step())
	return ok


func advance_ux_step(next_step: int) -> bool:
	if current_state.is_empty():
		push_error("[GameState] 활성 세이브 상태가 없어 ux_step을 전이할 수 없습니다.")
		return false
	if next_step < 1 or next_step > 11:
		push_error("[GameState] 유효하지 않은 ux_step: %d (1~11만 허용)" % next_step)
		return false

	var meta: Dictionary = current_state.get("save_meta", {}) as Dictionary
	var prev_step: int = int(meta.get("ux_step", 4))
	meta["ux_step"] = next_step
	current_state["save_meta"] = meta

	if auto_save_enabled:
		if not save_current():
			return false

	emit_signal("ux_step_changed", prev_step, next_step, int(meta.get("week", 1)), int(meta.get("season", 1)))
	return true


func append_news(headline: String) -> void:
	if current_state.is_empty() or headline == "":
		return
	var narr: Dictionary = current_state.get("narrative_and_analytics", {}) as Dictionary
	var feed: Array = narr.get("recent_news_feed", []) as Array
	feed.push_front(headline)
	if feed.size() > 30:
		feed.resize(30)
	narr["recent_news_feed"] = feed
	current_state["narrative_and_analytics"] = narr
	emit_signal("news_added", headline)


func notify_bailout(bailout_res: Dictionary) -> void:
	if bool(bailout_res.get("triggered", false)):
		emit_signal(
			"bailout_triggered",
			int(bailout_res.get("grant", 3000)),
			int(bailout_res.get("funds_after", 0)),
			int(bailout_res.get("owner_trust", 0)),
			int(bailout_res.get("fa_ban_weeks_left", 1))
		)


func notify_event(event_data: Dictionary) -> void:
	if not event_data.is_empty():
		emit_signal("weekly_event_triggered", event_data)


func get_league_division() -> String:
	var meta: Dictionary = current_state.get("save_meta", {}) as Dictionary
	return LeagueRosterDB.normalize_division(str(meta.get("league_division", "women")))


func get_ux_step() -> int:
	var meta: Dictionary = current_state.get("save_meta", {}) as Dictionary
	return int(meta.get("ux_step", 0))


func get_week() -> int:
	var meta: Dictionary = current_state.get("save_meta", {}) as Dictionary
	return int(meta.get("week", 0))


func get_season() -> int:
	var meta: Dictionary = current_state.get("save_meta", {}) as Dictionary
	return int(meta.get("season", 0))


func get_funds() -> int:
	var club: Dictionary = current_state.get("club_status", {}) as Dictionary
	return int(club.get("funds", 0))


func get_available_roster_count() -> int:
	return simulator.get_available_roster_count(current_state)


func get_scene_path_for_current_state() -> String:
	if current_state.is_empty():
		return "res://ui/Views/TitleView.tscn"
	var meta: Dictionary = current_state.get("save_meta", {}) as Dictionary
	var phase: String = str(meta.get("phase", "regular"))
	if phase == "playoff" or phase == "season_end":
		return "res://ui/Views/SeasonEndView.tscn"
	if phase == "offseason":
		return "res://ui/Views/DraftView.tscn"
	var step: int = int(meta.get("ux_step", 4))
	if step >= 1 and step <= 3:
		return "res://ui/Views/PostMatchView.tscn"
	if step >= 5 and step <= 7:
		return "res://ui/Views/ScoutingView.tscn"
	if step >= 9 and step <= 10:
		return "res://ui/Views/LockerRoomView.tscn"
	if step == 11:
		return "res://ui/Views/MatchView.tscn"
	return "res://ui/Views/HubView.tscn"


func get_current_week_match() -> Dictionary:
	if current_state.is_empty():
		return {}
	var week: int = get_week()
	var league: Dictionary = current_state.get("league_state", {}) as Dictionary
	var schedule: Array = league.get("schedule", []) as Array
	for m_var in schedule:
		var m: Dictionary = m_var as Dictionary
		if int(m.get("round", 0)) == week and (str(m.get("home_id", "")) == "home" or str(m.get("away_id", "")) == "home"):
			return m
	return {}


func get_current_week_opponent_id() -> String:
	var m: Dictionary = get_current_week_match()
	if m.is_empty():
		return ""
	var h_id: String = str(m.get("home_id", ""))
	var a_id: String = str(m.get("away_id", ""))
	return a_id if h_id == "home" else h_id


func get_opponent_club_dict(opp_id: String) -> Dictionary:
	if current_state.is_empty() or opp_id == "":
		return {}
	var league: Dictionary = current_state.get("league_state", {}) as Dictionary
	var ai_clubs: Dictionary = league.get("ai_clubs", {}) as Dictionary
	var val: Variant = ai_clubs.get(opp_id, {})
	if typeof(val) == TYPE_DICTIONARY:
		return val as Dictionary
	return {}


func get_or_create_fa_pool() -> Array[Dictionary]:
	if fa_pool_cache.is_empty():
		var used: Dictionary = {}
		var roster: Dictionary = current_state.get("roster_management", {}) as Dictionary
		for p_dict in [roster.get("players", {}) as Dictionary, roster.get("reserves", {}) as Dictionary]:
			for pid_var in p_dict.keys():
				var pn: String = str((p_dict[pid_var] as Dictionary).get("name", ""))
				if pn != "":
					used[pn] = true
		fa_pool_cache = ai_director.generate_fa_pool(maxi(1, get_season()), 8, get_league_division(), used)
	return fa_pool_cache


func get_or_create_draft_state() -> Dictionary:
	var season: int = maxi(1, get_season())
	if active_draft_state.is_empty() or int(active_draft_state.get("season", 0)) != season:
		active_draft_state = ai_director.generate_draft_class(season, 0, 0, get_league_division())
	return active_draft_state


func _get_save_manager() -> Object:
	return get_node_or_null("/root/SaveManager")


func _ready() -> void:
	var sm: Object = _get_save_manager()
	if sm != null:
		user_settings = sm.call("load_settings") as Dictionary
	else:
		user_settings = {"sfx_muted": false, "sfx_volume": 0.65, "bgm_muted": false, "bgm_volume": 0.45, "match_speed": 1.0, "locale": "ko"}
	_sync_settings_to_singletons()


func apply_and_save_settings(patch: Dictionary) -> Dictionary:
	for k in patch.keys():
		user_settings[k] = patch[k]
	var sm: Object = _get_save_manager()
	if sm != null:
		sm.call("save_settings", user_settings)
	_sync_settings_to_singletons()
	return user_settings.duplicate(true)


func _sync_settings_to_singletons() -> void:
	var snd: Object = get_node_or_null("/root/SoundManager")
	if snd != null:
		snd.call("set_muted", bool(user_settings.get("sfx_muted", false)))
		snd.call("set_volume", float(user_settings.get("sfx_volume", 0.65)))
		if snd.has_method("set_bgm_muted"):
			snd.call("set_bgm_muted", bool(user_settings.get("bgm_muted", false)))
		if snd.has_method("set_bgm_volume"):
			snd.call("set_bgm_volume", float(user_settings.get("bgm_volume", 0.45)))
	var loc: Object = get_node_or_null("/root/LocaleManager")
	if loc != null and loc.has_method("set_locale"):
		var target_loc: String = str(user_settings.get("locale", "ko"))
		if str(loc.get("locale")) != target_loc:
			loc.call("set_locale", target_loc, false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back_request()


func handle_back_request() -> bool:
	var tree: SceneTree = get_tree()
	if tree == null or tree.current_scene == null:
		return false
	var cur: Node = tree.current_scene
	var modal_names: Array[String] = [
		"UnlockModal", "SettingsModal", "GuideModal",
		"HallOfFameModal", "SaveSlotModal", "NewspaperModal", "PlayerDetailModal"
	]
	for child in cur.find_children("", "Control", true, false):
		var c: Control = child as Control
		if not c.visible:
			continue
		var cls_match: bool = false
		if c.get_script() != null:
			var sc_path: String = str((c.get_script() as Script).resource_path)
			for mn in modal_names:
				if sc_path.ends_with("/" + mn + ".gd"):
					cls_match = true
					break
		if cls_match:
			if c.has_method("close"):
				c.call("close")
			else:
				c.visible = false
			return true

	var scene_file: String = str(cur.scene_file_path)
	if scene_file.ends_with("MarketView.tscn") or scene_file.ends_with("LockerRoomView.tscn") or scene_file.ends_with("ScoutingView.tscn"):
		save_current()
		tree.change_scene_to_file("res://ui/Views/HubView.tscn")
		return true
	if scene_file.ends_with("HubView.tscn"):
		save_current()
		tree.change_scene_to_file("res://ui/Views/TitleView.tscn")
		return true
	if scene_file.ends_with("TitleView.tscn"):
		var sp: Variant = cur.get("_scenario_panel")
		if sp is Control and (sp as Control).visible:
			(sp as Control).visible = false
			var mb: Variant = cur.get("_main_menu_box")
			if mb is Control:
				(mb as Control).visible = true
			return true
		if OS.has_feature("mobile"):
			tree.quit()
		return true
	return false
