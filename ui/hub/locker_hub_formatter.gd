class_name LockerHubFormatter
extends RefCounted

## 2단계 라커룸 중심 허브 공용 데이터 포맷터 & 시맨틱 토큰 헬퍼
## (.agents/rules/ui-ux-pixel-standards.md 기준)

const BUFF_TEXT_MAP: Dictionary = {
	"offense": "공격력 +5%",
	"defense": "수비력 +5%",
	"serve": "서브 정확도 +5%",
	"serve_target": "서브·블로킹 +5%",
	"block": "블로킹 +5%",
	"stamina": "체력 회복 +10%"
}

const POSITION_COLORS: Dictionary = {
	"S": Color("#F5B731"),   # 세터 - 골드
	"OP": Color("#A855F7"),  # 아포짓 - 퍼플
	"OH": Color("#22B8CF"),  # 아웃사이드 히터 - 시안
	"MB": Color("#E04848"),  # 미들 블로커 - 레드
	"L": Color("#2FB36D")    # 리베로 - 그린
}

const COL_OUTLINE: Color = Color("#1E1624")
const COL_BG_DEEP: Color = Color("#101827")
const COL_SURFACE: Color = Color("#1A2538")
const COL_ELEVATED: Color = Color("#24344D")
const COL_CYAN: Color = Color("#22B8CF")
const COL_GREEN: Color = Color("#2FB36D")
const COL_RED: Color = Color("#E04848")
const COL_GOLD: Color = Color("#F5B731")
const COL_TEXT: Color = Color("#F1F5F9")
const COL_MUTED: Color = Color("#94A3B8")


static func format_budget_krw(manwon: int) -> String:
	var neg: bool = manwon < 0
	var abs_val: int = absi(manwon)
	var txt: String = ""
	if abs_val >= 10000:
		var eok: float = float(abs_val) / 10000.0
		txt = ("%d억" % int(eok)) if (abs_val % 10000 == 0) else ("%.1f억" % eok)
	else:
		txt = "%s만" % format_commas(abs_val)
	return ("-" + txt) if neg else txt


static func format_training_buff(buff_key: String) -> String:
	var key: String = buff_key.strip_edges().to_lower()
	if key.begins_with("buff_"):
		key = key.substr(5)
	if key == "":
		return "주간 훈련: 미적용 (분석실 권장)"
	if BUFF_TEXT_MAP.has(key):
		return "주간 훈련: %s" % str(BUFF_TEXT_MAP[key])
	return "주간 훈련: 전술 집중 훈련"


static func get_position_color(pos: String) -> Color:
	return POSITION_COLORS.get(pos.strip_edges().to_upper(), COL_MUTED) as Color


static func format_commas(value: int) -> String:
	var raw: String = str(absi(value))
	var out: String = ""
	var count: int = 0
	for i in range(raw.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = raw[i] + out
		count += 1
	return ("-" + out) if value < 0 else out


static func short_player_name(full_name: String, max_len: int = 3) -> String:
	var parts: PackedStringArray = full_name.strip_edges().split(" ")
	var base_name: String = parts[parts.size() - 1] if parts.size() > 0 else full_name
	if base_name.length() > max_len:
		return base_name.substr(0, max_len)
	return base_name


static func calc_team_ovr(state: Dictionary) -> int:
	var roster: Dictionary = state.get("roster_management", {}) as Dictionary
	var players: Dictionary = roster.get("players", {}) as Dictionary
	var starters: Array = roster.get("starter_ids", []) as Array
	var total: float = 0.0
	var count: int = 0
	for sid_var in starters:
		var p: Dictionary = players.get(str(sid_var), {}) as Dictionary
		if p.is_empty():
			continue
		total += float(GrowthSystem.calc_ovr(p))
		count += 1
	if count <= 0:
		for pid_var in players.keys():
			var p2: Dictionary = players.get(str(pid_var), {}) as Dictionary
			if p2.is_empty():
				continue
			total += float(GrowthSystem.calc_ovr(p2))
			count += 1
	return roundi(total / float(count)) if count > 0 else 70


static func get_stamina_color(stamina: float) -> Color:
	if stamina >= 75.0:
		return COL_GREEN
	if stamina >= 50.0:
		return COL_GOLD
	return COL_RED


static func get_mood_indicator(player: Dictionary) -> Dictionary:
	var unavail: int = int(player.get("unavailable_matches", 0))
	if unavail > 0:
		return {"symbol": "!", "color": COL_RED, "tooltip": "결장 (%d경기)" % unavail}
	var stam: float = float(player.get("stamina", 100.0))
	var morale: float = float(player.get("morale", 75.0))
	if stam < 55.0 or morale < 45.0:
		return {"symbol": "▼", "color": COL_RED, "tooltip": "컨디션 저하"}
	if stam >= 82.0 and morale >= 75.0:
		return {"symbol": "▲", "color": COL_GREEN, "tooltip": "컨디션 최상"}
	return {"symbol": "●", "color": COL_GOLD, "tooltip": "컨디션 보통"}


static func format_tactic_summary(state: Dictionary) -> String:
	var tac: Dictionary = state.get("tactics_and_playbook", {}) as Dictionary
	var style_map: Dictionary = {
		"balanced": "5-1 밸런스",
		"power": "좌우 강공",
		"fast": "속공 템포",
		"defense": "수비 역습",
		"serve": "강서브 압박"
	}
	var style_key: String = str(tac.get("preset", tac.get("style", "balanced"))).to_lower()
	if style_map.has(style_key):
		return "전술: %s" % str(style_map[style_key])
	return "전술: 5-1 로테이션"


static func make_chip_style(bg: Color, border: Color = COL_OUTLINE, pad_x: float = 3.0, pad_y: float = 1.0) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(1)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func make_stamina_bar_style(fill_col: Color) -> Dictionary:
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = COL_BG_DEEP
	bg.border_color = COL_OUTLINE
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(0)

	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.set_corner_radius_all(0)
	return {"bg": bg, "fill": fill}


static func make_dark_row_style(bg: Color, border: Color, border_w: int = 1) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(1)
	sb.content_margin_left = 4.0
	sb.content_margin_right = 4.0
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 1.0
	return sb


static func load_ui_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is Texture2D:
			return res as Texture2D
	if FileAccess.file_exists(path):
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null
