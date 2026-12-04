@tool
extends "res://addons/dialogic/Resources/dialogic_layout_layer.gd"

## 星塔旅人对话框 + 右上角快捷栏图层（官方风磨砂玻璃白卡 + 魔王左下角半身像）。

const DialogTextScript = preload("res://addons/dialogic/Modules/Text/node_dialog_text.gd")
const NameLabelScript = preload("res://addons/dialogic/Modules/Text/node_name_label.gd")
const NextIndicatorScript = preload("res://addons/dialogic/Modules/Text/node_next_indicator.gd")
const TypeSoundScript = preload("res://addons/dialogic/Modules/Text/node_type_sound.gd")

const TEXT_BOX_W := 1060.0
const TEXT_BOX_H := 180.0
const TEXT_BOX_BOTTOM := 24.0
const MAOU_BUST_W := 286.0
const MAOU_BUST_OVERHANG := 82.0
const MAOU_BUST_H := TEXT_BOX_H - 2.0 + MAOU_BUST_OVERHANG

var text_box: PanelContainer = null
var text_margin: MarginContainer = null
var name_pill: PanelContainer = null
var name_dot: ColorRect = null
var dialog_text: RichTextLabel = null
var next_indicator: Control = null
var auto_advance_bar: ProgressBar = null
var toolbar: HBoxContainer = null

var maou_bust_holder: Control = null
var maou_bust: TextureRect = null

var _auto_button: Button = null
var _hide_button: Button = null
var hud_hidden := false
var _ui_font: Font = null

var _maou_active := false
var _maou_tween: Tween = null


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_ui_font = UITheme.font()
	_build()


func _build() -> void:
	_build_textbox()
	_build_maou_bust_holder()
	_build_toolbar()

	Dialogic.Text.about_to_show_text.connect(_on_about_to_show_text)
	Dialogic.Text.speaker_updated.connect(_on_speaker_updated)
	Dialogic.Text.text_started.connect(_on_text_started)
	Dialogic.Text.textbox_visibility_changed.connect(_on_textbox_visibility_changed)
	Dialogic.timeline_ended.connect(_on_timeline_ended)
	Dialogic.Inputs.dialogic_action.connect(_on_dialogic_action)


