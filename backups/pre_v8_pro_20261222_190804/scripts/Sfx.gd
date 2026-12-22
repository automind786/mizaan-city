extends Node

const RATE := 22050.0
# Har note: Vector2(frequency Hz, seconds)
const SOUNDS: Dictionary = {
	"click": [Vector2(660, 0.05)],
	"coin": [Vector2(988, 0.07), Vector2(1319, 0.16)],
	"mission": [Vector2(523, 0.1), Vector2(659, 0.1), Vector2(784, 0.18), Vector2(988, 0.06), Vector2(1319, 0.14)],
	"level": [Vector2(392, 0.1), Vector2(523, 0.1), Vector2(659, 0.1), Vector2(784, 0.12), Vector2(1047, 0.3)],
}

var muted := false
var _player: AudioStreamPlayer

func _ready() -> void:
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = RATE
	stream.buffer_length = 1.0
	_player = AudioStreamPlayer.new()
	_player.stream = stream
	# Web ka default "Sample" mode generator nahi chalata
	_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_player)

func beep(id: String) -> void:
	if muted:
		return
	var frames := PackedVector2Array()
	var notes: Array = SOUNDS[id]
	for note: Vector2 in notes:
		var count: int = int(note.y * RATE)
		for i: int in count:
			var fade: float = minf(1.0, i / 100.0) * (1.0 - float(i) / count)
			var v: float = sin(TAU * note.x * i / RATE) * 0.25 * fade
			frames.append(Vector2(v, v))
	_player.stop()
	_player.play()
	var playback: AudioStreamGeneratorPlayback = _player.get_stream_playback()
	playback.push_buffer(frames)

func stop_all() -> void:
	_player.stop()
