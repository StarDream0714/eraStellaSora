@tool
extends "res://addons/dialogic/Resources/dialogic_layout_layer.gd"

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

static var _star_tex: ImageTexture = null
static var _click_sfx: AudioStream = null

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
var _last_state_key := ""

func _ready() -> void:
	if Engine.is_editor_hint(): return
	_ui_font = UITheme.font()
	_build()
	set_process(Dialogic.Inputs.auto_advance.enabled_forced)

func _build() -> void:
	text_box = PanelContainer.new(); text_box.name = "TextBox"
	text_box.add_theme_stylebox_override("panel", UI.box(Color(0.99, 0.995, 1.0, 0.90), Color(0.24, 0.56, 0.96, 0.25), 18, 0, 0, 2, 12, Color(0.12, 0.28, 0.52, 0.10), 4))
	add_child(text_box)
	text_box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	text_box.anchor_left = 0.5; text_box.anchor_right = 0.5; text_box.anchor_top = 1.0; text_box.anchor_bottom = 1.0
	text_box.grow_horizontal = Control.GROW_DIRECTION_BOTH; text_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	text_box.offset_left = -TEXT_BOX_W * 0.5; text_box.offset_right = TEXT_BOX_W * 0.5
	text_box.offset_top = -TEXT_BOX_H - TEXT_BOX_BOTTOM; text_box.offset_bottom = -TEXT_BOX_BOTTOM

	text_margin = MarginContainer.new(); text_margin.name = "TextMargin"; _set_margins(34, 18, 34, 14); text_box.add_child(text_margin)
	var v := UI.vbox(text_margin, 8)
	var nr := UI.hbox(v, 6)
	name_pill = PanelContainer.new(); name_pill.name = "NamePill"
	name_pill.add_theme_stylebox_override("panel", UI.box(Color(1.0, 1.0, 1.0, 0.96), Color(0.95, 0.72, 0.22, 0.75), 999, 14, 5)); nr.add_child(name_pill)
	var nh := UI.hbox(name_pill, 7)
	name_dot = ColorRect.new(); name_dot.custom_minimum_size = Vector2(8, 8); name_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER; name_dot.color = Color(0.22, 0.56, 0.96); nh.add_child(name_dot)
	var nl: Label = NameLabelScript.new(); nl.name = "DialogicNode_NameLabel"
	nl.add_theme_font_override("font", _ui_font); nl.add_theme_font_size_override("font_size", 18); nl.add_theme_color_override("font_color", UITheme.TEXT)
	nl.hide_when_empty = true; nl.name_label_root = name_pill; nl.use_character_color = true; nh.add_child(nl)

	dialog_text = DialogTextScript.new(); dialog_text.name = "DialogicNode_DialogText"; dialog_text.bbcode_enabled = true
	dialog_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL; dialog_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for fk in ["normal_font", "bold_font", "italics_font", "bold_italics_font"]: dialog_text.add_theme_font_override(fk, _ui_font)
	for sk in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size"]: dialog_text.add_theme_font_size_override(sk, 20)
	dialog_text.add_theme_color_override("default_color", UITheme.TEXT); dialog_text.add_theme_constant_override("line_separation", 6)
	dialog_text.textbox_root = text_box; dialog_text.start_hidden = true; dialog_text.auto_visibility = true; v.add_child(dialog_text)

	var ts: AudioStreamPlayer = TypeSoundScript.new(); ts.name = "DialogicNode_TypeSounds"
	if _click_sfx == null: _click_sfx = load("res://assets/audio/sfx/ui_click.wav") as AudioStream
	var snds: Array[AudioStream] = [_click_sfx]; ts.sounds = snds; ts.base_volume = -20.0; ts.base_pitch = 1.0
	ts.pitch_variance = 0.08; ts.play_every_character = 3; ts.ignore_characters = " ，。！？…「」”~—"; dialog_text.add_child(ts)

	var ft := UI.hbox(v, 8, BoxContainer.ALIGNMENT_END); ft.name = "Footer"
	auto_advance_bar = ProgressBar.new(); auto_advance_bar.name = "AutoAdvanceBar"; auto_advance_bar.custom_minimum_size = Vector2(0, 4)
	auto_advance_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL; auto_advance_bar.size_flags_vertical = Control.SIZE_SHRINK_END
	auto_advance_bar.max_value = 1.0; auto_advance_bar.show_percentage = false; auto_advance_bar.modulate = Color(0.22, 0.56, 0.96, 0.8)
	auto_advance_bar.add_theme_stylebox_override("background", UI.box(Color(0.85, 0.92, 1.0, 0.5), Color.TRANSPARENT, 2, 0, 0, 0))
	auto_advance_bar.add_theme_stylebox_override("fill", UI.box(UITheme.GOLD_BRIGHT, Color.TRANSPARENT, 2, 0, 0, 0))
	auto_advance_bar.visible = false; ft.add_child(auto_advance_bar)
	UI.spacer(ft).name = "FooterSpring"
	next_indicator = NextIndicatorScript.new(); next_indicator.name = "DialogicNode_NextIndicator"; next_indicator.enabled = true; next_indicator.animation = 0
	next_indicator.texture = _star_indicator_tex(); next_indicator.texture_size = Vector2(22, 22); next_indicator.indicator_offset = Vector2(3, 3)
	next_indicator.self_modulate = Color.WHITE; next_indicator.custom_minimum_size = Vector2(28, 28); next_indicator.size_flags_horizontal = Control.SIZE_SHRINK_END; ft.add_child(next_indicator)

	maou_bust_holder = Control.new(); maou_bust_holder.name = "MaouBustHolder"; maou_bust_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	maou_bust_holder.clip_contents = true; maou_bust_holder.visible = false; add_child(maou_bust_holder)
	maou_bust_holder.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	maou_bust_holder.anchor_left = 0.5; maou_bust_holder.anchor_right = 0.5; maou_bust_holder.anchor_top = 1.0; maou_bust_holder.anchor_bottom = 1.0
	maou_bust_holder.grow_horizontal = Control.GROW_DIRECTION_BOTH; maou_bust_holder.grow_vertical = Control.GROW_DIRECTION_BEGIN
	maou_bust_holder.offset_left = text_box.offset_left - 22.0; maou_bust_holder.offset_right = text_box.offset_left - 22.0 + MAOU_BUST_W
	maou_bust_holder.offset_top = text_box.offset_top - MAOU_BUST_OVERHANG; maou_bust_holder.offset_bottom = text_box.offset_bottom - 2.0
	maou_bust = TextureRect.new(); maou_bust.name = "MaouBust"; maou_bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	maou_bust.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; maou_bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	maou_bust.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); maou_bust_holder.add_child(maou_bust)

	toolbar = UI.hbox(self, 6, BoxContainer.ALIGNMENT_END); toolbar.name = "Toolbar"; toolbar.mouse_filter = Control.MOUSE_FILTER_STOP
	toolbar.set_anchors_preset(Control.PRESET_TOP_RIGHT); toolbar.offset_left = -360.0; toolbar.offset_top = 16.0; toolbar.offset_right = -18.0; toolbar.offset_bottom = 48.0
	_auto_button = _tb_btn("自动", _on_auto)
	_tb_btn("回看", func() -> void: Dialogic.History.open_requested.emit())
	_hide_button = _tb_btn("隐藏", func() -> void: _set_hud_hidden(true))
	_tb_btn("跳过", func() -> void: DialogicStoryBridge.skip_current_timeline())

	Dialogic.Text.about_to_show_text.connect(_on_text_info)
	Dialogic.Text.speaker_updated.connect(_on_speaker_updated)
	Dialogic.Text.text_started.connect(_on_text_info)
	Dialogic.Text.textbox_visibility_changed.connect(_on_vis_changed)
	Dialogic.timeline_ended.connect(_on_timeline_ended)
	Dialogic.Inputs.dialogic_action.connect(func() -> void:
		if hud_hidden: _set_hud_hidden(false)
	)

