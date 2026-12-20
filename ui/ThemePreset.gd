class_name ThemePreset
extends RefCounted

## 픽셀 아트 & UI 스타일 프리셋 정의 및 Godot Theme/StyleBox 헬퍼
## hybrid_final: 프로 브로드캐스트 크림·네이비 스포츠 매니지먼트 테마 (전 뷰 공용)

const FONT_GALMURI_REG_PATH: String = "res://assets/fonts/Galmuri11.ttf"
const FONT_GALMURI_BOLD_PATH: String = "res://assets/fonts/Galmuri11-Bold.ttf"
const FONT_NEODGM_PATH: String = "res://assets/fonts/neodgm.ttf"
const FONT_GOTHIC_REG_PATH: String = "res://assets/fonts/PretendardJP-Regular.ttf"
const FONT_GOTHIC_MED_PATH: String = "res://assets/fonts/PretendardJP-Medium.ttf"
const FONT_GOTHIC_BOLD_PATH: String = "res://assets/fonts/PretendardJP-Bold.ttf"

static var _cached_font_reg: Font = null
static var _cached_font_med: Font = null
static var _cached_font_bold: Font = null
static var _cached_font_stat: Font = null
static var _cached_font_stat_bold: Font = null
static var _cached_font_broadcast: Font = null
static var _cached_pixel_reg: Font = null
static var _cached_pixel_bold: Font = null

const THEME_ORDER: Array[String] = [
	"retro_chibi",
	"arcade_16bit",
	"modern_tactical"
]

## RallyManager 공식 40색 마스터 팔레트 (도트 규칙 #3: 32~48색 고정, 그늘=보라/네이비 · 빛=웜 옐로우/크림)
const MASTER_PALETTE: Dictionary = {
	# 1. 스튜디오 & 브로드캐스트 네이비 (8색)
	"studio_bg": "#E6EEF8",
	"studio_grid": "#CBD5E1",
	"navy_deep": "#091122",
	"navy_header": "#132038",
	"navy_slate": "#1E293B",
	"slate_mid": "#334155",
	"slate_muted": "#475569",
	"outline_purple": "#1E1624",
	# 2. 크림/화이트 & 하이라이트 빛 (6색)
	"cream_card": "#FAFBFD",
	"ivory_warm": "#FFFDF7",
	"pure_white": "#FFFFFF",
	"light_beam_a": "#FFFDF7",
	"light_beam_b": "#FEF08A",
	"gold_highlight": "#FACC15",
	# 3. 코트 우드 & 에이프런 (6색)
	"apron_blue": "#245C8F",
	"apron_shadow": "#193242",
	"wood_light": "#E2A45E",
	"wood_plank": "#DA9952",
	"wood_front": "#D28E47",
	"wood_shadow": "#B87435",
	# 4. 홈 팀 블루 계열 (4색)
	"home_light": "#60A5FA",
	"home_base": "#2563EB",
	"home_shadow": "#1E3A8A",
	"home_libero": "#10B981",
	# 5. 원정 팀 로즈/코랄 계열 (4색)
	"away_light": "#FB7185",
	"away_base": "#E11D48",
	"away_shadow": "#9F1239",
	"away_libero": "#F59E0B",
	# 6. UI 포인트 & 컷인/배지 시그널 (6색)
	"cyan_bright": "#38BDF8",
	"cyan_broadcast": "#06B6D4",
	"cyan_dark": "#0284C7",
	"coral_cta": "#EA580C",
	"coral_bright": "#F97316",
	"danger_red": "#DC2626",
	# 7. 인물 피부 & 헤어 대표 톤 (6색)
	"skin_light": "#F9D7BA",
	"skin_base": "#F6C9A5",
	"skin_tan": "#EAB38A",
	"skin_shadow": "#D99B72",
	"hair_ink": "#1E2430",
	"hair_chestnut": "#5C3622"
}


static func palette(key: String, fallback: Color = Color.WHITE) -> Color:
	if MASTER_PALETTE.has(key):
		return Color(str(MASTER_PALETTE[key]))
	return fallback


