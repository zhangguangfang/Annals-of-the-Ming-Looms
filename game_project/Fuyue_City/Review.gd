extends Node3D
const SCENES := [preload("res://Fuyue_City/Baifu.tscn"),preload("res://Fuyue_City/Yunjian.tscn"),preload("res://Fuyue_City/Yudeng.tscn")]
var objects: Array[Node3D] = []
var current := 0
var azimuth := .74
var elevation := .459
var lens := 17.6
var target := Vector3.ZERO
var camera: Camera3D
var sky: Environment
var sun: DirectionalLight3D
var bounce: DirectionalLight3D
var floor_mat: ShaderMaterial
var spin := false
var night := false
var isometric := false
var interface: CanvasLayer

func _ready() -> void:
    var env:=WorldEnvironment.new()
    sky=Environment.new()
    sky.background_mode=Environment.BG_COLOR
    sky.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    sky.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    env.environment=sky
    add_child(env)
    sun=DirectionalLight3D.new()
    sun.shadow_enabled=true
    sun.directional_shadow_max_distance=90.
    sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
    sun.shadow_bias=.034
    sun.shadow_normal_bias=1.23
    add_child(sun)
    sun.position=Vector3(-7,11,6)
    sun.look_at(Vector3.ZERO)
    bounce=DirectionalLight3D.new()
    add_child(bounce)
    bounce.position=Vector3(3,9,-8)
    bounce.look_at(Vector3.ZERO)
    var pl:=MeshInstance3D.new()
    var m:=PlaneMesh.new()
    m.size=Vector2(300,300)
    floor_mat=ShaderMaterial.new()
    floor_mat.shader=preload("res://Fuyue_City/Art/Paper.gdshader")
    floor_mat.set_shader_parameter("handscroll",preload("res://Fuyue_City/Art/Model/Yunjian_scroll.png"))
    m.material=floor_mat
    pl.mesh=m
    pl.position.y=-.546
    add_child(pl)
    camera=Camera3D.new()
    camera.projection=Camera3D.PROJECTION_ORTHOGONAL
    camera.near=.1
    camera.far=120.
    add_child(camera)
    for ps in SCENES:
        var o := ps.instantiate() as Node3D
        add_child(o)
        objects.append(o)
    choose(0)
    interface=preload("res://Fuyue_City/Desk.gd").new()
    add_child(interface)
    
func choose(i:int) -> void:
    current=i
    for k in objects.size():
        var o=objects[k]
        o.visible=k==i
        o.set_process(o.visible)
    night=i==2
    setup_light()
    reset_camera()
    if interface:interface.refresh()

func setup_light() -> void:
    sky.background_color=Color("2e4258") if night else Color("e1d5c1")
    floor_mat.set_shader_parameter("midnight",1. if night else 0.)
    sky.ambient_light_color=Color("c0d0f0") if night else Color("d9e5f4")
    sky.ambient_light_energy=.484 if night else .513
    floor_mat.set_shader_parameter("tint",Color("364c64") if night else Color("c6c3ba"))
    sun.light_color=Color("c3d9ec") if night else Color("ffe7cf")
    sun.light_energy=.513 if night else .553
    bounce.light_color=Color("a8bfd7") if night else Color("ffeed4")
    bounce.light_energy=.14 if night else .16
    for o in objects:o.set_illumination(1.014 if night else .225,true)

func reset_camera() -> void:
    azimuth=deg_to_rad([40.,28.,34.][current])
    elevation=deg_to_rad([23.,24.,18.][current])
    lens=[15.88,16.05,17.88][current]
    target=Vector3(0,[2.21,2.58,4.25][current],0)
    if isometric:
        azimuth=PI*.25
        elevation=PI/6
        lens=17.751
    update_cam()
    
func update_cam() -> void:
    camera.position=target+Vector3(sin(azimuth)*cos(elevation),sin(elevation),cos(azimuth)*cos(elevation))*34.
    camera.look_at(target)
    var size:=get_viewport().get_visible_rect().size
    var frame:=maxf(.929,1.154*size.y/size.x)
    if size.x/size.y>1.253:
        frame=maxf(1.095,1.179*size.y/size.x)
    camera.size=lens*frame
    
func _process(delta:float) -> void:
    if spin:
        azimuth=fposmod(azimuth+delta*.22,TAU)
        isometric=false
    update_cam()

func act(cmd:String) -> void:
    var o=objects[current]
    match cmd:
        "1","2","3": choose(int(cmd)-1)
        "N":
            night=not night
            setup_light()
        "L":o.set_town_detail(not o.town_detail)
        "A":o.set_active(not o.active)
        "F":
            if current==2:o.set_festival(not o.festival)
        "P":o.set_inhabitants(not o.inhabitants)
        "R":
            spin=false
            isometric=false
            reset_camera()
        "I":
            isometric=not isometric
            spin=false
            reset_camera()
        "H":interface.visible=not interface.visible
        "SPACE":
            spin=not spin
            isometric=false
    interface.refresh()
    update_cam()

func orbit(delta:Vector2) -> void:
    var changed:=spin or isometric
    spin=false
    isometric=false
    azimuth=fposmod(azimuth-delta.x*.008,TAU)
    elevation=clampf(elevation+delta.y*.007,.06,1.48)
    if changed:interface.refresh()
    update_cam()

func _unhandled_input(event:InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        var keys:={KEY_1:"1",KEY_2:"2",KEY_3:"3",KEY_N:"N",KEY_L:"L",KEY_A:"A",KEY_F:"F",KEY_P:"P",KEY_R:"R",KEY_I:"I",KEY_H:"H",KEY_SPACE:"SPACE"}
        if keys.has(event.keycode):
            act(keys[event.keycode])
            get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton and event.pressed:
        if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
            lens=clampf(lens*pow(1.13,event.factor*(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)),3.2,33.)
            update_cam()
    elif event is InputEventMouseMotion:
        if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
            orbit(event.relative)
        elif event.button_mask & (MOUSE_BUTTON_MASK_RIGHT|MOUSE_BUTTON_MASK_MIDDLE):
            var dp:Vector2=event.relative*camera.size/get_viewport().get_visible_rect().size.y
            target+=(camera.basis.y*dp.y-camera.basis.x*dp.x)
            target=target.clamp(Vector3(-9.,-2.,-9.),Vector3(9.,11.,9.))
            update_cam()
    elif event is InputEventScreenDrag:
        orbit(event.relative)
    elif event is InputEventMagnifyGesture:
        lens=clampf(lens/maxf(.03,event.factor),3.2,33.)
        update_cam()

