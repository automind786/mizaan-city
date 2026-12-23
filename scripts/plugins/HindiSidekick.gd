extends Node

signal silence_timeout

var bridge: Node
var _timer := Timer.new()

func _ready() -> void:
	_timer.one_shot = true
	_timer.wait_time = 5.0
	_timer.timeout.connect(func(): silence_timeout.emit())
	add_child(_timer)

func arm() -> void:
	_timer.start()

func disarm() -> void:
	_timer.stop()

func hint(phrase: String, rate: float) -> void:
	disarm()
	bridge.speak_hint("ऐसे बोलिए")
	bridge.speak_npc(phrase, rate)
