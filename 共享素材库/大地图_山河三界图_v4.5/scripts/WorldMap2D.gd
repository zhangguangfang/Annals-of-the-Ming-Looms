extends Control
class_name WorldMap2D
## 《负岳》第一张地图：水墨神话史诗风 2D 大世界选关地图（参照《造梦西游》选关交互 + 2D 卡通神兽踏云跳跃动画）

signal enter_stage_requested(stage_id: int)
signal locked_stage_clicked(stage_id: int)

const DESIGN_W := 1920.0
const DESIGN_H := 1080.0

const STAGE_ZONE := {1: 1, 2: 2, 3: 3, 4: 0}   # 0 = 终章：全图雾散
const FOG_SHADER := preload("res://Fuyue_Shaders/fog_dissolve.gdshader")
const SAVE_PATH := "user://fuyue_progress.cfg"
# 三域雾心（归一化）与消散半径，与 build_world_map_v4.py 的 ZONES（cx/cy/rx/ry）一一对应
const FOG_ZONES := [
	{"center": Vector2(0.20833, 0.29444), "spread": 0.6562},   # 苍原
	{"center": Vector2(0.82813, 0.70833), "spread": 0.4904},   # 九霄
	{"center": Vector2(0.44792, 0.73148), "spread": 0.4937},   # 瀚海
]

const STAGES := [
	{
		"id": 1,
		"tag": "第一关",
		"name": "苍原初辟",
		"realm": "第一域 · 人间青绿",
		"accent": Color(0.36, 0.61, 0.53),
		"pos": Vector2(405, 348),
		"bixi_offset": Vector2(-150, 6),
		"tex": "res://assets/world_map/stage_1_grassland.png",
		"zones": "开放区域：石碑【北 · 白浮翠甸】【南 · 昌平芳洲】（两大草地营城区）",
		"outer": "神兽身下：百丈高崖之下连绵苍茫的青黛草原与远河",
		"desc": "神兽负岳初行至苍原山麓。先民依中央初立石碑南北两片沃野草甸安家筑城，引天山瑶池清泉入白浮水车，兴建云笺书院与芳洲鱼灯市井。此域为青绿晨光：淡彩群峰、天池飞瀑、青溪草甸，青龙隐于云雾，悬空古寺依崖而立。"
	},
	{
		"id": 2,
		"tag": "第二关",
		"name": "九霄星汉",
		"realm": "第二域 · 天界星火",
		"accent": Color(0.48, 0.51, 0.72),
		"pos": Vector2(1580, 722),
		"bixi_offset": Vector2(132, -12),
		"tex": "res://assets/world_map/stage_2_highsky.png",
		"zones": "新增开放：石碑【东 · 鸣沙绿洲】（暖金沙洲与清泉绿洲平滑融入主城）",
		"outer": "神兽身下：腾跃九霄高空，四周深渊尽是璀璨星河与绚烂火烧云",
		"desc": "负岳昂首腾入九霄云汉，背上城邦完整继承。东侧鸣沙绿洲云封消散，中央通天石碑随城邦兴盛拔高至第二阶。此域为靛蓝星夜：银河斜贯、弯月疏星、云海仙宫，飞天披帛掠影，广寒宫浮于云上。"
	},
	{
		"id": 3,
		"tag": "第三关",
		"name": "瀚海雪岳",
		"realm": "第三域 · 西极金雪",
		"accent": Color(0.77, 0.60, 0.38),
		"pos": Vector2(830, 728),
		"bixi_offset": Vector2(-152, 10),
		"tex": "res://assets/world_map/stage_3_desertsnow.png",
		"zones": "新增开放：石碑【西 · 苍雪琼台】（瑞雪松原解锁，西端望龙台直面云中威严龙首）",
		"outer": "神兽身下：遍地赤金黄沙、磅礴大漠沙海与天际皑皑昆仑雪山",
		"desc": "神兽横越瀚海大漠与远方雪岳。西侧苍雪琼台彻底贯通，向最西建设至望龙台即可仰望云海中半隐半现的神兽威严龙首，石碑直指苍穹。此域为金漠雪岳：金黄沙丘、月牙清泉、驼队缓行、残柱斜天，冷蓝雪峰与月牙泉畔的鸣月阁同框。"
	},
	{
		"id": 4,
		"tag": "终章 · 自由经营",
		"name": "九州同辉",
		"realm": "南天金阙 · 三界同辉",
		"accent": Color(0.77, 0.48, 0.37),
		"pos": Vector2(1150, 305),
		"bixi_offset": Vector2(146, -10),
		"tex": "res://assets/world_map/stage_4_freeplay.png",
		"zones": "完全自主经营：九宫四向建造区全开 + 四角神话奇观辉映 + 通天圣碑满阶",
		"outer": "万古山河：可在 3D 城邦内自由切换三关天地奇景、昼夜灯会与扩建楼宇",
		"desc": "三关功成，万古山河仍在。进入完全自主经营环节，中央通天圣碑升至三阶鎏金宝顶，全城昼夜烟火与精细 3D 楼宇内部尽收眼底。九州仙碑巍然矗立于金阙之上——青白玉碑身高耸、碑面鎏金大字、盘龙金柱护持、宝珠金晕背光，金碧辉煌，仙气蒸腾，青绿、星夜、金漠三域霞光同辉。"
	}
]

