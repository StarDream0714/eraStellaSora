class_name UISfx
extends Node

const SFX_PATHS := {
	"click": "res://assets/audio/sfx/ui_click.wav",
	"confirm": "res://assets/audio/sfx/ui_confirm.wav",
	"cancel": "res://assets/audio/sfx/ui_cancel.wav",
	"open": "res://assets/audio/sfx/ui_open.wav",
	"coin": "res://assets/audio/sfx/ui_coin.wav",
	"save": "res://assets/audio/sfx/ui_save.wav",
	"hit": "res://assets/audio/sfx/battle_hit.wav",
	"enemy_hit": "res://assets/audio/sfx/battle_enemy_hit.wav",
	"cmd": "res://assets/audio/sfx/battle_cmd.wav",
	"dodge": "res://assets/audio/sfx/battle_dodge.wav",
	"stagger": "res://assets/audio/sfx/battle_stagger.wav",
	"victory": "res://assets/audio/sfx/battle_victory.wav",
	"defeat": "res://assets/audio/sfx/battle_defeat.wav",
}

static var _instance: UISfx = null
static var muted: bool = false

var _players: Array[AudioStreamPlayer] = []
var _cursor: int = 0
var _streams: Dictionary = {}
var _tree_connected: bool = false

static func install(host: Node) -> UISfx:
	if _instance != null and is_instance_valid(_instance):
		return _instance
	var inst := UISfx.new()
	inst.name = "UISfx"
	host.add_child(inst)
	_instance = inst
	inst._setup_pool()
	inst._hook_tree()
	return inst

static func play(key: String, volume_db: float = -6.0) -> void:
	if muted or DisplayServer.get_name() == "headless":
		return
	if _instance == null or not is_instance_valid(_instance):
		return
	_instance._play_internal(key, volume_db)

static func set_muted(flag: bool) -> void:
	muted = flag

func _setup_pool() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)

func _hook_tree() -> void:
	if _tree_connected or get_tree() == null:
		return
	_tree_connected = true
	get_tree().node_added.connect(_on_node_added)

func _on_node_added(node: Node) -> void:
	if node is Button:
		var btn := node as Button
		if not btn.has_meta("_ui_sfx_wired"):
			btn.set_meta("_ui_sfx_wired", true)
			btn.pressed.connect(func() -> void:
				if not is_instance_valid(btn):
					return
				var custom := str(btn.get_meta("sfx_key", ""))
				if custom != "":
					play(custom)
					return
				match btn.theme_type_variation:
					"AccentButton", "PrimaryButton":
						play("confirm")
					"DangerButton":
						play("cancel")
					_:
						play("click")
			)

func _load_stream(key: String) -> AudioStream:
	if _streams.has(key):
		return _streams[key] as AudioStream
	var path: String = str(SFX_PATHS.get(key, ""))
	if path == "" or not ResourceLoader.exists(path):
		return null
	var st := load(path) as AudioStream
	if st != null:
		_streams[key] = st
	return st

func _play_internal(key: String, volume_db: float) -> void:
	var stream := _load_stream(key)
	if stream == null or _players.is_empty():
		return
	var p := _players[_cursor % _players.size()]
	_cursor += 1
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = randf_range(0.98, 1.03)
	p.play()
