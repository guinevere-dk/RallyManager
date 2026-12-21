extends Node

## AudioStreamGenerator 기반 16비트 레트로 효과음(SFX) + 프로시저럴 BGM(menu/match) + 관중 환호(play_cheer) 싱글톤 (Autoload)

signal mute_changed(is_muted: bool)
signal bgm_mute_changed(is_muted: bool)

const MIX_RATE: float = 22050.0
const BUFFER_SEC: float = 0.25
const MAX_VOICES: int = 8

# 128스텝(8마디 A-A'-B-C) 풀 멜로디 BGM 패턴 (MIDI 노트 번호, 0 = 쉼표)
# 메뉴: 따뜻하고 경쾌한 클럽하우스 테마 (C-G-Am-Em-F-C-Dm-G7, 128스텝 @ 0.21s ≈ 26.9초 루프)
const MENU_MELODY: Array[int] = [
	# Bar 1 (C -> G)
	72, 0, 76, 0, 79, 0, 76, 74, 71, 0, 74, 0, 67, 0, 0, 0,
	# Bar 2 (Am -> Em)
	69, 0, 72, 0, 76, 0, 72, 0, 71, 0, 67, 0, 64, 0, 0, 0,
	# Bar 3 (F -> C)
	65, 0, 69, 0, 72, 0, 76, 0, 79, 0, 76, 72, 74, 0, 0, 0,
	# Bar 4 (Dm -> G7)
	74, 0, 77, 0, 76, 74, 72, 0, 71, 0, 74, 0, 67, 0, 71, 0,
	# Bar 5 (C -> G, A' 리프팅)
	72, 0, 76, 79, 84, 0, 79, 76, 74, 0, 79, 0, 71, 0, 0, 0,
	# Bar 6 (Am -> F)
	76, 0, 79, 81, 79, 0, 76, 0, 77, 0, 76, 74, 72, 0, 0, 0,
	# Bar 7 (F -> G)
	69, 0, 72, 77, 76, 0, 74, 0, 71, 0, 74, 79, 76, 0, 74, 0,
	# Bar 8 (Dm -> G -> C 해상 턴어라운드)
	74, 0, 72, 71, 72, 0, 76, 0, 72, 0, 0, 0, 67, 0, 0, 0
]
const MENU_HARMONY: Array[int] = [
	64, 0, 0, 0, 67, 0, 0, 0, 62, 0, 0, 0, 59, 0, 0, 0,
	60, 0, 0, 0, 64, 0, 0, 0, 59, 0, 0, 0, 55, 0, 0, 0,
	60, 0, 0, 0, 65, 0, 0, 0, 64, 0, 0, 0, 60, 0, 0, 0,
	62, 0, 0, 0, 65, 0, 0, 0, 59, 0, 0, 0, 62, 0, 0, 0,
	64, 0, 0, 0, 67, 0, 0, 0, 62, 0, 0, 0, 59, 0, 0, 0,
	64, 0, 0, 0, 69, 0, 0, 0, 65, 0, 0, 0, 60, 0, 0, 0,
	65, 0, 0, 0, 69, 0, 0, 0, 62, 0, 0, 0, 67, 0, 0, 0,
	62, 0, 0, 0, 59, 0, 0, 0, 64, 0, 0, 0, 60, 0, 0, 0
]
const MENU_BASS: Array[int] = [
	48, 0, 55, 0, 48, 0, 55, 0, 43, 0, 50, 0, 43, 0, 50, 0,
	45, 0, 52, 0, 45, 0, 52, 0, 40, 0, 47, 0, 40, 0, 47, 0,
	41, 0, 48, 0, 41, 0, 48, 0, 48, 0, 55, 0, 48, 0, 55, 0,
	50, 0, 57, 0, 50, 0, 57, 0, 43, 0, 50, 0, 55, 0, 50, 0,
	48, 0, 55, 0, 48, 0, 55, 0, 43, 0, 50, 0, 43, 0, 50, 0,
	45, 0, 52, 0, 45, 0, 52, 0, 41, 0, 48, 0, 41, 0, 48, 0,
	41, 0, 48, 0, 41, 0, 48, 0, 43, 0, 50, 0, 43, 0, 50, 0,
	50, 0, 43, 0, 48, 0, 55, 0, 48, 0, 0, 0, 43, 0, 0, 0
]