var current_stage := 1
var is_jumping := false
var elapsed := 0.0

var map_canvas: Control
var bg_rect: TextureRect
var stage_buttons: Array[Control] = []
var stage_icons: Array[TextureRect] = []
var fog_rects: Array[TextureRect] = []
var fog_progress: Array = [0.0, 0.0, 0.0]      # 每域雾的消散进度：0=薄雾朦胧，1=完全散尽
var fog_tweens: Array = [null, null, null]
var full_bg_rect: TextureRect                   # 全境清明长卷：三关皆通后渐显，整幅皆实景、不再有似雾的留白
var full_bg_value := 0.0                        # 长卷底图显隐进度：0=原底图，1=全境清明
var full_bg_tween: Tween
var stage_cleared := {1: false, 2: false, 3: false, 4: false}   # 通关记录（持久化）：通关后对应区域迷雾永久消失
var lock_badges: Array[Control] = []           # 未解锁关卡的「未解锁」签牌
var lock_toast: Label                         # 点击未解锁关卡时的提示
var lock_toast_tween: Tween
var select_ring: TextureRect
var bixi_sprite: TextureRect
var bixi_shadow: ColorRect
var fx_layer: Control

var info_title: Label
var info_zones: Label
var info_outer: Label
var info_desc: Label
var enter_btn: Button

var tex_bixi_idle: Texture2D
var tex_bixi_jump: Texture2D
var tex_ripple: Texture2D
var tex_cloud: Texture2D
var info_panel: PanelContainer
var info_style: StyleBoxFlat

var sfx_jump: AudioStreamPlayer
var sfx_land: AudioStreamPlayer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex_bixi_idle = load("res://assets/world_map/bixi_2d_idle.png")
	tex_bixi_jump = load("res://assets/world_map/bixi_2d_jump.png")
	tex_ripple = load("res://assets/world_map/ink_ripple.png")
	tex_cloud = load("res://assets/world_map/cloud_step.png")

	sfx_jump = AudioStreamPlayer.new()
	sfx_jump.stream = load("res://Fuyue_Audio/Raise.ogg")
	sfx_jump.volume_db = -4.0
	add_child(sfx_jump)

	sfx_land = AudioStreamPlayer.new()
	sfx_land.stream = load("res://Fuyue_Audio/Settle.ogg")
	sfx_land.volume_db = -3.0
	add_child(sfx_land)

	_load_progress()
	_build_map_layer()
	_build_info_card()
	resized.connect(_layout_map)
	call_deferred("_layout_map")
	_refresh_info(1)


