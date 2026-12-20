extends Control

## 포스트시즌 4팀 플레이오프 브래킷 및 시즌 결산·우승 트로피·베스트7·구단주 목표 화면

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _font_reg: Font = ThemePreset.create_korean_font(false)
var _font_bold: Font = ThemePreset.create_korean_font(true)
var _font_pixel: Font = ThemePreset.create_pixel_font(true)

var _banner_lbl: Label = Label.new()
var _sub_banner_lbl: Label = Label.new()

var _playoff_panel: HBoxContainer = HBoxContainer.new()
var _awards_panel: HBoxContainer = HBoxContainer.new()

var _po_cards_vbox: VBoxContainer = VBoxContainer.new()
var _po_standings_vbox: VBoxContainer = VBoxContainer.new()
var _btn_play_po: Button = Button.new()
var _btn_sim_po: Button = Button.new()

var _aw_left_vbox: VBoxContainer = VBoxContainer.new()
var _aw_mvp_portrait: SdPortrait = null
var _aw_mvp_lbl: Label = Label.new()
var _aw_best7_grid: GridContainer = GridContainer.new()
var _aw_review_lbl: Label = Label.new()
var _btn_offseason: Button = Button.new()

var _detail_modal: PlayerDetailModal = PlayerDetailModal.new()
var _unlock_modal: UnlockModal = UnlockModal.new()
var _confetti: _GoldConfetti = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_active_career()
	_build_ui()
	_refresh_view()


func _ensure_active_career() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var st: Dictionary = gs.get("current_state") as Dictionary
	if st.is_empty():
		st = gs.call("new_career", "rebuild_dynasty", 1, "와일드카드 VC") as Dictionary
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	var league: Dictionary = st.get("league_state", {}) as Dictionary
	if (league.get("playoffs", {}) as Dictionary).is_empty() and (league.get("season_awards", {}) as Dictionary).is_empty():
		sim.init_playoff_bracket(st)


