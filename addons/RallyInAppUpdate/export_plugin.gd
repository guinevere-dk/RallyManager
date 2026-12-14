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
	func _supports_platform(platform):
		if platform is EditorExportPlatformAndroid:
			return true
		return false

	func _get_android_dependencies(_platform, _debug):
		return PackedStringArray([
			"com.google.android.play:app-update:2.1.0"
		])

	func _get_name():
		return "RallyInAppUpdate"
