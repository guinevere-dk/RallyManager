class_name RotationManager
extends RefCounted

## 배구 6인 로테이션, 리베로 예외 교체(MB 1번 자리 서브 차례 보호),
## 더블 스위치(왕복 4회·역교체 포함) 및 세트당 6회 교체 한도를 관리하는 순수 로직 클래스

const DEFAULT_MAX_SUBS_PER_SET: int = 6

# 인덱스 0..5는 각각 코트 자리 1번..6번을 의미
# 1번: 우측 후위(서브), 2번: 우측 전위, 3번: 중앙 전위, 4번: 좌측 전위, 5번: 좌측 후위, 6번: 중앙 후위
var max_subs_per_set: int = DEFAULT_MAX_SUBS_PER_SET
var starter_ids: Array[String] = []
var libero_id: String = ""
var bench_ids: Array[String] = []

var subs_used_this_set: int = 0
var is_double_switched: bool = false
var ds_orig_setter_id: String = ""
var ds_orig_opposite_id: String = ""
var ds_backup_setter_id: String = ""
var ds_backup_attacker_id: String = ""


func _init() -> void:
	var main_loop: MainLoop = Engine.get_main_loop()
	if main_loop is SceneTree:
		var tree: SceneTree = main_loop as SceneTree
		if tree.root != null:
			var dm: Object = tree.root.get_node_or_null("DataManager")
			if dm != null and dm.has_method("get_const"):
				max_subs_per_set = int(dm.call("get_const", "max_subs_per_set", DEFAULT_MAX_SUBS_PER_SET))


func setup(p_starters: Array, p_libero: String, p_bench: Array) -> void:
	starter_ids.clear()
	for s in p_starters:
		starter_ids.append(str(s))
	libero_id = p_libero
	bench_ids.clear()
	for b in p_bench:
		bench_ids.append(str(b))
	reset_for_new_set()


func reset_for_new_set() -> void:
	subs_used_this_set = 0
	is_double_switched = false
	ds_orig_setter_id = ""
	ds_orig_opposite_id = ""
	ds_backup_setter_id = ""
	ds_backup_attacker_id = ""


## 서브권 획득 시 시계 방향 로테이션 이동 (2->1, 3->2, 4->3, 5->4, 6->5, 1->6)
func rotate_clockwise() -> void:
	if starter_ids.size() < 6:
		return
	var first_player: String = str(starter_ids.pop_front())
	starter_ids.push_back(first_player)


## 실제 코트 위 1~6번 자리에 서 있는 선수 ID 배열 반환 (리베로 자동 교체 규칙 적용)
func get_active_court_ids(players_db: Dictionary, is_serving_team: bool) -> Array[String]:
	var active: Array[String] = []
	if starter_ids.size() < 6:
		return active
	var libero_used: bool = false

	for idx in range(6):
		var pos_num: int = idx + 1
		var pid: String = starter_ids[idx]
		var pdata: Dictionary = players_db.get(pid, {}) as Dictionary
		var pos_role: String = str(pdata.get("pos", "OH"))

		# 후위(1, 5, 6번)에 위치한 미들 블로커(MB)는 리베로와 자동 교체
		# 단, 1번 자리에서 본인 팀 서브 차례일 때는 MB가 직접 서브를 넣도록 예외 처리
		var is_back_row: bool = (pos_num == 1 or pos_num == 5 or pos_num == 6)
		var is_mb_serve_turn: bool = (pos_num == 1 and is_serving_team)

		if is_back_row and pos_role == "MB" and not is_mb_serve_turn and not libero_used and libero_id != "":
			active.append(libero_id)
			libero_used = true
		else:
			active.append(pid)

	return active


