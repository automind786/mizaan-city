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
