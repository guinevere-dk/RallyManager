class_name HallOfFameModal
extends PanelContainer

## 통산 명예의 전당 모달 (역대 시즌 우승·순위·MVP·구단주 목표 달성 기록)

signal closed()

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _summary_lbl: Label = Label.new()
var _records_vbox: VBoxContainer = VBoxContainer.new()
var _badges_hbox: HBoxContainer = HBoxContainer.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -226.0
	offset_right = 226.0
	offset_top = -138.0
	offset_bottom = 138.0
	visible = false
	z_index = 68
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_stylebox_override("panel", ThemePreset.make_flush_modal_style(Color("#F8FAFC"), Color("#1E3A5F")))
	ThemePreset.attach_modal_dimmer(self, 0.76)

	var outer_v: VBoxContainer = VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 0)
	add_child(outer_v)

	var hdr: PanelContainer = PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#FACC15"), true))
	outer_v.add_child(hdr)

	var hdr_r: HBoxContainer = HBoxContainer.new()
	hdr_r.add_theme_constant_override("separation", 6)
	hdr.add_child(hdr_r)

	var hl: Label = Label.new()
	hl.text = "통산 명예의 전당"
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(hl, "heading", 12)
	hl.add_theme_color_override("font_color", Color("#FACC15"))
	hdr_r.add_child(hl)

	var close_btn: Button = Button.new()
	close_btn.text = "닫기 [X]"
	InputHandler.ensure_touch_target(close_btn, 60.0, 22.0)
	close_btn.add_theme_font_size_override("font_size", 8)
	ThemePreset.apply_header_button_theme(close_btn, preset, false, Color("#FACC15"))
	close_btn.pressed.connect(close)
	hdr_r.add_child(close_btn)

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

	var sum_card: PanelContainer = PanelContainer.new()
	sum_card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(true, Color("#FFFBEB"), Color("#F59E0B")))
	root_v.add_child(sum_card)

	_summary_lbl.add_theme_font_override("font", ThemePreset.create_stat_font(true))
	_summary_lbl.add_theme_font_size_override("font_size", 9)
	_summary_lbl.add_theme_color_override("font_color", Color("#92400E"))
	sum_card.add_child(_summary_lbl)

	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(sc)

	_records_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_records_vbox.add_theme_constant_override("separation", 5)
	sc.add_child(_records_vbox)

	_badges_hbox.add_theme_constant_override("separation", 6)
	root_v.add_child(_badges_hbox)


func open(state: Dictionary) -> void:
	_render(state)
	visible = true


func close() -> void:
	visible = false
	closed.emit()


