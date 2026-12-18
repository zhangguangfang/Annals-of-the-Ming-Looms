extends CanvasLayer
## Local controls for Review.tscn only. Building prefabs carry no review UI.
const NAMES := ["白浮水车","云笺书院","鱼灯酒楼"]
const PURPOSE := ["汲水入渠  ·  稻田灌溉","松下授业  ·  藏书讲学","临河设席  ·  上灯开市"]
const ORDER := ["1","2","3","N","I","L","A","F","P","SPACE","R"]
var viewer
var canvas: Control
var header: Label
var sub: Label
var instruction: Label
var counter: Label
var seal: Label
var buttons := {}
var song: SystemFont
var sans: SystemFont
var is_compact := false
var box := Vector2.ZERO

func _ready() -> void:
    layer=5
    viewer=get_parent()
    song=SystemFont.new()
    song.font_names=PackedStringArray(["STZhongsong","SimSun","Songti SC","Noto Serif CJK SC","Microsoft YaHei"])
    sans=SystemFont.new()
    sans.font_names=PackedStringArray(["Microsoft YaHei","PingFang SC","Noto Sans CJK SC","SimHei"])
    canvas=Control.new()
    add_child(canvas)
    canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
    header=label("",song,41)
    sub=label("",sans,17)
    counter=label("",sans,15)
    seal=label("负\n岳",song,22)
    seal.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    seal.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    seal.add_theme_constant_override("line_spacing",1)
    seal.add_theme_stylebox_override("normal",frame(Color("9c3728"),Color("9c3728"),3))
    seal.add_theme_color_override("font_color",Color("fff5dc"))
    instruction=label("左键环绕     右键平移     滚轮缩放     H  隐藏面板",sans,18)
    instruction.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    for k in ORDER:
        var bt:=Button.new()
        bt.flat=false
        bt.focus_mode=Control.FOCUS_NONE
        bt.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
        bt.add_theme_font_override("font",sans)
        bt.add_theme_font_size_override("font_size",17 if k not in ["1","2","3"] else 18)
        bt.pressed.connect(action.bind(k))
        buttons[k]=bt
        canvas.add_child(bt)
    refresh()
    get_viewport().size_changed.connect(arrange)

func label(txt:String, font:Font, size:int) -> Label:
    var l:=Label.new()
    l.text=txt
    l.mouse_filter=Control.MOUSE_FILTER_IGNORE
    l.add_theme_font_override("font",font)
    l.add_theme_font_size_override("font_size",size)
    canvas.add_child(l)
    return l

func frame(bg:Color, line:Color, radius:int=6) -> StyleBoxFlat:
    var b:=StyleBoxFlat.new()
    b.bg_color=bg
    b.border_color=line
    b.set_border_width_all(1)
    b.set_corner_radius_all(radius)
    return b

func action(cmd:String) -> void:
    viewer.act(cmd)

func refresh() -> void:
    var i:int=viewer.current
    var a=viewer.objects[i]
    var dark:bool=viewer.night
    var ink:=Color("fff1ce") if dark else Color("233d3a")
    var accent:=Color("ffdea2") if dark else Color("7d3928")
    var minor:=Color("edf3ed") if dark else Color("3a514c")
    var normal:=Color("162e3dd9") if dark else Color("fbf5e5d9")
    var active:=Color("f5d69d") if dark else Color("204740")
    var active_ink:=Color("2f353d") if dark else Color("ffefd3")
    var line:=Color("d5e5e053") if dark else Color("213e3735")
    header.text=NAMES[i]
    header.add_theme_color_override("font_color",ink)
    sub.text=PURPOSE[i]
    sub.add_theme_color_override("font_color",minor)
    counter.text="营 城 建 筑    /    0%d    ·    %s" % [i+1,"入夜" if dark else "昼景"]
    counter.add_theme_color_override("font_color",accent)
    instruction.add_theme_color_override("font_color",minor)
    var running:=["提水中","讲学中","开市中"]
    var options:={
        "1":["1   "+NAMES[0],i==0],"2":["2   "+NAMES[1],i==1],"3":["3   "+NAMES[2],i==2],
        "N":["N   "+("夜色" if dark else "日光"),dark],
        "I":["I   等距",viewer.isometric],
        "L":["L   "+("远景" if a.town_detail else "近景"),a.town_detail],
        "A":["A   "+(running[i] if a.active else "休息中"),a.active],
        "F":["F   灯会",a.festival],"P":["P   人物",a.inhabitants],
        "SPACE":["空格   环绕",viewer.spin],"R":["R   复位",false]}
    for k in ORDER:
        var bt:Button=buttons[k]
        var on:bool=options[k][1]
        bt.text=options[k][0]
        bt.visible=(k!="F" or i==2) and (k!="P" or a.get_part("People")!=null)
        bt.add_theme_color_override("font_color",active_ink if on else ink)
        bt.add_theme_color_override("font_hover_color",active_ink)
        bt.add_theme_color_override("font_pressed_color",active_ink)
        bt.add_theme_stylebox_override("normal",frame(active if on else normal,active if on else line))
        bt.add_theme_stylebox_override("hover",frame(active.lightened(.09),active))
        bt.add_theme_stylebox_override("pressed",frame(active.darkened(.1),active))
    arrange()

func arrange() -> void:
    var sz:=get_viewport().get_visible_rect().size
    var scale_factor:=minf(1.0,minf(sz.x/1200.,sz.y/760.))
    scale_factor=maxf(.25,scale_factor)
    box=sz/scale_factor
    canvas.scale=Vector2.ONE*scale_factor
    is_compact=box.x<1040.
    seal.position=Vector2(42,37)
    seal.size=Vector2(40,70)
    header.position=Vector2(100,51)
    counter.position=Vector2(101,30)
    sub.position=Vector2(43,122)
    for j in 3:
        var bt:Button=buttons[str(j+1)]
        bt.size=Vector2(143,46)
        bt.position=Vector2(box.x-42.-143.-(2-j)*150.,42.)
    var keys:=[]
    var width:=0.
    for k in ORDER.slice(3):
        var b:Button=buttons[k]
        if b.visible:
            b.size=Vector2(128. if k in ["SPACE","A"] else 111.,44.)
            width+=b.size.x+8.
            keys.append(b)
    var x0:=(box.x-width+8.)*.5
    for bt in keys:
        bt.position=Vector2(x0,box.y-98.)
        x0+=bt.size.x+8.
    instruction.size=Vector2(box.x,32)
    instruction.position=Vector2(0.,box.y-40.)

