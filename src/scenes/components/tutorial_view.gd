extends Control
var c: GameController
var chapters: Array = []
var selected: int = 0
var frame: ModalFrame
func setup(ctrl: GameController) -> void:
	c=ctrl; chapters=c.data.load_table("tutorial").get("chapters",[])
	frame=load("res://src/scenes/components/modal_frame.tscn").instantiate(); add_child(frame); frame.setup(c,"游戏教程 ｜ 7 章",Vector2(1080,620))
	frame.closed.connect(func(): queue_free())
	_build()
func select_chapter(i:int) -> void: selected=i; _build()
func _build() -> void:
	for x in frame.body.get_children(): frame.body.remove_child(x); x.queue_free()
	var h:=HBoxContainer.new(); frame.body.add_child(h)
	var left:=VBoxContainer.new(); left.custom_minimum_size=Vector2(300,0); h.add_child(left)
	for i in range(chapters.size()):
		var b:=Button.new(); b.text=str(chapters[i].title); b.custom_minimum_size=Vector2(280,38); b.theme_type_variation="PrimaryButton" if i==selected else "SecondaryButton"; b.pressed.connect(func(): select_chapter(i)); left.add_child(b)
	var body:=RichTextLabel.new(); body.size_flags_horizontal=Control.SIZE_EXPAND_FILL; body.size_flags_vertical=Control.SIZE_EXPAND_FILL; body.add_theme_font_size_override("normal_font_size",19); h.add_child(body)
	if selected < chapters.size():
		var txt:=""; for l in chapters[selected].get("lines",[]): txt += str(l)+"\n\n"
		body.text=txt
