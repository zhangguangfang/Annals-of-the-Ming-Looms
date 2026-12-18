extends Node

const DEMO_SCRIPT := preload("res://scripts/MingZhizaoDemo.gd")


func _ready() -> void:
	get_window().title = "大明织造录 v1.1 · 礼乐文明"
	var demo := DEMO_SCRIPT.new()
	demo.name = "MingZhizaoDemo"
	add_child(demo)
	if "--grid-selftest" in OS.get_cmdline_user_args():
		demo.call_deferred("run_grid_selftest")