## 더블 스위치 활성화 가능 여부 및 수석코치 분기 안내 반환
func evaluate_double_switch_state(players_db: Dictionary) -> Dictionary:
	if is_double_switched:
		var has_slots_and_bench: bool = (
			starter_ids.has(ds_backup_attacker_id)
			and starter_ids.has(ds_backup_setter_id)
			and bench_ids.has(ds_orig_setter_id)
			and bench_ids.has(ds_orig_opposite_id)
		)
		var can_reverse: bool = (subs_used_this_set + 2 <= max_subs_per_set) and has_slots_and_bench
		var back_s_ready: bool = false
		for back_idx in [0, 4, 5]:
			if back_idx < starter_ids.size() and starter_ids[back_idx] == ds_backup_setter_id:
				back_s_ready = true
				break
		var reverse_tip: String = "주전 세터·아포짓 복귀 (교체 2회 소모)"
		if subs_used_this_set + 2 > max_subs_per_set:
			reverse_tip = "잔여 교체 횟수 부족 (6회 한도)"
		elif not has_slots_and_bench:
			reverse_tip = "더블 스위치 복귀 대상 불일치"
		return {
			"mode": "REVERSE",
			"enabled": can_reverse,
			"recommend_now": can_reverse and back_s_ready,
			"tooltip": reverse_tip
		}

	if subs_used_this_set + 2 > max_subs_per_set:
		return {
			"mode": "ACTIVATE",
			"enabled": false,
			"recommend_now": false,
			"tooltip": "세트당 교체 한도(6회) 부족"
		}

	var backup_s_id: String = _find_bench_by_pos(players_db, "S")
	var backup_op_id: String = _find_bench_by_pos(players_db, "OP")
	if backup_op_id == "":
		backup_op_id = _find_bench_by_pos(players_db, "OH")

	if backup_s_id == "" or backup_op_id == "":
		return {
			"mode": "ACTIVATE",
			"enabled": false,
			"recommend_now": false,
			"tooltip": "벤치 백업 S/OP 부족 (1:1 원포인트 교체 권장)"
		}

	var start_s_idx: int = _find_starter_index_by_pos(players_db, "S")
	var start_op_idx: int = _find_starter_index_by_pos(players_db, "OP")
	if start_s_idx == -1 or start_op_idx == -1:
		return {
			"mode": "ACTIVATE",
			"enabled": false,
			"recommend_now": false,
			"tooltip": "코트 내 S/OP 포지션 구성 불가"
		}

	# 주전 세터가 전위(2, 3, 4번 자리 = 인덱스 1, 2, 3)에 올라왔는지 확인
	var setter_in_front: bool = (start_s_idx == 1 or start_s_idx == 2 or start_s_idx == 3)
	return {
		"mode": "ACTIVATE",
		"enabled": true,
		"recommend_now": setter_in_front,
		"tooltip": "원터치 더블 스위치 실행 (교체 2회 소모)"
	}


## 원터치 더블 스위치 또는 주전 역교체 실행 (왕복 총 4회 소모)
func toggle_double_switch(players_db: Dictionary) -> Dictionary:
	var status: Dictionary = evaluate_double_switch_state(players_db)
	if not bool(status.get("enabled", false)):
		return {"ok": false, "message": str(status.get("tooltip", "더블 스위치 불가"))}

	if not is_double_switched:
		if subs_used_this_set + 2 > max_subs_per_set:
			return {"ok": false, "message": "세트당 교체 한도(6회) 부족"}

		var s_idx: int = _find_starter_index_by_pos(players_db, "S")
		var op_idx: int = _find_starter_index_by_pos(players_db, "OP")
		var b_s_id: String = _find_bench_by_pos(players_db, "S")
		var b_op_id: String = _find_bench_by_pos(players_db, "OP")
		if b_op_id == "":
			b_op_id = _find_bench_by_pos(players_db, "OH")

		if s_idx == -1 or op_idx == -1 or b_s_id == "" or b_op_id == "":
			return {"ok": false, "message": "더블 스위치 포지션 매칭 실패"}

		ds_orig_setter_id = starter_ids[s_idx]
		ds_orig_opposite_id = starter_ids[op_idx]
		ds_backup_setter_id = b_s_id
		ds_backup_attacker_id = b_op_id

		# 주전 세터 자리에는 백업 공격수 투입, 주전 아포짓 자리에는 백업 세터 투입
		bench_ids.erase(b_s_id)
		bench_ids.erase(b_op_id)
		bench_ids.append(ds_orig_setter_id)
		bench_ids.append(ds_orig_opposite_id)

		starter_ids[s_idx] = ds_backup_attacker_id
		starter_ids[op_idx] = ds_backup_setter_id

		if players_db.has(ds_backup_attacker_id):
			(players_db[ds_backup_attacker_id] as Dictionary)["onepoint_ready"] = true
		if players_db.has(ds_backup_setter_id):
			(players_db[ds_backup_setter_id] as Dictionary)["onepoint_ready"] = true

		subs_used_this_set += 2
		is_double_switched = true
		return {"ok": true, "message": "더블 스위치 발동! 전위 3공격수 체제 가동 (%d/%d)" % [subs_used_this_set, max_subs_per_set]}

	# 역교체 복귀: 정확히 추적된 백업 ID의 슬롯만 원 주전과 맞바꿈
	if subs_used_this_set + 2 > max_subs_per_set:
		return {"ok": false, "message": "잔여 교체 횟수 부족 (6회 한도)"}

	var cur_b_atk_idx: int = starter_ids.find(ds_backup_attacker_id)
	var cur_b_set_idx: int = starter_ids.find(ds_backup_setter_id)
	if cur_b_atk_idx == -1 or cur_b_set_idx == -1 or not bench_ids.has(ds_orig_setter_id) or not bench_ids.has(ds_orig_opposite_id):
		return {"ok": false, "message": "더블 스위치 역교체 대상 슬롯 확인 실패"}

	bench_ids.erase(ds_orig_setter_id)
	bench_ids.erase(ds_orig_opposite_id)
	bench_ids.append(ds_backup_attacker_id)
	bench_ids.append(ds_backup_setter_id)

	starter_ids[cur_b_atk_idx] = ds_orig_setter_id
	starter_ids[cur_b_set_idx] = ds_orig_opposite_id

	if players_db.has(ds_orig_setter_id):
		(players_db[ds_orig_setter_id] as Dictionary)["onepoint_ready"] = true
	if players_db.has(ds_orig_opposite_id):
		(players_db[ds_orig_opposite_id] as Dictionary)["onepoint_ready"] = true

	subs_used_this_set += 2
	is_double_switched = false
	ds_orig_setter_id = ""
	ds_orig_opposite_id = ""
	ds_backup_setter_id = ""
	ds_backup_attacker_id = ""
	return {"ok": true, "message": "주전 세터·아포짓 역교체 복귀 완료! (%d/%d)" % [subs_used_this_set, max_subs_per_set]}


