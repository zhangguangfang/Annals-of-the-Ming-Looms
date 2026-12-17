extends Node2D
## Agrarian, civic and festive architecture. No gameplay/autoload dependencies.
const SCENES:=[preload("res://Fuyue_City_2D/Baifu2D.tscn"), preload("res://Fuyue_City_2D/Yunjian2D.tscn"), preload("res://Fuyue_City_2D/Yudeng2D.tscn")]
const NAMES:=["白浮水车","云笺书院","鱼灯酒楼"]
var blocks: Array[Sprite2D]=[]
var labels: Array[Label]=[]
var night:=false
var occupied:=true
var board:ColorRect
var title:Label
var help:Label
var focus:=-1
var serif:SystemFont
var sans:SystemFont

func _ready() -> void:
    board=ColorRect.new()
    board.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(board)
    serif=SystemFont.new()
    serif.font_names=PackedStringArray(["STZhongsong","SimSun","Songti SC","Noto Serif CJK SC","Microsoft YaHei"])
    sans=SystemFont.new()
    sans.font_names=PackedStringArray(["Microsoft YaHei","PingFang SC","Noto Sans CJK SC","SimHei"])
    title=caption("",serif,36)
    help=caption("1 / 2 / 3    查看单座       0    并排       N    昼夜       A    营业状态",sans,18)
    for i in 3:
        var piece:=SCENES[i].instantiate() as Sprite2D
        add_child(piece)
        blocks.append(piece)
        labels.append(caption(NAMES[i],serif,24))
    get_viewport().size_changed.connect(arrange)
    arrange()

func caption(text:String,face:Font,px:int) -> Label:
    var c:=Label.new()
    c.text=text
    c.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    c.add_theme_font_override("font",face)
    c.add_theme_font_size_override("font_size",px)
    c.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(c)
    return c

func arrange() -> void:
    var v:=get_viewport_rect().size
    board.size=v
    board.color=Color("223a4b") if night else Color("eee5d4")
    var ink:=Color("ffedcc") if night else Color("294340")
    title.text="负岳    ·    营城" if focus<0 else NAMES[focus]
    title.size=Vector2(v.x,55)
    title.position=Vector2(0,v.y*.046)
    title.add_theme_color_override("font_color",ink)
    help.size=Vector2(v.x,30)
    help.position=Vector2(0,v.y*.92)
    help.add_theme_color_override("font_color",ink)
    for i in 3:
        var b=blocks[i]
        b.visible=focus<0 or focus==i
        b.night=night
        b.occupied=occupied
        var column:float=v.x/(3. if focus<0 else 1.)
        var scale_value:=minf(column/902.,v.y/1148.)
        var center_x:float=(float(i)+.5)*column if focus<0 else v.x*.5
        b.scale=Vector2.ONE*scale_value
        b.position=Vector2(center_x,v.y*.501+scale_value*142.)
        labels[i].visible=focus<0
        labels[i].position=Vector2(center_x-column*.5,v.y*.5+scale_value*401.)
        labels[i].size=Vector2(column,46)
        labels[i].add_theme_color_override("font_color",ink)

func _unhandled_input(event:InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_N:night=not night
            KEY_A:occupied=not occupied
            KEY_1,KEY_2,KEY_3:focus=int(event.keycode)-KEY_1
            KEY_0:focus=-1
            _:return
        arrange()
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
        focus=clampi(floori(event.position.x*3./get_viewport_rect().size.x),0,2) if focus<0 else -1
        arrange()