func _build_map_layer() -> void:
	map_canvas = Control.new()
	map_canvas.name = "MapCanvas"
	map_canvas.size = Vector2(DESIGN_W, DESIGN_H)
	add_child(map_canvas)

	bg_rect = TextureRect.new()
	bg_rect.texture = load("res://assets/world_map/world_map_bg.png")
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_SCALE
	bg_rect.size = Vector2(DESIGN_W, DESIGN_H)
	map_canvas.add_child(bg_rect)

	# 全境清明长卷：三关皆通后淡入覆于底图之上 —— 三域实景连成一整幅，处处见景、无留白似雾
	full_bg_rect = TextureRect.new()
	full_bg_rect.name = "FullBg"
	full_bg_rect.texture = load("res://assets/world_map/world_map_bg_full.png")
	full_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	full_bg_rect.stretch_mode = TextureRect.STRETCH_SCALE
	full_bg_rect.size = Vector2(DESIGN_W, DESIGN_H)
	full_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_bg_rect.modulate = Color(1, 1, 1, 0)
	full_bg_rect.visible = false
	map_canvas.add_child(full_bg_rect)

	# 域雾层：平时在三域上罩一层薄雾（隐约见景），神兽跃至该域时雾径向完全散尽，通关后永久消失
	for i in 3:
		var fog := TextureRect.new()
		fog.name = "FogZone%d" % (i + 1)
		fog.texture = load("res://assets/world_map/fog_zone%d.png" % (i + 1))
		fog.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fog.stretch_mode = TextureRect.STRETCH_SCALE
		fog.size = Vector2(DESIGN_W, DESIGN_H)
		fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = FOG_SHADER
		mat.set_shader_parameter("center", FOG_ZONES[i]["center"])
		mat.set_shader_parameter("spread", FOG_ZONES[i]["spread"])
		mat.set_shader_parameter("progress", 0.0)
		fog.material = mat
		map_canvas.add_child(fog)
		fog_rects.append(fog)

	fx_layer = Control.new()
	fx_layer.name = "FXLayer"
	fx_layer.size = Vector2(DESIGN_W, DESIGN_H)
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_canvas.add_child(fx_layer)

	select_ring = TextureRect.new()
	select_ring.texture = tex_ripple
	select_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	select_ring.size = Vector2(280, 140)
	select_ring.pivot_offset = Vector2(140, 70)
	select_ring.modulate = Color(1.0, 0.88, 0.48, 0.85)
	select_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_canvas.add_child(select_ring)

	for i in STAGES.size():
		var st: Dictionary = STAGES[i]
		var holder := Control.new()
		var w := 360.0
		var h := 326.0
		holder.size = Vector2(w, h)
		holder.pivot_offset = Vector2(w * 0.5, h * 0.56)
		holder.position = (st["pos"] as Vector2) - holder.pivot_offset
		holder.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		map_canvas.add_child(holder)

		var icon := TextureRect.new()
		icon.texture = load(st["tex"])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size = Vector2(w, h)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(icon)

		var btn := Button.new()
		btn.flat = true
		btn.size = Vector2(w, h)
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var sid: int = st["id"]
		btn.pressed.connect(func(): select_and_jump_to(sid, false))
		btn.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.double_click and ev.button_index == MOUSE_BUTTON_LEFT:
				select_and_jump_to(sid, true)
		)
		btn.mouse_entered.connect(func():
			if not _stage_unlocked(sid):
				return
			var tw := create_tween()
			tw.tween_property(holder, "scale", Vector2(1.06, 1.06), 0.16)
		)
		btn.mouse_exited.connect(func():
			var tw := create_tween()
			tw.tween_property(holder, "scale", Vector2.ONE, 0.16)
		)
		holder.add_child(btn)
		stage_buttons.append(holder)
		stage_icons.append(icon)

	# 未解锁关卡的「未解锁」签牌（不随立绘一起变暗，独立浮于立绘右上）
	for i in STAGES.size():
		var st: Dictionary = STAGES[i]
		var badge := PanelContainer.new()
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(0.14, 0.12, 0.11, 0.88)
		bsb.border_color = Color(0.80, 0.70, 0.52, 0.90)
		bsb.set_border_width_all(1)
		bsb.set_corner_radius_all(5)
		bsb.content_margin_left = 10
		bsb.content_margin_right = 10
		bsb.content_margin_top = 3
		bsb.content_margin_bottom = 4
		badge.add_theme_stylebox_override("panel", bsb)
		var bl := Label.new()
		bl.text = "未解锁"
		bl.add_theme_font_size_override("font_size", 15)
		bl.add_theme_color_override("font_color", Color(0.92, 0.86, 0.74))
		badge.add_child(bl)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.position = (st["pos"] as Vector2) + Vector2(52, -176)
		map_canvas.add_child(badge)
		lock_badges.append(badge)

	# 2D 卡通水墨神兽主角
	bixi_sprite = TextureRect.new()
	bixi_sprite.texture = tex_bixi_idle
	bixi_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bixi_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bixi_sprite.size = Vector2(248, 216)
	bixi_sprite.pivot_offset = Vector2(124, 175)
	bixi_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_canvas.add_child(bixi_sprite)

	# 点击未解锁关卡时的顶部提示条
	lock_toast = Label.new()
	lock_toast.add_theme_font_size_override("font_size", 21)
	lock_toast.add_theme_color_override("font_color", Color(1.0, 0.93, 0.80))
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.14, 0.12, 0.11, 0.90)
	tsb.border_color = Color(0.82, 0.68, 0.42, 0.90)
	tsb.set_border_width_all(1)
	tsb.set_corner_radius_all(10)
	tsb.content_margin_left = 22
	tsb.content_margin_right = 22
	tsb.content_margin_top = 8
	tsb.content_margin_bottom = 8
	lock_toast.add_theme_stylebox_override("normal", tsb)
	lock_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_toast.position = Vector2(DESIGN_W * 0.5 - 380.0, 24.0)
	lock_toast.size = Vector2(760, 46)
	lock_toast.modulate.a = 0.0
	map_canvas.add_child(lock_toast)

	_place_bixi_at_stage(current_stage)
	_apply_fog_instant(current_stage)
	_refresh_locks(false)


