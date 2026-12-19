extends SceneTree

var failed := false


func check(ok: bool, label: String) -> void:
	if ok:
		print("[PASS] ", label)
	else:
		failed = true
		printerr("[FAIL] ", label)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var game = load("res://scenes/Grid9x9Demo.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var sound = game.sound
	var clips: Array = sound.Interactions.CLIPS
	check(clips.all(func(id): return sound.sfx_players.has(id) and sound.sfx_players[id].stream.get_length() > 0.05), "全部拟音可读取且具有有效时长")
	check(sound.night_player.stream.resource_path == sound.NIGHT_STREAM and sound.night_player.stream.loop, "夜间虫鸣溪水声可循环")
	game.prologue.next_note.pressed.emit()
	await process_frame
	check(sound.last_sfx == "page", "新建的札记按钮触发翻页声")
	game.prologue.skip.pressed.emit()
	await process_frame
	check(sound.last_sfx == "close", "合卷音与翻页音不同")
	game.speed_seal.pressed.emit()
	await process_frame
	check(sound.last_sfx == "time", "初始纪年按钮有钟声")
	game.paused = true
	game.time_speed = 1.0
	game.build_launcher.pressed.emit()
	await process_frame
	check(sound.last_sfx == "open", "打开建造菜单有木扣声")
	game._set_build_open(false)
	game._on_cell_clicked(game.START_WAREHOUSE_CELL)
	check(sound.last_sfx == "warehouse", "仓库开闩声")
	game._build_at(Vector2i(3, 5), "grain_field")
	game._on_cell_clicked(Vector2i(3, 5))
	check(sound.last_sfx == "field", "田地有谷物和鸟鸣声")
	game._build_at(Vector2i(2, 4), "plain_canal")
	game._process_construction(game._year_seconds())
	game._build_at(Vector2i(3, 4), "mill")
	check(sound.last_sfx == "build", "开工锤击声")
	game._process_construction(game._year_seconds() + 0.1)
	check(sound.last_sfx == "complete", "完工庆贺声")
	game._on_cell_clicked(Vector2i(3, 4))
	check(sound.last_sfx == "mill", "磨坊水轮声")
	game._open_resident_editor(game.residents[0])
	check(sound.last_sfx == "person", "居民衣袂和玉佩声")
	game._close_resident_editor()
	await process_frame
	game.street.button.pressed.emit()
	await process_frame
	check(sound.last_sfx == "open", "业务层已有开卷声，按钮不再叠加通用声")
	sound.set_muted(true)
	check(sound.sfx_players.values().all(func(p): return not p.playing), "静音立即停止所有短音效")
	check(not sound.play_building("mill"), "静音阻止地图音效")
	sound.set_muted(false)
	check(sound.play_building("mill"), "恢复声音后可再点击同一建筑")
	check(sound.day_player.stream.resource_path.ends_with("/yongle.ogg"), "永乐使用朝阙鸣钟")
	game.economy_panel.close()
	game.set_process(false)
	for era in [1, 2]:
		game._enter_era(era, false)
		sound.recompute_night(1.2)
		check(sound.day_player.playing and sound.day_player.stream.resource_path == sound.ERA_MUSIC[era] and sound.day_player.stream.loop and sound.day_player.stream.get_length() > 80, "换朝播放新曲并循环 " + str(era))
		check(sound.previous_music.playing and sound.previous_music.volume_linear > 0 and sound.day_player.volume_linear > 0, "新旧主题交叉淡入淡出")
		sound.set_muted(true)
		check(sound.day_player.volume_linear < 0.001 and sound.previous_music.volume_linear < 0.001 and sound.night_player.volume_linear < 0.001, "换曲时可同时静音")
		sound.set_muted(false)
		sound.recompute_night(1.3)
		check(not sound.previous_music.playing and sound.day_player.volume_linear > 0, "换曲后释放旧音轨")
	sound.stop_all()
	await create_timer(0.3).timeout
	game.queue_free()
	await process_frame
	quit(1 if failed else 0)
