extends Node

const SAVE := "user://voice_level.cfg"
const RATES := [0.7, 0.85, 1.0]
var phase := 1
var streak := 0
var retries := 0

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		phase = clampi(cfg.get_value("voice", "phase", 1), 1, 3)

func rate() -> float:
	return RATES[phase - 1]

func success() -> void:
	retries = 0
	streak += 1
	if streak >= 2 and phase < 3:
		phase += 1
		streak = 0
	_save()

func fail() -> void:
	streak = 0
	retries += 1
	if retries >= 2 and phase > 1:
		phase -= 1
		retries = 0
	_save()

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("voice", "phase", phase)
	cfg.save(SAVE)
