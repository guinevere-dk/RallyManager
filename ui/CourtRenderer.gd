class_name CourtRenderer
extends Node2D

## _draw() 기반 프로시저럴 도트 코트, 1.5등신 SD 캐릭터, 배구공 바운드, 4종 픽셀 상태 아이콘,
## 후위 세터 전위 침투(Penetration) 및 듀얼 채널 말풍선 렌더러

signal choreography_beat(beat_type: String, team: String, winner_team: String)
signal rally_visual_finished()

const COURT_TOP_Y: float = 96.0
const COURT_BOT_Y: float = 248.0
const TOP_HALF_W: float = 204.0
const BOT_HALF_W: float = 254.0
const CENTER_X: float = 320.0

# 홈 팀 6개 코트 슬롯(인덱스 0..5 = 1번..6번 자리) 정규화 좌표
const HOME_SLOT_COORDS: Array[Vector2] = [
	Vector2(-0.76, 0.80), # 1번: 우측 후위(서브)
	Vector2(-0.24, 0.80), # 2번: 우측 전위
	Vector2(-0.22, 0.50), # 3번: 중앙 전위
	Vector2(-0.24, 0.20), # 4번: 좌측 전위
	Vector2(-0.76, 0.20), # 5번: 좌측 후위
	Vector2(-0.78, 0.50)  # 6번: 중앙 후위
]

const SKIN_TONES: Array[Color] = [
	Color("#FDE0C6"), # 0: 맑은 페어 피부톤
	Color("#F4C49B"), # 1: 내추럴 웜 피부톤
	Color("#D49363"), # 2: 구릿빛 태닝 피부톤
	Color("#9A6038")  # 3: 딥 브론즈 피부톤 (눈동자 #1E1624 시인성 확보)
]

const DUNGREED_OUTLINE: Color = Color("#1E1624")
const BALD_MANNEQUIN_SHEET_PATH: String = "res://assets/sprites/bald_mannequin_sheet_48px.png"
const HAIR_PIECES_SHEET_PATH: String = "res://assets/sprites/hair_pieces_sheet_48px.png"
const MANNEQUIN_FRAME_COUNT: int = 4
const HAIR_PIECE_FRAME_COUNT: int = 14
const MODULAR_BASE_SCALE: float = 0.5 # 48px 셀 -> 24px (도트 규칙 옵션 A: 정확한 2:1 정수 다운샘플)

const EXTERNAL_SPRITE_SHEET_PATH: String = "res://assets/sprites/crisp_ready_sheet_48px.png"
const SPRITE_FRAME_COUNT: int = 4
const SPRITE_BASE_SCALE: float = 0.58 # 48px -> 27.84px (640x360 코트 기준 26~28px)

static var _modular_checked: bool = false
static var _mannequin_base_img: Image = null
static var _hair_base_img: Image = null
static var _tinted_body_cache: Dictionary = {}
static var _tinted_hair_cache: Dictionary = {}
static var _resolved_visual_cache: Dictionary = {}

static var _sprite_sheet_checked: bool = false
static var _sprite_sheet_tex: Texture2D = null

const HAIR_TONES: Array[Color] = [
	Color("#1F2430"), # 0: 제트 블랙 (자연)
	Color("#343B4A"), # 1: 소프트 차콜 블랙 (자연)
	Color("#4B3022"), # 2: 딥 에스프레소 브라운 (자연)
	Color("#6E432A"), # 3: 웜 체스트넛 브라운 (자연)
	Color("#8D603E"), # 4: 밀크티 애쉬 브라운 (자연)
	Color("#AD7B48"), # 5: 허니 카라멜 브라운 (자연)
	Color("#C9973E"), # 6: 골든 블론드 (팀 포인트)
	Color("#B6552D"), # 7: 코퍼 오번 (팀 포인트)
	Color("#4A6587"), # 8: 스틸 애쉬 네이비 (팀 포인트)
	Color("#803C54")  # 9: 와인 버건디 (팀 포인트)
]
const WOMEN_HAIR_POOL: Array[int] = [3, 6, 7, 8, 9, 10, 11, 12, 13, 2, 4]
const MEN_HAIR_POOL: Array[int] = [0, 1, 2, 13, 10, 4, 5, 3, 11, 7]
const NATURAL_HAIR_COLOR_POOL: Array[int] = [0, 1, 2, 3, 4, 5]
const ACCENT_HAIR_COLOR_POOL: Array[int] = [6, 7, 8, 9]
const HAIR_COLOR_POOL: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]

var engine: MatchEngine = null
var preset: Dictionary = ThemePreset.get_preset("hybrid_final")
var font_regular: Font = ThemePreset.create_korean_font(false)
var font_bold: Font = ThemePreset.create_korean_font(true)

var playback_speed: float = 1.0
var selected_player_id: String = ""

const COVER_CLAMP_PX: float = 24.0
const BLOCKER_SLOT_OFFSET_Y_PX: float = 18.0
const FACING_DEADZONE_PX: float = 12.0
const RESET_WALK_DURATION_SEC: float = 0.60
const SERVE_ZONE_OFFSET_PX: float = 28.0
const SERVE_ARRIVAL_EPS_PX: float = 6.0
const SERVE_WAIT_TIMEOUT_SEC: float = 1.20
const SERVE_WALK_SPEED_PX: float = 220.0
const ARRIVAL_DECEL_PX: float = 18.0
const SPEED_WALK_PX: float = 105.0
const SPEED_COVER_PX: float = 135.0
const SPEED_CHASE_PX: float = 195.0
const SPEED_BLOCK_PX: float = 175.0
const SPEED_RESET_PX: float = 130.0

var _anim_time: float = 0.0
var _player_jumps: Dictionary = {}
var _player_poses: Dictionary = {}
var _player_motion: Dictionary = {}
var _player_norm_pos: Dictionary = {}
var _player_facing: Dictionary = {}
var _player_dig_slides: Dictionary = {}
var _penetration_pid: String = ""
var _penetration_timer: float = 0.0
var _penetration_progress: float = 0.0

# Phase 3: 리시브 담당 1인 선행 배정 / 블로킹 슬롯 락 / 랠리 종료 RESET_WALK
var _assigned_serve_receiver_pid: String = ""
var _anticipated_mover: Dictionary = {}
var _locked_blocker_plan: Dictionary = {}
var _locked_blocker_beat_key: String = ""
var _reset_walk_active: bool = false
var _reset_walk_timer: float = 0.0
var _serve_ready_waiting: bool = false
var _serve_ready_wait_timer: float = 0.0
var _serve_ready_pid: String = ""
var _serve_ready_team: String = ""
var _serve_zone_pos: Vector2 = Vector2.ZERO
var _serve_zone_norm: Vector2 = Vector2.ZERO
var _beat_seq: int = 0

var _rally_queue: Array[Dictionary] = []
var _active_beat: Dictionary = {}
var _choreography_active: bool = false
var _beat_timer: float = 0.0
var _beat_duration: float = 0.45
var _beat_launch_delay: float = 0.0
var _beat_launched: bool = true
var _beat_prejump_triggered: bool = false
var _beat_mid_triggered: bool = false
var _beat_pending_callout: Dictionary = {}
var _beat_pending_sfx: String = ""
var _beat_pending_sfx_team: String = ""
var _ball_start_norm: Vector2 = Vector2(-0.4, 0.5)
var _ball_target_norm: Vector2 = Vector2(0.4, 0.5)

var _ball_start: Vector2 = Vector2(200.0, 172.0)
var _ball_target: Vector2 = Vector2(440.0, 168.0)
var _ball_start_z: float = 12.0
var _ball_end_z: float = 12.0
var _ball_t: float = 0.5
var _ball_speed: float = 1.15
var _ball_peak: float = 52.0
var _ball_active: bool = true
var _ball_fast: bool = false

var _bounce_active: bool = false
var _bounce_t: float = 0.0
var _bounce_start: Vector2 = Vector2.ZERO
var _bounce_target: Vector2 = Vector2.ZERO
var _bounce_peak: float = 14.0
var _bounce_stage: int = 0
var _bounce_dir: Vector2 = Vector2.ZERO
var _last_was_rcv_err: bool = false
var _active_set_spot_norm: Vector2 = Vector2(-0.14, 0.68)

var _dig_fx_pos: Vector2 = Vector2.ZERO
var _dig_fx_timer: float = 0.0
var _dig_fx_max: float = 0.6
var _serve_routine: Dictionary = {}

var _impact_pos: Vector2 = Vector2.ZERO
var _impact_timer: float = 0.0
var _impact_text: String = ""

var _callouts: Dictionary = {
	"home": {},
	"away": {}
}

var _last_drawn_players: Array[Dictionary] = []
var _nameplate_items: Array[Dictionary] = []
var _showcase_frozen: bool = false
var _showcase_use_norm: bool = false

var _ref_signal_team: String = ""
var _ref_signal_timer: float = 0.0
var _coach_pose: String = "idle"
var _coach_pose_timer: float = 0.0
var _coach_callout_text: String = ""
var _coach_callout_timer: float = 0.0
var _away_coach_pose: String = "idle"
var _away_coach_pose_timer: float = 0.0
var _away_coach_callout_text: String = ""
var _away_coach_callout_timer: float = 0.0
var _home_coach_x: float = 54.0
var _home_coach_target_x: float = 54.0
var _home_coach_dir: float = 1.0
var _home_coach_pace_timer: float = 1.8
var _coach_auto_shout_timer: float = 4.2
var _away_coach_x: float = 586.0
var _away_coach_target_x: float = 586.0
var _away_coach_dir: float = -1.0
var _away_coach_pace_timer: float = 2.2

var _celebration_team: String = ""
var _celebration_timer: float = 0.0
var _celebration_lines: Dictionary = {}
var _loser_callout: Dictionary = {}

var _timeout_active: bool = false
var _timeout_anim_time: float = 0.0
var _timeout_bubble_timer: float = 0.0
var _timeout_bubble_step: int = 0
var _timeout_req_team: String = "home"
var _timeout_req_name: String = ""
var _timeout_req_color: Color = Color("#22B8CF")
var _timeout_home_pids: Array[String] = []
var _timeout_away_pids: Array[String] = []
var _timeout_huddle_pos: Dictionary = {}
var _timeout_away_huddle_pos: Dictionary = {}
var _timeout_gather_pos: Dictionary = {}
var _timeout_gather_speed: Dictionary = {}
var _timeout_home_coach_cur: Vector2 = Vector2(54.0, 276.0)
var _timeout_away_coach_cur: Vector2 = Vector2(586.0, 276.0)
var _timeout_home_coach_spd: float = 120.0
var _timeout_away_coach_spd: float = 120.0
var _timeout_moppers: Array[Dictionary] = []

var _placed_nameplates: Array[Rect2] = []
static var _ad_banner_checked: bool = false
static var _ad_banner_textures: Array = []

var _shake_timer: float = 0.0
var _shake_duration: float = 0.15
var _shake_intensity: float = 3.2

var _hitstop_timer: float = 0.0
var _particles: Array[Dictionary] = []
var _cutin_timer: float = 0.0
var _cutin_duration: float = 0.95
var _cutin_title: String = ""
var _cutin_sub: String = ""
var _cutin_color: Color = Color("#06B6D4")
var _cutin_player: Dictionary = {}
var _cutin_away: bool = false
var _opening_hold_timer: float = 0.0
var _opening_whistle_delay: float = 0.0
var _opening_whistle_played: bool = false
var _broadcast_font: Font = ThemePreset.create_broadcast_font()
var _disp_home_score: int = 0
var _disp_away_score: int = 0
var _disp_home_sets: int = 0
var _disp_away_sets: int = 0
var _disp_set_num: int = 1
var _rally_hit_count: int = 0
var _score_flash_team: String = ""
var _score_flash_timer: float = 0.0


func sync_scoreboard(h_sc: int, a_sc: int, h_sets: int, a_sets: int, set_n: int) -> void:
	_disp_home_score = h_sc
	_disp_away_score = a_sc
	_disp_home_sets = h_sets
	_disp_away_sets = a_sets
	_disp_set_num = set_n
	queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func apply_theme(p_preset: Dictionary) -> void:
	preset = p_preset
	queue_redraw()


func set_playback_speed(spd: float) -> void:
	playback_speed = spd


func set_selected_player(pid: String) -> void:
	selected_player_id = pid
	queue_redraw()


func trigger_court_shake(duration: float = 0.15, intensity: float = 3.2) -> void:
	if _showcase_frozen:
		return
	_shake_duration = maxf(0.05, duration)
	_shake_timer = _shake_duration
	_shake_intensity = intensity
	queue_redraw()


func trigger_hitstop(duration: float = 0.07) -> void:
	if _showcase_frozen:
		return
	_hitstop_timer = maxf(_hitstop_timer, duration)


func trigger_coach_callout(text: String, pose: String = "shout", duration: float = 1.6) -> void:
	if _showcase_frozen:
		return
	_coach_callout_text = text
	_coach_callout_timer = maxf(0.4, duration)
	_coach_pose = pose
	_coach_pose_timer = maxf(0.4, duration)
	queue_redraw()


func set_timeout_mode(
	active: bool,
	requesting_team: String = "home",
	club_name: String = "",
	team_color: Color = Color("#22B8CF")
) -> void:
	_timeout_active = active
	if active:
		_timeout_anim_time = 0.0
		_timeout_bubble_timer = 0.0
		_timeout_bubble_step = 0
		_timeout_req_team = "away" if requesting_team == "away" else "home"
		_timeout_req_name = club_name
		_timeout_req_color = team_color
		_timeout_home_pids.clear()
		_timeout_away_pids.clear()
		_timeout_huddle_pos.clear()
		_timeout_away_huddle_pos.clear()
		_timeout_gather_pos.clear()
		_timeout_gather_speed.clear()
		_timeout_home_coach_cur = Vector2(_home_coach_x, 276.0)
		_timeout_away_coach_cur = Vector2(_away_coach_x, 276.0)
		var h_coach_goal: Vector2 = Vector2(98.0, 258.0)
		var a_coach_goal: Vector2 = Vector2(542.0, 258.0)
		_timeout_home_coach_spd = maxf(60.0, _timeout_home_coach_cur.distance_to(h_coach_goal) / 0.72)
		_timeout_away_coach_spd = maxf(60.0, _timeout_away_coach_cur.distance_to(a_coach_goal) / 0.72)

		var home_angles: Array[float] = [-2.55, -2.05, -1.55, -1.05, -0.55, -0.18]
		var rx: float = 62.0
		var ry: float = 50.0
		if engine != null:
			var h_court: Array[String] = engine.home_rot.get_active_court_ids(engine.players_db, engine.serving_team == "home")
			var h_center: Vector2 = Vector2(98.0, 252.0)
			for i in range(mini(6, h_court.size())):
				var pid: String = h_court[i]
				_timeout_home_pids.append(pid)
				var ang: float = home_angles[i % home_angles.size()]
				var tgt: Vector2 = Vector2(
					clampf(h_center.x + cos(ang) * rx, 36.0, 178.0),
					clampf(h_center.y + sin(ang) * ry, 188.0, 246.0)
				)
				_timeout_huddle_pos[pid] = tgt
				var cur_p: Vector2 = tgt if _showcase_frozen else _get_slot_screen_pos("home", i, pid)
				_timeout_gather_pos[pid] = cur_p
				_timeout_gather_speed[pid] = clampf(cur_p.distance_to(tgt) / 0.80, 110.0, 520.0)

			var a_court: Array[String] = engine.away_rot.get_active_court_ids(engine.players_db, engine.serving_team == "away")
			var a_center: Vector2 = Vector2(542.0, 252.0)
			for j in range(mini(6, a_court.size())):
				var apid: String = a_court[j]
				_timeout_away_pids.append(apid)
				var h_ang: float = home_angles[j % home_angles.size()]
				var mir_x: float = h_center.x + cos(h_ang) * rx
				var a_tgt: Vector2 = Vector2(
					clampf(640.0 - mir_x, 462.0, 604.0),
					clampf(a_center.y + sin(h_ang) * ry, 188.0, 246.0)
				)
				_timeout_away_huddle_pos[apid] = a_tgt
				var a_cur_p: Vector2 = a_tgt if _showcase_frozen else _get_slot_screen_pos("away", j, apid)
				_timeout_gather_pos[apid] = a_cur_p
				_timeout_gather_speed[apid] = clampf(a_cur_p.distance_to(a_tgt) / 0.80, 110.0, 520.0)

		if _showcase_frozen:
			_timeout_home_coach_cur = h_coach_goal
			_timeout_away_coach_cur = a_coach_goal

		_timeout_moppers = [
			{"id": "mop1", "x": 248.0, "base_y": 140.0, "x_min": 218.0, "x_max": 312.0, "speed": 1.7, "phase": 0.2, "dir": 1.0, "shirt": Color("#0D9488"), "hair": 0, "hair_col": Color("#1E2430")},
			{"id": "mop2", "x": 292.0, "base_y": 214.0, "x_min": 236.0, "x_max": 318.0, "speed": 2.0, "phase": 1.8, "dir": -1.0, "shirt": Color("#0284C7"), "hair": 2, "hair_col": Color("#5C3622")}
		]
	else:
		# 복귀 시 RESET_WALK가 허들 위치에서 코트 제자리로 걸어가도록 현재 좌표를 보존
		for pid in _timeout_gather_pos.keys():
			_player_norm_pos[pid] = _screen_to_court_norm(_timeout_gather_pos[pid] as Vector2)
		_timeout_home_pids.clear()
		_timeout_away_pids.clear()
		_timeout_huddle_pos.clear()
		_timeout_away_huddle_pos.clear()
		_timeout_gather_pos.clear()
		_timeout_gather_speed.clear()
		_timeout_moppers.clear()
	queue_redraw()


func snap_timeout_huddle() -> void:
	if not _timeout_active:
		return
	for pid in _timeout_home_pids:
		if _timeout_huddle_pos.has(pid):
			var pt: Vector2 = _timeout_huddle_pos[pid] as Vector2
			_timeout_gather_pos[pid] = pt
			_player_norm_pos[pid] = _screen_to_court_norm(pt)
	for apid in _timeout_away_pids:
		if _timeout_away_huddle_pos.has(apid):
			var apt: Vector2 = _timeout_away_huddle_pos[apid] as Vector2
			_timeout_gather_pos[apid] = apt
			_player_norm_pos[apid] = _screen_to_court_norm(apt)
	_timeout_home_coach_cur = Vector2(98.0, 258.0)
	_timeout_away_coach_cur = Vector2(542.0, 258.0)
	queue_redraw()


func setup_timeout_showcase(step_time: float = 0.85) -> void:
	_showcase_frozen = true
	_showcase_use_norm = false
	set_timeout_mode(true)
	_update_timeout_visuals(step_time)
	queue_redraw()


func setup_celebration_showcase(winner_team: String = "home", reason: String = "강스파이크 득점!!") -> void:
	_showcase_frozen = true
	_showcase_use_norm = true
	_timeout_active = false
	_choreography_active = false
	_anim_time = 0.72
	_player_jumps.clear()
	_player_poses.clear()
	_callouts.clear()
	_ref_signal_team = winner_team
	_ref_signal_timer = 1.35
	_coach_pose = "cheer" if winner_team == "home" else "frustrated"
	_coach_pose_timer = 1.25
	_coach_callout_text = "잘했어! 그대로 몰아붙여!" if winner_team == "home" else "괜찮아! 리시브부터 다시!"
	_coach_callout_timer = 1.4
	_start_point_celebration(winner_team, reason)
	if engine != null:
		var h_court: Array[String] = engine.home_rot.get_active_court_ids(engine.players_db, engine.serving_team == "home")
		var a_court: Array[String] = engine.away_rot.get_active_court_ids(engine.players_db, engine.serving_team == "away")
		var w_court: Array[String] = h_court if winner_team == "home" else a_court
		var cx: float = -0.48 if winner_team == "home" else 0.48
		for i in range(mini(6, w_court.size())):
			var pid: String = w_court[i]
			var ang: float = (TAU / 6.0) * float(i) + 0.35
			_player_norm_pos[pid] = Vector2(cx + cos(ang) * 0.22, 0.50 + sin(ang) * 0.27)
			_player_poses[pid] = "block" if (i % 2 == 0) else "idle"
			_player_jumps[pid] = 5.5 if (i % 2 == 0) else 2.5
	_ball_target = _court_point(0.65 if winner_team == "home" else -0.65, 0.52)
	_ball_start = _ball_target
	_ball_t = 1.0
	_ball_active = false
	_bounce_active = false
	_impact_pos = _ball_target
	_impact_timer = 0.45
	queue_redraw()


func _update_timeout_visuals(delta: float) -> void:
	_timeout_anim_time += delta
	_timeout_bubble_timer += delta
	if _timeout_bubble_timer >= 1.85:
		_timeout_bubble_timer = 0.0
		_timeout_bubble_step = (_timeout_bubble_step + 1) % 3
	if not _showcase_frozen:
		for pid in _timeout_home_pids:
			if _timeout_huddle_pos.has(pid):
				var tgt_h: Vector2 = _timeout_huddle_pos[pid] as Vector2
				var cur_h: Vector2 = _timeout_gather_pos.get(pid, tgt_h) as Vector2
				var spd_h: float = float(_timeout_gather_speed.get(pid, 240.0))
				var nxt_h: Vector2 = cur_h.move_toward(tgt_h, spd_h * delta)
				_timeout_gather_pos[pid] = nxt_h
				_player_norm_pos[pid] = _screen_to_court_norm(nxt_h)
		for apid in _timeout_away_pids:
			if _timeout_away_huddle_pos.has(apid):
				var tgt_a: Vector2 = _timeout_away_huddle_pos[apid] as Vector2
				var cur_a: Vector2 = _timeout_gather_pos.get(apid, tgt_a) as Vector2
				var spd_a: float = float(_timeout_gather_speed.get(apid, 240.0))
				var nxt_a: Vector2 = cur_a.move_toward(tgt_a, spd_a * delta)
				_timeout_gather_pos[apid] = nxt_a
				_player_norm_pos[apid] = _screen_to_court_norm(nxt_a)
		_timeout_home_coach_cur = _timeout_home_coach_cur.move_toward(Vector2(98.0, 258.0), _timeout_home_coach_spd * delta)
		_timeout_away_coach_cur = _timeout_away_coach_cur.move_toward(Vector2(542.0, 258.0), _timeout_away_coach_spd * delta)
	for mp_var in _timeout_moppers:
		var mp: Dictionary = mp_var as Dictionary
		var spd: float = float(mp.get("speed", 1.7))
		var ph: float = float(mp.get("phase", 0.0))
		var xmin: float = float(mp.get("x_min", 190.0))
		var xmax: float = float(mp.get("x_max", 310.0))
		var s_val: float = sin(_timeout_anim_time * spd + ph)
		var u: float = 0.5 + 0.5 * s_val
		var prev_x: float = float(mp.get("x", xmin))
		var nx: float = lerpf(xmin, xmax, u)
		mp["x"] = nx
		mp["dir"] = 1.0 if (nx - prev_x) >= 0.0 else -1.0


func _start_point_celebration(winner_team: String, reason: String) -> void:
	_celebration_team = winner_team
	_celebration_timer = 1.02
	_celebration_lines.clear()
	_loser_callout.clear()
	if playback_speed >= 2.9 or engine == null:
		return
	var w_court: Array[String] = engine.home_rot.get_active_court_ids(engine.players_db, engine.serving_team == "home") if winner_team == "home" else engine.away_rot.get_active_court_ids(engine.players_db, engine.serving_team == "away")
	var l_team: String = "away" if winner_team == "home" else "home"
	var l_court: Array[String] = engine.home_rot.get_active_court_ids(engine.players_db, engine.serving_team == "home") if l_team == "home" else engine.away_rot.get_active_court_ids(engine.players_db, engine.serving_team == "away")
	var pool: Array[String] = ["나이스 킬!!", "토스 완벽했어!", "한 점 더 가자!!"]
	if reason.find("블로킹") != -1:
		pool = ["나이스 블로킹!!", "철벽 수비!!", "완벽히 막았어!"]
	elif reason.find("서브 에이스") != -1:
		pool = ["서브 에이스!!", "코스 미쳤다!", "흐름 탔다!!"]
	elif reason.find("범실") != -1 or reason.find("아웃") != -1:
		pool = ["집중력 좋아!", "우리 흐름이야!", "하나씩 차분히!"]
	var indices: Array[int] = [3, 0, 2]
	var delays: Array[float] = [0.0, 0.14, 0.28]
	for k in range(mini(indices.size(), w_court.size())):
		var idx: int = indices[k]
		if idx < w_court.size():
			_celebration_lines[w_court[idx]] = {
				"text": pool[k % pool.size()],
				"delay": delays[k]
			}
	if not l_court.is_empty():
		var l_idx: int = 5 if l_court.size() > 5 else 0
		_loser_callout = {
			"pid": l_court[l_idx],
			"team": l_team,
			"text": "괜찮아, 다음 거!",
			"delay": 0.18
		}


func _trigger_periodic_coach_order() -> void:
	if engine == null or _coach_callout_timer > 0.0:
		return
	var msg: String = "커버 바짝 붙어! 놓치지 마!"
	var h_court: Array[String] = engine.home_rot.get_active_court_ids(engine.players_db, engine.serving_team == "home")
	var low_stam: bool = false
	for pid in h_court:
		var p: Dictionary = engine.players_db.get(pid, {}) as Dictionary
		if float(p.get("stamina", 100.0)) < 48.0:
			low_stam = true
			break
	if low_stam:
		msg = "체력 떨어졌어! 2단 연결 침착하게!"
	elif engine.away_streak >= 2:
		msg = "흐름 끊자! 리시브 자세 낮춰!"
	elif engine.home_score >= engine.away_score + 3:
		msg = "좋아! 이 템포 그대로 밀어붙여!"
	else:
		var tac: Dictionary = engine.tactics
		var s_mode: String = str(tac.get("serve", "auto"))
		var a_mode: String = str(tac.get("attack", "auto"))
		var b_mode: String = str(tac.get("block", "auto"))
		var candidates: Array[String] = []
		if s_mode == "power":
			candidates.append("강서브로 상대 리시브 라인 흔들어!")
		elif s_mode == "target":
			candidates.append("리시버 빈틈 노려서 목적타 서브!")
		if a_mode == "straight":
			candidates.append("블록 옆 비었어! 스트레이트 노려!")
		elif a_mode == "cross":
			candidates.append("각도 깊게! 크로스 코스 공략!")
		if b_mode == "commit":
			candidates.append("상대 속공 먼저 따라붙어!")
		elif b_mode == "delay":
			candidates.append("공 끝까지 보고 리딩 블로킹!")
		if candidates.is_empty():
			candidates = [
				"블로커 손끝 보고 침착하게 처리해!",
				"세터! 토스 높게 띄워줘!",
				"커버 바짝 붙어! 수비 집중!"
			]
		msg = candidates[randi() % candidates.size()]
	trigger_coach_callout(msg, "shout", 1.9)


func is_cutin_active() -> bool:
	return _cutin_timer > 0.0 and _cutin_title != ""


func trigger_cutin(
	title: String,
	subtitle: String = "",
	accent: Color = Color("#06B6D4"),
	duration: float = 0.95,
	player_data: Dictionary = {},
	is_away: bool = false
) -> void:
	if _showcase_frozen:
		return
	_cutin_title = title
	_cutin_sub = subtitle
	_cutin_color = accent
	_cutin_duration = maxf(0.25, duration)
	_cutin_timer = _cutin_duration
	_cutin_player = player_data.duplicate(true) if not player_data.is_empty() else {}
	_cutin_away = is_away
	queue_redraw()


## 코트 엔드라인 바깥 전용 서브 존 절대 좌표 (외곽 ±28px 강제 고정)
func get_serve_zone_pos(team: String) -> Vector2:
	var slot1_norm: Vector2 = _get_base_slot_norm(team, 0)
	var ny: float = clampf(slot1_norm.y, 0.18, 0.82)
	var endline_pt: Vector2 = _court_point(-1.0 if team == "home" else 1.0, ny)
	var off_x: float = -SERVE_ZONE_OFFSET_PX if team == "home" else SERVE_ZONE_OFFSET_PX
	return Vector2(endline_pt.x + off_x, endline_pt.y)


func get_serve_zone_norm(team: String) -> Vector2:
	return _screen_to_court_norm(get_serve_zone_pos(team))


func is_serve_ready_waiting() -> bool:
	return _serve_ready_waiting


func _get_current_server_pid() -> String:
	if engine == null:
		return ""
	if _choreography_active and str(_active_beat.get("type", "")) == "serve":
		var b_act: String = str(_active_beat.get("actor", ""))
		if b_act != "":
			return b_act
	var srv_team: String = engine.serving_team
	var court: Array[String] = (
		engine.home_rot.get_active_court_ids(engine.players_db, true)
		if srv_team == "home"
		else engine.away_rot.get_active_court_ids(engine.players_db, true)
	)
	return court[0] if not court.is_empty() else ""


func reset_positions_for_new_set() -> void:
	_player_norm_pos.clear()
	if engine == null:
		return
	var h_court: Array[String] = engine.home_rot.get_active_court_ids(engine.players_db, engine.serving_team == "home")
	var a_court: Array[String] = engine.away_rot.get_active_court_ids(engine.players_db, engine.serving_team == "away")
	for i in range(mini(6, h_court.size())):
		var hpid: String = h_court[i]
		if engine.serving_team == "home" and i == 0:
			_player_norm_pos[hpid] = get_serve_zone_norm("home")
		else:
			_player_norm_pos[hpid] = _get_base_slot_norm("home", i)
	for j in range(mini(6, a_court.size())):
		var apid: String = a_court[j]
		if engine.serving_team == "away" and j == 0:
			_player_norm_pos[apid] = get_serve_zone_norm("away")
		else:
			_player_norm_pos[apid] = _get_base_slot_norm("away", j)


func start_reset_walk(duration: float = RESET_WALK_DURATION_SEC) -> void:
	_reset_walk_active = true
	_reset_walk_timer = maxf(0.15, duration)
	_celebration_team = ""
	_celebration_timer = 0.0
	_serve_ready_waiting = false
	_serve_ready_wait_timer = 0.0
	queue_redraw()


func start_opening_ready_beat(duration: float = 1.2, set_num: int = 1, subtitle: String = "", play_whistle_sfx: bool = true) -> void:
	if _showcase_frozen:
		return
	_opening_hold_timer = maxf(0.4, duration)
	_opening_whistle_delay = 0.18
	_opening_whistle_played = not play_whistle_sfx
	_serve_ready_waiting = false
	_serve_ready_wait_timer = 0.0
	_serve_ready_pid = ""
	_serve_ready_team = ""
	_serve_zone_pos = Vector2.ZERO
	_serve_zone_norm = Vector2.ZERO
	reset_positions_for_new_set()
	_ball_active = false
	_bounce_active = false
	_ref_signal_team = engine.serving_team if engine != null else "home"
	_ref_signal_timer = minf(1.05, _opening_hold_timer)
	var banner_sub: String = subtitle if subtitle != "" else ("제 %d세트 경기 시작!" % set_num)
	trigger_cutin("SET %d · MATCH START!" % set_num, banner_sub, Color("#38BDF8"), minf(1.12, _opening_hold_timer))
	queue_redraw()


func _start_player_jump_motion(pid: String, peak_h: float, target_pose: String, p_pos: Vector2) -> void:
	if pid == "":
		return
	# 이미 체공 중(예비/점프/정점/하강)인 선수를 0으로 스냅 리셋해 깜빡이는 버그 차단
	if _player_motion.has(pid):
		var cur_m: Dictionary = _player_motion[pid] as Dictionary
		var cur_ph: String = str(cur_m.get("phase", ""))
		if cur_ph in ["anticipation", "arc", "jump", "hold", "fall"]:
			cur_m["peak"] = maxf(float(cur_m.get("peak", peak_h)), peak_h)
			if target_pose != "":
				cur_m["pose"] = target_pose
			cur_m["pos"] = p_pos
			_player_motion[pid] = cur_m
			return
	_player_motion[pid] = {
		"phase": "anticipation",
		"timer": 0.06,
		"duration": 0.06,
		"peak": peak_h,
		"pose": target_pose,
		"pos": p_pos
	}
	_player_poses[pid] = "receive"
	_player_jumps[pid] = 0.0


func spawn_burst(origin: Vector2, col: Color, count: int = 12) -> void:
	if _showcase_frozen:
		return
	for i in range(count):
		var ang: float = (TAU / float(maxi(1, count))) * float(i) + randf_range(-0.25, 0.25)
		var spd: float = randf_range(38.0, 96.0)
		var life: float = randf_range(0.24, 0.44)
		_particles.append({
			"pos": origin,
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd * 0.72 - 18.0),
			"life": life,
			"max_life": life,
			"size": 3.0 if (i % 3 == 0) else 2.0,
			"color": col if (i % 2 == 0) else Color("#FFFFFF")
		})


func spawn_dust(origin: Vector2, count: int = 5) -> void:
	if _showcase_frozen:
		return
	for i in range(count):
		var vx: float = randf_range(-24.0, 24.0)
		var vy: float = randf_range(-16.0, -4.0)
		var life: float = randf_range(0.22, 0.36)
		_particles.append({
			"pos": origin + Vector2(randf_range(-6.0, 6.0), 0.0),
			"vel": Vector2(vx, vy),
			"life": life,
			"max_life": life,
			"size": 2.0,
			"color": Color("#FFF7EDCC")
		})


func bind_engine(p_engine: MatchEngine) -> void:
	engine = p_engine
	if engine == null:
		return
	if not engine.callout_emitted.is_connected(_on_callout_emitted):
		engine.callout_emitted.connect(_on_callout_emitted)
	if not engine.rally_scored.is_connected(_on_rally_scored):
		engine.rally_scored.connect(_on_rally_scored)
	if engine.has_signal("rally_choreography_ready") and not engine.rally_choreography_ready.is_connected(_on_rally_choreography_ready):
		engine.rally_choreography_ready.connect(_on_rally_choreography_ready)
	if engine.has_signal("ai_tactical_event") and not engine.ai_tactical_event.is_connected(_on_ai_tactical_event):
		engine.ai_tactical_event.connect(_on_ai_tactical_event)
	_player_norm_pos.clear()
	_player_facing.clear()
	_player_motion.clear()
	_player_jumps.clear()
	_player_poses.clear()
	_rally_queue.clear()
	_active_beat = {}
	_choreography_active = false
	_assigned_serve_receiver_pid = ""
	_anticipated_mover.clear()
	_locked_blocker_plan.clear()
	_locked_blocker_beat_key = ""
	_reset_walk_active = false
	_reset_walk_timer = 0.0
	_serve_ready_waiting = false
	_serve_ready_wait_timer = 0.0
	_serve_ready_pid = ""
	_serve_ready_team = ""
	_serve_zone_pos = Vector2.ZERO
	_serve_zone_norm = Vector2.ZERO
	_celebration_team = ""
	_celebration_timer = 0.0
	_celebration_lines.clear()
	_loser_callout.clear()
	_timeout_active = false
	_timeout_home_pids.clear()
	_timeout_away_pids.clear()
	_timeout_huddle_pos.clear()
	_timeout_away_huddle_pos.clear()
	_timeout_gather_pos.clear()
	_timeout_gather_speed.clear()
	_timeout_moppers.clear()
	_opening_hold_timer = 0.0
	_opening_whistle_delay = 0.0
	_opening_whistle_played = false
	sync_scoreboard(engine.home_score, engine.away_score, engine.home_sets, engine.away_sets, engine.set_num)
	queue_redraw()