#region TEXTBOX 构建
func _build_textbox() -> void:
	text_box = PanelContainer.new()
	text_box.name = "TextBox"
	text_box.add_theme_stylebox_override("panel", _frosted_card())
	add_child(text_box)
	_place_bottom_center(text_box, TEXT_BOX_W, TEXT_BOX_H, TEXT_BOX_BOTTOM)

	text_margin = MarginContainer.new()
	text_margin.name = "TextMargin"
	_set_text_margins(34, 18, 34, 14)
	text_box.add_child(text_margin)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	text_margin.add_child(v)

	# 名字药丸行
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	v.add_child(name_row)

	name_pill = PanelContainer.new()
	name_pill.name = "NamePill"
	name_pill.add_theme_stylebox_override("panel", _name_pill_style())
	name_row.add_child(name_pill)

	var name_h := HBoxContainer.new()
	name_h.add_theme_constant_override("separation", 7)
	name_pill.add_child(name_h)

	name_dot = ColorRect.new()
	name_dot.custom_minimum_size = Vector2(8, 8)
	name_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_dot.color = Color(0.22, 0.56, 0.96)
	name_h.add_child(name_dot)

	var name_label: Label = NameLabelScript.new()
	name_label.name = "DialogicNode_NameLabel"
	name_label.add_theme_font_override("font", _ui_font)
	name_label.add_theme_font_size_override("font_size", 18)
	name_label.add_theme_color_override("font_color", UITheme.TEXT)
	name_label.hide_when_empty = true
	name_label.name_label_root = name_pill
	name_label.use_character_color = true
	name_h.add_child(name_label)

	# 对话正文
	dialog_text = DialogTextScript.new()
	dialog_text.name = "DialogicNode_DialogText"
	dialog_text.bbcode_enabled = true
	dialog_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialog_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialog_text.add_theme_font_override("normal_font", _ui_font)
	dialog_text.add_theme_font_override("bold_font", _ui_font)
	dialog_text.add_theme_font_override("italics_font", _ui_font)
	dialog_text.add_theme_font_override("bold_italics_font", _ui_font)
	dialog_text.add_theme_font_size_override("normal_font_size", 20)
	dialog_text.add_theme_font_size_override("bold_font_size", 20)
	dialog_text.add_theme_font_size_override("italics_font_size", 20)
	dialog_text.add_theme_font_size_override("bold_italics_font_size", 20)
	dialog_text.add_theme_color_override("default_color", UITheme.TEXT)
	dialog_text.add_theme_constant_override("line_separation", 6)
	dialog_text.textbox_root = text_box
	dialog_text.start_hidden = true
	dialog_text.auto_visibility = true
	v.add_child(dialog_text)

	var ts: AudioStreamPlayer = TypeSoundScript.new()
	ts.name = "DialogicNode_TypeSounds"
	var click := load("res://assets/audio/sfx/ui_click.wav") as AudioStream
	var snds: Array[AudioStream] = [click]
	ts.sounds = snds
	ts.base_volume = -20.0
	ts.base_pitch = 1.0
	ts.pitch_variance = 0.08
	ts.play_every_character = 3
	ts.ignore_characters = " ，。！？…「」”~—"
	dialog_text.add_child(ts)

	# 底部：自动推进进度条 + 弹性占位 + 下一句指示（始终钉在右下角）
	var footer := HBoxContainer.new()
	footer.name = "Footer"
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 8)
	v.add_child(footer)

	auto_advance_bar = ProgressBar.new()
	auto_advance_bar.name = "AutoAdvanceBar"
	auto_advance_bar.custom_minimum_size = Vector2(0, 4)
	auto_advance_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_advance_bar.size_flags_vertical = Control.SIZE_SHRINK_END
	auto_advance_bar.max_value = 1.0
	auto_advance_bar.show_percentage = false
	auto_advance_bar.modulate = Color(0.22, 0.56, 0.96, 0.8)
	auto_advance_bar.add_theme_stylebox_override("background", _bar_box(Color(0.85, 0.92, 1.0, 0.5), Color.TRANSPARENT, 2))
	auto_advance_bar.add_theme_stylebox_override("fill", _bar_box(UITheme.GOLD_BRIGHT, Color.TRANSPARENT, 2))
	auto_advance_bar.visible = false
	footer.add_child(auto_advance_bar)

	# 弹簧占位：自动推进条隐藏时仍把 next_indicator 稳稳推到对话框右下角。
	var footer_spring := Control.new()
	footer_spring.name = "FooterSpring"
	footer_spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_spring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(footer_spring)

	next_indicator = NextIndicatorScript.new()
	next_indicator.name = "DialogicNode_NextIndicator"
	next_indicator.enabled = true
	next_indicator.animation = 0
	# 运行时生成无黑边的星辉金 / 晴蓝菱星，替换 Dialogic 默认黑边三角贴图。
	next_indicator.texture = _make_next_indicator_texture()
	next_indicator.texture_size = Vector2(22, 22)
	next_indicator.indicator_offset = Vector2(3, 3)
	next_indicator.self_modulate = Color.WHITE
	next_indicator.custom_minimum_size = Vector2(28, 28)
	next_indicator.size_flags_horizontal = Control.SIZE_SHRINK_END
	footer.add_child(next_indicator)


