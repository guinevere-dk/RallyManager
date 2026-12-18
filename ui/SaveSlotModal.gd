class_name SaveSlotModal
extends PanelContainer

## 3슬롯 커리어 세이브/로드·삭제 관리 모달 (TitleView 이어하기 & 새 커리어 슬롯 선택)

signal slot_selected(slot_id: int)
signal slot_deleted(slot_id: int)
signal closed()

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _mode: String = "load"
var _confirm_delete_slot: int = -1
var _title_lbl: Label = Label.new()
var _sub_lbl: Label = Label.new()
var _slots_vbox: VBoxContainer = VBoxContainer.new()
var _close_btn: Button = Button.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -224.0
	offset_right = 224.0
	offset_top = -140.0
	offset_bottom = 140.0
	visible = false
	z_index = 68
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_stylebox_override("panel", ThemePreset.make_flush_modal_style(Color("#F8FAFC"), Color("#1E3A5F")))
	ThemePreset.attach_modal_dimmer(self, 0.76)

	var outer_v: VBoxContainer = VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 0)
	add_child(outer_v)

	var hdr: PanelContainer = PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#06B6D4"), true))
	outer_v.add_child(hdr)

	var hdr_r: HBoxContainer = HBoxContainer.new()
	hdr_r.add_theme_constant_override("separation", 6)
	hdr.add_child(hdr_r)

	_title_lbl.text = "세이브 슬롯 선택 (3슬롯)"
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(_title_lbl, "title_pixel", 12)
	_title_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	hdr_r.add_child(_title_lbl)

	_close_btn.text = "닫기 [X]"
	InputHandler.ensure_touch_target(_close_btn, 60.0, 22.0)
	_close_btn.add_theme_font_size_override("font_size", 8)
	ThemePreset.apply_header_button_theme(_close_btn, preset, false)
	_close_btn.pressed.connect(close)
	hdr_r.add_child(_close_btn)

	var body_pad: MarginContainer = MarginContainer.new()
	body_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_pad.add_theme_constant_override("margin_left", 12)
	body_pad.add_theme_constant_override("margin_right", 12)
	body_pad.add_theme_constant_override("margin_top", 8)
	body_pad.add_theme_constant_override("margin_bottom", 10)
	outer_v.add_child(body_pad)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 6)
	body_pad.add_child(root_v)

	_sub_lbl.text = "불러오거나 관리할 커리어 슬롯을 선택하세요."
	ThemePreset.apply_font_token(_sub_lbl, "body", 8)
	_sub_lbl.add_theme_color_override("font_color", Color("#475569"))
	root_v.add_child(_sub_lbl)

	_slots_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slots_vbox.add_theme_constant_override("separation", 6)
	root_v.add_child(_slots_vbox)


func open_for_load() -> void:
	_mode = "load"
	_confirm_delete_slot = -1
	_title_lbl.text = "커리어 이어하기 · 세이브 슬롯 (1~3)"
	_sub_lbl.text = "진행 중인 구단을 불러오거나 불필요한 슬롯을 정리할 수 있습니다."
	_render_slots()
	visible = true


func open_for_new_career() -> void:
	_mode = "new"
	_confirm_delete_slot = -1
	_title_lbl.text = "새 커리어 저장 슬롯 선택 (1~3)"
	_sub_lbl.text = "새 구단을 창단할 슬롯을 선택하세요. 기존 슬롯 선택 시 덮어씁니다."
	_render_slots()
	visible = true


func close() -> void:
	_confirm_delete_slot = -1
	visible = false
	closed.emit()