func _render(state: Dictionary) -> void:
	ThemePreset.clear_children(_records_vbox)

	var narr: Dictionary = state.get("narrative_and_analytics", {}) as Dictionary
	var hof: Array = narr.get("hall_of_fame", []) as Array
	var club_name: String = str((state.get("club_status", {}) as Dictionary).get("club_name", "홈 구단"))

	var titles: int = 0
	var goals_met: int = 0
	var top4_cnt: int = 0
	for rec_var in hof:
		var r: Dictionary = rec_var as Dictionary
		if str(r.get("champion_id", "")) == "home" or bool(r.get("player_won_title", false)):
			titles += 1
		if bool(r.get("goal_achieved", r.get("goal_met", false))):
			goals_met += 1
		if int(r.get("player_rank", 9)) <= 4:
			top4_cnt += 1

	_summary_lbl.text = "%s 통산 기록: 총 %d시즌 완료 · 통합 우승 %d회 · 구단주 목표 달성 %d회" % [
		club_name, hof.size(), titles, goals_met
	]
	_render_milestone_badges(hof.size(), goals_met, top4_cnt, titles)

	if hof.is_empty():
		var empty_card: PanelContainer = PanelContainer.new()
		empty_card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(false, Color("#FFFFFF"), Color("#E2E8F0")))
		_records_vbox.add_child(empty_card)
		var emp_row: HBoxContainer = HBoxContainer.new()
		emp_row.add_theme_constant_override("separation", 10)
		empty_card.add_child(emp_row)
		var trophy_art: _TrophySilhouette = _TrophySilhouette.new()
		emp_row.add_child(trophy_art)
		var el: Label = Label.new()
		el.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		el.text = "아직 완료된 시즌 기록이 없습니다.\n정규시즌 14라운드와 포스트시즌 결산을 마치면 구단의 역사가 이곳에 등재됩니다."
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemePreset.apply_font_token(el, "body", 9)
		el.add_theme_color_override("font_color", Color("#64748B"))
		emp_row.add_child(el)

		# 시즌 진행 중 하단 공백을 채우는 실시간 마일스톤 진행 현황 카드
		var meta: Dictionary = state.get("save_meta", {}) as Dictionary
		var club: Dictionary = state.get("club_status", {}) as Dictionary
		var standings: Array = (state.get("league_state", {}) as Dictionary).get("standings", []) as Array
		var cur_week: int = maxi(1, int(meta.get("week", 1)))
		var done_rounds: int = clampi(cur_week - 1, 0, 14)
		var cur_rank: int = 1
		var cur_w: int = 0
		var cur_l: int = 0
		for si in range(standings.size()):
			var sr: Dictionary = standings[si] as Dictionary
			if str(sr.get("club_id", "")) == "home":
				cur_rank = si + 1
				cur_w = int(sr.get("wins", 0))
				cur_l = int(sr.get("losses", 0))
				break
		var trust_v: int = int(club.get("owner_trust", 75))
		var goal_d: Dictionary = club.get("season_goal", {}) as Dictionary
		var goal_desc: String = str(goal_d.get("label", goal_d.get("description", "정규리그 상위권 도약")))

		var prog_card: PanelContainer = PanelContainer.new()
		prog_card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(false, Color("#F0F9FF"), Color("#7DD3FC")))
		_records_vbox.add_child(prog_card)
		var pv: VBoxContainer = VBoxContainer.new()
		pv.add_theme_constant_override("separation", 4)
		prog_card.add_child(pv)

		var pt: Label = Label.new()
		pt.text = "현재 시즌 %d 진행 현황 — 목표: %s" % [int(meta.get("season", 1)), goal_desc]
		ThemePreset.apply_font_token(pt, "section", 9)
		pt.add_theme_color_override("font_color", Color("#0369A1"))
		pv.add_child(pt)

		var pstat: Label = Label.new()
		pstat.text = "정규시즌 %d / 14 라운드 완료  ·  현재 %d위 (%d승 %d패)  ·  구단주 신뢰도 %d / 100" % [
			done_rounds, cur_rank, cur_w, cur_l, trust_v
		]
		ThemePreset.apply_font_token(pstat, "stat", 8)
		pstat.add_theme_color_override("font_color", Color("#334155"))
		pv.add_child(pstat)

		var pbar: ProgressBar = ProgressBar.new()
		pbar.min_value = 0.0
		pbar.max_value = 14.0
		pbar.value = float(done_rounds)
		pbar.show_percentage = false
		pbar.custom_minimum_size = Vector2(0.0, 6.0)
		var bg_sb: StyleBoxFlat = StyleBoxFlat.new()
		bg_sb.bg_color = Color("#E2E8F0")
		bg_sb.set_corner_radius_all(2)
		var fill_sb: StyleBoxFlat = StyleBoxFlat.new()
		fill_sb.bg_color = Color("#0EA5E9")
		fill_sb.set_corner_radius_all(2)
		pbar.add_theme_stylebox_override("background", bg_sb)
		pbar.add_theme_stylebox_override("fill", fill_sb)
		pv.add_child(pbar)
		return

	for idx in range(hof.size() - 1, -1, -1):
		var rec: Dictionary = hof[idx] as Dictionary
		var won_t: bool = (str(rec.get("champion_id", "")) == "home" or bool(rec.get("player_won_title", false)))
		var g_ok: bool = bool(rec.get("goal_achieved", rec.get("goal_met", false)))
		var rec_txt: String = str(rec.get("player_record", "%d승 %d패" % [int(rec.get("player_wins", 0)), int(rec.get("player_losses", 0))]))
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(
			won_t,
			Color("#FFFBEB") if won_t else Color("#FFFFFF"),
			Color("#F59E0B") if won_t else Color("#E2E8F0")
		))
		_records_vbox.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 2)
		card.add_child(cv)

		var top_l: Label = Label.new()
		var mark: String = "🏆 챔피언 달성! " if won_t else ""
		top_l.text = "%s시즌 %d · 정규 %d위 (%s) | 우승: %s" % [
			mark,
			int(rec.get("season", 1)),
			int(rec.get("player_rank", 1)),
			rec_txt,
			str(rec.get("champion_name", "-"))
		]
		top_l.add_theme_font_override("font", ThemePreset.create_stat_font(true))
		top_l.add_theme_font_size_override("font_size", 8)
		top_l.add_theme_color_override("font_color", Color("#B45309") if won_t else Color("#0F172A"))
		cv.add_child(top_l)

		var sub_l: Label = Label.new()
		var g_txt: String = "목표 달성 ✓" if g_ok else "목표 미달"
		var mvp_c: String = str(rec.get("mvp_club", ""))
		var mvp_s: String = "%s (%s)" % [str(rec.get("mvp_name", "-")), mvp_c] if mvp_c != "" else str(rec.get("mvp_name", "-"))
		sub_l.text = "시즌 MVP: %s | 구단주 평가: %s" % [mvp_s, g_txt]
		ThemePreset.apply_font_token(sub_l, "body", 8)
		sub_l.add_theme_color_override("font_color", Color("#475569"))
		cv.add_child(sub_l)