## 일반 1:1 선수 교체 (리베로 교체는 횟수 미차감)
func substitute_one_to_one(players_db: Dictionary, court_slot_idx: int, bench_player_id: String) -> Dictionary:
	if not bench_ids.has(bench_player_id) or court_slot_idx < 0 or court_slot_idx >= starter_ids.size():
		return {"ok": false, "message": "잘못된 교체 대상입니다."}

	var in_pdata: Dictionary = players_db.get(bench_player_id, {}) as Dictionary
	var in_role: String = str(in_pdata.get("pos", ""))
	if in_role == "L":
		var old_lib: String = libero_id
		bench_ids.erase(bench_player_id)
		if old_lib != "":
			bench_ids.append(old_lib)
		libero_id = bench_player_id
		return {"ok": true, "message": "주전 리베로 교체 완료 (교체 횟수 미차감)"}

	if subs_used_this_set + 1 > max_subs_per_set:
		return {"ok": false, "message": "세트당 최대 교체 횟수(%d회)를 모두 사용했습니다." % max_subs_per_set}

	var out_pid: String = starter_ids[court_slot_idx]
	bench_ids.erase(bench_player_id)
	bench_ids.append(out_pid)
	starter_ids[court_slot_idx] = bench_player_id
	subs_used_this_set += 1

	if players_db.has(bench_player_id):
		(players_db[bench_player_id] as Dictionary)["onepoint_ready"] = true

	var warning: String = ""
	if is_double_switched and (max_subs_per_set - subs_used_this_set < 2):
		warning = " (주의: 잔여 교체 부족으로 더블 스위치 역교체 불가)"

	return {"ok": true, "message": "선수 교체 완료 (%d/%d)%s" % [subs_used_this_set, max_subs_per_set, warning]}


func get_sub_warning_text() -> String:
	if is_double_switched:
		return "⚠️ 주전 복귀(역교체)를 위해 최소 2회 교체 여유가 필요합니다."
	return ""


func get_remaining_subs() -> int:
	return maxi(0, max_subs_per_set - subs_used_this_set)


func _find_bench_by_pos(players_db: Dictionary, target_pos: String) -> String:
	for pid in bench_ids:
		var pdata: Dictionary = players_db.get(pid, {}) as Dictionary
		if str(pdata.get("pos", "")) == target_pos:
			return pid
	return ""


func _find_starter_index_by_pos(players_db: Dictionary, target_pos: String) -> int:
	for i in range(starter_ids.size()):
		var pdata: Dictionary = players_db.get(starter_ids[i], {}) as Dictionary
		if str(pdata.get("pos", "")) == target_pos:
			return i
	return -1
