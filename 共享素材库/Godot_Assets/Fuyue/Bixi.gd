extends Node3D
## Instance-local interface for the original Fuyue atlas. No Autoload or input actions.
## IDs 1–13 match Summits.json. Heights are fractions of the tested stroke.
signal awakened

const MAX_RISE := 1.17
const SIZE := 13
@export_enum("Idle", "Wake", "Thirteen") var opening: int = 0
@export var landscapes_visible: bool = true:
	set(value):
		landscapes_visible = value
		for site in _sites:
			site.visible = value
@export_range(0.0, 3.0, 0.01) var playback_speed: float = 1.0:
	set(value):
		playback_speed = clampf(value, 0.0, 3.0)
		if _anim:
			_anim.speed_scale = playback_speed

var _anim: AnimationPlayer
var _plates: Array[Node3D] = []
var _sites: Array[Node3D] = []
var _base: Array[Vector3] = []
var _tweens: Array[Tween] = []
var _mode: StringName

func _ready() -> void:
	_anim = $TitanMotion.find_child("AnimationPlayer", true, false) as AnimationPlayer
	assert(_anim != null)
	for i in range(1, SIZE + 1):
		var anchor := $TitanMotion.find_child("Scute_%02d" % i, true, false) as Node3D
		assert(anchor != null)
		var site := anchor.find_child("Site_%02d" % i, true, false) as Node3D
		assert(site != null)
		_plates.append(anchor)
		_base.append(anchor.position)
		_sites.append(site)
		_tweens.append(null)
		site.visible = landscapes_visible
	# Godot can insert constant position tracks in every clip during import.
	# Strip only the generated scute positions in our own copies, never in the source.
	var library := AnimationLibrary.new()
	for clip in ["Idle", "Wake", "Thirteen"]:
		var key: String = clip if _anim.has_animation(clip) else clip + "-loop"
		assert(_anim.has_animation(key))
		var animation := _anim.get_animation(key).duplicate(true) as Animation
		if clip != "Thirteen":
			for index in range(animation.get_track_count() - 1, -1, -1):
				var track := String(animation.track_get_path(index))
				if track.contains("Scute_") and animation.track_get_type(index) == Animation.TYPE_POSITION_3D:
					animation.remove_track(index)
		animation.loop_mode = Animation.LOOP_NONE if clip == "Wake" else Animation.LOOP_LINEAR
		library.add_animation(clip, animation)
	_anim.add_animation_library(&"Fuyue", library)
	_anim.speed_scale = playback_speed
	_anim.animation_finished.connect(_finish)
	match opening:
		1: play_wake()
		2: play_thirteen()
		_: play_idle()

func _finish(clip: StringName) -> void:
	if clip == &"Fuyue/Wake":
		play_idle(0.78)
		awakened.emit()

func _play(clip: StringName, blend: float) -> void:
	_mode = clip
	var name_in_player := StringName("Fuyue/" + String(clip))
	if _anim.current_animation == name_in_player:
		_anim.seek(0.0, true)
	else:
		_anim.play(name_in_player, maxf(0.0, blend))
		_anim.advance(0.0)

func play_idle(blend := 0.0) -> void:
	_play(&"Idle", blend)

func play_wake() -> void:
	_play(&"Wake", 0.0)

func play_thirteen() -> void:
	for i in SIZE:
		_stop_lift(i)
	_play(&"Thirteen", 0.0)

func _stop_lift(i: int) -> void:
	if _tweens[i] and _tweens[i].is_valid():
		_tweens[i].kill()
	_tweens[i] = null

func get_anchor(id: int) -> Node3D:
	return _plates[id - 1] if id >= 1 and id <= _plates.size() else null

func get_site(id: int) -> Node3D:
	return _sites[id - 1] if id >= 1 and id <= _sites.size() else null

func get_lift(id: int) -> float:
	var anchor := get_anchor(id)
	if not anchor:
		return 0.0
	return clampf((anchor.position.y - _base[id - 1].y) / MAX_RISE, 0.0, 1.0)

func set_lift(id: int, fraction: float, seconds := 0.76) -> bool:
	var anchor := get_anchor(id)
	if not anchor or not is_finite(fraction) or not is_finite(seconds):
		return false
	if _mode == &"Thirteen":
		play_idle()
	var i := id - 1
	_stop_lift(i)
	var target := _base[i] + Vector3.UP * (MAX_RISE * clampf(fraction, 0.0, 1.0))
	if seconds <= 0.0:
		anchor.position = target
	else:
		var tween := create_tween()
		_tweens[i] = tween
		tween.tween_property(anchor, "position", target, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return true

func level_all(seconds := 0.76) -> void:
	for id in range(1, SIZE + 1):
		set_lift(id, 0.0, seconds)
