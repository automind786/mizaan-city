#!/usr/bin/env bash
set -e
HUD=scripts/plugins/RealLifeHUD.gd
SHOP=$(find scripts -name Marketplace.gd | head -n1)
[ -f scripts/plugins/VoiceMission.gd ] || { echo "Run install_voice.sh first"; exit 1; }
[ -f "$HUD" ] && [ -n "$SHOP" ] || { echo "RealLifeHUD.gd or Marketplace.gd not found"; exit 1; }

cat > scripts/plugins/HudDeclutter.gd <<'EOF'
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
EOF

indent_of() {
	local i
	i=$(awk '/^(static )?func /{f=1;next} f && /^[ \t]+[^ \t#]/{match($0,/^[ \t]+/);print substr($0,1,RLENGTH);exit}' "$1")
	printf '%s' "${i:-$'\t'}"
}

CALL='preload("res://scripts/plugins/HudDeclutter.gd").apply(self)'
if ! grep -q 'HudDeclutter' "$HUD"; then
	IND=$(indent_of "$HUD")
	if grep -qE '^func _ready\(\).*:[[:space:]]*(#.*)?$' "$HUD"; then
		LINE="$IND$CALL" awk '{print} /^func _ready\(\).*:[ \t]*(#.*)?$/ && !done {print ENVIRON["LINE"]; done=1}' "$HUD" > "$HUD.tmp"
		cat "$HUD.tmp" > "$HUD"; rm "$HUD.tmp"
	elif grep -q '^func _ready' "$HUD"; then
		echo "Unusual _ready in $HUD. Add this inside it: $CALL"
	else
		printf '\n\nfunc _ready() -> void:\n%s%s\n' "$IND" "$CALL" >> "$HUD"
	fi
fi

if ! grep -q 'func voice_order' "$SHOP"; then
	IND=$(indent_of "$SHOP")
	printf '\n\n# Optional voice order. Manual buying is unchanged.\nfunc voice_order(drink: String = "tea") -> void:\n%sVoiceMission.start(drink)\n' "$IND" >> "$SHOP"
fi
echo "Hooks added: $HUD and $SHOP"