func _build_info_card() -> void:
	var panel := PanelContainer.new()
	info_panel = panel
	panel.anchor_left = 0.0
	panel.anchor_top = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 36
	panel.offset_right = -36
	panel.offset_top = -164
	panel.offset_bottom = -16

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.11, 0.10, 0.90)
	sb.border_color = Color(0.86, 0.69, 0.38, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	info_style = sb
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 24)
	panel.add_child(hbox)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 5)
	hbox.add_child(vbox)

	info_title = Label.new()
	info_title.add_theme_font_size_override("font_size", 24)
	info_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.66))
	vbox.add_child(info_title)

	var meta_row := HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 28)
	vbox.add_child(meta_row)

	info_zones = Label.new()
	info_zones.add_theme_font_size_override("font_size", 15)
	info_zones.add_theme_color_override("font_color", Color(0.68, 0.92, 0.80))
	meta_row.add_child(info_zones)

	info_outer = Label.new()
	info_outer.add_theme_font_size_override("font_size", 15)
	info_outer.add_theme_color_override("font_color", Color(0.96, 0.78, 0.56))
	meta_row.add_child(info_outer)

	info_desc = Label.new()
	info_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_desc.add_theme_font_size_override("font_size", 15)
	info_desc.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82))
	vbox.add_child(info_desc)

	var right_box := VBoxContainer.new()
	right_box.alignment = BoxContainer.ALIGNMENT_CENTER
	right_box.add_theme_constant_override("separation", 8)
	hbox.add_child(right_box)

	enter_btn = Button.new()
	enter_btn.text = "  踏入负岳 3D 城邦  ▶  "
	enter_btn.custom_minimum_size = Vector2(248, 56)
	enter_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	enter_btn.add_theme_font_size_override("font_size", 20)
	var b_sb := StyleBoxFlat.new()
	b_sb.bg_color = Color(0.64, 0.20, 0.15, 0.96)
	b_sb.border_color = Color(0.95, 0.78, 0.44, 1.0)
	b_sb.set_border_width_all(2)
	b_sb.set_corner_radius_all(10)
	enter_btn.add_theme_stylebox_override("normal", b_sb)
	var b_hv := b_sb.duplicate() as StyleBoxFlat
	b_hv.bg_color = Color(0.76, 0.26, 0.18, 1.0)
	enter_btn.add_theme_stylebox_override("hover", b_hv)
	enter_btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
	enter_btn.pressed.connect(func():
		if not is_jumping:
			enter_stage_requested.emit(current_stage)
	)
	right_box.add_child(enter_btn)

	var hint := Label.new()
	hint.text = "单击关卡立绘：神兽踏云跃迁，迷雾随跃迁散尽  |  双击或点按钮：进入该关 3D 地图"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.76, 0.72, 0.64))
	right_box.add_child(hint)


