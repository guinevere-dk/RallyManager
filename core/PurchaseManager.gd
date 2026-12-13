extends Node

## 시즌 1 무료 체험 -> 시즌 2+ 영구 소장 잠금 해제 관리 싱글톤 (Autoload: PurchaseManager)
## Google Play Billing v3.3.0 (Gradle Android 빌드) 및 데스크톱/디버그 APK 오프라인 폴백을 지원합니다.

signal unlock_changed(is_unlocked: bool)
signal billing_status_changed(status_code: String, message: String)
signal price_loaded(formatted_price: String)

const PURCHASE_PATH: String = "user://purchase_state.json"
const FULL_SKU: String = "rally_manager_full"
const PRICE_LABEL: String = "$7.99 / ₩9,900"

var unlocked: bool = false
var purchase_utc: String = ""
var formatted_price: String = PRICE_LABEL

var _billing_client: BillingClient = null
var _billing_ready: bool = false
var _product_details_ready: bool = false
var _pending_purchase: bool = false
var _manual_restore_requested: bool = false
var _purchase_option_id: String = ""
var _offer_id: String = ""


func _ready() -> void:
	_load_state()
	_init_google_play_billing()


func _init_google_play_billing() -> void:
	if not Engine.has_singleton("GodotGooglePlayBilling"):
		return
	_billing_client = BillingClient.new()
	add_child(_billing_client)
	_billing_client.connected.connect(_on_billing_connected)
	_billing_client.disconnected.connect(_on_billing_disconnected)
	_billing_client.connect_error.connect(_on_billing_connect_error)
	_billing_client.query_product_details_response.connect(_on_query_product_details_response)
	_billing_client.query_purchases_response.connect(_on_query_purchases_response)
	_billing_client.on_purchase_updated.connect(_on_purchase_updated)
	_billing_client.acknowledge_purchase_response.connect(_on_acknowledge_purchase_response)
	_billing_client.start_connection()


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
		"price_label": formatted_price,
		"purchase_utc": purchase_utc
	}
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return true


func _grant_unlock() -> void:
	var changed: bool = not unlocked
	unlocked = true
	if purchase_utc == "":
		purchase_utc = Time.get_datetime_string_from_system(true) + "Z"
	_save_state()
	if changed:
		unlock_changed.emit(true)


func _safe_str(dict_val: Dictionary, key: String) -> String:
	var raw: Variant = dict_val.get(key, "")
	if raw == null:
		return ""
	return str(raw)


func _purchase_has_full_sku(p: Dictionary) -> bool:
	var raw_ids: Variant = p.get("product_ids", [])
	if typeof(raw_ids) == TYPE_PACKED_STRING_ARRAY or typeof(raw_ids) == TYPE_ARRAY:
		for item: Variant in raw_ids:
			if str(item) == FULL_SKU:
				return true
	return _safe_str(p, "product_id") == FULL_SKU


func _on_billing_connected() -> void:
	_billing_ready = true
	if _billing_client == null:
		return
	_billing_client.query_product_details(PackedStringArray([FULL_SKU]), BillingClient.ProductType.INAPP)
	_billing_client.query_purchases(BillingClient.ProductType.INAPP)


func _on_billing_disconnected() -> void:
	_billing_ready = false


func _on_billing_connect_error(response_code: int, debug_message: String) -> void:
	_billing_ready = false
	if _pending_purchase or _manual_restore_requested:
		_pending_purchase = false
		_manual_restore_requested = false
		billing_status_changed.emit("error", "Google Play 연결 실패 (%d): %s" % [response_code, debug_message])


