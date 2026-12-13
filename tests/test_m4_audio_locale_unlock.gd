extends SceneTree

## M4 검증: SoundManager 16비트 BGM(menu/match) + play_cheer · LocaleManager KR/EN · PurchaseManager 1시즌 무료 체험 게이트 + UnlockModal

func _fail(msg: String) -> void:
	push_error("[FAIL] " + msg)
	quit(1)


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var snd: Object = root.get_node_or_null("SoundManager")
	var lm: Object = root.get_node_or_null("LocaleManager")
	var pm: Object = root.get_node_or_null("PurchaseManager")
	var gs: Object = root.get_node_or_null("GameState")
	if snd == null or lm == null or pm == null or gs == null:
		_fail("One or more M4 autoloads missing (Sound/Locale/Purchase/GameState)")
		return

	# 1. SoundManager BGM & play_cheer
	snd.call("play_bgm", "menu")
	if str(snd.call("get_active_bgm")) != "menu":
		_fail("BGM menu track did not activate")
		return
	snd.call("play_bgm", "match")
	if str(snd.call("get_active_bgm")) != "match":
		_fail("BGM match track did not activate")
		return
	snd.call("set_bgm_muted", true)
	if not bool(snd.call("is_bgm_muted")):
		_fail("BGM mute toggle failed")
		return
	snd.call("set_bgm_muted", false)
	snd.call("set_bgm_volume", 0.5)
	snd.call("play_cheer")
	snd.call("stop_bgm")
	if str(snd.call("get_active_bgm")) != "":
		_fail("stop_bgm failed")
		return

	# 2. LocaleManager KR <-> EN
	var prev_loc: String = str(lm.get("locale"))
	lm.call("set_locale", "en", false)
	if str(lm.call("tr_key", "settings", "설정")) != "SETTINGS":
		_fail("EN locale lookup failed")
		return
	lm.call("set_locale", "ko", false)
	if str(lm.call("tr_key", "settings", "SETTINGS")) != "설정":
		_fail("KO locale lookup failed")
		return
	lm.call("set_locale", prev_loc, false)

	# 3. PurchaseManager 1시즌 무료 체험 -> 시즌 2 게이트 -> 잠금 해제 -> 복원
	pm.call("reset_trial_for_test")
	if not bool(pm.call("can_advance_to_season", 1)):
		_fail("Season 1 must be allowed in trial")
		return
	if bool(pm.call("can_advance_to_season", 2)):
		_fail("Season 2 must be gated before purchase")
		return
	var res_buy: Dictionary = pm.call("purchase_full_version") as Dictionary
	if not bool(res_buy.get("ok", false)) or not bool(pm.call("can_advance_to_season", 2)):
		_fail("purchase_full_version failed")
		return
	var res_rest: Dictionary = pm.call("restore_purchases") as Dictionary
	if not bool(res_rest.get("unlocked", false)):
		_fail("restore_purchases failed after unlock")
		return

	# 4. UnlockModal UI 검증
	var um: UnlockModal = UnlockModal.new()
	root.add_child(um)
	um.open()
	if not um.visible:
		_fail("UnlockModal did not open")
		return
	um.queue_free()

	pm.call("reset_trial_for_test")
	print("[ALL PASSED] M4 BGM·환호 SFX · KR/EN 현지화 · 1시즌 체험 잠금해제 검증 완료!")
	quit(0)
