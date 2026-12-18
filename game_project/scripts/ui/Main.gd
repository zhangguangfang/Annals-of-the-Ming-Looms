extends Control

@onready var status_label: Label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/StatusLabel
@onready var mode_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ModeButton


func _ready() -> void:
	AppConfig.offline_mode_changed.connect(_on_offline_mode_changed)
	AppConfig.demo_jump_requested.connect(_on_demo_jump_requested)
	mode_button.pressed.connect(_on_mode_button_pressed)
	_refresh_status()


func _refresh_status() -> void:
	var mode_text := "离线演示兜底模式（已启用 · 断网稳定）" if AppConfig.offline_demo_mode else "在线 API 模式（需校验密钥有效）"
	status_label.text = "当前状态：%s | 当前幕次：第 %d 幕" % [mode_text, AppConfig.current_act]


func _on_mode_button_pressed() -> void:
	AppConfig.set_offline_mode(not AppConfig.offline_demo_mode)


func _on_offline_mode_changed(_is_offline: bool) -> void:
	_refresh_status()


func _on_demo_jump_requested(_act_index: int) -> void:
	_refresh_status()
