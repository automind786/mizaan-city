extends Node

signal mission_completed(item: String)

const Bridge = preload("res://scripts/plugins/VoiceBridge.gd")
const Matcher = preload("res://scripts/plugins/IntentMatcher.gd")
const Sidekick = preload("res://scripts/plugins/HindiSidekick.gd")
const Adaptive = preload("res://scripts/plugins/AdaptiveEnglish.gd")
const Overlay = preload("res://scripts/plugins/VoiceOverlay.gd")

const ASK := ["want", "give", "need", "please", "can", "may", "get", "like"]
const ITEMS := {
	"water": {"words": ["water"], "say": ["Water", "Water please", "Can I have some water, please?"]},
	"tea": {"words": ["tea", "chai", "tee"], "say": ["Tea", "Tea please", "Can I have one cup of tea, please?"]},
}

var bridge = Bridge.new()
var sidekick = Sidekick.new()
var level = Adaptive.new()
var ui = Overlay.new()
var item := ""
var _listen_next := false
var _fails := 0
var _hints := 0
var _turn := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	sidekick.bridge = bridge
	for n in [bridge, sidekick, level, ui]:
		add_child(n)
	ui.mic_pressed.connect(_on_mic)
	ui.picture_pressed.connect(_ask)
	bridge.speech_received.connect(_on_speech)
	bridge.voice_error.connect(_on_error)
	bridge.speak_finished.connect(_on_spoken)
	bridge.listening_changed.connect(_on_listening)
	bridge.voice_started.connect(sidekick.disarm)
	sidekick.silence_timeout.connect(_on_silence)

func start(which: String = "water") -> void:
	if not ITEMS.has(which):
		return
	bridge.stop_speaking()
	item = which
	ui.item = which
	_fails = 0
	_hints = 0
	_ask()

func _ask() -> void:
	if item == "":
		return
	bridge.stop_speaking()
	var lines := ["%s?" % item.capitalize(), "Do you want %s?" % item, "Hello! What would you like to drink?"]
	# At phase 3 the picture tells the player which drink to ask for
	_say_then_listen(func(): bridge.speak_npc(lines[level.phase - 1], level.rate()))

func _say_then_listen(speech: Callable) -> void:
	sidekick.disarm()
	_listen_next = true
	ui.state = "speaking"
	speech.call()

func _phrase() -> String:
	return ITEMS[item]["say"][level.phase - 1]

func _on_mic() -> void:
	if item == "":
		var keys := ITEMS.keys()
		start(keys[_turn % keys.size()])
	elif bridge.listening:
		_idle()
		bridge.stop_listening()
	else:
		bridge.stop_speaking()
		_hints = 0
		_listen_next = false
		bridge.start_listening()

func _on_spoken() -> void:
	if _listen_next:
		_listen_next = false
		bridge.start_listening()
	elif ui.state != "listening":
		ui.state = "idle"

func _on_listening(on: bool) -> void:
	if on:
		ui.state = "listening"
		sidekick.arm()
	elif ui.state == "listening":
		_idle()

func _idle() -> void:
	sidekick.disarm()
	_listen_next = false
	ui.state = "idle"

func _on_speech(text: String) -> void:
	if item == "":
		return
	sidekick.disarm()
	var groups: Array = [ITEMS[item]["words"]]
	if level.phase > 1:
		groups.append(ASK)
	if Matcher.matches(text, groups):
		var done := item
		item = ""
		_turn += 1
		level.success()
		_listen_next = false
		bridge.speak_npc("Very good! Here is your %s." % done, level.rate())
		ui.state = "ok"
		ui.item = ""
		mission_completed.emit(done)
		return
	level.fail()
	_fails += 1
	if _fails >= 2:
		_hint()
	else:
		_say_then_listen(func(): bridge.speak_npc("Sorry? Say it again.", level.rate()))
		ui.state = "retry"

func _hint() -> void:
	_hints += 1
	_say_then_listen(func(): sidekick.hint(_phrase(), level.rate()))

func _on_silence() -> void:
	if item == "":
		return
	bridge.stop_listening()
	if _hints < 3:
		_hint()
	else:
		_idle()

func _on_error(msg: String) -> void:
	push_warning("Voice: " + msg)
	if msg == "no-speech":
		_on_silence()
		return
	_idle()
	bridge.stop_listening()
	match msg:
		"not-allowed", "service-not-allowed": bridge.speak_hint("माइक की अनुमति दीजिए, फिर बटन दबाइए")
		"unsupported": bridge.speak_hint("यह गेम क्रोम ब्राउज़र में खोलिए")
		"network": bridge.speak_hint("इंटरनेट चालू कीजिए")
		"audio-capture": bridge.speak_hint("माइक चालू कीजिए")
