@tool
extends EditorScript

## RallyManager 전역 16-bit 픽셀 테마 생성기 (1단계 산출물 ②)
## - Godot 에디터에서 실행(Ctrl+Shift+X)하거나, 헤드리스 래퍼로 build_and_save() 호출 시
##   res://ui/theme/rally_pixel_theme.tres 를 생성/갱신합니다.
## - 본 프로젝트 뷰포트 기준(640x360, canvas_items/expand)에 맞춰 PX=1, 폰트 8~12px,
##   여백 4~10px 로 정밀 스케일링되어 1280x720/20:9 출력 시 정확히 2px 도트 감각을 유지합니다.

const THEME_PATH: String = "res://ui/theme/rally_pixel_theme.tres"

# 프로젝트 실제 보유 폰트 경로
const PIXEL_FONT_PATH: String = "res://assets/fonts/Galmuri11-Bold.ttf"
const BODY_FONT_PATH: String = "res://assets/fonts/PretendardJP-Bold.ttf"

# 가상 픽셀 크기 (640x360 기준 1px = 1280x720 기준 2px 도트 1칸)
const PX: int = 1

# 전역 시맨틱 색상 토큰 (가이드 2절 / 캐릭터 도트 외곽선 #1E1624 기준)
const COL_OUTLINE: Color = Color("#1E1624")
const COL_BG_DEEP: Color = Color("#101827")
const COL_SURFACE: Color = Color("#1A2538")
const COL_ELEVATED: Color = Color("#24344D")
const COL_ELEVATED_HI: Color = Color("#354C70")
const COL_ELEVATED_SH: Color = Color("#131C2B")

const COL_ORANGE: Color = Color("#F9691A")
const COL_ORANGE_HI: Color = Color("#FF9A4D")
const COL_ORANGE_SH: Color = Color("#A83B08")

const COL_CYAN: Color = Color("#1E88A8")
const COL_CYAN_HI: Color = Color("#4DE2F7")
const COL_CYAN_SH: Color = Color("#0F4C63")

const COL_GREEN: Color = Color("#26995C")
const COL_GREEN_HI: Color = Color("#54D98C")
const COL_GREEN_SH: Color = Color("#155C36")

const COL_RED: Color = Color("#C93B3B")
const COL_RED_HI: Color = Color("#F26D6D")
const COL_RED_SH: Color = Color("#781D1D")

const COL_GOLD: Color = Color("#F5B731")

const COL_BOARD: Color = Color("#1E3A34")
const COL_BOARD_HI: Color = Color("#2D574E")
const COL_BOARD_SH: Color = Color("#112420")

const COL_TEXT: Color = Color("#F1F5F9")
const COL_MUTED: Color = Color("#94A3B8")
const COL_DISABLED: Color = Color("#5B6B82")


func _run() -> void:
	build_and_save()