static func get_preset(theme_id: String) -> Dictionary:
	if theme_id == "hybrid_final":
		return {
			"id": "hybrid_final",
			"code": "HYBRID",
			"short_label": "팀파이트 × 랠리 리그 중계",
			"display_name": "현재 테마: B 프로 브로드캐스트",
			"char_style": "sd_chibi",
			"bg_outer": Color("#132038"),
			"bg_band": Color("#0B1528"),
			"apron_color": Color("#245C8F"),
			"court_back": Color("#E2A45E"),
			"court_front": Color("#D28E47"),
			"court_plank_alt": Color("#DA9952"),
			"court_line": Color("#FFFDF7"),
			"court_watermark": Color("#FFFDF728"),
			"net_post": Color("#334155"),
			"net_mesh": Color("#FFFFFFCC"),
			"net_tape": Color("#FFFDF7"),
			"home_primary": Color("#2563EB"),
			"home_highlight": Color("#60A5FA"),
			"home_shadow": Color("#1E3A8A"),
			"home_trim": Color("#FFFFFF"),
			"home_outline": Color("#1E1624"),
			"away_primary": Color("#E11D48"),
			"away_highlight": Color("#FB7185"),
			"away_shadow": Color("#9F1239"),
			"away_trim": Color("#FDE047"),
			"away_outline": Color("#1E1624"),
			"home_libero": Color("#10B981"),
			"home_libero_outline": Color("#1E1624"),
			"away_libero": Color("#F59E0B"),
			"away_libero_outline": Color("#1E1624"),
			"hud_bg": Color("#FFFFFF"),
			"hud_border": Color("#CBD5E1"),
			"hud_border_width": 1,
			"hud_corner_radius": 4,
			"hud_text": Color("#0F172A"),
			"hud_text_muted": Color("#64748B"),
			"hud_accent": Color("#0284C7"),
			"hud_coral": Color("#EA580C"),
			"header_bg": Color("#0B1528"),
			"header_accent": Color("#38BDF8"),
			"btn_bg": Color("#FFFFFF"),
			"btn_hover": Color("#F0F9FF"),
			"btn_border": Color("#CBD5E1"),
			"btn_lip": Color("#94A3B8"),
			"btn_active_bg": Color("#2563EB"),
			"btn_active_hover": Color("#3B82F6"),
			"btn_active_border": Color("#1D4ED8"),
			"btn_active_lip": Color("#1E3A8A"),
			"btn_active_text": Color("#FFFFFF"),
			"btn_shadow_color": Color(0.06, 0.12, 0.24, 0.08),
			"btn_shadow_size": 1,
			"badge_bg": Color("#0F1B30"),
			"badge_border": Color("#06B6D4"),
			"badge_text": Color("#F8FAFC"),
			"bubble_bg": Color("#0F1B30F2"),
			"bubble_border": Color("#38BDF8"),
			"bubble_text": Color("#F8FAFC"),
			"bubble_radius": 4,
			"bubble_border_width": 1,
			"coach_bg": Color("#0F1B30F6"),
			"coach_border": Color("#38BDF8")
		}

	if theme_id == "arcade_16bit":
		return {
			"id": "arcade_16bit",
			"code": "B",
			"short_label": "B 아케이드",
			"display_name": "현재 테마: B 16비트 아케이드",
			"char_style": "arcade_16bit",
			"bg_outer": Color("#121A2B"),
			"bg_band": Color("#1E293B"),
			"apron_color": Color("#8A2D28"),
			"court_back": Color("#CE8D4D"),
			"court_front": Color("#B87435"),
			"court_plank_alt": Color("#C28041"),
			"court_line": Color("#FFFFFF"),
			"court_watermark": Color("#FFFFFF00"),
			"net_post": Color("#CBD5E1"),
			"net_mesh": Color("#E2E8F0AA"),
			"net_tape": Color("#F8FAFC"),
			"home_primary": Color("#1D4ED8"),
			"home_highlight": Color("#60A5FA"),
			"home_shadow": Color("#1E3A8A"),
			"home_trim": Color("#FFFFFF"),
			"home_outline": Color("#15192B"),
			"away_primary": Color("#DC2626"),
			"away_highlight": Color("#F87171"),
			"away_shadow": Color("#7F1D1D"),
			"away_trim": Color("#FACC15"),
			"away_outline": Color("#15192B"),
			"home_libero": Color("#059669"),
			"home_libero_outline": Color("#15192B"),
			"away_libero": Color("#EA580C"),
			"away_libero_outline": Color("#15192B"),
			"hud_bg": Color("#0F172AF2"),
			"hud_border": Color("#94A3B8"),
			"hud_border_width": 1,
			"hud_corner_radius": 3,
			"hud_text": Color("#F8FAFC"),
			"hud_text_muted": Color("#CBD5E1"),
			"hud_accent": Color("#F59E0B"),
			"btn_bg": Color("#1E293B"),
			"btn_hover": Color("#334155"),
			"btn_border": Color("#64748B"),
			"btn_lip": Color("#0F172A"),
			"btn_active_bg": Color("#B45309"),
			"btn_active_hover": Color("#D97706"),
			"btn_active_border": Color("#FDE047"),
			"btn_active_lip": Color("#78350F"),
			"btn_active_text": Color("#FFFFFF"),
			"btn_shadow_color": Color("#020617"),
			"btn_shadow_size": 2,
			"badge_bg": Color("#B45309"),
			"badge_border": Color("#FDE047"),
			"badge_text": Color("#FFFFFF"),
			"bubble_bg": Color("#0F172AF0"),
			"bubble_border": Color("#CBD5E1"),
			"bubble_text": Color("#F8FAFC"),
			"bubble_radius": 2,
			"bubble_border_width": 1,
			"coach_bg": Color("#1E293BF5"),
			"coach_border": Color("#F59E0B")
		}

	if theme_id == "modern_tactical":
		return {
			"id": "modern_tactical",
			"code": "C",
			"short_label": "C 택티컬",
			"display_name": "현재 테마: C 모던 FM 택티컬",
			"char_style": "modern_tactical",
			"bg_outer": Color("#0D1520"),
			"bg_band": Color("#132030"),
			"apron_color": Color("#193242"),
			"court_back": Color("#245261"),
			"court_front": Color("#2C6475"),
			"court_plank_alt": Color("#285A6A"),
			"court_line": Color("#D2EDF4"),
			"court_watermark": Color("#D2EDF426"),
			"net_post": Color("#64748B"),
			"net_mesh": Color("#94A3B888"),
			"net_tape": Color("#E2E8F0"),
			"home_primary": Color("#0284C7"),
			"home_highlight": Color("#38BDF8"),
			"home_shadow": Color("#0369A1"),
			"home_trim": Color("#E0F2FE"),
			"home_outline": Color("#0B253C"),
			"away_primary": Color("#E11D48"),
			"away_highlight": Color("#FB7185"),
			"away_shadow": Color("#9F1239"),
			"away_trim": Color("#FFE4E6"),
			"away_outline": Color("#461022"),
			"home_libero": Color("#10B981"),
			"home_libero_outline": Color("#083326"),
			"away_libero": Color("#F59E0B"),
			"away_libero_outline": Color("#452306"),
			"hud_bg": Color("#0F172AE8"),
			"hud_border": Color("#334155"),
			"hud_border_width": 1,
			"hud_corner_radius": 4,
			"hud_text": Color("#E2E8F0"),
			"hud_text_muted": Color("#94A3B8"),
			"hud_accent": Color("#38BDF8"),
			"btn_bg": Color("#1E293BD9"),
			"btn_hover": Color("#334155E8"),
			"btn_border": Color("#334155"),
			"btn_lip": Color("#0F172A"),
			"btn_active_bg": Color("#0369A1"),
			"btn_active_hover": Color("#0284C7"),
			"btn_active_border": Color("#38BDF8"),
			"btn_active_lip": Color("#0C4A6E"),
			"btn_active_text": Color("#F0F9FF"),
			"btn_shadow_color": Color("#00000000"),
			"btn_shadow_size": 0,
			"badge_bg": Color("#0C4A6E"),
			"badge_border": Color("#38BDF8"),
			"badge_text": Color("#E0F2FE"),
			"bubble_bg": Color("#0F172AE8"),
			"bubble_border": Color("#38BDF8"),
			"bubble_text": Color("#F1F5F9"),
			"bubble_radius": 4,
			"bubble_border_width": 1,
			"coach_bg": Color("#0F172AF0"),
			"coach_border": Color("#38BDF8")
		}

	# 기본값: A - retro_chibi (아기자기 레트로)
	return {
		"id": "retro_chibi",
		"code": "A",
		"short_label": "A 레트로",
		"display_name": "현재 테마: A 아기자기 레트로",
		"char_style": "retro_chibi",
		"bg_outer": Color("#F3DEC0"),
		"bg_band": Color("#E6C391"),
		"apron_color": Color("#E9BC84"),
		"court_back": Color("#F39A4B"),
		"court_front": Color("#E57E32"),
		"court_plank_alt": Color("#EB8E41"),
		"court_line": Color("#FFFDF7"),
		"court_watermark": Color("#FFFFFF00"),
		"net_post": Color("#1E3A5F"),
		"net_mesh": Color("#FFFFFFAA"),
		"net_tape": Color("#FFFDF7"),
		"home_primary": Color("#2563EB"),
		"home_highlight": Color("#60A5FA"),
		"home_shadow": Color("#1D4ED8"),
		"home_trim": Color("#FFFFFF"),
		"home_outline": Color("#111111"),
		"away_primary": Color("#EF4444"),
		"away_highlight": Color("#FCA5A5"),
		"away_shadow": Color("#B91C1C"),
		"away_trim": Color("#FEF08A"),
		"away_outline": Color("#111111"),
		"home_libero": Color("#10B981"),
		"home_libero_outline": Color("#111111"),
		"away_libero": Color("#F59E0B"),
		"away_libero_outline": Color("#111111"),
		"hud_bg": Color("#FDF6E3"),
		"hud_border": Color("#1E3A5F"),
		"hud_border_width": 1,
		"hud_corner_radius": 5,
		"hud_text": Color("#1E3A5F"),
		"hud_text_muted": Color("#5B6E87"),
		"hud_accent": Color("#D97706"),
		"btn_bg": Color("#FDECC8"),
		"btn_hover": Color("#FCDFA6"),
		"btn_border": Color("#C29D69"),
		"btn_lip": Color("#A37E4C"),
		"btn_active_bg": Color("#1E3A5F"),
		"btn_active_hover": Color("#2A4D7A"),
		"btn_active_border": Color("#111827"),
		"btn_active_lip": Color("#0B1324"),
		"btn_active_text": Color("#FFFBF0"),
		"btn_shadow_color": Color("#C29D69"),
		"btn_shadow_size": 1,
		"badge_bg": Color("#1E3A5F"),
		"badge_border": Color("#F59E0B"),
		"badge_text": Color("#FFFBF0"),
		"bubble_bg": Color("#FFFBF0"),
		"bubble_border": Color("#1E3A5F"),
		"bubble_text": Color("#1E3A5F"),
		"bubble_radius": 5,
		"bubble_border_width": 1,
		"coach_bg": Color("#FFFBF0"),
		"coach_border": Color("#D97706")
	}


