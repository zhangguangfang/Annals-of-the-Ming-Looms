extends Node

## 全局运行配置与现场演示兜底控制器
## - offline_demo_mode = true 时，所有 AI 文案/礼部批注/事件评语均走本地规则与预生成库，
##   防止 12.20 现场演示时网络异常或 OpenDev 活动密钥到期导致卡死。

@export var offline_demo_mode: bool = true
@export var allow_demo_hotkeys: bool = true

signal offline_mode_changed(is_offline: bool)
signal demo_jump_requested(act_index: int)

var current_act: int = 1


func _ready() -> void:
	# 支持命令行参数快速切换演示/离线状态，如: MingZhizao.exe --offline
	var args := OS.get_cmdline_args()
	if args.has("--online"):
		offline_demo_mode = false
	elif args.has("--offline"):
		offline_demo_mode = true


func _unhandled_input(event: InputEvent) -> void:
	if not allow_demo_hotkeys:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		# Ctrl + Shift + O : 一键切换离线兜底模式
		if event.ctrl_pressed and event.shift_pressed and event.keycode == KEY_O:
			set_offline_mode(not offline_demo_mode)
		# Ctrl + Shift + 1/2/3 : 隐蔽评委演示跳幕快捷键（5分钟/4分钟演示专用）
		elif event.ctrl_pressed and event.shift_pressed and event.keycode == KEY_1:
			request_demo_jump(1)
		elif event.ctrl_pressed and event.shift_pressed and event.keycode == KEY_2:
			request_demo_jump(2)
		elif event.ctrl_pressed and event.shift_pressed and event.keycode == KEY_3:
			request_demo_jump(3)


func set_offline_mode(enabled: bool) -> void:
	offline_demo_mode = enabled
	emit_signal("offline_mode_changed", offline_demo_mode)


func request_demo_jump(act_index: int) -> void:
	current_act = clampi(act_index, 1, 3)
	emit_signal("demo_jump_requested", current_act)
