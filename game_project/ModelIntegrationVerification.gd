extends Node


func _ready() -> void:
	var source := FileAccess.get_file_as_string("res://scripts/grid9x9_demo/Grid9x9Selftest.gd")
	source = source.replace("extends SceneTree", "extends Node")
	source = source.replace("func _initialize()", "func _ready()")
	source = source.replace("root.add_child(demo)", "get_tree().root.add_child(demo)")
	source = source.replace("await process_frame", "await get_tree().process_frame")
	source = source.replace("quit(", "_finish(")
	source = source.replace("var failed := false", "var failed := false\nvar checks: Array[String] = []")
	source = source.replace("if not cond:\n", "checks.append((\"PASS \" if cond else \"FAIL \") + msg)\n\tif not cond:\n")
	source += """
func _finish(code: int) -> void:
	var file := FileAccess.open("res://.godot/model-integration-verification.txt", FileAccess.WRITE)
	file.store_line(str(code))
	for check in checks:
		file.store_line(check)
	file.close()
	get_tree().quit(code)
"""
	var test := GDScript.new()
	test.source_code = source
	var status := test.reload()
	if status != OK:
		var file := FileAccess.open("res://.godot/model-integration-verification.txt", FileAccess.WRITE)
		file.store_line("2\nCould not compile the selftest: " + error_string(status))
		file.close()
		get_tree().quit(status)
		return
	add_child(test.new())
