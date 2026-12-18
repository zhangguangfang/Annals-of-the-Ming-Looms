extends Node3D
## One moveable building. Contains no game economy, time or singleton dependency.
const TIMBER := preload("res://Fuyue_City/Art/Timber.gdshader")
const FIELDS := preload("res://Fuyue_City/Art/cityfield.png")
@export_enum("Baifu","Yunjian","Yudeng") var building: String = "Baifu"
@export var near_asset: PackedScene
@export var town_asset: PackedScene
@export var active := true
@export var festival := true
@export var inhabitants := true
@export_range(0.0, 2.0, .05) var speed := 1.0
@export_range(0.0, 2.0, .05) var illumination := 0.65
@export var dynamic_lights := false
@export var frozen := false
@export var town_detail := false
var model: Node3D
var components: Dictionary = {}
var materials: Array[ShaderMaterial] = []
var lamps: Array[OmniLight3D] = []
var elapsed := 0.0

func _ready() -> void:
    _load_model()
    _light_sources()
    set_active(active)
    set_festival(festival)
    set_illumination(illumination)
    set_inhabitants(inhabitants)
    _animate(elapsed)

func _load_model() -> void:
    var ps := town_asset if town_detail else near_asset
    assert(ps != null, "Missing packed scene for " + building)
    model = get_node_or_null("Architecture") as Node3D
    if model and model.scene_file_path != ps.resource_path:
        model.free()
        model = null
    if not model:
        model = ps.instantiate() as Node3D
        model.name = "Architecture"
        add_child(model)
    var player := model.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if player:
        player.active = false # This instance owns the phase.
    var shared := {}
    for member in model.find_children("*","MeshInstance3D",true,false):
        var mesh_instance := member as MeshInstance3D
        var tag := String(member.name)
        components[tag]=mesh_instance
        var breeze := 1.0 if tag in ["Willow","PurpleRain","Rice"] else 0.0
        var activity := 1.0 if tag in ["Splashes","Fall","Irrigation","Reflections"] else 0.0
        var style := int(breeze) * 2 + int(activity)
        if not shared.has(style):
            var mat := ShaderMaterial.new()
            mat.shader=TIMBER
            mat.set_shader_parameter("grain", FIELDS)
            mat.set_shader_parameter("breeze",breeze)
            mat.set_shader_parameter("activity",activity)
            mat.set_shader_parameter("wet",1.0 if building=="Yudeng" else 0.0)
            materials.append(mat)
            shared[style]=mat
        for i in mesh_instance.mesh.get_surface_count():
            var m := mesh_instance.mesh.surface_get_material(i)
            if m and m.resource_name.begins_with("Painting"):
                continue
            mesh_instance.set_surface_override_material(i,shared[style])

func _lamp(p:Vector3, energy:float, radius:float) -> void:
    var li := OmniLight3D.new()
    li.name="Amber_%02d"%lamps.size()
    li.position=p
    li.light_color=Color("ffb478")
    li.light_energy=energy
    li.omni_range=radius
    li.omni_attenuation=1.38
    li.set_meta("strength",energy)
    add_child(li)
    lamps.append(li)

func _light_sources() -> void:
    if building=="Yudeng":
        _lamp(Vector3(-2.26,2.49,1.93),2.05,4.6)
        _lamp(Vector3(.98,2.46,2.28),1.86,4.6)
        _lamp(Vector3(-1.86,6.06,1.82),2.05,4.73)
        _lamp(Vector3(1.34,6.04,1.28),1.94,4.5)
        _lamp(Vector3(3.23,1.61,1.95),1.02,3.28)
        _lamp(Vector3(2.74,5.36,3.77),.77,2.32)
    elif building=="Baifu":
        _lamp(Vector3(-1.83,2.3,-.03),.84,3.57)
    else:
        _lamp(Vector3(-2.29,2.35,1.14),.735,3.053)
        _lamp(Vector3(.52,2.69,-1.84),.83,3.8)

func get_part(tag: String) -> MeshInstance3D:
    return components.get(tag) as MeshInstance3D

func set_active(on:bool) -> void:
    active=on
    for tag in ["Fall","Splashes","Channel","KitchenFire"]:
        if components.has(tag):
            components[tag].visible=active
    for mat in materials:
        mat.set_shader_parameter("running",1.0 if active else 0.0)
    set_inhabitants(inhabitants)
    _refresh_lights()

func set_inhabitants(on:bool) -> void:
    inhabitants=on
    if components.has("People"):
        components["People"].visible=on and active

func set_festival(on:bool) -> void:
    festival=on
    for tag in ["Carp","FestivalSilks"]:
        if components.has(tag):
            components[tag].visible=on
    _refresh_lights()

func set_illumination(value:float, enable_lamps:bool=dynamic_lights) -> void:
    illumination=clampf(value,0.,2.)
    dynamic_lights=enable_lamps
    for mat in materials:
        mat.set_shader_parameter("glow",illumination)
    _refresh_lights()

func _refresh_lights() -> void:
    for li in lamps:
        li.visible=dynamic_lights and active and (festival or building!="Yudeng" or li!=lamps.back())
        li.light_energy=float(li.get_meta("strength"))*illumination*1.265

func set_town_detail(use_far:bool) -> void:
    if town_detail==use_far:
        return
    town_detail=use_far
    if not is_node_ready():
        return
    model.free()
    components.clear()
    materials.clear()
    _load_model()
    set_active(active)
    set_festival(festival)
    set_illumination(illumination)
    _animate(elapsed)

func _animate(t:float) -> void:
    if components.has("Wheel"):
        components["Wheel"].rotation.x=-TAU*t/12.
    if components.has("Carp"):
        components["Carp"].quaternion=Quaternion(Vector3(-sin(.537),0,-cos(.537)),sin(TAU*t*3./8.)*.053)
    for mat in materials:
        mat.set_shader_parameter("seconds",t)

func _process(delta:float) -> void:
    if not active or frozen or speed<=0.:
        return
    elapsed=fposmod(elapsed+delta*speed, 8640.0)
    _animate(elapsed)

