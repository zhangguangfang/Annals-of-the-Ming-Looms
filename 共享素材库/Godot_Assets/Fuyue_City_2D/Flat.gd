@tool
extends Sprite2D
## 2:1 orthographic sprite. The node position is the ground pivot of the lot.
@export var day: Texture2D
@export var day_quiet: Texture2D
@export var evening: Texture2D
@export var evening_quiet: Texture2D
@export var occupied:=true:
    set(value):
        occupied=value
        if is_node_ready():_apply()
@export var night:=false:
    set(value):
        night=value
        if is_node_ready():_apply()

func _ready() -> void:
    _apply()

func _apply() -> void:
    var sheet:Texture2D=(evening if occupied else evening_quiet) if night else (day if occupied else day_quiet)
    if sheet!=null:
        texture=sheet
        centered=false
        offset=Vector2(-sheet.get_width()*.5,-sheet.get_height()*2./3.)

func set_occupied(on:bool) -> void:
    occupied=on

func set_night(on:bool) -> void:
    night=on