func _build_ui() -> void:
	var stage: Control = ThemePreset.attach_responsive_stage(self, Color("#132038"))

	# 상단 브로드캐스트 배너 (y: 0..56, 풀 와이드)
	var top_panel: PanelContainer = PanelContainer.new()
	top_panel.position = Vector2(0, 0)
	top_panel.size = Vector2(640, 56)
	top_panel.add_theme_stylebox_override("panel", ThemePreset.make_broadcast_header_style(Color("#FACC15")))
	stage.add_child(top_panel)

	var tv: VBoxContainer = VBoxContainer.new()
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 2)
	top_panel.add_child(tv)

	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.add_theme_font_override("font", _font_pixel)
	_banner_lbl.add_theme_font_size_override("font_size", 13)
	_banner_lbl.add_theme_color_override("font_color", Color("#FACC15"))
	tv.add_child(_banner_lbl)

	_sub_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_banner_lbl.add_theme_font_override("font", _font_bold)
	_sub_banner_lbl.add_theme_font_size_override("font_size", 9)
	_sub_banner_lbl.add_theme_color_override("font_color", Color("#E0F2FE"))
	tv.add_child(_sub_banner_lbl)

	# 1) 포스트시즌 브래킷 패널 (y: 64..308)
	_playoff_panel.position = Vector2(8, 64)
	_playoff_panel.size = Vector2(624, 244)
	_playoff_panel.add_theme_constant_override("separation", 8)
	stage.add_child(_playoff_panel)

	var po_left: PanelContainer = PanelContainer.new()
	po_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	po_left.size_flags_stretch_ratio = 1.35
	po_left.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	_playoff_panel.add_child(po_left)

	var plv: VBoxContainer = VBoxContainer.new()
	plv.add_theme_constant_override("separation", 6)
	po_left.add_child(plv)

	var po_title: Label = Label.new()
	po_title.text = "스텝래더 포스트시즌 토너먼트 (단판 승부)"
	po_title.add_theme_font_override("font", _font_bold)
	po_title.add_theme_font_size_override("font_size", 10)
	po_title.add_theme_color_override("font_color", Color("#0284C7"))
	plv.add_child(po_title)

	_po_cards_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_po_cards_vbox.add_theme_constant_override("separation", 6)
	plv.add_child(_po_cards_vbox)

	var po_right: PanelContainer = PanelContainer.new()
	po_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	po_right.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	_playoff_panel.add_child(po_right)

	var prv: VBoxContainer = VBoxContainer.new()
	prv.add_theme_constant_override("separation", 4)
	po_right.add_child(prv)

	var pr_title: Label = Label.new()
	pr_title.text = "정규리그 최종 순위 (상위 4팀 PO 진출)"
	pr_title.add_theme_font_override("font", _font_bold)
	pr_title.add_theme_font_size_override("font_size", 9)
	pr_title.add_theme_color_override("font_color", Color("#B45309"))
	prv.add_child(pr_title)

	_po_standings_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_po_standings_vbox.add_theme_constant_override("separation", 3)
	prv.add_child(_po_standings_vbox)

	# 2) 시즌 결산 & 베스트7 패널 (y: 64..308)
	_awards_panel.position = Vector2(8, 64)
	_awards_panel.size = Vector2(624, 244)
	_awards_panel.add_theme_constant_override("separation", 8)
	stage.add_child(_awards_panel)

	var aw_left: PanelContainer = PanelContainer.new()
	aw_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aw_left.size_flags_stretch_ratio = 0.85
	aw_left.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	_awards_panel.add_child(aw_left)

	_aw_left_vbox.add_theme_constant_override("separation", 4)
	aw_left.add_child(_aw_left_vbox)

	var aw_right: PanelContainer = PanelContainer.new()
	aw_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aw_right.size_flags_stretch_ratio = 1.25
	aw_right.add_theme_stylebox_override("panel", ThemePreset.make_panel_style(preset))
	_awards_panel.add_child(aw_right)

	var arv: VBoxContainer = VBoxContainer.new()
	arv.add_theme_constant_override("separation", 4)
	aw_right.add_child(arv)

	var mvp_head: Label = Label.new()
	mvp_head.text = "SEASON MVP & BEST 7 (초상화 터치 시 스탯)"
	mvp_head.add_theme_font_override("font", _font_bold)
	mvp_head.add_theme_font_size_override("font_size", 9)
	mvp_head.add_theme_color_override("font_color", Color("#EA580C"))
	arv.add_child(mvp_head)

	var mvp_card: PanelContainer = PanelContainer.new()
	mvp_card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(true, Color("#FFFBEB"), Color("#F59E0B")))
	arv.add_child(mvp_card)

	var mvp_hbox: HBoxContainer = HBoxContainer.new()
	mvp_hbox.add_theme_constant_override("separation", 8)
	mvp_card.add_child(mvp_hbox)

	_aw_mvp_portrait = SdPortrait.new(34.0)
	mvp_hbox.add_child(_aw_mvp_portrait)

	_aw_mvp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aw_mvp_lbl.add_theme_font_override("font", _font_bold)
	_aw_mvp_lbl.add_theme_font_size_override("font_size", 9)
	_aw_mvp_lbl.add_theme_color_override("font_color", Color("#0F172A"))
	mvp_hbox.add_child(_aw_mvp_lbl)

	_aw_best7_grid.columns = 2
	_aw_best7_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_aw_best7_grid.add_theme_constant_override("h_separation", 4)
	_aw_best7_grid.add_theme_constant_override("v_separation", 3)
	arv.add_child(_aw_best7_grid)

	_aw_review_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aw_review_lbl.add_theme_font_override("font", _font_reg)
	_aw_review_lbl.add_theme_font_size_override("font_size", 8)
	_aw_review_lbl.add_theme_color_override("font_color", Color("#334155"))
	arv.add_child(_aw_review_lbl)

	# 3) 하단 액션 바 (y: 314..352)
	var bot_row: HBoxContainer = HBoxContainer.new()
	bot_row.position = Vector2(90, 314)
	bot_row.size = Vector2(460, 38)
	bot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_row.add_theme_constant_override("separation", 10)
	stage.add_child(bot_row)

	_btn_play_po.text = "플레이오프 경기 직접 출전 ▶"
	InputHandler.ensure_touch_target(_btn_play_po, 210.0, 34.0)
	_btn_play_po.add_theme_font_override("font", _font_bold)
	_btn_play_po.add_theme_font_size_override("font_size", 10)
	ThemePreset.apply_button_theme(_btn_play_po, preset, true, true, false)
	_btn_play_po.pressed.connect(_on_play_playoff_match)
	bot_row.add_child(_btn_play_po)

	_btn_sim_po.text = "빠른 포스트시즌 결과"
	InputHandler.ensure_touch_target(_btn_sim_po, 180.0, 34.0)
	_btn_sim_po.add_theme_font_override("font", _font_bold)
	_btn_sim_po.add_theme_font_size_override("font_size", 10)
	ThemePreset.apply_button_theme(_btn_sim_po, preset, false)
	_btn_sim_po.pressed.connect(_on_sim_remaining_playoffs)
	bot_row.add_child(_btn_sim_po)

	_btn_offseason.text = "비시즌 드래프트 & 이적시장 진입 ▶"
	InputHandler.ensure_touch_target(_btn_offseason, 300.0, 34.0)
	_btn_offseason.add_theme_font_override("font", _font_bold)
	_btn_offseason.add_theme_font_size_override("font_size", 11)
	ThemePreset.apply_button_theme(_btn_offseason, preset, true, true, false)
	_btn_offseason.pressed.connect(_on_enter_offseason)
	bot_row.add_child(_btn_offseason)

	_confetti = _GoldConfetti.new()
	_confetti.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_confetti)

	stage.add_child(_detail_modal)
	_unlock_modal.unlocked.connect(func() -> void: _proceed_to_offseason())
	stage.add_child(_unlock_modal)