func is_choreography_busy() -> bool:
	return _choreography_active or _reset_walk_active or not _rally_queue.is_empty() or _opening_hold_timer > 0.0


func flush_choreography() -> void:
	_rally_queue.clear()
	_active_beat = {}
	_serve_routine = {}
	_beat_timer = 0.0
	_opening_hold_timer = 0.0
	_opening_whistle_delay = 0.0
	_opening_whistle_played = true
	_assigned_serve_receiver_pid = ""
	_anticipated_mover.clear()
	_locked_blocker_plan.clear()
	_locked_blocker_beat_key = ""
	var was_busy: bool = _choreography_active or _reset_walk_active
	_choreography_active = false
	_reset_walk_active = false
	_reset_walk_timer = 0.0
	_serve_ready_waiting = false
	_serve_ready_wait_timer = 0.0
	_serve_ready_pid = ""
	_serve_ready_team = ""
	if was_busy:
		rally_visual_finished.emit()
	queue_redraw()


func get_player_at_point(screen_pos: Vector2) -> Dictionary:
	var best_item: Dictionary = {}
	var best_dist: float = 20.0
	for item in _last_drawn_players:
		var p_vec: Vector2 = item["pos"] as Vector2
		var hit_center: Vector2 = p_vec + Vector2(0.0, -11.0)
		var d: float = hit_center.distance_to(screen_pos)
		if d < best_dist:
			best_dist = d
			best_item = {
				"pid": str(item["pid"]),
				"team": str(item["team"]),
				"pos": p_vec
			}
	return best_item


func _process(delta: float) -> void:
	if _showcase_frozen:
		return
	if _timeout_active:
		_update_timeout_visuals(delta)
		queue_redraw()
		return
	if playback_speed <= 0.0:
		return

	if _score_flash_timer > 0.0:
		_score_flash_timer = maxf(0.0, _score_flash_timer - delta)
		if _score_flash_timer <= 0.0:
			_score_flash_team = ""

	if _celebration_timer > 0.0:
		_celebration_timer = maxf(0.0, _celebration_timer - delta)
		if _celebration_timer <= 0.0:
			_celebration_team = ""
			_celebration_lines.clear()
			_loser_callout.clear()

	# 홈/원정 감독 터치라인 좌우 순찰 및 자발적 전술 지시
	_home_coach_pace_timer -= delta
	if _home_coach_pace_timer <= 0.0:
		_home_coach_pace_timer = randf_range(1.6, 2.8)
		_home_coach_target_x = randf_range(34.0, 128.0)
	var h_dx: float = _home_coach_target_x - _home_coach_x
	if absf(h_dx) > 1.5:
		var step_h: float = signf(h_dx) * minf(absf(h_dx), 36.0 * delta)
		_home_coach_x += step_h
	# 정면 응시: 사이드라인 감독도 옆걸음 이동 중 코트(네트) 쪽 시선 유지
	_home_coach_dir = 1.0

	_away_coach_pace_timer -= delta
	if _away_coach_pace_timer <= 0.0:
		_away_coach_pace_timer = randf_range(1.8, 3.0)
		_away_coach_target_x = randf_range(512.0, 606.0)
	var a_dx: float = _away_coach_target_x - _away_coach_x
	if absf(a_dx) > 1.5:
		var step_a: float = signf(a_dx) * minf(absf(a_dx), 34.0 * delta)
		_away_coach_x += step_a
	_away_coach_dir = -1.0

	_coach_auto_shout_timer -= delta
	if _coach_auto_shout_timer <= 0.0:
		_coach_auto_shout_timer = randf_range(5.0, 7.5)
		_trigger_periodic_coach_order()

	if _ref_signal_timer > 0.0:
		_ref_signal_timer = maxf(0.0, _ref_signal_timer - delta)
		if _ref_signal_timer <= 0.0:
			_ref_signal_team = ""

	if _coach_pose_timer > 0.0:
		_coach_pose_timer = maxf(0.0, _coach_pose_timer - delta)
		if _coach_pose_timer <= 0.0:
			_coach_pose = "idle"

	if _coach_callout_timer > 0.0:
		_coach_callout_timer = maxf(0.0, _coach_callout_timer - delta)
		if _coach_callout_timer <= 0.0:
			_coach_callout_text = ""

	if _away_coach_pose_timer > 0.0:
		_away_coach_pose_timer = maxf(0.0, _away_coach_pose_timer - delta)
		if _away_coach_pose_timer <= 0.0:
			_away_coach_pose = "idle"

	if _away_coach_callout_timer > 0.0:
		_away_coach_callout_timer = maxf(0.0, _away_coach_callout_timer - delta)
		if _away_coach_callout_timer <= 0.0:
			_away_coach_callout_text = ""

	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)

	if _cutin_timer > 0.0:
		_cutin_timer = maxf(0.0, _cutin_timer - delta)

	if _opening_hold_timer > 0.0:
		var hold_step: float = delta * (1.0 if playback_speed <= 1.0 else minf(1.35, playback_speed * 0.55))
		_opening_hold_timer = maxf(0.0, _opening_hold_timer - hold_step)
		if not _opening_whistle_played:
			_opening_whistle_delay -= delta
			if _opening_whistle_delay <= 0.0:
				_opening_whistle_played = true
				var snd_o: Object = get_node_or_null("/root/SoundManager")
				if snd_o != null and snd_o.has_method("play_whistle"):
					snd_o.call("play_whistle")

	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
		for hk in _callouts.keys():
			var hs: Dictionary = _callouts[hk] as Dictionary
			if not hs.is_empty():
				var hl: float = float(hs.get("timer", 0.0)) - delta
				if hl <= 0.0:
					_callouts[hk] = {}
				else:
					hs["timer"] = hl
		queue_redraw()
		return

	_anim_time += delta

	var next_particles: Array[Dictionary] = []
	for pt_var in _particles:
		var pt: Dictionary = pt_var as Dictionary
		var lf: float = float(pt.get("life", 0.0)) - delta
		if lf > 0.0:
			var vel: Vector2 = (pt["vel"] as Vector2) + Vector2(0.0, 120.0 * delta)
			pt["vel"] = vel
			pt["pos"] = (pt["pos"] as Vector2) + vel * delta
			pt["life"] = lf
			next_particles.append(pt)
	_particles = next_particles

	var mot_dt: float = delta * (maxf(1.0, playback_speed) if _choreography_active and playback_speed > 0.0 else 1.0)
	var done_motion: Array[String] = []
	for pid_var in _player_motion.keys():
		var pid: String = str(pid_var)
		var m: Dictionary = _player_motion[pid] as Dictionary
		var ph: String = str(m.get("phase", "land"))
		var mt: float = float(m.get("timer", 0.0)) - mot_dt
		var dur: float = maxf(0.01, float(m.get("duration", 0.1)))
		var pk: float = float(m.get("peak", 12.0))
		var t_pose: String = str(m.get("pose", "spike"))
		var m_pos: Vector2 = m.get("pos", Vector2.ZERO) as Vector2
		if ph == "anticipation":
			_player_poses[pid] = "receive"
			_player_jumps[pid] = 0.0
			if mt <= 0.0:
				m["phase"] = "arc"
				m["duration"] = 0.46
				m["timer"] = 0.46
				_player_poses[pid] = t_pose
				spawn_dust(m_pos, 4)
			else:
				m["timer"] = mt
		elif ph == "arc" or ph == "jump" or ph == "hold" or ph == "fall":
			# 순수 포물선 점프 높이 (VisualPivot 오프셋 전용, 바닥 좌표·그림자 불변)
			var u: float = clampf(1.0 - (mt / dur), 0.0, 1.0)
			var arc_h: float = 4.0 * u * (1.0 - u) * pk
			_player_jumps[pid] = maxf(0.0, arc_h)
			_player_poses[pid] = t_pose
			if mt <= 0.0:
				m["phase"] = "land"
				m["duration"] = 0.08
				m["timer"] = 0.08
				_player_jumps[pid] = 0.0
				_player_poses[pid] = "receive"
				spawn_dust(m_pos, 3)
			else:
				m["timer"] = mt
		else:
			_player_jumps[pid] = 0.0
			_player_poses[pid] = "receive"
			if mt <= 0.0:
				done_motion.append(pid)
			else:
				m["timer"] = mt
	for pid_done in done_motion:
		_player_motion.erase(pid_done)
		_player_jumps.erase(pid_done)
		_player_poses.erase(pid_done)

	for pid_var in _player_jumps.keys():
		var pid: String = str(pid_var)
		if _player_motion.has(pid):
			continue
		var jv: float = float(_player_jumps[pid]) - delta * 46.0
		if jv <= 0.0:
			_player_jumps.erase(pid)
			_player_poses.erase(pid)
		else:
			_player_jumps[pid] = jv

	if _penetration_timer > 0.0:
		_penetration_timer -= delta
		_penetration_progress = minf(1.0, _penetration_progress + delta * 4.5)
	else:
		_penetration_progress = maxf(0.0, _penetration_progress - delta * 4.0)
		if _penetration_progress <= 0.0:
			_penetration_pid = ""

	if _serve_ready_waiting:
		_update_all_player_targets(delta)
		_serve_ready_wait_timer += delta
		var srv_cur_pt: Vector2 = _find_player_screen_pos(_serve_ready_team, _serve_ready_pid)
		var arrived: bool = srv_cur_pt.distance_to(_serve_zone_pos) < SERVE_ARRIVAL_EPS_PX
		var timed_out: bool = _serve_ready_wait_timer >= SERVE_WAIT_TIMEOUT_SEC
		if arrived or timed_out:
			if not arrived and _serve_ready_pid != "":
				_player_norm_pos[_serve_ready_pid] = _serve_zone_norm
			_serve_ready_waiting = false
			_serve_ready_wait_timer = 0.0
			_start_serve_routine_after_arrival(_serve_ready_pid, _serve_ready_team, _active_beat)
		queue_redraw()
		return

	if _ball_active:
		if _choreography_active and not _active_beat.is_empty() and _beat_duration > 0.01:
			var elapsed_beat: float = maxf(0.0, _beat_duration - _beat_timer)
			if not _beat_launched:
				if elapsed_beat >= _beat_launch_delay:
					_trigger_beat_launch()
				else:
					_ball_t = 0.0
			if _beat_launched:
				var flight_dur: float = maxf(0.05, _beat_duration - _beat_launch_delay)
				_ball_t = clampf((elapsed_beat - _beat_launch_delay) / flight_dur, 0.0, 1.0)
				if str(_active_beat.get("type", "")) == "set" and not _beat_prejump_triggered and _beat_timer <= 0.26:
					_trigger_set_prejump()
				elif str(_active_beat.get("type", "")) == "spike" and (str(_active_beat.get("outcome", "")) == "blocked" or str(_active_beat.get("outcome", "")) == "block_covered") and _ball_t >= 0.35 and not _beat_mid_triggered:
					_beat_mid_triggered = true
					var atk_team: String = str(_active_beat.get("team", "home"))
					var blocker_id: String = str(_active_beat.get("lead_blocker", ""))
					var def_team: String = str(_active_beat.get("target_team", "away"))
					var is_covered: bool = (str(_active_beat.get("outcome", "")) == "block_covered")
					var blk_foot: Vector2 = _find_player_screen_pos(def_team, blocker_id) if blocker_id != "" else _court_point(0.075 if def_team == "away" else -0.075, 0.5)
					var blk_contact: Dictionary = _player_ball_contact(def_team, blocker_id, blk_foot, "block")
					_ball_start = blk_contact["ground"] as Vector2
					_ball_start_z = float(blk_contact["z"])
					if is_covered:
						var cov_pid: String = str(_active_beat.get("cover_actor", ""))
						var cov_norm: Vector2 = _get_player_norm_or_base(atk_team, cov_pid) if cov_pid != "" else Vector2(-0.42 if atk_team == "home" else 0.42, 0.50)
						_ball_target_norm = Vector2(clampf(cov_norm.x, -0.78, -0.26) if atk_team == "home" else clampf(cov_norm.x, 0.26, 0.78), clampf(cov_norm.y, 0.16, 0.84))
						var cov_c: Dictionary = _player_ball_contact(atk_team, cov_pid, _court_point(_ball_target_norm.x, _ball_target_norm.y), "dig")
						_ball_target = cov_c["ground"] as Vector2
						_ball_end_z = float(cov_c["z"])
						_ball_peak = 16.0
						_ball_fast = false
						_impact_pos = _ball_start
						_impact_timer = 0.45
						_impact_text = "COVER!"
						spawn_burst(_ball_start + Vector2(0.0, -_ball_start_z), Color("#38BDF8"), 10)
					else:
						_ball_target_norm = Vector2(-0.28 if atk_team == "home" else 0.28, clampf(_ball_start_norm.y + randf_range(-0.12, 0.12), 0.2, 0.8))
						_ball_target = _court_point(_ball_target_norm.x, _ball_target_norm.y)
						_ball_end_z = 0.0
						_ball_peak = 8.0
						_ball_fast = true
						trigger_court_shake(0.15, 3.6)
						trigger_hitstop(0.07)
						spawn_burst(_ball_start + Vector2(0.0, -_ball_start_z), Color("#EF4444") if def_team == "away" else Color("#06B6D4"), 14)
					choreography_beat.emit("block", def_team, "")
		else:
			_ball_t = minf(1.0, _ball_t + delta * _ball_speed * maxf(1.0, playback_speed * 0.7))
			if _ball_t >= 1.0:
				_ball_active = false

	if _dig_fx_timer > 0.0:
		_dig_fx_timer = maxf(0.0, _dig_fx_timer - mot_dt)

	if not _serve_routine.is_empty():
		var r_timer: float = float(_serve_routine.get("timer", 0.0)) - mot_dt
		_serve_routine["timer"] = r_timer
		if r_timer <= 0.0 and not bool(_serve_routine.get("jump_started", false)):
			_serve_routine["jump_started"] = true
			_start_player_jump_motion(str(_serve_routine.get("pid", "")), 9.0, "spike", _serve_routine.get("pt", Vector2.ZERO) as Vector2)
		if r_timer <= -0.30:
			_serve_routine = {}

	if _choreography_active:
		var spd_step: float = delta * maxf(1.0, playback_speed)
		_beat_timer -= spd_step
		if _beat_timer <= 0.0:
			_advance_next_beat()
	elif _reset_walk_active:
		var walk_step: float = delta * (1.0 if playback_speed <= 1.0 else minf(2.0, playback_speed * 0.72))
		_reset_walk_timer -= walk_step
		if _reset_walk_timer <= 0.0:
			_reset_walk_active = false
			_reset_walk_timer = 0.0
			rally_visual_finished.emit()

	var done_slides: Array[String] = []
	for spid_var in _player_dig_slides.keys():
		var spid: String = str(spid_var)
		var sl: Dictionary = _player_dig_slides[spid] as Dictionary
		var rem_t: float = float(sl.get("timer", 0.0)) - mot_dt
		if rem_t <= 0.0:
			done_slides.append(spid)
		else:
			sl["timer"] = rem_t
			var dust_cd: float = float(sl.get("dust_cd", 0.0)) - mot_dt
			if dust_cd <= 0.0:
				sl["dust_cd"] = 0.09
				var s_team: String = str(sl.get("team", "home"))
				spawn_dust(_find_player_screen_pos(s_team, spid), 2)
			else:
				sl["dust_cd"] = dust_cd
	for spid_done in done_slides:
		_player_dig_slides.erase(spid_done)

	_update_all_player_targets(delta)

	if _bounce_active:
		var b_spd: float = 3.2 if _bounce_stage <= 1 else 4.2
		_bounce_t = minf(1.0, _bounce_t + delta * b_spd)
		if _bounce_t >= 1.0:
			if _bounce_stage == 1:
				_bounce_stage = 2
				_bounce_t = 0.0
				_bounce_start = _bounce_target
				_bounce_target = _bounce_start + _bounce_dir * 16.0
				_bounce_peak = maxf(4.5, _bounce_peak * 0.42)
				spawn_dust(_bounce_start, 2)
			else:
				_bounce_active = false
				_bounce_stage = 0

	if _impact_timer > 0.0:
		_impact_timer = maxf(0.0, _impact_timer - delta)

	for ch_var in _callouts.keys():
		var ch_key: String = str(ch_var)
		var slot: Dictionary = _callouts[ch_key] as Dictionary
		if not slot.is_empty():
			var t_left: float = float(slot.get("timer", 0.0)) - delta
			if t_left <= 0.0:
				_callouts[ch_key] = {}
			else:
				slot["timer"] = t_left

	queue_redraw()


## 하이라이트 프리뷰/스크린샷용 결정론적 랠리 프레임 세팅
func setup_showcase_freeze_frame(show_all_statuses: bool = false) -> void:
	_showcase_frozen = true
	_showcase_use_norm = false
	_timeout_active = false
	_celebration_team = ""
	_celebration_timer = 0.0
	_celebration_lines.clear()
	_loser_callout.clear()
	_anim_time = 0.65
	_player_jumps.clear()
	_player_poses.clear()

	if engine != null:
		if show_all_statuses:
			# 단신 세터(a1)가 전위에 올라온 로테이션을 맞춰 블록 약점(🛡️💔)도 함께 표시
			for _r in range(6):
				var cur_a: Array[String] = engine.away_rot.get_active_court_ids(engine.players_db, false)
				if cur_a.size() >= 4 and (cur_a[1] == "a1" or cur_a[2] == "a1" or cur_a[3] == "a1"):
					break
				engine.away_rot.rotate_clockwise()

		var h_court: Array[String] = engine.home_rot.get_active_court_ids(engine.players_db, engine.serving_team == "home")
		var a_court: Array[String] = engine.away_rot.get_active_court_ids(engine.players_db, engine.serving_team == "away")
		if h_court.size() >= 6 and a_court.size() >= 6:
			_player_jumps[h_court[3]] = 14.0
			_player_poses[h_court[3]] = "spike"
			_penetration_pid = h_court[0]
			_penetration_timer = 1.0
			_penetration_progress = 1.0
			_player_poses[h_court[0]] = "set"
			_player_poses[h_court[5]] = "receive"

			_player_jumps[a_court[2]] = 11.0
			_player_poses[a_court[2]] = "block"
			_player_jumps[a_court[1]] = 9.0
			_player_poses[a_court[1]] = "block"

			if show_all_statuses:
				if engine.players_db.has(h_court[4]):
					(engine.players_db[h_court[4]] as Dictionary)["stamina"] = 34.0
				if engine.players_db.has(a_court[4]):
					(engine.players_db[a_court[4]] as Dictionary)["shake_gauge"] = 82
				engine.tactics["serve"] = "target"

			_ball_start = _court_point(-0.24, 0.22)
			_ball_target = _court_point(0.62, 0.72)
			_ball_start_z = 32.0
			_ball_end_z = 4.0
			_ball_t = 0.44
			_ball_peak = 42.0
			_ball_active = true
			_bounce_active = false
			_impact_pos = _court_point(0.62, 0.72)
			_impact_timer = 0.45
			_impact_text = ""

			_callouts["home"] = {
				"player_id": h_court[0],
				"text": "작전 불발 → 2단 연결!",
				"style": "warn",
				"timer": 1.2,
				"max_time": 1.2
			}
			_callouts["away"] = {
				"player_id": a_court[2],
				"text": "2인 블로킹 마크!",
				"style": "good",
				"timer": 1.2,
				"max_time": 1.2
			}
			_ref_signal_team = "home"
			_ref_signal_timer = 1.2
			_coach_pose = "shout"
			_coach_pose_timer = 1.2
			_coach_callout_text = "블로킹 커버 집중!"
			_coach_callout_timer = 1.2
			_away_coach_pose = "cheer"
			_away_coach_pose_timer = 1.2
			_away_coach_callout_text = "블로킹 타이밍!"
			_away_coach_callout_timer = 1.2

	queue_redraw()


func _get_callout_fade_duration(style: String = "") -> float:
	var spd_key: String = "speed_1x"
	# 루틴 말풍선(오픈 토스 등)은 비트 간격보다 짧게 — 길면 다음 랠리까지 남아 계속 외치는 것처럼 보임
	var fallback_sec: float = 0.85 if style == "routine" else 1.40
	if playback_speed >= 2.9:
		spd_key = "speed_3x"
		fallback_sec = 0.40 if style == "routine" else 0.65
	elif playback_speed >= 1.9:
		spd_key = "speed_2x"
		fallback_sec = 0.60 if style == "routine" else 1.10

	var main_loop: MainLoop = Engine.get_main_loop()
	if main_loop is SceneTree:
		var tree: SceneTree = main_loop as SceneTree
		if tree.root != null:
			var dm: Object = tree.root.get_node_or_null("DataManager")
			if dm != null and dm.has_method("get_const"):
				var fade_cfg: Variant = dm.call("get_const", "callout_fade_seconds", {})
				if typeof(fade_cfg) == TYPE_DICTIONARY:
					return minf(float((fade_cfg as Dictionary).get(spd_key, fallback_sec)), fallback_sec)
	return fallback_sec


func _on_callout_emitted(team: String, channel: String, pid: String, text: String, style: String) -> void:
	if _showcase_frozen or _choreography_active:
		return

	# 3x 고속 관전에서는 루틴 액션을 생략하고 핵심 변수만 선별 출력
	if playback_speed >= 2.9 and style == "routine":
		return

	if style == "super":
		trigger_court_shake(0.15, 3.2)

	var fade_sec: float = _get_callout_fade_duration(style)
	var slot_key: String = team
	_callouts[slot_key] = {
		"player_id": pid,
		"text": text,
		"style": style,
		"channel": channel,
		"timer": fade_sec,
		"max_time": fade_sec
	}

	var p_pos: Vector2 = _find_player_screen_pos(team, pid)
	var p_info: Dictionary = (engine.players_db.get(pid, {}) as Dictionary) if engine != null else {}
	var is_away: bool = (team == "away")
	if channel == "defense":
		_player_poses[pid] = "receive"
		_ball_start = p_pos
		_ball_target = _court_point(-0.18 if team == "home" else 0.18, 0.55)
		_ball_t = 0.0
		_ball_peak = 36.0
		_ball_active = true
		_ball_fast = false
		_bounce_active = false
	else:
		if text.find("토스") != -1 or text.find("연결") != -1:
			_player_poses[pid] = "set"
			_penetration_pid = pid
			_penetration_timer = 0.55
			_ball_start = p_pos
			_ball_target = _court_point(-0.24 if team == "home" else 0.24, 0.24)
			_ball_t = 0.0
			_ball_peak = 32.0
			_ball_active = true
			_ball_fast = false
			_bounce_active = false
			if text.find("불발") != -1 and playback_speed < 2.9:
				trigger_hitstop(0.06)
		elif text.find("블로킹") != -1:
			_start_player_jump_motion(pid, 12.0, "block", p_pos)
			_ball_fast = true
		else:
			_start_player_jump_motion(pid, 14.0, "spike", p_pos)
			_ball_start = p_pos
			_ball_target = _court_point(0.68 if team == "home" else -0.68, 0.35 + randf() * 0.45)
			_ball_t = 0.0
			_ball_peak = 44.0
			_ball_active = true
			_ball_fast = true
			_bounce_active = false

	if style == "super" and playback_speed < 2.9:
		spawn_burst(p_pos + Vector2(0.0, -14.0), Color("#FACC15") if team == "home" else Color("#FB7185"), 12)
		if text.find("셧아웃") != -1:
			trigger_hitstop(0.08)
			trigger_cutin("SHUT OUT BLOCK!!", "철벽 블로킹 득점!", Color("#EF4444") if is_away else Color("#06B6D4"), 0.95, p_info, is_away)
		elif text.find("슈퍼 세이브") != -1:
			trigger_cutin("SUPER SAVE!!", "결정적 발 디그 연결!", Color("#10B981"), 0.90, p_info, is_away)


func _on_rally_scored(winner_team: String, h: int, a: int, reason: String) -> void:
	if _showcase_frozen or _choreography_active:
		return
	_disp_home_score = h
	_disp_away_score = a
	_score_flash_team = winner_team
	_score_flash_timer = 0.65
	if engine != null:
		_disp_home_sets = engine.home_sets
		_disp_away_sets = engine.away_sets
		_disp_set_num = engine.set_num
	_ref_signal_team = winner_team
	_ref_signal_timer = 1.35
	_coach_pose = "cheer" if winner_team == "home" else "frustrated"
	_coach_pose_timer = 1.25
	_away_coach_pose = "cheer" if winner_team == "away" else "frustrated"
	_away_coach_pose_timer = 1.25
	_start_point_celebration(winner_team, reason)
	if winner_team == "away" and (a % 3 == 0 or reason.find("블로킹") != -1 or reason.find("에이스") != -1):
		_away_coach_callout_text = "좋아! 이 기세 유지!" if a % 2 == 0 else "수비 라인 유지해!"
		_away_coach_callout_timer = 1.4
	var lose_side: float = 0.65 if winner_team == "home" else -0.65
	var is_out: bool = reason.find("범실") != -1 or reason.find("라인 아웃") != -1
	var target_pt: Vector2 = _court_point(lose_side * (1.10 if is_out else 0.72), 0.25 + randf() * 0.5)
	_ball_target = target_pt
	_ball_t = 1.0
	_ball_active = false

	# 바닥 착지 후 1회 바운드 + 임팩트 링(OUT! 포함)
	_bounce_start = target_pt
	_bounce_target = target_pt + Vector2(22.0 if lose_side > 0.0 else -22.0, 6.0)
	_bounce_t = 0.0
	_bounce_active = true

	_impact_pos = target_pt
	_impact_timer = 0.55
	_impact_text = "OUT!" if is_out else ""

	if reason.find("스파이크") != -1 or reason.find("블로킹") != -1 or reason.find("서브 에이스") != -1:
		trigger_court_shake(0.15, 3.2)
		spawn_burst(target_pt, Color("#38BDF8") if winner_team == "home" else Color("#FB7185"), 10)
	if playback_speed < 2.9:
		if reason.find("서브 에이스") != -1:
			trigger_hitstop(0.07)
			trigger_cutin("SERVICE ACE!!", reason, Color("#06B6D4") if winner_team == "home" else Color("#F97316"))
		elif reason.find("스파이크") != -1 and not is_out and (h + a) % 5 == 0:
			trigger_hitstop(0.06)
			trigger_cutin("MONSTER SPIKE!!", reason, Color("#F97316") if winner_team == "home" else Color("#E11D48"), 0.85)
		elif engine != null:
			var tgt_pts: int = engine.final_set_points if engine.set_num == 5 else engine.regular_set_points
			if (h >= tgt_pts - 1 or a >= tgt_pts - 1) and abs(h - a) >= 1 and _cutin_timer <= 0.0:
				trigger_cutin("SET POINT!", "%d : %d 승부처!" % [h, a], Color("#F59E0B"), 0.90)


func _on_ai_tactical_event(team: String, action: String, message: String) -> void:
	if _showcase_frozen:
		return
	if team == "away":
		var short_bubble: String = ""
		if engine != null:
			short_bubble = str(engine.last_ai_bubble_text.get("away", ""))
		_away_coach_pose = "shout"
		_away_coach_pose_timer = 2.1
		if action == "timeout":
			_away_coach_callout_text = short_bubble if short_bubble != "" else "작전타임! 흐름 끊자!"
		elif action == "double_switch":
			_away_coach_callout_text = short_bubble if short_bubble != "" else "더블 스위치 투입!"
		elif action == "tactic":
			_away_coach_callout_text = short_bubble if short_bubble != "" else "전술 변경! 집중해!"
		elif action == "sub":
			_away_coach_callout_text = short_bubble if short_bubble != "" else "선수 교체! 집중해!"
		else:
			_away_coach_callout_text = short_bubble if short_bubble != "" else "작전 지시!"
		_away_coach_callout_timer = 2.3
		# 작전타임 중앙 배너는 MatchView의 통합 시퀀스가 담당하므로 중복 컷인 생략
		if playback_speed < 2.9 and action != "timeout" and action != "tactic":
			var banner_title: String = "DOUBLE SWITCH!" if action == "double_switch" else "AWAY SUB!"
			trigger_cutin(banner_title, message, Color("#F43F5E"), 0.85)
		queue_redraw()


func _defense_zone_norm(def_team: String, defense_zone: String) -> Vector2:
	var sx: float = -1.0 if def_team == "home" else 1.0
	var is_home: bool = (def_team == "home")
	match defense_zone:
		"zone_1":
			return Vector2(0.76 * sx, 0.80 if is_home else 0.20)
		"zone_5":
			return Vector2(0.76 * sx, 0.20 if is_home else 0.80)
		"zone_6":
			return Vector2(0.80 * sx, 0.50)
		"zone_2_tip":
			return Vector2(0.28 * sx, 0.72 if is_home else 0.28)
		"zone_4_tip":
			return Vector2(0.28 * sx, 0.28 if is_home else 0.72)
		_:
			return Vector2(0.68 * sx, 0.50)


func _on_rally_choreography_ready(steps: Array) -> void:
	if _showcase_frozen or playback_speed <= 0.0:
		return
	if steps.is_empty():
		return
	_rally_queue.clear()
	for s_var: Variant in steps:
		if typeof(s_var) == TYPE_DICTIONARY:
			_rally_queue.append((s_var as Dictionary).duplicate(true))
	_reset_walk_active = false
	_reset_walk_timer = 0.0
	_assigned_serve_receiver_pid = ""
	_anticipated_mover.clear()
	_locked_blocker_plan.clear()
	_locked_blocker_beat_key = ""
	_choreography_active = true
	_active_beat = {}
	_beat_timer = 0.0
	_beat_mid_triggered = false
	_advance_next_beat()


func _advance_next_beat() -> void:
	if _rally_queue.is_empty():
		var was_score_end: bool = (str(_active_beat.get("type", "")) == "score")
		_active_beat = {}
		_choreography_active = false
		_beat_timer = 0.0
		_beat_launch_delay = 0.0
		_beat_launched = true
		_beat_prejump_triggered = false
		_beat_pending_callout = {}
		_beat_pending_sfx = ""
		_assigned_serve_receiver_pid = ""
		_anticipated_mover.clear()
		_locked_blocker_plan.clear()
		_locked_blocker_beat_key = ""
		_penetration_pid = ""
		_penetration_timer = 0.0
		if was_score_end:
			# 랠리/득점 종료 시 즉시 포메이션 스냅 금지 -> 0.5~0.7초 동안 다음 로테이션 위치로 자연스럽게 걸어 복귀
			_reset_walk_active = true
			_reset_walk_timer = RESET_WALK_DURATION_SEC
			_celebration_team = ""
			_celebration_timer = 0.0
		else:
			rally_visual_finished.emit()
		queue_redraw()
		return
	_active_beat = _rally_queue.pop_front() as Dictionary
	_beat_seq += 1
	_beat_mid_triggered = false
	_beat_prejump_triggered = false
	_play_beat(_active_beat)


func _trigger_set_prejump() -> void:
	_beat_prejump_triggered = true
	if _rally_queue.is_empty():
		return
	var next_beat: Dictionary = _rally_queue[0] as Dictionary
	if str(next_beat.get("type", "")) != "spike":
		return
	var team: String = str(next_beat.get("team", "home"))
	var target_team: String = str(next_beat.get("target_team", "away" if team == "home" else "home"))
	var actor: String = str(next_beat.get("actor", ""))
	var is_back_atk: bool = bool(next_beat.get("is_back_attack", false))
	var pre_atk_x: float = (-0.38 if team == "home" else 0.38) if is_back_atk else (-0.15 if team == "home" else 0.15)
	if actor != "":
		var spk_norm: Vector2 = Vector2(pre_atk_x, clampf(_get_player_norm_or_base(team, actor).y, 0.18, 0.82))
		_start_player_jump_motion(actor, 16.5 if is_back_atk else 16.0, "spike", _court_point(spk_norm.x, spk_norm.y))
	var blockers: Array = next_beat.get("blockers", []) as Array
	# 페이크 유혹 성공 시 중앙 블로커는 이미 페이크에 떠 있어 사이드 블로커만 뜬다(원블로킹)
	var jump_blockers: Array = []
	var decoy_lured: bool = bool(next_beat.get("decoy_lured", false)) and str(next_beat.get("decoy_id", "")) != ""
	var central_id: String = str(next_beat.get("central_blocker", ""))
	var spk_y: float = clampf(_get_player_norm_or_base(team, actor).y, 0.18, 0.82)
	var sorted_blockers: Array = blockers.duplicate()
	sorted_blockers.sort_custom(func(a: Variant, b: Variant) -> bool:
		return absf(_get_player_norm_or_base(target_team, str(a)).y - spk_y) < absf(_get_player_norm_or_base(target_team, str(b)).y - spk_y))
	for b_var in sorted_blockers:
		if jump_blockers.size() >= (1 if decoy_lured else 2):
			break
		if decoy_lured and str(b_var) == central_id:
			continue
		jump_blockers.append(str(b_var))
	for b_pid_var in jump_blockers:
		var b_pid: String = str(b_pid_var)
		var b_pos: Vector2 = _find_player_screen_pos(target_team, b_pid)
		_start_player_jump_motion(b_pid, 12.0, "block", b_pos)


## bald_mannequin_sheet_48px.png 실측 손/팔 타점 보정 (공이 발밑/허공에 뜨지 않고 손끝에 정확히 맞도록)
func _player_ball_contact(team: String, pid: String, foot_pt: Vector2, action: String) -> Dictionary:
	var dir_x: float = 1.0 if team == "home" else -1.0
	var h_scale: float = 1.0
	if engine != null and pid != "" and engine.players_db.has(pid):
		var vis: Dictionary = CourtRenderer.resolve_player_visual(engine.players_db[pid] as Dictionary)
		h_scale = float(vis.get("height_scale", 1.0))
	var jump_h: float = float(_player_jumps.get(pid, 0.0)) if pid != "" else 0.0
	match action:
		"spike":
			var eff_j: float = maxf(jump_h, 15.0)
			return {"ground": foot_pt + Vector2(dir_x * 6.0 * h_scale, 0.0), "z": eff_j + 14.0 * h_scale}
		"serve":
			var srv_j: float = maxf(jump_h, 9.0)
			return {"ground": foot_pt + Vector2(dir_x * 5.5 * h_scale, 0.0), "z": srv_j + 13.5 * h_scale}
		"block":
			var blk_j: float = maxf(jump_h, 12.0)
			return {"ground": foot_pt + Vector2(dir_x * 5.2 * h_scale, 0.0), "z": blk_j + 13.5 * h_scale}
		"set":
			return {"ground": foot_pt + Vector2(dir_x * 4.8 * h_scale, 0.0), "z": 16.5 * h_scale}
		"dig":
			return {"ground": foot_pt + Vector2(dir_x * 6.5 * h_scale, 0.0), "z": 7.5 * h_scale}
		"receive":
			return {"ground": foot_pt + Vector2(dir_x * 5.5 * h_scale, 0.0), "z": 8.5 * h_scale}
		_:
			return {"ground": foot_pt, "z": 12.0 * h_scale}