func _render_slots() -> void:
	ThemePreset.clear_children(_slots_vbox)

	var sm: Object = get_node_or_null("/root/SaveManager")
	var slots: Array[Dictionary] = []
	if sm != null:
		slots = sm.call("list_save_slots", 3) as Array[Dictionary]
	else:
		for sid in range(1, 4):
			slots.append({"exists": false, "slot_id": sid})

	for s_info in slots:
		var sid: int = int(s_info.get("slot_id", 1))
		var exists: bool = bool(s_info.get("exists", false))

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(
			exists,
			Color("#FFFFFF") if exists else Color("#F1F5F9"),
			Color("#38BDF8") if exists else Color("#CBD5E1")
		))
		_slots_vbox.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var badge: PanelContainer = PanelContainer.new()
		badge.custom_minimum_size = Vector2(46.0, 42.0)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var slot_tint: Color = Color("#2563EB") if sid == 1 else (Color("#0EA5E9") if sid == 2 else Color("#F97316"))
		badge.add_theme_stylebox_override("panel",
			ThemePreset.make_dark_hud_style(Color("#0F1D33"), slot_tint, 4) if exists else ThemePreset.make_tag_style(Color("#E2E8F0"), Color("#CBD5E1"), 4)
		)
		row.add_child(badge)

		var b_box: VBoxContainer = VBoxContainer.new()
		b_box.alignment = BoxContainer.ALIGNMENT_CENTER
		b_box.add_theme_constant_override("separation", 2)
		badge.add_child(b_box)

		if exists:
			var s_emb: ClubEmblem = ClubEmblem.new(18.0)
			s_emb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			var c_name_s: String = str(s_info.get("club_name", "B"))
			var s_vis: Dictionary = ThemePreset.resolve_club_visual({}, "home", c_name_s)
			s_emb.configure(Color("#2563EB"), Color("#38BDF8"), str(s_vis["letter"]), 0)
			b_box.add_child(s_emb)

		var badge_l: Label = Label.new()
		badge_l.text = "SLOT %d" % sid
		badge_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ThemePreset.apply_font_token(badge_l, "stat", 7)
		badge_l.add_theme_color_override("font_color", Color("#FACC15") if exists else Color("#64748B"))
		b_box.add_child(badge_l)

		var info_v: VBoxContainer = VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 2)
		row.add_child(info_v)

		var top_l: Label = Label.new()
		var sub_l: Label = Label.new()
		if exists:
			var div_s: String = "남자부" if str(s_info.get("division", "women")) == "men" else "여자부"
			var w_s: int = int(s_info.get("wins", 0))
			var l_s: int = int(s_info.get("losses", 0))
			var rec_tag: String = "시즌 개막 전" if (w_s == 0 and l_s == 0) else ("%d위 (%d승 %d패)" % [int(s_info.get("rank", 1)), w_s, l_s])
			top_l.text = "%s [%s] · %s" % [
				str(s_info.get("club_name", "홈 구단")),
				div_s,
				rec_tag
			]
			var dt_s: String = str(s_info.get("last_saved_utc", "")).left(16).replace("T", " ")
			sub_l.text = "시즌 %d · %d주차 · 자금 %s%s" % [
				int(s_info.get("season", 1)),
				int(s_info.get("week", 1)),
				ThemePreset.format_money(int(s_info.get("funds", 0))),
				(" · " + dt_s) if dt_s != "" else ""
			]
		else:
			top_l.text = "비어 있는 슬롯 #%d" % sid
			sub_l.text = "저장된 커리어 데이터가 없습니다."
		ThemePreset.apply_font_token(top_l, "section", 9)
		top_l.add_theme_color_override("font_color", Color("#0F172A") if exists else Color("#64748B"))
		info_v.add_child(top_l)

		sub_l.add_theme_font_override("font", ThemePreset.create_stat_font(false))
		sub_l.add_theme_font_size_override("font_size", 8)
		sub_l.add_theme_color_override("font_color", Color("#475569"))
		info_v.add_child(sub_l)

		var act_btn: Button = Button.new()
		if _mode == "load":
			act_btn.text = "불러오기"
			act_btn.disabled = not exists
			ThemePreset.apply_button_theme(act_btn, preset, exists, false)
		else:
			act_btn.text = "덮어쓰기 창단" if exists else "여기에 창단"
			ThemePreset.apply_button_theme(act_btn, preset, true, exists)
		InputHandler.ensure_touch_target(act_btn, 80.0, 28.0)
		act_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		act_btn.add_theme_font_size_override("font_size", 8)
		var picked_sid: int = sid
		act_btn.pressed.connect(func() -> void:
			var snd: Object = get_node_or_null("/root/SoundManager")
			if snd != null:
				snd.call("play_click")
			visible = false
			slot_selected.emit(picked_sid)
		)
		row.add_child(act_btn)

		if exists:
			var del_btn: Button = Button.new()
			var is_confirm: bool = (_confirm_delete_slot == sid)
			del_btn.text = "정말 삭제?" if is_confirm else "삭제"
			InputHandler.ensure_touch_target(del_btn, 56.0, 28.0)
			del_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			del_btn.add_theme_font_size_override("font_size", 8)
			if is_confirm:
				ThemePreset.apply_danger_button_theme(del_btn, preset)
			else:
				ThemePreset.apply_ghost_button_theme(del_btn, preset, false)
			del_btn.pressed.connect(func() -> void:
				var snd: Object = get_node_or_null("/root/SoundManager")
				if snd != null:
					snd.call("play_click")
				if _confirm_delete_slot == picked_sid:
					if sm != null:
						sm.call("delete_save", picked_sid)
					_confirm_delete_slot = -1
					slot_deleted.emit(picked_sid)
					_render_slots()
				else:
					_confirm_delete_slot = picked_sid
					_render_slots()
			)
			row.add_child(del_btn)