func _refresh_view() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var season_num: int = int(meta.get("season", 1))
	var phase: String = str(meta.get("phase", "regular"))
	var league: Dictionary = state.get("league_state", {}) as Dictionary
	var po: Dictionary = league.get("playoffs", {}) as Dictionary

	if phase == "playoff":
		po = sim.advance_playoff_ai_until_player_or_done(state)
		phase = str(meta.get("phase", "playoff"))

	var is_season_end: bool = (phase == "season_end") or bool(po.get("finished", false))
	_playoff_panel.visible = not is_season_end
	_awards_panel.visible = is_season_end
	_btn_play_po.visible = not is_season_end
	_btn_sim_po.visible = not is_season_end
	_btn_offseason.visible = is_season_end

	if not is_season_end:
		_render_playoff_mode(state, sim, season_num, po)
	else:
		if (league.get("season_awards", {}) as Dictionary).is_empty():
			sim.finalize_season_awards(state)
		_render_season_end_mode(state, sim, season_num)


func _render_playoff_mode(state: Dictionary, sim: SeasonSimulator, season_num: int, po: Dictionary) -> void:
	var active_m: Dictionary = sim.get_active_playoff_player_match(state)
	_banner_lbl.text = "SEASON %d 포스트시즌 — 챔피언결정전 브래킷" % season_num
	_sub_banner_lbl.text = "다음 경기: %s" % str(active_m.get("round_label", "포스트시즌 진행"))
	_btn_play_po.disabled = active_m.is_empty()

	for c in _po_cards_vbox.get_children():
		c.queue_free()
	for rk in ["semi", "po", "final"]:
		var r: Dictionary = po.get(rk, {}) as Dictionary
		if r.is_empty():
			continue
		var hid: String = str(r.get("home_id", ""))
		var aid: String = str(r.get("away_id", ""))
		var done: bool = bool(r.get("done", false))
		var is_active_player: bool = (not done) and (hid == "home" or aid == "home") and aid != ""
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(is_active_player, Color("#EFF6FF") if is_active_player else Color("#F8FAFC"), Color("#0284C7") if is_active_player else Color("#E2E8F0")))
		_po_cards_vbox.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 2)
		card.add_child(cv)

		var lbl1: Label = Label.new()
		lbl1.text = str(r.get("round_label", rk))
		lbl1.add_theme_font_override("font", _font_bold)
		lbl1.add_theme_font_size_override("font_size", 8)
		lbl1.add_theme_color_override("font_color", Color("#0284C7") if is_active_player else Color("#64748B"))
		cv.add_child(lbl1)

		var hn: String = _club_name(state, hid) if hid != "" else "대기"
		var an: String = _club_name(state, aid) if aid != "" else "하위 라운드 승자"
		var score_txt: String = ("%d : %d  (승자: %s)" % [int(r.get("home_sets", 0)), int(r.get("away_sets", 0)), _club_name(state, str(r.get("winner_id", "")))]) if done else ("VS (출전 대기)" if is_active_player else "대기 중")
		var row_c: HBoxContainer = HBoxContainer.new()
		row_c.add_theme_constant_override("separation", 5)
		cv.add_child(row_c)
		if hid != "":
			var hl_em: ClubEmblem = ClubEmblem.new(16.0)
			hl_em.configure_from_state(state, hid, hn)
			row_c.add_child(hl_em)
		var lbl2: Label = Label.new()
		lbl2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl2.text = "%s  vs  %s   —   %s" % [hn, an, score_txt]
		lbl2.add_theme_font_override("font", _font_bold)
		lbl2.add_theme_font_size_override("font_size", 9)
		lbl2.add_theme_color_override("font_color", Color("#0F172A"))
		row_c.add_child(lbl2)
		if aid != "":
			var al_em: ClubEmblem = ClubEmblem.new(16.0)
			al_em.configure_from_state(state, aid, an)
			row_c.add_child(al_em)

	_fill_standings_vbox(state, _po_standings_vbox)


