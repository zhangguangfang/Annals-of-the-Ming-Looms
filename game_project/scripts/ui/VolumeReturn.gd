extends CanvasLayer

var confirm := ConfirmationDialog.new()


func _ready() -> void:
	layer = 100
	confirm.title = "返回标题"
	confirm.dialog_text = "本卷经营进度不会保留。确认返回标题？"
	confirm.ok_button_text = "返回标题"
	confirm.cancel_button_text = "继续经营"
	confirm.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(confirm)
	confirm.confirmed.connect(_return_to_title)
	confirm.canceled.connect(_resume)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2:
		get_viewport().set_input_as_handled()
		get_tree().paused = true
		confirm.popup_centered()


func _resume() -> void:
	get_tree().paused = false


func _return_to_title() -> void:
	_resume()
	get_window().title = ProjectSettings.get_setting("application/config/name")
	get_tree().change_scene_to_file("res://scenes/TitleScreen.tscn")
