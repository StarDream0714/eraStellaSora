extends Control

static var _imp_box: StyleBoxFlat = null

var c: GameController
var chapters: Array = []
var selected: int = 0
var frame: ModalFrame

func setup(ctrl: GameController) -> void:
	c = ctrl; chapters = c.data.load_table("tutorial").get("chapters", []) as Array
	frame = (load("res://src/scenes/components/modal_frame.tscn") as PackedScene).instantiate() as ModalFrame
	add_child(frame); frame.setup(c, "星塔冒险教程 ｜ %d 章" % chapters.size(), Vector2(1080, 620), false)
	frame.closed.connect(queue_free); _build()

func select_chapter(i: int) -> void:
	selected = clampi(i, 0, maxi(0, chapters.size() - 1)); _build()

static func _important_style() -> StyleBoxFlat:
	if _imp_box == null:
		_imp_box = StyleBoxFlat.new(); _imp_box.bg_color = Color("#FFF6DF"); _imp_box.border_color = Color("#E6A23C")
		_imp_box.border_width_left = 4; _imp_box.border_width_top = 1; _imp_box.border_width_right = 1; _imp_box.border_width_bottom = 1
		_imp_box.set_corner_radius_all(10); _imp_box.content_margin_left = 12; _imp_box.content_margin_right = 12
		_imp_box.content_margin_top = 10; _imp_box.content_margin_bottom = 10
	return _imp_box

func _build() -> void:
	UI.clear(frame.body)
	if selected < 0 or selected >= chapters.size(): selected = 0
	var h := UI.hbox(frame.body, 12, BoxContainer.ALIGNMENT_BEGIN, true, true)
	var lv := UI.vbox(UI.panel(h, "SubPanel", false, true, Vector2(310, 0), true), 6)
	lv.add_child(UIIcons.make_section_header("章节目录", "format-list-bulleted", UITheme.GOLD, 17))
	var list := UI.scroll_vbox(lv, 4)[1] as VBoxContainer
	for i in range(chapters.size()):
		var idx := i
		var b := UI.btn(list, str((chapters[idx] as Dictionary).get("title", "第%d章" % (idx + 1))), func() -> void: select_chapter(idx), "PrimaryButton" if idx == selected else "SecondaryButton", Vector2(280, 40), true)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var rv := UI.vbox(UI.panel(h, "SubPanel", true, true, Vector2.ZERO, true), 8)
	var rh := UI.hbox(rv, 8)
	rh.add_child(UIIcons.make_section_header("星塔冒险教程", "help-circle-outline", UITheme.GOLD, 20)); UI.spacer(rh)
	rh.add_child(UIIcons.make_pill("第 %d / %d 章" % [selected + 1, chapters.size()], "book-open-variant", UITheme.AZURE_SOFT, UITheme.CYAN))
	if selected < chapters.size():
		var ch := chapters[selected] as Dictionary; var title := str(ch.get("title", ""))
		UI.lbl(rv, title, 18, UITheme.GOLD)
		var tips := UI.scroll_vbox(rv, 6)[1] as VBoxContainer
		var imp := {}
		for ri in (ch.get("important_indices", []) as Array): imp[int(ri)] = true
		var lines: Array = ch.get("lines", []) as Array
		for i in range(lines.size()):
			var txt := str(lines[i])
			if txt == title: continue
			var is_imp := imp.has(i)
			var blk := UI.panel(tips, "" if is_imp else "SubPanel", true)
			if is_imp: blk.name = "ImportantTipBlock_%d" % i; blk.add_theme_stylebox_override("panel", _important_style())
			var bh := UI.hbox(blk, 8)
			bh.add_child(UIIcons.make_icon("star-circle" if is_imp else "star-four-points", 18 if is_imp else 17, UITheme.GOLD if is_imp else UITheme.GOLD_BRIGHT))
			UI.lbl(bh, txt.replace("%", "％"), 17, Color("#2D1D06") if is_imp else UITheme.TEXT, true, true)
		UIMotion.stagger_children(tips, 0.03)