func _layout_map() -> void:
	if not map_canvas:
		return
	var vp := size
	if vp.x < 10 or vp.y < 10:
		return
	var sc := minf(vp.x / DESIGN_W, vp.y / DESIGN_H)
	# 充满视口（保持 16:9 居中裁切/适配）
	sc = maxf(vp.x / DESIGN_W, vp.y / DESIGN_H)
	map_canvas.scale = Vector2(sc, sc)
	map_canvas.position = (vp - Vector2(DESIGN_W, DESIGN_H) * sc) * 0.5


func _load_progress() -> void:
	for sid in [1, 2, 3, 4]:
		stage_cleared[sid] = false
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		for sid in [1, 2, 3, 4]:
			stage_cleared[sid] = bool(cfg.get_value("progress", "stage_%d_cleared" % sid, false))


func _save_progress() -> void:
	var cfg := ConfigFile.new()
	for sid in [1, 2, 3, 4]:
		cfg.set_value("progress", "stage_%d_cleared" % sid, bool(stage_cleared[sid]))
	cfg.save(SAVE_PATH)


func _zone_unlocked(i: int) -> bool:
	# i 为域索引 0..2；该域对应关卡通关（或终章通关）后，域雾永久消失
	return bool(stage_cleared.get(4, false)) or bool(stage_cleared.get(i + 1, false))


func _stage_unlocked(stage_id: int) -> bool:
	## 关卡解锁：第一关默认开放；通过第 N 关后解锁第 N+1 关（终章在第三关通过后解锁）
	if stage_id <= 1:
		return true
	return bool(stage_cleared.get(stage_id - 1, false)) or bool(stage_cleared.get(4, false))


func mark_stage_cleared(stage_id: int) -> void:
	## 通关第 N 关：第 1..N 关对应之域的迷雾全部永久散尽（通第二关→一、二关全散；通第三关→全图尽散），
	## 同时解锁下一关并写入存档；终章（4）通关亦全图雾散。
	if stage_cleared.get(stage_id, false):
		return
	var last: int = 3 if stage_id >= 3 else stage_id
	for sid in range(1, last + 1):
		stage_cleared[sid] = true
	if stage_id >= 4:
		stage_cleared[4] = true
	_save_progress()
	_refresh_locks(true)
	for i in range(0, last):
		_set_fog_anim(i, 1.0, 1.5)
	if _world_fully_cleared():
		# 三关皆通：雾散尽后再缓缓展开「全境清明」长卷，原留白处皆为实景
		_set_full_bg(true, 2.4)


func reload_progress() -> void:
	## 从存档重新同步迷雾与解锁（如 3D 城邦中通关后返回大地图时调用）
	_load_progress()
	_apply_fog_instant(current_stage)
	_refresh_locks(false)


func _refresh_locks(animate: bool = false) -> void:
	## 未解锁的关卡：立绘压暗去色 + 显示「未解锁」签牌；解锁时柔和亮起
	for i in stage_buttons.size():
		if i >= lock_badges.size():
			return
		var sid: int = STAGES[i]["id"]
		var unlocked := _stage_unlocked(sid)
		var holder: Control = stage_buttons[i]
		var target_mod := Color(1, 1, 1, 1) if unlocked else Color(0.52, 0.52, 0.57, 0.94)
		if animate and not holder.modulate.is_equal_approx(target_mod):
			create_tween().tween_property(holder, "modulate", target_mod, 0.5).set_trans(Tween.TRANS_SINE)
		else:
			holder.modulate = target_mod
		lock_badges[i].visible = not unlocked