static func create_korean_font(bold: bool = false) -> Font:
	if bold:
		if _cached_font_bold != null:
			return _cached_font_bold
		if ResourceLoader.exists(FONT_GOTHIC_BOLD_PATH):
			var fb: Resource = ResourceLoader.load(FONT_GOTHIC_BOLD_PATH)
			if fb is Font:
				_cached_font_bold = fb as Font
				return _cached_font_bold
	else:
		if _cached_font_reg != null:
			return _cached_font_reg
		if ResourceLoader.exists(FONT_GOTHIC_REG_PATH):
			var fr: Resource = ResourceLoader.load(FONT_GOTHIC_REG_PATH)
			if fr is Font:
				_cached_font_reg = fr as Font
				return _cached_font_reg

	var sf: SystemFont = SystemFont.new()
	sf.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans KR", "Apple SD Gothic Neo", "NanumGothic", "Roboto", "sans-serif"])
	sf.font_weight = 700 if bold else 400
	sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	sf.hinting = TextServer.HINTING_NORMAL
	if bold:
		_cached_font_bold = sf
	else:
		_cached_font_reg = sf
	return sf


static func create_medium_font() -> Font:
	if _cached_font_med != null:
		return _cached_font_med
	if ResourceLoader.exists(FONT_GOTHIC_MED_PATH):
		var fm: Resource = ResourceLoader.load(FONT_GOTHIC_MED_PATH)
		if fm is Font:
			_cached_font_med = fm as Font
			return _cached_font_med
	return create_korean_font(false)


static func create_stat_font(bold: bool = false) -> Font:
	if bold and _cached_font_stat_bold != null:
		return _cached_font_stat_bold
	if not bold and _cached_font_stat != null:
		return _cached_font_stat
	var base_f: Font = create_korean_font(true) if bold else create_medium_font()
	var fv: FontVariation = FontVariation.new()
	fv.base_font = base_f
	fv.opentype_features = {"tnum": 1}
	if bold:
		_cached_font_stat_bold = fv
	else:
		_cached_font_stat = fv
	return fv


static func get_token_font(token: String) -> Font:
	match token:
		"display_pixel":
			return create_broadcast_font()
		"cta_pixel":
			return create_pixel_font(true)
		"title_pixel", "heading", "section", "player_name":
			return create_korean_font(true)
		"stat":
			return create_stat_font(false)
		"body", "caption":
			return create_korean_font(false)
	return create_korean_font(false)


static func get_token_size(token: String) -> int:
	match token:
		"display_pixel":
			return 20
		"title_pixel":
			return 14
		"cta_pixel":
			return 11
		"heading":
			return 10
		"section", "player_name":
			return 9
		"body", "stat":
			return 8
		"caption":
			return 7
	return 8


static func apply_font_token(ctrl: Control, token: String, size_override: int = -1) -> void:
	if ctrl == null:
		return
	var f: Font = get_token_font(token)
	var sz: int = size_override if size_override > 0 else get_token_size(token)
	ctrl.add_theme_font_override("font", f)
	ctrl.add_theme_font_size_override("font_size", sz)
	if ctrl is Label and token == "body":
		ctrl.add_theme_constant_override("line_spacing", 3)


static func create_pixel_font(bold: bool = true) -> Font:
	if bold:
		if _cached_pixel_bold != null:
			return _cached_pixel_bold
		if ResourceLoader.exists(FONT_GALMURI_BOLD_PATH):
			var fb: Resource = ResourceLoader.load(FONT_GALMURI_BOLD_PATH)
			if fb is Font:
				_cached_pixel_bold = fb as Font
				return _cached_pixel_bold
	else:
		if _cached_pixel_reg != null:
			return _cached_pixel_reg
		if ResourceLoader.exists(FONT_GALMURI_REG_PATH):
			var fr: Resource = ResourceLoader.load(FONT_GALMURI_REG_PATH)
			if fr is Font:
				_cached_pixel_reg = fr as Font
				return _cached_pixel_reg
	return create_korean_font(bold)


static func create_broadcast_font() -> Font:
	if _cached_font_broadcast != null:
		return _cached_font_broadcast
	if ResourceLoader.exists(FONT_NEODGM_PATH):
		var fn: Resource = ResourceLoader.load(FONT_NEODGM_PATH)
		if fn is Font:
			_cached_font_broadcast = fn as Font
			return _cached_font_broadcast
	return create_pixel_font(true)


static func clear_children(node: Node) -> void:
	if node == null:
		return
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


static func format_money(amount: int) -> String:
	return "%d만원" % amount


## 기본 카드·대시보드 패널 (섬세한 1px 헤어라인 + 절제된 입체감)
static func make_panel_style(preset: Dictionary, bg_override: Color = Color(0, 0, 0, 0), border_override: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	var bg: Color = bg_override if bg_override.a > 0.0 else (preset["hud_bg"] as Color)
	var bd: Color = border_override if border_override.a > 0.0 else Color("#CBD5E1")
	var cr: int = int(preset.get("hud_corner_radius", 4)) + 1
	sb.bg_color = bg
	sb.border_color = bd
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(cr)
	sb.shadow_color = Color(0.06, 0.12, 0.24, 0.08)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 2)
	sb.content_margin_left = 9.0
	sb.content_margin_right = 9.0
	sb.content_margin_top = 7.0
	sb.content_margin_bottom = 7.0
	return sb


