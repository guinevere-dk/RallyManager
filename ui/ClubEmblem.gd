class_name ClubEmblem
extends Control

## 8개 구단 공용 문장/로고 배지 위젯

var primary_col: Color = Color("#2563EB")
var secondary_col: Color = Color("#38BDF8")
var emblem_letter: String = "B"
var motif_idx: int = 0
var _font_b: Font = ThemePreset.create_broadcast_font()


func _init(p_size: float = 20.0) -> void:
	custom_minimum_size = Vector2(p_size, p_size)
	size = Vector2(p_size, p_size)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func configure(p_primary: Color, p_secondary: Color, p_letter: String, p_motif: int = 0) -> void:
	primary_col = p_primary
	secondary_col = p_secondary
	emblem_letter = p_letter
	motif_idx = p_motif
	queue_redraw()


func configure_from_state(state: Dictionary, club_id: String, fallback_name: String = "") -> void:
	var vis: Dictionary = ThemePreset.resolve_club_visual(state, club_id, fallback_name)
	configure(
		vis["primary"] as Color,
		vis["secondary"] as Color,
		str(vis["letter"]),
		int(vis["motif"])
	)


func _draw() -> void:
	var r: float = minf(size.x, size.y) * 0.43
	ThemePreset.draw_club_emblem(self, size * 0.5, r, primary_col, secondary_col, emblem_letter, _font_b, motif_idx)