func _render_season_end_mode(state: Dictionary, _sim: SeasonSimulator, season_num: int) -> void:
	var league: Dictionary = state.get("league_state", {}) as Dictionary
	var aw: Dictionary = league.get("season_awards", {}) as Dictionary
	var champ_name: String = str(aw.get("champion_name", "우승팀"))
	var won_champ: bool = bool(aw.get("player_won_championship", false))
	_banner_lbl.text = "🏆 SEASON %d 결산 — CHAMPION: %s" % [season_num, champ_name]
	_sub_banner_lbl.text = "구단 최종 정규 %d위 (%d승 %d패) %s" % [
		int(aw.get("player_rank", 1)),
		int(aw.get("player_wins", 0)),
		int(aw.get("player_losses", 0)),
		"· 통합 우승 달성!" if won_champ else ""
	]
	if won_champ and _confetti != null:
		_confetti.start_confetti()

	for c in _aw_left_vbox.get_children():
		c.queue_free()

	var g_title: Label = Label.new()
	g_title.text = "구단주 목표 & 시즌 최종 순위"
	g_title.add_theme_font_override("font", _font_bold)
	g_title.add_theme_font_size_override("font_size", 9)
	g_title.add_theme_color_override("font_color", Color("#0284C7"))
	_aw_left_vbox.add_child(g_title)

	var goal: Dictionary = aw.get("goal", {}) as Dictionary
	var goal_ok: bool = bool(aw.get("goal_achieved", false))
	var g_card: PanelContainer = PanelContainer.new()
	g_card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(false, Color("#F0FDF4") if goal_ok else Color("#FEF2F2"), Color("#16A34A") if goal_ok else Color("#DC2626")))
	_aw_left_vbox.add_child(g_card)

	var g_lbl: Label = Label.new()
	g_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g_lbl.text = "목표: %s\n결과: %s" % [
		str(goal.get("label", "포스트시즌 진출")),
		"달성 성공! (+%d만 원, 신뢰도 +10)" % int(aw.get("bonus_awarded", 0)) if goal_ok else "목표 미달 (신뢰도 -5)"
	]
	g_lbl.add_theme_font_override("font", _font_bold)
	g_lbl.add_theme_font_size_override("font_size", 8)
	g_lbl.add_theme_color_override("font_color", Color("#15803D") if goal_ok else Color("#B91C1C"))
	g_card.add_child(g_lbl)

	var st_box: VBoxContainer = VBoxContainer.new()
	st_box.add_theme_constant_override("separation", 2)
	_aw_left_vbox.add_child(st_box)
	_fill_standings_vbox(state, st_box)

	var mvp: Dictionary = aw.get("mvp", {}) as Dictionary
	var m_pd: Dictionary = mvp.get("player_data", {}) as Dictionary
	if _aw_mvp_portrait != null and not m_pd.is_empty():
		_aw_mvp_portrait.configure_player(m_pd, str(mvp.get("club_id", "")) != "home", "idle")
	_aw_mvp_lbl.text = "👑 시즌 통합 MVP — [%s] %s (%s)\nOVR %d | 누적 %d득점 · 블록 %d · 서브 %d" % [
		str(mvp.get("pos", "OH")),
		str(mvp.get("name", "-")),
		str(mvp.get("club_name", "")),
		int(mvp.get("ovr", 75)),
		int(mvp.get("pts", 0)),
		int(mvp.get("blk", 0)),
		int(mvp.get("srv_ace", 0))
	]

	for c in _aw_best7_grid.get_children():
		c.queue_free()
	var best7: Array = aw.get("best7", []) as Array
	for b_var in best7:
		var b: Dictionary = b_var as Dictionary
		var bc: PanelContainer = PanelContainer.new()
		bc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var is_mine: bool = (str(b.get("club_id", "")) == "home")
		var b_sb: StyleBoxFlat = ThemePreset.make_subcard_style(is_mine, Color("#EFF6FF") if is_mine else Color("#F8FAFC"), Color("#38BDF8") if is_mine else Color("#E2E8F0"))
		b_sb.content_margin_left = 4.0
		b_sb.content_margin_right = 4.0
		b_sb.content_margin_top = 2.0
		b_sb.content_margin_bottom = 2.0
		bc.add_theme_stylebox_override("panel", b_sb)
		_aw_best7_grid.add_child(bc)

		var bh: HBoxContainer = HBoxContainer.new()
		bh.add_theme_constant_override("separation", 4)
		bc.add_child(bh)

		var bp: SdPortrait = SdPortrait.new(24.0)
		var b_pd: Dictionary = b.get("player_data", {}) as Dictionary
		var b_away: bool = (str(b.get("club_id", "")) != "home")
		if not b_pd.is_empty():
			bp.configure_player(b_pd, b_away, "idle")
			bp.portrait_clicked.connect(func(d: Dictionary) -> void: _detail_modal.open_player(d, b_away))
		bh.add_child(bp)

		var bl: Label = Label.new()
		bl.text = "[%s] %s\n%s (OVR %d)" % [str(b.get("pos", "OH")), str(b.get("name", "-")), str(b.get("club_name", "")), int(b.get("ovr", 70))]
		bl.clip_text = true
		bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bl.add_theme_font_override("font", _font_reg)
		bl.add_theme_font_size_override("font_size", 8)
		bl.add_theme_color_override("font_color", Color("#0F172A"))
		bh.add_child(bl)

	var special: Dictionary = NewsService.generate_season_special_issue(state)
	var hof: Array = (state.get("narrative_and_analytics", {}) as Dictionary).get("hall_of_fame", []) as Array
	_aw_review_lbl.text = "📰 %s (명예의 전당 %d시즌)" % [str(special.get("headline", "%s 시즌%d 우승" % [champ_name, season_num])), hof.size()]