func _render_milestone_badges(seasons: int, goals_ok: int, top4: int, champs: int) -> void:
	ThemePreset.clear_children(_badges_hbox)
	var specs: Array[Dictionary] = [
		{"t": "첫 시즌 완주", "ok": seasons >= 1},
		{"t": "구단주 목표 달성", "ok": goals_ok >= 1},
		{"t": "정규리그 TOP 4", "ok": top4 >= 1},
		{"t": "통합 우승 챔피언", "ok": champs >= 1}
	]
	for sp in specs:
		var unlocked: bool = bool(sp["ok"])
		var bp: PanelContainer = PanelContainer.new()
		bp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b_sb: StyleBoxFlat = ThemePreset.make_tag_style(
			Color("#FEF3C7") if unlocked else Color("#F1F5F9"),
			Color("#F59E0B") if unlocked else Color("#CBD5E1"),
			4
		)
		b_sb.content_margin_left = 6.0
		b_sb.content_margin_right = 6.0
		b_sb.content_margin_top = 4.0
		b_sb.content_margin_bottom = 4.0
		bp.add_theme_stylebox_override("panel", b_sb)
		var bl: Label = Label.new()
		bl.text = ("★ " if unlocked else "○ ") + str(sp["t"])
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ThemePreset.apply_font_token(bl, "section", 8)
		bl.add_theme_color_override("font_color", Color("#B45309") if unlocked else Color("#64748B"))
		bp.add_child(bl)
		_badges_hbox.add_child(bp)


class _TrophySilhouette:
	extends Control

	func _init() -> void:
		custom_minimum_size = Vector2(44.0, 44.0)
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		# 골드 트로피 픽셀 실루엣 워터마크
		var c_dark: Color = Color("#D9770638")
		var c_gold: Color = Color("#F59E0B55")
		draw_rect(Rect2(10.0, 6.0, 24.0, 14.0), c_gold)
		draw_rect(Rect2(13.0, 20.0, 18.0, 6.0), c_gold)
		draw_rect(Rect2(19.0, 26.0, 6.0, 8.0), c_dark)
		draw_rect(Rect2(12.0, 34.0, 20.0, 5.0), c_dark)
		draw_rect(Rect2(5.0, 8.0, 5.0, 9.0), c_dark)
		draw_rect(Rect2(34.0, 8.0, 5.0, 9.0), c_dark)