func _trigger_beat_launch() -> void:
	_beat_launched = true
	var actor: String = str(_active_beat.get("actor", ""))
	var team: String = str(_active_beat.get("team", "home"))
	var b_type: String = str(_active_beat.get("type", ""))
	if actor != "":
		var cur_pt: Vector2 = _find_player_screen_pos(team, actor)
		if b_type == "spike":
			var c_spk: Dictionary = _player_ball_contact(team, actor, cur_pt, "spike")
			_ball_start = c_spk["ground"] as Vector2
			_ball_start_z = float(c_spk["z"])
			spawn_burst(_ball_start + Vector2(0.0, -_ball_start_z), Color("#FEF08A"), 7)
		elif b_type == "serve":
			var c_srv: Dictionary = _player_ball_contact(team, actor, cur_pt, "serve")
			_ball_start = c_srv["ground"] as Vector2
			_ball_start_z = float(c_srv["z"])
		else:
			_ball_start = cur_pt
	if not _beat_pending_callout.is_empty():
		_push_beat_callout(
			str(_beat_pending_callout.get("team", team)),
			str(_beat_pending_callout.get("channel", "offense")),
			str(_beat_pending_callout.get("pid", actor)),
			str(_beat_pending_callout.get("text", "")),
			str(_beat_pending_callout.get("style", "routine"))
		)
		_beat_pending_callout = {}
	if _beat_pending_sfx != "":
		choreography_beat.emit(_beat_pending_sfx, _beat_pending_sfx_team, "")
		_beat_pending_sfx = ""


func _push_beat_callout(team: String, channel: String, pid: String, txt: String, sty: String) -> void:
	if txt == "" or pid == "":
		return
	if playback_speed >= 2.9 and sty == "routine":
		return
	var fade_sec: float = _get_callout_fade_duration(sty)
	var slot_key: String = team
	_callouts[slot_key] = {
		"player_id": pid,
		"text": txt,
		"style": sty,
		"channel": channel,
		"timer": fade_sec,
		"max_time": fade_sec
	}


func _get_setter_spot_norm(team: String) -> Vector2:
	# 실제 배구 전위 우측 세팅 존(2.5번 자리)으로 분리해 중앙 MB(y=0.50)와 겹침 차단
	return Vector2(-0.14, 0.68) if team == "home" else Vector2(0.14, 0.32)


func _compute_set_spot_norm(team: String, setter_pid: String, is_emergency: bool) -> Vector2:
	var std_spot: Vector2 = _get_setter_spot_norm(team)
	if not is_emergency or setter_pid == "":
		return std_spot
	# 세터가 1구를 받아 아군이 이단 연결할 때는 아군 원래 위치와 세팅 존 사이의 자연스러운 중원 포켓으로 토스
	# 리베로(L)가 2단 연결할 때는 3m 어택라인 뒤쪽(±0.40)에 고정 유지
	var is_lib: bool = engine != null and str((engine.players_db.get(setter_pid, {}) as Dictionary).get("pos", "")) == "L"
	var base: Vector2 = _get_player_norm_or_base(team, setter_pid)
	var mid: Vector2 = base.lerp(std_spot, 0.36 if is_lib else 0.44)
	var front_limit: float = 0.40 if is_lib else 0.20
	var clamped_x: float = clampf(mid.x, -0.70, -front_limit) if team == "home" else clampf(mid.x, front_limit, 0.70)
	var clamped_y: float = clampf(mid.y, 0.18, 0.82)
	return Vector2(clamped_x, clamped_y)


func _pick_open_court_space(def_team: String, spiker_ny: float) -> Vector2:
	var sign_x: float = -1.0 if def_team == "home" else 1.0
	var def_positions: Array[Vector2] = []
	if engine != null:
		var d_court: Array[String] = (
			engine.home_rot.get_active_court_ids(engine.players_db, engine.serving_team == "home")
			if def_team == "home" else
			engine.away_rot.get_active_court_ids(engine.players_db, engine.serving_team == "away")
		)
		for idx in range(mini(6, d_court.size())):
			def_positions.append(_get_player_norm_or_base(def_team, d_court[idx]))

	var candidates: Array[Vector2] = [
		Vector2(0.86 * sign_x, 0.14),
		Vector2(0.86 * sign_x, 0.86),
		Vector2(0.84 * sign_x, 0.50),
		Vector2(0.62 * sign_x, 0.14),
		Vector2(0.62 * sign_x, 0.86),
		Vector2(0.56 * sign_x, 0.36),
		Vector2(0.56 * sign_x, 0.64),
		Vector2(0.42 * sign_x, 0.18),
		Vector2(0.42 * sign_x, 0.82),
		Vector2(0.46 * sign_x, 0.50),
		Vector2(0.72 * sign_x, 0.32),
		Vector2(0.72 * sign_x, 0.68)
	]

	var best_pt: Vector2 = Vector2(0.66 * sign_x, 0.82 if spiker_ny < 0.5 else 0.18)
	var best_score: float = -1.0
	for cand in candidates:
		var min_d: float = 9.0
		for dp in def_positions:
			var dx: float = (cand.x - dp.x) * 1.15
			var dy: float = (cand.y - dp.y)
			var dist: float = sqrt(dx * dx + dy * dy)
			if dist < min_d:
				min_d = dist
		var angle_bonus: float = 0.05 if absf(cand.y - spiker_ny) >= 0.24 else 0.0
		var score: float = min_d + angle_bonus + randf_range(0.0, 0.08)
		if score > best_score:
			best_score = score
			best_pt = cand
	return best_pt


func _start_player_dig_slide(pid: String, team: String, target_norm: Vector2) -> void:
	if pid == "":
		return
	var cur_norm: Vector2 = _get_player_norm_or_base(team, pid)
	var cur_pt: Vector2 = _court_point(cur_norm.x, cur_norm.y)
	var tgt_pt: Vector2 = _court_point(target_norm.x, target_norm.y)
	var delta_px: Vector2 = tgt_pt - cur_pt
	var dir_px: Vector2 = delta_px.normalized() if delta_px.length() > 2.0 else Vector2(0.0, 1.0 if target_norm.y >= 0.5 else -1.0)
	_player_dig_slides[pid] = {
		"team": team,
		"timer": 0.66,
		"max_time": 0.66,
		"dir": dir_px,
		"target_norm": target_norm,
		"dust_cd": 0.04
	}
	_player_poses[pid] = "dig"
	_dig_fx_pos = tgt_pt
	_dig_fx_timer = 0.66
	_dig_fx_max = 0.66
	spawn_dust(cur_pt, 7)
	spawn_dust(tgt_pt, 5)


func _pick_serve_routine(pid: String) -> String:
	# 선수마다 고정 루틴: trait 키워드 우선, 없으면 pid 해시로 결정(같은 선수는 항상 같은 루틴)
	var pdata: Dictionary = (engine.players_db.get(pid, {}) as Dictionary) if engine != null else {}
	var traits_v: Variant = pdata.get("traits", [])
	if typeof(traits_v) == TYPE_ARRAY:
		for tr_var in (traits_v as Array):
			var tr: String = str(tr_var).to_lower()
			if tr.find("power") != -1 or tr.find("serve") != -1 or tr.find("ace") != -1:
				return "bounce"
			if tr.find("mental") != -1 or tr.find("focus") != -1 or tr.find("clutch") != -1:
				return "breath"
			if tr.find("star") != -1 or tr.find("show") != -1:
				return "spin"
	var kinds: Array[String] = ["bounce", "breath", "hair", "uniform", "spin"]
	return kinds[abs(pid.hash()) % kinds.size()]


func _serve_routine_label(kind: String) -> String:
	match kind:
		"bounce":
			return "공 튀기기"
		"breath":
			return "심호흡"
		"hair":
			return "머리 넘기기"
		"uniform":
			return "유니폼 정리"
		"spin":
			return "공 돌리기"
	return ""


func _start_serve_routine_after_arrival(actor: String, team: String, beat: Dictionary) -> void:
	var routine_dur: float = 0.12 if playback_speed >= 2.9 else (0.38 if playback_speed >= 1.9 else 0.90)
	_beat_duration = routine_dur + 0.74
	_beat_launch_delay = routine_dur + 0.24
	_beat_timer = _beat_duration
	_beat_launched = false
	var srv_pt: Vector2 = _find_player_screen_pos(team, actor)
	var srv_norm: Vector2 = _screen_to_court_norm(srv_pt)
	_serve_routine = {
		"pid": actor, "team": team, "kind": _pick_serve_routine(actor),
		"timer": routine_dur, "max_time": routine_dur, "pt": srv_pt, "jump_started": false
	}
	_player_poses[actor] = "receive"
	_ball_start_norm = srv_norm
	var c_srv0: Dictionary = _player_ball_contact(team, actor, srv_pt, "serve")
	_ball_start = c_srv0["ground"] as Vector2
	_ball_start_z = float(c_srv0["z"])
	var srv_outcome: String = str(beat.get("outcome", "ok"))
	var target_actor: String = str(beat.get("target_actor", ""))
	var target_team: String = str(beat.get("target_team", "away" if team == "home" else "home"))
	if srv_outcome == "error" or srv_outcome == "ace":
		_ball_target = _court_point(_ball_target_norm.x, _ball_target_norm.y)
		_ball_end_z = 0.0
	else:
		var c_rcv0: Dictionary = _player_ball_contact(target_team, target_actor, _court_point(_ball_target_norm.x, _ball_target_norm.y), "receive")
		_ball_target = c_rcv0["ground"] as Vector2
		_ball_end_z = float(c_rcv0["z"])
	_ball_t = 0.0
	_ball_active = true


func _play_beat(beat: Dictionary) -> void:
	var b_type: String = str(beat.get("type", ""))
	var team: String = str(beat.get("team", "home"))
	var target_team: String = str(beat.get("target_team", "away" if team == "home" else "home"))
	var actor: String = str(beat.get("actor", ""))
	var target_actor: String = str(beat.get("target_actor", ""))
	var c_txt: String = str(beat.get("callout_text", ""))
	var c_sty: String = str(beat.get("callout_style", "routine"))
	var ch: String = str(beat.get("channel", "offense"))

	if b_type == "serve" or b_type == "score":
		if b_type == "serve":
			_rally_hit_count = 1
		else:
			_rally_hit_count = 0
	elif b_type == "receive" or b_type == "set" or b_type == "spike" or b_type == "block" or b_type == "cover":
		_rally_hit_count += 1
		# 새 랠리/득점 시 이전 말풍선 즉시 제거 (오픈 토스가 다음 서브까지 남는 문제)
		_callouts = {"home": {}, "away": {}}
	if b_type == "serve":
		_last_was_rcv_err = false
		# 엔드라인 바깥 전용 serve_zone_pos(±28px) 강제 지정 + 도착 확인(< 6px, 최대 1.2s 스냅) 후 서브 토스 개시
		_serve_zone_pos = get_serve_zone_pos(team)
		_serve_zone_norm = _screen_to_court_norm(_serve_zone_pos)
		_serve_ready_pid = actor
		_serve_ready_team = team
		if actor != "" and not _player_norm_pos.has(actor):
			_player_norm_pos[actor] = _serve_zone_norm
		var cur_srv_pt: Vector2 = _find_player_screen_pos(team, actor)
		var srv_outcome: String = str(beat.get("outcome", "ok"))
		if srv_outcome == "ace":
			_last_was_rcv_err = true
			if target_actor != "":
				var r_base: Vector2 = _get_player_norm_or_base(target_team, target_actor)
				var side_shift: float = 0.14 if r_base.y < 0.5 else -0.14
				_ball_target_norm = Vector2(clampf(r_base.x + (0.06 if team == "home" else -0.06), -0.92, 0.92), clampf(r_base.y + side_shift, 0.12, 0.88))
			else:
				_ball_target_norm = _pick_open_court_space(target_team, _serve_zone_norm.y)
		elif target_actor != "":
			_ball_target_norm = _get_player_norm_or_base(target_team, target_actor)
		else:
			_ball_target_norm = Vector2(1.08 if team == "home" else -1.08, clampf(_serve_zone_norm.y + randf_range(-0.18, 0.18), 0.18, 0.82))
		# 예측 이동(Anticipation): 서브 타격 직후 가장 가까운 담당 리시버 1명을 선행 배정
		_assigned_serve_receiver_pid = _pick_nearest_receiver(target_team, target_actor, _ball_target_norm)
		_anticipated_mover = {
			"pid": _assigned_serve_receiver_pid,
			"team": target_team,
			"target_norm": _ball_target_norm
		}
		_locked_blocker_plan.clear()
		_locked_blocker_beat_key = ""
		_ball_peak = 34.0
		_ball_fast = (srv_outcome == "ace")
		_bounce_active = false
		_bounce_stage = 0
		_beat_pending_callout = {"team": team, "channel": ch, "pid": actor, "text": c_txt, "style": c_sty}
		_beat_pending_sfx = "serve"
		_beat_pending_sfx_team = team
		if cur_srv_pt.distance_to(_serve_zone_pos) < SERVE_ARRIVAL_EPS_PX:
			_serve_ready_waiting = false
			_serve_ready_wait_timer = 0.0
			_start_serve_routine_after_arrival(actor, team, beat)
			return
		_serve_ready_waiting = true
		_serve_ready_wait_timer = 0.0
		_serve_routine = {}
		_ball_start_norm = _screen_to_court_norm(cur_srv_pt)
		_ball_start = cur_srv_pt
		_ball_start_z = 11.0
		_ball_t = 0.0
		_ball_active = true
		_beat_launched = false
		_beat_duration = 1.64
		_beat_launch_delay = 1.14
		_beat_timer = _beat_duration
		return

	elif b_type == "receive":
		_beat_duration = 0.52
		_beat_launch_delay = 0.0
		_beat_launched = true
		_beat_pending_callout = {}
		_beat_pending_sfx = ""
		var rcv_norm: Vector2 = _ball_target_norm if absf(_ball_target_norm.x) <= 0.96 else _get_player_norm_or_base(team, actor)
		_player_poses[actor] = "receive"
		_ball_start_norm = rcv_norm
		var rcv_foot: Vector2 = _court_point(rcv_norm.x, rcv_norm.y)
		var c_rcv_start: Dictionary = _player_ball_contact(team, actor, rcv_foot, "receive")
		_ball_start = c_rcv_start["ground"] as Vector2
		var is_rcv_err: bool = (str(beat.get("grade", "A")) == "err")
		_last_was_rcv_err = is_rcv_err
		if is_rcv_err:
			# 리시브 실패(섕크): 선수 팔에 맞고 옆 사이드라인 밖이나 후방 아웃 존으로 튕겨 나감
			var sign_x: float = -1.0 if team == "home" else 1.0
			var shank_side: float = -0.16 if rcv_norm.y < 0.5 else 1.16
			if randf() < 0.45:
				_ball_target_norm = Vector2(1.16 * sign_x, clampf(rcv_norm.y + randf_range(-0.24, 0.24), 0.05, 0.95))
			else:
				_ball_target_norm = Vector2(clampf(rcv_norm.x + 0.26 * sign_x, -1.16, 1.16), shank_side)
			_ball_target = _court_point(_ball_target_norm.x, _ball_target_norm.y)
			_ball_start_z = float(c_rcv_start["z"])
			_ball_end_z = 0.0
			_ball_peak = 28.0
			_ball_fast = true
			spawn_burst(_ball_start + Vector2(0.0, -_ball_start_z), Color("#FB7185"), 7)
		elif target_actor != "":
			var is_emg_rcv: bool = bool(beat.get("is_emergency_set", false))
			_active_set_spot_norm = _compute_set_spot_norm(team, target_actor, is_emg_rcv)
			_ball_target_norm = _active_set_spot_norm
			_anticipated_mover = {"pid": target_actor, "team": team, "target_norm": _active_set_spot_norm}
			var c_set_dst: Dictionary = _player_ball_contact(team, target_actor, _court_point(_ball_target_norm.x, _ball_target_norm.y), "set")
			_ball_target = c_set_dst["ground"] as Vector2
			_ball_start_z = float(c_rcv_start["z"])
			_ball_end_z = float(c_set_dst["z"])
			_ball_peak = 40.0 if is_emg_rcv else 36.0
			_ball_fast = false
		else:
			_ball_target_norm = Vector2(-1.12 if team == "home" else 1.12, clampf(rcv_norm.y + randf_range(-0.20, 0.20), 0.08, 0.92))
			_ball_target = _court_point(_ball_target_norm.x, _ball_target_norm.y)
			_ball_start_z = float(c_rcv_start["z"])
			_ball_end_z = 0.0
			_ball_peak = 26.0
			_ball_fast = true
		_ball_t = 0.0
		_ball_active = true
		_bounce_active = false
		_bounce_stage = 0
		spawn_dust(_ball_start, 3)
		_push_beat_callout(team, "defense", actor, c_txt, c_sty)
		choreography_beat.emit("receive", team, "")

	elif b_type == "set":
		_last_was_rcv_err = false
		_beat_duration = 0.56
		_beat_launch_delay = 0.0
		_beat_launched = true
		_beat_prejump_triggered = false
		_beat_pending_callout = {}
		_beat_pending_sfx = ""
		var is_emg_set: bool = bool(beat.get("is_emergency_set", false))
		var set_norm: Vector2 = _active_set_spot_norm if is_emg_set else _get_setter_spot_norm(team)
		_player_poses[actor] = "set"
		if not is_emg_set:
			_penetration_pid = actor
			_penetration_timer = 0.50
		else:
			_penetration_pid = ""
			_penetration_timer = 0.0
		var spk_base: Vector2 = _get_player_norm_or_base(team, target_actor)
		var is_back_set: bool = bool(beat.get("is_back_attack", false))
		var atk_x: float = (-0.38 if team == "home" else 0.38) if is_back_set else (-0.15 if team == "home" else 0.15)
		var atk_y: float = clampf(spk_base.y, 0.16, 0.84)
		# 공격 타점이 세터 자리와 겹치면 자연스럽게 가장 가까운 오픈/속공 타점으로 분산
		if absf(atk_y - set_norm.y) < 0.14 and absf(atk_x - set_norm.x) < 0.18:
			atk_y = 0.44 if set_norm.y > 0.5 else 0.56
		_ball_start_norm = set_norm
		_ball_target_norm = Vector2(atk_x, atk_y)
		_anticipated_mover = {"pid": target_actor, "team": team, "target_norm": _ball_target_norm}
		_locked_blocker_plan.clear()
		_locked_blocker_beat_key = ""
		var c_set_s: Dictionary = _player_ball_contact(team, actor, _court_point(set_norm.x, set_norm.y), "set")
		var c_spk_d: Dictionary = _player_ball_contact(team, target_actor, _court_point(atk_x, atk_y), "spike")
		_ball_start = c_set_s["ground"] as Vector2
		_ball_target = c_spk_d["ground"] as Vector2
		# 세터 손끝 -> 히터 스파이크 타점 공중 정밀 연결
		_ball_start_z = float(c_set_s["z"])
		_ball_end_z = float(c_spk_d["z"])
		_ball_t = 0.0
		_ball_peak = 34.0 if (is_emg_set or not bool(beat.get("tactic_ok", true))) else 28.0
		_ball_active = true
		_ball_fast = false
		_bounce_active = false
		_bounce_stage = 0
		if not bool(beat.get("tactic_ok", true)) and playback_speed < 2.9:
			trigger_hitstop(0.04)
		# 속공 페이크: MB가 중앙에서 페이크 점프, 유혹당한 중앙 블로커도 같이 뜬다
		var decoy_id: String = str(beat.get("decoy_id", ""))
		if decoy_id != "":
			var decoy_norm: Vector2 = Vector2(-0.15 if team == "home" else 0.15, 0.50)
			_start_player_jump_motion(decoy_id, 15.0, "spike", _court_point(decoy_norm.x, decoy_norm.y))
			if bool(beat.get("decoy_lured", false)):
				var cb_id: String = str(beat.get("central_blocker", ""))
				if cb_id != "":
					var cb_norm: Vector2 = Vector2(0.15 if team == "home" else -0.15, 0.50)
					_start_player_jump_motion(cb_id, 13.0, "block", _court_point(cb_norm.x, cb_norm.y))
				_impact_pos = _court_point(atk_x, atk_y)
				_impact_timer = 0.55
				_impact_text = "원블로킹 찬스!"
		_push_beat_callout(team, "offense", actor, c_txt, c_sty)
		choreography_beat.emit("receive", team, "")

	elif b_type == "spike":
		_last_was_rcv_err = false
		var is_back_spk: bool = bool(beat.get("is_back_attack", false))
		var is_dump_spk: bool = bool(beat.get("is_setter_dump", false))
		var spk_x_norm: float = (-0.11 if team == "home" else 0.11) if is_dump_spk else ((-0.38 if team == "home" else 0.38) if is_back_spk else (-0.15 if team == "home" else 0.15))
		var spk_norm: Vector2 = Vector2(spk_x_norm, clampf(_get_player_norm_or_base(team, actor).y, 0.16, 0.84))
		_player_norm_pos[actor] = _player_norm_pos.get(actor, spk_norm)
		var spk_pt: Vector2 = _court_point(spk_norm.x, spk_norm.y)
		var already_airborne: bool = (_player_motion.has(actor) or float(_player_jumps.get(actor, 0.0)) >= 8.0)

		var outcome: String = str(beat.get("outcome", "kill"))
		var def_zone: String = str(beat.get("defense_zone", ""))
		_ball_start_norm = spk_norm
		var c_spk_s: Dictionary = _player_ball_contact(team, actor, spk_pt, "spike")
		_ball_start = c_spk_s["ground"] as Vector2
		_ball_start_z = float(c_spk_s["z"])
		if outcome == "out":
			_ball_target_norm = Vector2(1.12 if team == "home" else -1.12, clampf(spk_norm.y + randf_range(-0.22, 0.22), 0.10, 0.90))
			_ball_target = _court_point(_ball_target_norm.x, _ball_target_norm.y)
			_ball_end_z = 0.0
		elif outcome == "blocked" or outcome == "block_covered":
			var lb: String = str(beat.get("lead_blocker", ""))
			_ball_target_norm = Vector2(0.075 if team == "home" else -0.075, spk_norm.y)
			var c_blk_d: Dictionary = _player_ball_contact(target_team, lb, _court_point(_ball_target_norm.x, _ball_target_norm.y), "block")
			_ball_target = c_blk_d["ground"] as Vector2
			_ball_end_z = float(c_blk_d["z"])
		elif outcome == "dug":
			# 디그 상황: 판정된 수비 구역(defense_zone) 주변으로 공이 떨어져 수비수가 슬라이딩 걷어내기 연출
			var def_base: Vector2 = _defense_zone_norm(target_team, def_zone) if def_zone != "" else (_get_player_norm_or_base(target_team, target_actor) if target_actor != "" else Vector2(0.66 if team == "home" else -0.66, 0.50))
			var lat_sign: float = -1.0 if def_base.y > 0.56 else (1.0 if def_base.y < 0.44 else (1.0 if randf() < 0.5 else -1.0))
			var dig_x_min: float = 0.22 if is_dump_spk else 0.34
			var dig_x: float = clampf(def_base.x + randf_range(-0.06, 0.06), dig_x_min, 0.88) if target_team == "away" else clampf(def_base.x + randf_range(-0.06, 0.06), -0.88, -dig_x_min)
			var dig_y: float = clampf(def_base.y + lat_sign * (0.08 if is_dump_spk else randf_range(0.12, 0.19)), 0.14, 0.86)
			_ball_target_norm = Vector2(dig_x, dig_y)
			_anticipated_mover = {"pid": target_actor, "team": target_team, "target_norm": _ball_target_norm}
			var c_dig_d: Dictionary = _player_ball_contact(target_team, target_actor, _court_point(_ball_target_norm.x, _ball_target_norm.y), "dig")
			_ball_target = c_dig_d["ground"] as Vector2
			_ball_end_z = float(c_dig_d["z"])
			if target_actor != "":
				_start_player_dig_slide(target_actor, target_team, _ball_target_norm)
		else:
			# 스파이크/덤프 득점(Kill): 판정된 수비 구역(defense_zone) 또는 빈 공간 공략
			if def_zone != "":
				var zn: Vector2 = _defense_zone_norm(target_team, def_zone)
				_ball_target_norm = Vector2(clampf(zn.x + randf_range(-0.06, 0.06), -0.90, 0.90), clampf(zn.y + randf_range(-0.08, 0.08), 0.12, 0.88))
			elif randf() < 0.82 or target_actor == "":
				_ball_target_norm = _pick_open_court_space(target_team, spk_norm.y)
			else:
				var d_pos: Vector2 = _get_player_norm_or_base(target_team, target_actor)
				var off_y: float = 0.16 if d_pos.y < 0.5 else -0.16
				_ball_target_norm = Vector2(clampf(d_pos.x + (0.08 if team == "home" else -0.08), -0.88, 0.88), clampf(d_pos.y + off_y, 0.13, 0.87))
			_ball_target = _court_point(_ball_target_norm.x, _ball_target_norm.y)
			_ball_end_z = 0.0
		_ball_t = 0.0
		_ball_peak = 16.0 if is_dump_spk else (11.0 if is_back_spk else 8.0)
		_ball_active = true
		_ball_fast = not is_dump_spk
		_bounce_active = false
		_bounce_stage = 0

		var c_team_real: String = str(beat.get("callout_team", team))
		var c_actor_real: String = str(beat.get("callout_actor", actor))
		_beat_pending_callout = {"team": c_team_real, "channel": "offense", "pid": c_actor_real, "text": c_txt, "style": c_sty}
		_beat_pending_sfx = "spike"
		_beat_pending_sfx_team = team

		if already_airborne:
			# 이미 세트 후반부 선점프로 정점 도달 완료 -> 공중 볼 즉시 강타!
			_beat_duration = 0.52
			_beat_launch_delay = 0.0
			_trigger_beat_launch()
		else:
			_beat_duration = 0.68 if is_dump_spk else 0.74
			_beat_launch_delay = 0.18 if is_dump_spk else 0.24
			_beat_launched = false
			_start_player_jump_motion(actor, 10.5 if is_dump_spk else (16.5 if is_back_spk else 16.0), "spike", spk_pt)
			var blockers: Array = beat.get("blockers", []) as Array
			var decoy_lured2: bool = bool(beat.get("decoy_lured", false)) and str(beat.get("decoy_id", "")) != ""
			var central_id2: String = str(beat.get("central_blocker", ""))
			var jumped: int = 0
			for b_var2 in blockers:
				if jumped >= (1 if decoy_lured2 else 2):
					break
				if decoy_lured2 and str(b_var2) == central_id2:
					continue
				var b_pid: String = str(b_var2)
				var b_pos: Vector2 = _find_player_screen_pos(target_team, b_pid)
				_start_player_jump_motion(b_pid, 12.0, "block", b_pos)
				jumped += 1

		if outcome == "blocked" and playback_speed < 2.9:
			var p_info: Dictionary = (engine.players_db.get(c_actor_real, {}) as Dictionary) if engine != null else {}
			trigger_cutin("SHUT OUT BLOCK!!", "철벽 블로킹 득점!", Color("#EF4444") if c_team_real == "away" else Color("#06B6D4"), 0.85, p_info, c_team_real == "away")
		elif is_dump_spk and outcome == "kill" and playback_speed < 2.9:
			var p_info_d: Dictionary = (engine.players_db.get(actor, {}) as Dictionary) if engine != null else {}
			trigger_cutin("SETTER DUMP!!", "기습 2단 패스 페인트 득점!", Color("#F59E0B"), 0.85, p_info_d, team == "away")

	elif b_type == "dig":
		_last_was_rcv_err = false
		_beat_duration = 0.52
		_beat_launch_delay = 0.0
		_beat_launched = true
		_beat_pending_callout = {}
		_beat_pending_sfx = ""
		var dig_norm: Vector2 = _ball_target_norm
		_start_player_dig_slide(actor, team, dig_norm)
		# 순간이동(lerp 0.72 snap) 제거: 스파이크 비행 중 예측 이동으로 이미 도달
		_player_poses[actor] = "dig"
		var is_emg_dig: bool = bool(beat.get("is_emergency_set", false))
		_active_set_spot_norm = _compute_set_spot_norm(team, target_actor, is_emg_dig)
		_ball_start_norm = dig_norm
		_ball_target_norm = _active_set_spot_norm
		_anticipated_mover = {"pid": target_actor, "team": team, "target_norm": _active_set_spot_norm}
		var c_dig_s: Dictionary = _player_ball_contact(team, actor, _court_point(dig_norm.x, dig_norm.y), "dig")
		var c_dig_t: Dictionary = _player_ball_contact(team, target_actor, _court_point(_ball_target_norm.x, _ball_target_norm.y), "set")
		_ball_start = c_dig_s["ground"] as Vector2
		_ball_target = c_dig_t["ground"] as Vector2
		_ball_start_z = float(c_dig_s["z"])
		_ball_end_z = float(c_dig_t["z"])
		_ball_t = 0.0
		_ball_peak = 43.0 if is_emg_dig else 40.0
		_ball_active = true
		_ball_fast = false
		_bounce_active = false
		_bounce_stage = 0
		spawn_dust(_ball_start, 9)
		spawn_burst(_ball_start + Vector2(0.0, -8.0), Color("#34D399"), 10)
		_impact_pos = _ball_start
		_impact_timer = 0.55
		_impact_text = "COVER!" if bool(beat.get("is_block_cover", false)) else "DIG!"
		if playback_speed < 2.9:
			trigger_hitstop(0.035)
		if c_sty == "super" and playback_speed < 2.9:
			spawn_burst(_ball_start + Vector2(0.0, -10.0), Color("#10B981"), 12)
			var p_info2: Dictionary = (engine.players_db.get(actor, {}) as Dictionary) if engine != null else {}
			trigger_cutin("SUPER SAVE!!", "결정적 발 디그 연결!", Color("#10B981"), 0.80, p_info2, team == "away")
		_push_beat_callout(team, "defense", actor, c_txt, c_sty)
		choreography_beat.emit("receive", team, "")

	else:
		# "score"
		_beat_duration = 0.94
		_beat_launch_delay = 0.0
		_beat_launched = true
		_beat_pending_callout = {}
		_beat_pending_sfx = ""
		var winner_team: String = str(beat.get("winner", "home"))
		_ref_signal_team = winner_team
		_ref_signal_timer = 1.35
		_coach_pose = "cheer" if winner_team == "home" else "frustrated"
		_coach_pose_timer = 1.25
		_away_coach_pose = "cheer" if winner_team == "away" else "frustrated"
		_away_coach_pose_timer = 1.25
		var a_sc: int = int(beat.get("away_score", 0))
		var b_rsn: String = str(beat.get("reason", ""))
		_start_point_celebration(winner_team, b_rsn)
		if winner_team == "away" and (a_sc % 3 == 0 or b_rsn.find("블로킹") != -1 or b_rsn.find("에이스") != -1):
			_away_coach_callout_text = "좋아! 이 기세 유지!" if a_sc % 2 == 0 else "수비 라인 유지해!"
			_away_coach_callout_timer = 1.4
		var h: int = int(beat.get("home_score", 0))
		var a: int = int(beat.get("away_score", 0))
		_disp_home_score = h
		_disp_away_score = a
		_score_flash_team = winner_team
		_score_flash_timer = 0.65
		if engine != null:
			_disp_home_sets = engine.home_sets
			_disp_away_sets = engine.away_sets
			_disp_set_num = engine.set_num
		var reason: String = str(beat.get("reason", ""))
		var is_out: bool = bool(beat.get("is_out", false))
		var target_pt: Vector2 = _ball_target
		_ball_t = 1.0
		_ball_active = false

		# 착지 직후 공의 진행 방향으로 2단 바운드 + 리시브 실패(섕크) 시 크게 튕겨 나감
		var flight_vec: Vector2 = _ball_target - _ball_start
		var lose_side: float = 1.0 if winner_team == "home" else -1.0
		var b_dir: Vector2 = flight_vec.normalized() if flight_vec.length() > 6.0 else Vector2(lose_side, 0.25).normalized()
		if _last_was_rcv_err or reason.find("에이스") != -1 or reason.find("리시브") != -1:
			# 옆/뒤 방향으로 시원하게 튕겨 나가는 리시브 실패 바운드
			var out_y: float = -0.58 if target_pt.y < (COURT_TOP_Y + COURT_BOT_Y) * 0.5 else 0.58
			b_dir = Vector2(lose_side * 0.85, out_y).normalized()
			_bounce_peak = 22.0
			_bounce_target = target_pt + b_dir * 42.0
		else:
			_bounce_peak = 14.0
			_bounce_target = target_pt + b_dir * 26.0
		_bounce_dir = b_dir
		_bounce_start = target_pt
		_bounce_t = 0.0
		_bounce_stage = 1
		_bounce_active = true
		_last_was_rcv_err = false

		_impact_pos = target_pt
		_impact_timer = 0.50
		_impact_text = "OUT!" if is_out else ""

		if reason.find("스파이크") != -1 or reason.find("블로킹") != -1 or reason.find("서브 에이스") != -1:
			trigger_court_shake(0.15, 3.2)
			spawn_burst(target_pt, Color("#38BDF8") if winner_team == "home" else Color("#FB7185"), 10)
		if playback_speed < 2.9:
			if reason.find("서브 에이스") != -1:
				trigger_hitstop(0.06)
				trigger_cutin("SERVICE ACE!!", reason, Color("#06B6D4") if winner_team == "home" else Color("#F97316"))
			elif reason.find("스파이크") != -1 and not is_out and (h + a) % 5 == 0:
				trigger_hitstop(0.05)
				trigger_cutin("MONSTER SPIKE!!", reason, Color("#F97316") if winner_team == "home" else Color("#E11D48"), 0.80)
			elif engine != null:
				var tgt_pts: int = engine.final_set_points if engine.set_num == 5 else engine.regular_set_points
				if (h >= tgt_pts - 1 or a >= tgt_pts - 1) and abs(h - a) >= 1 and _cutin_timer <= 0.0:
					trigger_cutin("SET POINT!", "%d : %d 승부처!" % [h, a], Color("#F59E0B"), 0.85)
		choreography_beat.emit("score", winner_team, winner_team)

	_beat_timer = _beat_duration


