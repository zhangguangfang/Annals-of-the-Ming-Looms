extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	failed = failed or not ok
	print(("[PASS] " if ok else "[FAIL] ") + label)


func _run() -> void:
	var title = load("res://scenes/TitleScreen.tscn").instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	title._on_menu_pressed("volumes")
	await process_frame
	var buttons: Array[Button] = []
	for child in title._modal_body.get_children():
		if child is Button:
			buttons.append(child)
	check(buttons.size() == 2 and title._modal_layer.visible, "标题页可选两个任务专卷")
	buttons[1].pressed.emit()
	await create_timer(0.6).timeout
	var game = current_scene
	check(game is Node3D and game.current_task == 0, "五道敕令从呈样开始")
	var silver: float = game.stock.silver
	game._fail_task()
	check(game.task_failed and game.stock.silver < silver, "逾期问责扣银")
	game._order_action()
	check(not game.task_failed and game.task_time_left < game.TASKS[0].seconds, "补办缩短交期")
	game.set_process(false)
	for index in range(5):
		var task: Dictionary = game.TASKS[index]
		game.last_quality = 90
		if task.kind == "stock":
			game.stock[task.key] = task.count
		else:
			game.stock.robe_fabric = 1
			game.stock.badges = 1
			game.stock.gold_thread = 1
			game.design_shape = task.shape
			game.design_color = task.color
			game.design_badge = task.badge
			game.design_rank = 1 if index == 4 else 3
			game._craft_design()
		game._order_action()
		check(game.current_task == index and game.task_complete, task.title + " 交旨")
		game._order_action()
	check(game.ended, "五道敕令可结案")
	game.get_node("Return")._return_to_title()
	await process_frame
	await process_frame
	title = current_scene
	title._on_menu_pressed("volumes")
	title._modal_body.get_child(0).pressed.emit()
	await create_timer(0.65).timeout
	var demo = current_scene.get_node("MingZhizaoDemo")
	check(demo.tutorial_panel.is_open(), "官局纪事从掌柜教习开始")
	demo.tutorial_panel.skip_tutorial()
	check(is_instance_valid(demo.event_dialog), "跳过教学后进入永乐开卷")
	current_scene.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
