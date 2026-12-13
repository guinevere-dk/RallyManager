extends Node

## 3-B단계 smoke test 및 TitleView 진입점

func _ready() -> void:
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
	var cap_dir: String = _get_capture_arg()
	if cap_dir != "":
		call_deferred("_run_phase3b_capture", cap_dir)
		return
	get_tree().call_deferred("change_scene_to_file", "res://ui/Views/TitleView.tscn")


func _get_capture_arg() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-phase3b="):
			return arg.trim_prefix("--capture-phase3b=")
	return ""


func _run_phase3b_capture(cap_dir: String) -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null:
		gs.call("new_career", "rebuild_dynasty", 1, "블루 스톰 VC")

	var title_scene: PackedScene = load("res://ui/Views/TitleView.tscn") as PackedScene
	var title_inst: Node = title_scene.instantiate()
	add_child(title_inst)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cap_dir.path_join("phase3b_title.png"))
	title_inst.queue_free()

	var hub_scene: PackedScene = load("res://ui/Views/HubView.tscn") as PackedScene
	var hub_inst: Node = hub_scene.instantiate()
	add_child(hub_inst)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cap_dir.path_join("phase3b_hub.png"))
	hub_inst.queue_free()

	var scout_scene: PackedScene = load("res://ui/Views/ScoutingView.tscn") as PackedScene
	var scout_inst: Node = scout_scene.instantiate()
	add_child(scout_inst)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cap_dir.path_join("phase3b_scouting.png"))
	scout_inst.queue_free()

	var market_scene: PackedScene = load("res://ui/Views/MarketView.tscn") as PackedScene
	var market_inst: Node = market_scene.instantiate()
	add_child(market_inst)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cap_dir.path_join("phase3b_market.png"))
	market_inst.queue_free()

	print("[Main] Captured Phase 3-B screenshots into %s" % cap_dir)
	get_tree().quit(0)