func _show_lock_toast(stage_id: int) -> void:
	if lock_toast == null:
		return
	var prev_id: int = stage_id - 1
	var prev_txt := ""
	if prev_id >= 1:
		prev_txt = "请先通关【%s · %s】" % [STAGES[prev_id - 1]["tag"], STAGES[prev_id - 1]["name"]]
	lock_toast.text = "%s · %s 尚未解封 —— %s" % [STAGES[stage_id - 1]["tag"], STAGES[stage_id - 1]["name"], prev_txt]
	if lock_toast_tween != null and lock_toast_tween.is_valid():
		lock_toast_tween.kill()
	lock_toast.modulate.a = 0.0
	lock_toast_tween = create_tween()
	lock_toast_tween.tween_property(lock_toast, "modulate:a", 1.0, 0.16)
	lock_toast_tween.tween_interval(1.7)
	lock_toast_tween.tween_property(lock_toast, "modulate:a", 0.0, 0.45)


func _shake_stage(stage_idx: int) -> void:
	if stage_idx < 0 or stage_idx >= stage_buttons.size():
		return
	var h: Control = stage_buttons[stage_idx]
	var bx: float = h.position.x
	var tw := create_tween()
	for dx in [12.0, -10.0, 8.0, -6.0, 3.0, 0.0]:
		tw.tween_property(h, "position:x", bx + dx, 0.045)


func _set_fog_value(i: int, v: float) -> void:
	fog_progress[i] = clampf(v, 0.0, 1.0)
	var rect: TextureRect = fog_rects[i]
	var mat := rect.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("progress", fog_progress[i])
	rect.visible = fog_progress[i] < 0.999