func _tb_btn(text: String, cb: Callable) -> Button:
	var b := UI.btn(toolbar, text, cb, "", Vector2(58, 30))
	b.add_theme_font_override("font", _ui_font); b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", UITheme.TEXT); b.add_theme_color_override("font_hover_color", UITheme.CYAN); b.add_theme_color_override("font_pressed_color", Color("#1450B0"))
	b.add_theme_stylebox_override("normal", UI.box(Color(1, 1, 1, 0.85), Color(0.22, 0.56, 0.96, 0.25), 9, 8, 5))
	b.add_theme_stylebox_override("hover", UI.box(Color(0.93, 0.97, 1.0, 0.95), Color(0.22, 0.56, 0.96, 0.6), 9, 8, 5))
	b.add_theme_stylebox_override("pressed", UI.box(Color(0.85, 0.93, 1.0, 0.95), Color(0.22, 0.56, 0.96, 0.8), 9, 8, 5))
	b.mouse_filter = Control.MOUSE_FILTER_STOP; return b

func _on_auto() -> void:
	var on := not Dialogic.Inputs.auto_advance.enabled_forced
	Dialogic.Inputs.auto_advance.enabled_forced = on
	set_process(on)
	if not on and auto_advance_bar != null: auto_advance_bar.visible = false
	if _auto_button != null: _auto_button.text = "自动 ★" if on else "自动"; _auto_button.add_theme_color_override("font_color", UITheme.CYAN if on else UITheme.TEXT)

func _set_hud_hidden(hidden: bool) -> void:
	hud_hidden = hidden; text_box.visible = not hidden; toolbar.visible = not hidden
	if maou_bust_holder != null: maou_bust_holder.visible = (not hidden) and _maou_active

func _on_speaker_updated(character) -> void:
	if name_dot == null: return
	name_dot.color = character.color if character != null and "color" in character else Color(0.22, 0.56, 0.96)
	_apply_speaker_state(character, "")

func _on_text_info(info: Dictionary) -> void:
	_apply_speaker_state(info.get("character", null), str(info.get("portrait", "")).strip_edges())

