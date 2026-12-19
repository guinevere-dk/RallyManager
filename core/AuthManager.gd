class_name AuthManager
extends RefCounted

## 로그인/계정 관리 (Google Play Games + 게스트)
##
## 방식 선택:
## - 게스트: 기기 로컬 UUID 발급, user://auth.json에 저장. 서버 없이 즉시 동작.
## - Google: Play Games Services Android 플러그인 싱글톤을 런타임 탐지해 연동.
##   플러그인이 없으면 "준비 중" 상태로 표시하고 게스트로 폴백한다.
##   지원 싱글톤: GodotGooglePlayGameServices(Iakobs), GodotPlayGamesServices(PGSGP),
##   GodotPlayGameServices(공식), GooglePlayGamesServices(구형).
## - Firebase Auth는 google-services.json + 별도 플러그인이 필요하고, 온라인 배틀
##   서버가 정해지기 전에는 과해서 보류. 서버 확정 시 이 클래스의 provider만 교체.
##
## 사용자 ID 체계 (온라인 배틀 전제):
## - 내부 user_id는 provider와 무관한 UUID로 고정한다. 게스트로 시작해 나중에
##   Google을 연결해도 user_id가 바뀌지 않아 전적/랭킹이 이어진다.
## - provider_id: 게스트는 guest:<uuid>, Google은 playgames:<player_id>.
## - 서버 도입 시: 클라이언트 user_id를 신뢰하지 말고, Play Games server auth code를
##   서버에서 검증해 user_id에 바인딩할 것. 게스트는 기기 분실 시 복구 불가 안내 필요.

const SAVE_PATH: String = "user://auth.json"
const PROVIDER_NONE: String = "none"
const PROVIDER_GUEST: String = "guest"
const PROVIDER_GOOGLE: String = "google"

const _PGS_SINGLETONS: Array[String] = [
	"GodotGooglePlayGameServices",
	"GodotPlayGamesServices",
	"GodotPlayGameServices",
	"GooglePlayGamesServices",
]

static var _state: Dictionary = {}
static var _loaded: bool = false
static var _pgs: Object = null
static var _pgs_checked: bool = false
static var _pending_google: bool = false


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
		"created_at": 0,
		"last_login_at": 0,
	}
	if FileAccess.file_exists(SAVE_PATH):
		var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				for k in (parsed as Dictionary).keys():
					_state[k] = parsed[k]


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
			return "Google 계정"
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
	if str(_state.get("display_name", "")) == "":
		_state["display_name"] = "게스트 감독"
	_state["last_login_at"] = int(Time.get_unix_time_from_system())
	_save()
	return {"ok": true, "provider": PROVIDER_GUEST, "user_id": _state["user_id"]}


static func _find_pgs() -> Object:
	if _pgs_checked:
		return _pgs
	_pgs_checked = true
	for name in _PGS_SINGLETONS:
		if Engine.has_singleton(name):
			_pgs = Engine.get_singleton(name)
			break
	return _pgs


static func google_available() -> bool:
	return _find_pgs() != null


## Google 로그인 시도. 플러그인이 없으면 ok=false, reason="plugin_missing".
## 플러그인이 있으면 비동기: 결과는 poll_google_login()으로 확인하거나
## on_google_result 콜백(성공 시 player_id 문자열)을 넘긴다.
static func login_google(on_result: Callable = Callable()) -> Dictionary:
	_ensure_loaded()
	var pgs: Object = _find_pgs()
	if pgs == null:
		return {"ok": false, "reason": "plugin_missing"}
	if _pending_google:
		return {"ok": false, "reason": "already_pending"}
	_pending_google = true
	_connect_pgs_signals(pgs, on_result)
	# 플러그인별 메서드명이 달라 존재하는 것만 호출
	if pgs.has_method("signInShowPopup"):
		pgs.call("signInShowPopup")
	elif pgs.has_method("signIn"):
		pgs.call("signIn")
	elif pgs.has_method("login"):
		pgs.call("login")
	else:
		_pending_google = false
		return {"ok": false, "reason": "plugin_no_signin_method"}
	return {"ok": true, "pending": true}


static func _connect_pgs_signals(pgs: Object, on_result: Callable) -> void:
	# Iakobs: signInUserAuthenticated(bool), PGSGP: _on_sign_in_success(player_id)
	if pgs.has_signal("signInUserAuthenticated") \
			and not pgs.is_connected("signInUserAuthenticated", _on_pgs_auth):
		pgs.connect("signInUserAuthenticated", _on_pgs_auth.bind(on_result))
	if pgs.has_signal("_on_sign_in_success") \
			and not pgs.is_connected("_on_sign_in_success", _on_pgs_success):
		pgs.connect("_on_sign_in_success", _on_pgs_success.bind(on_result))
	if pgs.has_signal("_on_sign_in_failed") \
			and not pgs.is_connected("_on_sign_in_failed", _on_pgs_failed):
		pgs.connect("_on_sign_in_failed", _on_pgs_failed.bind(on_result))


static func _on_pgs_auth(authenticated: bool, on_result: Callable) -> void:
	_pending_google = false
	if authenticated:
		# player_id는 플러그인마다 조회법이 달라, 있으면 가져오고 없으면 빈 값 유지
		var pid: String = ""
		var pgs: Object = _find_pgs()
		if pgs != null and pgs.has_method("getPlayerId"):
			pid = str(pgs.call("getPlayerId"))
		_apply_google_login(pid)
		if on_result.is_valid():
			on_result.call(true, pid)
	elif on_result.is_valid():
		on_result.call(false, "")


static func _on_pgs_success(player_id: String, on_result: Callable) -> void:
	_pending_google = false
	_apply_google_login(player_id)
	if on_result.is_valid():
		on_result.call(true, player_id)


static func _on_pgs_failed(on_result: Callable) -> void:
	_pending_google = false
	if on_result.is_valid():
		on_result.call(false, "")


static func _apply_google_login(player_id: String) -> void:
	_ensure_loaded()
	if str(_state.get("user_id", "")) == "":
		_state["user_id"] = _new_uuid()
		_state["created_at"] = int(Time.get_unix_time_from_system())
	_state["provider"] = PROVIDER_GOOGLE
	_state["provider_id"] = "playgames:" + player_id
	_state["linked_google_id"] = player_id
	_state["last_login_at"] = int(Time.get_unix_time_from_system())
	_save()


## 로그아웃: provider만 해제. user_id/연결 정보는 남겨 재로그인 시 계정 유지.
static func logout() -> void:
	_ensure_loaded()
	var pgs: Object = _find_pgs()
	if provider() == PROVIDER_GOOGLE and pgs != null:
		if pgs.has_method("signOut"):
			pgs.call("signOut")
		elif pgs.has_method("logout"):
			pgs.call("logout")
	_state["provider"] = PROVIDER_NONE
	_state["provider_id"] = ""
	_save()