## 모달 프레임 (부드러운 섀도우 + 절제된 1px 프레임)
static func make_modal_style(preset: Dictionary, bg_override: Color = Color(0, 0, 0, 0), border_override: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	var bg: Color = bg_override if bg_override.a > 0.0 else Color("#FAFBFD")
	var bd: Color = border_override if border_override.a > 0.0 else Color("#334155")
	var cr: int = int(preset.get("hud_corner_radius", 4)) + 2
	sb.bg_color = bg
	sb.border_color = bd
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(cr)
	sb.shadow_color = Color(0.04, 0.08, 0.16, 0.34)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	return sb


## 풀블리드(헤더 밀착형) 모달 프레임
static func make_flush_modal_style(bg_override: Color = Color("#FAFBFD"), border_override: Color = Color("#1E293B")) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_override
	sb.border_color = border_override
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(6)
	sb.shadow_color = Color(0.04, 0.08, 0.16, 0.38)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 0.0
	sb.content_margin_right = 0.0
	sb.content_margin_top = 0.0
	sb.content_margin_bottom = 0.0
	return sb


## 브로드캐스트 상단 네이비 바 (하단 2px 시그널 라인)
static func make_broadcast_header_style(accent_col: Color = Color("#06B6D4"), rounded_top: bool = false) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color("#0F1B30")
	sb.border_color = accent_col
	sb.border_width_left = 0
	sb.border_width_top = 0
	sb.border_width_right = 0
	sb.border_width_bottom = 2
	if rounded_top:
		sb.corner_radius_top_left = 5
		sb.corner_radius_top_right = 5
		sb.corner_radius_bottom_left = 0
		sb.corner_radius_bottom_right = 0
	else:
		sb.set_corner_radius_all(0)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	return sb


## 섹션 리본·팁 배너 (두꺼운 좌측 바 대신 깔끔한 하단 시그널 라인 + 3px 라운드)
static func make_ribbon_style(bg_col: Color = Color("#0F1B30"), accent_col: Color = Color("#06B6D4")) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = accent_col
	sb.border_width_left = 0
	sb.border_width_top = 0
	sb.border_width_right = 0
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	return sb


## 다크 브로드캐스트 HUD 컨테이너 (MatchView 스코어버그·컨트롤바·전술바·코치카드 공용)
static func make_dark_hud_style(bg_col: Color = Color("#0F1B30F2"), border_col: Color = Color("#2A3E5E"), corner_r: int = 5) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(corner_r)
	sb.shadow_color = Color(0.02, 0.05, 0.12, 0.30)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	sb.content_margin_left = 7.0
	sb.content_margin_right = 7.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	return sb


## 컴팩트 상태 태그·배지 스타일
static func make_tag_style(bg_col: Color, border_col: Color = Color(0, 0, 0, 0), corner_r: int = 3) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_col
	if border_col.a > 0.0:
		sb.border_color = border_col
		sb.set_border_width_all(1)
	else:
		sb.set_border_width_all(0)
	sb.set_corner_radius_all(corner_r)
	sb.content_margin_left = 5.0
	sb.content_margin_right = 5.0
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 1.0
	return sb


## 깔끔한 내부 서브카드·리스트 행 스타일 (이중 박스 제거용)
static func make_subcard_style(is_selected: bool = false, bg_override: Color = Color(0, 0, 0, 0), border_override: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	if bg_override.a > 0.0:
		sb.bg_color = bg_override
	else:
		sb.bg_color = Color("#EFF6FF") if is_selected else Color("#F8FAFC")
	var bd: Color = border_override if border_override.a > 0.0 else (Color("#2563EB") if is_selected else Color("#E2E8F0"))
	sb.border_color = bd
	sb.set_border_width_all(1)
	if is_selected:
		sb.border_width_bottom = 2
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	return sb


## 프로 게임 버튼 스타일 (두꺼운 검정 와이어프레임 제거 · 섬세한 1px 보더 + 2px 하단 립)
static func make_button_style(preset: Dictionary, is_active: bool = false, is_hover: bool = false, is_pressed: bool = false) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	var cr: int = int(preset.get("hud_corner_radius", 4))
	var active_bg: Color = preset.get("btn_active_bg", Color("#2563EB")) as Color
	var active_hover: Color = preset.get("btn_active_hover", active_bg.lightened(0.08)) as Color
	var active_bd: Color = preset.get("btn_active_border", Color("#1D4ED8")) as Color
	var active_lip: Color = preset.get("btn_active_lip", Color("#1E3A8A")) as Color
	var base_bg: Color = preset.get("btn_bg", Color("#FFFFFF")) as Color
	var hover_bg: Color = preset.get("btn_hover", Color("#F0F9FF")) as Color
	var base_bd: Color = preset.get("btn_border", Color("#CBD5E1")) as Color
	var base_lip: Color = preset.get("btn_lip", Color("#94A3B8")) as Color

	if is_active:
		if is_pressed:
			sb.bg_color = active_bd
			sb.border_color = active_lip
		elif is_hover:
			sb.bg_color = active_hover
			sb.border_color = active_bd
		else:
			sb.bg_color = active_bg
			sb.border_color = active_lip
	elif is_pressed:
		sb.bg_color = Color("#E0F2FE")
		sb.border_color = Color("#0284C7")
	elif is_hover:
		sb.bg_color = hover_bg
		sb.border_color = Color("#38BDF8")
	else:
		sb.bg_color = base_bg
		sb.border_color = base_bd

	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1 if is_pressed else 2
	sb.set_corner_radius_all(cr)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 4.0 if is_pressed else 3.0
	sb.content_margin_bottom = 3.0 if is_pressed else 4.0
	if not is_pressed:
		sb.shadow_color = Color(0.06, 0.12, 0.24, 0.10 if is_active else 0.05)
		sb.shadow_size = 1
		sb.shadow_offset = Vector2(0, 1)
	return sb


static func make_disabled_button_style(preset: Dictionary) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	var cr: int = int(preset.get("hud_corner_radius", 4))
	sb.bg_color = Color("#F1F5F9")
	sb.border_color = Color("#E2E8F0")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(cr)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	return sb


static func make_card_style(is_selected: bool = false, border_override: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	var is_warm_border: bool = (border_override == Color("#EA580C") or border_override == Color("#F59E0B") or border_override == Color("#FACC15"))
	if is_selected:
		sb.bg_color = Color("#FFF7ED") if (is_warm_border or border_override.a == 0.0) else Color("#EFF6FF")
	else:
		sb.bg_color = Color("#FFFFFF")
	var bd: Color = border_override if border_override.a > 0.0 else (Color("#EA580C") if is_selected else Color("#D8E2EE"))
	sb.border_color = bd
	sb.border_width_left = 2 if is_selected else 1
	sb.border_width_top = 2 if is_selected else 1
	sb.border_width_right = 2 if is_selected else 1
	sb.border_width_bottom = 3 if is_selected else 2
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb


static func attach_modal_dimmer(modal: Control, alpha: float = 0.72) -> ColorRect:
	var dim: ColorRect = ColorRect.new()
	dim.name = "_ModalDimmer"
	dim.top_level = false
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.offset_left = -400.0
	dim.offset_right = 400.0
	dim.offset_top = -200.0
	dim.offset_bottom = 200.0
	dim.color = Color(0.03, 0.07, 0.15, alpha)
	dim.z_index = maxi(0, modal.z_index - 1)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.visible = modal.visible

	var sync_dimmer: Callable = func() -> void:
		if not is_instance_valid(modal) or not is_instance_valid(dim):
			return
		var p: Node = modal.get_parent()
		if p != null:
			if dim.get_parent() != p:
				if dim.get_parent() != null:
					dim.get_parent().remove_child(dim)
				p.add_child(dim)
			var m_idx: int = modal.get_index()
			var d_idx: int = dim.get_index()
			if d_idx > m_idx:
				p.move_child(dim, m_idx)
			elif d_idx < m_idx - 1:
				p.move_child(dim, m_idx - 1)
			if not (p is Control):
				dim.set_anchors_preset(Control.PRESET_TOP_LEFT)
				dim.position = Vector2(-200.0, -200.0)
				dim.size = Vector2(2000.0, 1200.0)
		dim.z_index = maxi(0, modal.z_index - 1)
		dim.visible = modal.visible

	modal.tree_entered.connect(func() -> void:
		sync_dimmer.call_deferred()
	)
	modal.visibility_changed.connect(func() -> void:
		sync_dimmer.call()
	)
	modal.tree_exiting.connect(func() -> void:
		if is_instance_valid(dim):
			dim.queue_free()
	)
	return dim


static func apply_button_theme(btn: Button, preset: Dictionary, is_active: bool, is_coral: bool = false, use_pixel_font: bool = false) -> void:
	if use_pixel_font:
		btn.add_theme_font_override("font", create_pixel_font(true))
	else:
		btn.add_theme_font_override("font", create_korean_font(true))
	if is_coral and is_active:
		var sb_n: StyleBoxFlat = make_button_style(preset, true, false, false)
		sb_n.bg_color = Color("#EA580C")
		sb_n.border_color = Color("#9A3412")
		sb_n.border_width_bottom = 2
		var sb_h: StyleBoxFlat = make_button_style(preset, true, true, false)
		sb_h.bg_color = Color("#F97316")
		sb_h.border_color = Color("#C2410C")
		sb_h.border_width_bottom = 2
		var sb_p: StyleBoxFlat = make_button_style(preset, true, false, true)
		sb_p.bg_color = Color("#C2410C")
		sb_p.border_color = Color("#7C2D12")
		btn.add_theme_stylebox_override("normal", sb_n)
		btn.add_theme_stylebox_override("hover", sb_h)
		btn.add_theme_stylebox_override("pressed", sb_p)
	else:
		btn.add_theme_stylebox_override("normal", make_button_style(preset, is_active, false, false))
		btn.add_theme_stylebox_override("hover", make_button_style(preset, is_active, true, false))
		btn.add_theme_stylebox_override("pressed", make_button_style(preset, is_active, false, true))
	btn.add_theme_stylebox_override("disabled", make_disabled_button_style(preset))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var col: Color = (preset["btn_active_text"] as Color) if is_active else (preset["hud_text"] as Color)
	var h_col: Color = (preset["btn_active_text"] as Color) if is_active else Color("#0369A1")
	btn.add_theme_color_override("font_color", col)
	btn.add_theme_color_override("font_hover_color", h_col)
	btn.add_theme_color_override("font_pressed_color", (preset["btn_active_text"] as Color) if is_active else Color("#0369A1"))
	btn.add_theme_color_override("font_disabled_color", Color("#94A3B8"))


## 다크 브로드캐스트 헤더·상단 HUD 전용 슬릭 네비게이션 버튼
static func apply_header_button_theme(btn: Button, _preset: Dictionary, is_active: bool = false, accent_col: Color = Color("#0284C7")) -> void:
	btn.add_theme_font_override("font", create_korean_font(true))
	var sb_n: StyleBoxFlat = StyleBoxFlat.new()
	var sb_h: StyleBoxFlat = StyleBoxFlat.new()
	var sb_p: StyleBoxFlat = StyleBoxFlat.new()
	var sb_d: StyleBoxFlat = StyleBoxFlat.new()
	for sb in [sb_n, sb_h, sb_p, sb_d]:
		sb.set_corner_radius_all(4)
		sb.border_width_left = 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 2
		sb.content_margin_left = 7.0
		sb.content_margin_right = 7.0
		sb.content_margin_top = 2.0
		sb.content_margin_bottom = 3.0
	sb_p.border_width_bottom = 1
	sb_p.content_margin_top = 3.0
	sb_p.content_margin_bottom = 2.0

	if is_active:
		sb_n.bg_color = accent_col
		sb_n.border_color = accent_col.lightened(0.28)
		sb_h.bg_color = accent_col.lightened(0.10)
		sb_h.border_color = Color("#E0F2FE")
		sb_p.bg_color = accent_col.darkened(0.14)
		sb_p.border_color = accent_col
	else:
		sb_n.bg_color = Color("#1A2B48")
		sb_n.border_color = Color("#2E4469")
		sb_h.bg_color = Color("#243A5E")
		sb_h.border_color = Color("#38BDF8")
		sb_p.bg_color = Color("#132038")
		sb_p.border_color = Color("#38BDF8")

	sb_d.bg_color = Color("#142034")
	sb_d.border_color = Color("#22324D")
	sb_d.border_width_bottom = 1

	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("disabled", sb_d)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", Color("#FFFFFF") if is_active else Color("#E2E8F0"))
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_disabled_color", Color("#64748B"))


## 절제된 유틸리티·보조 고스트 버튼 (설정, 언어, 닫기 보조, 보류 등)
static func apply_ghost_button_theme(btn: Button, _preset: Dictionary, dark_surface: bool = false) -> void:
	btn.add_theme_font_override("font", create_korean_font(true))
	var sb_n: StyleBoxFlat = StyleBoxFlat.new()
	var sb_h: StyleBoxFlat = StyleBoxFlat.new()
	var sb_p: StyleBoxFlat = StyleBoxFlat.new()
	var sb_d: StyleBoxFlat = StyleBoxFlat.new()
	for sb in [sb_n, sb_h, sb_p, sb_d]:
		sb.set_corner_radius_all(4)
		sb.set_border_width_all(1)
		sb.content_margin_left = 7.0
		sb.content_margin_right = 7.0
		sb.content_margin_top = 3.0
		sb.content_margin_bottom = 3.0

	if dark_surface:
		sb_n.bg_color = Color(1.0, 1.0, 1.0, 0.06)
		sb_n.border_color = Color(1.0, 1.0, 1.0, 0.18)
		sb_h.bg_color = Color(1.0, 1.0, 1.0, 0.14)
		sb_h.border_color = Color("#38BDF8")
		sb_p.bg_color = Color(1.0, 1.0, 1.0, 0.20)
		sb_p.border_color = Color("#38BDF8")
		sb_d.bg_color = Color(1.0, 1.0, 1.0, 0.03)
		sb_d.border_color = Color(1.0, 1.0, 1.0, 0.08)
	else:
		sb_n.bg_color = Color("#F8FAFC")
		sb_n.border_color = Color("#CBD5E1")
		sb_h.bg_color = Color("#EFF6FF")
		sb_h.border_color = Color("#38BDF8")
		sb_p.bg_color = Color("#E0F2FE")
		sb_p.border_color = Color("#0284C7")
		sb_d.bg_color = Color("#F1F5F9")
		sb_d.border_color = Color("#E2E8F0")

	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("disabled", sb_d)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", Color("#CBD5E1") if dark_surface else Color("#334155"))
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF") if dark_surface else Color("#0369A1"))
	btn.add_theme_color_override("font_pressed_color", Color("#FFFFFF") if dark_surface else Color("#0369A1"))
	btn.add_theme_color_override("font_disabled_color", Color("#64748B") if dark_surface else Color("#94A3B8"))


## 세그먼트 탭·토글 버튼 (남자부/여자부, 1x/2x/3x, 슬롯, 시장/리포트 탭 공용)
static func apply_segment_button_theme(btn: Button, _preset: Dictionary, is_active: bool, accent_col: Color = Color("#2563EB"), dark_surface: bool = false) -> void:
	btn.add_theme_font_override("font", create_korean_font(true))
	var sb_n: StyleBoxFlat = StyleBoxFlat.new()
	var sb_h: StyleBoxFlat = StyleBoxFlat.new()
	var sb_p: StyleBoxFlat = StyleBoxFlat.new()
	var sb_d: StyleBoxFlat = StyleBoxFlat.new()
	for sb in [sb_n, sb_h, sb_p, sb_d]:
		sb.set_corner_radius_all(4)
		sb.set_border_width_all(1)
		sb.content_margin_left = 7.0
		sb.content_margin_right = 7.0
		sb.content_margin_top = 3.0
		sb.content_margin_bottom = 3.0

	if is_active:
		sb_n.bg_color = accent_col
		sb_n.border_color = accent_col.darkened(0.15)
		sb_n.border_width_bottom = 2
		sb_h.bg_color = accent_col.lightened(0.08)
		sb_h.border_color = accent_col
		sb_h.border_width_bottom = 2
		sb_p.bg_color = accent_col.darkened(0.10)
		sb_p.border_color = accent_col.darkened(0.20)
	elif dark_surface:
		sb_n.bg_color = Color("#162338")
		sb_n.border_color = Color("#2A3D5C")
		sb_h.bg_color = Color("#213454")
		sb_h.border_color = Color("#38BDF8")
		sb_p.bg_color = Color("#121D30")
		sb_p.border_color = Color("#38BDF8")
	else:
		sb_n.bg_color = Color("#F1F5F9")
		sb_n.border_color = Color("#D8E2EE")
		sb_h.bg_color = Color("#E0F2FE")
		sb_h.border_color = Color("#7DD3FC")
		sb_p.bg_color = Color("#BAE6FD")
		sb_p.border_color = Color("#0284C7")

	sb_d.bg_color = Color("#142034") if dark_surface else Color("#F1F5F9")
	sb_d.border_color = Color("#22324D") if dark_surface else Color("#E2E8F0")

	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("disabled", sb_d)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if is_active:
		btn.add_theme_color_override("font_color", Color("#FFFFFF"))
		btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
		btn.add_theme_color_override("font_pressed_color", Color("#FFFFFF"))
	else:
		btn.add_theme_color_override("font_color", Color("#CBD5E1") if dark_surface else Color("#475569"))
		btn.add_theme_color_override("font_hover_color", Color("#FFFFFF") if dark_surface else Color("#0F172A"))
		btn.add_theme_color_override("font_pressed_color", Color("#FFFFFF") if dark_surface else Color("#0F172A"))
	btn.add_theme_color_override("font_disabled_color", Color("#64748B") if dark_surface else Color("#94A3B8"))


## 라이브 매치 하단 전술 커맨드 바 버튼 (다크 슬레이트 덱 + 활성화 시 시안/코랄 시그널)
static func apply_tactic_button_theme(btn: Button, _preset: Dictionary, is_highlighted: bool = false, accent_col: Color = Color("#0284C7")) -> void:
	btn.add_theme_font_override("font", create_korean_font(true))
	var sb_n: StyleBoxFlat = StyleBoxFlat.new()
	var sb_h: StyleBoxFlat = StyleBoxFlat.new()
	var sb_p: StyleBoxFlat = StyleBoxFlat.new()
	var sb_d: StyleBoxFlat = StyleBoxFlat.new()
	for sb in [sb_n, sb_h, sb_p, sb_d]:
		sb.set_corner_radius_all(4)
		sb.border_width_left = 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 2
		sb.content_margin_left = 6.0
		sb.content_margin_right = 6.0
		sb.content_margin_top = 2.0
		sb.content_margin_bottom = 3.0
	sb_p.border_width_bottom = 1
	sb_p.content_margin_top = 3.0
	sb_p.content_margin_bottom = 2.0

	if is_highlighted:
		sb_n.bg_color = accent_col
		sb_n.border_color = accent_col.lightened(0.32)
		sb_h.bg_color = accent_col.lightened(0.08)
		sb_h.border_color = Color("#FFFFFF")
		sb_p.bg_color = accent_col.darkened(0.12)
		sb_p.border_color = accent_col
	else:
		sb_n.bg_color = Color("#182740")
		sb_n.border_color = Color("#31496E")
		sb_h.bg_color = Color("#223759")
		sb_h.border_color = Color("#38BDF8")
		sb_p.bg_color = Color("#111D30")
		sb_p.border_color = Color("#38BDF8")

	sb_d.bg_color = Color("#111A2B")
	sb_d.border_color = Color("#1E2C44")
	sb_d.border_width_bottom = 1

	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("disabled", sb_d)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", Color("#FFFFFF") if is_highlighted else Color("#E2E8F0"))
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_disabled_color", Color("#475569"))


## 세련된 텍스트 입력창(LineEdit) 스타일
static func apply_input_theme(le: LineEdit) -> void:
	if le == null:
		return
	le.add_theme_font_override("font", create_korean_font(true))
	var sb_n: StyleBoxFlat = StyleBoxFlat.new()
	sb_n.bg_color = Color("#FFFFFF")
	sb_n.border_color = Color("#CBD5E1")
	sb_n.set_border_width_all(1)
	sb_n.set_corner_radius_all(4)
	sb_n.content_margin_left = 8.0
	sb_n.content_margin_right = 8.0
	sb_n.content_margin_top = 3.0
	sb_n.content_margin_bottom = 3.0
	var sb_f: StyleBoxFlat = sb_n.duplicate() as StyleBoxFlat
	sb_f.border_color = Color("#0284C7")
	sb_f.set_border_width_all(2)
	le.add_theme_stylebox_override("normal", sb_n)
	le.add_theme_stylebox_override("focus", sb_f)
	le.add_theme_color_override("font_color", Color("#0F172A"))
	le.add_theme_color_override("font_placeholder_color", Color("#94A3B8"))
	le.add_theme_color_override("caret_color", Color("#0284C7"))


static func apply_danger_button_theme(btn: Button, preset: Dictionary) -> void:
	btn.add_theme_font_override("font", create_korean_font(true))
	var sb_n: StyleBoxFlat = make_button_style(preset, false, false, false)
	sb_n.bg_color = Color("#FEF2F2")
	sb_n.border_color = Color("#FCA5A5")
	sb_n.border_width_bottom = 2
	var sb_h: StyleBoxFlat = make_button_style(preset, false, true, false)
	sb_h.bg_color = Color("#FEE2E2")
	sb_h.border_color = Color("#DC2626")
	sb_h.border_width_bottom = 2
	var sb_p: StyleBoxFlat = make_button_style(preset, false, false, true)
	sb_p.bg_color = Color("#DC2626")
	sb_p.border_color = Color("#991B1B")
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("disabled", make_disabled_button_style(preset))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", Color("#B91C1C"))
	btn.add_theme_color_override("font_hover_color", Color("#991B1B"))
	btn.add_theme_color_override("font_pressed_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_disabled_color", Color("#94A3B8"))


static func draw_club_emblem(canvas: CanvasItem, center: Vector2, radius: float, primary: Color, secondary: Color, letter: String, font: Font, motif_idx: int = -1) -> void:
	var m: int = posmod(motif_idx, 8) if motif_idx >= 0 else posmod(absi(letter.hash() + primary.to_rgba32()), 8)
	var r: float = maxf(6.0, radius)
	var rim_col: Color = Color("#0F172A")
	var shield_ol: PackedVector2Array
	var shield_in: PackedVector2Array
	var ri: float = r - 1.5

	if m == 1 or m == 2:
		# 포인트 방패형 (윗 크라운 + 뾰족 하단)
		shield_ol = PackedVector2Array([
			center + Vector2(-r, -r * 0.9),
			center + Vector2(0.0, -r * 1.05),
			center + Vector2(r, -r * 0.9),
			center + Vector2(r * 0.92, r * 0.28),
			center + Vector2(0.0, r * 1.12),
			center + Vector2(-r * 0.92, r * 0.28)
		])
		shield_in = PackedVector2Array([
			center + Vector2(-ri, -ri * 0.88),
			center + Vector2(0.0, -ri * 1.02),
			center + Vector2(ri, -ri * 0.88),
			center + Vector2(ri * 0.9, ri * 0.26),
			center + Vector2(0.0, ri * 1.05),
			center + Vector2(-ri * 0.9, ri * 0.26)
		])
	elif m == 3 or m == 6:
		# 날개/페넌트형 (상단 좌우 돌출 윙)
		shield_ol = PackedVector2Array([
			center + Vector2(-r * 1.08, -r * 0.96),
			center + Vector2(r * 1.08, -r * 0.96),
			center + Vector2(r * 0.86, -r * 0.12),
			center + Vector2(r * 0.82, r * 0.34),
			center + Vector2(0.0, r * 1.1),
			center + Vector2(-r * 0.82, r * 0.34),
			center + Vector2(-r * 0.86, -r * 0.12)
		])
		shield_in = PackedVector2Array([
			center + Vector2(-ri * 1.04, -ri * 0.92),
			center + Vector2(ri * 1.04, -ri * 0.92),
			center + Vector2(ri * 0.82, -ri * 0.12),
			center + Vector2(ri * 0.78, ri * 0.32),
			center + Vector2(0.0, ri * 1.04),
			center + Vector2(-ri * 0.78, ri * 0.32),
			center + Vector2(-ri * 0.82, -ri * 0.12)
		])
	elif m == 5 or m == 7:
		# 모따기 팔각 크레스트
		shield_ol = PackedVector2Array([
			center + Vector2(-r * 0.74, -r),
			center + Vector2(r * 0.74, -r),
			center + Vector2(r, -r * 0.56),
			center + Vector2(r, r * 0.36),
			center + Vector2(r * 0.48, r * 1.05),
			center + Vector2(-r * 0.48, r * 1.05),
			center + Vector2(-r, r * 0.36),
			center + Vector2(-r, -r * 0.56)
		])
		shield_in = PackedVector2Array([
			center + Vector2(-ri * 0.72, -ri),
			center + Vector2(ri * 0.72, -ri),
			center + Vector2(ri, -ri * 0.54),
			center + Vector2(ri, ri * 0.34),
			center + Vector2(ri * 0.46, ri * 1.0),
			center + Vector2(-ri * 0.46, ri * 1.0),
			center + Vector2(-ri, ri * 0.34),
			center + Vector2(-ri, -ri * 0.54)
		])
	else:
		# 클래식 육각 방패형
		shield_ol = PackedVector2Array([
			center + Vector2(-r, -r),
			center + Vector2(r, -r),
			center + Vector2(r, r * 0.22),
			center + Vector2(0.0, r * 1.12),
			center + Vector2(-r, r * 0.22)
		])
		shield_in = PackedVector2Array([
			center + Vector2(-ri, -ri),
			center + Vector2(ri, -ri),
			center + Vector2(ri, ri * 0.2),
			center + Vector2(0.0, ri * 1.05),
			center + Vector2(-ri, ri * 0.2)
		])

	canvas.draw_colored_polygon(shield_ol, rim_col)
	canvas.draw_colored_polygon(shield_in, primary)

	# 문양 디테일
	if m == 0:
		canvas.draw_line(center + Vector2(-ri * 0.85, ri * 0.15), center + Vector2(ri * 0.85, -ri * 0.52), secondary, 2.2)
		canvas.draw_rect(Rect2(center.x - 2.0, center.y - ri * 0.86, 4.0, 2.0), Color("#FACC15"))
	elif m == 1:
		canvas.draw_colored_polygon(PackedVector2Array([
			center + Vector2(0.0, -ri * 1.0),
			center + Vector2(ri, -ri * 0.86),
			center + Vector2(ri * 0.88, ri * 0.24),
			center + Vector2(0.0, ri * 1.02)
		]), primary.darkened(0.24))
		canvas.draw_line(center + Vector2(-ri * 0.65, -ri * 0.1), center + Vector2(0.0, ri * 0.48), secondary, 2.0)
		canvas.draw_line(center + Vector2(ri * 0.65, -ri * 0.1), center + Vector2(0.0, ri * 0.48), secondary, 2.0)
	elif m == 2:
		canvas.draw_rect(Rect2(center.x - ri * 0.72, center.y - ri * 0.82, ri * 1.44, 2.5), secondary)
		canvas.draw_line(center + Vector2(-ri * 0.82, ri * 0.32), center + Vector2(ri * 0.82, ri * 0.32), Color("#FFFFFFCC"), 1.5)
	elif m == 3:
		canvas.draw_polyline(PackedVector2Array([
			center + Vector2(0.0, -ri * 0.76),
			center + Vector2(ri * 0.68, 0.0),
			center + Vector2(0.0, ri * 0.76),
			center + Vector2(-ri * 0.68, 0.0),
			center + Vector2(0.0, -ri * 0.76)
		]), secondary, 1.5)
	elif m == 4:
		canvas.draw_line(center + Vector2(-ri * 0.78, ri * 0.06), center + Vector2(0.0, ri * 0.68), secondary, 2.0)
		canvas.draw_line(center + Vector2(ri * 0.78, ri * 0.06), center + Vector2(0.0, ri * 0.68), secondary, 2.0)
		canvas.draw_line(center + Vector2(-ri * 0.56, ri * 0.36), center + Vector2(0.0, ri * 0.84), Color("#FFFFFFAA"), 1.5)
		canvas.draw_line(center + Vector2(ri * 0.56, ri * 0.36), center + Vector2(0.0, ri * 0.84), Color("#FFFFFFAA"), 1.5)
	elif m == 5:
		canvas.draw_line(center + Vector2(-ri * 0.86, ri * 0.18), center + Vector2(ri * 0.86, ri * 0.18), secondary, 2.2)
		canvas.draw_line(center + Vector2(-ri * 0.72, ri * 0.52), center + Vector2(ri * 0.72, ri * 0.52), Color("#FFFFFFCC"), 1.5)
	elif m == 6:
		canvas.draw_line(center + Vector2(-ri * 0.76, ri * 0.42), center + Vector2(ri * 0.76, -ri * 0.56), secondary, 2.0)
		canvas.draw_line(center + Vector2(-ri * 0.56, ri * 0.68), center + Vector2(ri * 0.82, -ri * 0.24), Color("#FFFFFFBB"), 1.4)
	else:
		canvas.draw_line(center + Vector2(0.0, -ri * 0.78), center + Vector2(0.0, ri * 0.78), secondary, 1.8)
		canvas.draw_line(center + Vector2(-ri * 0.68, 0.0), center + Vector2(ri * 0.68, 0.0), secondary, 1.8)

	canvas.draw_polyline(shield_in, Color(1.0, 1.0, 1.0, 0.28), 1.0)

	var fsize: int = maxi(8, roundi(r * 0.96))
	var glyph: String = letter.left(1).to_upper()
	var g_w: float = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var tx_pos: Vector2 = center + Vector2(-g_w * 0.5, float(fsize) * 0.36)
	canvas.draw_string(font, tx_pos + Vector2(1.0, 1.0), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, rim_col)
	canvas.draw_string(font, tx_pos, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color("#FFFFFF"))


static func resolve_club_visual(state: Dictionary, club_id: String, fallback_name: String = "") -> Dictionary:
	var fallback_palette: Dictionary = {
		"home": {"p": "#2563EB", "s": "#38BDF8"},
		"opp1": {"p": "#1E293B", "s": "#2DD4BF"},
		"opp2": {"p": "#1E3A8A", "s": "#FACC15"},
		"opp3": {"p": "#BE185D", "s": "#F9A8D4"},
		"opp4": {"p": "#B91C1C", "s": "#FCA5A5"},
		"opp5": {"p": "#0369A1", "s": "#7DD3FC"},
		"opp6": {"p": "#047857", "s": "#6EE7B7"},
		"opp7": {"p": "#6D28D9", "s": "#C4B5FD"}
	}
	var cname: String = fallback_name
	var p_hex: String = "#2563EB"
	var s_hex: String = "#38BDF8"
	var motif: int = 0
	if club_id == "home":
		var club: Dictionary = state.get("club_status", {}) as Dictionary
		if str(club.get("club_name", "")) != "":
			cname = str(club.get("club_name", cname))
		p_hex = str(club.get("primary_color", "#2563EB"))
		s_hex = str(club.get("secondary_color", "#38BDF8"))
		motif = 0
	else:
		var ai_clubs: Dictionary = (state.get("league_state", {}) as Dictionary).get("ai_clubs", {}) as Dictionary
		var cd: Dictionary = ai_clubs.get(club_id, {}) as Dictionary
		if str(cd.get("name", "")) != "":
			cname = str(cd.get("name", cname))
		var fb_d: Dictionary = fallback_palette.get(club_id, {"p": "#334155", "s": "#94A3B8"}) as Dictionary
		p_hex = str(cd.get("primary_color", fb_d["p"]))
		s_hex = str(cd.get("secondary_color", fb_d["s"]))
		if club_id.begins_with("opp"):
			motif = clampi(int(club_id.trim_prefix("opp")), 1, 7)
		else:
			motif = posmod(absi(club_id.hash()), 7) + 1

	var city_codes: Dictionary = {
		"서울": "S", "수원": "W", "인천": "I", "대전": "D",
		"화성": "H", "김천": "G", "광주": "K", "천안": "C",
		"평택": "P", "부산": "M", "와일드": "W", "블루": "B", "프레스": "P"
	}
	var letter: String = "V"
	for prefix in city_codes.keys():
		if cname.begins_with(str(prefix)):
			letter = str(city_codes[prefix])
			break
	if letter == "V" and cname != "":
		var ch: String = cname.strip_edges().left(1).to_upper()
		if ch.unicode_at(0) >= 65 and ch.unicode_at(0) <= 90:
			letter = ch
		elif club_id == "home":
			letter = "W"
		else:
			var letters: Array[String] = ["S", "W", "I", "D", "H", "G", "K", "C"]
			letter = letters[posmod(motif, letters.size())]

	return {
		"name": cname,
		"primary": Color(p_hex),
		"secondary": Color(s_hex),
		"letter": letter,
		"motif": motif
	}


## 멀티 해상도(16:9 / 20:9 와이드 모바일 / 16:10 태블릿) 대응 중앙 640x360 안전 스테이지 생성 헬퍼
static func attach_responsive_stage(root: Control, bg_color: Color = Color("#132038")) -> Control:
	var bg: _BroadcastStageBg = _BroadcastStageBg.new()
	bg.base_color = bg_color
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)

	var stage: Control = Control.new()
	stage.anchor_left = 0.5
	stage.anchor_top = 0.5
	stage.anchor_right = 0.5
	stage.anchor_bottom = 0.5
	stage.offset_left = -320.0
	stage.offset_top = -180.0
	stage.offset_right = 320.0
	stage.offset_bottom = 180.0
	stage.custom_minimum_size = Vector2(640.0, 360.0)
	stage.mouse_filter = Control.MOUSE_FILTER_PASS
	root.add_child(stage)
	return stage


class _BroadcastStageBg extends Control:
	var base_color: Color = Color("#132038")

	func _draw() -> void:
		var is_dark: bool = base_color.get_luminance() < 0.35
		var top_col: Color = base_color.darkened(0.28) if is_dark else base_color.lightened(0.08)
		var mid_col: Color = base_color
		var bot_col: Color = base_color.darkened(0.16) if is_dark else base_color.darkened(0.08)
		var bands: int = 8
		var bh: float = size.y / float(bands)
		for i in range(bands):
			var t: float = float(i) / float(bands - 1)
			var c: Color = top_col.lerp(mid_col, t * 2.0) if t < 0.5 else mid_col.lerp(bot_col, (t - 0.5) * 2.0)
			draw_rect(Rect2(0.0, float(i) * bh, size.x, bh + 1.0), c)
		var step: int = 24
		var grid_col: Color = Color(0.22, 0.36, 0.56, 0.14) if is_dark else Color("#94A3B81A")
		for x in range(0, int(size.x) + step, step):
			draw_line(Vector2(x, 0), Vector2(x, size.y), grid_col, 1.0)
		for y in range(0, int(size.y) + step, step):
			draw_line(Vector2(0, y), Vector2(size.x, y), grid_col, 1.0)
