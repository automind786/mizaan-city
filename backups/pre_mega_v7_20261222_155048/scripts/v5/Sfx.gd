extends AudioStreamPlayer
var muted: bool = false

func _ready() -> void:
	var g: AudioStreamGenerator = AudioStreamGenerator.new()
	g.mix_rate = 22050.0
	g.buffer_length = 0.6
	stream = g
	playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	volume_db = -8.0

func beep(notes: Array[float]) -> void:
	if muted:
		return
	if not playing:
		play()
	var pb: AudioStreamGeneratorPlayback = get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	for hz: float in notes:
		for i: int in range(mini(2200, pb.get_frames_available())):
			var s: float = sin(TAU * hz * float(i) / 22050.0) * (1.0 - float(i) / 2200.0) * 0.4
			pb.push_frame(Vector2(s, s))
