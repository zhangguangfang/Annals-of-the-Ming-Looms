extends Node

## 松汀音景：白天以 Valley 铺底，入夜渐换 Cloudrise；界面与经营事件使用短音效。
## 全部音频为仓库内已授权素材，缺文件时静默降级，不影响玩法与自测。

const DAY_STREAM := "res://assets/audio/Valley.ogg"
const NIGHT_STREAM := "res://assets/audio/Cloudrise.ogg"
const SFX_STREAMS := {
	"open": "res://assets/audio/Unfold.ogg",
	"confirm": "res://assets/audio/Answer.ogg",
	"build": "res://assets/audio/Raise.ogg",
	"settle": "res://assets/audio/Settle.ogg",
	"deliver": "res://assets/audio/Raise.ogg",
	"reject": "res://assets/audio/Answer.ogg",
}
const DAY_DB := -17.0
const NIGHT_DB := -16.0
const SILENT_DB := -60.0
const SFX_DB := -7.0

var game
var day_player: AudioStreamPlayer
var night_player: AudioStreamPlayer
var sfx_players := {}
var night := 0.0
var muted := false
var streams_loaded := 0
var last_sfx := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func setup(host) -> void:
	game = host
	day_player = _make_player("DayAmbience", DAY_STREAM, true)
	night_player = _make_player("NightAmbience", NIGHT_STREAM, true)
	if day_player.stream != null:
		day_player.play()
	if night_player.stream != null:
		night_player.play()
	for key in SFX_STREAMS:
		var path := String(SFX_STREAMS[key])
		var p := _make_player("Sfx_" + key, path, false)
		if p.stream != null:
			sfx_players[key] = p
	recompute_night(0.0)


func _make_player(node_name: String, path: String, looped: bool) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = "Master"
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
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


func recompute_night(delta: float) -> void:
	var target := 0.0
	if game != null and game.street != null and game.street.scenery != null:
		target = clampf(float(game.street.scenery.night), 0.0, 1.0)
	night = move_toward(night, target, delta * 0.45)
	_apply_mix()


func _apply_mix() -> void:
	if day_player == null or night_player == null:
		return
	if muted:
		day_player.volume_db = SILENT_DB
		night_player.volume_db = SILENT_DB
		return
	day_player.volume_db = lerpf(DAY_DB, SILENT_DB, smoothstep(0.0, 1.0, night))
	night_player.volume_db = lerpf(SILENT_DB, NIGHT_DB, smoothstep(0.0, 1.0, night))


func set_muted(value: bool) -> void:
	muted = value
	_apply_mix()


func toggle_mute() -> bool:
	set_muted(not muted)
	return muted


func play(key: String, pitch: float = 1.0) -> bool:
	last_sfx = key
	if muted:
		return false
	if not sfx_players.has(key):
		return false
	var p: AudioStreamPlayer = sfx_players[key]
	if p.stream == null:
		return false
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	p.volume_db = SFX_DB
	p.play()
	return p.playing


func set_manual_night(value: float) -> void:
	night = clampf(value, 0.0, 1.0)
	_apply_mix()