func _set_fog_anim(i: int, target: float, dur: float) -> void:
	if fog_tweens[i] != null and fog_tweens[i].is_valid():
		fog_tweens[i].kill()
	fog_tweens[i] = null
	var from: float = fog_progress[i]
	if is_equal_approx(from, target):
		_set_fog_value(i, target)
		return
	var tw := create_tween()
	tw.tween_method(func(v: float): _set_fog_value(i, v), from, target, maxf(dur, 0.01)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fog_tweens[i] = tw


func _fog_target_for_stage(stage_id: int) -> Array:
	# 目标状态：已通关之域永久散尽；跃至（驻留）之域雾散尽；其余未通关之域重新罩回薄雾
	var zone: int = STAGE_ZONE.get(stage_id, 1)
	var out: Array = []
	for i in 3:
		if zone == 0 or _zone_unlocked(i) or i == zone - 1:
			out.append(1.0)
		else:
			out.append(0.0)
	return out


func _world_fully_cleared() -> bool:
	## 三关皆通（或终章通关）→ 全境清明：底图整体换为三界长卷
	return bool(stage_cleared.get(3, false)) or bool(stage_cleared.get(4, false))


func _set_full_bg_value(v: float) -> void:
	full_bg_value = clampf(v, 0.0, 1.0)
	if full_bg_rect == null:
		return
	full_bg_rect.modulate = Color(1, 1, 1, full_bg_value)
	full_bg_rect.visible = full_bg_value > 0.004


func _set_full_bg(show_full: bool, dur: float = 0.0) -> void:
	if full_bg_tween != null and full_bg_tween.is_valid():
		full_bg_tween.kill()
	full_bg_tween = null
	var target := 1.0 if show_full else 0.0
	if dur <= 0.0 or is_equal_approx(full_bg_value, target):
		_set_full_bg_value(target)
		return
	full_bg_tween = create_tween()
	full_bg_tween.tween_method(func(v: float): _set_full_bg_value(v), full_bg_value, target, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _apply_fog_instant(stage_id: int) -> void:
	var t := _fog_target_for_stage(stage_id)
	for i in 3:
		if fog_tweens[i] != null and fog_tweens[i].is_valid():
			fog_tweens[i].kill()
		fog_tweens[i] = null
		_set_fog_value(i, float(t[i]))
	_set_full_bg(_world_fully_cleared(), 0.0)


func _tween_fog(stage_id: int, dur: float = 0.9) -> void:
	var t := _fog_target_for_stage(stage_id)
	for i in 3:
		# 目标域：随跃迁全程散尽（dur≈滞空时长）；离开的未通关域：雾重新合拢
		_set_fog_anim(i, float(t[i]), dur if float(t[i]) > 0.5 else 0.8)


func _stage_bixi_anchor(stage_id: int) -> Vector2:
	var st: Dictionary = STAGES[stage_id - 1]
	var p: Vector2 = st["pos"]
	var offset: Vector2 = st["bixi_offset"]
	return p + offset - bixi_sprite.pivot_offset


func _place_bixi_at_stage(stage_id: int) -> void:
	bixi_sprite.position = _stage_bixi_anchor(stage_id)
	# 神兽始终朝向所驻立绘：驻于立绘左侧则朝右，驻于右侧则朝左（水平翻转）
	bixi_sprite.flip_h = (STAGES[stage_id - 1]["bixi_offset"] as Vector2).x > 0.0
	var p: Vector2 = STAGES[stage_id - 1]["pos"]
	select_ring.position = p - select_ring.pivot_offset + Vector2(0, 32)


func select_and_jump_to(target_stage: int, auto_enter_after: bool = false) -> void:
	if is_jumping:
		return
	# 未解锁的关卡（未通关上一关）：无法前往 —— 立绘轻晃 + 顶部提示
	if not _stage_unlocked(target_stage):
		locked_stage_clicked.emit(target_stage)
		_show_lock_toast(target_stage)
		_shake_stage(target_stage - 1)
		return
	if target_stage == current_stage:
		_spawn_landing_ripple(STAGES[target_stage - 1]["pos"])
		if auto_enter_after:
			enter_stage_requested.emit(current_stage)
		return

	is_jumping = true
	var start_pos := bixi_sprite.position
	var end_pos := _stage_bixi_anchor(target_stage)
	_refresh_info(target_stage)

	# 1. 蓄力微蹲动画
	var prep := create_tween()
	prep.tween_property(bixi_sprite, "scale", Vector2(1.12, 0.86), 0.12).set_trans(Tween.TRANS_QUAD)
	await prep.finished

	# 2. 切换腾跃立绘并沿高抛物线跃迁，途中飘散祥云粒子（腾跃中面朝目标方向）
	bixi_sprite.flip_h = (STAGES[target_stage - 1]["bixi_offset"] as Vector2).x > 0.0
	sfx_jump.play()
	bixi_sprite.texture = tex_bixi_jump
	bixi_sprite.scale = Vector2(0.94, 1.08)
	_spawn_cloud_puff(start_pos + bixi_sprite.pivot_offset)

	var dist := start_pos.distance_to(end_pos)
	var jump_h := clampf(145.0 + dist * 0.18, 160.0, 290.0)
	var duration := clampf(0.58 + dist / 1450.0, 0.62, 1.05)
	var puff_step := 0
	# 腾空即起雾散：目标域之雾在滞空全程（duration）由域心向外散尽，落地时已完全消失
	_tween_fog(target_stage, duration * 0.98)

	var t := 0.0
	while t < duration:
		await get_tree().process_frame
		t = minf(duration, t + get_process_delta_time())
		var u := t / duration
		var smooth_u := u * u * (3.0 - 2.0 * u)
		var base_p := start_pos.lerp(end_pos, smooth_u)
		var arc := sin(u * PI) * jump_h
		bixi_sprite.position = base_p - Vector2(0, arc)
		bixi_sprite.rotation = deg_to_rad(lerpf(-10.0, 10.0, u) * (-1.0 if bixi_sprite.flip_h else 1.0))
		if int(u * 5.0) > puff_step:
			puff_step = int(u * 5.0)
			_spawn_cloud_puff(bixi_sprite.position + bixi_sprite.pivot_offset + Vector2(0, 24))

	# 3. 落地回弹与水墨金波扩散
	bixi_sprite.rotation = 0.0
	bixi_sprite.texture = tex_bixi_idle
	bixi_sprite.position = end_pos
	current_stage = target_stage
	sfx_land.play()

	var stage_p: Vector2 = STAGES[current_stage - 1]["pos"]
	select_ring.position = stage_p - select_ring.pivot_offset + Vector2(0, 32)
	_spawn_landing_ripple(stage_p + Vector2(0, 26))
	_spawn_landing_ripple(end_pos + bixi_sprite.pivot_offset + Vector2(0, 10))

	var settle := create_tween()
	settle.tween_property(bixi_sprite, "scale", Vector2(1.10, 0.88), 0.09)
	settle.tween_property(bixi_sprite, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await settle.finished

	is_jumping = false
	if auto_enter_after:
		enter_stage_requested.emit(current_stage)


func _spawn_cloud_puff(pos: Vector2) -> void:
	var c := TextureRect.new()
	c.texture = tex_cloud
	c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	c.size = Vector2(96, 58)
	c.pivot_offset = Vector2(48, 29)
	c.position = pos - c.pivot_offset
	c.modulate = Color(1, 0.96, 0.88, 0.82)
	fx_layer.add_child(c)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(c, "scale", Vector2(1.45, 1.45), 0.52)
	tw.tween_property(c, "modulate:a", 0.0, 0.52)
	tw.tween_property(c, "position:y", c.position.y + 18.0, 0.52)
	tw.chain().tween_callback(c.queue_free)


func _spawn_landing_ripple(pos: Vector2) -> void:
	var r := TextureRect.new()
	r.texture = tex_ripple
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.size = Vector2(220, 110)
	r.pivot_offset = Vector2(110, 55)
	r.position = pos - r.pivot_offset
	r.scale = Vector2(0.45, 0.45)
	r.modulate = Color(1.0, 0.88, 0.48, 0.95)
	fx_layer.add_child(r)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(r, "scale", Vector2(1.65, 1.65), 0.62).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(r, "modulate:a", 0.0, 0.62)
	tw.chain().tween_callback(r.queue_free)


func _refresh_info(stage_id: int) -> void:
	var st: Dictionary = STAGES[stage_id - 1]
	info_title.text = "【%s · %s】  %s" % [st["tag"], st["name"], st["realm"]]
	var accent: Color = st["accent"]
	if info_style:
		info_style.border_color = Color(accent.r, accent.g, accent.b, 0.95)
	if info_title:
		info_title.add_theme_color_override("font_color", Color(
			lerpf(1.0, accent.r, 0.35), lerpf(0.92, accent.g, 0.35), lerpf(0.68, accent.b, 0.35)))
	info_zones.text = "◆ " + String(st["zones"])
	info_outer.text = "◆ " + String(st["outer"])
	info_desc.text = String(st["desc"])


func _process(delta: float) -> void:
	elapsed += delta
	# 关卡浮岛轻柔呼吸悬浮 & 选中光环脉动
	for i in stage_buttons.size():
		var h := stage_buttons[i]
		var base_p: Vector2 = STAGES[i]["pos"] - h.pivot_offset
		var bob := sin(elapsed * 1.65 + float(i) * 1.3) * 4.5
		h.position.y = base_p.y + bob
		if i < lock_badges.size():
			lock_badges[i].position.y = (STAGES[i]["pos"] as Vector2).y - 176.0 + bob
	if not is_jumping and bixi_sprite:
		var anchor := _stage_bixi_anchor(current_stage)
		bixi_sprite.position.y = anchor.y + sin(elapsed * 2.4) * 3.8
	if select_ring:
		var s := 1.0 + 0.07 * sin(elapsed * 3.1)
		select_ring.scale = Vector2(s, s)
