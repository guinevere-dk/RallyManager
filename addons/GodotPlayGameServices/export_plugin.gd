@tool
extends EditorPlugin

const DEFAULT_GAME_ID: String = "1084430605206"

var _export_plugin: PlayGamesAndroidExportPlugin


func _enter_tree() -> void:
	_export_plugin = PlayGamesAndroidExportPlugin.new()
	add_export_plugin(_export_plugin)


func _exit_tree() -> void:
	if _export_plugin != null:
		remove_export_plugin(_export_plugin)
		_export_plugin = null


class PlayGamesAndroidExportPlugin extends EditorExportPlugin:
	var _plugin_name: String = "GodotPlayGameServices"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
		var raw_opt: Variant = get_option("godot_play_game_services/game_id")
		var game_id: String = str(raw_opt).strip_edges() if raw_opt != null else ""
		if game_id == "":
			game_id = DEFAULT_GAME_ID
		var values_dir: String = ProjectSettings.globalize_path("res://android/build/res/values")
		DirAccess.make_dir_recursive_absolute(values_dir)
		var xml_path: String = "res://android/build/res/values/play_games_strings.xml"
		var file: FileAccess = FileAccess.open(xml_path, FileAccess.WRITE)
		if file != null:
			file.store_string(
				"<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<resources>\n\t<string translatable=\"false\" name=\"game_services_project_id\">%s</string>\n</resources>\n"
				% game_id
			)
			print("[%s] Wrote game_services_project_id=%s to %s" % [_plugin_name, game_id, xml_path])
		else:
			printerr("[%s] Failed to write %s" % [_plugin_name, xml_path])

	func _get_android_libraries(_platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		if debug:
			return PackedStringArray([_plugin_name + "/bin/debug/" + _plugin_name + "-debug.aar"])
		return PackedStringArray([_plugin_name + "/bin/release/" + _plugin_name + "-release.aar"])

	func _get_android_dependencies(platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		if not _supports_platform(platform):
			return PackedStringArray()
		return PackedStringArray([
			"com.google.code.gson:gson:2.11.0",
			"com.google.android.gms:play-services-games-v2:21.0.0",
		])

	func _get_android_manifest_application_element_contents(platform: EditorExportPlatform, _debug: bool) -> String:
		if not _supports_platform(platform):
			return ""
		return (
			"<meta-data android:name=\"com.google.android.gms.games.APP_ID\" android:value=\"@string/game_services_project_id\"/>\n"
			+ "<activity android:name=\"com.google.android.gms.games.internal.v2.resolution.GamesResolutionActivity\" "
			+ "android:exported=\"false\" android:screenOrientation=\"landscape\" "
			+ "android:configChanges=\"keyboard|keyboardHidden|screenLayout|screenSize|orientation\" "
			+ "android:theme=\"@style/Theme.Games.Transparent\" "
			+ "tools:replace=\"android:screenOrientation\"/>"
		)

	func _get_name() -> String:
		return _plugin_name

	func _get_export_options(platform: EditorExportPlatform) -> Array[Dictionary]:
		var options: Array[Dictionary] = []
		if not _supports_platform(platform):
			return options
		options.append({
			"option": {
				"name": "godot_play_game_services/game_id",
				"type": TYPE_STRING,
				"hint": PROPERTY_HINT_NONE,
				"hint_string": "Google Play Games Services 12-digit Project ID (APP_ID).",
			},
			"default_value": DEFAULT_GAME_ID,
		})
		return options
