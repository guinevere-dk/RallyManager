class_name UnlockModal
extends PanelContainer

## 시즌 1 무료 체험 종료 후 시즌 2+ 진입 시 노출되는 정식판 잠금 해제 모달 ($7.99 / ₩9,900)

signal unlocked()
signal closed()

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _title_lbl: Label = Label.new()
var _head_lbl: Label = Label.new()
var _sub_lbl: Label = Label.new()
var _buy_btn: Button = Button.new()
var _restore_btn: Button = Button.new()
var _close_btn: Button = Button.new()
var _status_lbl: Label = Label.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -244.0
	offset_right = 244.0
	offset_top = -110.0
	offset_bottom = 110.0
	visible = false
	z_index = 70
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset, Color("#FFFDF7"), Color("#132038")))
	ThemePreset.attach_modal_dimmer(self, 0.74)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 6)
	add_child(root_v)

	var hdr: PanelContainer = PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#FACC15")))
	root_v.add_child(hdr)

	var hdr_r: HBoxContainer = HBoxContainer.new()
	hdr_r.add_theme_constant_override("separation", 6)
	hdr.add_child(hdr_r)

	ThemePreset.apply_font_token(_title_lbl, "title_pixel", 12)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_color_override("font_color", Color("#FACC15"))
	hdr_r.add_child(_title_lbl)

	InputHandler.ensure_touch_target(_close_btn, 62.0, 22.0)
	_close_btn.add_theme_font_size_override("font_size", 8)
	ThemePreset.apply_button_theme(_close_btn, preset, false)
	_close_btn.pressed.connect(close)
	hdr_r.add_child(_close_btn)

	var hero_card: PanelContainer = PanelContainer.new()
	hero_card.add_theme_stylebox_override("panel", ThemePreset.make_card_style(true, Color("#F59E0B")))
	root_v.add_child(hero_card)

	var hv: VBoxContainer = VBoxContainer.new()
	hv.add_theme_constant_override("separation", 4)
	hero_card.add_child(hv)

	_head_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_head_lbl, "heading", 11)
	_head_lbl.add_theme_color_override("font_color", Color("#92400E"))
	hv.add_child(_head_lbl)

	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(_sub_lbl, "body", 9)
	_sub_lbl.add_theme_color_override("font_color", Color("#1E293B"))
	hv.add_child(_sub_lbl)

	var feat_card: PanelContainer = PanelContainer.new()
	feat_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	feat_card.add_theme_stylebox_override("panel", ThemePreset.make_card_style(false, Color("#CBD5E1")))
	root_v.add_child(feat_card)

	var feat_l: Label = Label.new()
	feat_l.text = "✓ 시즌 2~무제한 커리어 & 다이나스티 건설\n✓ 역순 신인 드래프트 · 2군 육성 · S급 유망주 폭발 성장\n✓ 통산 명예의 전당 영구 기록 & 100% 오프라인 무광고 플레이"
	feat_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemePreset.apply_font_token(feat_l, "body", 8)
	feat_l.add_theme_color_override("font_color", Color("#0F172A"))
	feat_card.add_child(feat_l)

	_status_lbl.visible = false
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemePreset.apply_font_token(_status_lbl, "section", 8)
	_status_lbl.add_theme_color_override("font_color", Color("#16A34A"))
	root_v.add_child(_status_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	root_v.add_child(btn_row)

	InputHandler.ensure_touch_target(_buy_btn, 260.0, 32.0)
	_buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buy_btn.add_theme_font_size_override("font_size", 10)
	ThemePreset.apply_button_theme(_buy_btn, preset, true, true, true)
	_buy_btn.pressed.connect(_on_buy_pressed)
	btn_row.add_child(_buy_btn)

	InputHandler.ensure_touch_target(_restore_btn, 120.0, 32.0)
	_restore_btn.add_theme_font_size_override("font_size", 8)
	ThemePreset.apply_button_theme(_restore_btn, preset, false)
	_restore_btn.pressed.connect(_on_restore_pressed)
	btn_row.add_child(_restore_btn)

	_refresh_texts()


func _ready() -> void:
	_refresh_texts()


func open() -> void:
	_status_lbl.visible = false
	_refresh_texts()
	visible = true


func close() -> void:
	visible = false
	closed.emit()


func _tr(k: String, fb: String) -> String:
	if not is_inside_tree():
		return fb
	var lm: Object = get_node_or_null("/root/LocaleManager")
	if lm != null:
		return str(lm.call("tr_key", k, fb))
	return fb


func _refresh_texts() -> void:
	_title_lbl.text = _tr("unlock_title", "RALLY MANAGER · 정식판 잠금 해제")
	_head_lbl.text = _tr("unlock_headline", "시즌 1 무료 체험을 완료했습니다!")
	_sub_lbl.text = _tr("unlock_sub", "정식판을 잠금 해제하면 시즌 2 이후 무제한 커리어와 드래프트·명예의 전당을 계속 즐길 수 있습니다.")
	_buy_btn.text = _tr("unlock_buy", "정식판 잠금 해제 ($7.99 / ₩9,900)")
	_restore_btn.text = _tr("unlock_restore", "구매 복원")
	_close_btn.text = _tr("close_btn", "닫기 [X]")


func _on_buy_pressed() -> void:
	var snd: Object = get_node_or_null("/root/SoundManager")
	if snd != null:
		snd.call("play_cheer")
	var pm: Object = get_node_or_null("/root/PurchaseManager")
	if pm != null:
		var res: Dictionary = pm.call("purchase_full_version") as Dictionary
		_status_lbl.text = str(res.get("message", "잠금 해제 완료!"))
		_status_lbl.visible = true
	visible = false
	unlocked.emit()


func _on_restore_pressed() -> void:
	var snd: Object = get_node_or_null("/root/SoundManager")
	if snd != null:
		snd.call("play_click")
	var pm: Object = get_node_or_null("/root/PurchaseManager")
	if pm != null:
		var res: Dictionary = pm.call("restore_purchases") as Dictionary
		_status_lbl.text = str(res.get("message", ""))
		_status_lbl.add_theme_color_override("font_color", Color("#16A34A") if bool(res.get("unlocked", false)) else Color("#DC2626"))
		_status_lbl.visible = true
		if bool(res.get("unlocked", false)):
			visible = false
			unlocked.emit()