# 매치: 박진감 넘치는 배구 코트 아케이드 테마 (Am-F-C-G-Dm-E7, 128스텝 @ 0.16s ≈ 20.5초 루프)
const MATCH_MELODY: Array[int] = [
	# Bar 1 (Am)
	69, 0, 72, 76, 81, 0, 79, 76, 72, 0, 76, 0, 69, 0, 0, 0,
	# Bar 2 (F -> G)
	69, 0, 77, 0, 76, 74, 72, 0, 74, 0, 79, 0, 74, 0, 0, 0,
	# Bar 3 (C -> G/B -> Am)
	72, 0, 76, 79, 84, 0, 83, 0, 81, 0, 79, 76, 74, 0, 0, 0,
	# Bar 4 (Dm -> E7)
	74, 0, 77, 81, 79, 0, 76, 0, 76, 0, 74, 72, 71, 0, 0, 0,
	# Bar 5 (후렴 리프트: F -> G)
	77, 0, 81, 0, 79, 77, 76, 0, 79, 0, 83, 0, 81, 79, 76, 0,
	# Bar 6 (Am -> F)
	81, 0, 84, 0, 83, 81, 79, 0, 77, 0, 76, 74, 72, 0, 0, 0,
	# Bar 7 (Dm -> G -> C)
	74, 0, 77, 81, 79, 0, 74, 0, 76, 0, 79, 84, 79, 0, 0, 0,
	# Bar 8 (F -> E7 클라이맥스 브릿지)
	77, 0, 76, 74, 76, 0, 74, 72, 71, 0, 76, 0, 80, 0, 83, 0
]
const MATCH_HARMONY: Array[int] = [
	64, 0, 0, 0, 69, 0, 0, 0, 64, 0, 0, 0, 60, 0, 0, 0,
	65, 0, 0, 0, 69, 0, 0, 0, 67, 0, 0, 0, 62, 0, 0, 0,
	64, 0, 0, 0, 67, 0, 0, 0, 64, 0, 0, 0, 60, 0, 0, 0,
	65, 0, 0, 0, 69, 0, 0, 0, 64, 0, 0, 0, 68, 0, 0, 0,
	69, 0, 0, 0, 65, 0, 0, 0, 67, 0, 0, 0, 71, 0, 0, 0,
	69, 0, 0, 0, 64, 0, 0, 0, 65, 0, 0, 0, 60, 0, 0, 0,
	65, 0, 0, 0, 62, 0, 0, 0, 64, 0, 0, 0, 67, 0, 0, 0,
	65, 0, 0, 0, 62, 0, 0, 0, 64, 0, 0, 0, 68, 0, 71, 0
]
const MATCH_BASS: Array[int] = [
	45, 45, 57, 45, 45, 0, 57, 45, 45, 45, 57, 45, 45, 0, 52, 0,
	41, 41, 53, 41, 41, 0, 53, 41, 43, 43, 55, 43, 43, 0, 50, 0,
	48, 48, 60, 48, 47, 0, 59, 47, 45, 45, 57, 45, 45, 0, 52, 0,
	50, 50, 62, 50, 50, 0, 57, 50, 40, 40, 52, 40, 40, 0, 56, 0,
	41, 41, 53, 41, 41, 0, 53, 41, 43, 43, 55, 43, 43, 0, 55, 0,
	45, 45, 57, 45, 45, 0, 57, 45, 41, 41, 53, 41, 41, 0, 48, 0,
	50, 50, 62, 50, 43, 43, 55, 43, 48, 48, 60, 48, 48, 0, 55, 0,
	41, 41, 53, 41, 50, 50, 57, 50, 40, 40, 52, 40, 56, 0, 59, 0
]

var muted: bool = false
var volume: float = 0.65
var bgm_muted: bool = false
var bgm_volume: float = 0.35

var _player: AudioStreamPlayer = AudioStreamPlayer.new()
var _generator: AudioStreamGenerator = AudioStreamGenerator.new()
var _playback: AudioStreamGeneratorPlayback = null
var _voices: Array[Dictionary] = []
var _last_play_msec: Dictionary = {}
var _noise_seed: int = 1337

var _bgm_player: AudioStreamPlayer = AudioStreamPlayer.new()
var _bgm_gen: AudioStreamGenerator = AudioStreamGenerator.new()
var _bgm_pb: AudioStreamGeneratorPlayback = null
var _bgm_track: String = ""
var _bgm_playing: bool = false
var _bgm_sample_pos: int = 0
var _bgm_mel_phase: float = 0.0
var _bgm_harm_phase: float = 0.0
var _bgm_bass_phase: float = 0.0


