extends Node3D

const Resident := preload("res://scripts/grid9x9_demo/SongtingResident.gd")
const Props := preload("res://scripts/grid9x9_demo/CityScenery.gd")
const FONT := preload("res://assets/fonts/MingKai.tres")
const DIRS := [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP]
var pending := []
var map_side := Resident.GRID_N
var office := Vector2i(4, 1)
var active := false
var at_office := false
var awarded := false
var caption := ""
var lead: Resident
var actors: Array[Resident] = []
var worker: Resident
var route := PackedVector3Array()
var cells: Array[Vector2i] = []
var box_root: Node3D
var lid: Node3D
var folded: Node3D
var scroll: Node3D
var phase := 0.0
var length := 0.0
var duration := 0.0
var forward := Vector3.FORWARD
var side := Vector3.RIGHT
var entry := Vector3.ZERO
var robe_name := ""


func enqueue(sel: Dictionary,mats: Array) -> void:
	pending.append([sel,mats])


# 从署门向外寻路。桥梁只走桥轴，铺好的街道优先于草地。
func plan(occupied: Dictionary) -> void:
	cells.clear()
	route.clear()
	var start := Vector2i(-1,-1)
	for offset in [Vector2i(0,2),Vector2i(1,2),Vector2i(-1,1),Vector2i(2,1),Vector2i(-1,0),Vector2i(2,0),Vector2i(0,-1),Vector2i(1,-1)]:
		var c: Vector2i = office + offset
		if Resident.is_walkable_cell(c,occupied, map_side) and not occupied.get(c,{}).get("bridge",false):
			start = c
			break
	if start.x < 0:
		return
	var costs := {start:0.0}
	var parent := {}
	var open := [start]
	var last := start
	var best := -INF
	while not open.is_empty():
		var current: Vector2i = open[0]
		for c in open:
			if costs[c] < costs[current]:
				current = c
		open.erase(current)
		var edge := current.x in [0,map_side-1] or current.y in [0,map_side-1]
		var score := (100.0 if edge else 0.0) + current.y*2.0 - float(costs[current]) - absf(current.x-office.x)*0.35
		if score>best and not occupied.get(current,{}).get("bridge",false):
			best = score
			last = current
		for d in DIRS:
			var n: Vector2i = current+d
			if not Resident.can_step_between(current,n,occupied, map_side):
				continue
			var cost := float(costs[current]) + (0.30 if occupied.has(n) else 1.0)
			if cost < float(costs.get(n,INF)):
				costs[n] = cost
				parent[n] = current
				if not n in open:
					open.append(n)
	if last == start:
		return
	while last != start:
		cells.append(last)
		last = parent[last]
	cells.append(start)
	for c in cells:
		route.append(Resident.cell_to_world_xz(c, map_side))
	forward = (route[-1]-route[-2]).normalized()
	side = Vector3.UP.cross(forward)
	entry = route[-1]
	length = (route.size()-1)*Resident.CELL_M
	duration = length/4.4


func start_event(occupied: Dictionary) -> void:
	var data: Array = pending.pop_front()
	plan(occupied)
	if route.is_empty():
		# 署门完全封闭时保留御赐奖励，不让队伍穿墙。
		awarded = true
		return
	active = true
	phase = 0.0
	caption = "奉旨入城"
	robe_name = data[0].form_label
	for i in range(3):
		var actor := Resident.new("official","礼部使者%d" % i,40,"官差",cells[0],Vector2i.UP,i==1)
		add_child(actor)
		actors.append(actor)
		if i != 1:
			Props.box(actor.body,Vector3(0.87,2.1,0.18),Vector3(0.08,3.4,0.08),Props.WOOD)
			Props.box(actor.body,Vector3(1.23,3.17,0.18),Vector3(0.7,1.08,0.06),Props.RED)
			Props.box(actor.body,Vector3(1.23,3.17,0.23),Vector3(0.4,0.4,0.05),Props.GOLD).rotation.z=PI/4.0
	lead = actors[1]
	lead.wear_design(data[0],data[1][0],data[1][1])
	scroll = Props.box(lead.hands,Vector3(0,-0.29,0.89),Vector3(1.22,0.74,0.08),Color("f7ce64"))
	for sign_dir in [-1,1]:
		Props.box(scroll,Vector3(sign_dir*0.61,0,0),Vector3(0.09,0.91,0.11),Props.WOOD)
	for depth in [-0.05,0.05]:
		for sign_y in [-1,1]:
			Props.box(scroll,Vector3(0,0.30*sign_y,depth),Vector3(1.08,0.045,0.02),Props.RED)
		Props.box(scroll,Vector3(0.34,-0.12,depth),Vector3(0.16,0.16,0.022),Color("9b2c1f"))
		var words := Label3D.new()
		words.font = FONT
		words.text = "敕\n谕"
		words.font_size = 82
		words.pixel_size = 0.0034
		words.line_spacing = -8.0
		words.modulate = Color("4a1d12")
		words.outline_size = 0
		words.double_sided = false
		words.position = Vector3(-0.06,0,0.058 if depth > 0.0 else -0.058)
		words.rotation.y = 0.0 if depth > 0.0 else PI
		scroll.add_child(words)
	scroll.hide()
	worker = Resident.new("weaver","织工",26,"工匠")
	add_child(worker)
	worker.position = grounded(entry+side*1.46,occupied)
	worker.rotation.y = atan2(-side.x,-side.z)
	box_root = Node3D.new()
	add_child(box_root)
	box_root.position = grounded(entry+side*0.82,occupied)
	Props.box(box_root,Vector3(0,0.18,0),Vector3(0.74,0.36,0.49),Props.RED)
	lid = Props.box(box_root,Vector3(0,0.4,0),Vector3(0.80,0.095,0.54),Props.WOOD)
	for x in [-0.26,0.26]:
		Props.box(box_root,Vector3(x,0.18,0),Vector3(0.045,0.37,0.5),Props.GOLD)
		Props.box(lid,Vector3(x,0,0),Vector3(0.045,0.104,0.555),Props.GOLD)
	folded = Props.box(box_root,Vector3.ZERO,Vector3(0.58,0.14,0.41),Color.WHITE)
	folded.material_override = data[1][0]
	Props.box(folded,Vector3(0,0.005,0),Vector3(0.09,0.15,0.425),Props.GOLD)


