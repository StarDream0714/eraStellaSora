extends Control

## 独立可运行 Dialogic 演出原型（F6 直接运行）：播放菈露羁绊 LV1 时间轴 + 结束卡片。

const BGM_PATH := "res://assets/audio/bgm/partner_laru.mp3"
const BOND_BANNER := "【羁绊 LV1 解锁】默契补拍（能量不足时强行响应，每场 1 次）；习得额外技能「声东击西」"

var _bgm: AudioStreamPlayer = null
var _end_card: Control = null
var _ui_font: Font = null


func _ready() -> void:
	_ui_font = UITheme.font()
	StellaBackdrop.attach(self, "white_room")
	_play_bgm_safe(BGM_PATH)
	_start_show()


func _start_show() -> void:
	_clear_end_card()
	DialogicStoryBridge.play_partner_timeline(
		"laru",
		"bond_lv1",
		{"master_name": "魔王", "bond_banner": BOND_BANNER},
		_on_show_done
	)


func _on_show_done() -> void:
	_show_end_card()


func _clear_end_card() -> void:
	if _end_card != null and is_instance_valid(_end_card):
		_end_card.queue_free()
	_end_card = null


func _show_end_card() -> void:
	_clear_end_card()
	var dim := ColorRect.new()
	dim.color = Color(0.09, 0.18, 0.34, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	_end_card = dim

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 300)
	card.add_theme_stylebox_override("panel", _card_style())
	center.add_child(card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	var star := Label.new()
	star.text = "✦"
	star.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	star.add_theme_font_override("font", _ui_font)
	star.add_theme_font_size_override("font_size", 40)
	star.add_theme_color_override("font_color", UITheme.GOLD_BRIGHT)
	v.add_child(star)

	var title := Label.new()
	title.text = "菈露羁绊 LV1 · 演出结束"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", _ui_font)
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", UITheme.GOLD)
	v.add_child(title)

	var sub := Label.new()
	sub.text = "星塔旅人 · Dialogic 演出原型"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", _ui_font)
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", UITheme.MUTED)
	v.add_child(sub)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)

	var replay := _make_button("重新播放原型", true)
	replay.pressed.connect(_start_show)
	row.add_child(replay)

	var quit := _make_button("退出预览", false)
	quit.pressed.connect(_exit)
	row.add_child(quit)


func _make_button(text: String, accent: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(180, 46)
	b.add_theme_font_override("font", _ui_font)
	b.add_theme_font_size_override("font_size", 16)
	if accent:
		b.add_theme_stylebox_override("normal", _btn_box(Color(0.18, 0.49, 0.96), Color(0.12, 0.39, 0.83)))
		b.add_theme_stylebox_override("hover", _btn_box(Color(0.26, 0.56, 1.0), Color(0.12, 0.39, 0.83)))
		b.add_theme_stylebox_override("pressed", _btn_box(Color(0.11, 0.4, 0.84), Color(0.08, 0.31, 0.68)))
		b.add_theme_color_override("font_color", Color.WHITE)
	else:
		b.add_theme_stylebox_override("normal", _btn_box(Color(1, 1, 1, 0.9), Color(0.22, 0.56, 0.96, 0.3)))
		b.add_theme_stylebox_override("hover", _btn_box(Color(0.93, 0.97, 1.0, 0.95), Color(0.22, 0.56, 0.96, 0.6)))
		b.add_theme_stylebox_override("pressed", _btn_box(Color(0.85, 0.93, 1.0, 0.95), Color(0.22, 0.56, 0.96, 0.8)))
		b.add_theme_color_override("font_color", UITheme.TEXT)
	return b


func _btn_box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(12)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s


func _card_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1.0, 1.0, 1.0, 0.97)
	s.border_color = Color(0.22, 0.56, 0.96, 0.32)
	s.set_border_width_all(2)
	s.set_corner_radius_all(24)
	s.shadow_size = 18
	s.shadow_color = Color(0.12, 0.28, 0.52, 0.16)
	s.shadow_offset = Vector2(0, 6)
	s.content_margin_left = 30
	s.content_margin_right = 30
	s.content_margin_top = 26
	s.content_margin_bottom = 26
	return s


## 经 SoundManager 安全播放（若 BGM 总线可用），否则退回本地播放器（同 BgmManager 策略）。
func _play_bgm_safe(path: String) -> void:
	var sm := get_node_or_null("/root/SoundManager")
	var bus_ok := AudioServer.get_bus_index("BGM") >= 0
	if sm != null and bus_ok and sm.has_method("set_config_key") and sm.has_method("play_bgm"):
		sm.set_config_key("dialogic_proto_bgm", path)
		sm.play_bgm("dialogic_proto_bgm")
		return
	_play_local_bgm(path)


func _play_local_bgm(path: String) -> void:
	if _bgm != null and is_instance_valid(_bgm):
		return
	_bgm = AudioStreamPlayer.new()
	_bgm.name = "ProtoBgm"
	add_child(_bgm)
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	if stream == null and FileAccess.file_exists(path):
		var mp3 := AudioStreamMP3.new()
		mp3.data = FileAccess.get_file_as_bytes(path)
		mp3.loop = true
		stream = mp3
	if stream is AudioStreamMP3:
		stream.loop = true
	if stream == null:
		return
	_bgm.stream = stream
	_bgm.volume_db = -6.0
	_bgm.play()


func _exit() -> void:
	get_tree().quit()
