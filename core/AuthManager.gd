class_name AuthManager
extends RefCounted

## 로그인/계정 관리 (Google Play Games Services v2 + 게스트)
##
## 방식 선택:
## - 게스트: 기기 로컬 UUID 발급, user://auth.json에 저장. 서버 없이 즉시 동작.
## - Google: Play Games Services Android 플러그인 싱글톤(GodotPlayGameServices v3.4.0 등)을
##   런타임 탐지해 연동. 플러그인이 없으면 "준비 중" 상태로 표시하고 게스트로 폴백한다.
##   Play Console / GCP 프로젝트 ID (APP_ID): 1084430605206 (com.dksoft.rallymanager)
##
## 사용자 ID 체계 (온라인 배틀 전제):
## - 내부 user_id는 provider와 무관한 UUID로 고정한다. 게스트로 시작해 나중에
##   Google을 연결해도 user_id가 바뀌지 않아 전적/랭킹이 이어진다.
## - provider_id: 게스트는 guest:<uuid>, Google은 playgames:<player_id>.
## - 서버 도입 시: 클라이언트 user_id를 신뢰하지 말고, request_server_auth_code()로 받은
##   Play Games OAuth server auth code를 서버에서 검증해 user_id에 바인딩할 것.

const SAVE_PATH: String = "user://auth.json"
const PLAY_GAMES_APP_ID: String = "1084430605206"
const PROVIDER_NONE: String = "none"
const PROVIDER_GUEST: String = "guest"
const PROVIDER_GOOGLE: String = "google"

const _PGS_SINGLETONS: Array[String] = [
	"GodotPlayGameServices",
	"GodotGooglePlayGameServices",
	"GodotPlayGamesServices",
	"GooglePlayGamesServices",
]

static var _state: Dictionary = {}
static var _loaded: bool = false
static var _pgs: Object = null
static var _pgs_signals_connected: bool = false
static var _pgs_singleton_name: String = ""
static var _last_error: String = ""
static var _pending_google: bool = false
static var _awaiting_profile: bool = false
static var _pending_callback: Callable = Callable()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_state = {
		"user_id": "",
		"provider": PROVIDER_NONE,
		"provider_id": "",
		"display_name": "",
		"linked_google_id": "",
		"explicit_logout": false,
		"created_at": 0,
		"last_login_at": 0,
	}
	if FileAccess.file_exists(SAVE_PATH):
		var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				var d: Dictionary = parsed as Dictionary
				for k in d.keys():
					_state[k] = d[k]


static func _save() -> void:
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_state))


static func _new_uuid() -> String:
	var bytes: PackedByteArray = Crypto.new().generate_random_bytes(16)
	bytes[6] = (bytes[6] & 0x0f) | 0x40
	bytes[8] = (bytes[8] & 0x3f) | 0x80
	var hex: String = bytes.hex_encode()
	return "%s-%s-%s-%s-%s" % [
		hex.substr(0, 8), hex.substr(8, 4), hex.substr(12, 4),
		hex.substr(16, 4), hex.substr(20, 12),
	]


static func is_logged_in() -> bool:
	_ensure_loaded()
	return str(_state.get("provider", PROVIDER_NONE)) != PROVIDER_NONE \
		and str(_state.get("user_id", "")) != ""


static func provider() -> String:
	_ensure_loaded()
	return str(_state.get("provider", PROVIDER_NONE))


static func user_id() -> String:
	_ensure_loaded()
	return str(_state.get("user_id", ""))


static func display_name() -> String:
	_ensure_loaded()
	var n: String = str(_state.get("display_name", ""))
	if n != "":
		return n
	match provider():
		PROVIDER_GOOGLE:
			return "Google 게이머"
		PROVIDER_GUEST:
			return "게스트"
		_:
			return "로그인 안 됨"


## 타이틀/허브 표시용 한 줄 요약
static func account_summary() -> String:
	if not is_logged_in():
		return "로그인 안 됨"
	var tag: String = "Google" if provider() == PROVIDER_GOOGLE else "게스트"
	return "%s · %s" % [tag, display_name()]


