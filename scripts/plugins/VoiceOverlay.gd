extends CanvasLayer

signal mic_pressed
signal picture_pressed

var state := "idle"
var item := ""
var _btn := Button.new()

func _ready() -> void:
layer = 120
_btn.text = "MIC"
_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
_btn.offset_left = -130
_btn.offset_top = -220
_btn.offset_right = -20
_btn.offset_bottom = -110
_btn.pressed.connect(func(): mic_pressed.emit())
add_child(_btn)

func _process(_delta: float) -> void:
_btn.text = "STOP" if state == "listening" else ("OK" if state == "ok" else "MIC")
