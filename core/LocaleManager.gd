extends Node

## KR/EN 다국어 현지화 싱글톤 (Autoload: LocaleManager)

signal locale_changed(new_locale: String)

const TEXTS: Dictionary = {
	"app_subtitle": {"ko": "랠리 리그 프로 중계 에디션 · 8개 구단 남녀 배구 매니지먼트 시뮬레이션", "en": "RALLY LEAGUE PRO BROADCAST · 8-CLUB VOLLEYBALL MANAGEMENT SIM"},
	"new_career": {"ko": "새 커리어 시작 (구단 창단)", "en": "NEW CAREER (FOUND CLUB)"},
	"continue_none": {"ko": "이어하기 (저장된 커리어 없음)", "en": "CONTINUE (NO SAVED CAREER)"},
	"continue_slots": {"ko": "이어하기", "en": "CONTINUE"},
	"settings": {"ko": "설정", "en": "SETTINGS"},
	"nav_news": {"ko": "신문", "en": "NEWS"},
	"nav_hof": {"ko": "전당", "en": "HOF"},
	"nav_locker": {"ko": "라커룸", "en": "LOCKER"},
	"nav_market": {"ko": "이적시장", "en": "MARKET"},
	"settings_title": {"ko": "환경 설정 (SETTINGS)", "en": "SETTINGS"},
	"sfx_label": {"ko": "효과음 (SFX)", "en": "SOUND EFFECTS (SFX)"},
	"bgm_label": {"ko": "배경음악 (BGM)", "en": "MUSIC (BGM)"},
	"speed_label": {"ko": "기본 경기 배속", "en": "DEFAULT MATCH SPEED"},
	"lang_label": {"ko": "언어 / Language", "en": "LANGUAGE"},
	"on_label": {"ko": "켜짐", "en": "ON"},
	"muted_label": {"ko": "음소거", "en": "MUTED"},
	"close_btn": {"ko": "닫기 [X]", "en": "CLOSE [X]"},
	"back_to_title": {"ko": "저장 후 타이틀 화면으로 돌아가기", "en": "SAVE & RETURN TO TITLE"},
	"slots_load_title": {"ko": "커리어 이어하기 · 세이브 슬롯 (1~3)", "en": "LOAD CAREER · SAVE SLOTS (1-3)"},
	"slots_load_sub": {"ko": "진행 중인 구단을 불러오거나 불필요한 슬롯을 정리할 수 있습니다.", "en": "Select a career slot to resume or clean up old saves."},
	"load_btn": {"ko": "불러오기", "en": "LOAD"},
	"delete_btn": {"ko": "삭제", "en": "DEL"},
	"delete_confirm": {"ko": "정말 삭제?", "en": "CONFIRM?"},
	"unlock_title": {"ko": "RALLY MANAGER · 정식판 잠금 해제", "en": "RALLY MANAGER · FULL EDITION UNLOCK"},
	"unlock_headline": {"ko": "시즌 1 무료 체험을 완료했습니다!", "en": "Season 1 Free Trial Complete!"},
	"unlock_sub": {"ko": "정식판을 잠금 해제하면 시즌 2 이후 무제한 커리어와 드래프트·명예의 전당을 계속 즐길 수 있습니다.", "en": "Unlock the full version to continue into Season 2+, Rookie Drafts, and the Hall of Fame forever."},
	"unlock_buy": {"ko": "정식판 잠금 해제 ($7.99 / ₩9,900)", "en": "UNLOCK FULL GAME ($7.99)"},
	"unlock_restore": {"ko": "구매 복원", "en": "RESTORE PURCHASES"},
	"pm_summary_tab": {"ko": "경기 요약 & 정산", "en": "SUMMARY & FINANCE"},
	"pm_box_tab": {"ko": "박스스코어 & 경기 MVP", "en": "BOX SCORE & MVP"},
	"mv_serve": {"ko": "서브", "en": "SERVE"},
	"mv_attack": {"ko": "공격", "en": "ATTACK"},
	"mv_block": {"ko": "블로킹", "en": "BLOCK"},
	"mv_timeout": {"ko": "작전타임", "en": "TIMEOUT"},
	"mv_ds": {"ko": "더블스위치", "en": "DBL SW"},
	"mv_sub": {"ko": "교체", "en": "SUB"}
}

const EN_ENABLED: bool = false  # EN 번역 완성 전까지 비활성화 (출시 후 재개방 예정)

var locale: String = "ko"


func _ready() -> void:
	if not EN_ENABLED:
		locale = "ko"
		return
	var gs: Object = get_node_or_null("/root/GameState")
	if gs != null:
		var us: Dictionary = gs.get("user_settings") as Dictionary
		var loc_s: String = str(us.get("locale", "ko"))
		locale = loc_s if (loc_s == "ko" or loc_s == "en") else "ko"


func set_locale(new_loc: String, persist: bool = true) -> void:
	var norm: String = ("en" if new_loc == "en" else "ko") if EN_ENABLED else "ko"
	if locale == norm and not persist:
		return
	locale = norm
	if persist:
		var gs: Object = get_node_or_null("/root/GameState")
		if gs != null:
			gs.call("apply_and_save_settings", {"locale": norm})
	locale_changed.emit(locale)


func tr_key(key: String, fallback: String = "") -> String:
	if TEXTS.has(key):
		var entry: Dictionary = TEXTS[key] as Dictionary
		if entry.has(locale):
			return str(entry[locale])
		if entry.has("ko"):
			return str(entry["ko"])
	return fallback if fallback != "" else key
