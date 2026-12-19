extends Node
## Procedural audio synthesis architecture + bus routing.
## Produces crisp sci-fi SFX without requiring external copyrighted audio files.
## Supports drop-in .ogg/.wav replacement under res://audio/.

var _player: AudioStreamPlayer
var _sfx_volume: float = 0.8
var _muted: bool = false

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.volume_db = linear_to_db(0.5)
	add_child(_player)

func set_volume(vol: float) -> void:
	_sfx_volume = clampf(vol, 0.0, 1.0)
	_muted = _sfx_volume <= 0.01

func play_sfx(sfx_name: String) -> void:
	if _muted or not is_inside_tree():
		return
	# Optional real file hook if user adds res://audio/<name>.ogg later
	var ext_path: String = "res://audio/%s.ogg" % sfx_name
	if ResourceLoader.exists(ext_path):
		_player.stream = load(ext_path)
		_player.play()
		return
	# Procedural fallback tone for instant playable feedback
	var freq_a: float = 440.0
	var freq_b: float = 660.0
	var dur: float = 0.14
	match sfx_name:
		"gravity_shift":
			freq_a = 260.0; freq_b = 580.0; dur = 0.11
		"crystal":
			freq_a = 720.0; freq_b = 1180.0; dur = 0.12
		"artifact":
			freq_a = 520.0; freq_b = 1480.0; dur = 0.28
		"warning":
			freq_a = 180.0; freq_b = 240.0; dur = 0.24
		"pulse", "null_breaker":
			freq_a = 140.0; freq_b = 980.0; dur = 0.34
		"collapse":
			freq_a = 95.0; freq_b = 55.0; dur = 0.22
		"death":
			freq_a = 220.0; freq_b = 62.0; dur = 0.42
	_play_synth(freq_a, freq_b, dur)

func _play_synth(f0: float, f1: float, duration: float) -> void:
	var sample_rate: int = 22050
	var sample_count: int = int(sample_rate * duration)
	var wav := AudioStreamWAV.new()
	wav.mix_rate = sample_rate
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	var phase: float = 0.0
	for i in range(sample_count):
		var t: float = float(i) / float(maxi(1, sample_count))
		var freq: float = lerpf(f0, f1, t)
		phase += TAU * freq / float(sample_rate)
		var env: float = (1.0 - t) * 0.28 * _sfx_volume
		var val: int = int(clampf(sin(phase) * env, -1.0, 1.0) * 32767.0)
		pcm.encode_s16(i * 2, val)
	wav.data = pcm
	_player.stream = wav
	_player.play()
