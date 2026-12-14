class_name ThemePreset
extends RefCounted

## 픽셀 아트 & UI 스타일 프리셋 정의 및 Godot Theme/StyleBox 헬퍼
## hybrid_final: 밝은 아케이드 크림·스카이 테마 (전 뷰 공용)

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
			"bg_outer": Color("#E6EEF8"),
			"bg_band": Color("#132038"),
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
			"hud_bg": Color("#FAFBFD"),
			"hud_border": Color("#1E293B"),
			"hud_border_width": 2,
			"hud_corner_radius": 2,
			"hud_text": Color("#0F172A"),
			"hud_text_muted": Color("#475569"),
			"hud_accent": Color("#0284C7"),
			"hud_coral": Color("#EA580C"),
			"header_bg": Color("#132038"),
			"header_accent": Color("#06B6D4"),
			"btn_bg": Color("#F1F5F9"),
			"btn_hover": Color("#E0F2FE"),
			"btn_border": Color("#1E293B"),
			"btn_active_bg": Color("#1D4ED8"),
			"btn_active_border": Color("#0F172A"),
			"btn_active_text": Color("#FFFFFF"),
			"btn_shadow_color": Color("#94A3B8"),
			"btn_shadow_size": 1,
			"badge_bg": Color("#132038"),
			"badge_border": Color("#06B6D4"),
			"badge_text": Color("#F8FAFC"),
			"bubble_bg": Color("#132038F0"),
			"bubble_border": Color("#06B6D4"),
			"bubble_text": Color("#F8FAFC"),
			"bubble_radius": 2,
			"bubble_border_width": 2,
			"coach_bg": Color("#132038F5"),
			"coach_border": Color("#06B6D4")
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
			"hud_border_width": 2,
			"hud_corner_radius": 1,
			"hud_text": Color("#F8FAFC"),
			"hud_text_muted": Color("#CBD5E1"),
			"hud_accent": Color("#F59E0B"),
			"btn_bg": Color("#1E293B"),
			"btn_hover": Color("#334155"),
			"btn_border": Color("#64748B"),
			"btn_active_bg": Color("#B45309"),
			"btn_active_border": Color("#FDE047"),
			"btn_active_text": Color("#FFFFFF"),
			"btn_shadow_color": Color("#020617"),
			"btn_shadow_size": 2,
			"badge_bg": Color("#B45309"),
			"badge_border": Color("#FDE047"),
			"badge_text": Color("#FFFFFF"),
			"bubble_bg": Color("#0F172AF0"),
			"bubble_border": Color("#CBD5E1"),
			"bubble_text": Color("#F8FAFC"),
			"bubble_radius": 1,
			"bubble_border_width": 2,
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
			"btn_active_bg": Color("#0369A1"),
			"btn_active_border": Color("#38BDF8"),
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
		"hud_border_width": 2,
		"hud_corner_radius": 5,
		"hud_text": Color("#1E3A5F"),
		"hud_text_muted": Color("#5B6E87"),
		"hud_accent": Color("#D97706"),
		"btn_bg": Color("#FDECC8"),
		"btn_hover": Color("#FCDFA6"),
		"btn_border": Color("#1E3A5F"),
		"btn_active_bg": Color("#1E3A5F"),
		"btn_active_border": Color("#111827"),
		"btn_active_text": Color("#FFFBF0"),
		"btn_shadow_color": Color("#C29D69"),
		"btn_shadow_size": 2,
		"badge_bg": Color("#1E3A5F"),
		"badge_border": Color("#F59E0B"),
		"badge_text": Color("#FFFBF0"),
		"bubble_bg": Color("#FFFBF0"),
		"bubble_border": Color("#1E3A5F"),
		"bubble_text": Color("#1E3A5F"),
		"bubble_radius": 5,
		"bubble_border_width": 2,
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


