#!/usr/bin/env bash
set -e
[ -f project.godot ] || { echo "Run this from the mizaan-city root (where project.godot is)"; exit 1; }
mkdir -p scripts/plugins

cat > scripts/plugins/VoiceBridge.gd <<'EOF'
extends Node

signal speech_received(transcript: String) # alternatives joined by "|"
signal voice_error(msg: String)
signal listening_changed(on: bool)
signal voice_started
signal speak_finished

# Android/offline plug-in point: set to an object with start_listening(), stop_listening(),
# speak(text, lang, rate), stop_speaking(); it then calls on_event(type, data) on this node.
var native: Object = null
var listening := false
var _queue: Array = []
var _busy := false
var _cb: JavaScriptObject
var _js: JavaScriptObject

const JS := """
window.mzVoice = {
  rec: null, cb: null, u: null, n: 0,
  send(t, d) { if (this.cb) this.cb(t, String(d || '')); },
  listen() {
    const R = window.SpeechRecognition || window.webkitSpeechRecognition;
    if (!R) { this.send('error', 'unsupported'); return; }
    this.stop();
    const r = new R();
    this.rec = r;
    r.lang = 'en-IN'; r.interimResults = false; r.maxAlternatives = 5; r.continuous = false;
    r.onstart = () => { if (this.rec === r) this.send('state', 'on'); };
    r.onspeechstart = () => { if (this.rec === r) this.send('voice', ''); };
    r.onresult = e => {
      if (this.rec !== r) return;
      const a = e.results[e.results.length - 1];
      this.send('result', Array.from(a).map(x => x.transcript).join('|'));
    };
    r.onerror = e => { if (this.rec === r) this.send('error', e.error); };
    r.onend = () => { if (this.rec === r) { this.rec = null; this.send('state', 'off'); } };
    try { r.start(); } catch (e) { this.send('error', e.message); }
  },
  stop() {
    const r = this.rec;
    if (!r) return;
    this.rec = null; r.abort(); this.send('state', 'off');
  },
  hush() { this.n++; if (window.speechSynthesis) speechSynthesis.cancel(); },
  say(text, lang, rate) {
    if (!window.speechSynthesis) { this.send('spoken', ''); return; }
    this.hush();
    const id = this.n;
    const u = new SpeechSynthesisUtterance(text);
    this.u = u; u.lang = lang; u.rate = rate;
    const v = speechSynthesis.getVoices().find(v => v.lang.replace('_', '-') === lang);
    if (v) u.voice = v;
    let done = false;
    const fin = () => { if (done || id !== this.n) return; done = true; this.send('spoken', ''); };
    u.onend = fin; u.onerror = fin;
    setTimeout(fin, 3000 + text.length * 150 / rate);
    speechSynthesis.speak(u);
  }
};
"""

func _ready() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval(JS, true)
	_js = JavaScriptBridge.get_interface("mzVoice")
	_cb = JavaScriptBridge.create_callback(_on_js)
	_js.cb = _cb

func _on_js(args: Array) -> void:
	on_event.call_deferred(str(args[0]), str(args[1]))

func on_event(type: String, data: String) -> void:
	match type:
		"result": speech_received.emit(data)
		"error": voice_error.emit(data)
		"voice": voice_started.emit()
		"spoken": _next()
		"state":
			listening = data == "on"
			listening_changed.emit(listening)

func start_listening() -> void:
	if native:
		native.start_listening()
	elif _js:
		_js.listen()
	else:
		voice_error.emit("unsupported")

func stop_listening() -> void:
	if native:
		native.stop_listening()
	elif _js:
		_js.stop()

func speak_npc(text: String, rate: float) -> void:
	_enqueue(text, "en-IN", rate)

func speak_hint(text: String) -> void:
	_enqueue(text, "hi-IN", 0.9)

func stop_speaking() -> void:
	_queue.clear()
	_busy = false
	if native:
		native.stop_speaking()
	elif _js:
		_js.hush()

func _enqueue(text: String, lang: String, rate: float) -> void:
	stop_listening()
	_queue.append([text, lang, rate])
	if not _busy:
		_next()

func _next() -> void:
	if _queue.is_empty():
		_busy = false
		speak_finished.emit()
		return
	_busy = true
	var q: Array = _queue.pop_front()
	if native:
		native.speak(q[0], q[1], q[2])
	elif _js:
		_js.say(q[0], q[1], q[2])
	else:
		_next.call_deferred()
EOF

cat > scripts/plugins/IntentMatcher.gd <<'EOF'
extends RefCounted

# groups: [[synonyms], [synonyms]] -> each group needs one hit in the same alternative
static func matches(transcript: String, groups: Array) -> bool:
	for alt in transcript.to_lower().split("|", false):
		var words := _clean(alt).split(" ", false)
		var all_hit := true
		for group in groups:
			if not _any(words, group):
				all_hit = false
				break
		if all_hit:
			return true
	return false

static func _clean(s: String) -> String:
	var out := ""
	for c in s:
		out += c if (c >= "a" and c <= "z") else " "
	return out

