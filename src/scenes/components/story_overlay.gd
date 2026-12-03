extends Control
var c: GameController
var steps: Array[Dictionary] = []
var cursor: int = 0
var banner: String = ""
var on_done: Callable
var title_text: String = ""
var completed: bool = false
var body_label: RichTextLabel
func setup(ctrl: GameController) -> void:
	c=ctrl; _build()
func play_function(fn:String,ctx:Dictionary={},banner_text:String="") -> bool:
	var s=c.story.play_all(fn,ctx)
	if s.is_empty(): return false
	steps=s; cursor=0; banner=banner_text; title_text=fn; _build(); return true
func play_lines(title:String,lines:Array[String],banner_text:String="") -> void:
	steps.clear()
	for l in lines: steps.append({"type":"LINE","speaker":"","text":c.story.format_text(l,{}),"raw":l})
	cursor=0; banner=banner_text; title_text=title; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter=Control.MOUSE_FILTER_STOP
	var bg:=ColorRect.new(); bg.color=Color(0,0,0,0.78); bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.mouse_filter=Control.MOUSE_FILTER_STOP; add_child(bg)
	var center:=CenterContainer.new(); center.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(center)
	var p:=PanelContainer.new(); p.theme_type_variation="CardPanel"; p.custom_minimum_size=Vector2(960,300); p.clip_contents=true; center.add_child(p)
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",8); p.add_child(v)
	var t:=Label.new(); t.text=title_text; t.add_theme_font_size_override("font_size",24); t.add_theme_color_override("font_color",UITheme.GOLD); v.add_child(t)
	var body:=RichTextLabel.new(); body_label=body; body.name="Body"; body.bbcode_enabled=true; body.add_theme_color_override("default_color",UITheme.TEXT); body.size_flags_vertical=Control.SIZE_EXPAND_FILL; body.scroll_following=true; body.fit_content=false; body.mouse_filter=Control.MOUSE_FILTER_STOP; body.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT: advance()); v.add_child(body)
	var bl:=Label.new(); bl.name="Banner"; bl.text=banner; bl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; bl.add_theme_color_override("font_color",UITheme.YELLOW); v.add_child(bl)
	var row:=HBoxContainer.new(); row.alignment=BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation",10); v.add_child(row)
	var next:=Button.new(); next.text="继续"; next.custom_minimum_size=Vector2(140,40); next.theme_type_variation="PrimaryButton"; next.pressed.connect(func(): advance()); row.add_child(next)
	var skip:=Button.new(); skip.text="跳过剧情"; skip.custom_minimum_size=Vector2(140,40); skip.theme_type_variation="SecondaryButton"; skip.pressed.connect(func(): skip_all()); row.add_child(skip)
	_refresh()
func _refresh() -> void:
	if body_label != null and cursor < steps.size(): body_label.text=str(steps[cursor].get("text",""))
func advance() -> void:
	cursor += 1
	if cursor >= steps.size(): _finish(); return
	_refresh()
func skip_all() -> void: _finish()
func _finish() -> void:
	visible=false; completed=true
	if on_done.is_valid(): on_done.call()
	queue_free()
func _unhandled_input(event: InputEvent) -> void:
	if not visible: return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		advance(); get_viewport().set_input_as_handled()