func _get_base_slot_norm(team: String, slot_idx: int) -> Vector2:
	var base_coord: Vector2 = HOME_SLOT_COORDS[clampi(slot_idx, 0, 5)]
	var nx: float = base_coord.x if team == "home" else -base_coord.x
	var ny: float = base_coord.y if team == "home" else (1.0 - base_coord.y)
	return Vector2(nx, ny)


func _get_player_norm_or_base(team: String, pid: String) -> Vector2:
	if pid != "" and _player_norm_pos.has(pid):
		return _player_norm_pos[pid] as Vector2
	if engine != null and pid != "":
		var court: Array[String] = engine.home_rot.get_active_court_ids(engine.players_db, engine.serving_team == "home") if team == "home" else engine.away_rot.get_active_court_ids(engine.players_db, engine.serving_team == "away")
		var idx: int = court.find(pid)
		if idx != -1:
			return _get_base_slot_norm(team, idx)
	return Vector2(-0.5 if team == "home" else 0.5, 0.5)


func _get_rally_slot_norm(team: String, court: Array[String], slot_idx: int, pid: String, is_live_rally: bool) -> Vector2:
	# 리베로 고정(Specialist Switch): 서브가 시작된 뒤 인플레이 중에는 리베로가 후위 좌측(5번 자리, slot 4)
	# 수비 거점을 고정 담당하고, 원래 5번 자리 선수는 리베로의 빈 후위 슬롯으로 자연스럽게 스위치한다.
	if is_live_rally and engine != null and court.size() >= 6 and slot_idx in [0, 4, 5]:
		var lib_slot: int = -1
		for bi in [0, 4, 5]:
			var b_pid: String = court[bi]
			if str((engine.players_db.get(b_pid, {}) as Dictionary).get("pos", "")) == "L":
				lib_slot = bi
				break
		if lib_slot != -1 and lib_slot != 4:
			if slot_idx == lib_slot:
				return _get_base_slot_norm(team, 4)
			elif slot_idx == 4:
				return _get_base_slot_norm(team, lib_slot)
	return _get_base_slot_norm(team, slot_idx)


func _resolve_converging_blockers(def_team: String, def_court: Array[String], spiker_ny: float, ref_beat: Dictionary) -> Dictionary:
	# 비트 단위로 블로커 슬롯(메인/보조)을 고정 캐시하여 매 프레임 정렬 뒤집힘·진동을 차단
	var lock_key: String = "%d_%s_%.2f" % [_beat_seq, def_team, snappedf(spiker_ny, 0.05)]
	if _locked_blocker_beat_key == lock_key and not _locked_blocker_plan.is_empty():
		return _locked_blocker_plan
	var front_ids: Array[String] = []
	for fi in [1, 2, 3]:
		if fi < def_court.size():
			front_ids.append(def_court[fi])
	var decoy_lured: bool = bool(ref_beat.get("decoy_lured", false)) and str(ref_beat.get("decoy_id", "")) != ""
	var central_id: String = str(ref_beat.get("central_blocker", ""))
	if central_id == "" and def_court.size() > 2:
		central_id = def_court[2]
	var sorted_f: Array[String] = front_ids.duplicate()
	sorted_f.sort_custom(func(a: String, b: String) -> bool:
		var slot_a: int = def_court.find(a)
		var slot_b: int = def_court.find(b)
		var da: float = absf(_get_base_slot_norm(def_team, slot_a).y - spiker_ny) if slot_a != -1 else 1.0
		var db: float = absf(_get_base_slot_norm(def_team, slot_b).y - spiker_ny) if slot_b != -1 else 1.0
		if is_equal_approx(da, db):
			return slot_a < slot_b
		return da < db
	)
	var active_blockers: Array[String] = []
	var max_blk: int = 1 if decoy_lured else 2
	for cand in sorted_f:
		if active_blockers.size() >= max_blk:
			break
		if decoy_lured and cand == central_id:
			continue
		active_blockers.append(cand)
	# 메인(target_y - 18px)/보조(target_y + 18px) 배정 시 상하 교차 통과를 막기 위해 실제 Y 오름차순으로 정렬
	active_blockers.sort_custom(func(a: String, b: String) -> bool:
		var pa_y: float = _get_player_norm_or_base(def_team, a).y
		var pb_y: float = _get_player_norm_or_base(def_team, b).y
		if is_equal_approx(pa_y, pb_y):
			return def_court.find(a) < def_court.find(b)
		return pa_y < pb_y
	)
	_locked_blocker_beat_key = lock_key
	_locked_blocker_plan = {
		"active": active_blockers,
		"decoy_lured": decoy_lured,
		"central_id": central_id
	}
	return _locked_blocker_plan


func _screen_to_court_norm(pt: Vector2) -> Vector2:
	var ny: float = clampf((pt.y - COURT_TOP_Y) / maxf(1.0, COURT_BOT_Y - COURT_TOP_Y), -0.15, 1.15)
	var half_w: float = lerpf(TOP_HALF_W, BOT_HALF_W, clampf(ny, 0.0, 1.0))
	var nx: float = clampf((pt.x - CENTER_X) / maxf(1.0, half_w), -1.24, 1.24)
	return Vector2(nx, ny)


func _move_norm_toward(cur_norm: Vector2, target_norm: Vector2, max_speed_px: float, delta: float) -> Vector2:
	var cur_pt: Vector2 = _court_point(cur_norm.x, cur_norm.y)
	var tgt_pt: Vector2 = _court_point(target_norm.x, target_norm.y)
	var dist_px: float = cur_pt.distance_to(tgt_pt)
	if dist_px <= 0.6:
		return target_norm
	# 도착 직전(18px 이내) 부드러운 감속 (급가속 비율 lerp 제거)
	var decel: float = clampf(dist_px / ARRIVAL_DECEL_PX, 0.35, 1.0)
	var spd_mult: float = maxf(1.0, playback_speed * 0.78)
	var step_px: float = max_speed_px * decel * delta * spd_mult
	var next_pt: Vector2 = cur_pt.move_toward(tgt_pt, step_px)
	return _screen_to_court_norm(next_pt)


func _clamp_cover_offset_px(anchor_norm: Vector2, desired_norm: Vector2, max_px: float) -> Vector2:
	var a_pt: Vector2 = _court_point(anchor_norm.x, anchor_norm.y)
	var d_pt: Vector2 = _court_point(desired_norm.x, desired_norm.y)
	var delta_v: Vector2 = d_pt - a_pt
	if delta_v.length() > max_px:
		d_pt = a_pt + delta_v.normalized() * max_px
	return _screen_to_court_norm(d_pt)


func _pick_nearest_receiver(def_team: String, hint_pid: String, landing_norm: Vector2) -> String:
	if hint_pid != "":
		return hint_pid
	if engine == null:
		return ""
	var d_court: Array[String] = engine.home_rot.get_active_court_ids(engine.players_db, engine.serving_team == "home") if def_team == "home" else engine.away_rot.get_active_court_ids(engine.players_db, engine.serving_team == "away")
	var best_pid: String = ""
	var best_dist: float = 99999.0
	var land_pt: Vector2 = _court_point(landing_norm.x, landing_norm.y)
	for i in range(mini(6, d_court.size())):
		var pid: String = d_court[i]
		var p_pt: Vector2 = _court_point(_get_player_norm_or_base(def_team, pid).x, _get_player_norm_or_base(def_team, pid).y)
		var d: float = p_pt.distance_to(land_pt)
		if d < best_dist:
			best_dist = d
			best_pid = pid
	return best_pid


func _get_serve_receive_anchor_norm(team: String, court: Array[String], rcv_form: Array, pid: String, slot_idx: int) -> Vector2:
	var sign_x: float = -1.0 if team == "home" else 1.0
	var is_home: bool = (team == "home")
	# 후위 리시브 3인 W자 분산 고정 앵커 (좌/중앙 딥/우)
	var w_back_spots: Array[Vector2] = [
		Vector2(0.66 * sign_x, 0.18),
		Vector2(0.82 * sign_x, 0.50),
		Vector2(0.66 * sign_x, 0.82)
	]
	var rcv_list: Array[String] = []
	if not rcv_form.is_empty():
		for rv in rcv_form:
			var r_id: String = str(rv)
			if r_id != "" and court.has(r_id) and not rcv_list.has(r_id):
				rcv_list.append(r_id)
	else:
		for bi in [4, 5, 0]:
			if bi < court.size():
				rcv_list.append(court[bi])

	if rcv_list.has(pid):
		# 현재 base Y 기준으로 정렬해 3인 이동 동선 교차/뭉침 방지
		var sorted_rcv: Array[String] = rcv_list.duplicate()
		sorted_rcv.sort_custom(func(a: String, b: String) -> bool:
			var sa: int = court.find(a)
			var sb: int = court.find(b)
			return _get_base_slot_norm(team, sa).y < _get_base_slot_norm(team, sb).y
		)
		var w_idx: int = clampi(sorted_rcv.find(pid), 0, 2)
		return w_back_spots[w_idx]

	# 전위 / 비리시버 3인 네트 앞 대기 앵커 (세터 우측/상단 분리 + 나머지 2인 중앙/반대 날개)
	var pdata: Dictionary = (engine.players_db.get(pid, {}) as Dictionary) if engine != null else {}
	if str(pdata.get("pos", "")) == "S":
		return Vector2(0.18 * sign_x, 0.78 if is_home else 0.22)
	var non_rcv_non_setter: Array[String] = []
	for ci in range(mini(6, court.size())):
		var cid: String = court[ci]
		if rcv_list.has(cid):
			continue
		var c_pos: String = str((engine.players_db.get(cid, {}) as Dictionary).get("pos", "")) if engine != null else ""
		if c_pos == "S":
			continue
		non_rcv_non_setter.append(cid)
	var front_wait_spots: Array[Vector2] = [
		Vector2(0.28 * sign_x, 0.22 if is_home else 0.78),
		Vector2(0.28 * sign_x, 0.50),
		Vector2(0.28 * sign_x, 0.72 if is_home else 0.28)
	]
	non_rcv_non_setter.sort_custom(func(a: String, b: String) -> bool:
		return _get_base_slot_norm(team, court.find(a)).y < _get_base_slot_norm(team, court.find(b)).y
	)
	var f_idx: int = non_rcv_non_setter.find(pid)
	if f_idx != -1:
		return front_wait_spots[clampi(f_idx, 0, front_wait_spots.size() - 1)]
	return _get_base_slot_norm(team, slot_idx)


func _apply_team_anti_overlap(court: Array[String], team: String, active_pid: String, converging_blockers: Array[String] = [], pinned_pid: String = "") -> void:
	var n: int = mini(6, court.size())
	if n < 2:
		return
	var min_x: float = -1.00 if team == "home" else 0.07
	var max_x: float = -0.07 if team == "home" else 1.00
	for _iter in range(2):
		for i in range(n):
			var pi: String = court[i]
			if not _player_norm_pos.has(pi):
				continue
			var pos_i: Vector2 = _player_norm_pos[pi] as Vector2
			for j in range(i + 1, n):
				var pj: String = court[j]
				if not _player_norm_pos.has(pj):
					continue
				var pos_j: Vector2 = _player_norm_pos[pj] as Vector2
				# 2인 블로커는 ±18px 사전 분리 슬롯을 사용하므로 상호 밀어내기 진동 방지
				if converging_blockers.has(pi) and converging_blockers.has(pj):
					continue
				var min_rx: float = 0.16
				var min_ry: float = 0.18
				var dx: float = pos_j.x - pos_i.x
				var dy: float = pos_j.y - pos_i.y
				var ex: float = dx / min_rx
				var ey: float = dy / min_ry
				var ed: float = sqrt(ex * ex + ey * ey)
				# 데드존(0.95) 적용 + 프레임당 최대 밀어내기 상한(2.5px)으로 스냅/진동 차단
				if ed < 0.95:
					var push_dir: Vector2
					if ed > 0.001:
						push_dir = Vector2(ex / ed, ey / ed)
					else:
						push_dir = Vector2(0.0, 1.0 if ((i + j) % 2 == 0) else -1.0)
					var overlap: float = (0.95 - ed) * 0.35
					var sep: Vector2 = Vector2(push_dir.x * min_rx * overlap, push_dir.y * min_ry * overlap)
					var sep_len: float = Vector2(sep.x * 229.0, sep.y * 152.0).length()
					if sep_len > 2.5:
						sep *= (2.5 / sep_len)
					# 서버(pinned_pid)는 코트 경계 클램프·밀어내기 예외 처리
					var wi: float = 0.0 if pi == pinned_pid else (1.0 if pj == pinned_pid else (0.15 if pi == active_pid else (0.85 if pj == active_pid else 0.50)))
					var wj: float = 1.0 - wi
					if pi != pinned_pid:
						pos_i = Vector2(clampf(pos_i.x - sep.x * wi, min_x, max_x), clampf(pos_i.y - sep.y * wi, 0.12, 0.88))
						_player_norm_pos[pi] = pos_i
					if pj != pinned_pid:
						pos_j = Vector2(clampf(pos_j.x + sep.x * wj, min_x, max_x), clampf(pos_j.y + sep.y * wj, 0.12, 0.88))
						_player_norm_pos[pj] = pos_j


func _update_all_player_targets(delta: float) -> void:
	if engine == null or _showcase_frozen:
		return
	var h_court: Array[String] = engine.home_rot.get_active_court_ids(engine.players_db, engine.serving_team == "home")
	var a_court: Array[String] = engine.away_rot.get_active_court_ids(engine.players_db, engine.serving_team == "away")
	var b_type: String = str(_active_beat.get("type", ""))
	var b_team: String = str(_active_beat.get("team", ""))
	var b_actor: String = str(_active_beat.get("actor", ""))
	var b_target: String = str(_active_beat.get("target_actor", ""))
	var b_winner: String = str(_active_beat.get("winner", ""))
	var b_outcome: String = str(_active_beat.get("outcome", ""))
	var b_emg: bool = bool(_active_beat.get("is_emergency_set", false))
	var ball_cur: Vector2 = _ball_start_norm.lerp(_ball_target_norm, _ball_t)
	var spiker_ny: float = 0.5
	if b_type == "set":
		spiker_ny = _ball_target_norm.y
	elif b_type == "spike" and b_actor != "":
		spiker_ny = _get_player_norm_or_base(b_team, b_actor).y
	var blk_ref_beat: Dictionary = _active_beat
	if b_type == "set" and not _rally_queue.is_empty():
		var nxt: Dictionary = _rally_queue[0] as Dictionary
		if str(nxt.get("type", "")) == "spike":
			blk_ref_beat = nxt
	var is_live_rally: bool = _choreography_active and (b_type == "receive" or b_type == "dig" or b_type == "set" or b_type == "spike" or (b_type == "serve" and _beat_launched and _ball_t > 0.35))
	var blk_offset_norm: float = BLOCKER_SLOT_OFFSET_Y_PX / maxf(1.0, COURT_BOT_Y - COURT_TOP_Y)

	var teams: Array[Dictionary] = [
		{"team": "home", "court": h_court},
		{"team": "away", "court": a_court}
	]
	var in_celebration: bool = (not _reset_walk_active) and ((_celebration_timer > 0.0 and _celebration_team != "") or (_choreography_active and b_type == "score"))
	for t_info: Dictionary in teams:
		var team: String = str(t_info["team"])
		var court: Array[String] = t_info["court"] as Array[String]
		var sign_x: float = -1.0 if team == "home" else 1.0
		var setter_spot: Vector2 = _get_setter_spot_norm(team)
		var cur_set_spot: Vector2 = _active_set_spot_norm if (b_emg and team == b_team) else setter_spot
		var blk_plan: Dictionary = {}
		var conv_blockers: Array[String] = []
		if _choreography_active and not _reset_walk_active and team != b_team and (b_type == "set" or b_type == "spike"):
			blk_plan = _resolve_converging_blockers(team, court, spiker_ny, blk_ref_beat)
			conv_blockers = blk_plan.get("active", []) as Array[String]
		var rcv_form: Array = _active_beat.get("receive_formation", []) as Array
		var serve_rcv_pid: String = _assigned_serve_receiver_pid if _assigned_serve_receiver_pid != "" else b_target

		for slot_idx in range(mini(6, court.size())):
			var pid: String = court[slot_idx]
			var pdata: Dictionary = engine.players_db.get(pid, {}) as Dictionary
			var is_lib: bool = (str(pdata.get("pos", "")) == "L")
			var base: Vector2 = _get_rally_slot_norm(team, court, slot_idx, pid, is_live_rally)
			var tx: float = base.x
			var ty: float = base.y
			var move_spd: float = SPEED_WALK_PX

			var is_serving_wait_slot: bool = (team == engine.serving_team and slot_idx == 0 and not is_live_rally)
			if _reset_walk_active:
				# RESET_WALK 트랜지션: 다음 로테이션 기본 포메이션 위치로 자연스럽게 걸어 복귀 (서버는 엔드라인 외곽 ±28px)
				var next_slot: Vector2 = _get_base_slot_norm(team, slot_idx)
				if team == engine.serving_team and slot_idx == 0:
					next_slot = get_serve_zone_norm(team)
					move_spd = SERVE_WALK_SPEED_PX
				else:
					move_spd = SPEED_RESET_PX
				tx = next_slot.x
				ty = next_slot.y
			elif in_celebration:
				var c_team: String = _celebration_team if _celebration_team != "" else b_winner
				if team == c_team:
					var h_cx: float = -0.44 if team == "home" else 0.44
					var ang: float = (TAU / 6.0) * float(slot_idx) + 0.35
					tx = h_cx + cos(ang) * 0.16
					ty = 0.50 + sin(ang) * 0.21
					# 고정 세리머니 포즈 (4Hz block<->idle 깜빡임 제거)
					if not _player_motion.has(pid) and not _player_jumps.has(pid):
						_player_poses[pid] = "block" if (slot_idx % 2 == 0) else "idle"
			elif _choreography_active and b_type != "":
				if pid == b_actor:
					if b_type == "serve":
						var sz_n: Vector2 = _serve_zone_norm if (_serve_zone_pos != Vector2.ZERO and _serve_ready_team == team) else get_serve_zone_norm(team)
						tx = sz_n.x
						ty = sz_n.y
						move_spd = SERVE_WALK_SPEED_PX
					elif b_type == "receive" or b_type == "dig":
						tx = clampf(_ball_start_norm.x, -0.92, -0.14) if team == "home" else clampf(_ball_start_norm.x, 0.14, 0.92)
						ty = clampf(_ball_start_norm.y, 0.14, 0.86)
						move_spd = SPEED_CHASE_PX if b_type == "dig" else SPEED_COVER_PX
					elif b_type == "set":
						tx = cur_set_spot.x
						ty = cur_set_spot.y
						move_spd = SPEED_COVER_PX
					elif b_type == "spike":
						var is_back_act: bool = bool(_active_beat.get("is_back_attack", false))
						var is_dump_act: bool = bool(_active_beat.get("is_setter_dump", false))
						tx = (0.11 if is_dump_act else (0.38 if is_back_act else 0.15)) * sign_x
						ty = clampf(ty, 0.16, 0.84)
						move_spd = SPEED_CHASE_PX
				elif b_type == "serve" and team != b_team:
					# 서브 리시브: 담당 1명만 landing_pos로 이동, 나머지 5명은 자기 앵커에서 24px 이내 커버 이동만 허용
					if pid == serve_rcv_pid:
						tx = clampf(_ball_target_norm.x, -0.92, -0.16) if team == "home" else clampf(_ball_target_norm.x, 0.16, 0.92)
						ty = clampf(_ball_target_norm.y, 0.14, 0.86)
						move_spd = SPEED_CHASE_PX
					else:
						var anchor: Vector2 = _get_serve_receive_anchor_norm(team, court, rcv_form, pid, slot_idx)
						var raw_cover: Vector2 = Vector2(
							anchor.x,
							clampf(lerpf(anchor.y, _ball_target_norm.y, 0.14), 0.14, 0.86)
						)
						var clamped_cov: Vector2 = _clamp_cover_offset_px(anchor, raw_cover, COVER_CLAMP_PX)
						tx = clamped_cov.x
						ty = clamped_cov.y
						move_spd = SPEED_WALK_PX
				elif pid == b_target:
					if b_type == "receive" or b_type == "dig":
						tx = cur_set_spot.x
						ty = cur_set_spot.y
						move_spd = SPEED_CHASE_PX if b_emg else SPEED_COVER_PX
					elif b_type == "set":
						# 예측 어프로치: 토스 직후 타점으로 부드럽게 진입
						var approach_u: float = clampf((_ball_t - 0.15) / 0.85, 0.0, 1.0)
						var is_back_tgt: bool = bool(_active_beat.get("is_back_attack", false))
						tx = lerpf(0.56 if is_back_tgt else 0.36, 0.38 if is_back_tgt else 0.17, approach_u) * sign_x
						ty = clampf(lerpf(ty, spiker_ny, 0.80), 0.16, 0.84)
						if not is_back_tgt and absf(ty - cur_set_spot.y) < 0.14 and absf(tx - cur_set_spot.x) < 0.16:
							ty = 0.44 if cur_set_spot.y > 0.5 else 0.56
						move_spd = SPEED_CHASE_PX
					elif b_type == "spike" and b_outcome == "dug":
						# 스파이크 타격 즉시 예측 이동으로 낙하지점까지 선행 질주!
						tx = clampf(_ball_target_norm.x, -0.90, -0.18) if team == "home" else clampf(_ball_target_norm.x, 0.18, 0.90)
						ty = clampf(_ball_target_norm.y, 0.14, 0.86)
						move_spd = SPEED_CHASE_PX
				elif team == b_team and (b_type == "receive" or b_type == "dig" or b_type == "set") and slot_idx in [1, 2, 3]:
					tx = 0.35 * sign_x
					var lane_y: float = 0.84 if slot_idx == 1 else (0.48 if slot_idx == 2 else 0.16)
					if team == "away":
						lane_y = 1.0 - lane_y
					ty = lane_y
					move_spd = SPEED_COVER_PX
				elif team == b_team and (b_type == "set" or b_type == "spike"):
					tx = (0.48 if slot_idx in [1, 2, 3] else 0.58) * sign_x
					ty = clampf(lerpf(ty, spiker_ny, 0.25), 0.15, 0.85)
					move_spd = SPEED_COVER_PX
				elif team != b_team and (b_type == "set" or b_type == "spike") and slot_idx in [1, 2, 3]:
					# 2인 블로킹 슬롯 사전 분리: 메인(target_y - 18px) / 보조(target_y + 18px)
					var b_idx: int = conv_blockers.find(pid)
					if b_idx != -1:
						tx = 0.078 * sign_x
						if conv_blockers.size() <= 1:
							ty = clampf(spiker_ny, 0.14, 0.86)
						else:
							var main_y: float = clampf(spiker_ny - blk_offset_norm, 0.12, 0.88 - 2.0 * blk_offset_norm)
							ty = main_y if b_idx == 0 else (main_y + 2.0 * blk_offset_norm)
						move_spd = SPEED_BLOCK_PX
					elif bool(blk_plan.get("decoy_lured", false)) and pid == str(blk_plan.get("central_id", "")):
						tx = 0.09 * sign_x
						ty = 0.50
						move_spd = SPEED_COVER_PX
					else:
						tx = 0.30 * sign_x
						ty = clampf(lerpf(ty, 1.0 - spiker_ny, 0.30), 0.18, 0.82)
						move_spd = SPEED_COVER_PX
				elif team != b_team and (b_type == "set" or b_type == "spike") and slot_idx in [0, 4, 5]:
					var dist_to_lane: float = absf(base.y - spiker_ny)
					if dist_to_lane < 0.25:
						tx = 0.78 * sign_x
						ty = clampf(lerpf(base.y, spiker_ny, 0.22), 0.14, 0.86)
					elif dist_to_lane > 0.52:
						tx = 0.72 * sign_x
						ty = clampf(base.y + (spiker_ny - 0.5) * 0.22, 0.16, 0.84)
					else:
						tx = 0.64 * sign_x
						ty = clampf(lerpf(base.y, 0.5 + (0.5 - spiker_ny) * 0.30, 0.35), 0.18, 0.82)
					move_spd = SPEED_COVER_PX
				else:
					var cov_base: Vector2 = base
					var cov_desired: Vector2 = Vector2(
						clampf(tx * (0.90 if team == b_team else 1.03), -0.90, 0.90),
						clampf(ty + (ball_cur.y - 0.5) * 0.16, 0.13, 0.87)
					)
					var cov_clamped: Vector2 = _clamp_cover_offset_px(cov_base, cov_desired, COVER_CLAMP_PX)
					tx = cov_clamped.x
					ty = cov_clamped.y
					move_spd = SPEED_WALK_PX
			else:
				if is_serving_wait_slot:
					var idle_sz: Vector2 = get_serve_zone_norm(team)
					tx = idle_sz.x
					ty = idle_sz.y
					move_spd = SERVE_WALK_SPEED_PX
				else:
					move_spd = SPEED_WALK_PX

			# 리베로 고정 가드: 디그 다이빙 순간 외에는 절대 3m 어택라인 안쪽으로 넘어가지 않음
			var is_active_dig: bool = (pid == b_actor and b_type == "dig") or (pid == b_target and b_type == "spike" and b_outcome == "dug")
			if is_lib and not in_celebration and not is_active_dig and not _reset_walk_active:
				tx = minf(tx, -0.42) if team == "home" else maxf(tx, 0.42)

			var cur: Vector2 = (_player_norm_pos[pid] as Vector2) if _player_norm_pos.has(pid) else base
			_player_norm_pos[pid] = _move_norm_toward(cur, Vector2(tx, ty), move_spd, delta)

		if not in_celebration and not _reset_walk_active:
			var prio_pid: String = b_actor if team == b_team else (serve_rcv_pid if b_type == "serve" else b_target)
			var pinned_srv_pid: String = ""
			if not is_live_rally and team == engine.serving_team:
				pinned_srv_pid = b_actor if (b_type == "serve" and b_actor != "") else (court[0] if not court.is_empty() else "")
			_apply_team_anti_overlap(court, team, prio_pid, conv_blockers, pinned_srv_pid)


func _draw() -> void:
	var char_style: String = str(preset.get("char_style", "sd_chibi"))
	var shake_offset: Vector2 = Vector2.ZERO
	if _shake_timer > 0.0 and not _showcase_frozen:
		var ratio: float = _shake_timer / maxf(0.01, _shake_duration)
		var amp: float = _shake_intensity * ratio
		shake_offset = Vector2(
			sin(_anim_time * 88.0) * amp,
			cos(_anim_time * 113.0) * amp * 0.75
		)
	draw_set_transform(shake_offset, 0.0, Vector2.ONE)
	_draw_arena_backdrop(char_style)
	_draw_arena_ad_boards()
	_draw_court_surface(char_style)
	_draw_impact_ring(char_style)
	_draw_players_and_net(char_style)
	_draw_stadium_scoreboard()
	if not _timeout_active:
		_draw_player_nameplates()
		_draw_dig_fx()
		_draw_serve_routine_fx()
		_draw_ball_and_trajectory(char_style)
		_draw_particles()
	_draw_sideline_coaches()
	_draw_referee_and_stand()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _timeout_active:
		_draw_timeout_huddle_dialogue()
	else:
		_draw_dual_channel_callouts(char_style)
		_draw_celebration_bubbles()
	_draw_cutin_banner()


func _draw_particles() -> void:
	for pt_var in _particles:
		var pt: Dictionary = pt_var as Dictionary
		var p_pos: Vector2 = pt["pos"] as Vector2
		var p_sz: float = float(pt.get("size", 2.0))
		var alpha: float = clampf(float(pt.get("life", 0.1)) / maxf(0.01, float(pt.get("max_life", 0.2))), 0.0, 1.0)
		var col: Color = pt["color"] as Color
		draw_rect(Rect2(p_pos.x - p_sz * 0.5, p_pos.y - p_sz * 0.5, p_sz, p_sz), Color(col.r, col.g, col.b, alpha))


func _draw_cutin_banner() -> void:
	if _cutin_timer <= 0.0 or _cutin_title == "":
		return
	var prog: float = 1.0 - (_cutin_timer / maxf(0.01, _cutin_duration))
	var slide_x: float = 0.0
	var alpha: float = 1.0
	if prog < 0.16:
		slide_x = -260.0 * (1.0 - prog / 0.16)
		alpha = prog / 0.16
	elif prog > 0.80:
		slide_x = 260.0 * ((prog - 0.80) / 0.20)
		alpha = 1.0 - ((prog - 0.80) / 0.20)

	var y_top: float = 250.0
	var y_bot: float = 280.0
	var slant: float = 14.0
	var x0: float = 136.0 + slide_x
	var x1: float = 504.0 + slide_x
	var bg_poly: PackedVector2Array = PackedVector2Array([
		Vector2(x0 + slant, y_top),
		Vector2(x1 + slant, y_top),
		Vector2(x1 - slant, y_bot),
		Vector2(x0 - slant, y_bot)
	])
	var ac: Color = _cutin_color
	var strip_poly: PackedVector2Array = PackedVector2Array([
		Vector2(x0 + slant, y_top),
		Vector2(x0 + slant + 12.0, y_top),
		Vector2(x0 - slant + 12.0, y_bot),
		Vector2(x0 - slant, y_bot)
	])
	draw_colored_polygon(bg_poly, Color(0.075, 0.125, 0.22, 0.94 * alpha))
	draw_colored_polygon(strip_poly, Color(ac.r, ac.g, ac.b, alpha))
	draw_line(bg_poly[0], bg_poly[1], Color(ac.r, ac.g, ac.b, alpha), 2.0)
	draw_line(bg_poly[2], bg_poly[3], Color(ac.r, ac.g, ac.b, alpha), 2.0)

	if _cutin_player.is_empty():
		draw_string(_broadcast_font, Vector2(x0 + 26.0, y_top + 14.0), _cutin_title, HORIZONTAL_ALIGNMENT_LEFT, 330, 12, Color(ac.r, ac.g, ac.b, alpha))
		if _cutin_sub != "":
			draw_string(font_bold, Vector2(x0 + 26.0, y_top + 25.0), _cutin_sub, HORIZONTAL_ALIGNMENT_LEFT, 330, 9, Color(0.97, 0.98, 0.99, alpha))
	else:
		# 도트 규칙 + 등장 연출 #3-6: 사선 컷인 좌측 선수 확대 초상화(1x = 48px)
		var port_x: float = x0 + 36.0
		var port_y: float = y_bot + 1.0
		var vis_c: Dictionary = CourtRenderer.resolve_player_visual(_cutin_player)
		var role_c: String = str(_cutin_player.get("pos", "OH"))
		var j_col: Color = Color("#E11D48") if _cutin_away else Color("#2563EB")
		if role_c == "L":
			j_col = Color("#F59E0B") if _cutin_away else Color("#10B981")
		draw_sd_character_sprite(
			self, Vector2(port_x, port_y), j_col, j_col.darkened(0.3), Color.WHITE, DUNGREED_OUTLINE,
			vis_c["skin_col"] as Color, vis_c["hair_col"] as Color, (-1.0 if _cutin_away else 1.0), "spike", 2.0,
			int(vis_c["hair_style"]), int(vis_c["accessory"]), _anim_time, false, -1, 1.0, vis_c
		)
		draw_string(_broadcast_font, Vector2(x0 + 66.0, y_top + 14.0), _cutin_title, HORIZONTAL_ALIGNMENT_LEFT, 290, 12, Color(ac.r, ac.g, ac.b, alpha))
		if _cutin_sub != "":
			draw_string(font_bold, Vector2(x0 + 66.0, y_top + 25.0), _cutin_sub, HORIZONTAL_ALIGNMENT_LEFT, 290, 9, Color(0.97, 0.98, 0.99, alpha))


func _draw_arena_backdrop(char_style: String) -> void:
	var bg_outer: Color = preset["bg_outer"] as Color
	var bg_band: Color = preset["bg_band"] as Color
	draw_rect(Rect2(-280, -100, 1200, 560), bg_outer)

	if char_style == "retro_chibi":
		draw_rect(Rect2(-280, 32, 1200, 50), bg_band)
		draw_line(Vector2(-280, 82), Vector2(920, 82), Color("#C99E67"), 2.0)
		for wx in range(-220, 880, 96):
			draw_rect(Rect2(wx, 50, 52, 22), Color("#FFF7E4"))
			draw_rect(Rect2(wx, 50, 52, 22), Color("#1E3A5F"), false, 2.0)
	elif char_style == "arcade_16bit" or char_style == "sd_chibi":
		# 차분한 단색·미세 패널 체육관 벽면 (관중석 노이즈 제거 → 상단 배너·선수 가독성 최우선)
		draw_rect(Rect2(-280, 32, 1200, 56), Color("#1E293B"))
		draw_rect(Rect2(-280, 78, 1200, 8), Color("#263549"))
		draw_line(Vector2(-280, 78), Vector2(920, 78), Color("#334155"), 1.0)
		draw_line(Vector2(-280, 86), Vector2(920, 86), Color("#0F172A"), 2.0)
		for wx in range(-224, 896, 64):
			draw_rect(Rect2(wx, 44, 52, 28), Color("#233146"), false, 1.0)
	else:
		draw_rect(Rect2(-280, 32, 1200, 48), bg_band)
		for gx in range(-256, 896, 32):
			draw_line(Vector2(gx, 42), Vector2(gx, 320), Color("#1E293B55"), 1.0)
		for gy in range(42, 330, 32):
			draw_line(Vector2(-280, gy), Vector2(920, gy), Color("#1E293B55"), 1.0)


