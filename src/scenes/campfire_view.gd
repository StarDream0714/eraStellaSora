extends Control
var c: GameController
func setup(ctrl: GameController) -> void:
	c=ctrl; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	StellaBackdrop.attach(self, "campfire")
	var m:=MarginContainer.new(); m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left",24); m.add_theme_constant_override("margin_right",24)
	m.add_theme_constant_override("margin_top",14); m.add_theme_constant_override("margin_bottom",12); add_child(m)
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",12); m.add_child(v)
	var head:=PanelContainer.new(); head.theme_type_variation="CardPanel"; v.add_child(head)
	var hh:=HBoxContainer.new(); hh.add_theme_constant_override("separation",10); head.add_child(hh)
	hh.add_child(UIIcons.make_section_header("营火休整", "fire", UITheme.GOLD, 28))
	hh.add_child(UIIcons.make_pill("%dF · 星塔营地" % c.run.current_floor, "star-four-points", UITheme.AZURE_SOFT, UITheme.CYAN))
	var head_spacer:=Control.new(); head_spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL; hh.add_child(head_spacer)
	hh.add_child(UIIcons.make_pill("%s HP %d/%d" % [c.current_partner_name(), c.run.hp,c.run.max_hp], "heart", UITheme.RED_SOFT, UITheme.RED))
	hh.add_child(UIIcons.make_pill("好感 %d" % c.run.favor, "account-heart", UITheme.GOLD_SOFT, UITheme.GOLD))
	var subtitle:=Label.new(); subtitle.text="火光把星塔的寒气挡在营地之外。选择今晚的休整方式，为下一段旅程积攒力量。"; subtitle.add_theme_font_size_override("font_size",14); subtitle.add_theme_color_override("font_color",UITheme.MUTED); v.add_child(subtitle)
	var row:=HBoxContainer.new(); row.name="CampfireChoices"; row.add_theme_constant_override("separation",14); row.size_flags_vertical=Control.SIZE_EXPAND_FILL; v.add_child(row)

	var heal_cv:=_make_card(row, "heart", UITheme.GREEN, UITheme.GREEN_SOFT, "休息回复", "在温暖的营火旁包扎伤口，让星光慢慢补满旅途的消耗。")
	var heal_pills:=HBoxContainer.new(); heal_pills.add_theme_constant_override("separation",6); heal_cv.add_child(heal_pills)
	heal_pills.add_child(UIIcons.make_pill("回复 35％ 最大HP", "heart", UITheme.GREEN_SOFT, UITheme.GREEN))
	heal_pills.add_child(UIIcons.make_pill("%d → %d HP" % [c.run.hp,mini(c.run.max_hp,c.run.hp+c.run.max_hp*35/100)], "heart-pulse", UITheme.RED_SOFT, UITheme.RED))
	var heal_desc:=Label.new(); heal_desc.text="休整后生命值会立即恢复，适合在首领战前稳住状态。"; heal_desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; heal_desc.size_flags_vertical=Control.SIZE_EXPAND_FILL; heal_desc.add_theme_font_size_override("font_size",13); heal_desc.add_theme_color_override("font_color",UITheme.MUTED); heal_cv.add_child(heal_desc)
	var heal_btn:=Button.new(); heal_btn.text="选择休息"; heal_btn.custom_minimum_size=Vector2(0,46); heal_btn.theme_type_variation="AccentButton"; heal_btn.pressed.connect(func(): c.campfire_action(1)); heal_cv.add_child(heal_btn)

	var draft_cv:=_make_card(row, "auto-fix", UITheme.GOLD, UITheme.GOLD_SOFT, "潜能/秘纹研习", "就着火光整理星塔赠予的力量，选择一项新的潜能或秘纹。")
	var draft_pills:=HBoxContainer.new(); draft_pills.add_theme_constant_override("separation",6); draft_cv.add_child(draft_pills)
	draft_pills.add_child(UIIcons.make_pill("核心潜能 3 选 1", "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))
	draft_pills.add_child(UIIcons.make_pill("常规秘纹 3 选 1", "auto-fix", UITheme.AZURE_SOFT, UITheme.CYAN))
	var draft_desc:=Label.new(); draft_desc.text="核心潜能会改变战斗节奏，常规秘纹则能补强既有构筑。"; draft_desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; draft_desc.size_flags_vertical=Control.SIZE_EXPAND_FILL; draft_desc.add_theme_font_size_override("font_size",13); draft_desc.add_theme_color_override("font_color",UITheme.MUTED); draft_cv.add_child(draft_desc)
	var core_btn:=Button.new(); core_btn.text="研习核心潜能"; core_btn.custom_minimum_size=Vector2(0,40); core_btn.theme_type_variation="AccentButton"; core_btn.pressed.connect(func(): c.campfire_action(2,"core")); draft_cv.add_child(core_btn)
	var chip_btn:=Button.new(); chip_btn.text="研习常规秘纹"; chip_btn.custom_minimum_size=Vector2(0,40); chip_btn.theme_type_variation="SecondaryButton"; chip_btn.pressed.connect(func(): c.campfire_action(2,"chip")); draft_cv.add_child(chip_btn)

	var talk_cv:=_make_card(row, "star-four-points", UITheme.CYAN, UITheme.AZURE_SOFT, "营火夜谈", "与同行者围火夜谈，让彼此的心意成为下一次出手的底气。")
	var talk_pills:=HBoxContainer.new(); talk_pills.add_theme_constant_override("separation",6); talk_cv.add_child(talk_pills)
	talk_pills.add_child(UIIcons.make_pill("好感 +15", "account-heart", UITheme.GOLD_SOFT, UITheme.GOLD))
	talk_pills.add_child(UIIcons.make_pill("下场终伤 +15％", "sword-cross", UITheme.AZURE_SOFT, UITheme.CYAN))
	var talk_desc:=Label.new(); talk_desc.text="温暖的交谈会留下长久回响，下一场战斗的第一次出手将更加有力。"; talk_desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; talk_desc.size_flags_vertical=Control.SIZE_EXPAND_FILL; talk_desc.add_theme_font_size_override("font_size",13); talk_desc.add_theme_color_override("font_color",UITheme.MUTED); talk_cv.add_child(talk_desc)
	var talk_btn:=Button.new(); talk_btn.text="开始夜谈"; talk_btn.custom_minimum_size=Vector2(0,46); talk_btn.theme_type_variation="AccentButton"; talk_btn.pressed.connect(func(): c.campfire_action(3)); talk_cv.add_child(talk_btn)

	UIMotion.enter_page(self)
	UIMotion.stagger_children(row, 0.06)

func _make_card(row: HBoxContainer, icon_name: String, color: Color, soft_color: Color, title_text: String, desc_text: String) -> VBoxContainer:
	var card:=PanelContainer.new(); card.theme_type_variation="CardPanel"; card.custom_minimum_size=Vector2(360,0); card.size_flags_horizontal=Control.SIZE_EXPAND_FILL; card.size_flags_vertical=Control.SIZE_EXPAND_FILL; card.clip_contents=true; row.add_child(card)
	var cv:=VBoxContainer.new(); cv.size_flags_horizontal=Control.SIZE_EXPAND_FILL; cv.size_flags_vertical=Control.SIZE_EXPAND_FILL; cv.add_theme_constant_override("separation",8); card.add_child(cv)
	var banner:=PanelContainer.new(); banner.custom_minimum_size=Vector2(0,112); banner.clip_contents=true
	var sb:=StyleBoxFlat.new(); sb.bg_color=soft_color; sb.border_color=Color(color.r,color.g,color.b,0.24); sb.set_border_width_all(1); sb.set_corner_radius_all(14); sb.shadow_size=8; sb.shadow_color=Color(0.12,0.28,0.52,0.08); sb.shadow_offset=Vector2(0,3); sb.content_margin_left=10; sb.content_margin_right=10; sb.content_margin_top=10; sb.content_margin_bottom=10
	banner.add_theme_stylebox_override("panel",sb); cv.add_child(banner)
	var center:=CenterContainer.new(); banner.add_child(center)
	center.add_child(UIIcons.make_icon(icon_name, 56, color))
	var tl:=Label.new(); tl.text=title_text; tl.add_theme_font_size_override("font_size",22); tl.add_theme_color_override("font_color",UITheme.GOLD); tl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; cv.add_child(tl)
	var intro:=Label.new(); intro.text=desc_text; intro.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; intro.add_theme_font_size_override("font_size",13); intro.add_theme_color_override("font_color",UITheme.TEXT); cv.add_child(intro)
	return cv
