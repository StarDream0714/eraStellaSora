class_name UISfx
extends Node

const SFX_PATHS := {
	"click": "res://assets/audio/sfx/ui_click.wav", "confirm": "res://assets/audio/sfx/ui_confirm.wav",
	"cancel": "res://assets/audio/sfx/ui_cancel.wav", "open": "res://assets/audio/sfx/ui_open.wav",
	"coin": "res://assets/audio/sfx/ui_coin.wav", "save": "res://assets/audio/sfx/ui_save.wav",
	"hit": "res://assets/audio/sfx/battle_hit.wav", "enemy_hit": "res://assets/audio/sfx/battle_enemy_hit.wav",
	"cmd": "res://assets/audio/sfx/battle_cmd.wav", "dodge": "res://assets/audio/sfx/battle_dodge.wav",
	"stagger": "res://assets/audio/sfx/battle_stagger.wav", "victory": "res://assets/audio/sfx/battle_victory.wav",
	"defeat": "res://assets/audio/sfx/battle_defeat.wav",
}
static var _instance: UISfx = null
static var muted: bool = false

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _cursor: int = 0

static func install(host: Node) -> UISfx:
	if _instance != null and is_instance_valid(_instance): return _instance
	var inst := UISfx.new(); inst.name = "UISfx"
	host.add_child(inst); _instance = inst
	for _i in range(6):
		var p := AudioStreamPlayer.new(); p.bus = "Master"
		inst.add_child(p); inst._players.append(p)
	if inst.get_tree() != null and not inst.get_tree().node_added.is_connected(inst._on_node_added):
		inst.get_tree().node_added.connect(inst._on_node_added)
	return inst

static func play(key: String, volume_db: float = -6.0) -> void:
	if muted or DisplayServer.get_name() == "headless" or _instance == null or not is_instance_valid(_instance): return
	_instance._play_internal(key, volume_db)

static func set_muted(flag: bool) -> void: muted = flag

func _exit_tree() -> void:
	if get_tree() != null and get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	for p in _players:
		if is_instance_valid(p): p.stop(); p.stream = null
	_streams.clear()
	if _instance == self: _instance = null

func _on_node_added(node: Node) -> void:
	if not (node is Button) or node.has_meta("_ui_sfx_wired"): return
	var b := node as Button
	b.set_meta("_ui_sfx_wired", true)
	b.pressed.connect(func() -> void:
		if not is_instance_valid(b): return
		var custom := str(b.get_meta("sfx_key", ""))
		if custom != "": play(custom); return
		match b.theme_type_variation:
			"AccentButton", "PrimaryButton": play("confirm")
			"DangerButton": play("cancel")
			_: play("click")
	)

func _play_internal(key: String, volume_db: float) -> void:
	var st: AudioStream = _streams.get(key, null)
	if st == null and SFX_PATHS.has(key) and ResourceLoader.exists(SFX_PATHS[key]):
		st = load(SFX_PATHS[key]) as AudioStream
		if st != null: _streams[key] = st
	if st == null or _players.is_empty(): return
	var p := _players[_cursor % _players.size()]; _cursor += 1
	p.stream = st; p.volume_db = volume_db; p.pitch_scale = randf_range(0.98, 1.03); p.play()
