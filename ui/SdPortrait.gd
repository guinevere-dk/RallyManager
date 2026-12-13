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


func configure_player(p: Dictionary, is_away: bool = false, p_pose: String = "idle") -> void:
	entity_data = p
	pose = p_pose
	dir_x = -1.0 if is_away else 1.0
	var role: String = str(p.get("pos", "OH"))
	var is_lib: bool = (role == "L")
	if is_away:
		jersey_primary = Color("#F59E0B") if is_lib else Color("#E11D48")
		jersey_shadow = Color("#9F1239")
		jersey_trim = Color("#FDE047")
	else:
		jersey_primary = Color("#10B981") if is_lib else Color("#2563EB")
		jersey_shadow = Color("#1E3A8A")
		jersey_trim = Color("#FFFFFF")
	var pid: String = str(p.get("id", str(p.get("name", "x"))))
	var h: int = absi(pid.hash())
	var app_val: Variant = p.get("appearance", {})
	var app: Dictionary = (app_val as Dictionary) if typeof(app_val) == TYPE_DICTIONARY else {}
	var skin_idx: int = (int(app.get("skin", h)) + h) % CourtRenderer.SKIN_TONES.size()
	skin_col = CourtRenderer.SKIN_TONES[skin_idx]
	hair_col = CourtRenderer.HAIR_TONES[(h / 3) % CourtRenderer.HAIR_TONES.size()]
	var raw_hair: int = int(app.get("hair", (h % 7) + 1))
	hair_style = absi(raw_hair - 1 + (h % 3)) % 7
	var age_val: int = int(p.get("age", 22))
	accessory = 0
	if age_val >= 27 and (h % 3) == 0:
		accessory = 1
	elif (role == "S" or role == "L") and (h % 3) == 1:
		accessory = 2
	elif (role == "OH" or role == "OP") and (h % 4) == 1:
		accessory = 1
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
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var hh: float = size.y
	if show_bg:
		draw_rect(Rect2(0, 0, w, hh), Color("#E0F2FE"))
		draw_rect(Rect2(0, hh * 0.72, w, hh * 0.28), Color("#F2C98F"))
		draw_rect(Rect2(0, 0, w, hh), Color("#93C5FD"), false, 1.5)
	var min_d: float = minf(w, hh)
	# 도트 규칙 옵션 A: 정확히 0.5x(24px, s=1), 1x(48px, s=2), 2x(96px, s=4) 배율만 사용
	var s: float = 4.0 if min_d >= 90.0 else (2.0 if min_d >= 46.0 else 1.0)
	var foot: Vector2 = Vector2(floorf(w * 0.5), floorf(hh - 1.0))
	CourtRenderer.draw_sd_character_sprite(
		self, foot, jersey_primary, jersey_shadow, jersey_trim, Color("#1E1624"),
		skin_col, hair_col, dir_x, pose, s, hair_style, accessory, _t, false, -1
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