func _draw_court_surface(char_style: String) -> void:
	var apron: Color = preset["apron_color"] as Color
	var c_back: Color = preset["court_back"] as Color
	var c_front: Color = preset["court_front"] as Color
	var c_alt: Color = preset["court_plank_alt"] as Color
	var c_line: Color = preset["court_line"] as Color

	var apron_poly: PackedVector2Array = PackedVector2Array([
		_court_point(-1.17, -0.10),
		_court_point(1.17, -0.10),
		_court_point(1.17, 1.10),
		_court_point(-1.17, 1.10)
	])
	draw_colored_polygon(apron_poly, apron)

	var full_court: PackedVector2Array = PackedVector2Array([
		_court_point(-1.0, 0.0),
		_court_point(1.0, 0.0),
		_court_point(1.0, 1.0),
		_court_point(-1.0, 1.0)
	])
	draw_colored_polygon(full_court, c_back)

	# B안 감성의 따뜻한 마루 쪽매(Parquet) 스트라이프
	if char_style == "arcade_16bit" or char_style == "sd_chibi":
		for i in range(6):
			var y0: float = float(i) / 6.0
			var y1: float = (float(i) + 1.0) / 6.0
			if i % 2 == 1:
				var strip: PackedVector2Array = PackedVector2Array([
					_court_point(-1.0, y0),
					_court_point(1.0, y0),
					_court_point(1.0, y1),
					_court_point(-1.0, y1)
				])
				draw_colored_polygon(strip, c_alt)

	# 3m 어택존
	var front_zone: PackedVector2Array = PackedVector2Array([
		_court_point(-0.34, 0.0),
		_court_point(0.34, 0.0),
		_court_point(0.34, 1.0),
		_court_point(-0.34, 1.0)
	])
	draw_colored_polygon(front_zone, c_front)

	if char_style == "modern_tactical":
		var wm_col: Color = preset["court_watermark"] as Color
		for nx in [-0.50, 0.50]:
			draw_line(_court_point(nx, 0.0), _court_point(nx, 1.0), wm_col, 1.0)
		for ny in [0.33, 0.67]:
			draw_line(_court_point(-1.0, ny), _court_point(1.0, ny), wm_col, 1.0)
		for idx in range(6):
			var hp: Vector2 = _court_point(HOME_SLOT_COORDS[idx].x, HOME_SLOT_COORDS[idx].y)
			draw_string(font_bold, hp + Vector2(-4, 4), str(idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, wm_col)
			var ap: Vector2 = _court_point(-HOME_SLOT_COORDS[idx].x, 1.0 - HOME_SLOT_COORDS[idx].y)
			draw_string(font_bold, ap + Vector2(-4, 4), str(idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, wm_col)

	var lw: float = 2.0 if char_style != "modern_tactical" else 1.5
	var tl: Vector2 = _court_point(-1.0, 0.0)
	var tr: Vector2 = _court_point(1.0, 0.0)
	var br: Vector2 = _court_point(1.0, 1.0)
	var bl: Vector2 = _court_point(-1.0, 1.0)
	draw_line(tl, tr, c_line, lw)
	draw_line(tr, br, c_line, lw)
	draw_line(br, bl, c_line, lw)
	draw_line(bl, tl, c_line, lw)

	# 3m 어택라인 & 센터라인
	draw_line(_court_point(-0.34, 0.0), _court_point(-0.34, 1.0), c_line, lw)
	draw_line(_court_point(0.34, 0.0), _court_point(0.34, 1.0), c_line, lw)
	draw_line(_court_point(0.0, 0.0), _court_point(0.0, 1.0), c_line, lw)


func _draw_players_and_net(char_style: String) -> void:
	_last_drawn_players.clear()
	_nameplate_items.clear()
	_placed_nameplates = [
		Rect2(CENTER_X - 28.0, 248.0, 56.0, 44.0),
		Rect2(_home_coach_x - 24.0, 246.0, 48.0, 46.0),
		Rect2(_away_coach_x - 24.0, 246.0, 48.0, 46.0)
	]
	if _timeout_active:
		_placed_nameplates.append(Rect2(72.0, 224.0, 56.0, 62.0))
		_placed_nameplates.append(Rect2(512.0, 224.0, 56.0, 62.0))
	var h_court: Array[String] = []
	var a_court: Array[String] = []
	var h_serving: bool = true
	var target_pid: String = ""

	if engine != null:
		h_serving = (engine.serving_team == "home")
		h_court = engine.home_rot.get_active_court_ids(engine.players_db, h_serving)
		a_court = engine.away_rot.get_active_court_ids(engine.players_db, not h_serving)

		# 목적타 서브 지정 시 상대 후위(0, 4, 5) 중 최저 리시브 선수 탐색
		if not _timeout_active and str(engine.tactics.get("serve", "auto")) == "target" and a_court.size() >= 6:
			var min_rcv: float = 999.0
			for b_idx in [0, 4, 5]:
				var cand: String = a_court[b_idx]
				var rcv_val: float = engine.get_effective_stat(cand, "rcv")
				if rcv_val < min_rcv:
					min_rcv = rcv_val
					target_pid = cand

	var draw_list: Array[Dictionary] = []
	for idx in range(mini(6, h_court.size())):
		var pid: String = h_court[idx]
		var pos: Vector2
		if _timeout_active:
			pos = _timeout_gather_pos.get(pid, _timeout_huddle_pos.get(pid, _get_slot_screen_pos("home", idx, pid))) as Vector2
		else:
			pos = _get_slot_screen_pos("home", idx, pid)
		draw_list.append({"kind": "player", "team": "home", "pid": pid, "pos": pos, "slot": idx, "weak_blk": false, "is_target": false})

	for idx in range(mini(6, a_court.size())):
		var pid: String = a_court[idx]
		var pos: Vector2
		if _timeout_active:
			pos = _timeout_gather_pos.get(pid, _timeout_away_huddle_pos.get(pid, _get_slot_screen_pos("away", idx, pid))) as Vector2
		else:
			pos = _get_slot_screen_pos("away", idx, pid)
		var is_front: bool = (idx == 1 or idx == 2 or idx == 3)
		var weak_blk: bool = (not _timeout_active) and is_front and engine != null and engine.get_effective_stat(pid, "blk") < 55.0
		draw_list.append({
			"kind": "player",
			"team": "away",
			"pid": pid,
			"pos": pos,
			"slot": idx,
			"weak_blk": weak_blk,
			"is_target": (pid == target_pid)
		})

	# 서브 비트: 리베로 교체 등으로 서버가 활성 코트 목록에 없어도 반드시 그린다
	if not _timeout_active and str(_active_beat.get("type", "")) == "serve":
		var srv_team: String = str(_active_beat.get("team", "home"))
		var srv_pid: String = str(_active_beat.get("actor", ""))
		var srv_court: Array[String] = h_court if srv_team == "home" else a_court
		if srv_pid != "" and not srv_court.has(srv_pid):
			var srv_norm: Vector2 = (_player_norm_pos[srv_pid] as Vector2) if _player_norm_pos.has(srv_pid) else Vector2(-1.09 if srv_team == "home" else 1.09, 0.5)
			draw_list.append({"kind": "player", "team": srv_team, "pid": srv_pid, "pos": _court_point(srv_norm.x, srv_norm.y), "slot": 0, "weak_blk": false, "is_target": false})

	if _timeout_active:
		for mp_var in _timeout_moppers:
			var mp: Dictionary = mp_var as Dictionary
			draw_list.append({
				"kind": "mopper",
				"pos": Vector2(float(mp.get("x", 240.0)), float(mp.get("base_y", 180.0))),
				"mopper": mp
			})

	draw_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["pos"] as Vector2).y < (b["pos"] as Vector2).y
	)
	_last_drawn_players.clear()
	for it in draw_list:
		if str(it.get("kind", "player")) == "player":
			_last_drawn_players.append(it)

	var net_mid_y: float = (COURT_TOP_Y + COURT_BOT_Y) * 0.5
	var net_drawn: bool = false
	for item in draw_list:
		var p_vec: Vector2 = item["pos"] as Vector2
		if not net_drawn and p_vec.y > net_mid_y:
			_draw_net(char_style)
			net_drawn = true
		if str(item.get("kind", "player")) == "mopper":
			_draw_single_mopper(item["mopper"] as Dictionary)
		else:
			_draw_single_player(
				char_style,
				str(item["team"]),
				str(item["pid"]),
				p_vec,
				bool(item["weak_blk"]),
				bool(item["is_target"])
			)

	if not net_drawn:
		_draw_net(char_style)


func _draw_net(char_style: String) -> void:
	var top_pt: Vector2 = _court_point(0.0, 0.0)
	var bot_pt: Vector2 = _court_point(0.0, 1.0)
	var net_h: float = 34.0
	var post_col: Color = preset["net_post"] as Color
	var mesh_col: Color = preset["net_mesh"] as Color
	var tape_col: Color = preset["net_tape"] as Color

	draw_line(top_pt, top_pt - Vector2(0, net_h + 4), post_col, 3.0)
	draw_line(bot_pt, bot_pt - Vector2(0, net_h + 4), post_col, 3.0)

	var net_top_y_0: Vector2 = top_pt - Vector2(0, net_h)
	var net_top_y_1: Vector2 = bot_pt - Vector2(0, net_h)
	var net_bot_y_0: Vector2 = top_pt - Vector2(0, 12.0)
	var net_bot_y_1: Vector2 = bot_pt - Vector2(0, 12.0)

	var net_poly: PackedVector2Array = PackedVector2Array([net_top_y_0, net_bot_y_0, net_bot_y_1, net_top_y_1])
	draw_colored_polygon(net_poly, Color(mesh_col.r, mesh_col.g, mesh_col.b, 0.22))

	var h_steps: int = 4
	for i in range(h_steps + 1):
		var t: float = float(i) / float(h_steps)
		draw_line(net_top_y_0.lerp(net_bot_y_0, t), net_top_y_1.lerp(net_bot_y_1, t), mesh_col, 1.0)
	var v_steps: int = 12
	for j in range(v_steps + 1):
		var t2: float = float(j) / float(v_steps)
		draw_line(net_top_y_0.lerp(net_top_y_1, t2), net_bot_y_0.lerp(net_bot_y_1, t2), mesh_col, 1.0)

	draw_line(net_top_y_0, net_top_y_1, tape_col, 3.0 if char_style != "modern_tactical" else 2.0)
	draw_line(net_top_y_0, net_top_y_0 - Vector2(0, 10), Color("#EF4444"), 2.0)
	draw_line(net_top_y_1, net_top_y_1 - Vector2(0, 10), Color("#EF4444"), 2.0)


