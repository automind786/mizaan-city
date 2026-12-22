extends Control

func _ready() -> void:
    var w := get_window()
    w.content_scale_size = Vector2i(1280, 720)
    w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
    DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
    $Center/Box/Start.pressed.connect(_on_start)

func _on_start() -> void:
    get_tree().change_scene_to_file("res://scenes/City.tscn")
