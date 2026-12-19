extends Node

## 三朝各用一支主题曲，入夜降低乐声，渐入虫鸣与水声。
## 全部音频为仓库内已授权素材，缺文件时静默降级，不影响玩法与自测。

const DAY_STREAM := "res://assets/audio/Valley.ogg"
const NIGHT_STREAM := "res://assets/audio/foley/night.ogg"
const ERA_MUSIC := ["res://assets/audio/eras/yongle.ogg", "res://assets/audio/eras/hongzhi.ogg", "res://assets/audio/eras/wanli.ogg"]
const FADE_SECONDS := 2.4
const Interactions := preload("res://scripts/grid9x9_demo/InteractionAudio.gd")
const SFX_STREAMS := {
	"settle": "res://assets/audio/Settle.ogg",
	"deliver": "res://assets/audio/Raise.ogg",
}
const DAY_DB := -10.0
const NIGHT_DB := -14.0
const SILENT_DB := -80.0
const SFX_DB := -7.0

var game
var day_player: AudioStreamPlayer
var night_player: AudioStreamPlayer
var previous_music: AudioStreamPlayer
var music_era := -1
var fade := 1.0
var sfx_players := {}
var night := 0.0
var muted := false
var streams_loaded := 0
var last_sfx := ""
var _last_sfx_frame := -1
var film_music: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func setup(host) -> void:
	game = host
	previous_music = _make_player("PreviousMusic", "", true, "Music")
	day_player = _make_player("EraMusic", "", true, "Music")
	night_player = _make_player("NightAmbience", NIGHT_STREAM if ResourceLoader.exists(NIGHT_STREAM) else "res://assets/audio/Cloudrise.ogg", true, "SFX")
	set_era(game.era_index)
	if night_player.stream != null:
		night_player.play()
	for key in Interactions.CLIPS + SFX_STREAMS.keys():
		var path := String(SFX_STREAMS.get(key, "res://assets/audio/foley/%s.wav" % key))
		var p := _make_player("Sfx_" + key, path, false, "SFX")
		if p.stream != null:
			sfx_players[key] = p
	for button in game.find_children("*", "BaseButton", true, false):
		_watch_button(button)
	get_tree().node_added.connect(_watch_button)
	recompute_night(0.0)


func _make_player(node_name: String, path: String, looped: bool, bus_name: String = "SFX") -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = bus_name
	var stream: AudioStream = null
	if not path.is_empty() and ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	if stream != null:
		streams_loaded += 1
		var ogg := stream as AudioStreamOggVorbis
		if ogg != null:
			ogg.loop = looped
		player.stream = stream
	player.volume_db = SILENT_DB
	add_child(player)
	return player


func set_era(index: int) -> void:
	if index == music_era or day_player == null:
		return
	var path: String = ERA_MUSIC[index]
	var music := load(path if ResourceLoader.exists(path) else DAY_STREAM) as AudioStreamOggVorbis
	if music == null:
		return
	music.loop = true
	if day_player.playing:
		previous_music.stop()
		var swap := previous_music
		previous_music = day_player
		day_player = swap
		fade = 0.0
	music_era = index
	day_player.stream = music
	day_player.volume_db = SILENT_DB
	day_player.play()
	_apply_mix()


func begin_film(index: int) -> void:
	for p: AudioStreamPlayer in sfx_players.values():
		p.stop()
	if film_music != null:
		film_music.stop()
		film_music.queue_free()
		film_music = null
	var track := "hongzhi" if index == 1 else "wanli"
	film_music = _make_player("EraFilmMusic", "res://assets/audio/eras/%s.ogg" % track, false, "Music")
	_apply_mix()
	if film_music.stream != null:
		film_music.play()


func end_film() -> void:
	if film_music != null:
		film_music.stop()
		film_music.queue_free()
		film_music = null
	_apply_mix()


func recompute_night(delta: float) -> void:
	if fade < 1.0:
		fade = minf(1.0, fade + delta / FADE_SECONDS)
		if fade >= 1.0:
			previous_music.stop()
			previous_music.stream = null
	var target := 0.0
	if game != null and game.street != null and game.street.scenery != null:
		target = clampf(float(game.street.scenery.night), 0.0, 1.0)
	night = move_toward(night, target, delta * 0.45)
	_apply_mix()


func _apply_mix() -> void:
	if day_player == null or night_player == null:
		return
	if film_music != null:
		var tail := 1.0 - smoothstep(4.25, 4.8, film_music.get_playback_position())
		film_music.volume_linear = 0.0 if muted else db_to_linear(-10.0) * tail
		day_player.volume_linear = 0.0
		previous_music.volume_linear = 0.0
		night_player.volume_linear = 0.0
		return
	var dusk := smoothstep(0.0, 1.0, night)
	var music_gain := db_to_linear(DAY_DB - 7.0 * dusk)
	day_player.volume_linear = 0.0 if muted else music_gain * sin(fade * PI * 0.5)
	previous_music.volume_linear = 0.0 if muted else music_gain * cos(fade * PI * 0.5)
	night_player.volume_linear = 0.0 if muted else db_to_linear(NIGHT_DB) * dusk


func stop_all() -> void:
	for player in get_children():
		if player is AudioStreamPlayer:
			player.stop()


func set_muted(value: bool) -> void:
	muted = value
	if muted:
		for p: AudioStreamPlayer in sfx_players.values():
			p.stop()
	_apply_mix()


func toggle_mute() -> bool:
	set_muted(not muted)
	return muted


func _watch_button(node: Node) -> void:
	if node is BaseButton and game.is_ancestor_of(node):
		var handler := _on_button_pressed.bind(node)
		if not node.pressed.is_connected(handler):
			node.pressed.connect(handler)


func _on_button_pressed(button: BaseButton) -> void:
	if not muted and film_music == null and not button.disabled:
		_play_ui.call_deferred(Interactions.button(button, game), Engine.get_process_frames())


func _play_ui(key: String, frame: int) -> void:
	# 先让业务回调发声，避免翻账、交付、施工等操作叠加通用点击音。
	if _last_sfx_frame < frame:
		play(key)


func play_building(bid: String) -> bool:
	return play(Interactions.building(bid))


func play(key: String, pitch: float = 1.0) -> bool:
	if muted or film_music != null or not sfx_players.has(key):
		return false
	var p: AudioStreamPlayer = sfx_players[key]
	if p.stream == null:
		return false
	if _last_sfx_frame == Engine.get_process_frames() and last_sfx == key and p.playing:
		return true
	last_sfx = key
	_last_sfx_frame = Engine.get_process_frames()
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	p.volume_db = SFX_DB
	p.play()
	return p.playing


func set_manual_night(value: float) -> void:
	night = clampf(value, 0.0, 1.0)
	_apply_mix()
