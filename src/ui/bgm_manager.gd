class_name BgmManager
extends Node

const TRACKS := {
	"title": "res://assets/audio/bgm/title.mp3", "partner_laru": "res://assets/audio/bgm/partner_laru.mp3",
	"partner_caramel": "res://assets/audio/bgm/partner_caramel.mp3", "partner_chitose": "res://assets/audio/bgm/partner_chitose.mp3",
	"partner_natsuka": "res://assets/audio/bgm/partner_natsuka.mp3", "partner_xiaohe": "res://assets/audio/bgm/partner_xiaohe.mp3",
	"tower": "res://assets/audio/bgm/tower.mp3", "shop": "res://assets/audio/bgm/shop.mp3",
	"campfire": "res://assets/audio/bgm/campfire.mp3", "battle_normal": "res://assets/audio/bgm/battle_normal.mp3",
	"battle_elite": "res://assets/audio/bgm/battle_elite.mp3", "battle_boss": "res://assets/audio/bgm/battle_boss.mp3",
	"white_room": "res://assets/audio/bgm/white_room.mp3", "story_opening": "res://assets/audio/bgm/story_opening.mp3",
}
var _stream_cache: Dictionary = {}
var player: AudioStreamPlayer
var current_track: String = ""
var muted: bool = false

func _ready() -> void: _ensure_player()

func _exit_tree() -> void:
	stop_bgm()
	if player != null and is_instance_valid(player): player.stream = null
	_stream_cache.clear()

func _ensure_player() -> void:
	if player != null and is_instance_valid(player): return
	player = AudioStreamPlayer.new(); player.name = "BgmPlayer"
	player.volume_db = -80.0 if muted else -6.0
	add_child(player)

func play_track(track_key: String) -> void:
	if not TRACKS.has(track_key): return
	_ensure_player()
	if current_track == track_key and player.playing: return
	var stream: AudioStream = _stream_cache.get(track_key, null)
	if stream == null:
		var path: String = TRACKS[track_key]
		if ResourceLoader.exists(path): stream = load(path) as AudioStream
		elif FileAccess.file_exists(path):
			var mp3 := AudioStreamMP3.new()
			mp3.data = FileAccess.get_file_as_bytes(path); mp3.loop = true; stream = mp3
		if stream is AudioStreamMP3: (stream as AudioStreamMP3).loop = true
		if stream != null: _stream_cache[track_key] = stream
	if stream == null: return
	current_track = track_key; player.stream = stream
	player.volume_db = -80.0 if muted else -6.0; player.play()

func stop_bgm() -> void:
	if player != null: player.stop()
	current_track = ""

func toggle_mute() -> bool:
	muted = not muted
	if player != null: player.volume_db = -80.0 if muted else -6.0
	return muted
