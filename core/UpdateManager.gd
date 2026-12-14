extends Node

## Google Play 인앱 업데이트 (Immediate) 관리 싱글톤 (Autoload: UpdateManager)
## 앱 첫 화면 진입 시 Play Store에서 새 버전이 있는지 확인하고, 플레이스토어 이동 없이 앱 내에서 즉시 업데이트를 진행합니다.

signal update_available_detected(available_version_code: int, immediate_allowed: bool)
signal update_status_changed(status_code: String, message: String)

var _plugin: Object = null
var _checked_once: bool = false
var update_available: bool = false
var available_version_code: int = 0
var immediate_allowed: bool = false


func _ready() -> void:
	_init_plugin()


func _init_plugin() -> void:
	if not Engine.has_singleton("RallyInAppUpdate"):
		return
	_plugin = Engine.get_singleton("RallyInAppUpdate")
	if _plugin == null:
		return
	if _plugin.has_signal("update_checked"):
		_plugin.connect("update_checked", _on_update_checked)
	if _plugin.has_signal("update_flow_result"):
		_plugin.connect("update_flow_result", _on_update_flow_result)


func is_plugin_available() -> bool:
	return _plugin != null


func check_for_update(force: bool = false) -> void:
	if _checked_once and not force:
		if update_available:
			update_available_detected.emit(available_version_code, immediate_allowed)
		return
	_checked_once = true
	if _plugin == null:
		update_status_changed.emit("up_to_date", "")
		return
	update_status_changed.emit("checking", "업데이트 확인 중...")
	_plugin.call("checkForUpdate")


func start_in_app_update() -> bool:
	if _plugin == null:
		update_status_changed.emit("unavailable", "이 기기에서는 인앱 업데이트를 지원하지 않습니다.")
		return false
	update_status_changed.emit("starting", "Google Play 인앱 업데이트를 시작합니다...")
	_plugin.call("startImmediateUpdate")
	return true


func _on_update_checked(is_avail: bool, ver_code: int, imm_allowed: bool, err_msg: String) -> void:
	update_available = is_avail
	available_version_code = ver_code
	immediate_allowed = imm_allowed
	if is_avail:
		update_status_changed.emit("available", "새 버전(빌드 %d)을 사용할 수 있습니다." % ver_code)
		update_available_detected.emit(ver_code, imm_allowed)
	elif err_msg != "":
		update_status_changed.emit("error", err_msg)
	else:
		update_status_changed.emit("up_to_date", "")


func _on_update_flow_result(result_code: int, message: String) -> void:
	if result_code == -1: # Activity.RESULT_OK == -1 on Android
		update_status_changed.emit("ok", message)
	elif result_code == 0: # Activity.RESULT_CANCELED == 0 on Android
		update_status_changed.emit("canceled", message)
	else:
		update_status_changed.emit("error", message)