func _on_vis_changed(vis: bool) -> void:
	if not vis and maou_bust_holder != null: maou_bust_holder.visible = false; _last_state_key = ""

func _on_timeline_ended() -> void:
	_maou_active = false; _last_state_key = ""
	if maou_bust_holder != null: maou_bust_holder.visible = false
	if name_pill != null: name_pill.visible = false

func _apply_speaker_state(character, expr: String) -> void:
	if maou_bust_holder == null or text_margin == null or name_pill == null: return
	var cid := str(character.get_identifier()) if character != null else ""
	var gender := str(Dialogic.VAR.get_variable("master_gender", "male")).strip_edges().to_lower()
	if gender != "female": gender = "male"
	var key := "%s|%s|%s|%d" % [cid, gender, expr, int(maou_bust_holder.visible)]
	if key == _last_state_key and cid != "maou": return
	if cid == "maou":
		var e := expr if expr != "" else "normal"
		var mkey := "maou|%s|%s|1" % [gender, e]
		if mkey == _last_state_key and maou_bust_holder.visible and not name_pill.visible: return
		_last_state_key = mkey; _show_maou_bust(gender, e)
		name_pill.visible = false; name_pill.set_deferred("visible", false)
		_set_margins(256, 28, 34, 14); _maou_active = true
	elif character != null:
		_last_state_key = key; maou_bust_holder.visible = false; name_pill.visible = true
		_set_margins(34, 16, 34, 14); _maou_active = false
	else:
		_last_state_key = key; maou_bust_holder.visible = false; name_pill.visible = false
		_set_margins(34, 24, 34, 14); _maou_active = false

func _show_maou_bust(gender: String, expr: String) -> void:
	var folder := "maou_female" if gender == "female" else "maou_male"
	var path := "res://assets/portraits/%s/%s.png" % [folder, expr]
	if not ResourceLoader.exists(path): path = "res://assets/portraits/%s/normal.png" % folder
	var tex := UIIcons.load_tex(path)
	if tex == null: tex = UIIcons.load_tex("res://assets/portraits/maou_female/normal.png")
	if tex == null: return
	var was_vis := maou_bust_holder.visible; maou_bust_holder.visible = true; maou_bust.texture = tex
	var tw := maxf(float(tex.get_width()), 1.0); var th := maxf(float(tex.get_height()), 1.0)
	var sf := minf(clampf((MAOU_BUST_H - 14.0) / (th * 0.78), 0.74, 1.0), (MAOU_BUST_W * 1.10) / tw)
	var dw := tw * sf; var dh := th * sf; var x := (MAOU_BUST_W - dw) * 0.5
	var y := maxf(12.0, MAOU_BUST_H - dh * (0.78 if tw <= th else 0.88))
	maou_bust.grow_horizontal = Control.GROW_DIRECTION_END; maou_bust.grow_vertical = Control.GROW_DIRECTION_END
	maou_bust.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT); maou_bust.size = Vector2(dw, dh)
	if not was_vis and DisplayServer.get_name() != "headless":
		if _maou_tween != null and _maou_tween.is_valid(): _maou_tween.kill()
		maou_bust.modulate.a = 0.0; maou_bust.position = Vector2(x, y + 10.0)
		_maou_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_maou_tween.tween_property(maou_bust, "modulate:a", 1.0, 0.16); _maou_tween.tween_property(maou_bust, "position:y", y, 0.16)
	else: maou_bust.modulate = Color.WHITE; maou_bust.position = Vector2(x, y)

func _set_margins(l: int, t: int, r: int, b: int) -> void:
	text_margin.add_theme_constant_override("margin_left", l); text_margin.add_theme_constant_override("margin_right", r)
	text_margin.add_theme_constant_override("margin_top", t); text_margin.add_theme_constant_override("margin_bottom", b)

func _process(_delta: float) -> void:
	if auto_advance_bar == null: return
	var p: float = Dialogic.Inputs.auto_advance.get_progress()
	auto_advance_bar.visible = p >= 0.0
	if p >= 0.0: auto_advance_bar.value = p

static func _star_indicator_tex() -> ImageTexture:
	if _star_tex != null: return _star_tex
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8); var c := Vector2(11.5, 11.5)
	var gold := Color(1.0, 0.84, 0.42); var gl := Color(1.0, 0.98, 0.86); var cy := Color(0.48, 0.88, 1.0)
	for y in 24:
		for x in 24:
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var ga := pow(clampf(1.0 - p.distance_to(c) / 12.0, 0.0, 1.0), 2.4) * 0.55
			var dm := absf(p.x - c.x) + absf(p.y - c.y)
			var ca := clampf(1.0 - dm / 7.2, 0.0, 1.0); ca *= ca
			var col := gold.lerp(cy, clampf(1.0 - dm / 9.5, 0.0, 1.0) * 0.30).lerp(gl, ca * 0.88)
			col.a = maxf(ga, ca); img.set_pixel(x, y, col)
	_star_tex = ImageTexture.create_from_image(img); return _star_tex
