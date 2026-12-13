extends Node

## 시즌 1 무료 체험 -> 시즌 2+ 영구 소장 잠금 해제 관리 싱글톤 (Autoload: PurchaseManager)
## 실제 Google Play Billing / Steamworks 결제 플러그인 연동 훅을 포함하며, 오프라인 영구 상태를 저장합니다.

signal unlock_changed(is_unlocked: bool)

const PURCHASE_PATH: String = "user://purchase_state.json"
const FULL_SKU: String = "rally_manager_full"
const PRICE_LABEL: String = "$7.99 / ₩9,900"

var unlocked: bool = false
var purchase_utc: String = ""


func _ready() -> void:
	_load_state()


func _load_state() -> void:
	unlocked = false
	purchase_utc = ""
	if not FileAccess.file_exists(PURCHASE_PATH):
		return
	var f: FileAccess = FileAccess.open(PURCHASE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		var d: Dictionary = parsed as Dictionary
		unlocked = bool(d.get("unlocked", false))
		purchase_utc = str(d.get("purchase_utc", ""))


func _save_state() -> bool:
	var f: FileAccess = FileAccess.open(PURCHASE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	var payload: Dictionary = {
		"unlocked": unlocked,
		"sku": FULL_SKU,
		"price_label": PRICE_LABEL,
		"purchase_utc": purchase_utc
	}
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return true


func is_unlocked() -> bool:
	return unlocked


func can_advance_to_season(next_season: int) -> bool:
	if next_season <= 1:
		return true
	return unlocked


func purchase_full_version() -> Dictionary:
	# [스토어 연동 지점] 실제 빌드 시 GooglePlayBilling / Steamworks query & purchase 콜백을 연결합니다.
	unlocked = true
	purchase_utc = Time.get_datetime_string_from_system(true) + "Z"
	_save_state()
	unlock_changed.emit(true)
	return {"ok": true, "unlocked": true, "message": "정식판 영구 소장이 완료되었습니다! 시즌 2 비시즌 드래프트로 이동합니다."}


func restore_purchases() -> Dictionary:
	_load_state()
	if unlocked:
		unlock_changed.emit(true)
		return {"ok": true, "unlocked": true, "message": "이전 구매 내역이 확인되어 잠금이 해제되었습니다."}
	return {"ok": false, "unlocked": false, "message": "복원할 정식판 구매 내역이 없습니다."}


func reset_trial_for_test() -> void:
	unlocked = false
	purchase_utc = ""
	if FileAccess.file_exists(PURCHASE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PURCHASE_PATH))
	unlock_changed.emit(false)
