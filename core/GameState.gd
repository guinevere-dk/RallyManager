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

var _exit_layer: CanvasLayer = null
var _exit_title_lbl: Label = null
var _exit_body_lbl: Label = null
var _exit_confirm_btn: Button = null
var _exit_cancel_btn: Button = null
var _exit_action: Callable = Callable()


func new_career(scenario_id: String = "rebuild_dynasty", slot_id: int = 1, club_name: String = "와일드카드 VC", league_division: String = "women") -> Dictionary:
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
		if last_match_result.is_empty():
			return "res://ui/Views/HubView.tscn"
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
	# 방출/매각으로 자유신분(FA) 풀에 내려온 선수들을 중복 없이 상단에 병합
	var out: Array[Dictionary] = []
	var seen_ids: Dictionary = {}
	var league: Dictionary = current_state.get("league_state", {}) as Dictionary
	var fa_free: Array = league.get("fa_free_pool", []) as Array
	for ff_v in fa_free:
		if typeof(ff_v) != TYPE_DICTIONARY:
			continue
		var ff: Dictionary = ff_v as Dictionary
		var fid: String = str(ff.get("id", ""))
		if fid != "" and not seen_ids.has(fid):
			seen_ids[fid] = true
			out.append(ff)
	for gen_p in fa_pool_cache:
		var gid: String = str(gen_p.get("id", ""))
		if gid == "" or not seen_ids.has(gid):
			if gid != "":
				seen_ids[gid] = true
			out.append(gen_p)
	return out


func get_or_create_draft_state() -> Dictionary:
	var season: int = maxi(1, get_season())
	if active_draft_state.is_empty() or int(active_draft_state.get("season", 0)) != season:
		active_draft_state = ai_director.generate_draft_class(season, 0, 0, get_league_division())
	return active_draft_state


func _get_save_manager() -> Object:
	return get_node_or_null("/root/SaveManager")


func _ready() -> void:
	if get_tree() != null:
		get_tree().set_quit_on_go_back(false)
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
	if _exit_layer != null and _exit_layer.visible:
		_close_exit_confirm()
		return true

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

	var press_mp: Variant = cur.get("_press_modal")
	if press_mp is Control and (press_mp as Control).visible:
		if cur.has_method("_skip_press_conference"):
			cur.call("_skip_press_conference")
		else:
			(press_mp as Control).visible = false
		return true

	for modal_prop in ["_event_modal", "_result_modal", "_update_modal"]:
		var mp: Variant = cur.get(modal_prop)
		if mp is Control and (mp as Control).visible:
			(mp as Control).visible = false
			return true

	var scene_file: String = str(cur.scene_file_path)
	if scene_file.ends_with("MatchView.tscn"):
		for ov_prop in ["_sub_drawer", "_timeout_popup", "_intermission_panel", "_inspector_panel"]:
			var ov: Variant = cur.get(ov_prop)
			if ov is Control and (ov as Control).visible:
				if cur.has_method("_close_overlays"):
					cur.call("_close_overlays")
				else:
					(ov as Control).visible = false
				return true
		if cur.has_method("_set_match_speed"):
			cur.call("_set_match_speed", 0.0)
		_show_exit_confirm(
			"경기 중단",
			"경기를 일시정지했습니다.\n현재 경기를 중단하고 구단 허브로 돌아갈까요?",
			"허브로 이동",
			func() -> void:
				tree.change_scene_to_file("res://ui/Views/HubView.tscn")
		)
		return true

	if scene_file.ends_with("MarketView.tscn") or scene_file.ends_with("LockerRoomView.tscn") or scene_file.ends_with("ScoutingView.tscn"):
		save_current()
		change_scene_smooth("res://ui/Views/HubView.tscn")
		return true
	if scene_file.ends_with("HubView.tscn"):
		save_current()
		_show_exit_confirm(
			"게임 종료",
			"RallyManager를 종료하시겠습니까?",
			"종료",
			func() -> void:
				tree.quit()
		)
		return true
	if scene_file.ends_with("TitleView.tscn"):
		var sp: Variant = cur.get("_scenario_panel")
		if sp is Control and (sp as Control).visible:
			(sp as Control).visible = false
			var mb: Variant = cur.get("_main_menu_box")
			if mb is Control:
				(mb as Control).visible = true
			return true
		_show_exit_confirm(
			"게임 종료",
			"RallyManager를 종료하시겠습니까?",
			"종료",
			func() -> void:
				tree.quit()
		)
		return true

	_show_exit_confirm(
		"게임 종료",
		"RallyManager를 종료하시겠습니까?",
		"종료",
		func() -> void:
			tree.quit()
	)
	return true