func _ready() -> void:
	_generator.mix_rate = MIX_RATE
	_generator.buffer_length = BUFFER_SEC
	_player.stream = _generator
	_player.volume_db = -4.0
	add_child(_player)
	_player.play()
	var pb: AudioStreamPlayback = _player.get_stream_playback()
	if pb is AudioStreamGeneratorPlayback:
		_playback = pb as AudioStreamGeneratorPlayback

	_bgm_gen.mix_rate = MIX_RATE
	_bgm_gen.buffer_length = BUFFER_SEC
	_bgm_player.stream = _bgm_gen
	_bgm_player.volume_db = -8.0
	add_child(_bgm_player)
	_bgm_player.play()
	var bpb: AudioStreamPlayback = _bgm_player.get_stream_playback()
	if bpb is AudioStreamGeneratorPlayback:
		_bgm_pb = bpb as AudioStreamGeneratorPlayback


func _process(_delta: float) -> void:
	_process_sfx()
	_process_bgm()


func _process_sfx() -> void:
	if _playback == null:
		return
	var avail: int = _playback.get_frames_available()
	if avail <= 0:
		return

	if muted or _voices.is_empty():
		var silence_frames: int = mini(avail, 256)
		for _i in range(silence_frames):
			_playback.push_frame(Vector2.ZERO)
		return

	var dt: float = 1.0 / MIX_RATE
	var frames_to_push: int = mini(avail, 1024)
	for _i in range(frames_to_push):
		var mix: float = 0.0
		var idx: int = _voices.size() - 1
		while idx >= 0:
			var v: Dictionary = _voices[idx]
			var delay: float = float(v.get("delay", 0.0))
			if delay > 0.0:
				v["delay"] = delay - dt
				idx -= 1
				continue

			var dur: float = float(v["duration"])
			var el: float = float(v["elapsed"])
			if el >= dur:
				_voices.remove_at(idx)
				idx -= 1
				continue

			var progress: float = clampf(el / maxf(0.0001, dur), 0.0, 1.0)
			var freq: float = lerpf(float(v["f0"]), float(v["f1"]), progress)
			var trill_hz: float = float(v.get("trill_hz", 0.0))
			if trill_hz > 0.0:
				freq += sin(el * TAU * trill_hz) * float(v.get("trill_depth", 0.0))

			var phase: float = float(v["phase"]) + freq * dt
			if phase >= 1.0:
				phase -= floorf(phase)
			v["phase"] = phase

			var env: float = (1.0 - progress)
			var env_pow: float = env * env
			if bool(v.get("flat_env", false)):
				var atk_e: float = minf(1.0, el / 0.015)
				var rel_e: float = clampf((1.0 - progress) / 0.12, 0.0, 1.0)
				env_pow = atk_e * rel_e
			var wave: String = str(v["wave"])
			var sample: float = 0.0
			if wave == "square":
				sample = 1.0 if phase < 0.5 else -1.0
			elif wave == "triangle":
				sample = 4.0 * absf(phase - 0.5) - 1.0
			elif wave == "saw":
				sample = 2.0 * phase - 1.0
			elif wave == "sine":
				sample = sin(phase * TAU)
			elif wave == "noise":
				_noise_seed = (_noise_seed * 1664525 + 1013904223) & 0x7FFFFFFF
				sample = (float(_noise_seed % 2000) / 1000.0) - 1.0

			mix += sample * float(v["gain"]) * env_pow
			v["elapsed"] = el + dt
			idx -= 1

		var out_v: float = clampf(mix * volume, -0.92, 0.92)
		_playback.push_frame(Vector2(out_v, out_v))


