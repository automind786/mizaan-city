extends "res://scripts/plugins/PluginBase.gd"

const RATE: float = 22050.0
const NAMES: Array[String] = ["Audio: Off", "Rain patter", "Gentle breeze"]
var mode: int = 0
var player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var button: Button
var low: float = 0.0
var drop: float = 0.0
var phase: float = 0.0

func _ready() -> void:
	setup_ui(92)
	var gen: AudioStreamGenerator = AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.3
	player = AudioStreamPlayer.new()
	player.stream = gen
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	player.volume_db = -8.0
	add_child(player)
	button = make_button(root, NAMES[0], _cycle)
	button.add_theme_font_size_override("font_size", 16)
	button.position = Vector2(root.size.x - 122, root.size.y * 0.38 + 240)
	mode = int(load_state("radio", {"mode": 0})["mode"]) % NAMES.size()
	_apply()

func _cycle() -> void:
	mode = (mode + 1) % NAMES.size()
	save_state("radio", {"mode": mode})
	_apply()

func _apply() -> void:
	button.text = NAMES[mode]
	player.stop()
	playback = null
	if mode > 0:
		player.play()
		playback = player.get_stream_playback() as AudioStreamGeneratorPlayback

func _process(_delta: float) -> void:
	if playback == null:
		return
	var frames: PackedVector2Array = PackedVector2Array()
	frames.resize(playback.get_frames_available())
	for i: int in frames.size():
		var noise: float = randf_range(-1.0, 1.0)
		var v: float = 0.0
		if mode == 1:
			low = lerpf(low, noise, 0.35)
			if randf() < 0.0015:
				drop = randf_range(0.2, 0.5)
			drop *= 0.985
			v = low * 0.18 + noise * drop * 0.5
		else:
			phase = fposmod(phase + TAU * 0.12 / RATE, TAU)
			low = lerpf(low, noise, 0.04)
			v = low * (0.9 + 0.6 * sin(phase))
		frames[i] = Vector2(v, v)
	playback.push_buffer(frames)