func _build_maou_bust_holder() -> void:
	# 与 text_box 同级、绘制在其之上，clip_contents 实现半身像探框效果。
	maou_bust_holder = Control.new()
	maou_bust_holder.name = "MaouBustHolder"
	maou_bust_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	maou_bust_holder.clip_contents = true
	maou_bust_holder.visible = false
	add_child(maou_bust_holder)

	maou_bust_holder.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	maou_bust_holder.anchor_left = 0.5
	maou_bust_holder.anchor_right = 0.5
	maou_bust_holder.anchor_top = 1.0
	maou_bust_holder.anchor_bottom = 1.0
	maou_bust_holder.grow_horizontal = Control.GROW_DIRECTION_BOTH
	maou_bust_holder.grow_vertical = Control.GROW_DIRECTION_BEGIN
	maou_bust_holder.offset_left = text_box.offset_left - 22.0
	maou_bust_holder.offset_right = text_box.offset_left - 22.0 + MAOU_BUST_W
	maou_bust_holder.offset_top = text_box.offset_top - MAOU_BUST_OVERHANG
	maou_bust_holder.offset_bottom = text_box.offset_bottom - 2.0

	maou_bust = TextureRect.new()
	maou_bust.name = "MaouBust"
	maou_bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	maou_bust.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	maou_bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	maou_bust.set_anchors_preset(Control.PRESET_FULL_RECT)
	maou_bust_holder.add_child(maou_bust)


func _build_toolbar() -> void:
	toolbar = HBoxContainer.new()
	toolbar.name = "Toolbar"
	toolbar.add_theme_constant_override("separation", 6)
	toolbar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(toolbar)
	toolbar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	toolbar.offset_left = -360.0
	toolbar.offset_top = 16.0
	toolbar.offset_right = -18.0
	toolbar.offset_bottom = 48.0
	toolbar.alignment = BoxContainer.ALIGNMENT_END

	_auto_button = _toolbar_button("自动")
	_auto_button.pressed.connect(_on_auto_pressed)
	toolbar.add_child(_auto_button)

	var history := _toolbar_button("回看")
	history.pressed.connect(_on_history_pressed)
	toolbar.add_child(history)

	_hide_button = _toolbar_button("隐藏")
	_hide_button.pressed.connect(_on_hide_pressed)
	toolbar.add_child(_hide_button)

	var skip := _toolbar_button("跳过")
	skip.pressed.connect(_on_skip_pressed)
	toolbar.add_child(skip)
#endregion


#region 交互
func _on_auto_pressed() -> void:
	var enabled: bool = not Dialogic.Inputs.auto_advance.enabled_forced
	Dialogic.Inputs.auto_advance.enabled_forced = enabled
	_refresh_auto_button()


func _on_history_pressed() -> void:
	Dialogic.History.open_requested.emit()


func _on_hide_pressed() -> void:
	_set_hud_hidden(true)


func _on_skip_pressed() -> void:
	DialogicStoryBridge.skip_current_timeline()


func _on_dialogic_action() -> void:
	if hud_hidden:
		_set_hud_hidden(false)


func _set_hud_hidden(hidden: bool) -> void:
	hud_hidden = hidden
	text_box.visible = not hidden
	toolbar.visible = not hidden
	if hidden:
		if maou_bust_holder != null:
			maou_bust_holder.visible = false
	elif _maou_active and maou_bust_holder != null:
		maou_bust_holder.visible = true


func _on_speaker_updated(character) -> void:
	if name_dot == null:
		return
	if character != null and "color" in character:
		name_dot.color = character.color
	else:
		name_dot.color = Color(0.22, 0.56, 0.96)
	_apply_speaker_state(character, "")


func _on_about_to_show_text(info: Dictionary) -> void:
	_apply_speaker_state(info.get("character", null), str(info.get("portrait", "")).strip_edges())


func _on_text_started(info: Dictionary) -> void:
	_apply_speaker_state(info.get("character", null), str(info.get("portrait", "")).strip_edges())


func _on_textbox_visibility_changed(visible: bool) -> void:
	if not visible and maou_bust_holder != null:
		maou_bust_holder.visible = false


func _on_timeline_ended() -> void:
	_maou_active = false
	if maou_bust_holder != null:
		maou_bust_holder.visible = false
	if name_pill != null:
		name_pill.visible = false


