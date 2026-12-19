extends SceneTree

var failed := false

func _assert_true(value: bool, msg: String) -> void:
	if not value:
		failed = true
	print("[PASS] " if value else "[FAIL] ",msg)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var demo = load("res://scenes/Grid24x24.tscn").instantiate()
	root.add_child(demo)
	await process_frame
	demo.prologue.finish()
	var landscape = demo.get_node("Terrain24x24/Songting24")
	_assert_true(landscape.scale == Vector3.ONE and landscape.get_child_count() == 7, "独立原尺寸地形模型")
	var checked_cells := 0
	for y in 24:
		for x in 24:
			var cell := Vector2i(x, y)
			var world: Vector3 = demo._cell_to_world(cell)
			if demo._in_grid(cell) and demo._world_to_cell(world) == cell and demo.Resident.world_to_cell(world, 24) == cell and demo.Resident.in_grid(cell, 24):
				checked_cells += 1
	_assert_true(checked_cells == 576 and demo.GRID_N == 24, "24×24 全部格位与居民坐标一致")
	for edge in [Vector2i.ZERO, Vector2i(23,0), Vector2i(0,23), Vector2i(23,23)]:
		_assert_true(demo._can_place(edge, "road").ok, "边角可铺路 %s" % edge)
	for outside in [Vector2i(-1,0), Vector2i(0,-1), Vector2i(24,0), Vector2i(0,24)]:
		_assert_true(not demo._can_place(outside, "road").ok, "拒绝越界 %s" % outside)
	_assert_true(demo.occupied.size()==5 and demo.occupied[Vector2i(13,8)].id=="warehouse", "官署、仓库位置")
	demo.street.tribute.plan(demo.occupied)
	var cells: Array = demo.street.tribute.cells
	_assert_true(cells.front().y==23 and cells.back()==Vector2i(11,10),"仪仗从南界抵达官署")
	demo._set_free_build(true)
	_assert_true(demo._build_at(Vector2i(23,23),"road") and demo.occupied.has(Vector2i(23,23)), "最远角建造")
	_assert_true(not demo._can_place(Vector2i(23,22),"official_granary").ok,"多格建筑越界拦截")
	demo._set_free_build(false)
	demo.silver = 300.0
	demo._set_build_open(true)
	for kind in ["forest", "rocks"]:
		demo.selected_build_id = kind
		var valid := true
		var funds: float = demo.silver
		for i in 6:
			var cell := Vector2i(16+i, 17 if kind=="forest" else 18)
			if i < 3:
				demo.next_nature[kind] = i
			demo.build_turn = i % 4
			demo._update_placement_cursor(cell)
			var preview: String = demo.hover_model.scene_file_path
			if not demo._build_at(cell, kind):
				valid = false
				continue
			var rec: Dictionary = demo.occupied[cell]
			valid = valid and rec.style in [0,1,2] and rec.node.get_child(0).scene_file_path == preview
			valid = valid and not rec.has("construction_remaining") and rec.turn == i % 4 and not demo._can_place(cell, kind).ok
			demo._demolish_at(cell)
			valid = valid and not demo.occupied.has(cell)
		_assert_true(valid and is_equal_approx(demo.silver, funds - 12.0), kind + " 三式预览、随机建造、转向、占地及扣银返半")
	var center := Vector2i(16, 15)
	var dirs = demo.NETWORKS.DIRECTIONS
	var fits := true
	for mask in 16:
		var tiles := {center: {"id":"wall"}}
		for i in 4:
			if mask & (1 << i):
				tiles[center + dirs[i]] = {"id":"wall"}
		var layout: Vector2i = demo.NETWORKS.layout_at(tiles,center,"wall")
		var actual := layout.x
		for i in layout.y:
			actual = ((actual << 1) & 15) | (actual >> 3)
		fits = fits and actual == mask and demo.NETWORKS.model_at(tiles,center,"wall",layout) != null
	_assert_true(fits, "城墙四向全部 16 种组合有匹配模型和转向")
	demo._build_at(center,"wall")
	for d in dirs:
		demo._build_at(center+d,"wall")
	_assert_true(demo.occupied[center].network_layout.x==15 and not demo._can_place(center,"gate").ok,"十字墙及城门限制")
	demo._demolish_at(center+Vector2i.UP)
	_assert_true(demo.occupied[center].network_layout.x==14,"拆去北侧后自动变丁字")
	demo._demolish_at(center+Vector2i.LEFT)
	_assert_true(demo.occupied[center].network_layout.x==6,"拆去西侧后自动变转角")
	demo._demolish_at(center+Vector2i.DOWN)
	_assert_true(demo.occupied[center].network_layout.x==1,"只余一侧时收口")
	demo._build_at(center+Vector2i.LEFT,"wall")
	_assert_true(demo._build_at(center,"gate") and demo.occupied[center].network_layout.y%2==1,"直墙改水平城门")
	demo._build_at(center+Vector2i.UP,"road")
	demo._build_at(center+Vector2i.DOWN,"road")
	_assert_true(demo.occupied[center+Vector2i.UP].network_layout==Vector2i(1,2) and demo.Resident.can_step_between(center,center+Vector2i.DOWN,demo.occupied,24) and not demo.Resident.can_step_between(center,center+Vector2i.RIGHT,demo.occupied,24),"门洞接路且仅沿门洞通行")
	demo._demolish_at(center)
	_assert_true(demo.occupied[center+Vector2i.UP].network_layout.x==0 and demo.occupied[center+Vector2i.RIGHT].network_layout.x==0,"拆门后墙路同步刷新")
	demo.sound.stop_all()
	await create_timer(0.6).timeout
	demo.queue_free()
	await process_frame
	quit(1 if failed else 0)