func _draw_single_player(
	char_style: String,
	team: String,
	pid: String,
	base_pos: Vector2,
	weak_blk: bool,
	is_target: bool
) -> void:
	var pdata: Dictionary = (engine.players_db.get(pid, {}) as Dictionary) if engine != null else {}
	var role: String = str(pdata.get("pos", "OH"))
	var stamina: float = float(pdata.get("stamina", 100.0))
	var shake: int = int(pdata.get("shake_gauge", 0))
	var is_libero: bool = (role == "L")

	var jersey_col: Color
	var highlight_col: Color
	var shadow_col: Color
	var trim_col: Color
	var outline_col: Color
	if team == "home":
		jersey_col = (preset["home_libero"] as Color) if is_libero else (preset["home_primary"] as Color)
		highlight_col = preset["home_highlight"] as Color
		shadow_col = preset["home_shadow"] as Color
		trim_col = preset["home_trim"] as Color
		outline_col = (preset["home_libero_outline"] as Color) if is_libero else (preset["home_outline"] as Color)
	else:
		jersey_col = (preset["away_libero"] as Color) if is_libero else (preset["away_primary"] as Color)
		highlight_col = preset["away_highlight"] as Color
		shadow_col = preset["away_shadow"] as Color
		trim_col = preset["away_trim"] as Color
		outline_col = (preset["away_libero_outline"] as Color) if is_libero else (preset["away_outline"] as Color)

	var pid_hash: int = abs(pid.hash())
	var vis: Dictionary = CourtRenderer.resolve_player_visual(pdata)
	var skin_col: Color = vis["skin_col"] as Color
	var hair_col: Color = vis["hair_col"] as Color
	var hair_style: int = int(vis["hair_style"])
	var accessory: int = int(vis["accessory"])
	var j_num: String = str(int(pdata.get("num", (pid_hash % 18) + 1)))

	var jump_h: float = 0.0 if _timeout_active else float(_player_jumps.get(pid, 0.0))
	var pose: String = "idle" if _timeout_active else str(_player_poses.get(pid, "idle"))
	var idle_bob: float = roundf(sin((_timeout_anim_time if _timeout_active else _anim_time) * 5.0 + float(pid_hash % 7)) * 1.0) if jump_h <= 0.1 else 0.0
	# 좌우 반전(flip_h / dir_x) 데드존(12px): 네트 앞 공 통과 시 매 프레임 깜빡임 차단
	var default_dir: float = 1.0 if team == "home" else -1.0
	var dir_x: float = float(_player_facing.get(pid, default_dir))
	if _timeout_active:
		if team == "home":
			dir_x = 1.0 if base_pos.x < 98.0 else -1.0
		elif team == "away":
			dir_x = 1.0 if base_pos.x < 542.0 else -1.0
	elif _celebration_timer > 0.0 and team == _celebration_team:
		var c_pt: Vector2 = _court_point(-0.44 if team == "home" else 0.44, 0.50)
		if absf(c_pt.x - base_pos.x) > FACING_DEADZONE_PX:
			dir_x = 1.0 if base_pos.x <= c_pt.x else -1.0
	elif _ball_active and _choreography_active:
		var ball_ground: Vector2 = _ball_start.lerp(_ball_target, clampf(_ball_t, 0.0, 1.0))
		if absf(ball_ground.x - base_pos.x) > FACING_DEADZONE_PX:
			dir_x = 1.0 if ball_ground.x > base_pos.x else -1.0
	else:
		dir_x = default_dir
	if pid != "":
		_player_facing[pid] = dir_x

	# 선택된 선수 하이라이트 링
	if pid != "" and pid == selected_player_id:
		draw_arc(base_pos + Vector2(0, 1), 10.5, 0.0, TAU, 18, Color("#38BDF8"), 1.5)

	var dig_lunge: Vector2 = Vector2.ZERO
	if not _timeout_active and _player_dig_slides.has(pid):
		var sl_d: Dictionary = _player_dig_slides[pid] as Dictionary
		var sl_u: float = clampf(float(sl_d.get("timer", 0.0)) / maxf(0.01, float(sl_d.get("max_time", 0.44))), 0.0, 1.0)
		var sl_dir: Vector2 = sl_d.get("dir", Vector2.ZERO) as Vector2
		var lunge_amp: float = sin(sl_u * PI) * 14.0
		dig_lunge = sl_dir * lunge_amp + Vector2(0.0, sin(sl_u * PI) * 3.0)
		# 디그 슬라이딩 궤적: 바닥 자국 + 속도선 3줄
		draw_line(base_pos - sl_dir * 20.0, base_pos + dig_lunge, Color(1.0, 0.98, 0.90, 0.65 * sl_u), 3.5)
		for ln_i in range(3):
			var ln_off: Vector2 = Vector2(0.0, -4.0 - float(ln_i) * 5.0)
			draw_line(base_pos - sl_dir * (16.0 + float(ln_i) * 5.0) + ln_off, base_pos + dig_lunge + ln_off, Color(0.22, 0.74, 0.97, 0.50 * sl_u), 2.0)
		# 몸 던진 선수 강조 링
		draw_arc(base_pos + dig_lunge + Vector2(0.0, -6.0), 13.0 + sin(sl_u * PI) * 4.0, 0.0, TAU, 20, Color(0.20, 0.83, 0.60, 0.75 * sl_u), 2.0)
		pose = "dig"

	# 바닥 그림자
	var draw_foot: Vector2 = base_pos + dig_lunge
	var shadow_scale: float = clampf(1.0 - jump_h * 0.025, 0.55, 1.0)
	draw_rect(Rect2(draw_foot.x - 6.0 * shadow_scale, draw_foot.y - 1.0, 12.0 * shadow_scale, 2.5), Color(0, 0, 0, 0.28))
	draw_rect(Rect2(draw_foot.x - 4.0 * shadow_scale, draw_foot.y - 1.5, 8.0 * shadow_scale, 3.5), Color(0, 0, 0, 0.18))

	var pos: Vector2 = draw_foot + Vector2(0.0, -jump_h + idle_bob)

	if char_style == "sd_chibi":
		# --- 최종 확정: 외부 48px 스프라이트 시트 우선 + 미존재 시 던그리드 코드 도트 폴백 ---
		var sd_pos: Vector2 = draw_foot + Vector2(0.0, -jump_h)
		var sprite_frame: int = 0
		if role == "L":
			sprite_frame = 3
		elif pose == "block":
			sprite_frame = 2
		elif pose == "receive" or pose == "dig":
			sprite_frame = 3
		elif team == "away":
			if role == "MB" or role == "OP" or (pid_hash % 2) == 0:
				sprite_frame = 2
			else:
				sprite_frame = 1 if (hair_style % 2) == 1 else 0
		else:
			sprite_frame = 0 if (accessory == 1 or (hair_style % 2) == 0) else 1

		var h_scale: float = float(vis.get("height_scale", 1.0))
		CourtRenderer.draw_sd_character_sprite(
			self,
			sd_pos,
			jersey_col,
			shadow_col,
			trim_col,
			outline_col,
			skin_col,
			hair_col,
			dir_x,
			pose,
			h_scale,
			hair_style,
			accessory,
			_anim_time + float(pid_hash % 13) * 0.45,
			false,
			sprite_frame,
			1.0,
			vis
		)

		# 발밑 얇은 체력 바
		var stam_ratio: float = clampf(stamina / 100.0, 0.08, 1.0)
		var stam_col: Color = Color("#22C55E") if stamina >= 60.0 else (Color("#F59E0B") if stamina >= 40.0 else Color("#EF4444"))
		draw_rect(Rect2(base_pos.x - 7.0, base_pos.y + 3.0, 14.0, 2.0), Color("#1E293BCC"))
		draw_rect(Rect2(base_pos.x - 7.0, base_pos.y + 3.0, 14.0 * stam_ratio, 2.0), stam_col)

		# 이름표는 Y-정렬 패스 중 수집 후 _draw_player_nameplates()에서 겹침 회피 솔버로 일괄 렌더
		var hide_np_team: String = "away" if _timeout_req_team == "home" else "home"
		if not (_timeout_active and team == hide_np_team):
			_draw_inline_player_nameplate(team, role, str(pdata.get("name", pid)), base_pos, jump_h, pid)

		# 4종 픽셀 상태 아이콘 (탈진 / 흔들림 / 블록약점 / 목적타)
		_draw_sd_status_icons(sd_pos, base_pos, stamina, shake, weak_blk, is_target)

	elif char_style == "retro_chibi":
		draw_rect(Rect2(pos.x - 5, pos.y - 6, 10, 6), outline_col)
		draw_rect(Rect2(pos.x - 4, pos.y - 5, 3, 4), Color("#1E293B"))
		draw_rect(Rect2(pos.x + 1, pos.y - 5, 3, 4), Color("#1E293B"))
		draw_rect(Rect2(pos.x - 4, pos.y - 2, 3, 2), Color("#FFFFFF"))
		draw_rect(Rect2(pos.x + 1, pos.y - 2, 3, 2), Color("#FFFFFF"))
		draw_rect(Rect2(pos.x - 6, pos.y - 15, 12, 10), outline_col)
		draw_rect(Rect2(pos.x - 5, pos.y - 14, 10, 8), jersey_col)
		draw_rect(Rect2(pos.x - 5, pos.y - 14, 10, 2), trim_col)
		var arm_y2: float = pos.y - 18.0 if (pose == "spike" or pose == "block") else pos.y - 13.0
		draw_rect(Rect2(pos.x + dir_x * 4.0 - 1.0, arm_y2, 4, 4), outline_col)
		draw_rect(Rect2(pos.x + dir_x * 4.0, arm_y2 + 1.0, 2, 2), skin_col)
		draw_rect(Rect2(pos.x - 7, pos.y - 27, 14, 12), outline_col)
		draw_rect(Rect2(pos.x - 6, pos.y - 26, 12, 10), skin_col)
		draw_rect(Rect2(pos.x - 6, pos.y - 26, 12, 4), hair_col)
		draw_rect(Rect2(pos.x - 5, pos.y - 20, 2, 2), Color("#F472B6"))
		draw_rect(Rect2(pos.x + 3, pos.y - 20, 2, 2), Color("#F472B6"))
		var eye_x2: float = pos.x + dir_x * 2.0
		draw_rect(Rect2(eye_x2 - 2, pos.y - 21, 2, 2), outline_col)
		draw_rect(Rect2(eye_x2 + 1, pos.y - 21, 2, 2), outline_col)
		draw_string(font_bold, pos + Vector2(-4, -8), j_num, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, trim_col)
		if shake >= 70:
			_draw_shake_icon(pos + Vector2(6, -32))
	elif char_style == "arcade_16bit":
		if jump_h > 4.0:
			draw_line(pos + Vector2(-4, 2), pos + Vector2(-4, 10), Color("#F8FAFC88"), 1.0)
			draw_line(pos + Vector2(4, 2), pos + Vector2(4, 10), Color("#F8FAFC88"), 1.0)
		draw_rect(Rect2(pos.x - 5, pos.y - 10, 10, 10), outline_col)
		draw_rect(Rect2(pos.x - 4, pos.y - 9, 3, 8), shadow_col)
		draw_rect(Rect2(pos.x + 1, pos.y - 9, 3, 8), shadow_col)
		draw_rect(Rect2(pos.x - 4, pos.y - 6, 3, 2), Color("#E2E8F0"))
		draw_rect(Rect2(pos.x + 1, pos.y - 6, 3, 2), Color("#E2E8F0"))
		draw_rect(Rect2(pos.x - 4, pos.y - 2, 3, 2), trim_col)
		draw_rect(Rect2(pos.x + 1, pos.y - 2, 3, 2), trim_col)
		draw_rect(Rect2(pos.x - 6, pos.y - 21, 12, 12), outline_col)
		draw_rect(Rect2(pos.x - 5, pos.y - 20, 10, 10), jersey_col)
		draw_rect(Rect2(pos.x - 5, pos.y - 20, 4, 10), highlight_col)
		draw_rect(Rect2(pos.x + 2, pos.y - 20, 3, 10), shadow_col)
		draw_rect(Rect2(pos.x - 1, pos.y - 20, 2, 10), trim_col)
		var arm_top: float = pos.y - 25.0 if (pose == "spike" or pose == "block" or pose == "set") else pos.y - 19.0
		draw_rect(Rect2(pos.x + dir_x * 5.0 - 1.0, arm_top, 4, 6), outline_col)
		draw_rect(Rect2(pos.x + dir_x * 5.0, arm_top + 1.0, 2, 4), skin_col)
		draw_rect(Rect2(pos.x - 4, pos.y - 30, 8, 9), outline_col)
		draw_rect(Rect2(pos.x - 3, pos.y - 29, 6, 7), skin_col)
		draw_rect(Rect2(pos.x - 3, pos.y - 29, 6, 3), hair_col)
		draw_rect(Rect2(pos.x - 2, pos.y - 29, 2, 1), Color("#FFFFFF66"))
		draw_rect(Rect2(pos.x + dir_x * 1.0, pos.y - 25, 2, 1), outline_col)
		draw_string(font_bold, pos + Vector2(-4, -8), j_num, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, trim_col)
		if shake >= 70:
			_draw_shake_icon(pos + Vector2(6, -32))
	else:
		draw_rect(Rect2(pos.x - 4, pos.y - 8, 8, 8), outline_col)
		draw_rect(Rect2(pos.x - 3, pos.y - 7, 2, 6), Color("#1E293B"))
		draw_rect(Rect2(pos.x + 1, pos.y - 7, 2, 6), Color("#1E293B"))
		draw_rect(Rect2(pos.x - 3, pos.y - 2, 2, 2), trim_col)
		draw_rect(Rect2(pos.x + 1, pos.y - 2, 2, 2), trim_col)
		draw_rect(Rect2(pos.x - 5, pos.y - 18, 10, 10), outline_col)
		draw_rect(Rect2(pos.x - 4, pos.y - 17, 8, 8), jersey_col)
		draw_rect(Rect2(pos.x - 4, pos.y - 17, 8, 2), highlight_col)
		var c_arm_y: float = pos.y - 22.0 if (pose == "spike" or pose == "block") else pos.y - 17.0
		draw_rect(Rect2(pos.x + dir_x * 4.0, c_arm_y, 3, 5), outline_col)
		draw_rect(Rect2(pos.x + dir_x * 4.0 + 0.5, c_arm_y + 1.0, 2, 3), skin_col)
		draw_rect(Rect2(pos.x - 5, pos.y - 27, 10, 9), outline_col)
		draw_rect(Rect2(pos.x - 4, pos.y - 26, 8, 7), skin_col)
		draw_rect(Rect2(pos.x - 4, pos.y - 26, 8, 3), hair_col)
		draw_rect(Rect2(pos.x + dir_x * 1.5, pos.y - 22, 1.5, 1.5), outline_col)
		var bar_w: float = 12.0
		var stam_ratio_c: float = clampf(stamina / 100.0, 0.1, 1.0)
		var bar_col_c: Color = Color("#22C55E") if stamina >= 60.0 else (Color("#F59E0B") if stamina >= 40.0 else Color("#EF4444"))
		draw_rect(Rect2(base_pos.x - 6.0, base_pos.y + 2.0, bar_w, 2.0), Color("#0F172ACC"))
		draw_rect(Rect2(base_pos.x - 6.0, base_pos.y + 2.0, bar_w * stam_ratio_c, 2.0), bar_col_c)
		draw_string(font_bold, base_pos + Vector2(-5, -29 - jump_h), role, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#E2E8F0CC"))


func _draw_sd_status_icons(
	pos: Vector2,
	base_pos: Vector2,
	stamina: float,
	shake: int,
	weak_blk: bool,
	is_target: bool
) -> void:
	# 1. 탈진 (물방울 💦)
	if stamina < 40.0:
		var sx: float = pos.x - 13.0
		var sy: float = pos.y - 23.0
		draw_rect(Rect2(sx + 1, sy, 2, 2), Color("#38BDF8"))
		draw_rect(Rect2(sx, sy + 2, 4, 3), Color("#0EA5E9"))
		draw_rect(Rect2(sx + 1, sy + 3, 1, 1), Color("#E0F2FE"))

	# 2. 흔들림 (보라·적색 소용돌이 🌀)
	if shake >= 70:
		_draw_shake_icon(pos + Vector2(8.0, -27.0))

	# 3. 블록 약점 (깨진 방패 🛡️💔)
	if weak_blk:
		var bx: float = pos.x - 14.0
		var by: float = pos.y - 13.0
		draw_rect(Rect2(bx, by, 6, 5), Color("#F59E0B"))
		draw_rect(Rect2(bx + 1, by + 5, 4, 2), Color("#D97706"))
		draw_line(Vector2(bx + 1, by + 1), Vector2(bx + 4, by + 5), Color("#DC2626"), 1.5)

	# 4. 목적타 타겟 (붉은 과녁 🎯)
	if is_target:
		var tc: Vector2 = base_pos + Vector2(0.0, -13.0)
		draw_arc(tc, 11.0, 0.0, TAU, 16, Color("#EF4444"), 1.2)
		draw_arc(tc, 7.0, 0.0, TAU, 12, Color("#FCA5A5"), 1.0)
		draw_line(tc + Vector2(-13, 0), tc + Vector2(-9, 0), Color("#EF4444"), 1.2)
		draw_line(tc + Vector2(9, 0), tc + Vector2(13, 0), Color("#EF4444"), 1.2)
		draw_line(tc + Vector2(0, -13), tc + Vector2(0, -9), Color("#EF4444"), 1.2)
		draw_line(tc + Vector2(0, 9), tc + Vector2(0, 13), Color("#EF4444"), 1.2)


func _draw_shake_icon(top_left: Vector2) -> void:
	draw_rect(Rect2(top_left, Vector2(7, 7)), Color("#7F1D1D"))
	draw_rect(Rect2(top_left + Vector2(1, 1), Vector2(5, 5)), Color("#EF4444"))
	draw_rect(Rect2(top_left + Vector2(2, 2), Vector2(3, 3)), Color("#C084FC"))
	draw_rect(Rect2(top_left + Vector2(3, 3), Vector2(1, 1)), Color("#FFFFFF"))


func _ease_ball_t(raw_t: float, fast: bool) -> float:
	var c: float = clampf(raw_t, 0.0, 1.0)
	if fast:
		return clampf(1.0 - pow(1.0 - c, 2.6), 0.0, 1.0)
	return clampf(1.0 - pow(1.0 - c, 1.55), 0.0, 1.0)


func _ball_height_at(t_ease: float) -> float:
	return lerpf(_ball_start_z, _ball_end_z, t_ease) + 4.0 * _ball_peak * t_ease * (1.0 - t_ease)


func _draw_dig_fx() -> void:
	# 디그 지점 임팩트 링 + 십자 마커 (공이 닿는 순간이 보이게)
	if _dig_fx_timer <= 0.0:
		return
	var u: float = clampf(1.0 - _dig_fx_timer / maxf(0.01, _dig_fx_max), 0.0, 1.0)
	var alpha: float = (1.0 - u) * 0.9
	var ring_r: float = 6.0 + u * 20.0
	draw_arc(_dig_fx_pos + Vector2(0.0, -4.0), ring_r, 0.0, TAU, 24, Color(0.20, 0.83, 0.60, alpha), 2.5)
	draw_arc(_dig_fx_pos + Vector2(0.0, -4.0), ring_r * 0.55, 0.0, TAU, 18, Color(1.0, 1.0, 1.0, alpha * 0.8), 1.5)
	for ang_i in range(4):
		var ang: float = float(ang_i) * PI * 0.5 + 0.4
		var dir_v: Vector2 = Vector2(cos(ang), sin(ang) * 0.6)
		draw_line(_dig_fx_pos + Vector2(0.0, -4.0) + dir_v * (ring_r + 2.0), _dig_fx_pos + Vector2(0.0, -4.0) + dir_v * (ring_r + 7.0), Color(0.20, 0.83, 0.60, alpha), 2.0)


func _draw_serve_routine_fx() -> void:
	if _serve_routine.is_empty() or float(_serve_routine.get("timer", 0.0)) <= 0.0:
		return
	var pt: Vector2 = _serve_routine.get("pt", Vector2.ZERO) as Vector2
	var kind: String = str(_serve_routine.get("kind", "bounce"))
	var max_t: float = maxf(0.01, float(_serve_routine.get("max_time", 0.9)))
	var elapsed: float = max_t - float(_serve_routine.get("timer", 0.0))
	var fade: float = clampf(elapsed / 0.15, 0.0, 1.0) * clampf(float(_serve_routine.get("timer", 0.0)) / 0.15, 0.0, 1.0)
	# 서버 발밑 준비 링
	draw_arc(pt + Vector2(0.0, 1.0), 12.0 + sin(elapsed * 6.0) * 1.5, 0.0, TAU, 20, Color(0.98, 0.80, 0.08, 0.65 * fade), 1.8)
	if kind == "breath":
		# 심호흡: 머리 위로 퍼지는 링
		var br: float = 6.0 + fmod(elapsed * 14.0, 12.0)
		draw_arc(pt + Vector2(0.0, -24.0), br, 0.0, TAU, 18, Color(0.56, 0.85, 0.98, 0.55 * fade), 1.5)
	elif kind == "hair":
		# 머리 넘기기: 머리 위 반짝임
		for sp_i in range(3):
			var sp: Vector2 = pt + Vector2(-8.0 + float(sp_i) * 8.0, -30.0 - absf(sin(elapsed * 8.0 + float(sp_i))) * 4.0)
			draw_line(sp + Vector2(-3.0, 0.0), sp + Vector2(3.0, 0.0), Color(0.99, 0.88, 0.28, 0.9 * fade), 1.5)
			draw_line(sp + Vector2(0.0, -3.0), sp + Vector2(0.0, 3.0), Color(0.99, 0.88, 0.28, 0.9 * fade), 1.5)
	elif kind == "uniform":
		# 유니폼 정리: 몸통 양쪽 당김선
		var tug: float = sin(elapsed * 10.0) * 2.0
		draw_line(pt + Vector2(-9.0, -12.0 + tug), pt + Vector2(-5.0, -9.0), Color(1.0, 1.0, 1.0, 0.8 * fade), 1.5)
		draw_line(pt + Vector2(9.0, -12.0 - tug), pt + Vector2(5.0, -9.0), Color(1.0, 1.0, 1.0, 0.8 * fade), 1.5)
	elif kind == "spin":
		# 공 돌리기: 손 위 회전 궤적
		draw_arc(pt + Vector2(0.0, -16.0), 9.0, elapsed * 9.0, elapsed * 9.0 + PI * 1.3, 14, Color(0.98, 0.80, 0.08, 0.85 * fade), 2.0)
	# 루틴 이름표
	var label: String = _serve_routine_label(kind)
	if label != "" and playback_speed < 2.9:
		var tw: float = font_bold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 8.0
		var bx: float = clampf(pt.x - tw * 0.5, 4.0, 636.0 - tw)
		draw_rect(Rect2(bx, pt.y - 46.0, tw, 11.0), Color(0.06, 0.09, 0.16, 0.78 * fade))
		draw_string(font_bold, Vector2(bx + 4.0, pt.y - 38.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1.0, 1.0, 1.0, fade))


func _draw_ball_and_trajectory(char_style: String) -> void:
	var ground_pos: Vector2
	var z_h: float
	var is_windup: bool = (_choreography_active and not _beat_launched and _ball_active and not _bounce_active)
	if _bounce_active:
		ground_pos = _bounce_start.lerp(_bounce_target, _bounce_t)
		z_h = 4.0 * _bounce_peak * _bounce_t * (1.0 - _bounce_t)
	elif is_windup:
		var actor: String = str(_active_beat.get("actor", ""))
		var team: String = str(_active_beat.get("team", "home"))
		var actor_pt: Vector2 = _find_player_screen_pos(team, actor) if actor != "" else _ball_start
		var pre_u: float = clampf((_beat_duration - _beat_timer) / maxf(0.01, _beat_launch_delay), 0.0, 1.0)
		ground_pos = actor_pt
		if str(_active_beat.get("type", "")) == "serve" and _serve_ready_waiting:
			z_h = 11.0
		elif str(_active_beat.get("type", "")) == "serve" and not _serve_routine.is_empty() and float(_serve_routine.get("timer", 0.0)) > 0.0:
			# 루틴 중: 공은 서버 손에. 종류별 공 움직임
			var r_kind: String = str(_serve_routine.get("kind", "bounce"))
			var r_elapsed: float = float(_serve_routine.get("max_time", 0.9)) - float(_serve_routine.get("timer", 0.0))
			if r_kind == "bounce":
				z_h = 3.0 + absf(sin(r_elapsed * 9.0)) * 11.0
				ground_pos = actor_pt + Vector2((10.0 if team == "home" else -10.0), 2.0)
			elif r_kind == "breath":
				z_h = 13.0 + sin(r_elapsed * 3.4) * 2.5
			elif r_kind == "spin":
				z_h = 15.0 + absf(sin(r_elapsed * 7.0)) * 3.0
			else:
				z_h = 12.0 + sin(r_elapsed * 4.0) * 1.5
		elif str(_active_beat.get("type", "")) == "serve":
			# 토스 궤적: 11px에서 부드럽게 서브 타점(23px)까지 상승 후 손끝 접점과 직결
			var c_srv_w: Dictionary = _player_ball_contact(team, actor, actor_pt, "serve")
			ground_pos = c_srv_w["ground"] as Vector2
			z_h = lerpf(11.0, float(c_srv_w["z"]), sin(pre_u * PI * 0.5))
		else:
			# 폴백 스파이크: 스파이크 타점에 정밀 대기
			var c_spk_w: Dictionary = _player_ball_contact(team, actor, actor_pt, "spike")
			ground_pos = c_spk_w["ground"] as Vector2
			z_h = float(c_spk_w["z"])
	else:
		# 빠른 출발 · 끝에서 감속(Ease-Out) + 연속 공중 높이 보간(start_z -> end_z + arc)
		var t_ease: float = _ease_ball_t(_ball_t, _ball_fast)
		ground_pos = _ball_start.lerp(_ball_target, t_ease)
		z_h = _ball_height_at(t_ease)

	var ball_pos: Vector2 = Vector2(roundf(ground_pos.x), roundf(ground_pos.y - z_h))
	var sh_scale: float = clampf(1.0 - z_h * 0.008, 0.45, 1.0)
	draw_circle(ground_pos, 6.4 * sh_scale, Color(0, 0, 0, 0.34))

	if not _bounce_active and not is_windup:
		if _ball_fast and _ball_active and _ball_t < 0.72:
			# 강스파이크/서브 초반 고속 구간 픽셀 스미어(Smear) 잔상
			var prev_t: float = maxf(0.0, _ball_t - 0.065)
			var te2: float = _ease_ball_t(prev_t, true)
			var smear_pos: Vector2 = _ball_start.lerp(_ball_target, te2) - Vector2(0.0, _ball_height_at(te2))
			var mid_smear: Vector2 = ball_pos.lerp(smear_pos, 0.5)
			draw_rect(Rect2(roundf(smear_pos.x) - 4.0, roundf(smear_pos.y) - 3.0, 8.0, 6.0), Color("#FEF08A88"))
			draw_rect(Rect2(roundf(mid_smear.x) - 5.0, roundf(mid_smear.y) - 4.0, 10.0, 8.0), Color("#FFFFFFAA"))
		if char_style == "retro_chibi":
			for i in range(1, 6):
				var pt_t: float = _ease_ball_t(maxf(0.0, _ball_t - float(i) * 0.07), _ball_fast)
				var b_p: Vector2 = _ball_start.lerp(_ball_target, pt_t) - Vector2(0.0, _ball_height_at(pt_t))
				draw_circle(b_p, 2.0, Color("#FFFBF0CC"))
		elif char_style == "arcade_16bit" or char_style == "sd_chibi":
			for i in range(1, 4):
				var pt_t: float = _ease_ball_t(maxf(0.0, _ball_t - float(i) * 0.06), _ball_fast)
				var b_p: Vector2 = _ball_start.lerp(_ball_target, pt_t) - Vector2(0.0, _ball_height_at(pt_t))
				draw_circle(b_p, 4.8 - float(i) * 0.9, Color(0.98, 0.80, 0.08, 0.40 - float(i) * 0.09))
		else:
			for i in range(8):
				var st_t: float = _ease_ball_t(float(i) / 8.0, _ball_fast)
				var b_p: Vector2 = _ball_start.lerp(_ball_target, st_t) - Vector2(0.0, _ball_height_at(st_t))
				draw_circle(b_p, 1.8, Color("#38BDF888"))
			draw_arc(_ball_target, 9.0, 0.0, TAU, 16, Color("#38BDF8AA"), 1.2)

	# 배구공 본체 (1.5배 확대: 시인성 확보)
	draw_circle(ball_pos, 7.8, Color("#0F172A"))
	draw_circle(ball_pos, 6.4, Color("#FFFFFF"))
	draw_rect(Rect2(ball_pos.x - 4.5, ball_pos.y - 3.0, 4.5, 6.0), Color("#2563EB"))
	draw_rect(Rect2(ball_pos.x, ball_pos.y - 1.5, 4.5, 4.5), Color("#FACC15"))
	draw_line(ball_pos + Vector2(-4.5, -1.0), ball_pos + Vector2(4.5, -1.0), Color("#0F172A"), 1.0)
	draw_line(ball_pos + Vector2(0.0, -5.5), ball_pos + Vector2(0.0, 5.5), Color("#0F172A"), 1.0)


func _short_player_name(raw_name: String) -> String:
	var s: String = raw_name.strip_edges()
	if s.length() <= 4:
		return s
	return s.substr(0, 4)


func _draw_inline_player_nameplate(team: String, role: String, raw_name: String, base_pos: Vector2, _jump_h: float, pid: String = "") -> void:
	var sname: String = _short_player_name(raw_name)
	var pos_code: String = role.strip_edges().to_upper()
	if pos_code == "":
		pos_code = "OH"
	var draw_txt: String = sname if sname != "" else pos_code
	var f_sz: int = 6
	var pos_sz: Vector2 = font_bold.get_string_size(pos_code, HORIZONTAL_ALIGNMENT_LEFT, -1, f_sz)
	var name_sz: Vector2 = font_bold.get_string_size(draw_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, f_sz)
	var gap: float = 2.5 if sname != "" else 0.0
	var pill_w: float = pos_sz.x + gap + (name_sz.x if sname != "" else 0.0) + 6.0
	var pill_h: float = 9.0
	var rx: float = clampf(base_pos.x - pill_w * 0.5, 10.0, 630.0 - pill_w)
	var ry: float = clampf(base_pos.y + 5.5, 82.0, 276.0)
	_nameplate_items.append({
		"pid": pid,
		"team": team,
		"role": pos_code,
		"pos_w": pos_sz.x,
		"text": sname,
		"rect": Rect2(rx, ry, pill_w, pill_h),
		"active": false,
		"alpha": NameplateOverlapSolver.NORMAL_ALPHA
	})


func _draw_player_nameplates() -> void:
	if _nameplate_items.is_empty():
		return
	var active_pid: String = str(_active_beat.get("actor", "")) if _choreography_active else ""
	NameplateOverlapSolver.resolve_rect_overlaps(_nameplate_items, active_pid, selected_player_id, 82.0, 278.0)

	# 일반 이름표 먼저, 활성(공 터치/선택) 이름표는 최상단에 그려 가시성 보장
	for pass_idx in range(2):
		var want_active: bool = (pass_idx == 1)
		for item in _nameplate_items:
			var is_act: bool = bool(item.get("active", false))
			if is_act != want_active:
				continue
			var r: Rect2 = item["rect"] as Rect2
			var role: String = str(item.get("role", "OH"))
			var pos_w: float = float(item.get("pos_w", 8.0))
			var sname: String = str(item.get("text", ""))
			var alpha: float = float(item.get("alpha", NameplateOverlapSolver.NORMAL_ALPHA))
			var pos_col: Color = LockerHubFormatter.get_position_color(role)
			var team: String = str(item.get("team", "home"))
			var rim_col: Color = Color("#F5B731") if (str(item.get("pid", "")) == selected_player_id and selected_player_id != "") else (
				Color("#22B8CF") if is_act else Color(0.12, 0.09, 0.14, 0.72 * alpha)
			)
			var bg_a: float = 0.94 if is_act else 0.62
			draw_rect(r, Color(0.06, 0.09, 0.15, bg_a))
			draw_rect(r, rim_col, false, 1.0)
			# 컬러 포지션 글자(1~2자) + 흰색 짧은 이름 (예: S 박지현, OP 이채원)
			var p_col_a: Color = Color(pos_col.r, pos_col.g, pos_col.b, minf(1.0, alpha + 0.18))
			draw_string(font_bold, Vector2(r.position.x + 3.0, r.position.y + 7.0), role, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, p_col_a)
			if sname != "":
				var txt_col: Color = Color(0.95, 0.96, 0.98, alpha) if not is_act else (Color("#FFFFFF") if team == "home" else Color("#FFE4E6"))
				draw_string(font_bold, Vector2(r.position.x + 3.0 + pos_w + 2.5, r.position.y + 7.0), sname, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, txt_col)


func _draw_stadium_scoreboard() -> void:
	# [2-C] 코트 상단 중앙 도트 LED 전광판 — RALLY 카운트 제거, SET N + 현재 세트 점수(04 : 04) 선명 표기
	# SET POINT / MATCH POINT 상황일 때만 테두리와 상단 작은 라벨을 강조
	var bw: float = 136.0
	var bh: float = 34.0
	var bx: float = CENTER_X - bw * 0.5
	var by: float = 40.0

	var set_n: int = _disp_set_num
	var h_sc: int = _disp_home_score
	var a_sc: int = _disp_away_score
	var h_sets: int = _disp_home_sets
	var a_sets: int = _disp_away_sets
	var target_pts: int = 15 if set_n >= 5 else 25

	var h_sp: bool = (h_sc >= target_pts - 1 and h_sc > a_sc)
	var a_sp: bool = (a_sc >= target_pts - 1 and a_sc > h_sc)
	var is_match_pt: bool = (h_sp and h_sets >= 2) or (a_sp and a_sets >= 2)
	var is_set_pt: bool = (not is_match_pt) and (h_sp or a_sp)

	var border_col: Color = Color("#1E1624")
	var accent_col: Color = Color("#2B4268")
	var top_txt: String = "SET %d" % set_n
	var top_col: Color = Color("#94A3B8")
	if is_match_pt:
		border_col = Color("#F5B731")
		accent_col = Color("#F5B731")
		top_txt = "MATCH POINT · SET %d" % set_n
		top_col = Color("#F5B731")
	elif is_set_pt:
		border_col = Color("#F9691A")
		accent_col = Color("#F9691A")
		top_txt = "SET POINT · SET %d" % set_n
		top_col = Color("#FF9A4D")

	var board_rect: Rect2 = Rect2(bx, by, bw, bh)
	draw_rect(board_rect, Color("#0A1220"))
	draw_rect(board_rect, border_col, false, 2.0)
	draw_rect(Rect2(bx + 2.0, by + 2.0, bw - 4.0, 9.0), Color("#14223B"))
	if not is_match_pt and not is_set_pt:
		draw_rect(Rect2(bx + 2.0, by + 11.0, bw - 4.0, 1.0), accent_col)
	# 좌/우 팀 컬러 사이드 도트 바
	draw_rect(Rect2(bx + 2.0, by + 12.0, 3.0, bh - 14.0), Color("#22B8CF"))
	draw_rect(Rect2(bx + bw - 5.0, by + 12.0, 3.0, bh - 14.0), Color("#E04848"))

	# 미세 도트 LED 매트릭스 질감
	for gy in range(int(by) + 14, int(by + bh) - 3, 4):
		draw_rect(Rect2(bx + 6.0, float(gy), bw - 12.0, 1.0), Color(1.0, 1.0, 1.0, 0.03))

	# 상단 작은 라벨 (SET N / SET POINT / MATCH POINT)
	var top_w: float = font_bold.get_string_size(top_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
	draw_string(font_bold, Vector2(CENTER_X - top_w * 0.5, by + 8.5), top_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, top_col)

	# 득점 순간 해당 팀 숫자 플래시 강조
	var flash_u: float = clampf(_score_flash_timer / 0.65, 0.0, 1.0)
	var h_flash: bool = (_score_flash_team == "home" and flash_u > 0.0)
	var a_flash: bool = (_score_flash_team == "away" and flash_u > 0.0)

	if h_flash:
		draw_rect(Rect2(bx + 10.0, by + 13.0, 44.0, 18.0), Color(0.13, 0.72, 0.81, 0.36 * flash_u))
	if a_flash:
		draw_rect(Rect2(bx + bw - 54.0, by + 13.0, 44.0, 18.0), Color(0.88, 0.28, 0.28, 0.36 * flash_u))

	var h_col: Color = Color("#FFFFFF").lerp(Color("#FDE047"), flash_u * 0.55) if h_flash else Color("#4DE2F7")
	var a_col: Color = Color("#FFFFFF").lerp(Color("#FDE047"), flash_u * 0.55) if a_flash else Color("#F26D6D")

	var h_str: String = "%02d" % h_sc
	var a_str: String = "%02d" % a_sc
	draw_string(_broadcast_font, Vector2(bx + 10.0, by + 29.0), h_str, HORIZONTAL_ALIGNMENT_CENTER, 46.0, 15, h_col)
	draw_string(_broadcast_font, Vector2(CENTER_X - 8.0, by + 28.0), ":", HORIZONTAL_ALIGNMENT_CENTER, 16.0, 14, Color("#94A3B8"))
	draw_string(_broadcast_font, Vector2(bx + bw - 56.0, by + 29.0), a_str, HORIZONTAL_ALIGNMENT_CENTER, 46.0, 15, a_col)


func _ensure_ad_banner_textures() -> void:
	if _ad_banner_checked:
		return
	_ad_banner_checked = true
	_ad_banner_textures.clear()
	for i in range(1, 5):
		var p: String = "res://assets/ui/ad_banner_%d.png" % i
		if ResourceLoader.exists(p):
			_ad_banner_textures.append(load(p))
		else:
			_ad_banner_textures.append(null)


func _draw_arena_ad_boards() -> void:
	_ensure_ad_banner_textures()
	var ads: Array[Dictionary] = [
		{"rect": Rect2(34.0, 52.0, 102.0, 24.0), "bg": Color("#13233F"), "stripe": Color("#38BDF8"), "title": "PIXEL VOLLEY", "sub": "PRO LEAGUE"},
		{"rect": Rect2(146.0, 52.0, 102.0, 24.0), "bg": Color("#2A1624"), "stripe": Color("#F97316"), "title": "RALLY SPORTS", "sub": "COURT GEAR"},
		{"rect": Rect2(392.0, 52.0, 102.0, 24.0), "bg": Color("#0F292E"), "stripe": Color("#10B981"), "title": "SKY ARENA", "sub": "OFFICIAL"},
		{"rect": Rect2(504.0, 52.0, 102.0, 24.0), "bg": Color("#1E1B3A"), "stripe": Color("#A855F7"), "title": "DK SOFT", "sub": "MANAGER"}
	]
	for idx in range(ads.size()):
		var ad: Dictionary = ads[idx]
		var r: Rect2 = ad["rect"] as Rect2
		var bg: Color = ad["bg"] as Color
		var st: Color = ad["stripe"] as Color
		# 바닥 A-프레임 받침 + 본체
		draw_rect(Rect2(r.position.x + 2.0, r.position.y + r.size.y, r.size.x - 4.0, 3.0), Color("#0F172A99"))
		draw_rect(r, Color("#0F172A"))
		draw_rect(Rect2(r.position.x + 1.5, r.position.y + 1.5, r.size.x - 3.0, r.size.y - 3.0), bg)
		draw_rect(Rect2(r.position.x + 1.5, r.position.y + 1.5, 5.0, r.size.y - 3.0), st)
		draw_rect(Rect2(r.position.x + 1.5, r.position.y + 1.5, r.size.x - 3.0, 2.0), st.lightened(0.25))
		draw_rect(r, Color("#475569"), false, 1.0)
		var tex: Variant = _ad_banner_textures[idx] if idx < _ad_banner_textures.size() else null
		if tex is Texture2D:
			draw_texture_rect(tex as Texture2D, Rect2(r.position.x + 2.0, r.position.y + 2.0, r.size.x - 4.0, r.size.y - 4.0), false)
		else:
			draw_string(font_bold, Vector2(r.position.x + 11.0, r.position.y + 12.5), str(ad["title"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#F8FAFC"))
			draw_string(font_bold, Vector2(r.position.x + 11.0, r.position.y + 20.5), str(ad["sub"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 6, st.lightened(0.3))


func _draw_referee_and_stand() -> void:
	# 코트 하단 정중앙(x=320)에 뒤통수 + 양팔 수평 시그널이 보이는 SD 주심 배치
	var ref_x: float = CENTER_X
	var ref_y: float = 276.0
	var is_sig: bool = (not _timeout_active) and (_ref_signal_timer > 0.0 and _ref_signal_team != "")
	var sig_dir: float = -1.0 if _ref_signal_team == "home" else 1.0
	var hop_y: float = -absf(sin(_anim_time * 8.0)) * 1.5 if is_sig else 0.0

	# 바닥 그림자
	draw_rect(Rect2(ref_x - 7.0, ref_y - 1.0, 14.0, 3.0), Color(0, 0, 0, 0.30))

	var ay: float = ref_y + hop_y
	# 하체(네이비 심판 바지 + 운동화, 1.5등신 체급 맞춤)
	draw_rect(Rect2(ref_x - 5.0, ay - 7.0, 10.0, 7.0), DUNGREED_OUTLINE)
	draw_rect(Rect2(ref_x - 4.0, ay - 6.0, 3.5, 4.0), Color("#1E293B"))
	draw_rect(Rect2(ref_x + 0.5, ay - 6.0, 3.5, 4.0), Color("#1E293B"))
	draw_rect(Rect2(ref_x - 4.0, ay - 2.0, 3.5, 1.5), Color("#E2E8F0"))
	draw_rect(Rect2(ref_x + 0.5, ay - 2.0, 3.5, 1.5), Color("#E2E8F0"))

	# 양팔 (대기 시 몸통 옆, 득점 시그널 시 득점 팀 방향으로 수평 길게 뻗기)
	if is_sig:
		var arm_x0: float = ref_x + sig_dir * 5.0
		var arm_x1: float = ref_x + sig_dir * 17.0
		var left_ax: float = minf(arm_x0, arm_x1)
		draw_rect(Rect2(left_ax - 1.0, ay - 15.0, 14.0, 4.5), DUNGREED_OUTLINE)
		draw_rect(Rect2(left_ax, ay - 14.0, 10.0, 2.5), Color("#F8FAFC"))
		draw_rect(Rect2(arm_x1 - (2.0 if sig_dir > 0.0 else 0.0), ay - 14.0, 3.0, 2.5), Color("#F6C9A5"))
		# 반대팔은 살짝 아래로 내린 균형 포즈
		var opp_dir: float = -sig_dir
		draw_rect(Rect2(ref_x + opp_dir * 6.0 - 2.0, ay - 14.0, 4.0, 7.0), DUNGREED_OUTLINE)
		draw_rect(Rect2(ref_x + opp_dir * 6.0 - 1.0, ay - 13.0, 2.0, 4.0), Color("#F8FAFC"))
		draw_rect(Rect2(ref_x + opp_dir * 6.0 - 1.0, ay - 9.0, 2.0, 1.5), Color("#F6C9A5"))
		# 뻗은 손 끝 방향 LED 화살표 하이라이트
		var pulse_x: float = ref_x + sig_dir * (20.0 + sin(_anim_time * 14.0) * 1.5)
		draw_line(Vector2(pulse_x, ay - 12.8), Vector2(pulse_x + sig_dir * 5.0, ay - 12.8), DUNGREED_OUTLINE, 3.5)
		draw_line(Vector2(pulse_x, ay - 12.8), Vector2(pulse_x + sig_dir * 5.0, ay - 12.8), Color("#FACC15"), 2.0)
	else:
		for sx_dir in [-1.0, 1.0]:
			draw_rect(Rect2(ref_x + sx_dir * 6.0 - 2.0, ay - 14.0, 4.0, 7.0), DUNGREED_OUTLINE)
			draw_rect(Rect2(ref_x + sx_dir * 6.0 - 1.0, ay - 13.0, 2.0, 4.0), Color("#F8FAFC"))
			draw_rect(Rect2(ref_x + sx_dir * 6.0 - 1.0, ay - 9.0, 2.0, 1.5), Color("#F6C9A5"))

	# 상체 (뒷모습 심판 흰색/실버 줄무늬 셔츠 + 네이비 칼라)
	draw_rect(Rect2(ref_x - 6.0, ay - 16.0, 12.0, 10.0), DUNGREED_OUTLINE)
	draw_rect(Rect2(ref_x - 5.0, ay - 15.0, 10.0, 8.0), Color("#F8FAFC"))
	draw_rect(Rect2(ref_x - 3.0, ay - 15.0, 1.5, 8.0), Color("#CBD5E1"))
	draw_rect(Rect2(ref_x + 1.5, ay - 15.0, 1.5, 8.0), Color("#CBD5E1"))
	draw_rect(Rect2(ref_x - 4.0, ay - 15.0, 8.0, 2.0), Color("#1E293B"))

	# 뒷모습 큰 머리 (1.5등신 비율 + 뒷목/귀 피부톤 + 짙은 머리카락 뒤통수, 눈코입 없음)
	draw_rect(Rect2(ref_x - 3.0, ay - 16.5, 6.0, 2.0), Color("#F6C9A5"))
	draw_rect(Rect2(ref_x - 8.0, ay - 26.5, 16.0, 11.5), DUNGREED_OUTLINE)
	draw_rect(Rect2(ref_x - 7.0, ay - 25.5, 14.0, 9.5), Color("#1E2430"))
	draw_rect(Rect2(ref_x - 5.0, ay - 25.5, 10.0, 3.0), Color("#334155"))
	draw_rect(Rect2(ref_x - 6.0, ay - 18.0, 12.0, 2.0), Color("#0F172A"))
	# 좌우 귀 디테일 + 흰색 심판 호루라기 끈
	draw_rect(Rect2(ref_x - 8.5, ay - 21.0, 2.0, 2.5), Color("#F6C9A5"))
	draw_rect(Rect2(ref_x + 6.5, ay - 21.0, 2.0, 2.5), Color("#F6C9A5"))
	draw_rect(Rect2(ref_x - 1.5, ay - 17.5, 3.0, 1.5), Color("#E2E8F0"))

	# 발밑 주심 배지
	draw_rect(Rect2(ref_x - 14.0, ref_y + 2.0, 28.0, 9.5), Color(0.06, 0.10, 0.19, 0.88))
	draw_rect(Rect2(ref_x - 14.0, ref_y + 2.0, 2.5, 9.5), Color("#FACC15"))
	draw_string(font_bold, Vector2(ref_x - 9.0, ref_y + 9.5), "주심", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#F8FAFC"))


func _draw_sideline_coaches() -> void:
	# 1. 좌하단 홈 감독 (작전타임 시 허들 앞 (98, 258)로 이동, 평시 좌우 순찰)
	var h_x: float = _timeout_home_coach_cur.x if _timeout_active else _home_coach_x
	var c_y: float = _timeout_home_coach_cur.y if _timeout_active else 276.0
	var h_dir: float = 1.0 if _timeout_active else _home_coach_dir
	var h_hop: float = -absf(sin(_anim_time * 9.0)) * 2.5 if (not _timeout_active and _coach_pose == "cheer" and _coach_pose_timer > 0.0) else 0.0
	var h_pose: String = "set" if (_timeout_active and _timeout_bubble_step != 1) else ("block" if (_coach_pose == "cheer" and _coach_pose_timer > 0.0) else ("receive" if (_coach_pose == "frustrated" and _coach_pose_timer > 0.0) else "idle"))
	var h_col: Color = (preset["home_primary"] as Color).darkened(0.18)
	var h_shad: Color = preset["home_shadow"] as Color
	CourtRenderer.draw_sd_character_sprite(
		self,
		Vector2(h_x, c_y + h_hop),
		h_col,
		h_shad,
		Color("#FFFFFF"),
		DUNGREED_OUTLINE,
		Color("#F6C9A5"),
		Color("#1E2430"),
		h_dir,
		h_pose,
		1.12,
		2,
		2,
		_timeout_anim_time if _timeout_active else _anim_time,
		true
	)
	# 작은 작전판 소품
	var cb_x: float = h_x + (7.0 if h_dir >= 0.0 else -12.0)
	draw_rect(Rect2(cb_x, c_y + h_hop - 12.0, 5.0, 6.0), DUNGREED_OUTLINE)
	draw_rect(Rect2(cb_x + 1.0, c_y + h_hop - 11.0, 3.0, 4.0), Color("#E2A45E"))
	# 발밑 홈 감독 배지
	draw_rect(Rect2(h_x - 16.0, c_y + 2.0, 32.0, 10.0), Color(0.06, 0.10, 0.19, 0.88))
	draw_rect(Rect2(h_x - 16.0, c_y + 2.0, 2.5, 10.0), Color("#38BDF8"))
	draw_string(font_bold, Vector2(h_x - 11.0, c_y + 10.0), "홈 감독", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#F8FAFC"))

	if not _timeout_active and _coach_callout_timer > 0.0 and _coach_callout_text != "":
		var c_alpha: float = 1.0 if _showcase_frozen else clampf(_coach_callout_timer / 0.25, 0.0, 1.0)
		_draw_speech_bubble(Vector2(h_x, c_y + h_hop - 29.0), _coach_callout_text, Color("#0284C7"), Color("#38BDF8"), Color("#0F172A"), c_alpha, 8)

	# 2. 우하단 원정 감독 (작전타임 시 허들 앞 (542, 258)로 이동, 평시 우하단 순찰)
	var a_x: float = _timeout_away_coach_cur.x if _timeout_active else _away_coach_x
	var a_y: float = _timeout_away_coach_cur.y if _timeout_active else 276.0
	var a_hop: float = -absf(sin(_anim_time * 9.0 + 0.6)) * 2.5 if (not _timeout_active and _away_coach_pose == "cheer" and _away_coach_pose_timer > 0.0) else 0.0
	var a_pose: String = "set" if (_timeout_active and _timeout_req_team == "away" and _timeout_bubble_step != 1) else ("block" if (not _timeout_active and _away_coach_pose == "cheer" and _away_coach_pose_timer > 0.0) else ("receive" if (not _timeout_active and _away_coach_pose == "frustrated" and _away_coach_pose_timer > 0.0) else "idle"))
	var a_col: Color = (preset["away_primary"] as Color).darkened(0.18)
	var a_shad: Color = preset["away_shadow"] as Color
	CourtRenderer.draw_sd_character_sprite(
		self,
		Vector2(a_x, a_y + a_hop),
		a_col,
		a_shad,
		Color("#FFFFFF"),
		DUNGREED_OUTLINE,
		Color("#EAB38A"),
		Color("#5C3622"),
		_away_coach_dir,
		a_pose,
		1.12,
		1,
		0,
		_anim_time + 0.4,
		true
	)
	var acb_x: float = a_x + (7.0 if _away_coach_dir >= 0.0 else -12.0)
	draw_rect(Rect2(acb_x, a_y + a_hop - 12.0, 5.0, 6.0), DUNGREED_OUTLINE)
	draw_rect(Rect2(acb_x + 1.0, a_y + a_hop - 11.0, 3.0, 4.0), Color("#E2A45E"))
	draw_rect(Rect2(a_x - 18.0, a_y + 2.0, 36.0, 10.0), Color(0.06, 0.10, 0.19, 0.88))
	draw_rect(Rect2(a_x - 18.0, a_y + 2.0, 2.5, 10.0), Color("#FB7185"))
	draw_string(font_bold, Vector2(a_x - 13.0, a_y + 10.0), "원정 감독", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#F8FAFC"))

	if not _timeout_active and _away_coach_callout_timer > 0.0 and _away_coach_callout_text != "":
		var ac_alpha: float = 1.0 if _showcase_frozen else clampf(_away_coach_callout_timer / 0.25, 0.0, 1.0)
		_draw_speech_bubble(Vector2(a_x, a_y + a_hop - 29.0), _away_coach_callout_text, Color("#E11D48"), Color("#FB7185"), Color("#0F172A"), ac_alpha, 8)


func _draw_impact_ring(char_style: String) -> void:
	if _impact_timer <= 0.0:
		return
	var alpha: float = clampf(_impact_timer / 0.55, 0.0, 1.0)
	var radius: float = 6.0 + (1.0 - alpha) * 12.0
	var ring_col: Color = Color(1.0, 0.92, 0.4, alpha) if char_style != "modern_tactical" else Color(0.22, 0.74, 0.97, alpha)
	draw_arc(_impact_pos, radius, 0.0, TAU, 18, ring_col, 2.0)
	if _impact_text != "":
		draw_string(font_bold, _impact_pos + Vector2(-12, -10), _impact_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#EF4444"))


func _draw_speech_bubble(
	anchor: Vector2,
	txt: String,
	border_col: Color,
	accent_col: Color,
	txt_col: Color,
	alpha: float = 1.0,
	f_sz: int = 7,
	placed_boxes: Array[Rect2] = []
) -> Rect2:
	var use_sz: int = mini(f_sz, 7)
	var txt_size: Vector2 = font_bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, use_sz)
	var pw: float = txt_size.x + 9.0
	var ph: float = float(use_sz) + 5.0
	var px: float = clampf(anchor.x - pw * 0.5, 10.0, 630.0 - pw)
	var py: float = clampf(anchor.y - ph - 4.0, 42.0, 266.0)
	var rect: Rect2 = Rect2(px, py, pw, ph)
	for pb in placed_boxes:
		if rect.intersects(pb):
			rect.position.y = maxf(42.0, pb.position.y - ph - 3.0)
	var tip_x: float = clampf(anchor.x, rect.position.x + 5.0, rect.position.x + rect.size.x - 5.0)
	var tip_y: float = rect.position.y + rect.size.y
	var bg_col: Color = Color(1.0, 0.992, 0.968, 0.93 * alpha)
	var bd: Color = Color(border_col.r, border_col.g, border_col.b, alpha)
	var ac: Color = Color(accent_col.r, accent_col.g, accent_col.b, alpha)
	var fg: Color = Color(txt_col.r, txt_col.g, txt_col.b, alpha)

	draw_rect(rect, bg_col)
	draw_rect(Rect2(rect.position.x, rect.position.y, 2.0, rect.size.y), ac)
	draw_rect(rect, bd, false, 1.0)
	var tri: PackedVector2Array = PackedVector2Array([
		Vector2(tip_x - 2.5, tip_y - 0.5),
		Vector2(tip_x + 2.5, tip_y - 0.5),
		Vector2(tip_x, tip_y + 3.5)
	])
	draw_colored_polygon(tri, bg_col)
	draw_line(tri[0], tri[2], bd, 1.0)
	draw_line(tri[1], tri[2], bd, 1.0)
	draw_string(font_bold, Vector2(rect.position.x + 5.0, rect.position.y + float(use_sz) + 2.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, use_sz, fg)
	return rect


func _draw_single_mopper(mp: Dictionary) -> void:
	var mx: float = float(mp.get("x", 240.0))
	var my: float = float(mp.get("base_y", 180.0))
	var mdir: float = float(mp.get("dir", 1.0))
	var bob: float = absf(sin(_timeout_anim_time * 9.0 + float(mp.get("phase", 0.0)))) * 1.2
	var m_pos: Vector2 = Vector2(mx, my)

	# 바닥 물기 닦임 궤적 & 그림자
	draw_line(Vector2(mx - mdir * 16.0, my + 1.0), Vector2(mx + mdir * 8.0, my + 1.0), Color("#E0F2FE88"), 2.0)
	draw_rect(Rect2(mx - 6.0, my - 1.0, 12.0, 2.5), Color(0, 0, 0, 0.25))

	CourtRenderer.draw_sd_character_sprite(
		self,
		Vector2(mx, my - bob),
		mp.get("shirt", Color("#0D9488")) as Color,
		Color("#1E293B"),
		Color("#FFFFFF"),
		DUNGREED_OUTLINE,
		Color("#F6C9A5"),
		mp.get("hair_col", Color("#1E2430")) as Color,
		mdir,
		"receive",
		0.90,
		int(mp.get("hair", 0)),
		0,
		_timeout_anim_time,
		true
	)

	# 픽셀 대걸레(자루 + 마이크로화이버 패드)
	var hand_pt: Vector2 = Vector2(mx + mdir * 5.0, my - bob - 11.0)
	var mop_foot: Vector2 = Vector2(mx + mdir * 14.0, my)
	draw_line(hand_pt, mop_foot, DUNGREED_OUTLINE, 2.5)
	draw_line(hand_pt, mop_foot, Color("#CBD5E1"), 1.2)
	draw_rect(Rect2(mop_foot.x - 5.0, mop_foot.y - 2.0, 10.0, 3.5), DUNGREED_OUTLINE)
	draw_rect(Rect2(mop_foot.x - 4.0, mop_foot.y - 1.0, 8.0, 2.0), Color("#E0F2FE"))


func _draw_timeout_huddle_dialogue() -> void:
	if not _timeout_active:
		return
	var scripts: Array[Dictionary] = [
		{"coach": "모여! 지금 리시브 라인 좀 더 붙자!", "player": "네! 수비 간격 좁힐게요!"},
		{"coach": "세터! 상대 미들 역동작을 노려!", "player": "알겠습니다, 속공 섞을게요!"},
		{"coach": "체력 아끼지 말고 집중해서 몰아치자!", "player": "할 수 있습니다! 파이팅!"}
	]
	var cur: Dictionary = scripts[_timeout_bubble_step % scripts.size()]
	var placed: Array[Rect2] = []
	if _timeout_req_team == "away":
		var ac_box: Rect2 = _draw_speech_bubble(
			_timeout_away_coach_cur + Vector2(0.0, -30.0),
			str(cur["coach"]),
			Color("#E11D48"),
			Color("#FB7185"),
			Color("#0F172A"),
			1.0,
			8,
			placed
		)
		placed.append(ac_box)
		if not _timeout_away_pids.is_empty():
			var a_talk_pid: String = _timeout_away_pids[_timeout_bubble_step % _timeout_away_pids.size()]
			var ap_pos: Vector2 = _timeout_gather_pos.get(a_talk_pid, _timeout_away_huddle_pos.get(a_talk_pid, Vector2(510.0, 210.0))) as Vector2
			_draw_speech_bubble(
				ap_pos + Vector2(0.0, -28.0),
				str(cur["player"]),
				Color("#E11D48"),
				Color("#FDA4AF"),
				Color("#0F172A"),
				1.0,
				8,
				placed
			)
		return
	var c_box: Rect2 = _draw_speech_bubble(
		_timeout_home_coach_cur + Vector2(0.0, -30.0),
		str(cur["coach"]),
		Color("#0284C7"),
		Color("#38BDF8"),
		Color("#0F172A"),
		1.0,
		8,
		placed
	)
	placed.append(c_box)
	if not _timeout_home_pids.is_empty():
		var talk_idx: int = _timeout_bubble_step % _timeout_home_pids.size()
		var talk_pid: String = _timeout_home_pids[talk_idx]
		var p_pos: Vector2 = _timeout_gather_pos.get(talk_pid, _timeout_huddle_pos.get(talk_pid, Vector2(129.0, 209.0))) as Vector2
		_draw_speech_bubble(
			p_pos + Vector2(0.0, -28.0),
			str(cur["player"]),
			Color("#0EA5E9"),
			Color("#06B6D4"),
			Color("#0F172A"),
			1.0,
			8,
			placed
		)


func _draw_celebration_bubbles() -> void:
	if _celebration_timer <= 0.0 or _celebration_team == "":
		return
	var elapsed: float = 1.02 - _celebration_timer
	var placed: Array[Rect2] = []
	var max_bubbles: int = 2
	for pid_var in _celebration_lines.keys():
		if placed.size() >= (1 if not _loser_callout.is_empty() else max_bubbles):
			break
		var pid: String = str(pid_var)
		var entry: Dictionary = _celebration_lines[pid] as Dictionary
		var dly: float = float(entry.get("delay", 0.0))
		if not _showcase_frozen and elapsed < dly:
			continue
		var p_pos: Vector2 = _find_player_screen_pos(_celebration_team, pid)
		var jump_h: float = float(_player_jumps.get(pid, 0.0))
		var b_col: Color = Color("#0284C7") if _celebration_team == "home" else Color("#E11D48")
		var r: Rect2 = _draw_speech_bubble(
			p_pos + Vector2(0.0, -jump_h - 26.0),
			str(entry.get("text", "")),
			b_col,
			b_col,
			Color("#0F172A"),
			clampf(_celebration_timer / 0.25, 0.0, 1.0) if not _showcase_frozen else 1.0,
			7,
			placed
		)
		placed.append(r)
	if not _loser_callout.is_empty() and placed.size() < max_bubbles:
		var ldly: float = float(_loser_callout.get("delay", 0.18))
		if _showcase_frozen or elapsed >= ldly:
			var l_pid: String = str(_loser_callout.get("pid", ""))
			var l_team: String = str(_loser_callout.get("team", "away"))
			var lp_pos: Vector2 = _find_player_screen_pos(l_team, l_pid)
			_draw_speech_bubble(
				lp_pos + Vector2(0.0, -26.0),
				str(_loser_callout.get("text", "")),
				Color("#64748B"),
				Color("#94A3B8"),
				Color("#334155"),
				clampf(_celebration_timer / 0.25, 0.0, 1.0) if not _showcase_frozen else 1.0,
				7,
				placed
			)


func _draw_dual_channel_callouts(_char_style: String) -> void:
	# 각 행동 선수의 실제 머리 위치 바로 위에 포인터 말풍선을 출력 (홈/어웨이 충돌 시 자동 상하 보정)
	var placed: Array[Rect2] = []
	for key in ["home", "away"]:
		var slot: Dictionary = _callouts.get(key, {}) as Dictionary
		if slot.is_empty():
			continue
		var txt: String = str(slot.get("text", ""))
		if txt == "":
			continue
		var pid: String = str(slot.get("player_id", ""))
		var style_tag: String = str(slot.get("style", "routine"))
		var t_left: float = float(slot.get("timer", 1.0))
		var alpha: float = 1.0 if _showcase_frozen else clampf(t_left / 0.25, 0.0, 1.0)
		var p_pos: Vector2 = _find_player_screen_pos(key, pid)
		var jump_h: float = float(_player_jumps.get(pid, 0.0))
		var ac_col: Color = _get_callout_accent(style_tag, key)
		var fg_col: Color = Color("#B45309") if style_tag == "super" else (Color("#B91C1C") if style_tag == "bad" else (Color("#047857") if style_tag == "good" else Color("#0F172A")))
		var border_col: Color = Color("#0284C7") if key == "home" else Color("#E11D48")
		var r: Rect2 = _draw_speech_bubble(
			p_pos + Vector2(0.0, -jump_h - 26.0),
			txt,
			border_col,
			ac_col,
			fg_col,
			alpha,
			7,
			placed
		)
		placed.append(r)


func _get_callout_text_color(style_tag: String) -> Color:
	if style_tag == "super":
		return Color("#FB923C")
	if style_tag == "good":
		return Color("#86EFAC")
	if style_tag == "warn":
		return Color("#FDE047")
	if style_tag == "bad":
		return Color("#FCA5A5")
	return Color("#FFFFFF")


func _get_callout_accent(style_tag: String, ch_key: String) -> Color:
	if style_tag == "bad":
		return Color("#EF4444")
	if style_tag == "warn":
		return Color("#F59E0B")
	if style_tag == "super":
		return Color("#A855F7")
	if style_tag == "good":
		return Color("#10B981")
	if ch_key.ends_with("defense"):
		return Color("#38BDF8")
	return Color("#94A3B8")


func _get_slot_screen_pos(team: String, slot_idx: int, pid: String) -> Vector2:
	var base: Vector2 = _get_base_slot_norm(team, slot_idx)
	var nx: float = base.x
	var ny: float = base.y
	if (_showcase_use_norm or not _showcase_frozen) and pid != "" and _player_norm_pos.has(pid):
		var cur_n: Vector2 = _player_norm_pos[pid] as Vector2
		nx = cur_n.x
		ny = cur_n.y
	elif pid != "" and pid == _penetration_pid and _penetration_progress > 0.0:
		var target_nx: float = -0.14 if team == "home" else 0.14
		var target_ny: float = 0.62 if team == "home" else 0.38
		nx = lerpf(nx, target_nx, _penetration_progress)
		ny = lerpf(ny, target_ny, _penetration_progress)
	return _court_point(nx, ny)


func _find_player_screen_pos(team: String, pid: String) -> Vector2:
	if engine != null:
		var court: Array[String] = engine.home_rot.get_active_court_ids(engine.players_db, engine.serving_team == "home") if team == "home" else engine.away_rot.get_active_court_ids(engine.players_db, engine.serving_team == "away")
		var idx: int = court.find(pid)
		if idx != -1:
			return _get_slot_screen_pos(team, idx, pid)
	if pid != "" and _player_norm_pos.has(pid):
		var np: Vector2 = _player_norm_pos[pid] as Vector2
		return _court_point(np.x, np.y)
	return _court_point(-0.5 if team == "home" else 0.5, 0.5)


func _court_point(nx: float, ny: float) -> Vector2:
	var y: float = lerpf(COURT_TOP_Y, COURT_BOT_Y, ny)
	var half_w: float = lerpf(TOP_HALF_W, BOT_HALF_W, ny)
	var x: float = CENTER_X + nx * half_w
	return Vector2(x, y)


## TitleView / ScoutingView / LockerRoomView / MatchView 공용 진짜 던그리드(Dungreed) 스타일 1.5~2등신 SD 캐릭터 렌더러
static func _sd_px(
	canvas: CanvasItem,
	anchor: Vector2,
	lx: float,
	ly: float,
	lw: float,
	lh: float,
	s: float,
	sx: float,
	sy: float,
	col: Color
) -> void:
	canvas.draw_rect(Rect2(anchor.x + lx * s * sx, anchor.y + ly * s * sy, lw * s * sx, lh * s * sy), col)


static func _sd_hair_back(
	canvas: CanvasItem,
	anchor: Vector2,
	style: int,
	dir_x: float,
	s: float,
	sx: float,
	sy: float,
	ol: Color,
	hair_col: Color,
	trim_col: Color,
	anim_time: float
) -> void:
	var h_back: Color = hair_col.darkened(0.24)
	var sway: float = sin(anim_time * 6.0) * 1.0
	# 머리 뒤~어깨 상단까지 감싸 내려오는 풍성한 뒷머리 실루엣 (뚜껑 방지)
	var drop_y: float = -7.6 if style == 5 else (-8.8 if (style == 1 or style == 2 or style == 4) else -9.4)
	var span_h: float = drop_y + 20.5
	_sd_px(canvas, anchor, -7.2, -20.5, 14.4, span_h + 1.0, s, sx, sy, ol)
	_sd_px(canvas, anchor, -6.2, -19.8, 12.4, span_h, s, sx, sy, h_back)

	# 단발 웨이브(5)는 어깨선에서 바깥쪽으로 살짝 퍼지는 풍성한 웨이브
	if style == 5:
		_sd_px(canvas, anchor, -8.2, -13.5, 2.4, 6.2, s, sx, sy, ol)
		_sd_px(canvas, anchor, 5.8, -13.5, 2.4, 6.2, s, sx, sy, ol)
		_sd_px(canvas, anchor, -7.3, -12.8, 2.0, 4.8, s, sx, sy, h_back)
		_sd_px(canvas, anchor, 5.3, -12.8, 2.0, 4.8, s, sx, sy, h_back)

	# 묶음머리(3): 뒤쪽에서 찰랑이는 포니테일
	if style == 3:
		var tx: float = -dir_x * 7.2
		_sd_px(canvas, anchor, tx - 2.0, -19.8 + sway * 0.4, 4.0, 5.5, s, sx, sy, ol)
		_sd_px(canvas, anchor, tx - dir_x * 2.2 - 1.5, -16.8 + sway, 3.0, 5.8, s, sx, sy, ol)
		_sd_px(canvas, anchor, tx - 1.2, -19.0 + sway * 0.4, 2.4, 4.2, s, sx, sy, hair_col)
		_sd_px(canvas, anchor, tx - dir_x * 1.9 - 0.8, -16.2 + sway, 1.8, 4.4, s, sx, sy, h_back)
		_sd_px(canvas, anchor, -dir_x * 5.8 - 0.7, -19.2, 1.4, 1.5, s, sx, sy, trim_col)


static func _sd_hair_front(
	canvas: CanvasItem,
	anchor: Vector2,
	style: int,
	dir_x: float,
	s: float,
	sx: float,
	sy: float,
	ol: Color,
	hair_col: Color
) -> void:
	var h_hi: Color = hair_col.lightened(0.26)
	var h_sh: Color = hair_col.darkened(0.24)

	# 공통 외곽 상단 크라운(이마 위까지 내려옴) & 양볼·어깨 감싸는 옆머리
	if style == 0:
		# 0: 앞머리 삐죽형 (던그리드 풍성 삐죽 앞머리 + 어깨선 옆머리)
		_sd_px(canvas, anchor, -5.6, -23.0, 11.2, 5.2, s, sx, sy, ol)
		_sd_px(canvas, anchor, -6.8, -21.2, 13.6, 5.0, s, sx, sy, ol)
		_sd_px(canvas, anchor, -3.8, -24.8, 2.4, 2.2, s, sx, sy, ol)
		_sd_px(canvas, anchor, -0.4, -25.2, 2.8, 2.6, s, sx, sy, ol)
		_sd_px(canvas, anchor, 2.8, -24.0, 2.0, 2.0, s, sx, sy, ol)
		_sd_px(canvas, anchor, -5.0, -22.2, 10.0, 4.6, s, sx, sy, hair_col)
		_sd_px(canvas, anchor, -6.0, -20.5, 12.0, 3.6, s, sx, sy, hair_col)
		_sd_px(canvas, anchor, -3.2, -24.0, 1.6, 2.0, s, sx, sy, hair_col)
		_sd_px(canvas, anchor, 0.2, -24.4, 1.8, 2.4, s, sx, sy, hair_col)
		_sd_px(canvas, anchor, 3.0, -23.3, 1.2, 1.5, s, sx, sy, hair_col)
		# 눈 위까지 내려오는 삐죽 앞머리 가닥 + 양볼 옆머리
		_sd_px(canvas, anchor, -4.6, -17.6, 2.2, 2.2, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, -1.0, -17.6, 2.2, 2.6, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, 2.4, -17.6, 2.2, 2.0, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, -6.2, -19.0, 2.0, 9.2, s, sx, sy, ol)
		_sd_px(canvas, anchor, 4.2, -19.0, 2.0, 9.2, s, sx, sy, ol)
		_sd_px(canvas, anchor, -5.8, -18.8, 1.6, 8.2, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, 4.2, -18.8, 1.6, 8.2, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, -3.2, -21.4, 5.6, 1.1, s, sx, sy, h_hi)
	elif style == 1:
		# 1: 덮수룩형 (이마와 양볼, 어깨 위쪽을 포근히 감싸는 덥수룩 머리)
		_sd_px(canvas, anchor, -5.8, -23.2, 11.6, 5.8, s, sx, sy, ol)
		_sd_px(canvas, anchor, -7.0, -21.4, 14.0, 5.8, s, sx, sy, ol)
		_sd_px(canvas, anchor, -5.2, -22.2, 10.4, 5.2, s, sx, sy, hair_col)
		_sd_px(canvas, anchor, -6.2, -20.6, 12.4, 4.4, s, sx, sy, hair_col)
		_sd_px(canvas, anchor, -5.8, -17.0, 11.6, 1.6, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, -6.4, -18.5, 2.2, 9.4, s, sx, sy, ol)
		_sd_px(canvas, anchor, 4.2, -18.5, 2.2, 9.4, s, sx, sy, ol)
		_sd_px(canvas, anchor, -5.9, -18.2, 1.8, 8.4, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, 4.1, -18.2, 1.8, 8.4, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, -3.6, -21.4, 6.8, 1.2, s, sx, sy, h_hi)
	elif style == 2:
		# 2: 가르마형 (7:3 비대칭 스윕 + 턱·어깨선까지 내려오는 옆머리)
		_sd_px(canvas, anchor, -5.6, -23.0, 11.2, 5.2, s, sx, sy, ol)
		_sd_px(canvas, anchor, -6.8, -21.2, 13.6, 5.0, s, sx, sy, ol)
		_sd_px(canvas, anchor, -5.0, -22.0, 10.0, 4.6, s, sx, sy, hair_col)
		_sd_px(canvas, anchor, -6.0, -20.5, 12.0, 3.4, s, sx, sy, hair_col)
		if dir_x >= 0.0:
			_sd_px(canvas, anchor, -5.4, -17.8, 6.8, 2.2, s, sx, sy, h_sh)
			_sd_px(canvas, anchor, 2.4, -17.8, 3.4, 1.4, s, sx, sy, h_sh)
		else:
			_sd_px(canvas, anchor, -1.4, -17.8, 6.8, 2.2, s, sx, sy, h_sh)
			_sd_px(canvas, anchor, -5.8, -17.8, 3.4, 1.4, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, -6.2, -18.8, 2.0, 9.5, s, sx, sy, ol)
		_sd_px(canvas, anchor, 4.2, -18.8, 2.0, 9.5, s, sx, sy, ol)
		_sd_px(canvas, anchor, -5.8, -18.5, 1.6, 8.5, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, 4.2, -18.5, 1.6, 8.5, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, -3.2, -21.4, 5.8, 1.1, s, sx, sy, h_hi)
	elif style == 3:
		# 3: 묶음머리 (이마 덮는 잔머리 + 어깨 감싸는 옆머리, 뒤 포니테일 연계)
		_sd_px(canvas, anchor, -5.6, -23.0, 11.2, 5.2, s, sx, sy, ol)
		_sd_px(canvas, anchor, -6.8, -21.2, 13.6, 4.8, s, sx, sy, ol)
		_sd_px(canvas, anchor, -5.0, -22.0, 10.0, 4.4, s, sx, sy, hair_col)
		_sd_px(canvas, anchor, -6.0, -20.5, 12.0, 3.2, s, sx, sy, hair_col)
		_sd_px(canvas, anchor, -4.4, -17.6, 8.8, 1.5, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, -6.2, -18.8, 2.0, 8.8, s, sx, sy, ol)
		_sd_px(canvas, anchor, 4.2, -18.8, 2.0, 8.8, s, sx, sy, ol)
		_sd_px(canvas, anchor, -5.8, -18.5, 1.6, 7.8, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, 4.2, -18.5, 1.6, 7.8, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, -3.0, -21.4, 5.8, 1.1, s, sx, sy, h_hi)
	elif style == 4:
		# 4: 투블럭 숏컷 (깔끔히 이마를 덮는 앞머리 + 볼과 목을 감싸는 사이드)
		_sd_px(canvas, anchor, -5.4, -22.8, 10.8, 5.0, s, sx, sy, ol)
		_sd_px(canvas, anchor, -6.5, -21.0, 13.0, 4.6, s, sx, sy, ol)
		_sd_px(canvas, anchor, -4.8, -21.8, 9.6, 4.2, s, sx, sy, hair_col)
		_sd_px(canvas, anchor, -5.6, -20.4, 11.2, 3.0, s, sx, sy, hair_col)
		_sd_px(canvas, anchor, -4.8, -17.6, 9.6, 1.4, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, -6.0, -18.6, 1.9, 8.2, s, sx, sy, ol)
		_sd_px(canvas, anchor, 4.1, -18.6, 1.9, 8.2, s, sx, sy, ol)
		_sd_px(canvas, anchor, -5.6, -18.4, 1.5, 7.2, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, 4.1, -18.4, 1.5, 7.2, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, -2.8, -21.3, 5.2, 1.0, s, sx, sy, h_hi)
	elif style == 5:
		# 5: 단발 웨이브 (양볼을 지나 어깨·가슴 상단까지 자연스럽게 감싸는 풍성한 단발)
		_sd_px(canvas, anchor, -5.8, -23.2, 11.6, 5.4, s, sx, sy, ol)
		_sd_px(canvas, anchor, -7.0, -21.4, 14.0, 5.4, s, sx, sy, ol)
		_sd_px(canvas, anchor, -5.2, -22.2, 10.4, 4.8, s, sx, sy, hair_col)
		_sd_px(canvas, anchor, -6.2, -20.6, 12.4, 3.6, s, sx, sy, hair_col)
		_sd_px(canvas, anchor, -4.6, -17.6, 9.2, 1.6, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, -6.8, -18.8, 2.4, 11.2, s, sx, sy, ol)
		_sd_px(canvas, anchor, 4.4, -18.8, 2.4, 11.2, s, sx, sy, ol)
		_sd_px(canvas, anchor, -6.2, -18.5, 2.0, 10.2, s, sx, sy, hair_col)
		_sd_px(canvas, anchor, 4.2, -18.5, 2.0, 10.2, s, sx, sy, hair_col)
		_sd_px(canvas, anchor, -6.0, -10.5, 1.8, 2.2, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, 4.2, -10.5, 1.8, 2.2, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, -3.5, -21.4, 6.4, 1.1, s, sx, sy, h_hi)
	else:
		# 6: 올백 / 리젠트 (앞머리 볼륨 + 풍성하게 어깨까지 내려오는 옆/뒷머리)
		_sd_px(canvas, anchor, -5.0, -24.4, 10.0, 5.8, s, sx, sy, ol)
		_sd_px(canvas, anchor, -6.6, -21.4, 13.2, 4.4, s, sx, sy, ol)
		_sd_px(canvas, anchor, -4.4, -23.6, 8.8, 5.0, s, sx, sy, hair_col)
		_sd_px(canvas, anchor, dir_x * 0.6 - 2.6, -24.2, 5.2, 2.0, s, sx, sy, hair_col.lightened(0.08))
		_sd_px(canvas, anchor, -6.0, -19.0, 2.0, 9.0, s, sx, sy, ol)
		_sd_px(canvas, anchor, 4.0, -19.0, 2.0, 9.0, s, sx, sy, ol)
		_sd_px(canvas, anchor, -5.6, -18.8, 1.6, 8.0, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, 4.0, -18.8, 1.6, 8.0, s, sx, sy, h_sh)
		_sd_px(canvas, anchor, dir_x * 0.6 - 1.6, -23.2, 3.6, 1.1, s, sx, sy, h_hi)


static func _sd_accessory_front(
	canvas: CanvasItem,
	anchor: Vector2,
	accessory: int,
	dir_x: float,
	s: float,
	sx: float,
	sy: float,
	ol: Color,
	jersey_col: Color
) -> void:
	# 액세서리는 헤어밴드(1)와 스포츠 고글(2) 2종만 허용 (0: 깔끔한 기본 유니폼)
	if accessory == 1:
		var band_col: Color = Color("#F43F5E") if jersey_col.r < 0.55 else Color("#FACC15")
		_sd_px(canvas, anchor, -6.4, -19.8, 12.8, 2.1, s, sx, sy, ol)
		_sd_px(canvas, anchor, -5.8, -19.3, 11.6, 1.2, s, sx, sy, band_col)
		_sd_px(canvas, anchor, dir_x * 1.2 - 1.4, -19.3, 2.8, 0.7, s, sx, sy, Color("#FFFFFFBB"))
	elif accessory == 2:
		_sd_px(canvas, anchor, -6.4, -21.0, 12.8, 1.5, s, sx, sy, ol)
		var gx: float = dir_x * 1.1
		_sd_px(canvas, anchor, gx - 4.4, -21.8, 4.0, 2.8, s, sx, sy, ol)
		_sd_px(canvas, anchor, gx + 0.4, -21.8, 4.0, 2.8, s, sx, sy, ol)
		_sd_px(canvas, anchor, gx - 3.7, -21.1, 2.6, 1.6, s, sx, sy, Color("#38BDF8"))
		_sd_px(canvas, anchor, gx + 1.1, -21.1, 2.6, 1.6, s, sx, sy, Color("#38BDF8"))
		_sd_px(canvas, anchor, gx - 3.4, -21.0, 0.9, 0.8, s, sx, sy, Color("#FFFFFF"))
		_sd_px(canvas, anchor, gx + 1.4, -21.0, 0.9, 0.8, s, sx, sy, Color("#FFFFFF"))


static func _sd_attached_arms(
	canvas: CanvasItem,
	anchor: Vector2,
	pose: String,
	dir_x: float,
	s: float,
	sx: float,
	sy: float,
	ol: Color,
	jersey_col: Color,
	shadow_col: Color,
	skin_col: Color
) -> void:
	# idle: 몸통 옆선에 차분히 붙은 일체형 팔 (붕 뜬 주먹 없음)
	# 스파이크/블로킹/리시브/토스: 어깨와 한 외곽선으로 이어져 뻗어 나오는 팔
	var sh_x: float = dir_x * 4.5
	var back_x: float = -dir_x * 5.2

	if pose == "spike":
		# 반대팔은 몸통 옆에 차분히 밀착
		_sd_px(canvas, anchor, back_x - 1.2, -10.2, 2.4, 5.2, s, sx, sy, ol)
		_sd_px(canvas, anchor, back_x - 0.6, -9.6, 1.4, 2.4, s, sx, sy, shadow_col)
		_sd_px(canvas, anchor, back_x - 0.6, -7.2, 1.4, 1.6, s, sx, sy, skin_col)
		# 타구팔: 어깨(torso 연결)에서 옆으로 나와 얼굴·옆머리를 가리지 않고 위로 뻗음
		var sx_out: float = dir_x * 6.8
		var sh_span_x: float = 4.2 if dir_x >= 0.0 else -8.2
		_sd_px(canvas, anchor, sh_span_x, -11.4, 4.0, 3.4, s, sx, sy, ol)
		_sd_px(canvas, anchor, sx_out - 1.6, -19.2, 3.2, 10.6, s, sx, sy, ol)
		_sd_px(canvas, anchor, sh_x - (0.3 if dir_x >= 0.0 else 2.2), -10.6, 2.5, 2.0, s, sx, sy, jersey_col)
		_sd_px(canvas, anchor, sx_out - 0.9, -18.4, 1.8, 8.2, s, sx, sy, skin_col)
	elif pose == "block":
		# 블로킹: 어깨에서 바깥·위쪽으로 이어져 얼굴/고글을 가리지 않고 두 팔을 올림
		_sd_px(canvas, anchor, back_x - 1.2, -10.2, 2.4, 5.0, s, sx, sy, ol)
		_sd_px(canvas, anchor, back_x - 0.6, -9.6, 1.4, 2.2, s, sx, sy, shadow_col)
		_sd_px(canvas, anchor, back_x - 0.6, -7.4, 1.4, 1.5, s, sx, sy, skin_col)
		var bx_out: float = dir_x * 7.2
		var b_span_x: float = 4.2 if dir_x >= 0.0 else -8.6
		_sd_px(canvas, anchor, b_span_x, -11.6, 4.4, 3.6, s, sx, sy, ol)
		_sd_px(canvas, anchor, bx_out - 1.8, -20.0, 3.6, 11.2, s, sx, sy, ol)
		_sd_px(canvas, anchor, sh_x - (0.3 if dir_x >= 0.0 else 2.4), -10.8, 2.7, 2.2, s, sx, sy, jersey_col)
		_sd_px(canvas, anchor, bx_out - 1.0, -19.2, 1.8, 8.8, s, sx, sy, skin_col)
		_sd_px(canvas, anchor, bx_out + (0.6 if dir_x >= 0.0 else -1.8), -18.6, 1.2, 7.6, s, sx, sy, skin_col.darkened(0.16))
	elif pose == "set":
		# 토스: 어깨에서 바깥·위로 연결
		var tx_out: float = dir_x * 6.8
		var t_span_x: float = 4.2 if dir_x >= 0.0 else -8.2
		_sd_px(canvas, anchor, t_span_x, -11.2, 4.0, 3.2, s, sx, sy, ol)
		_sd_px(canvas, anchor, tx_out - 1.6, -15.8, 3.2, 7.2, s, sx, sy, ol)
		_sd_px(canvas, anchor, sh_x - (0.3 if dir_x >= 0.0 else 2.2), -10.5, 2.5, 2.0, s, sx, sy, jersey_col)
		_sd_px(canvas, anchor, tx_out - 0.9, -15.0, 1.8, 5.0, s, sx, sy, skin_col)
	elif pose == "dig":
		# 디그: 두 팔을 바닥 가까이 길게 뻗어 몸 던진 자세
		var dx0: float = sh_x - 0.8 if dir_x >= 0.0 else sh_x - 7.6
		_sd_px(canvas, anchor, dx0, -7.6, 8.4, 3.4, s, sx, sy, ol)
		_sd_px(canvas, anchor, sh_x - (0.3 if dir_x >= 0.0 else 1.7), -7.0, 2.0, 2.2, s, sx, sy, jersey_col)
		_sd_px(canvas, anchor, sh_x + dir_x * 5.2 - 1.8, -6.8, 3.6, 1.8, s, sx, sy, skin_col)
	elif pose == "receive":
		# 리시브: 어깨에서 앞쪽으로 팔을 뻗어 언더핸드 자세 연결
		var rx0: float = sh_x - 0.8 if dir_x >= 0.0 else sh_x - 4.4
		_sd_px(canvas, anchor, rx0, -9.2, 5.2, 3.8, s, sx, sy, ol)
		_sd_px(canvas, anchor, sh_x - (0.3 if dir_x >= 0.0 else 1.7), -8.6, 2.0, 2.4, s, sx, sy, jersey_col)
		_sd_px(canvas, anchor, sh_x + dir_x * 2.2 - 1.5, -8.2, 3.0, 2.0, s, sx, sy, skin_col)
	else:
		# idle: 양팔 모두 몸통 옆선에 차분히 붙어 일체형 외곽선 유지
		_sd_px(canvas, anchor, -6.2, -10.2, 2.0, 5.4, s, sx, sy, ol)
		_sd_px(canvas, anchor, 4.2, -10.2, 2.0, 5.4, s, sx, sy, ol)
		var l_sleeve: Color = shadow_col if dir_x >= 0.0 else jersey_col
		var r_sleeve: Color = jersey_col if dir_x >= 0.0 else shadow_col
		_sd_px(canvas, anchor, -5.4, -9.6, 1.3, 2.5, s, sx, sy, l_sleeve)
		_sd_px(canvas, anchor, 4.1, -9.6, 1.3, 2.5, s, sx, sy, r_sleeve)
		_sd_px(canvas, anchor, -5.4, -7.1, 1.2, 1.6, s, sx, sy, skin_col)
		_sd_px(canvas, anchor, 4.2, -7.1, 1.2, 1.6, s, sx, sy, skin_col)


static func clear_sprite_sheet_cache() -> void:
	_modular_checked = false
	_mannequin_base_img = null
	_hair_base_img = null
	_tinted_body_cache.clear()
	_tinted_hair_cache.clear()
	_sprite_sheet_checked = false
	_sprite_sheet_tex = null


static func _load_sheet_image(res_path: String) -> Image:
	var img: Image = null
	if ResourceLoader.exists(res_path):
		var loaded: Resource = ResourceLoader.load(res_path)
		if loaded is Texture2D:
			img = (loaded as Texture2D).get_image()
	if img == null and FileAccess.file_exists(res_path):
		var abs_path: String = ProjectSettings.globalize_path(res_path)
		img = Image.load_from_file(abs_path)
	if img != null and not img.is_empty():
		if img.get_format() != Image.FORMAT_RGBA8:
			img.convert(Image.FORMAT_RGBA8)
		return img
	return null


static func _ensure_modular_sheets_loaded() -> bool:
	if _modular_checked:
		return _mannequin_base_img != null and _hair_base_img != null
	_modular_checked = true
	_mannequin_base_img = _load_sheet_image(BALD_MANNEQUIN_SHEET_PATH)
	_hair_base_img = _load_sheet_image(HAIR_PIECES_SHEET_PATH)
	return _mannequin_base_img != null and _hair_base_img != null


static func _stable_visual_hash(text: String) -> int:
	var h: int = 5381
	for i in range(text.length()):
		h = (h * 33 + text.unicode_at(i)) % 2147483647
	return absi(h)


static func _player_visual_key(p: Dictionary) -> String:
	return str(p.get("name", "")) + "_" + str(p.get("id", "x"))


static func _compute_base_visual_indices(p: Dictionary) -> Dictionary:
	var key: String = _player_visual_key(p)
	var h: int = _stable_visual_hash(key)
	var div: String = str(p.get("division", "women"))
	var pos: String = str(p.get("pos", "OH"))
	var look: String = str(p.get("look_desc", ""))
	var app_val: Variant = p.get("appearance", {})
	var app: Dictionary = (app_val as Dictionary) if typeof(app_val) == TYPE_DICTIONARY else {}
	var is_curated: bool = bool(app.get("curated", false))

	var raw_skin: int = clampi(int(app.get("skin", h % SKIN_TONES.size())), 0, SKIN_TONES.size() - 1)
	var raw_hair: int = posmod(int(app.get("hair", h % HAIR_PIECE_FRAME_COUNT)), HAIR_PIECE_FRAME_COUNT)
	var has_explicit_hc: bool = app.has("hair_color") and (is_curated or int(app.get("hair_color", 0)) > 0)
	var raw_hc: int = clampi(int(app.get("hair_color", 0)), 0, HAIR_TONES.size() - 1) if has_explicit_hc else NATURAL_HAIR_COLOR_POOL[(h / 3) % NATURAL_HAIR_COLOR_POOL.size()]
	var acc: int = clampi(int(app.get("accessory", 0)), 0, 2)

	if not is_curated:
		var pool: Array[int] = MEN_HAIR_POOL if div == "men" else WOMEN_HAIR_POOL
		var is_generic_w: bool = (div != "men" and raw_hair == 3 and int(app.get("hair_color", 0)) == 0 and acc == 0)
		var is_generic_m: bool = (div == "men" and raw_hair == 0 and int(app.get("hair_color", 0)) == 0 and acc == 0)
		if is_generic_w or is_generic_m:
			raw_hair = pool[h % pool.size()]
			raw_hc = NATURAL_HAIR_COLOR_POOL[(h / 3) % NATURAL_HAIR_COLOR_POOL.size()]

		if look != "":
			if look.find("단발") != -1:
				raw_hair = 6
			elif look.find("똥머리") != -1 or look.find("올림머리") != -1 or look.find("번") != -1:
				raw_hair = 7
			elif look.find("양갈래") != -1 or look.find("땋은") != -1:
				raw_hair = 8
			elif look.find("히잡") != -1:
				raw_hair = 12
			elif (look.find("생머리") != -1 or look.find("긴머리") != -1 or look.find("긴 머리") != -1) and look.find("포니테일") == -1:
				raw_hair = 9
			elif look.find("곱슬") != -1 or look.find("웨이브") != -1 or look.find("펌") != -1:
				raw_hair = 10
			elif look.find("사이드") != -1:
				raw_hair = 11
			elif look.find("반묶음") != -1:
				raw_hair = 12
			elif look.find("숏컷") != -1 or look.find("반삭") != -1 or look.find("짧게") != -1 or look.find("짧은") != -1 or look.find("투블럭") != -1:
				raw_hair = (0 if (h % 2 == 0) else 2) if div == "men" else 13
			elif look.find("포니테일") != -1:
				raw_hair = 3 if (h % 2 == 0) else 11
			elif look.find("머리 묶음") != -1 or look.find("묶음") != -1 or look.find("묶은") != -1:
				raw_hair = 3 if (h % 3 != 0) else 11

			if look.find("고글") != -1 or look.find("안경") != -1:
				acc = 2
			elif look.find("헤어밴드") != -1:
				acc = 1

			if look.find("금발") != -1 or look.find("탈색") != -1:
				raw_hc = 6
			elif look.find("갈색") != -1 or look.find("브라운") != -1:
				raw_hc = 3 if (h % 2 == 0) else 5
			elif look.find("검은") != -1 or look.find("흑발") != -1:
				raw_hc = 0 if (h % 2 == 0) else 1

			if look.find("짙은 피부") != -1 or look.find("어두운 피부") != -1:
				raw_skin = 3
			elif look.find("동남아") != -1 or look.find("구릿빛") != -1:
				raw_skin = 2
			elif look.find("밝은 피부") != -1:
				raw_skin = 0

		# 기본값(skin=1) 집중 편향을 방지해 팀 내 3~4종 피부톤이 자연스럽게 분포하도록 고정 분산
		if raw_skin == 1 and look.find("밝은 피부") == -1 and look.find("동남아") == -1 and look.find("짙은 피부") == -1 and look.find("어두운 피부") == -1:
			var skin_mod: int = (h / 7) % 5
			if skin_mod == 0 or skin_mod == 1:
				raw_skin = 0
			elif skin_mod == 4:
				raw_skin = 2

	var body_tag: String = str(app.get("body", "avg"))
	var h_scale: float = 0.99
	if look.find("최장신") != -1 or look.find("20") != -1:
		h_scale = 1.07
	elif body_tag == "tall" or look.find("19") != -1 or pos == "MB" or pos == "OP" or look.find("장신") != -1:
		h_scale = 1.05
	elif body_tag == "compact" or pos == "L" or look.find("아담") != -1 or look.find("단신") != -1 or look.find("17") != -1:
		h_scale = 0.94
	elif body_tag == "slim":
		h_scale = 1.01

	var sleeve: bool = bool(app.get("arm_sleeve", false)) if is_curated else (bool(app.get("arm_sleeve", false)) or look.find("암슬리브") != -1 or ((pos == "OP" or pos == "OH") and (h % 4) == 0))
	var kpad: bool = bool(app.get("knee_pad", true)) if (is_curated and app.has("knee_pad")) else ((pos != "S") or ((h % 2) == 0))
	var hpin: bool = bool(app.get("hair_pin", false)) if (is_curated and app.has("hair_pin")) else ((div != "men") and ((h % 3) == 0))
	var ftype: int = clampi(int(app.get("face_type", h % 4)), 0, 3) if app.has("face_type") else (h % 4)

	return {
		"h": h,
		"div": div,
		"curated": is_curated,
		"skin_idx": raw_skin,
		"hair_idx": raw_hair,
		"hc_idx": raw_hc,
		"accessory": acc,
		"face_type": ftype,
		"arm_sleeve": sleeve,
		"knee_pad": kpad,
		"hair_pin": hpin,
		"height_scale": h_scale
	}


static func _pack_visual_dict(idx_info: Dictionary) -> Dictionary:
	var skin_i: int = clampi(int(idx_info["skin_idx"]), 0, SKIN_TONES.size() - 1)
	var hair_i: int = posmod(int(idx_info["hair_idx"]), HAIR_PIECE_FRAME_COUNT)
	var hc_i: int = clampi(int(idx_info["hc_idx"]), 0, HAIR_TONES.size() - 1)
	return {
		"skin_col": SKIN_TONES[skin_i],
		"hair_col": HAIR_TONES[hc_i],
		"hair_style": hair_i,
		"hair_color_idx": hc_i,
		"skin_idx": skin_i,
		"accessory": int(idx_info["accessory"]),
		"face_type": int(idx_info["face_type"]),
		"arm_sleeve": bool(idx_info["arm_sleeve"]),
		"knee_pad": bool(idx_info["knee_pad"]),
		"hair_pin": bool(idx_info["hair_pin"]),
		"height_scale": float(idx_info["height_scale"])
	}


static func resolve_team_visuals(players: Dictionary) -> Dictionary:
	# 팀 전체 명단을 이름+ID 기준 고정 순서로 정렬하여
	# 1) 로테이션/선발-벤치 교체/화면 재진입 시에도 선수 외모 100% 고정
	# 2) 같은 팀 명단 안에서 (머리 모양 + 머리색) 조합 중복 0건 보장
	var entries: Array[Dictionary] = []
	for pid_var in players.keys():
		var pid: String = str(pid_var)
		var p_val: Variant = players[pid_var]
		if typeof(p_val) != TYPE_DICTIONARY:
			continue
		var p: Dictionary = p_val as Dictionary
		var sort_key: String = str(p.get("name", pid)) + "|" + str(p.get("id", pid))
		entries.append({"pid": pid, "player": p, "sort_key": sort_key})

	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a["sort_key"]) < str(b["sort_key"])
	)

	# 팀당 특이한 머리색(포인트 컬러)은 정확히 1~2명만 고정 선정, 나머지는 전부 검정·갈색 자연 팔레트 사용
	var target_accent: int = 2 if entries.size() >= 7 else (1 if entries.size() >= 3 else 0)
	var accent_pids: Dictionary = {}
	var accent_ranked: Array[Dictionary] = []
	for ent in entries:
		var p_a: Dictionary = ent["player"] as Dictionary
		var look_a: String = str(p_a.get("look_desc", ""))
		var want_a: int = 1 if (look_a.find("금발") != -1 or look_a.find("탈색") != -1) else 0
		var h_a: int = _stable_visual_hash(_player_visual_key(p_a))
		accent_ranked.append({
			"pid": str(ent["pid"]),
			"want": want_a,
			"rank": h_a % 10007,
			"sort_key": str(ent["sort_key"])
		})
	accent_ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["want"]) != int(b["want"]):
			return int(a["want"]) > int(b["want"])
		if int(a["rank"]) != int(b["rank"]):
			return int(a["rank"]) < int(b["rank"])
		return str(a["sort_key"]) < str(b["sort_key"])
	)
	for ai in range(mini(target_accent, accent_ranked.size())):
		accent_pids[str(accent_ranked[ai]["pid"])] = ai

	var used_pairs: Dictionary = {}
	var used_hairs: Dictionary = {}
	var used_colors: Dictionary = {}
	var out: Dictionary = {}

	for ent in entries:
		var pid: String = str(ent["pid"])
		var p: Dictionary = ent["player"] as Dictionary
		var info: Dictionary = _compute_base_visual_indices(p)
		var h: int = int(info["h"])
		var div: String = str(info["div"])
		var is_curated: bool = bool(info.get("curated", false))
		var pool: Array[int] = MEN_HAIR_POOL if div == "men" else WOMEN_HAIR_POOL
		var hair_i: int = int(info["hair_idx"])
		var acc_i: int = int(info["accessory"])
		var is_accent_player: bool = accent_pids.has(pid)
		var color_pool: Array[int] = ACCENT_HAIR_COLOR_POOL if is_accent_player else NATURAL_HAIR_COLOR_POOL
		var hc_i: int = int(info["hc_idx"])
		if not is_curated:
			if is_accent_player:
				if not ACCENT_HAIR_COLOR_POOL.has(hc_i):
					hc_i = ACCENT_HAIR_COLOR_POOL[(h + int(accent_pids[pid])) % ACCENT_HAIR_COLOR_POOL.size()]
			else:
				if not NATURAL_HAIR_COLOR_POOL.has(hc_i):
					hc_i = NATURAL_HAIR_COLOR_POOL[(h / 3) % NATURAL_HAIR_COLOR_POOL.size()]

		var eff_hair: int = 4 if acc_i == 1 else (5 if acc_i == 2 else hair_i)

		# 1단계: 비큐레이션(레거시 세이브 등) 선수만 미사용 헤어 실루엣 자동 분산
		if not is_curated and int(used_hairs.get(eff_hair, 0)) > 0:
			var unused_pool: Array[int] = []
			for cand in pool:
				if int(used_hairs.get(cand, 0)) == 0:
					unused_pool.append(cand)
			if not unused_pool.is_empty():
				hair_i = unused_pool[h % unused_pool.size()]
				acc_i = 0
				eff_hair = hair_i

		# 2단계: 비큐레이션 선수만 머리색 자동 분산 (로스터 큐레이션 외모는 정직하게 보존)
		var max_same_col: int = 1 if is_accent_player else 2
		if not is_curated and int(used_colors.get(hc_i, 0)) >= max_same_col:
			var best_spread: int = hc_i
			var best_spread_cnt: int = int(used_colors.get(hc_i, 0))
			for off_s in range(color_pool.size()):
				var c_s: int = color_pool[((h / 3) + off_s) % color_pool.size()]
				var cnt_s: int = int(used_colors.get(c_s, 0))
				if cnt_s < best_spread_cnt:
					best_spread_cnt = cnt_s
					best_spread = c_s
			hc_i = best_spread

		# 3단계: (실제 표시 헤어 + 머리색) 조합 중복 절대 금지 보장 (허용 팔레트 준수)
		var pair_key: String = "%d:%d" % [eff_hair, hc_i]
		if used_pairs.has(pair_key):
			var resolved: bool = false
			var best_c: int = -1
			var best_c_cnt: int = 999
			for off in range(color_pool.size()):
				var c_try: int = color_pool[((h / 3) + off) % color_pool.size()]
				var pk_try: String = "%d:%d" % [eff_hair, c_try]
				if not used_pairs.has(pk_try):
					var cnt_c: int = int(used_colors.get(c_try, 0))
					if cnt_c < best_c_cnt:
						best_c_cnt = cnt_c
						best_c = c_try
			if best_c != -1:
				hc_i = best_c
				pair_key = "%d:%d" % [eff_hair, hc_i]
				resolved = true
			if not resolved:
				for h_off in range(pool.size()):
					var h_try: int = pool[(h + h_off) % pool.size()]
					for c_off in range(color_pool.size()):
						var c_try2: int = color_pool[((h / 3) + c_off) % color_pool.size()]
						var pk2: String = "%d:%d" % [h_try, c_try2]
						if not used_pairs.has(pk2):
							hair_i = h_try
							acc_i = 0
							eff_hair = h_try
							hc_i = c_try2
							pair_key = pk2
							resolved = true
							break
					if resolved:
						break

		used_pairs[pair_key] = true
		used_hairs[eff_hair] = int(used_hairs.get(eff_hair, 0)) + 1
		used_colors[hc_i] = int(used_colors.get(hc_i, 0)) + 1

		info["hair_idx"] = hair_i
		info["accessory"] = acc_i
		info["hc_idx"] = hc_i

		var packed: Dictionary = _pack_visual_dict(info)
		out[pid] = packed
		_resolved_visual_cache[_player_visual_key(p)] = packed
	return out


static func resolve_player_visual(p: Dictionary) -> Dictionary:
	var cache_key: String = _player_visual_key(p)
	if _resolved_visual_cache.has(cache_key):
		return (_resolved_visual_cache[cache_key] as Dictionary).duplicate()
	var info: Dictionary = _compute_base_visual_indices(p)
	return _pack_visual_dict(info)


static func _get_tinted_body_texture(team_color: Color, skin_color: Color = Color("#F4C49B"), face_type: int = 0, arm_sleeve: bool = false, knee_pad: bool = false, hair_color: Color = Color("#232B3E")) -> Texture2D:
	var key: String = "%s_%s_%s_%d_%d_%d" % [
		team_color.to_html(false), skin_color.to_html(false), hair_color.to_html(false),
		face_type, (1 if arm_sleeve else 0), (1 if knee_pad else 0)
	]
	if _tinted_body_cache.has(key):
		return _tinted_body_cache[key] as Texture2D

	var out_img: Image = _mannequin_base_img.duplicate() as Image
	var w: int = out_img.get_width()
	var h: int = out_img.get_height()
	var cell_w: int = maxi(1, w / MANNEQUIN_FRAME_COUNT)
	var sleeve_col: Color = Color("#1E293B")
	var pad_col: Color = Color("#1E293B")

	for y in range(h):
		for x in range(w):
			var px: Color = out_img.get_pixel(x, y)
			if px.a < 0.1:
				continue
			var frame_c: int = x / cell_w
			var lx: int = x % cell_w
			var is_skin: bool = (px.r > px.b + 0.10 and px.r >= 0.75 and px.g >= 0.58)
			# 1. 마네킹 피부톤 치환 + 암슬리브/무릎보호대 장비 적용
			if is_skin:
				var in_arm_sleeve: bool = arm_sleeve and lx >= 28 and ((frame_c == 3 and y >= 27 and y <= 31) or (frame_c != 3 and y >= 35 and y <= 38))
				var in_knee_pad: bool = knee_pad and frame_c != 3 and y == 41
				if in_arm_sleeve:
					var sc: Color = sleeve_col if px.r >= 0.90 else sleeve_col.darkened(0.22)
					sc.a = px.a
					out_img.set_pixel(x, y, sc)
				elif in_knee_pad:
					var pc: Color = pad_col
					pc.a = px.a
					out_img.set_pixel(x, y, pc)
				else:
					var rep_skin: Color = skin_color if px.r >= 0.95 else skin_color.darkened(0.20)
					rep_skin.a = px.a
					out_img.set_pixel(x, y, rep_skin)
				continue

			var in_uniform_y: bool = (y >= 24 and y <= 36) if frame_c == 3 else (y >= 31 and y <= 41)
			if not in_uniform_y:
				continue
			var max_c: float = maxf(px.r, maxf(px.g, px.b))
			var min_c: float = minf(px.r, minf(px.g, px.b))
			var sat: float = max_c - min_c
			var lum: float = (px.r + px.g + px.b) / 3.0
			# 2. 상의(밝은 팀 컬러) & 하의 반바지(딥 톤 대비) 틴트
			if sat <= 0.16 and lum >= 0.42:
				var is_shorts: bool = (y >= 33) if frame_c == 3 else (y >= 39)
				var shade: float = clampf(lum * 1.06, 0.38, 1.10)
				if is_shorts:
					shade *= 0.62
				var tinted: Color = Color(
					minf(1.0, team_color.r * shade),
					minf(1.0, team_color.g * shade),
					minf(1.0, team_color.b * shade),
					px.a
				)
				out_img.set_pixel(x, y, tinted)

	# 3. 모든 캐릭터 얼굴 디테일: 헤어 톤 연동 눈썹 4종 + 생기 있는 장밋빛 볼터치 + 눈동자 하이라이트
	var brow_col: Color = hair_color.lerp(DUNGREED_OUTLINE, 0.45)
	var blush_amt: float = 0.48 if (face_type == 0 or face_type == 2) else 0.42
	var blush_main: Color = skin_color.lerp(Color("#F45B76"), blush_amt)
	var blush_soft: Color = skin_color.lerp(Color("#F45B76"), blush_amt * 0.60)
	var eye_sparkle: Color = Color("#FFFDF7")
	var safe_face_put := func(px_x: int, px_y: int, col: Color, only_skin: bool) -> void:
		if px_x < 0 or px_y < 0 or px_x >= w or px_y >= h:
			return
		var orig_px: Color = _mannequin_base_img.get_pixel(px_x, px_y)
		if orig_px.a < 0.2:
			return
		if only_skin:
			var orig_is_skin: bool = (orig_px.r > orig_px.b + 0.10 and orig_px.r >= 0.75 and orig_px.g >= 0.58)
			if not orig_is_skin:
				return
		out_img.set_pixel(px_x, px_y, col)

	for fc in range(MANNEQUIN_FRAME_COUNT):
		var fx: int = fc * cell_w
		# 프레임별 정확한 눈·눈썹·볼 좌표 (bald_mannequin_sheet_48px.png 실측 기준)
		var lx_eye: int = 22
		var rx_eye: int = 30
		var eye_y: int = 26
		if fc == 1:
			lx_eye = 22
			rx_eye = 31
			eye_y = 26
		elif fc == 2:
			lx_eye = 20
			rx_eye = 28
			eye_y = 25
		elif fc == 3:
			lx_eye = 21
			rx_eye = 28
			eye_y = 19

		var by: int = eye_y - 2
		var ft: int = posmod(face_type, 4)
		# 3-A. 눈썹 (4가지 표정 변주 — 머리색과 자연스럽게 어우러지는 3px 브로우)
		if ft == 0:
			# 산뜻한 아치형 눈썹
			safe_face_put.call(fx + lx_eye - 1, by, brow_col, true)
			safe_face_put.call(fx + lx_eye, by - 1, brow_col, true)
			safe_face_put.call(fx + lx_eye + 1, by, brow_col, true)
			safe_face_put.call(fx + rx_eye, by, brow_col, true)
			safe_face_put.call(fx + rx_eye + 1, by - 1, brow_col, true)
			safe_face_put.call(fx + rx_eye + 2, by, brow_col, true)
		elif ft == 1:
			# 단정한 일자 눈썹
			safe_face_put.call(fx + lx_eye - 1, by, brow_col, true)
			safe_face_put.call(fx + lx_eye, by, brow_col, true)
			safe_face_put.call(fx + lx_eye + 1, by, brow_col, true)
			safe_face_put.call(fx + rx_eye, by, brow_col, true)
			safe_face_put.call(fx + rx_eye + 1, by, brow_col, true)
			safe_face_put.call(fx + rx_eye + 2, by, brow_col, true)
		elif ft == 2:
			# 파이팅 넘치는 승부사 눈썹
			safe_face_put.call(fx + lx_eye - 1, by - 1, brow_col, true)
			safe_face_put.call(fx + lx_eye, by, brow_col, true)
			safe_face_put.call(fx + lx_eye + 1, by, brow_col, true)
			safe_face_put.call(fx + rx_eye, by, brow_col, true)
			safe_face_put.call(fx + rx_eye + 1, by, brow_col, true)
			safe_face_put.call(fx + rx_eye + 2, by - 1, brow_col, true)
		else:
			# 부드럽고 다정한 눈썹
			safe_face_put.call(fx + lx_eye - 1, by, brow_col, true)
			safe_face_put.call(fx + lx_eye, by - 1, brow_col, true)
			safe_face_put.call(fx + lx_eye + 1, by - 1, brow_col, true)
			safe_face_put.call(fx + rx_eye, by - 1, brow_col, true)
			safe_face_put.call(fx + rx_eye + 1, by - 1, brow_col, true)
			safe_face_put.call(fx + rx_eye + 2, by, brow_col, true)

		# 3-B. 따뜻한 장밋빛 볼터치 (양쪽 눈 바깥쪽 아래 피부 영역에만 안전하게 칠함)
		var blush_y: int = eye_y + 2
		safe_face_put.call(fx + lx_eye - 3, blush_y, blush_soft, true)
		safe_face_put.call(fx + lx_eye - 2, blush_y, blush_main, true)
		safe_face_put.call(fx + lx_eye - 1, blush_y, blush_main, true)
		safe_face_put.call(fx + lx_eye - 2, blush_y + 1, blush_soft, true)
		safe_face_put.call(fx + lx_eye - 1, blush_y + 1, blush_soft, true)

		safe_face_put.call(fx + rx_eye + 2, blush_y, blush_main, true)
		safe_face_put.call(fx + rx_eye + 3, blush_y, blush_main, true)
		safe_face_put.call(fx + rx_eye + 4, blush_y, blush_soft, true)
		safe_face_put.call(fx + rx_eye + 2, blush_y + 1, blush_soft, true)
		safe_face_put.call(fx + rx_eye + 3, blush_y + 1, blush_soft, true)

		# 3-C. 눈동자 1px 생기 하이라이트 (정면/대기/토스 프레임)
		if fc != 3:
			safe_face_put.call(fx + lx_eye, eye_y, eye_sparkle, false)
			safe_face_put.call(fx + rx_eye, eye_y, eye_sparkle, false)

	var tex: ImageTexture = ImageTexture.create_from_image(out_img)
	_tinted_body_cache[key] = tex
	return tex


static func _get_tinted_hair_texture(hair_color: Color) -> Texture2D:
	var key: String = hair_color.to_html(false)
	if _tinted_hair_cache.has(key):
		return _tinted_hair_cache[key] as Texture2D

	var out_img: Image = _hair_base_img.duplicate() as Image
	var w: int = out_img.get_width()
	var h: int = out_img.get_height()

	for y in range(h):
		for x in range(w):
			var px: Color = out_img.get_pixel(x, y)
			if px.a < 0.1:
				continue
			var lum: float = (px.r + px.g + px.b) / 3.0
			# 짙은 외곽선(#1E1624 등)은 그대로 보존하고 밝기 계조만 헤어 컬러로 틴트
			if lum < 0.30:
				continue
			var t: float = clampf((lum - 0.30) / 0.65, 0.0, 1.0)
			var shade: float = lerpf(0.62, 1.38, t)
			var hi_boost: float = maxf(0.0, t - 0.68) * 0.20
			var tinted: Color = Color(
				clampf(hair_color.r * shade + hi_boost, 0.0, 1.0),
				clampf(hair_color.g * shade + hi_boost, 0.0, 1.0),
				clampf(hair_color.b * shade + hi_boost, 0.0, 1.0),
				px.a
			)
			out_img.set_pixel(x, y, tinted)

	var tex: ImageTexture = ImageTexture.create_from_image(out_img)
	_tinted_hair_cache[key] = tex
	return tex


static func get_external_sprite_sheet() -> Texture2D:
	if _sprite_sheet_checked:
		return _sprite_sheet_tex
	_sprite_sheet_checked = true
	if ResourceLoader.exists(EXTERNAL_SPRITE_SHEET_PATH):
		var loaded: Resource = ResourceLoader.load(EXTERNAL_SPRITE_SHEET_PATH)
		if loaded is Texture2D:
			_sprite_sheet_tex = loaded as Texture2D
	if _sprite_sheet_tex == null and FileAccess.file_exists(EXTERNAL_SPRITE_SHEET_PATH):
		var abs_path: String = ProjectSettings.globalize_path(EXTERNAL_SPRITE_SHEET_PATH)
		var img: Image = Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			_sprite_sheet_tex = ImageTexture.create_from_image(img)
	return _sprite_sheet_tex


static func draw_sd_character_sprite(
	canvas: CanvasItem,
	pos: Vector2,
	jersey_col: Color,
	shadow_col: Color,
	trim_col: Color,
	_outline_col: Color,
	skin_col: Color,
	hair_col: Color,
	dir_x: float = 1.0,
	pose: String = "idle",
	s: float = 1.0,
	hair_style: int = 0,
	accessory: int = 0,
	anim_time: float = 0.0,
	draw_ground_shadow: bool = true,
	sprite_frame: int = -1,
	portrait_body_ratio: float = 1.0,
	extra_vis: Dictionary = {}
) -> void:
	var ol: Color = DUNGREED_OUTLINE

	# 1. 포즈별 Squash & Stretch 탄성 배율 계산
	var breath: float = sin(anim_time * 4.8)
	var sx: float = 1.0 + breath * 0.045
	var sy: float = 1.0 - breath * 0.045
	if pose == "spike" or pose == "block":
		sx = 0.89
		sy = 1.13
	elif pose == "dig":
		sx = 1.28
		sy = 0.72
	elif pose == "receive":
		sx = 1.12
		sy = 0.86
	elif pose == "set":
		sx = 0.95
		sy = 1.06

	# 2. 발바닥 접지 타원 그림자 (부드러운 2중 타원 — 바닥 접지감 & 깊이감 강화)
	var idle_wave: float = sin(anim_time * 2.1) if pose == "idle" else 0.0
	var idle_hop: float = roundf(idle_wave * minf(1.6, 0.72 * s)) if pose == "idle" else 0.0
	if draw_ground_shadow:
		var sh_scale: float = 1.0 + (idle_wave * 0.045)
		var outer_rx: float = 10.6 * s * sh_scale
		var outer_ry: float = maxf(2.6, 3.3 * s * sh_scale)
		var inner_rx: float = 6.8 * s * sh_scale
		var inner_ry: float = maxf(1.7, 2.0 * s * sh_scale)
		var sh_cy: float = pos.y + 1.5
		var outer_pts: PackedVector2Array = PackedVector2Array()
		var inner_pts: PackedVector2Array = PackedVector2Array()
		for seg in range(20):
			var ang: float = TAU * float(seg) / 20.0
			var ca: float = cos(ang)
			var sa: float = sin(ang)
			outer_pts.append(Vector2(pos.x + ca * outer_rx, sh_cy + sa * outer_ry))
			inner_pts.append(Vector2(pos.x + ca * inner_rx, sh_cy + sa * inner_ry))
		canvas.draw_colored_polygon(outer_pts, Color(0.15, 0.10, 0.06, 0.28))
		canvas.draw_colored_polygon(inner_pts, Color(0.09, 0.06, 0.03, 0.44))

	# 2-A. 모듈 조립형 48px 스프라이트 (레이어 1: 마네킹 바디+팀컬러 유니폼 / 레이어 2: 헤어+액세서리)
	if _ensure_modular_sheets_loaded():
		var pose_idx: int = 0
		if pose == "receive" or pose == "dig":
			pose_idx = 1
		elif pose == "set" or pose == "block":
			pose_idx = 2
		elif pose == "spike":
			pose_idx = 3

		var hair_idx: int = posmod(hair_style, HAIR_PIECE_FRAME_COUNT)
		if accessory == 1:
			hair_idx = 4 # 헤어밴드
		elif accessory == 2:
			hair_idx = 5 # 스포츠 고글

		var fw: float = 48.0
		var fh: float = 48.0
		var sf: float = MODULAR_BASE_SCALE * s
		var draw_size: float = maxf(12.0, roundf(fw * sf))
		var foot_pad: float = roundf(2.0 * sf)
		var snap_x: float = floorf(pos.x)
		var snap_y: float = floorf(pos.y)
		var dest_w: float = draw_size if dir_x >= 0.0 else -draw_size

		var hair_off: Vector2 = Vector2(0.0, -4.0) if pose_idx == 3 else Vector2.ZERO
		var body_tex: Texture2D = _get_tinted_body_texture(
			jersey_col,
			skin_col,
			int(extra_vis.get("face_type", 0)),
			bool(extra_vis.get("arm_sleeve", false)),
			bool(extra_vis.get("knee_pad", false)),
			hair_col
		)
		var hair_tex: Texture2D = _get_tinted_hair_texture(hair_col)
		var ox: float = roundf(hair_off.x * (draw_size / fw) * (1.0 if dir_x >= 0.0 else -1.0))
		var oy: float = roundf(hair_off.y * (draw_size / fh))
		var hair_base_y: float = 0.0

		if portrait_body_ratio > 1.02:
			# 상세 초상 모드: 몸통·다리 비율 확장(약 1:1.2) + 머리·헤어 목 이음매 100% 직결
			var torso_h: float = roundf(18.0 * sf * portrait_body_ratio)
			var torso_top: float = snap_y + foot_pad + idle_hop - torso_h
			var torso_rect: Rect2 = Rect2(snap_x - draw_size * 0.5, torso_top, dest_w, torso_h)
			var torso_src: Rect2 = Rect2(float(pose_idx) * fw, 30.0, fw, 18.0)
			canvas.draw_texture_rect_region(body_tex, torso_rect, torso_src, Color.WHITE)

			var head_h: float = roundf(31.0 * sf)
			var head_top: float = torso_top - roundf(30.0 * sf)
			var head_rect: Rect2 = Rect2(snap_x - draw_size * 0.5, head_top, dest_w, head_h)
			var head_src: Rect2 = Rect2(float(pose_idx) * fw, 0.0, fw, 31.0)
			canvas.draw_texture_rect_region(body_tex, head_rect, head_src, Color.WHITE)

			hair_base_y = head_top + oy
			var hair_rect: Rect2 = Rect2(snap_x - draw_size * 0.5 + ox, hair_base_y, dest_w, draw_size)
			var hair_src: Rect2 = Rect2(float(hair_idx) * fw, 0.0, fw, fh)
			canvas.draw_texture_rect_region(hair_tex, hair_rect, hair_src, Color.WHITE)
		else:
			var base_top: float = snap_y - draw_size + foot_pad + idle_hop
			var body_rect: Rect2 = Rect2(snap_x - draw_size * 0.5, base_top, dest_w, draw_size)
			var body_src: Rect2 = Rect2(float(pose_idx) * fw, 0.0, fw, fh)
			canvas.draw_texture_rect_region(body_tex, body_rect, body_src, Color.WHITE)

			# 머리카락을 머리 베이스에 밀착 동기화 (부유/분리 현상 차단)
			hair_base_y = base_top + oy
			var hair_rect: Rect2 = Rect2(snap_x - draw_size * 0.5 + ox, hair_base_y, dest_w, draw_size)
			var hair_src: Rect2 = Rect2(float(hair_idx) * fw, 0.0, fw, fh)
			canvas.draw_texture_rect_region(hair_tex, hair_rect, hair_src, Color.WHITE)

		if bool(extra_vis.get("hair_pin", false)) and (hair_idx == 3 or hair_idx == 6 or hair_idx == 7 or hair_idx == 8 or hair_idx == 9):
			var px_s: float = draw_size / fw
			var pin_lx: float = -4.0 if hair_idx == 7 else (7.5 if hair_idx == 6 else -7.0)
			var pin_ly: float = 11.5 if hair_idx == 7 else (15.5 if hair_idx == 3 else 18.5)
			var pin_pos: Vector2 = Vector2(snap_x + ox + pin_lx * (1.0 if dir_x >= 0.0 else -1.0) * px_s, hair_base_y + pin_ly * px_s)
			var pin_col: Color = Color("#F43F5E") if jersey_col.b > 0.5 else Color("#38BDF8")
			canvas.draw_rect(Rect2(floorf(pin_pos.x - 1.5), floorf(pin_pos.y - 1.5), maxf(3.0, roundf(2.2 * s)), maxf(2.5, roundf(1.8 * s))), ol)
			canvas.draw_rect(Rect2(floorf(pin_pos.x - 1.0), floorf(pin_pos.y - 1.0), maxf(2.0, roundf(1.4 * s)), maxf(1.5, roundf(1.1 * s))), pin_col)
		return

	# 2-B. 단일 외부 PNG 스프라이트 시트(crisp_ready_sheet_48px.png) 감지 및 렌더링 (폴백 1)
	var sheet_tex: Texture2D = get_external_sprite_sheet()
	if sheet_tex != null and sheet_tex.get_width() >= SPRITE_FRAME_COUNT and sheet_tex.get_height() > 0:
		var frame_idx: int = sprite_frame
		if frame_idx < 0:
			if pose == "block":
				frame_idx = 2
			elif pose == "receive" or pose == "dig":
				frame_idx = 3
			elif accessory == 1:
				frame_idx = 0
			elif (abs(hair_style) % 2) == 1:
				frame_idx = 1
			else:
				frame_idx = 0
		frame_idx = posmod(frame_idx, SPRITE_FRAME_COUNT)

		var fw: float = float(sheet_tex.get_width()) / float(SPRITE_FRAME_COUNT)
		var fh: float = float(sheet_tex.get_height())
		var src_rect: Rect2 = Rect2(float(frame_idx) * fw, 0.0, fw, fh)
		var draw_size: float = fh * SPRITE_BASE_SCALE * s
		var foot_pad: float = 1.5 * SPRITE_BASE_SCALE * s
		var sheet_idle_hop: float = (-absf(sin(anim_time * 3.8)) * 0.8 * s) if pose == "idle" else 0.0
		var dest_w: float = draw_size if dir_x >= 0.0 else -draw_size
		var dest_rect: Rect2 = Rect2(pos.x - draw_size * 0.5, pos.y - draw_size + foot_pad + sheet_idle_hop, dest_w, draw_size)
		canvas.draw_texture_rect_region(sheet_tex, dest_rect, src_rect, Color.WHITE)
		return

	var style_idx: int = abs(hair_style) % 7
	var acc_idx: int = accessory if (accessory == 1 or accessory == 2) else 0

	# 3. 뒤쪽 레이어: 어깨까지 감싸는 풍성한 뒷머리 + 묶음머리 포니테일 + 헤어밴드 리본
	_sd_hair_back(canvas, pos, style_idx, dir_x, s, sx, sy, ol, hair_col, trim_col, anim_time)
	if acc_idx == 1:
		var rib_col: Color = Color("#F43F5E") if jersey_col.r < 0.55 else Color("#FACC15")
		var rib_wave: float = sin(anim_time * 7.6) * 1.0
		_sd_px(canvas, pos, -dir_x * 7.8 - 1.2, -19.2 + rib_wave * 0.5, 3.0, 1.5, s, sx, sy, ol)
		_sd_px(canvas, pos, -dir_x * 9.4 - 0.8, -18.0 + rib_wave, 2.4, 1.4, s, sx, sy, ol)
		_sd_px(canvas, pos, -dir_x * 7.6 - 0.8, -18.9 + rib_wave * 0.5, 2.2, 0.9, s, sx, sy, rib_col)
		_sd_px(canvas, pos, -dir_x * 9.0 - 0.5, -17.7 + rib_wave, 1.8, 0.8, s, sx, sy, rib_col.lightened(0.16))

	# 4. 몸통 하단 일체형 2줄 다리 트임 (분리 부품 없이 1px 세로 트임으로 통통한 두 다리 표현)
	var leg_y: float = -0.5 if (pose == "spike" or pose == "block") else 0.0
	_sd_px(canvas, pos, -5.2, -4.4 + leg_y, 4.8, 4.4, s, sx, sy, ol)
	_sd_px(canvas, pos, 0.4, -4.4 + leg_y, 4.8, 4.4, s, sx, sy, ol)
	_sd_px(canvas, pos, -4.5, -4.4 + leg_y, 9.0, 1.3, s, sx, sy, ol)
	# 중앙 1px 세로 트임 (명확한 2줄 다리 분할)
	_sd_px(canvas, pos, -0.5, -3.2 + leg_y, 1.0, 3.2, s, sx, sy, ol)
	# 반바지 + 짧은 다리 + 하얀 운동화 바닥 포인트
	var shorts_col: Color = shadow_col.darkened(0.28)
	_sd_px(canvas, pos, -4.2, -3.8 + leg_y, 3.5, 1.4, s, sx, sy, shorts_col)
	_sd_px(canvas, pos, 0.7, -3.8 + leg_y, 3.5, 1.4, s, sx, sy, shorts_col)
	_sd_px(canvas, pos, -4.0, -2.4 + leg_y, 3.2, 0.8, s, sx, sy, skin_col.darkened(0.08))
	_sd_px(canvas, pos, 0.8, -2.4 + leg_y, 3.2, 0.8, s, sx, sy, skin_col.darkened(0.08))
	_sd_px(canvas, pos, -4.2, -1.6 + leg_y, 3.5, 0.9, s, sx, sy, Color("#F8FAFC"))
	_sd_px(canvas, pos, 0.7, -1.6 + leg_y, 3.5, 0.9, s, sx, sy, Color("#F8FAFC"))

	# 5. 일체형 통통한 1.5~2등신 몸통 (깔끔한 팀 컬러 배구 유니폼)
	_sd_px(canvas, pos, -5.5, -10.8, 11.0, 7.2, s, sx, sy, ol)
	_sd_px(canvas, pos, -4.5, -10.2, 9.0, 6.2, s, sx, sy, jersey_col)
	if dir_x >= 0.0:
		_sd_px(canvas, pos, -0.2, -9.8, 4.0, 4.2, s, sx, sy, jersey_col.lightened(0.15))
		_sd_px(canvas, pos, -4.5, -9.6, 2.2, 5.4, s, sx, sy, shadow_col)
	else:
		_sd_px(canvas, pos, -3.8, -9.8, 4.0, 4.2, s, sx, sy, jersey_col.lightened(0.15))
		_sd_px(canvas, pos, 2.3, -9.6, 2.2, 5.4, s, sx, sy, shadow_col)
	_sd_px(canvas, pos, -4.5, -5.5, 9.0, 1.5, s, sx, sy, shadow_col)
	# 깔끔한 V넥 칼라 & 허리선 트림
	_sd_px(canvas, pos, -1.8, -10.2, 3.6, 1.0, s, sx, sy, trim_col)
	_sd_px(canvas, pos, -1.0, -9.2, 2.0, 0.8, s, sx, sy, trim_col)
	_sd_px(canvas, pos, -4.4, -4.7, 8.8, 0.8, s, sx, sy, trim_col)

	# 6. 몸통과 일체화된 1.5~2등신 얼굴 베이스 (목 끊김 없이 이어짐)
	_sd_px(canvas, pos, -5.4, -21.2, 10.8, 11.4, s, sx, sy, ol)
	_sd_px(canvas, pos, -6.4, -19.8, 12.8, 9.4, s, sx, sy, ol)
	_sd_px(canvas, pos, -4.6, -20.2, 9.2, 10.2, s, sx, sy, skin_col)
	_sd_px(canvas, pos, -5.5, -19.0, 11.0, 8.2, s, sx, sy, skin_col)
	_sd_px(canvas, pos, -4.5, -11.2, 9.0, 1.1, s, sx, sy, skin_col.darkened(0.12))

	# 7. 진짜 던그리드 얼굴: 흰자/입/볼터치 없이 단색 1x2px 세로 점 눈동자 한 쌍만 깔끔하게
	var eye_cx: float = dir_x * 1.1
	_sd_px(canvas, pos, eye_cx - 2.6, -15.0, 1.0, 2.0, s, sx, sy, ol)
	_sd_px(canvas, pos, eye_cx + 1.6, -15.0, 1.0, 2.0, s, sx, sy, ol)

	# 8. 앞머리·옆머리(이마~어깨선) & 2종 액세서리(헤어밴드/스포츠 고글)
	_sd_hair_front(canvas, pos, style_idx, dir_x, s, sx, sy, ol, hair_col)
	_sd_accessory_front(canvas, pos, acc_idx, dir_x, s, sx, sy, ol, jersey_col)

	# 9. 몸통 부착형 팔 (idle: 차분히 밀착 / active: 어깨에서 자연스럽게 뻗음)
	_sd_attached_arms(canvas, pos, pose, dir_x, s, sx, sy, ol, jersey_col, shadow_col, skin_col)
