extends Node

const DEMO_SCRIPT: Script = preload("res://scripts/MingZhizaoDemo.gd")


func _ready() -> void:
	get_window().title = "大明织造录 v1.1 Demo"
	var demo: Node3D = DEMO_SCRIPT.new() as Node3D
	demo.name = "MingZhizaoDemo"
	add_child(demo)
	if "--grid-selftest" in OS.get_cmdline_user_args():
		demo.call_deferred("run_grid_selftest")
