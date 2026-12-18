class_name GuideModal
extends PanelContainer

## 온보딩 & 빠른 감독 가이드 모달 ([?] 버튼으로 언제든 열람)

signal closed()

const GUIDE_TABS: Array[Dictionary] = [
	{
		"key": "loop",
		"label": "1. 주간 루프",
		"title": "한 주(라운드) 진행 흐름",
		"bullets": [
			"• [주간 준비] 허브에서 주간 스포츠 신문과 순위표·다음 상대 전력을 확인합니다.",
			"• [전력 분석실] 상대 약점 히트맵(공격/리시브 코스)을 읽고 맞춤 훈련으로 이번 경기 버프를 고릅니다.",
			"• [라커룸 · 출전] 주전 6인 + 리베로 로테이션을 점검한 뒤 [경기 출전]을 누릅니다.",
			"• [경기 종료 · 정산] 수당/주급 정산과 경기 후 리포트를 확인하면 다음 주차로 진행됩니다."
		],
		"tip": "TIP · 훈련 버프는 해당 주차 1경기에만 적용되므로 상대 주력 공격 코스에 맞춰 선택하세요!"
	},
	{
		"key": "match",
		"label": "2. 경기 & 전술",
		"title": "실전 경기 전술 & 교체 규칙",
		"bullets": [
			"• 배구는 세트당 교체 한도 6회가 적용됩니다(리베로는 MB와 수시 교대, 한도 미차감).",
			"• [더블 스위치] 세터와 아포짓 2명을 동시 교대해 전위 공격력을 극대화하는 승부수입니다.",
			"• [작전타임] 상대 연속 득점으로 선수단 흔들림(Shake) 게이지가 오르면 즉시 끊어주는 것이 좋습니다.",
			"• 코트 위 SD 선수를 터치하면 실시간 득점·체력·스탯 인스펙터를 확인할 수 있습니다."
		],
		"tip": "TIP · 18점 이후 지친 주전 대신 체력 88+ 벤치 선수를 교체 투입하면 +5% 탄력 보너스를 얻습니다!"
	},
	{
		"key": "roster",
		"label": "3. 로스터 & 2군",
		"title": "1군 · 2군 육성 및 이적시장 운영",
		"bullets": [
			"• [이적시장 > 1군·2군 관리]에서 컨디션이 떨어지거나 성장시킬 선수를 1군↔2군으로 콜업/강등합니다.",
			"• 잠재력 S급 유망주는 초반 능력치가 낮지만 시즌을 거듭할수록 가파르게 성장합니다.",
			"• 경기 출전이 가능한 1군 건강 선수가 7명 미만일 때는 방출이나 2군 강등이 자동 보호됩니다.",
			"• 비시즌에는 [신인 드래프트] 역순 지명과 코치진 재계약으로 다음 시즌을 준비하세요."
		],
		"tip": "TIP · 2군에 내려보낸 유망주도 매주 경험치 30%로 성장하며 주급 부담을 크게 줄여줍니다!"
	},
	{
		"key": "goals",
		"label": "4. 신문 & 우승 목표",
		"title": "플레이오프 · 스포츠 신문 · 구단주 목표",
		"bullets": [
			"• 정규시즌 14라운드(2바퀴 풀리그) 종료 후 상위 4개 구단이 스텝래더 플레이오프를 치릅니다.",
			"• [RALLY SPORTS DAILY] 인터뷰 및 기자회견 코멘트 선택은 구단주 신뢰도·선수단 체력에 직접 반영됩니다.",
			"• 시즌 결산에서는 챔피언·시즌 MVP·베스트 7·구단주 목표 달성 여부가 [명예의 전당]에 영구 기록됩니다.",
			"• 자금이 바닥나면 구단주 긴급 지원이 발동되지만 신뢰도가 크게 하락하고 1주간 FA 영입이 제한됩니다."
		],
		"tip": "TIP · 구단주 목표를 달성하면 보너스 자금이 지급되어 비시즌 S급 FA 영입 실탄이 됩니다!"
	}
]