## 统一处理当前说话者状态：魔王半身像 / 名字牌 / 文本区边距。
func _apply_speaker_state(character, portrait_expr: String) -> void:
	if maou_bust_holder == null or text_margin == null or name_pill == null:
		return

	var is_maou: bool = character != null and character.get_identifier() == "maou"
	if is_maou:
		_show_maou_bust(portrait_expr)
		name_pill.visible = false
		name_pill.set_deferred("visible", false)
		_set_text_margins(256, 28, 34, 14)
		_maou_active = true
	elif character != null:
		_hide_maou_bust()
		name_pill.visible = true
		_set_text_margins(34, 16, 34, 14)
		_maou_active = false
	else:
		_hide_maou_bust()
		name_pill.visible = false
		_set_text_margins(34, 24, 34, 14)
		_maou_active = false


func _show_maou_bust(expr: String) -> void:
	var gender: String = str(Dialogic.VAR.get_variable("master_gender", "male")).strip_edges().to_lower()
	if gender != "female":
		gender = "male"
	var folder: String = "maou_female" if gender == "female" else "maou_male"

	var e: String = expr.strip_edges()
	if e == "":
		e = "normal"
	var path: String = "res://assets/portraits/%s/%s.png" % [folder, e]
	if not ResourceLoader.exists(path):
		path = "res://assets/portraits/%s/normal.png" % folder

	var tex: Texture2D = load(path) as Texture2D
	if tex == null:
		tex = load("res://assets/portraits/maou_female/normal.png") as Texture2D
	if tex == null:
		return

	var was_visible: bool = maou_bust_holder.visible
	maou_bust_holder.visible = true
	_fit_maou_bust(tex, not was_visible)


func _hide_maou_bust() -> void:
	if maou_bust_holder == null:
		return
	maou_bust_holder.visible = false


## 底部贴齐、保持宽高比：胸口底边落于对话框下沿，头顶/呆毛自然探出上沿被裁切。
func _fit_maou_bust(tex: Texture2D, animate: bool) -> void:
	maou_bust.texture = tex
	var holder_w := MAOU_BUST_W
	var holder_h := MAOU_BUST_H
	var tw := maxf(float(tex.get_width()), 1.0)
	var th := maxf(float(tex.get_height()), 1.0)
	var target_scale := clampf((holder_h - 14.0) / (th * 0.78), 0.74, 1.0)
	var max_w_scale := (holder_w * 1.10) / tw
	var scale_f := minf(target_scale, max_w_scale)
	var disp_w := tw * scale_f
	var disp_h := th * scale_f
	var x := (holder_w - disp_w) * 0.5
	var visible_ratio := 0.78 if tw <= th else 0.88
	var y := maxf(12.0, holder_h - disp_h * visible_ratio)

	maou_bust.set_anchors_preset(Control.PRESET_TOP_LEFT)
	maou_bust.size = Vector2(disp_w, disp_h)

	if animate:
		if _maou_tween != null and _maou_tween.is_valid():
			_maou_tween.kill()
		maou_bust.modulate.a = 0.0
		maou_bust.position = Vector2(x, y + 10.0)
		_maou_tween = create_tween()
		_maou_tween.set_parallel(true)
		_maou_tween.set_trans(Tween.TRANS_SINE)
		_maou_tween.set_ease(Tween.EASE_OUT)
		_maou_tween.tween_property(maou_bust, "modulate:a", 1.0, 0.16)
		_maou_tween.tween_property(maou_bust, "position:y", y, 0.16)
	else:
		maou_bust.modulate = Color.WHITE
		maou_bust.position = Vector2(x, y)


func _set_text_margins(left: int, top: int, right: int, bottom: int) -> void:
	if text_margin == null:
		return
	text_margin.add_theme_constant_override("margin_left", left)
	text_margin.add_theme_constant_override("margin_right", right)
	text_margin.add_theme_constant_override("margin_top", top)
	text_margin.add_theme_constant_override("margin_bottom", bottom)


