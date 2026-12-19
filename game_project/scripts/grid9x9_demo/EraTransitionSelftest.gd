extends SceneTree

var failed := false


func check(ok: bool, what: String) -> void:
	if ok:
		print("[PASS] ", what)
	else:
		failed = true
		printerr("[FAIL] ", what)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = load("res://scenes/Grid9x9Demo.tscn").instantiate()
	root.add_child(game)
	game.prologue.finish()
	check(game.era_film == null, "开局不播换代短卷")
	game.time_speed = 5.0
	for idx in [1, 2]:
		game._ask_next_era()
		game._confirm_next_era()
		# r1 版本先停在纪年过渡事件（1449 土木堡 / 1537 飞鱼服），裁决后再进入新朝并播放元年短卷。
		if game.modal_host.visible and game.era_index < idx:
			for button in game.modal_host.find_children("*", "Button", true, false):
				if button.is_visible_in_tree() and not button.disabled:
					button.pressed.emit()
					break
			game._process(0.1)
		var film = game.era_film
		check(film != null and film.chapter == idx - 1 and game.era_index == idx, "进入对应朝代 " + str(idx))
		if film == null:
			break
		var clock: float = game.court_remaining
		var food: float = game.grain
		var music = game.sound.film_music
		check(music.playing and not game.sound.play("build") and game.sound.night_player.volume_linear == 0.0, "只有音乐播放")
		game._process(50.0)
		check(game.era_elapsed == 0 and game.grain == food and game.court_remaining == clock, "时间、粮食和交期冻结")
		for muted in [true, false]:
			var event := InputEventKey.new()
			event.keycode = KEY_F8
			event.pressed = true
			root.push_input(event, true)
			check((music.volume_linear == 0.0) == muted and game.sound.muted == muted, "短卷遵循静音状态")
		var seconds := 0.0
		var skipped := false
		while game.era_film != null and seconds < 5.5:
			await process_frame
			seconds += root.get_process_delta_time()
			if idx == 2 and not skipped and seconds >= 0.6:
				skipped = true
				var skip := InputEventKey.new()
				skip.pressed = true
				skip.keycode = KEY_SPACE
				root.push_input(skip, true)
		check((seconds >= 4.77 and seconds <= 5.0) if idx == 1 else seconds < 1.0, "正常播放或空格跳过，耗时 %.2f 秒" % seconds)
		check(game.era_film == null and game.sound.film_music == null and game.modal_host.visible and game.paused, "结束时等待领命")
		for button in game.modal_host.find_children("*", "Button", true, false):
			if button.text.begins_with("遵旨领命"):
				button.pressed.emit()
				break
		await process_frame
		if game.modal_host.visible:
			for button in game.modal_host.find_children("*", "Button", true, false):
				if button.is_visible_in_tree() and not button.disabled:
					button.pressed.emit()
					break
	game._enter_era(1, false)
	check(game.era_film == null, "无弹窗初始化不播短卷")
	for player in game.sound.get_children():
		if player is AudioStreamPlayer:
			player.stop()
	game.queue_free()
	await process_frame
	await create_timer(0.4).timeout
	quit(1 if failed else 0)
