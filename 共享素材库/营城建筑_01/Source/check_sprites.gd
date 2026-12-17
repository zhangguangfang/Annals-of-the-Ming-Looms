extends SceneTree
var failures: Array[String]=[]
var test_count:=0
var viewer
var out: String
func _initialize() -> void:
    call_deferred("run")
func expect(value:bool,desc:String) -> void:
    test_count+=1
    if not value:failures.append(desc)
func press(key:Key) -> void:
    var ev:=InputEventKey.new()
    ev.keycode=key
    ev.pressed=true
    root.push_input(ev,true)
    ev.pressed=false
    root.push_input(ev,true)
func snap(name:String) -> void:
    if DisplayServer.get_name()=="headless":return
    await process_frame
    await RenderingServer.frame_post_draw
    var im:=root.get_texture().get_image()
    expect(im!=null and im.save_png(out+"/"+name+".png")==OK,"photo "+name)
func run() -> void:
    out=OS.get_cmdline_user_args()[0]
    var prefab=load("res://Fuyue_City_2D/Sheet.tscn")
    if not prefab:
        quit(1)
        return
    viewer=prefab.instantiate()
    root.add_child(viewer)
    await process_frame
    var names:=["Baifu","Yunjian","Yudeng"]
    expect(viewer.blocks.size()==3,"three sprites")
    for k in 4:
        if k>0:press(KEY_N if k==2 else KEY_A)
        var is_dark:=k>=2
        var filled:=k==0 or k==3
        var label:=("Night" if is_dark else "Day")+("" if filled else "-Quiet")
        expect(viewer.night==is_dark and viewer.occupied==filled,"scene state "+label)
        for i in 3:
            var piece=viewer.blocks[i]
            var n=names[i]
            expect(piece is Sprite2D and piece.visible,"sprite "+n)
            expect(piece.centered==false and piece.offset==Vector2(-480,-640),"anchor "+n)
            expect(piece.texture and piece.texture.get_size()==Vector2(960,960),"size "+n)
            expect(piece.texture.resource_path.ends_with(n+"-"+label+".png"),"state "+n+label)
        await snap("Sheet-"+label)
    for i in 3:
        press([KEY_1,KEY_2,KEY_3][i])
        for j in 3:expect(viewer.blocks[j].visible==(i==j),"detail")
    press(KEY_0)
    expect(viewer.focus==-1,"return")
    viewer.queue_free()
    await process_frame
    await process_frame
    print("SPRITES_CHECKS ",test_count," ERRORS ",failures)
    quit(0 if failures.is_empty() else 1)