static func build_and_save() -> Error:
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(THEME_PATH.get_base_dir())
	)

	var theme: Theme = Theme.new()
	theme.default_font_size = 9

	var pixel_font: Font = _load_font_if_exists(PIXEL_FONT_PATH)
	var body_font: Font = _load_font_if_exists(BODY_FONT_PATH)
	if body_font != null:
		theme.default_font = body_font
	elif pixel_font != null:
		theme.default_font = pixel_font

	# 1. 기본 PanelContainer (메인 다크 패널)
	var sb_panel: StyleBoxTexture = _make_pixel_stylebox(
		COL_SURFACE, Color("#2E405E"), Color("#0E1522"), 7, 6, false
	)
	theme.set_stylebox("panel", "PanelContainer", sb_panel)

	# 2. PanelContainer Type Variations
	_register_panel_variation(
		theme, "CardPanel",
		_make_pixel_stylebox(COL_ELEVATED, COL_ELEVATED_HI, COL_ELEVATED_SH, 6, 5, false)
	)
	_register_panel_variation(
		theme, "HudPanel",
		_make_pixel_stylebox(
			Color(COL_BG_DEEP.r, COL_BG_DEEP.g, COL_BG_DEEP.b, 0.88),
			Color("#2B3D5B"), Color("#090E17"), 6, 4, false
		)
	)
	_register_panel_variation(
		theme, "BoardPanel",
		_make_pixel_stylebox(COL_BOARD, COL_BOARD_HI, COL_BOARD_SH, 7, 6, false)
	)
	_register_panel_variation(
		theme, "TickerPanel",
		_make_pixel_stylebox(COL_BG_DEEP, Color("#26354F"), COL_OUTLINE, 8, 3, false)
	)

	# 3. 기본 Button (슬레이트 다크 입체 버튼)
	_apply_button_states(
		theme, "Button",
		COL_ELEVATED, COL_ELEVATED_HI, COL_ELEVATED_SH,
		COL_TEXT, pixel_font, 8, 8, 5
	)

	# 4. Button Type Variations (시맨틱 색상 계약)
	_register_button_variation(
		theme, "PrimaryCTA",
		COL_ORANGE, COL_ORANGE_HI, COL_ORANGE_SH,
		Color("#FFFFFF"), pixel_font, 10, 11, 6
	)
	_register_button_variation(
		theme, "ConfirmButton",
		COL_GREEN, COL_GREEN_HI, COL_GREEN_SH,
		Color("#FFFFFF"), pixel_font, 8, 8, 5
	)
	_register_button_variation(
		theme, "DangerButton",
		COL_RED, COL_RED_HI, COL_RED_SH,
		Color("#FFFFFF"), pixel_font, 8, 7, 4
	)
	_register_button_variation(
		theme, "TabActive",
		COL_CYAN, COL_CYAN_HI, COL_CYAN_SH,
		Color("#FFFFFF"), pixel_font, 8, 8, 5
	)
	_register_button_variation(
		theme, "SubtleButton",
		COL_SURFACE, Color("#2C3E5C"), COL_BG_DEEP,
		COL_MUTED, pixel_font, 8, 6, 4
	)

	# 5. Label 기본 및 Type Variations
	# 주의: 기존 뷰에 흰색 카드/개별 font_color 오버라이드가 남아있는 1단계 전환기에도
	# 어두운 텍스트 가독성이 깨지지 않도록 기본 Label outline_size는 0으로 유지하고,
	# 변형(TitlePixel/SectionHeader/MutedLabel)에 명확한 픽셀 아웃라인과 토큰을 부여한다.
	theme.set_color("font_color", "Label", COL_TEXT)
	theme.set_color("font_outline_color", "Label", COL_OUTLINE)
	theme.set_constant("outline_size", "Label", 0)

	theme.set_type_variation("TitlePixel", "Label")
	if pixel_font != null:
		theme.set_font("font", "TitlePixel", pixel_font)
	theme.set_font_size("font_size", "TitlePixel", 12)
	theme.set_constant("outline_size", "TitlePixel", 2)
	theme.set_color("font_outline_color", "TitlePixel", COL_OUTLINE)
	theme.set_color("font_color", "TitlePixel", Color("#FFFFFF"))

	theme.set_type_variation("SectionHeader", "Label")
	if pixel_font != null:
		theme.set_font("font", "SectionHeader", pixel_font)
	theme.set_font_size("font_size", "SectionHeader", 9)
	theme.set_constant("outline_size", "SectionHeader", 1)
	theme.set_color("font_outline_color", "SectionHeader", COL_OUTLINE)
	theme.set_color("font_color", "SectionHeader", COL_CYAN_HI)

	theme.set_type_variation("MutedLabel", "Label")
	theme.set_font_size("font_size", "MutedLabel", 8)
	theme.set_constant("outline_size", "MutedLabel", 0)
	theme.set_color("font_color", "MutedLabel", COL_MUTED)

	# 6. ProgressBar (체력/버프 게이지)
	var sb_bar_bg: StyleBoxTexture = _make_pixel_stylebox(COL_BG_DEEP, Color("#1C273B"), COL_OUTLINE, 1, 1, true)
	var sb_bar_fill: StyleBoxTexture = _make_pixel_stylebox(COL_GREEN, COL_GREEN_HI, COL_GREEN_SH, 1, 1, false)
	theme.set_stylebox("background", "ProgressBar", sb_bar_bg)
	theme.set_stylebox("fill", "ProgressBar", sb_bar_fill)

	# 7. ScrollBar (슬림 픽셀 스크롤바)
	var sb_scroll_bg: StyleBoxTexture = _make_pixel_stylebox(COL_BG_DEEP, COL_BG_DEEP, COL_OUTLINE, 1, 1, true)
	var sb_grabber: StyleBoxTexture = _make_pixel_stylebox(COL_ELEVATED_HI, Color("#4C6996"), COL_ELEVATED_SH, 1, 1, false)
	theme.set_stylebox("scroll", "VScrollBar", sb_scroll_bg)
	theme.set_stylebox("grabber", "VScrollBar", sb_grabber)
	theme.set_stylebox("grabber_highlight", "VScrollBar", sb_grabber)
	theme.set_stylebox("grabber_pressed", "VScrollBar", sb_grabber)

	var err: Error = ResourceSaver.save(theme, THEME_PATH)
	if err == OK:
		print("[RallyTheme] 생성 완료: ", THEME_PATH)
	else:
		push_error("[RallyTheme] 저장 실패: %d" % err)
	return err


