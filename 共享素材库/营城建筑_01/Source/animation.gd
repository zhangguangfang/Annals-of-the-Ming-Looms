extends SceneTree
# Check animation tracks authored inside the portable GLBs, independent of Building.gd.
var errors:=[]
var count:=0
func _initialize() -> void:
    call_deferred("run")
func run() -> void:
    for code in ["Baifu","Yudeng"]:
        var tag:="Wheel" if code=="Baifu" else "Carp"
        var span:=12. if tag=="Wheel" else 8.
        for tail in [".glb","_Town.glb"]:
            var ps:=load("res://Fuyue_City/Art/Model/"+code+tail) as PackedScene
            var holder:=ps.instantiate() as Node3D
            root.add_child(holder)
            var player:=holder.find_child("AnimationPlayer",true,false) as AnimationPlayer
            var part:=holder.find_child(tag,true,false) as MeshInstance3D
            if not player or not part:
                errors.append(code+tail+" node")
                holder.queue_free()
                continue
            var song:=player.get_animation_list()
            var matched:=false
            for clip in song:
                if not clip.begins_with(tag):continue
                matched=true
                var largest:=0.
                var center:=part.position
                player.play(clip)
                for sample in 121:
                    var phase:=float(sample)/120.
                    player.seek(phase*span,true)
                    player.advance(.0)
                    var expected:=Quaternion(Vector3.RIGHT,-TAU*phase) if tag=="Wheel" else Quaternion(Vector3(-sin(.537),0,-cos(.537)),sin(TAU*phase*3.)*.053)
                    var err:=2.*acos(clampf(absf(part.quaternion.dot(expected)),0.,1.))
                    largest=maxf(largest,err)
                    if center.distance_to(part.position)>.0004:errors.append("axis "+code+tail)
                    count+=1
                print("TRACK ",code,tail," ",clip," max angle error rad=",largest)
                if largest>.003 or absf(player.current_animation_length-span)>.001:errors.append(code+tail+" track")
            if not matched:errors.append("clip "+code+tail+str(song))
            holder.queue_free()
    await process_frame
    await process_frame
    print("GLB_PHASES ",count," ERRORS ",errors)
    quit(0 if errors.is_empty() and count==484 else 1)