func _ensure_exit_confirm_ui() -> void:
	if _exit_layer != null and is_instance_valid(_exit_layer):
		return
	_exit_layer = CanvasLayer.new()
	_exit_layer.layer = 120
	_exit_layer.visible = false
	add_child(_exit_layer)

	var root_ctrl: Control = Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://ui/theme/rally_pixel_theme.tres"):
		var t_res: Resource = ResourceLoader.load("res://ui/theme/rally_pixel_theme.tres")
		if t_res is Theme:
			root_ctrl.theme = t_res as Theme
	_exit_layer.add_child(root_ctrl)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.06, 0.09, 0.15, 0.80)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root_ctrl.add_child(dim)

	var card: PanelContainer = PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -148.0
	card.offset_right = 148.0
	card.offset_top = -82.0
	card.offset_bottom = 82.0
	root_ctrl.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var hdr: PanelContainer = PanelContainer.new()
	hdr.theme_type_variation = &"HudPanel"
	vbox.add_child(hdr)

	_exit_title_lbl = Label.new()
	_exit_title_lbl.text = "게임 종료"
	_exit_title_lbl.theme_type_variation = &"SectionHeader"
	_exit_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_exit_title_lbl.add_theme_font_size_override("font_size", 10)
	hdr.add_child(_exit_title_lbl)

	var body_card: PanelContainer = PanelContainer.new()
	body_card.theme_type_variation = &"CardPanel"
	body_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(body_card)

	_exit_body_lbl = Label.new()
	_exit_body_lbl.text = "RallyManager를 종료하시겠습니까?"
	_exit_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_exit_body_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_exit_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_exit_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_exit_body_lbl.add_theme_font_size_override("font_size", 8)
	_exit_body_lbl.add_theme_color_override("font_color", Color("#F1F5F9"))
	body_card.add_child(_exit_body_lbl)

	var brow: HBoxContainer = HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 8)
	vbox.add_child(brow)

	_exit_cancel_btn = Button.new()
	_exit_cancel_btn.text = "취소"
	_exit_cancel_btn.theme_type_variation = &"SubtleButton"
	InputHandler.ensure_touch_target(_exit_cancel_btn, 102.0, 24.0)
	_exit_cancel_btn.add_theme_font_size_override("font_size", 8)
	_exit_cancel_btn.pressed.connect(func() -> void:
		var snd: Object = get_node_or_null("/root/SoundManager")
		if snd != null:
			snd.call("play_click")
		_close_exit_confirm()
	)
	brow.add_child(_exit_cancel_btn)

	_exit_confirm_btn = Button.new()
	_exit_confirm_btn.text = "종료"
	_exit_confirm_btn.theme_type_variation = &"DangerButton"
	InputHandler.ensure_touch_target(_exit_confirm_btn, 108.0, 24.0)
	_exit_confirm_btn.add_theme_font_size_override("font_size", 8)
	_exit_confirm_btn.pressed.connect(func() -> void:
		var snd: Object = get_node_or_null("/root/SoundManager")
		if snd != null:
			snd.call("play_click")
		var cb: Callable = _exit_action
		_close_exit_confirm()
		if cb.is_valid():
			cb.call()
	)
	brow.add_child(_exit_confirm_btn)


func _show_exit_confirm(title_txt: String, body_txt: String, confirm_txt: String, on_confirm: Callable) -> void:
	_ensure_exit_confirm_ui()
	_exit_title_lbl.text = title_txt
	_exit_body_lbl.text = body_txt
	_exit_confirm_btn.text = confirm_txt
	_exit_action = on_confirm
	_exit_layer.visible = true


func _close_exit_confirm() -> void:
	if _exit_layer != null and is_instance_valid(_exit_layer):
		_exit_layer.visible = false
	_exit_action = Callable()


var _fade_layer: CanvasLayer = null
var _fade_rect: ColorRect = null
var _is_transitioning: bool = false


func change_scene_smooth(scene_path: String) -> void:
	var tree: SceneTree = get_tree()
	if tree == null or _is_transitioning:
		return
	if _fade_layer == null or not is_instance_valid(_fade_layer):
		_fade_layer = CanvasLayer.new()
		_fade_layer.layer = 115
		add_child(_fade_layer)
		_fade_rect = ColorRect.new()
		_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fade_rect.color = Color(0.075, 0.125, 0.22, 0.0)
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
		_fade_layer.add_child(_fade_rect)
	_is_transitioning = true
	_fade_layer.visible = true
	_fade_rect.color = Color(0.075, 0.125, 0.22, 0.0)
	var tw_out: Tween = create_tween()
	tw_out.tween_property(_fade_rect, "color:a", 1.0, 0.09)
	await tw_out.finished
	tree.change_scene_to_file(scene_path)
	await tree.process_frame
	var tw_in: Tween = create_tween()
	tw_in.tween_property(_fade_rect, "color:a", 0.0, 0.12)
	await tw_in.finished
	if _fade_layer != null and is_instance_valid(_fade_layer):
		_fade_layer.visible = false
	_is_transitioning = false
