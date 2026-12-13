class_name InputHandler
extends Node

## 모바일 터치(최소 44x44pt 환산 히트박스)와 PC 단축키를 통합 추상화하는 입력 핸들러
## Space(정지/재개), 1/2/3(배속), Q/W/E(전술 순환), Tab(코치 조언 수락), Esc(팝업 닫기), 코트 클릭

signal toggle_pause_requested()
signal speed_selected(speed: float)
signal tactic_cycle_requested(tactic_key: String)
signal coach_advice_accept_requested()
signal cancel_overlay_requested()
signal court_clicked(screen_pos: Vector2)

var court_rect: Rect2 = Rect2(0.0, 42.0, 640.0, 252.0)
var overlay_open: bool = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_evt: InputEventKey = event as InputEventKey
		if not key_evt.pressed or key_evt.echo:
			return
		if key_evt.keycode == KEY_ESCAPE:
			emit_signal("cancel_overlay_requested")
			get_viewport().set_input_as_handled()
			return
		if overlay_open:
			return

		if key_evt.keycode == KEY_SPACE:
			emit_signal("toggle_pause_requested")
			get_viewport().set_input_as_handled()
		elif key_evt.keycode == KEY_1:
			emit_signal("speed_selected", 1.0)
			get_viewport().set_input_as_handled()
		elif key_evt.keycode == KEY_2:
			emit_signal("speed_selected", 2.0)
			get_viewport().set_input_as_handled()
		elif key_evt.keycode == KEY_3:
			emit_signal("speed_selected", 3.0)
			get_viewport().set_input_as_handled()
		elif key_evt.keycode == KEY_Q:
			emit_signal("tactic_cycle_requested", "serve")
			get_viewport().set_input_as_handled()
		elif key_evt.keycode == KEY_W:
			emit_signal("tactic_cycle_requested", "attack")
			get_viewport().set_input_as_handled()
		elif key_evt.keycode == KEY_E:
			emit_signal("tactic_cycle_requested", "block")
			get_viewport().set_input_as_handled()
		elif key_evt.keycode == KEY_TAB:
			emit_signal("coach_advice_accept_requested")
			get_viewport().set_input_as_handled()
		return

	if overlay_open:
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if court_rect.has_point(mb.position):
				emit_signal("court_clicked", mb.position)
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and court_rect.has_point(st.position):
			emit_signal("court_clicked", st.position)


## 640x360 기준(모바일 2~3x 업스케일 시 44pt+ 보장) 터치 히트박스 규격 강제
static func ensure_touch_target(ctrl: Control, min_w: float = 44.0, min_h: float = 24.0) -> void:
	if ctrl == null:
		return
	var cur: Vector2 = ctrl.custom_minimum_size
	ctrl.custom_minimum_size = Vector2(maxf(cur.x, min_w), maxf(cur.y, min_h))