static func _register_panel_variation(theme: Theme, var_name: String, sb: StyleBox) -> void:
	theme.set_type_variation(var_name, "PanelContainer")
	theme.set_stylebox("panel", var_name, sb)


static func _register_button_variation(
	theme: Theme, var_name: String,
	fill: Color, hi: Color, sh: Color,
	font_col: Color, font: Font, font_size: int, pad_x: int, pad_y: int
) -> void:
	theme.set_type_variation(var_name, "Button")
	_apply_button_states(theme, var_name, fill, hi, sh, font_col, font, font_size, pad_x, pad_y)


static func _apply_button_states(
	theme: Theme, type_name: String,
	fill: Color, hi: Color, sh: Color,
	font_col: Color, font: Font, font_size: int, pad_x: int, pad_y: int
) -> void:
	var sb_normal: StyleBoxTexture = _make_pixel_stylebox(fill, hi, sh, pad_x, pad_y, false)
	var sb_hover: StyleBoxTexture = _make_pixel_stylebox(fill.lightened(0.08), hi.lightened(0.10), sh, pad_x, pad_y, false)
	var sb_pressed: StyleBoxTexture = _make_pixel_stylebox(fill.darkened(0.12), sh, sh, pad_x, pad_y, true)
	var sb_disabled: StyleBoxTexture = _make_pixel_stylebox(COL_SURFACE, COL_SURFACE, COL_BG_DEEP, pad_x, pad_y, true)
	var sb_focus: StyleBoxEmpty = StyleBoxEmpty.new()

	theme.set_stylebox("normal", type_name, sb_normal)
	theme.set_stylebox("hover", type_name, sb_hover)
	theme.set_stylebox("pressed", type_name, sb_pressed)
	theme.set_stylebox("disabled", type_name, sb_disabled)
	theme.set_stylebox("focus", type_name, sb_focus)

	if font != null:
		theme.set_font("font", type_name, font)
	theme.set_font_size("font_size", type_name, font_size)
	theme.set_color("font_color", type_name, font_col)
	theme.set_color("font_hover_color", type_name, Color("#FFFFFF"))
	theme.set_color("font_pressed_color", type_name, font_col)
	theme.set_color("font_disabled_color", type_name, COL_DISABLED)
	theme.set_color("font_outline_color", type_name, COL_OUTLINE)
	theme.set_constant("outline_size", type_name, 1)


static func _make_pixel_stylebox(
	fill: Color, hi: Color, sh: Color,
	pad_x: int, pad_y: int, pressed: bool
) -> StyleBoxTexture:
	var grid: int = 16
	var w: int = grid * PX
	var h: int = grid * PX
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	for gy in range(grid):
		for gx in range(grid):
			# 16-bit 스타일 모서리 1도트 컷아웃
			var is_corner: bool = (gx == 0 or gx == grid - 1) and (gy == 0 or gy == grid - 1)
			if is_corner:
				continue

			var col: Color = fill
			var on_outer: bool = (
				gx == 0 or gx == grid - 1 or gy == 0 or gy == grid - 1
				or ((gx == 1 or gx == grid - 2) and (gy == 1 or gy == grid - 2))
			)

			if on_outer:
				col = COL_OUTLINE
			elif pressed:
				if gy == 1 or gx == 1:
					col = sh
				elif gy == grid - 2:
					col = fill.darkened(0.06)
			else:
				if gy == 1:
					col = hi
				elif gy == grid - 2 or gy == grid - 3:
					col = sh
				elif gx == 1:
					col = hi.lerp(fill, 0.5)
				elif gx == grid - 2:
					col = sh.lerp(fill, 0.5)

			_fill_px_block(img, gx, gy, col)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 4 * PX
	sb.texture_margin_right = 4 * PX
	sb.texture_margin_top = 4 * PX
	sb.texture_margin_bottom = 5 * PX
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	# 눌림 상태일 때 텍스트가 1px(표시 2px) 아래로 내려가는 타격감 부여
	sb.content_margin_top = pad_y + (1 if pressed else 0)
	sb.content_margin_bottom = maxi(2, pad_y - (1 if pressed else 0)) + 1
	return sb


static func _fill_px_block(img: Image, gx: int, gy: int, col: Color) -> void:
	for dy in range(PX):
		for dx in range(PX):
			img.set_pixel(gx * PX + dx, gy * PX + dy, col)


static func _load_font_if_exists(path: String) -> Font:
	if ResourceLoader.exists(path):
		return load(path) as Font
	return null
