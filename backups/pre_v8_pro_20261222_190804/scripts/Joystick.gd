extends Control

const RADIUS := 110.0
var direction := Vector2.ZERO
var finger := -1
var base := Vector2.ZERO
var knob := Vector2.ZERO

func _ready() -> void:
    resized.connect(_reset)
    _reset()

func _reset() -> void:
    finger = -1
    direction = Vector2.ZERO
    base = Vector2(200, size.y - 180)
    knob = base
    queue_redraw()

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and finger == -1 and event.position.x < size.x * 0.5 and event.position.y > size.y * 0.3:
            finger = event.index
            base = event.position
            knob = base
            queue_redraw()
        elif not event.pressed and event.index == finger:
            _reset()
    elif event is InputEventScreenDrag and event.index == finger:
        var offset: Vector2 = (event.position - base).limit_length(RADIUS)
        knob = base + offset
        direction = offset / RADIUS
        queue_redraw()

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        _reset()

func _draw() -> void:
    draw_circle(base, RADIUS, Color(1, 1, 1, 0.2))
    draw_circle(knob, 48.0, Color(1, 1, 1, 0.6))