static func make_panel_style(preset: Dictionary, bg_override: Color = Color(0, 0, 0, 0), border_override: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	var bg: Color = bg_override if bg_override.a > 0.0 else (preset["hud_bg"] as Color)
	var bd: Color = border_override if border_override.a > 0.0 else Color("#64748B")
	var bw: int = 2 if border_override.a > 0.0 else 1
	var cr: int = int(preset.get("hud_corner_radius", 2)) + 1
	sb.bg_color = bg
	sb.border_color = bd
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(cr)
	sb.shadow_color = Color(0.06, 0.09, 0.16, 0.12)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(0, 2)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	return sb


static func make_modal_style(preset: Dictionary, bg_override: Color = Color(0, 0, 0, 0), border_override: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	var bg: Color = bg_override if bg_override.a > 0.0 else Color("#FFFDF7")
	var bd: Color = border_override if border_override.a > 0.0 else Color("#132038")
	var cr: int = int(preset.get("hud_corner_radius", 2)) + 2
	sb.bg_color = bg
	sb.border_color = bd
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(cr)
	sb.shadow_color = Color(0.04, 0.08, 0.16, 0.28)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb


static func make_broadcast_header_style(accent_col: Color = Color("#06B6D4")) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color("#132038")
	sb.border_color = accent_col
	sb.border_width_left = 0
	sb.border_width_top = 0
	sb.border_width_right = 0
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	return sb


static func make_ribbon_style(bg_col: Color = Color("#132038"), accent_col: Color = Color("#06B6D4")) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = accent_col
	sb.border_width_left = 4
	sb.border_width_top = 0
	sb.border_width_right = 0
	sb.border_width_bottom = 0
	sb.set_corner_radius_all(1)
	sb.content_margin_left = 7.0
	sb.content_margin_right = 7.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	return sb


static func make_button_style(preset: Dictionary, is_active: bool = false, is_hover: bool = false, is_pressed: bool = false) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	var cr: int = int(preset.get("hud_corner_radius", 2))
	var bw: int = int(preset.get("hud_border_width", 2))
	if is_active:
		sb.bg_color = preset["btn_active_bg"] as Color
		sb.border_color = preset["btn_active_border"] as Color
	elif is_hover:
		sb.bg_color = preset["btn_hover"] as Color
		sb.border_color = preset["btn_border"] as Color
	else:
		sb.bg_color = preset["btn_bg"] as Color
		sb.border_color = preset["btn_border"] as Color

	sb.border_width_left = bw
	sb.border_width_top = bw
	sb.border_width_right = bw
	sb.border_width_bottom = bw if is_pressed else (bw + 2)
	sb.set_corner_radius_all(cr)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 4.0 if is_pressed else 2.0
	sb.content_margin_bottom = 2.0 if is_pressed else 3.0
	return sb


static func make_disabled_button_style(preset: Dictionary) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	var cr: int = int(preset.get("hud_corner_radius", 2))
	sb.bg_color = Color("#E2E8F0")
	sb.border_color = Color("#94A3B8")
	sb.set_border_width_all(2)
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(cr)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 3.0
	return sb


static func make_card_style(is_selected: bool = false, border_override: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color("#FFF7ED") if is_selected else Color("#FFFFFF")
	var bd: Color = border_override if border_override.a > 0.0 else (Color("#EA580C") if is_selected else Color("#CBD5E1"))
	sb.border_color = bd
	sb.set_border_width_all(2 if is_selected else 1)
	sb.border_width_bottom = 3 if is_selected else 2
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb


static func attach_modal_dimmer(modal: Control, alpha: float = 0.76) -> ColorRect:
	var dim: ColorRect = ColorRect.new()
	dim.name = "_ModalDimmer"
	dim.top_level = false
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.offset_left = -400.0
	dim.offset_right = 400.0
	dim.offset_top = -200.0
	dim.offset_bottom = 200.0
	dim.color = Color(0.04, 0.08, 0.16, alpha)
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
		sb_n.border_color = Color("#7C2D12")
		var sb_h: StyleBoxFlat = make_button_style(preset, true, true, false)
		sb_h.bg_color = Color("#F97316")
		sb_h.border_color = Color("#7C2D12")
		var sb_p: StyleBoxFlat = make_button_style(preset, true, false, true)
		sb_p.bg_color = Color("#C2410C")
		sb_p.border_color = Color("#7C2D12")
		btn.add_theme_stylebox_override("normal", sb_n)
		btn.add_theme_stylebox_override("hover", sb_h)
		btn.add_theme_stylebox_override("pressed", sb_p)
	else:
		btn.add_theme_stylebox_override("normal", make_button_style(preset, is_active, false, false))
		btn.add_theme_stylebox_override("hover", make_button_style(preset, is_active, true, false))
		btn.add_theme_stylebox_override("pressed", make_button_style(preset, true, false, true))
	btn.add_theme_stylebox_override("disabled", make_disabled_button_style(preset))
	var col: Color = (preset["btn_active_text"] as Color) if is_active else (preset["hud_text"] as Color)
	btn.add_theme_color_override("font_color", col)
	btn.add_theme_color_override("font_hover_color", col)
	btn.add_theme_color_override("font_pressed_color", preset["btn_active_text"] as Color)
	btn.add_theme_color_override("font_disabled_color", preset["hud_text_muted"] as Color)


static func apply_danger_button_theme(btn: Button, preset: Dictionary) -> void:
	btn.add_theme_font_override("font", create_korean_font(true))
	var sb_n: StyleBoxFlat = make_button_style(preset, false, false, false)
	sb_n.bg_color = Color("#FEF2F2")
	sb_n.border_color = Color("#DC2626")
	var sb_h: StyleBoxFlat = make_button_style(preset, false, true, false)
	sb_h.bg_color = Color("#FEE2E2")
	sb_h.border_color = Color("#B91C1C")
	var sb_p: StyleBoxFlat = make_button_style(preset, false, false, true)
	sb_p.bg_color = Color("#DC2626")
	sb_p.border_color = Color("#991B1B")
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("disabled", make_disabled_button_style(preset))
	btn.add_theme_color_override("font_color", Color("#B91C1C"))
	btn.add_theme_color_override("font_hover_color", Color("#991B1B"))
	btn.add_theme_color_override("font_pressed_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_disabled_color", preset["hud_text_muted"] as Color)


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
		# 대각 번개 사선 + 골드 크라운 포인트
		canvas.draw_line(center + Vector2(-ri * 0.85, ri * 0.15), center + Vector2(ri * 0.85, -ri * 0.52), secondary, 2.2)
		canvas.draw_rect(Rect2(center.x - 2.0, center.y - ri * 0.86, 4.0, 2.0), Color("#FACC15"))
	elif m == 1:
		# 좌우 반분할 + V 셰브론
		canvas.draw_colored_polygon(PackedVector2Array([
			center + Vector2(0.0, -ri * 1.0),
			center + Vector2(ri, -ri * 0.86),
			center + Vector2(ri * 0.88, ri * 0.24),
			center + Vector2(0.0, ri * 1.02)
		]), primary.darkened(0.24))
		canvas.draw_line(center + Vector2(-ri * 0.65, -ri * 0.1), center + Vector2(0.0, ri * 0.48), secondary, 2.0)
		canvas.draw_line(center + Vector2(ri * 0.65, -ri * 0.1), center + Vector2(0.0, ri * 0.48), secondary, 2.0)
	elif m == 2:
		# 왕관 밴드 + 중앙 수평 바
		canvas.draw_rect(Rect2(center.x - ri * 0.72, center.y - ri * 0.82, ri * 1.44, 2.5), secondary)
		canvas.draw_line(center + Vector2(-ri * 0.82, ri * 0.32), center + Vector2(ri * 0.82, ri * 0.32), Color("#FFFFFFCC"), 1.5)
	elif m == 3:
		# 다이아몬드 프레임
		canvas.draw_polyline(PackedVector2Array([
			center + Vector2(0.0, -ri * 0.76),
			center + Vector2(ri * 0.68, 0.0),
			center + Vector2(0.0, ri * 0.76),
			center + Vector2(-ri * 0.68, 0.0),
			center + Vector2(0.0, -ri * 0.76)
		]), secondary, 1.5)
	elif m == 4:
		# 더블 하단 플레임 스트라이프
		canvas.draw_line(center + Vector2(-ri * 0.78, ri * 0.06), center + Vector2(0.0, ri * 0.68), secondary, 2.0)
		canvas.draw_line(center + Vector2(ri * 0.78, ri * 0.06), center + Vector2(0.0, ri * 0.68), secondary, 2.0)
		canvas.draw_line(center + Vector2(-ri * 0.56, ri * 0.36), center + Vector2(0.0, ri * 0.84), Color("#FFFFFFAA"), 1.5)
		canvas.draw_line(center + Vector2(ri * 0.56, ri * 0.36), center + Vector2(0.0, ri * 0.84), Color("#FFFFFFAA"), 1.5)
	elif m == 5:
		# 하단 웨이브 2단 스트라이프
		canvas.draw_line(center + Vector2(-ri * 0.86, ri * 0.18), center + Vector2(ri * 0.86, ri * 0.18), secondary, 2.2)
		canvas.draw_line(center + Vector2(-ri * 0.72, ri * 0.52), center + Vector2(ri * 0.72, ri * 0.52), Color("#FFFFFFCC"), 1.5)
	elif m == 6:
		# 스피드 대각 2선
		canvas.draw_line(center + Vector2(-ri * 0.76, ri * 0.42), center + Vector2(ri * 0.76, -ri * 0.56), secondary, 2.0)
		canvas.draw_line(center + Vector2(-ri * 0.56, ri * 0.68), center + Vector2(ri * 0.82, -ri * 0.24), Color("#FFFFFFBB"), 1.4)
	else:
		# 4각 스타 악센트
		canvas.draw_line(center + Vector2(0.0, -ri * 0.78), center + Vector2(0.0, ri * 0.78), secondary, 1.8)
		canvas.draw_line(center + Vector2(-ri * 0.68, 0.0), center + Vector2(ri * 0.68, 0.0), secondary, 1.8)

	# 가느다란 흰색 내곽 하이라이트 림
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
		"평택": "P", "부산": "M", "블루": "B", "프레스": "P"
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
			letter = "B"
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
static func attach_responsive_stage(root: Control, _bg_color: Color = Color("#E6EEF8")) -> Control:
	var bg: _BroadcastStageBg = _BroadcastStageBg.new()
	bg.base_color = Color("#E6EEF8")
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
	var base_color: Color = Color("#E6EEF8")

	func _draw() -> void:
		draw_rect(Rect2(0, 0, size.x, size.y), base_color)
		# 프로 중계 스튜디오 미세 픽셀 그리드
		var step: int = 24
		var grid_col: Color = Color("#CBD5E144")
		for x in range(0, int(size.x) + step, step):
			draw_line(Vector2(x, 0), Vector2(x, size.y), grid_col, 1.0)
		for y in range(0, int(size.y) + step, step):
			draw_line(Vector2(0, y), Vector2(size.x, y), grid_col, 1.0)