static func _any(words: PackedStringArray, group: Array) -> bool:
	for w in words:
		for k in group:
			if _close(w, k):
				return true
	return false

static func _close(w: String, k: String) -> bool:
	if w == k:
		return true
	if k.length() <= 3 or w.length() < 3:
		return false
	if _sound(w) == _sound(k) and _sound(k).length() >= 3:
		return true
	return _distance(w, k) <= (1 if k.length() <= 5 else 2)

# Rough Indian-English sound key: v=w, z=j, ph=f, vowels after first letter ignored
static func _sound(s: String) -> String:
	var t := s.replace("ph", "f").replace("w", "v").replace("z", "j")
	var out := t.left(1)
	for c in t.substr(1):
		if not "aeiouyh".contains(c) and c != out.right(1):
			out += c
	return out

static func _distance(a: String, b: String) -> int:
	var prev := range(b.length() + 1)
	for i in a.length():
		var cur := [i + 1]
		for j in b.length():
			var cost := 0 if a[i] == b[j] else 1
			cur.append(mini(mini(cur[j] + 1, prev[j + 1] + 1), prev[j] + cost))
		prev = cur
	return prev[b.length()]
EOF

cat > scripts/plugins/AdaptiveEnglish.gd <<'EOF'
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
EOF

cat > scripts/plugins/HindiSidekick.gd <<'EOF'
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
EOF

cat > scripts/plugins/VoiceOverlay.gd <<'EOF'
extends CanvasLayer

signal mic_pressed
signal picture_pressed

var state := "idle" # idle, speaking, listening, ok, retry
var item := ""
var _mic := Button.new()
var _pic := Button.new()

func _ready() -> void:
	layer = 100
	_setup(_mic, Vector2(-200, -200), 180, _draw_mic, mic_pressed)
	_setup(_pic, Vector2(-180, -360), 140, _draw_pic, picture_pressed)

func _setup(b: Button, offset: Vector2, size: float, painter: Callable, out: Signal) -> void:
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.focus_mode = Control.FOCUS_NONE
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.offset_left = offset.x
	b.offset_top = offset.y
	b.offset_right = offset.x + size
	b.offset_bottom = offset.y + size
	b.draw.connect(painter)
	b.pressed.connect(func(): out.emit())
	add_child(b)

func _process(_delta: float) -> void:
	_pic.visible = item != ""
	_mic.queue_redraw()
	_pic.queue_redraw()

func _draw_mic() -> void:
	var c := Vector2(90, 90)
	var colors := {"idle": Color("1e73e8"), "speaking": Color("777777"), "listening": Color("e53935"), "ok": Color("2e9d46"), "retry": Color("f59e0b")}
	if state == "listening":
		var pulse := 8.0 * (1.0 + sin(Time.get_ticks_msec() / 150.0))
		_mic.draw_circle(c, 74 + pulse, Color(0.9, 0.2, 0.2, 0.35))
	_mic.draw_circle(c, 72, colors[state])
	if state == "ok":
		_mic.draw_polyline(PackedVector2Array([Vector2(52, 92), Vector2(80, 120), Vector2(130, 62)]), Color.WHITE, 14)
		return
	_mic.draw_circle(Vector2(90, 62), 18, Color.WHITE)
	_mic.draw_rect(Rect2(72, 62, 36, 30), Color.WHITE)
	_mic.draw_circle(Vector2(90, 92), 18, Color.WHITE)
	_mic.draw_arc(Vector2(90, 90), 32, 0, PI, 24, Color.WHITE, 7)
	_mic.draw_line(Vector2(90, 122), Vector2(90, 140), Color.WHITE, 7)

func _draw_pic() -> void:
	_pic.draw_circle(Vector2(70, 70), 68, Color.WHITE)
	var ink := Color("333333")
	if item == "water":
		_pic.draw_colored_polygon(PackedVector2Array([Vector2(47, 62), Vector2(93, 62), Vector2(86, 112), Vector2(54, 112)]), Color("4fc3f7"))
		_pic.draw_polyline(PackedVector2Array([Vector2(40, 28), Vector2(52, 114), Vector2(88, 114), Vector2(100, 28)]), ink, 6)
	elif item == "tea":
		_pic.draw_rect(Rect2(38, 62, 52, 46), Color("b5723a"))
		_pic.draw_arc(Vector2(90, 82), 16, -PI / 2, PI / 2, 16, ink, 6)
		_pic.draw_line(Vector2(28, 114), Vector2(112, 114), ink, 6)
		for x in [50, 64, 78]:
			_pic.draw_polyline(PackedVector2Array([Vector2(x, 52), Vector2(x + 6, 40), Vector2(x, 28)]), Color("999999"), 4)
EOF

cat > scripts/plugins/VoiceMission.gd <<'EOF'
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
EOF

LINE='VoiceMission="*res://scripts/plugins/VoiceMission.gd"'
if ! grep -q '^VoiceMission=' project.godot; then
	if grep -q '^\[autoload\]' project.godot; then
		sed -i "/^\[autoload\]/a $LINE" project.godot
	else
		printf '\n[autoload]\n\n%s\n' "$LINE" >> project.godot
	fi
fi
echo "Voice module installed."
