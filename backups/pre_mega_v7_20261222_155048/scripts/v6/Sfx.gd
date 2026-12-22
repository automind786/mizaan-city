extends Node
class_name MizaanV6Sfx

var enabled: bool = true
var player: AudioStreamPlayer

func _ready() -> void:
	player = AudioStreamPlayer.new()
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.stereo = false
	var samples: PackedByteArray = PackedByteArray()
	for i: int in range(1102):
		var value: float = sin(TAU * 660.0 * float(i) / 22050.0) * 0.12 * (1.0 - float(i) / 1102.0)
		var sample: int = int(clampf(value, -1.0, 1.0) * 32767.0)
		samples.append(sample & 255)
		samples.append((sample >> 8) & 255)
	stream.data = samples
	player.stream = stream
	add_child(player)

func click() -> void:
	if enabled and player != null:
		player.play()
