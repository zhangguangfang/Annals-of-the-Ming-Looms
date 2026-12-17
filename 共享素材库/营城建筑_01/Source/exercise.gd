extends SceneTree
## Rehearse the user-facing controls, instance isolation, pivots, resources and runtime switches.
var issues := []
var checks := 0
var show
var shot_dir := ""
func _initialize() -> void:
    call_deferred("run")

func demand(ok:bool,detail:String) -> void:
    checks+=1
    if not ok:
        issues.append(detail)
        print("ISSUE ",detail)

func tap(code:Key) -> void:
    var event:=InputEventKey.new()
    event.keycode=code
    event.pressed=true
    root.push_input(event,true)
    event.pressed=false
    root.push_input(event,true)

func still(name:String) -> void:
    if shot_dir.is_empty() or DisplayServer.get_name()=="headless":return
    await process_frame
    await RenderingServer.frame_post_draw
    var im:=root.get_texture().get_image()
    demand(im!=null and im.save_png(shot_dir+"/"+name+".png")==OK,"frame "+name)

func run() -> void:
    var args:=OS.get_cmdline_user_args()
    if args.size()>0:shot_dir=args[0]
    var p=load("res://Fuyue_City/Review.tscn")
    demand(p!=null,"load Review")
    if not p:
        quit(1)
        return
    show=p.instantiate()
    root.add_child(show)
    await process_frame
    var desk=show.interface
    var names:=["Baifu","Yunjian","Yudeng"]
    var sig:=[["Wheel","Channel","Fall","Splashes","Rice"],["CloudScroll","WritingDesks","KoiWater","PurpleRain"],["Carp","FestivalSilks","Banquet","Reflections"]]
    demand(desk.visible,"desk")
    for k in 3:
        var n:String=names[k]
        var node=show.objects[k]
        var ps:PackedScene=load("res://Fuyue_City/"+n+".tscn")
        var other=ps.instantiate()
        demand(other.has_node("Architecture"),"editor model "+n)
        other.visible=false
        other.town_detail=true
        other.active=false
        root.add_child(other)
        demand(other.model.scene_file_path.ends_with("_Town.glb"),"spawn far "+n)
        demand(other.materials[0]!=node.materials[0],"independent mats "+n)
        tap([KEY_1,KEY_2,KEY_3][k])
        demand(show.current==k and node.visible,"select "+n)
        demand(node.active and not other.active,"isolated state "+n)
        await process_frame
        var visible_total:=0
        for ot in show.objects:
            visible_total+=int(ot.visible)
        demand(visible_total==1,"one building "+n)
        await still(n+"-desk")
        var was:bool=show.night
        tap(KEY_N)
        demand(show.night!=was,"night on "+n)
        await still(n+"-other")
        tap(KEY_N)
        demand(show.night==was,"night off "+n)
        tap(KEY_I)
        demand(show.isometric and is_equal_approx(show.elevation,PI/6.) and is_equal_approx(show.azimuth,PI/4.),"2:1 "+n)
        tap(KEY_SPACE)
        demand(show.spin and not show.isometric,"orbit "+n)
        tap(KEY_SPACE)
        demand(not show.spin,"orbit pause "+n)
        var start:float=show.lens
        var wheel:=InputEventMouseButton.new()
        wheel.pressed=true
        wheel.button_index=MOUSE_BUTTON_WHEEL_UP
        wheel.position=root.get_visible_rect().size*.5
        root.push_input(wheel,true)
        demand(show.lens<start,"zoom "+n)
        var drag:=InputEventMouseMotion.new()
        drag.position=wheel.position
        drag.button_mask=MOUSE_BUTTON_MASK_LEFT
        drag.relative=Vector2(64.,20.)
        var before:float=show.azimuth
        root.push_input(drag,true)
        demand(not is_equal_approx(show.azimuth,before),"drag "+n)
        drag.button_mask=MOUSE_BUTTON_MASK_RIGHT
        var orig:Vector3=show.target
        root.push_input(drag,true)
        demand(show.target.distance_to(orig)>.01,"pan "+n)
        tap(KEY_R)
        demand(not show.spin and not show.isometric,"reset "+n)
        tap(KEY_H)
        demand(not desk.visible,"hide "+n)
        tap(KEY_H)
        demand(desk.visible,"show "+n)
        for far in [false,true,false]:
            if node.town_detail!=far:
                tap(KEY_L)
            demand(node.town_detail==far and node.model.scene_file_path.ends_with(n+("_Town" if far else "")+".glb"),"LOD "+n)
            var vis:int=0
            for c in node.get_children():
                if c is Node3D and not c is Light3D:vis+=1
            demand(vis==1,"model count "+n)
            for tag in sig[k]:
                demand(node.get_part(tag)!=null,n+" "+tag)
            tap(KEY_A)
            var elapsed:float=node.elapsed
            await process_frame
            demand(node.elapsed==elapsed and not node.active,"pause "+n)
            for l in node.lamps:
                demand(not l.visible,"extinguish "+n)
            if k==0:
                for tag in ["Channel","Fall","Splashes"]:
                    demand(not node.get_part(tag).visible,"dry "+tag)
                node._animate(3.)
                demand(absf(node.get_part("Wheel").rotation.x+PI*.5)<.002,"90 degrees")
                node._animate(12.)
                demand(node.get_part("Wheel").basis.is_equal_approx(Basis.IDENTITY),"wheel loop")
            elif k==1:
                var has_paint:=false
                var mesh:MeshInstance3D=node.get_part("CloudScroll")
                for m in mesh.mesh.get_surface_count():
                    if mesh.mesh.surface_get_material(m).resource_name.begins_with("Painting"):
                        has_paint=mesh.get_surface_override_material(m)==null and mesh.mesh.surface_get_material(m).albedo_texture!=null
                demand(has_paint,"inlaid scroll")
            else:
                node._animate(0.)
                var first:Basis=node.get_part("Carp").basis
                node._animate(2./3.)
                demand(not node.get_part("Carp").basis.is_equal_approx(first),"swing")
                node._animate(8.)
                demand(node.get_part("Carp").basis.is_equal_approx(first),"lamp loop")
                tap(KEY_F)
                demand(not node.get_part("Carp").visible and not node.get_part("FestivalSilks").visible,"remove lantern")
                desk.buttons["F"].pressed.emit()
                demand(node.get_part("Carp").visible and node.get_part("FestivalSilks").visible,"restore by button")
            tap(KEY_A)
            await process_frame
            demand(node.active and node.elapsed!=elapsed,"restart "+n)
            if node.get_part("People")!=null:
                tap(KEY_P)
                demand(not node.get_part("People").visible,"clear characters "+n)
                tap(KEY_P)
                demand(node.get_part("People").visible,"restore characters "+n)
            if far:await still(n+"-map")
        other.queue_free()
    desk.buttons["1"].pressed.emit()
    demand(show.current==0,"switch by button")
    show.queue_free()
    await process_frame
    await process_frame
    print("REVIEW_CHECKS ",checks," ERRORS ",issues)
    quit(0 if issues.is_empty() else 1)