func _fill_standings_vbox(state: Dictionary, target_vbox: VBoxContainer) -> void:
	ThemePreset.clear_children(target_vbox)
	var standings: Array = (state.get("league_state", {}) as Dictionary).get("standings", []) as Array
	for idx in range(standings.size()):
		var r: Dictionary = standings[idx] as Dictionary
		var cid: String = str(r.get("club_id", ""))
		var is_home: bool = (cid == "home")
		var rh: HBoxContainer = HBoxContainer.new()
		rh.add_theme_constant_override("separation", 4)
		target_vbox.add_child(rh)

		var em: ClubEmblem = ClubEmblem.new(14.0)
		em.configure_from_state(state, cid, str(r.get("name", "")))
		rh.add_child(em)

		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.clip_text = true
		lbl.text = "%d위  %s  (%d승 %d패 · %d점)" % [
			idx + 1,
			str(r.get("name", "")),
			int(r.get("wins", 0)),
			int(r.get("losses", 0)),
			int(r.get("points", 0))
		]
		lbl.add_theme_font_override("font", ThemePreset.create_stat_font(is_home))
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", Color("#0284C7") if is_home else Color("#1E293B"))
		rh.add_child(lbl)


func _club_name(state: Dictionary, cid: String) -> String:
	if cid == "home":
		return str((state.get("club_status", {}) as Dictionary).get("club_name", "홈 구단"))
	var ai_clubs: Dictionary = (state.get("league_state", {}) as Dictionary).get("ai_clubs", {}) as Dictionary
	return str((ai_clubs.get(cid, {}) as Dictionary).get("name", cid))


