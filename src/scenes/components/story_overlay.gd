extends Control

var c: GameController
var steps: Array[Dictionary] = []
var cursor: int = 0
var banner: String = ""
var on_done: Callable
var title_text: String = ""
var completed: bool = false
var body_label: RichTextLabel
var speaker_label: Label
var progress_label: Label
var next_button: Button

func setup(ctrl: GameController) -> void: c = ctrl; _build()

func _master_name() -> String:
	if c != null:
		if c.run != null and str(c.run.master_name) != "": return str(c.run.master_name)
		if str(c.pending_master_name) != "": return str(c.pending_master_name)
	return "魔王"

func play_lines(title: String, lines: Array[String], banner_text: String = "") -> void:
	var mn := _master_name(); var ctx := {"master_name": mn, "partner_name": c.current_partner_name() if c != null else "菈露"}
	steps.clear()
	for l in lines:
		var t := c.story.format_text(l, ctx) if c != null and c.story != null else str(l)
		if mn != "" and mn != "魔王": t = t.replace("魔王", mn)
		steps.append({"type": "LINE", "speaker": "", "text": t, "raw": l})
	cursor = 0; banner = banner_text; title_text = title; _build()

func _build() -> void:
	UI.clear(self); set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP
	StellaBackdrop.attach(self, "title")
	var bg := ColorRect.new(); bg.color = Color(0.10, 0.20, 0.36, 0.46); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); bg.mouse_filter = Control.MOUSE_FILTER_STOP; add_child(bg)
	var m := MarginContainer.new(); m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 40); m.add_theme_constant_override("margin_right", 40)
	m.add_theme_constant_override("margin_top", 24); m.add_theme_constant_override("margin_bottom", 24); add_child(m)
	var v := UI.vbox(m, 8); v.alignment = BoxContainer.ALIGNMENT_END
	if banner != "":
		var br := UI.hbox(v, 6)
		br.add_child(UIIcons.make_pill(banner, "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD, Color(UITheme.GOLD, 0.32))); UI.spacer(br)
	var card := UI.panel(v, "CardPanel", false, false, Vector2(0, 292))
	var cv := UI.vbox(card, 8); var top := UI.hbox(cv, 8)
	top.add_child(UIIcons.make_section_header("星塔旅人 · 星光物语", "star-four-points", UITheme.GOLD, 15)); UI.spacer(top)
	var is_gen := title_text == "" or title_text.contains("SCENE") or title_text.contains("GENERIC")
	UI.lbl(top, "星塔物语" if is_gen else title_text, 13, UITheme.MUTED, false).size_flags_horizontal = Control.SIZE_SHRINK_END
	progress_label = UI.lbl(top, "", 12, UITheme.CYAN, false)
	var sr := UI.hbox(cv, 6)
	var sp := UI.panel(sr, ""); sp.add_theme_stylebox_override("panel", UI.box(UITheme.AZURE_SOFT, Color(UITheme.GOLD, 0.35), 999, 12, 5))
	var sh := UI.hbox(sp, 6); sh.add_child(UIIcons.make_icon("account", 15, UITheme.GOLD))
	speaker_label = UI.lbl(sh, "旁白", 14, UITheme.GOLD, false); UI.spacer(sr)
	body_label = RichTextLabel.new(); body_label.name = "Body"; body_label.bbcode_enabled = true
	body_label.add_theme_color_override("default_color", UITheme.TEXT)
	for fk in ["normal_font_size", "bold_font_size", "italics_font_size"]: body_label.add_theme_font_size_override(fk, 18)
	body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL; body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_label.custom_minimum_size = Vector2(0, 140); body_label.scroll_following = true; body_label.mouse_filter = Control.MOUSE_FILTER_STOP
	body_label.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: advance()
	)
	cv.add_child(body_label)
	var row := UI.hbox(cv, 10, BoxContainer.ALIGNMENT_END)
	next_button = UI.btn(row, "下一句", advance, "AccentButton", Vector2(140, 40))
	UI.btn(row, "跳过", skip_all, "SecondaryButton", Vector2(120, 40)).set_meta("sfx_key", "cancel")
	_refresh(); UIMotion.pop_modal(card); UISfx.play("open")

func _refresh() -> void:
	if body_label == null: return
	if cursor >= 0 and cursor < steps.size():
		var st := steps[cursor]
		body_label.text = str(st.get("text", ""))
		var spk := str(st.get("speaker", ""))
		var is_gen := title_text == "" or title_text.contains("SCENE") or title_text.contains("GENERIC")
		if speaker_label: speaker_label.text = spk if spk != "" else ("旁白" if is_gen else title_text)
		if progress_label: progress_label.text = "%d / %d" % [cursor + 1, steps.size()]
		if next_button: next_button.text = "下一句"
	else:
		body_label.text = ""; if progress_label: progress_label.text = ""

func advance() -> void:
	cursor += 1
	if cursor >= steps.size(): _finish(); return
	_refresh()

func skip_all() -> void: _finish()
func _finish() -> void:
	visible = false; completed = true
	if on_done.is_valid(): on_done.call()
	queue_free()

func _unhandled_input(ev: InputEvent) -> void:
	if visible and (ev.is_action_pressed("ui_accept") or ev.is_action_pressed("ui_cancel")):
		advance(); get_viewport().set_input_as_handled()
