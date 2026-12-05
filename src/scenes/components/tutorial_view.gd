extends Control

var c: GameController
var chapters: Array = []
var selected: int = 0
var frame: ModalFrame

func setup(ctrl: GameController) -> void:
	c = ctrl
	chapters = c.data.load_table("tutorial").get("chapters", [])
	frame = load("res://src/scenes/components/modal_frame.tscn").instantiate()
	add_child(frame)
	frame.setup(c, "星塔冒险教程 ｜ %d 章" % chapters.size(), Vector2(1080, 620), false)
	frame.closed.connect(func() -> void: queue_free())
	_build()
	UIMotion.pop_modal(frame.card)
	UISfx.play("open")

func select_chapter(i: int) -> void:
	selected = clampi(i, 0, maxi(0, chapters.size() - 1))
	_build()

func _clear_children(node: Node) -> void:
	for x in node.get_children():
		node.remove_child(x)
		x.queue_free()

func _build() -> void:
	_clear_children(frame.body)
	if selected < 0 or selected >= chapters.size():
		selected = 0
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.body.add_child(h)

	# ── Chapter directory ──────────────────────────────────────
	var left := PanelContainer.new()
	left.theme_type_variation = "SubPanel"
	left.custom_minimum_size = Vector2(310, 0)
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.clip_contents = true
	h.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	left.add_child(lv)
	lv.add_child(UIIcons.make_section_header("章节目录", "format-list-bulleted", UITheme.GOLD, 17))
	var list_scroll := ScrollContainer.new()
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(list_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	list_scroll.add_child(list)
	for i in range(chapters.size()):
		var idx: int = int(i)
		var b := Button.new()
		b.text = str(chapters[idx].get("title", "第%d章" % (idx + 1)))
		b.custom_minimum_size = Vector2(280, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.theme_type_variation = "PrimaryButton" if idx == selected else "SecondaryButton"
		b.pressed.connect(func() -> void: select_chapter(idx))
		list.add_child(b)

	# ── Tip blocks ─────────────────────────────────────────────
	var right := PanelContainer.new()
	right.theme_type_variation = "SubPanel"
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.clip_contents = true
	h.add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right.add_child(rv)
	var rhead := HBoxContainer.new()
	rhead.add_theme_constant_override("separation", 8)
	rv.add_child(rhead)
	rhead.add_child(UIIcons.make_section_header("星塔冒险教程", "help-circle-outline", UITheme.GOLD, 20))
	var rspacer := Control.new()
	rspacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rhead.add_child(rspacer)
	rhead.add_child(UIIcons.make_pill("第 %d / %d 章" % [selected + 1, chapters.size()], "book-open-variant", UITheme.AZURE_SOFT, UITheme.CYAN))
	if selected < chapters.size():
		var ch: Dictionary = chapters[selected]
		var chapter_title := Label.new()
		chapter_title.text = str(ch.get("title", ""))
		chapter_title.add_theme_font_size_override("font_size", 18)
		chapter_title.add_theme_color_override("font_color", UITheme.GOLD)
		chapter_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rv.add_child(chapter_title)
		var tip_scroll := ScrollContainer.new()
		tip_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		tip_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tip_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rv.add_child(tip_scroll)
		var tips := VBoxContainer.new()
		tips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tips.add_theme_constant_override("separation", 6)
		tip_scroll.add_child(tips)
		var lines: Array = ch.get("lines", [])
		var important_set: Dictionary = {}
		for raw_idx in ch.get("important_indices", []):
			important_set[int(raw_idx)] = true
		for i in range(lines.size()):
			var text := str(lines[i])
			if text == str(ch.get("title", "")):
				continue
			var is_important: bool = important_set.has(i)
			var block := PanelContainer.new()
			block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if is_important:
				block.name = "ImportantTipBlock_%d" % i
				var hi := StyleBoxFlat.new()
				hi.bg_color = Color("#FFF6DF")
				hi.border_color = Color("#E6A23C")
				hi.border_width_left = 4
				hi.border_width_top = 1
				hi.border_width_right = 1
				hi.border_width_bottom = 1
				hi.set_corner_radius_all(10)
				hi.content_margin_left = 12
				hi.content_margin_right = 12
				hi.content_margin_top = 10
				hi.content_margin_bottom = 10
				block.add_theme_stylebox_override("panel", hi)
			else:
				block.theme_type_variation = "SubPanel"
			tips.add_child(block)
			var bh := HBoxContainer.new()
			bh.add_theme_constant_override("separation", 8)
			block.add_child(bh)
			bh.add_child(UIIcons.make_icon("star-circle" if is_important else "star-four-points", 18 if is_important else 17, UITheme.GOLD if is_important else UITheme.GOLD_BRIGHT))
			var lbl := Label.new()
			lbl.text = text.replace("%", "％")
			lbl.add_theme_font_size_override("font_size", 17)
			lbl.add_theme_color_override("font_color", Color("#2D1D06") if is_important else UITheme.TEXT)
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bh.add_child(lbl)
		UIMotion.stagger_children(tips, 0.03)
