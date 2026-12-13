extends Node

## AudioStreamGenerator 기반 16비트 레트로 효과음(SFX) 프로시저럴 합성 싱글톤 (Autoload)
## 외부 음원 파일 없이 실시간 파형을 생성하며, --headless 더미 오디오에서도 오류 없이 동작합니다.

signal mute_changed(is_muted: bool)

const MIX_RATE: float = 22050.0
const BUFFER_SEC: float = 0.25
const MAX_VOICES: int = 8

var muted: bool = false
var volume: float = 0.65

var _player: AudioStreamPlayer = AudioStreamPlayer.new()
var _generator: AudioStreamGenerator = AudioStreamGenerator.new()
var _playback: AudioStreamGeneratorPlayback = null
var _voices: Array[Dictionary] = []
var _last_play_msec: Dictionary = {}
var _noise_seed: int = 1337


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


func _process(_delta: float) -> void:
	if _playback == null:
		return
	var avail: int = _playback.get_frames_available()
	if avail <= 0:
		return

	if muted or _voices.is_empty():
		# 버퍼 언더런 방지를 위해 소량의 무음 프레임만 보충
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
	trill_depth: float = 0.0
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
		"trill_depth": trill_depth
	})