func _on_play_playoff_match() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	gs.call("advance_ux_step", 11)
	get_tree().change_scene_to_file("res://ui/Views/MatchView.tscn")


func _on_sim_remaining_playoffs() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var sim: SeasonSimulator = gs.get("simulator") as SeasonSimulator
	sim.resolve_remaining_playoffs(state)
	gs.call("save_current")
	_refresh_view()


func _on_enter_offseason() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	var cur_season: int = int(meta.get("season", 1))
	var pm: Object = get_node_or_null("/root/PurchaseManager")
	if pm != null and not bool(pm.call("can_advance_to_season", cur_season + 1)):
		_unlock_modal.open()
		return
	_proceed_to_offseason()


func _proceed_to_offseason() -> void:
	var gs: Object = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var state: Dictionary = gs.get("current_state") as Dictionary
	var meta: Dictionary = state.get("save_meta", {}) as Dictionary
	meta["phase"] = "offseason"
	state["save_meta"] = meta
	gs.set("market_initial_tab", "draft")
	gs.call("save_current")
	get_tree().change_scene_to_file("res://ui/Views/MarketView.tscn")


class _GoldConfetti extends Control:
	var _pieces: Array[Dictionary] = []
	var _active: bool = false

	func start_confetti() -> void:
		_pieces.clear()
		var cols: Array[Color] = [Color("#FACC15"), Color("#38BDF8"), Color("#EA580C"), Color("#10B981"), Color("#FFFFFF")]
		for i in range(44):
			_pieces.append({
				"pos": Vector2(randf_range(16.0, 624.0), randf_range(-40.0, 20.0)),
				"vel": Vector2(randf_range(-20.0, 20.0), randf_range(36.0, 72.0)),
				"phase": randf_range(0.0, TAU),
				"s": 3.0 if (i % 2 == 0) else 2.0,
				"color": cols[i % cols.size()]
			})
		_active = true
		queue_redraw()

	func _process(delta: float) -> void:
		if not _active:
			return
		var any: bool = false
		for p_var in _pieces:
			var p: Dictionary = p_var as Dictionary
			var pos: Vector2 = p["pos"] as Vector2
			if pos.y < 370.0:
				var ph: float = float(p["phase"]) + delta * 5.0
				p["phase"] = ph
				var vel: Vector2 = p["vel"] as Vector2
				pos += Vector2(vel.x + sin(ph) * 16.0, vel.y) * delta
				p["pos"] = pos
				any = true
		if not any:
			_active = false
		queue_redraw()

	func _draw() -> void:
		if not _active:
			return
		for p_var in _pieces:
			var p: Dictionary = p_var as Dictionary
			var pos: Vector2 = p["pos"] as Vector2
			if pos.y < -6.0 or pos.y > 365.0:
				continue
			var s: float = float(p["s"])
			draw_rect(Rect2(roundf(pos.x), roundf(pos.y), s, s), p["color"] as Color)
