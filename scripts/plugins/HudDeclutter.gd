extends Node

# Fades right-side HUD buttons during a voice mission. They stay tappable.
const DIM := 0.4
var hud: Node
var _active := false
var _saved := {}

static func apply(target: Node) -> void:
	var d = load("res://scripts/plugins/HudDeclutter.gd").new()
	d.hud = target
	target.add_child(d)

func _process(_delta: float) -> void:
	var mission := get_node_or_null("/root/VoiceMission")
	var now: bool = mission != null and mission.item != ""
	if now == _active:
		return
	_active = now
	if now:
		var width := get_viewport().get_visible_rect().size.x
		var buttons := hud.find_children("*", "BaseButton", true, false)
		buttons.append_array(hud.find_children("*", "TouchScreenButton", true, false))
		for b in buttons:
			var x: float = b.get_global_rect().get_center().x if b is Control else b.global_position.x
			if x > width * 0.72:
				_saved[b] = b.modulate.a
				b.modulate.a = DIM
	else:
		for b in _saved:
			if is_instance_valid(b):
				b.modulate.a = _saved[b]
		_saved.clear()
