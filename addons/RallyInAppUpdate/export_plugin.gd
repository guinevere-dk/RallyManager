@tool
extends EditorPlugin

var _export_plugin: RallyInAppUpdateExportPlugin


func _enter_tree() -> void:
	_export_plugin = RallyInAppUpdateExportPlugin.new()
	add_export_plugin(_export_plugin)


func _exit_tree() -> void:
	if _export_plugin != null:
		remove_export_plugin(_export_plugin)
		_export_plugin = null


class RallyInAppUpdateExportPlugin extends EditorExportPlugin:
	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
		var src_path: String = "res://addons/RallyInAppUpdate/RallyInAppUpdatePlugin.java"
		var dst_dir: String = ProjectSettings.globalize_path("res://android/build/src/main/java/com/dksoft/rallymanager")
		var dst_path: String = "res://android/build/src/main/java/com/dksoft/rallymanager/RallyInAppUpdatePlugin.java"
		if FileAccess.file_exists(src_path):
			DirAccess.make_dir_recursive_absolute(dst_dir)
			var src_f: FileAccess = FileAccess.open(src_path, FileAccess.READ)
			if src_f != null:
				var code: String = src_f.get_as_text()
				var dst_f: FileAccess = FileAccess.open(dst_path, FileAccess.WRITE)
				if dst_f != null:
					dst_f.store_string(code)

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray([
			"com.google.android.play:app-update:2.1.0",
		])

	func _get_android_manifest_application_element_contents(platform: EditorExportPlatform, _debug: bool) -> String:
		if not _supports_platform(platform):
			return ""
		var manifest_path: String = "res://android/build/src/main/AndroidManifest.xml"
		if FileAccess.file_exists(manifest_path):
			var mf: FileAccess = FileAccess.open(manifest_path, FileAccess.READ)
			if mf != null and mf.get_as_text().contains("org.godotengine.plugin.v2.RallyInAppUpdate"):
				return ""
		return "<meta-data android:name=\"org.godotengine.plugin.v2.RallyInAppUpdate\" android:value=\"com.dksoft.rallymanager.RallyInAppUpdatePlugin\"/>"

	func _get_name() -> String:
		return "RallyInAppUpdate"