## 게스트 로그인: 기존 user_id가 있으면 재사용 (로그아웃 후 재로그인도 같은 계정)
static func login_guest() -> Dictionary:
	_ensure_loaded()
	if str(_state.get("user_id", "")) == "":
		_state["user_id"] = _new_uuid()
		_state["created_at"] = int(Time.get_unix_time_from_system())
	_state["provider"] = PROVIDER_GUEST
	_state["provider_id"] = "guest:" + str(_state["user_id"])
	_state["explicit_logout"] = false
	if str(_state.get("display_name", "")) == "" or str(_state.get("display_name", "")) == "Google 게이머":
		_state["display_name"] = "게스트 감독"
	_state["last_login_at"] = int(Time.get_unix_time_from_system())
	_save()
	return {"ok": true, "provider": PROVIDER_GUEST, "user_id": _state["user_id"]}


static func _pgs_has_method(pgs: Object, method_name: String) -> bool:
	if pgs == null:
		return false
	if pgs.has_method("has_java_method") and bool(pgs.call("has_java_method", method_name)):
		return true
	return pgs.has_method(method_name)


static func _find_pgs() -> Object:
	if _pgs != null:
		return _pgs
	for sname in _PGS_SINGLETONS:
		if Engine.has_singleton(sname):
			_pgs = Engine.get_singleton(sname)
			if _pgs != null:
				_pgs_singleton_name = sname
				_last_error = ""
				if _pgs_has_method(_pgs, "initialize"):
					_pgs.call("initialize")
				break
	if _pgs == null:
		_last_error = "singleton_not_found"
	return _pgs


static func last_debug_info() -> String:
	var has_pgs: bool = (_find_pgs() != null)
	if has_pgs:
		var has_signin: bool = _pgs_has_method(_pgs, "signIn")
		var has_auth: bool = _pgs.has_signal("userAuthenticated")
		return "pgs=%s signin=%s sig=%s err=%s" % [_pgs_singleton_name, str(has_signin), str(has_auth), _last_error]
	return "pgs=none os=%s err=%s" % [OS.get_name(), _last_error]


static func google_available() -> bool:
	return _find_pgs() != null


## 앱 시작 시 Play Games Services v2 자동 로그인 세션 동기화.
## 사용자가 명시적으로 게스트를 선택했거나 로그아웃한 경우에는 자동 덮어쓰지 않는다.
static func sync_silent_google_session(on_result: Callable = Callable()) -> void:
	_ensure_loaded()
	if provider() == PROVIDER_GUEST or bool(_state.get("explicit_logout", false)):
		return
	var pgs: Object = _find_pgs()
	if pgs == null or _pending_google:
		return
	if not _pgs_has_method(pgs, "isAuthenticated"):
		return
	_pending_google = true
	_pending_callback = on_result
	_connect_pgs_signals(pgs)
	pgs.call("isAuthenticated")


## Google 수동 로그인 시도. 플러그인이 없으면 ok=false, reason="plugin_missing".
## 플러그인이 있으면 비동기로 on_result(ok: bool, player_id: String) 콜백을 호출한다.
static func login_google(on_result: Callable = Callable()) -> Dictionary:
	_ensure_loaded()
	var pgs: Object = _find_pgs()
	if pgs == null:
		_last_error = "plugin_missing"
		return {"ok": false, "reason": "plugin_missing", "debug": last_debug_info()}
	if _pending_google:
		_pending_callback = on_result
		return {"ok": true, "pending": true}
	_state["explicit_logout"] = false
	_pending_google = true
	_pending_callback = on_result
	_connect_pgs_signals(pgs)
	if _pgs_has_method(pgs, "signIn"):
		pgs.call("signIn")
	elif _pgs_has_method(pgs, "signInShowPopup"):
		pgs.call("signInShowPopup")
	elif _pgs_has_method(pgs, "login"):
		pgs.call("login")
	else:
		_pending_google = false
		_pending_callback = Callable()
		_last_error = "plugin_no_signin_method"
		return {"ok": false, "reason": "plugin_no_signin_method", "debug": last_debug_info()}
	return {"ok": true, "pending": true}