func _refresh_auto_button() -> void:
	if _auto_button == null:
		return
	var on: bool = Dialogic.Inputs.auto_advance.enabled_forced
	_auto_button.text = "自动 ★" if on else "自动"
	_auto_button.add_theme_color_override("font_color", UITheme.CYAN if on else UITheme.TEXT)


func _process(_delta: float) -> void:
	if auto_advance_bar == null:
		return
	var p: float = Dialogic.Inputs.auto_advance.get_progress()
	auto_advance_bar.visible = p >= 0.0
	if p >= 0.0:
		auto_advance_bar.value = p
#endregion


#region 样式与工具
func _frosted_card() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.99, 0.995, 1.0, 0.90)
	s.border_color = Color(0.24, 0.56, 0.96, 0.25)
	s.set_border_width_all(2)
	s.set_corner_radius_all(18)
	s.shadow_size = 12
	s.shadow_color = Color(0.12, 0.28, 0.52, 0.10)
	s.shadow_offset = Vector2(0, 4)
	s.content_margin_left = 0
	s.content_margin_right = 0
	s.content_margin_top = 0
	s.content_margin_bottom = 0
	return s


func _name_pill_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1.0, 1.0, 1.0, 0.96)
	s.border_color = Color(0.95, 0.72, 0.22, 0.75)
	s.set_border_width_all(1)
	s.set_corner_radius_all(999)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	return s


func _bar_box(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(0)
	s.set_corner_radius_all(radius)
	return s


## 生成 24x24 的星辉金 / 晴蓝四角菱星，柔光边缘完全透明，无任何黑边。
func _make_next_indicator_texture() -> ImageTexture:
	var size := 24
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size * 0.5 - 0.5, size * 0.5 - 0.5)
	var gold := Color(1.0, 0.84, 0.42)
	var gold_light := Color(1.0, 0.98, 0.86)
	var cyan := Color(0.48, 0.88, 1.0)
	for y in size:
		for x in size:
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var d := p.distance_to(c)
			var falloff := clampf(1.0 - d / (size * 0.5), 0.0, 1.0)
			var glow_a := pow(falloff, 2.4) * 0.55
			var diamond := absf(p.x - c.x) + absf(p.y - c.y)
			var core_a := clampf(1.0 - diamond / 7.2, 0.0, 1.0)
			core_a *= core_a
			var edge_a := clampf(1.0 - diamond / 9.5, 0.0, 1.0)
			var col := gold.lerp(cyan, edge_a * 0.30)
			col = col.lerp(gold_light, core_a * 0.88)
			col.a = maxf(glow_a, core_a)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _place_bottom_center(node: Control, w: float, h: float, bottom: float) -> void:
	node.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	node.anchor_left = 0.5
	node.anchor_right = 0.5
	node.anchor_top = 1.0
	node.anchor_bottom = 1.0
	node.grow_horizontal = Control.GROW_DIRECTION_BOTH
	node.grow_vertical = Control.GROW_DIRECTION_BEGIN
	node.offset_left = -w * 0.5
	node.offset_right = w * 0.5
	node.offset_top = -h - bottom
	node.offset_bottom = -bottom


func _toolbar_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(58, 30)
	b.add_theme_font_override("font", _ui_font)
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", UITheme.TEXT)
	b.add_theme_color_override("font_hover_color", UITheme.CYAN)
	b.add_theme_color_override("font_pressed_color", Color("#1450B0"))
	b.add_theme_stylebox_override("normal", _btn_box(Color(1, 1, 1, 0.85), Color(0.22, 0.56, 0.96, 0.25)))
	b.add_theme_stylebox_override("hover", _btn_box(Color(0.93, 0.97, 1.0, 0.95), Color(0.22, 0.56, 0.96, 0.6)))
	b.add_theme_stylebox_override("pressed", _btn_box(Color(0.85, 0.93, 1.0, 0.95), Color(0.22, 0.56, 0.96, 0.8)))
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	return b


func _btn_box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(9)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	return s
#endregion
