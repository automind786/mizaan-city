extends AudioStreamPlayer
class_name MizaanV7Sfx

var enabled: bool = true
var sample_rate: float = 22050.0

func _ready() -> void:
	var generator: AudioStreamGenerator = AudioStreamGenerator.new()
	generator.mix_rate = sample_rate
	generator.buffer_length = 0.45
	stream = generator
	playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	volume_db = -10.0

func tone(frequencies: Array[float]) -> void:
	if not enabled:
		return
	if not playing:
		play()
	var playback: AudioStreamGeneratorPlayback = get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	for frequency: float in frequencies:
		var frames: int = mini(1800, playback.get_frames_available())
		for frame: int in range(frames):
			var envelope: float = 1.0 - float(frame) / maxf(1.0, float(frames))
			var sample: float = sin(TAU * frequency * float(frame) / sample_rate) * envelope * 0.24
			playback.push_frame(Vector2(sample, sample))