static func _connect_pgs_signals(pgs: Object) -> void:
	if _pgs_signals_connected:
		return
	_pgs_signals_connected = true
	# GodotPlayGameServices v3.x (Iakobs): userAuthenticated(bool) + currentPlayerLoaded(json_str)
	if pgs.has_signal("userAuthenticated") and not pgs.is_connected("userAuthenticated", _on_pgs_auth):
		pgs.connect("userAuthenticated", _on_pgs_auth)
	if pgs.has_signal("currentPlayerLoaded") and not pgs.is_connected("currentPlayerLoaded", _on_pgs_player_loaded):
		pgs.connect("currentPlayerLoaded", _on_pgs_player_loaded)
	# 구형 v2 / PGSGP 호환
	if pgs.has_signal("signInUserAuthenticated") and not pgs.is_connected("signInUserAuthenticated", _on_pgs_auth):
		pgs.connect("signInUserAuthenticated", _on_pgs_auth)
	if pgs.has_signal("_on_sign_in_success") and not pgs.is_connected("_on_sign_in_success", _on_pgs_legacy_success):
		pgs.connect("_on_sign_in_success", _on_pgs_legacy_success)
	if pgs.has_signal("_on_sign_in_failed") and not pgs.is_connected("_on_sign_in_failed", _on_pgs_legacy_failed):
		pgs.connect("_on_sign_in_failed", _on_pgs_legacy_failed)


static func _finish_pending(ok: bool, pid: String) -> void:
	_pending_google = false
	_awaiting_profile = false
	var cb: Callable = _pending_callback
	_pending_callback = Callable()
	if cb.is_valid():
		cb.call(ok, pid)


static func _on_pgs_auth(authenticated: bool) -> void:
	if not authenticated:
		_last_error = "userAuthenticated=false"
		_finish_pending(false, "")
		return
	var pgs: Object = _find_pgs()
	if pgs != null and _pgs_has_method(pgs, "loadCurrentPlayer") and pgs.has_signal("currentPlayerLoaded"):
		_awaiting_profile = true
		pgs.call("loadCurrentPlayer", false)
		return
	var pid: String = str(_state.get("linked_google_id", ""))
	if pgs != null and _pgs_has_method(pgs, "getPlayerId"):
		pid = str(pgs.call("getPlayerId"))
	_apply_google_login(pid, "")
	_finish_pending(true, pid)


static func _on_pgs_player_loaded(player_json: String) -> void:
	var pid: String = str(_state.get("linked_google_id", ""))
	var dname: String = ""
	if player_json != "":
		var parsed: Variant = JSON.parse_string(player_json)
		if parsed is Dictionary:
			var d: Dictionary = parsed as Dictionary
			if d.has("playerId") and str(d["playerId"]) != "":
				pid = str(d["playerId"])
			if d.has("displayName") and str(d["displayName"]) != "":
				dname = str(d["displayName"])
	_apply_google_login(pid, dname)
	if _awaiting_profile or _pending_google:
		_finish_pending(true, pid)


static func _on_pgs_legacy_success(player_id: String) -> void:
	_apply_google_login(player_id, "")
	_finish_pending(true, player_id)


static func _on_pgs_legacy_failed() -> void:
	_finish_pending(false, "")


static func _apply_google_login(player_id: String, gamer_name: String) -> void:
	_ensure_loaded()
	if str(_state.get("user_id", "")) == "":
		_state["user_id"] = _new_uuid()
		_state["created_at"] = int(Time.get_unix_time_from_system())
	_state["provider"] = PROVIDER_GOOGLE
	_state["provider_id"] = "playgames:" + player_id
	_state["linked_google_id"] = player_id
	_state["explicit_logout"] = false
	if gamer_name != "":
		_state["display_name"] = gamer_name
	elif str(_state.get("display_name", "")) == "게스트 감독":
		_state["display_name"] = ""
	_state["last_login_at"] = int(Time.get_unix_time_from_system())
	_save()


## 로그아웃: provider만 해제하고 explicit_logout 플래그를 세워 자동 재로그인을 방지.
## 내부 user_id와 연결 정보는 보존하여 재로그인 시 동일 계정이 이어진다.
static func logout() -> void:
	_ensure_loaded()
	var pgs: Object = _find_pgs()
	if provider() == PROVIDER_GOOGLE and pgs != null:
		if _pgs_has_method(pgs, "signOut"):
			pgs.call("signOut")
		elif _pgs_has_method(pgs, "logout"):
			pgs.call("logout")
	_state["provider"] = PROVIDER_NONE
	_state["provider_id"] = ""
	_state["explicit_logout"] = true
	_save()