var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var _active_idx: int = 0
var _tab_btns: Array[Button] = []
var _sec_title_lbl: Label = Label.new()
var _bullets_vbox: VBoxContainer = VBoxContainer.new()
var _tip_lbl: Label = Label.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -222.0
	offset_right = 222.0
	offset_top = -130.0
	offset_bottom = 130.0
	visible = false
	z_index = 69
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

	var hl: Label = Label.new()
	hl.text = "감독 빠른 가이드"
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemePreset.apply_font_token(hl, "heading", 12)
	hl.add_theme_color_override("font_color", Color("#FFFFFF"))
	hdr_r.add_child(hl)

	var close_btn: Button = Button.new()
	close_btn.text = "닫기 [X]"
	InputHandler.ensure_touch_target(close_btn, 60.0, 22.0)
	close_btn.add_theme_font_size_override("font_size", 8)
	ThemePreset.apply_header_button_theme(close_btn, preset, false)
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

	var tab_r: HBoxContainer = HBoxContainer.new()
	tab_r.add_theme_constant_override("separation", 4)
	root_v.add_child(tab_r)

	for i in range(GUIDE_TABS.size()):
		var t: Dictionary = GUIDE_TABS[i]
		var tb: Button = Button.new()
		tb.text = str(t["label"])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		InputHandler.ensure_touch_target(tb, 94.0, 24.0)
		tb.add_theme_font_size_override("font_size", 8)
		var idx_pick: int = i
		tb.pressed.connect(func() -> void:
			var snd: Object = get_node_or_null("/root/SoundManager")
			if snd != null:
				snd.call("play_click")
			_active_idx = idx_pick
			_render_tab()
		)
		tab_r.add_child(tb)
		_tab_btns.append(tb)

	var body_card: PanelContainer = PanelContainer.new()
	body_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_card.add_theme_stylebox_override("panel", ThemePreset.make_subcard_style(false, Color("#FFFFFF"), Color("#CBD5E1")))
	root_v.add_child(body_card)

	var bv: VBoxContainer = VBoxContainer.new()
	bv.add_theme_constant_override("separation", 6)
	body_card.add_child(bv)

	ThemePreset.apply_font_token(_sec_title_lbl, "heading", 10)
	_sec_title_lbl.add_theme_color_override("font_color", Color("#0284C7"))
	bv.add_child(_sec_title_lbl)

	_bullets_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bullets_vbox.add_theme_constant_override("separation", 5)
	bv.add_child(_bullets_vbox)

	var tip_bar: PanelContainer = PanelContainer.new()
	tip_bar.add_theme_stylebox_override("panel", ThemePreset.make_dark_hud_style(Color("#0F1D33"), Color("#F59E0B"), 4))
	root_v.add_child(tip_bar)
	ThemePreset.apply_font_token(_tip_lbl, "section", 8)
	_tip_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
	tip_bar.add_child(_tip_lbl)


func open(start_idx: int = 0) -> void:
	_active_idx = clampi(start_idx, 0, GUIDE_TABS.size() - 1)
	_render_tab()
	visible = true


func close() -> void:
	visible = false
	closed.emit()


func _render_tab() -> void:
	for i in range(_tab_btns.size()):
		ThemePreset.apply_segment_button_theme(_tab_btns[i], preset, i == _active_idx, Color("#0284C7"), false)
	ThemePreset.clear_children(_bullets_vbox)

	var t: Dictionary = GUIDE_TABS[_active_idx]
	_sec_title_lbl.text = str(t.get("title", ""))
	_tip_lbl.text = str(t.get("tip", ""))
	for b_var in (t.get("bullets", []) as Array):
		var lbl: Label = Label.new()
		lbl.text = str(b_var)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemePreset.apply_font_token(lbl, "body", 9)
		lbl.add_theme_color_override("font_color", Color("#1E293B"))
		_bullets_vbox.add_child(lbl)
