class_name SdPortrait
extends Control

## 선수/코치 공용 조립형 48px SD 초상화 위젯 (클릭/터치 시 portrait_clicked 시그널)

signal portrait_clicked(entity_data: Dictionary)

const COACH_COLORS: Dictionary = {
	"head": Color("#1E3A8A"),
	"offense": Color("#EA580C"),
	"defense": Color("#0D9488"),
	"fitness": Color("#7C3AED")
}

var entity_data: Dictionary = {}
var jersey_primary: Color = Color("#2563EB")
var jersey_shadow: Color = Color("#1E3A8A")
var jersey_trim: Color = Color("#FFFFFF")
var skin_col: Color = Color("#F6C9A5")
var hair_col: Color = Color("#1E2430")
var hair_style: int = 0
var accessory: int = 0
var extra_vis: Dictionary = {}
var pose: String = "idle"
var dir_x: float = 1.0
var show_bg: bool = true
var clickable: bool = true
var animate: bool = false
var _t: float = 0.0


func _init(p_size: float = 36.0) -> void:
	custom_minimum_size = Vector2(p_size, p_size)
	size = Vector2(p_size, p_size)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	if animate:
		_t += delta
		queue_redraw()


func configure_player(p: Dictionary, is_away: bool = false, p_pose: String = "idle", club_primary: Color = Color(0, 0, 0, 0), club_secondary: Color = Color(0, 0, 0, 0)) -> void:
	entity_data = p
	pose = p_pose
	dir_x = -1.0 if is_away else 1.0
	var role: String = str(p.get("pos", "OH"))
	var is_lib: bool = (role == "L")
	if club_primary.a > 0.0:
		if is_lib:
			var alt_col: Color = club_secondary.darkened(0.18) if club_secondary.a > 0.0 else (Color("#F59E0B") if is_away else Color("#10B981"))
			if alt_col.get_luminance() > 0.72:
				alt_col = Color("#F59E0B") if is_away else Color("#10B981")
			jersey_primary = alt_col
		else:
			jersey_primary = club_primary
		jersey_shadow = jersey_primary.darkened(0.32)
		jersey_trim = club_secondary if club_secondary.a > 0.0 else Color("#FFFFFF")
	elif is_away:
		jersey_primary = Color("#F59E0B") if is_lib else Color("#E11D48")
		jersey_shadow = Color("#9F1239")
		jersey_trim = Color("#FDE047")
	else:
		jersey_primary = Color("#10B981") if is_lib else Color("#2563EB")
		jersey_shadow = Color("#1E3A8A")
		jersey_trim = Color("#FFFFFF")
	var vis: Dictionary = CourtRenderer.resolve_player_visual(p)
	extra_vis = vis
	skin_col = vis["skin_col"] as Color
	hair_col = vis["hair_col"] as Color
	hair_style = int(vis["hair_style"])
	accessory = int(vis["accessory"])
	queue_redraw()


func configure_coach(c: Dictionary, role: String) -> void:
	entity_data = c
	pose = "idle"
	dir_x = 1.0
	var col: Color = COACH_COLORS.get(role, Color("#1E3A8A")) as Color
	jersey_primary = col
	jersey_shadow = col.darkened(0.3)
	jersey_trim = Color("#FFFFFF")
	var h: int = absi(str(c.get("id", c.get("name", role))).hash())
	skin_col = CourtRenderer.SKIN_TONES[h % CourtRenderer.SKIN_TONES.size()]
	hair_col = CourtRenderer.HAIR_TONES[(h / 3) % CourtRenderer.HAIR_TONES.size()]
	hair_style = h % 4
	accessory = 2 if (h % 2) == 0 else 0
	extra_vis = {
		"face_type": h % 4,
		"arm_sleeve": false,
		"knee_pad": false,
		"hair_pin": false
	}
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var hh: float = size.y
	if show_bg:
		draw_rect(Rect2(0, 0, w, hh), Color("#E0F2FE"))
		draw_rect(Rect2(0, hh * 0.72, w, hh * 0.28), Color("#F2C98F"))
		draw_rect(Rect2(0, 0, w, hh), Color("#CBD5E1"), false, 1.0)
	var min_d: float = minf(w, hh)
	var is_detail: bool = (min_d >= 88.0)
	var s: float = 3.2 if is_detail else (2.0 if min_d >= 46.0 else 1.0)
	var body_ratio: float = 1.24 if is_detail else 1.0
	var foot: Vector2 = Vector2(floorf(w * 0.5), floorf(hh * 0.88))
	CourtRenderer.draw_sd_character_sprite(
		self, foot, jersey_primary, jersey_shadow, jersey_trim, Color("#1E1624"),
		skin_col, hair_col, dir_x, pose, s, hair_style, accessory, _t, true, -1, body_ratio, extra_vis
	)


func _gui_input(event: InputEvent) -> void:
	if not clickable:
		return
	var hit: bool = false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		hit = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		hit = (event as InputEventScreenTouch).pressed
	if hit:
		var sm: Node = get_node_or_null("/root/SoundManager")
		if sm != null:
			sm.call("play_click")
		portrait_clicked.emit(entity_data)
		accept_event()