func _on_query_product_details_response(response: Dictionary) -> void:
	var code: int = int(response.get("response_code", -1))
	if code == BillingClient.BillingResponseCode.OK:
		var details_list: Variant = response.get("product_details", [])
		if typeof(details_list) == TYPE_ARRAY:
			for item: Variant in details_list as Array:
				if typeof(item) != TYPE_DICTIONARY:
					continue
				var pd: Dictionary = item as Dictionary
				if _safe_str(pd, "product_id") == FULL_SKU:
					_parse_one_time_offers(pd)
					_product_details_ready = true
					break
		if _pending_purchase:
			_pending_purchase = false
			if _product_details_ready:
				_launch_play_purchase()
			else:
				billing_status_changed.emit("error", "스토어에서 상품(%s)을 찾을 수 없습니다." % FULL_SKU)
	elif _pending_purchase:
		_pending_purchase = false
		billing_status_changed.emit("error", "스토어 상품 정보를 불러오지 못했습니다. (코드 %d)" % code)


func _parse_one_time_offers(pd: Dictionary) -> void:
	var offers_var: Variant = pd.get("one_time_purchase_offer_details_list", null)
	if typeof(offers_var) == TYPE_ARRAY:
		var offers: Array = offers_var as Array
		var chosen: Dictionary = {}
		for o_var: Variant in offers:
			if typeof(o_var) != TYPE_DICTIONARY:
				continue
			var o: Dictionary = o_var as Dictionary
			if chosen.is_empty():
				chosen = o
			if _safe_str(o, "offer_id") == "":
				chosen = o
				break
		if not chosen.is_empty():
			var fp: String = _safe_str(chosen, "formatted_price")
			if fp != "":
				formatted_price = fp
				price_loaded.emit(formatted_price)
			_purchase_option_id = _safe_str(chosen, "purchase_option_id")
			_offer_id = _safe_str(chosen, "offer_id")
			return
	var legacy_offer: Variant = pd.get("one_time_purchase_offer_details", null)
	if typeof(legacy_offer) == TYPE_DICTIONARY:
		var fp2: String = _safe_str(legacy_offer as Dictionary, "formatted_price")
		if fp2 != "":
			formatted_price = fp2
			price_loaded.emit(formatted_price)


func _on_query_purchases_response(response: Dictionary) -> void:
	var code: int = int(response.get("response_code", -1))
	var found_owned: bool = false
	if code == BillingClient.BillingResponseCode.OK:
		var purchases_var: Variant = response.get("purchases", [])
		if typeof(purchases_var) == TYPE_ARRAY:
			for item: Variant in purchases_var as Array:
				if typeof(item) != TYPE_DICTIONARY:
					continue
				var p: Dictionary = item as Dictionary
				if _purchase_has_full_sku(p) and int(p.get("purchase_state", 0)) == BillingClient.PurchaseState.PURCHASED:
					found_owned = true
					if not bool(p.get("is_acknowledged", false)) and _billing_client != null:
						var tok: String = _safe_str(p, "purchase_token")
						if tok != "":
							_billing_client.acknowledge_purchase(tok)
					_grant_unlock()
					break
	if _manual_restore_requested:
		_manual_restore_requested = false
		if found_owned:
			billing_status_changed.emit("restored", "이전 구매 내역이 확인되어 잠금이 해제되었습니다.")
		elif code == BillingClient.BillingResponseCode.OK:
			billing_status_changed.emit("error", "복원할 정식판 구매 내역이 없습니다.")
		else:
			billing_status_changed.emit("error", "구매 복원 확인 실패 (코드 %d)" % code)


