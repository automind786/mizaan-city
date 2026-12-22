extends CharacterBody2D

@export var speed := 320.0
var speed_factor := 1.0
var joystick: Node = null

func _physics_process(_delta: float) -> void:
    var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
    if joystick and joystick.direction != Vector2.ZERO:
        dir = joystick.direction
    velocity = dir * speed * speed_factor
    move_and_slide()