func grounded(point: Vector3, occupied: Dictionary) -> Vector3:
	point.y = Resident.sample_ground_y(point,occupied, map_side)
	return point


func focus_point() -> Vector3:
	return (entry if at_office else lead.position) + Vector3.UP*0.62


func advance(dt: float,occupied: Dictionary) -> void:
	if not active:
		if pending.is_empty():
			return
		start_event(occupied)
		if not active:
			return
	for i in range(1,cells.size()):
		if not Resident.can_step_between(cells[i-1],cells[i],occupied, map_side):
			finish()
			return
	phase += dt
	var t := phase-duration
	at_office = t >= 0 and t < 5.6
	var leaving := t >= 5.6
	if t >= 5.6+duration:
		finish()
		return
	for i in range(3):
		var actor := actors[i]
		var progress := clampf((phase if not leaving else duration-(t-5.6))/duration,0,1)
		var dist := progress*(length-(2-i)*1.25)
		var idx := mini(floori(dist/Resident.CELL_M),route.size()-2)
		var dir := (route[idx+1]-route[idx]).normalized()
		var pos := route[idx] + dir*(dist-idx*Resident.CELL_M)
		actor.visible = progress*length > i*1.25
		actor.position = grounded(pos,occupied)
		if leaving:
			dir = -dir
		if at_office:
			# 装箱时面向箱笼；宣旨时转身面向广场与近观镜头，让手中敕谕正对观众。
			dir = Vector3(0.435,0.0,0.9) if t >= 2.15 and t < 5.15 else (entry + side*0.95 - pos).normalized()
		actor.rotation.y = lerp_angle(actor.rotation.y,atan2(dir.x,dir.z),minf(1.0,dt*8))
		var stride := 0.0 if at_office else sin(phase*13.5+i)
		actor.feet[0].rotation.x = stride*0.44
		actor.feet[1].rotation.x = -stride*0.44
		actor.body.position.y = absf(stride)*0.08
	var pack := smoothstep(0.15,1.5,t)
	worker.body.rotation.x = 0.34*sin(pack*PI)
	worker.hands.rotation.x = -0.36*sin(pack*PI)
	folded.position = side*(0.52*(1.0-pack))+Vector3.UP*lerpf(0.58,0.30,pack)
	folded.visible = t < 1.5
	lid.position = Vector3(0,0.41,-0.26*(1.0-smoothstep(1.5,2.12,t)))
	lid.rotation.x = 1.48*(1.0-smoothstep(1.5,2.12,t))
	scroll.visible = t >= 2.15 and t < 5.15
	if t >= 0.0:
		caption = "工匠装箱" if t < 2.15 else "宣旨 · "+robe_name+"验讫，赐匾"
	if t >= 4.45:
		awarded = true
	if t >= 4.9:
		var carrier := actors[2]
		var destination := carrier.position + carrier.basis.z*0.37 + Vector3.UP*0.31
		box_root.position = grounded(entry+side*0.82,occupied).lerp(destination,smoothstep(4.9,5.6,t))
		if leaving:
			caption = "护送出城"


func finish() -> void:
	for child in get_children():
		child.queue_free()
	actors.clear()
	lead = null
	active = false
	at_office = false
	awarded = true
	caption = ""