func _process_bgm() -> void:
	if _bgm_pb == null:
		return
	var avail: int = _bgm_pb.get_frames_available()
	if avail <= 0:
		return
	if bgm_muted or not _bgm_playing or _bgm_track == "":
		var sil: int = mini(avail, 256)
		for _i in range(sil):
			_bgm_pb.push_frame(Vector2.ZERO)
		return

	var is_match: bool = (_bgm_track == "match")
	var mel_arr: Array[int] = MATCH_MELODY if is_match else MENU_MELODY
	var harm_arr: Array[int] = MATCH_HARMONY if is_match else MENU_HARMONY
	var bass_arr: Array[int] = MATCH_BASS if is_match else MENU_BASS
	var step_sec: float = 0.16 if is_match else 0.21
	var step_samples: int = maxi(1, int(roundf(step_sec * MIX_RATE)))
	var loop_samples: int = mel_arr.size() * step_samples
	var dt: float = 1.0 / MIX_RATE
	var frames: int = mini(avail, 768)

	for _i in range(frames):
		var step_idx: int = (_bgm_sample_pos / step_samples) % mel_arr.size()
		var within: float = float(_bgm_sample_pos % step_samples) / float(step_samples)
		_bgm_sample_pos = (_bgm_sample_pos + 1) % loop_samples
		var atk_env: float = minf(1.0, within * 10.0)

		var m_midi: int = mel_arr[step_idx]
		var h_midi: int = harm_arr[step_idx] if step_idx < harm_arr.size() else 0
		var b_midi: int = bass_arr[step_idx] if step_idx < bass_arr.size() else 0
		var s_mix: float = 0.0
		if m_midi > 0:
			var mf: float = 440.0 * pow(2.0, float(m_midi - 69) / 12.0)
			_bgm_mel_phase += mf * dt
			if _bgm_mel_phase >= 1.0:
				_bgm_mel_phase -= floorf(_bgm_mel_phase)
			# 부드러운 사인+트라이앵글 혼합 멜로디 (장시간 청취 피로 최소화)
			var sine_v: float = sin(_bgm_mel_phase * TAU)
			var tri_m: float = 4.0 * absf(_bgm_mel_phase - 0.5) - 1.0
			var lead: float = sine_v * 0.62 + tri_m * 0.38
			var m_env: float = atk_env * clampf(1.0 - within * 0.68, 0.15, 1.0)
			s_mix += lead * 0.20 * m_env
		if h_midi > 0:
			var hf: float = 440.0 * pow(2.0, float(h_midi - 69) / 12.0)
			_bgm_harm_phase += hf * dt
			if _bgm_harm_phase >= 1.0:
				_bgm_harm_phase -= floorf(_bgm_harm_phase)
			var pad_v: float = sin(_bgm_harm_phase * TAU)
			var h_env: float = minf(1.0, within * 6.0) * clampf(1.0 - within * 0.45, 0.25, 1.0)
			s_mix += pad_v * 0.10 * h_env
		if b_midi > 0:
			var bf: float = 440.0 * pow(2.0, float(b_midi - 69) / 12.0)
			_bgm_bass_phase += bf * dt
			if _bgm_bass_phase >= 1.0:
				_bgm_bass_phase -= floorf(_bgm_bass_phase)
			var tri_b: float = 4.0 * absf(_bgm_bass_phase - 0.5) - 1.0
			var b_env: float = atk_env * clampf(1.0 - within * 0.55, 0.2, 1.0)
			s_mix += tri_b * 0.22 * b_env

		var out_b: float = clampf(s_mix * bgm_volume, -0.75, 0.75)
		_bgm_pb.push_frame(Vector2(out_b, out_b))


func play_bgm(track: String) -> void:
	var norm: String = "match" if track == "match" else "menu"
	if _bgm_playing and _bgm_track == norm:
		return
	_bgm_track = norm
	_bgm_playing = true
	_bgm_sample_pos = 0


func stop_bgm() -> void:
	_bgm_playing = false


func get_active_bgm() -> String:
	return _bgm_track if _bgm_playing else ""


func set_bgm_muted(p_muted: bool) -> void:
	if bgm_muted == p_muted:
		return
	bgm_muted = p_muted
	bgm_mute_changed.emit(bgm_muted)


func is_bgm_muted() -> bool:
	return bgm_muted


func set_bgm_volume(p_vol: float) -> void:
	bgm_volume = clampf(p_vol, 0.0, 1.0)


func get_bgm_volume() -> float:
	return bgm_volume


func set_muted(p_muted: bool) -> void:
	if muted == p_muted:
		return
	muted = p_muted
	if muted:
		_voices.clear()
	mute_changed.emit(muted)


func toggle_mute() -> bool:
	set_muted(not muted)
	return muted


func is_muted() -> bool:
	return muted


func set_volume(p_vol: float) -> void:
	volume = clampf(p_vol, 0.0, 1.0)


func get_volume() -> float:
	return volume


func play_click() -> void:
	if not _can_trigger("click", 45):
		return
	_push_voice("square", 880.0, 1320.0, 0.045, 0.22)