func _on_purchase_updated(response: Dictionary) -> void:
	var code: int = int(response.get("response_code", -1))
	if code == BillingClient.BillingResponseCode.OK:
		var purchases_var: Variant = response.get("purchases", [])
		var granted: bool = false
		var has_pending: bool = false
		if typeof(purchases_var) == TYPE_ARRAY:
			for item: Variant in purchases_var as Array:
				if typeof(item) != TYPE_DICTIONARY:
					continue
				var p: Dictionary = item as Dictionary
				if not _purchase_has_full_sku(p):
					continue
				var p_state: int = int(p.get("purchase_state", 0))
				if p_state == BillingClient.PurchaseState.PURCHASED:
					if not bool(p.get("is_acknowledged", false)) and _billing_client != null:
						var tok: String = _safe_str(p, "purchase_token")
						if tok != "":
							_billing_client.acknowledge_purchase(tok)
					_grant_unlock()
					granted = true
				elif p_state == BillingClient.PurchaseState.PENDING:
					has_pending = true
		if granted:
			billing_status_changed.emit("unlocked", "정식판 영구 소장이 완료되었습니다! 시즌 2 비시즌 드래프트로 이동합니다.")
		elif has_pending:
			billing_status_changed.emit("pending", "결제가 대기 중입니다. 승인 완료 후 자동 해제됩니다.")
	elif code == BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED:
		_manual_restore_requested = true
		if _billing_client != null:
			_billing_client.query_purchases(BillingClient.ProductType.INAPP)
	elif code == BillingClient.BillingResponseCode.USER_CANCELED:
		billing_status_changed.emit("canceled", "결제가 취소되었습니다.")
	else:
		billing_status_changed.emit("error", "결제 오류 (코드 %d)" % code)


func _on_acknowledge_purchase_response(response: Dictionary) -> void:
	if int(response.get("response_code", -1)) == BillingClient.BillingResponseCode.OK:
		_grant_unlock()


func _launch_play_purchase() -> Dictionary:
	if _billing_client == null:
		return {"ok": false, "pending": false, "unlocked": unlocked, "message": "결제 모듈이 준비되지 않았습니다."}
	var launch_res: Dictionary = _billing_client.purchase(FULL_SKU, _purchase_option_id, _offer_id, false)
	var code: int = int(launch_res.get("response_code", BillingClient.BillingResponseCode.OK))
	if code == BillingClient.BillingResponseCode.OK:
		return {"ok": true, "pending": true, "unlocked": false, "message": "Google Play 결제창을 여는 중..."}
	var dbg: String = _safe_str(launch_res, "debug_message")
	var msg: String = "결제창 실행 실패 (코드 %d)%s" % [code, (": " + dbg) if dbg != "" else ""]
	billing_status_changed.emit("error", msg)
	return {"ok": false, "pending": false, "unlocked": false, "message": msg}


func is_unlocked() -> bool:
	return unlocked


func get_formatted_price() -> String:
	return formatted_price


func is_play_billing_active() -> bool:
	return _billing_client != null


func can_advance_to_season(next_season: int) -> bool:
	if next_season <= 1:
		return true
	return unlocked


func purchase_full_version() -> Dictionary:
	if _billing_client != null:
		if not _billing_ready:
			_pending_purchase = true
			_billing_client.start_connection()
			return {"ok": true, "pending": true, "unlocked": false, "message": "Google Play 스토어에 연결 중..."}
		if not _product_details_ready:
			_pending_purchase = true
			_billing_client.query_product_details(PackedStringArray([FULL_SKU]), BillingClient.ProductType.INAPP)
			return {"ok": true, "pending": true, "unlocked": false, "message": "상품 정보를 불러오는 중..."}
		return _launch_play_purchase()
	_grant_unlock()
	return {"ok": true, "pending": false, "unlocked": true, "message": "정식판 영구 소장이 완료되었습니다! 시즌 2 비시즌 드래프트로 이동합니다."}


func restore_purchases() -> Dictionary:
	if _billing_client != null:
		_manual_restore_requested = true
		if _billing_ready:
			_billing_client.query_purchases(BillingClient.ProductType.INAPP)
		else:
			_billing_client.start_connection()
		return {"ok": true, "pending": true, "unlocked": unlocked, "message": "Google Play 구매 내역을 확인 중..."}
	_load_state()
	if unlocked:
		unlock_changed.emit(true)
		return {"ok": true, "pending": false, "unlocked": true, "message": "이전 구매 내역이 확인되어 잠금이 해제되었습니다."}
	return {"ok": false, "pending": false, "unlocked": false, "message": "복원할 정식판 구매 내역이 없습니다."}


func reset_trial_for_test() -> void:
	unlocked = false
	purchase_utc = ""
	if FileAccess.file_exists(PURCHASE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PURCHASE_PATH))
	unlock_changed.emit(false)