func play_serve(speed: float = 1.0) -> void:
	var cd: int = 120 if speed >= 2.5 else (95 if speed >= 1.8 else 75)
	if not _can_trigger("serve", cd):
		return
	_push_voice("triangle", 195.0, 72.0, 0.13, 0.42)
	_push_voice("noise", 400.0, 120.0, 0.055, 0.20)


func play_receive(speed: float = 1.0) -> void:
	var cd: int = 140 if speed >= 2.5 else (100 if speed >= 1.8 else 70)
	if not _can_trigger("receive", cd):
		return
	_push_voice("triangle", 360.0, 540.0, 0.085, 0.28)


func play_spike(speed: float = 1.0) -> void:
	var cd: int = 135 if speed >= 2.5 else (105 if speed >= 1.8 else 80)
	if not _can_trigger("spike", cd):
		return
	_push_voice("saw", 165.0, 48.0, 0.18, 0.36)
	_push_voice("noise", 600.0, 140.0, 0.09, 0.28)


func play_block(speed: float = 1.0) -> void:
	var cd: int = 135 if speed >= 2.5 else (105 if speed >= 1.8 else 80)
	if not _can_trigger("block", cd):
		return
	_push_voice("square", 135.0, 52.0, 0.16, 0.34)
	_push_voice("triangle", 95.0, 44.0, 0.14, 0.30)


func play_whistle() -> void:
	if not _can_trigger("whistle", 260):
		return
	_push_voice("sine", 2650.0, 2600.0, 0.34, 0.28, 0.0, 28.0, 110.0)


func play_timeout_buzzer() -> void:
	if not _can_trigger("timeout_buzzer", 400):
		return
	# 경기장 전자 부저음(삐이이— 0.6초): 사인파 + 스퀘어파 혼합
	_push_voice("square", 440.0, 434.0, 0.60, 0.22, 0.0, 0.0, 0.0, true)
	_push_voice("sine", 880.0, 872.0, 0.60, 0.14, 0.0, 0.0, 0.0, true)
	_push_voice("sine", 220.0, 217.0, 0.58, 0.10, 0.0, 0.0, 0.0, true)


func play_score(is_home: bool) -> void:
	if not _can_trigger("score", 140):
		return
	if is_home:
		_push_voice("square", 523.25, 523.25, 0.075, 0.22, 0.0)
		_push_voice("square", 659.25, 659.25, 0.075, 0.22, 0.07)
		_push_voice("square", 783.99, 783.99, 0.14, 0.26, 0.14)
	else:
		_push_voice("triangle", 293.66, 261.63, 0.09, 0.24, 0.0)
		_push_voice("triangle", 220.00, 196.00, 0.14, 0.26, 0.085)


func play_cheer() -> void:
	if not _can_trigger("cheer", 500):
		return
	_push_voice("noise", 750.0, 1200.0, 0.42, 0.24, 0.0)
	_push_voice("square", 523.25, 523.25, 0.09, 0.18, 0.02)
	_push_voice("square", 659.25, 659.25, 0.09, 0.18, 0.09)
	_push_voice("square", 783.99, 1046.50, 0.20, 0.22, 0.16)


func play_paper_unfold() -> void:
	if not _can_trigger("paper", 220):
		return
	_push_voice("noise", 1600.0, 480.0, 0.15, 0.22, 0.0)
	_push_voice("triangle", 220.0, 110.0, 0.06, 0.16, 0.04)


func _can_trigger(tag: String, cooldown_ms: int) -> bool:
	if muted:
		return false
	var now: int = Time.get_ticks_msec()
	var last: int = int(_last_play_msec.get(tag, -9999))
	if now - last < cooldown_ms:
		return false
	_last_play_msec[tag] = now
	return true


func _push_voice(
	wave: String,
	f0: float,
	f1: float,
	duration: float,
	gain: float,
	delay: float = 0.0,
	trill_hz: float = 0.0,
	trill_depth: float = 0.0,
	flat_env: bool = false
) -> void:
	if _voices.size() >= MAX_VOICES:
		_voices.remove_at(0)
	_voices.append({
		"wave": wave,
		"f0": f0,
		"f1": f1,
		"duration": duration,
		"elapsed": 0.0,
		"gain": gain,
		"phase": 0.0,
		"delay": delay,
		"trill_hz": trill_hz,
		"trill_depth": trill_depth,
		"flat_env": flat_env
	})
