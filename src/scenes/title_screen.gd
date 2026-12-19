extends Control

const SUMMARY_POINTS := [
	"作品名：eraStellaSora",
	"性质：严格非商业、完全免费的同人作品",
	"开源仓库：https://github.com/StarDream0714/eraStellaSora",
	"原创代码：MIT License（不覆盖官方素材与第三方素材）",
	"官方素材权利：归 Yostar 及相关权利人所有",
	"权利人联络：2468599729@qq.com",
]
const DISCLAIMER_SECTIONS := [
	["一、非官方性质", "《eraStellaSora》是由个人创作者 StarDream0714 独立制作的非商业同人衍生游戏，与《星塔旅人》（Stella Sora）著作权人 Yostar 及其关联方之间不存在隶属、合作、赞助或背书关系。本作不代表官方立场，也不应被误认为官方作品或官方授权产品。"],
	["二、原作权利归属", "《星塔旅人》及其角色、名称、美术、音乐、文本等内容的著作权及相关权利，均归 Yostar 及关联权利人所有。本作仅基于对原作世界观与角色的喜爱进行非商业同人创作，不对上述权利主张任何所有权。"],
	["三、素材使用说明", "本作包含源自《星塔旅人》的角色立绘、表情差分、Logo、背景图、秘纹卡面、技能／潜能／道具图标、怪物立绘与 BGM 等官方素材。该等素材仅用于本作的非商业同人展示与游玩，不构成对任何素材的再许可或独立使用授权；禁止从本作中分离、提取、转载或挪作其他用途。"],
	["四、非商业与开源分发边界", "本作完全免费，不设置付费下载、内购、广告、赞助分成或周边销售。MIT License 仅适用于 StarDream0714 原创的源代码、数据结构配置与原创同人剧情文本，不适用于任何官方素材或第三方素材。任何 Fork 或再分发者不得依据 MIT License 对官方素材主张任何权利或许可。"],
	["五、权利人通知与移除机制", "如权利人认为本作使用了其享有权利的素材，请通过本声明所列联络方式提供必要的权利证明与具体素材位置。制作方将在核实后尽快移除或替换相关素材，并在必要时停止分发包含该素材的版本。"],
	["六、规则遵循", "本作遵循 Yostar 发布的《星塔旅人》二次创作规则、TapTap《星塔旅人》社区规则及特定素材配布规则。若上述规则之间存在冲突，本作按更严格的要求执行；如规则更新，制作方将据此调整相关内容。"],
	["七、联系方式", "权利人通知及一般联络：2468599729@qq.com。也可通过 GitHub 仓库 Issues（https://github.com/StarDream0714/eraStellaSora/issues）与制作方联系。"],
]

var c: GameController

func setup(ctrl: GameController) -> void:
	c = ctrl; _build()

func _bgm_text() -> String:
	return "静音" if c != null and c.bgm != null and is_instance_valid(c.bgm) and c.bgm.muted else "♪ 音乐"

func _build() -> void:
	UI.clear(self); StellaBackdrop.attach(self, "title")
	var m := MarginContainer.new(); m.name = "TitleMargins"; m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 56); m.add_theme_constant_override("margin_right", 56)
	m.add_theme_constant_override("margin_top", 34); m.add_theme_constant_override("margin_bottom", 34); add_child(m)
	var row := UI.hbox(m, 30); row.name = "TitleRow"

	var bf := UI.panel(row, "", true, true, Vector2.ZERO, true); bf.name = "BrandFrame"
	bf.add_theme_stylebox_override("panel", UI.box(Color(1.0, 1.0, 1.0, 0.34), Color(1.0, 0.95, 0.78, 0.95), 24, 0, 0, 2, 18, Color(0.99, 0.84, 0.45, 0.22), 6))
	var bc := CenterContainer.new(); bf.add_child(bc)
	var bv := UI.vbox(bc, 18); bv.alignment = BoxContainer.ALIGNMENT_CENTER
	UI.tex(bv, UIIcons.load_tex("res://assets/ui/stella_logo.png"), Vector2(500, 150))
	var emb := UI.lbl(bv, "星 塔 旅 人", 30, UITheme.GOLD, false, false, HORIZONTAL_ALIGNMENT_CENTER)
	emb.add_theme_color_override("font_shadow_color", Color(0.99, 0.84, 0.45, 0.42)); emb.add_theme_constant_override("shadow_offset_y", 2)

	var card := UI.panel(row, "CardPanel", false, true, Vector2(440, 0)); card.name = "MenuCard"
	var v := UI.scroll_vbox(card, 12)[1] as VBoxContainer; v.name = "MenuContent"
	var tr := UI.hbox(v, 8); UI.spacer(tr)
	var bgm_btn := UI.btn(tr, _bgm_text(), Callable(), "SecondaryButton", Vector2(98, 32))
	bgm_btn.name = "BgmToggle"; bgm_btn.add_theme_font_size_override("font_size", 13)
	bgm_btn.pressed.connect(func() -> void:
		if c != null: c.toggle_bgm()
		bgm_btn.text = _bgm_text()
	)
	var title := UI.lbl(v, "eraStellaSora", 40, UITheme.CYAN, false, false, HORIZONTAL_ALIGNMENT_CENTER)
	title.name = "GameTitle"; title.add_theme_color_override("font_shadow_color", Color(1.0, 0.87, 0.48, 0.42)); title.add_theme_constant_override("shadow_offset_y", 2)
	var app_ver := str(ProjectSettings.get_setting("application/config/version", "0.9.6")).strip_edges()
	UI.lbl(v, app_ver if app_ver.begins_with("v") else "v%s" % app_ver, 15, UITheme.GOLD, false, false, HORIZONTAL_ALIGNMENT_CENTER)
	UI.sep(v, Color(0.76, 0.86, 0.95, 0.75))
	var center := CenterContainer.new(); v.add_child(center)
	var btns := UI.vbox(center, 10); btns.name = "MenuButtons"
	var start := UI.btn(btns, "开始新游戏", func() -> void:
		if c != null: c.show_maou_setup()
	, "AccentButton", Vector2(340, 50)); start.add_theme_font_size_override("font_size", 18)
	UI.btn(btns, "读取存档", func() -> void: _show_slots(btns), "SecondaryButton", Vector2(340, 46))
	UI.btn(btns, "游戏教程", func() -> void:
		if c != null: c.show_tutorial()
	, "SecondaryButton", Vector2(340, 46))
	UI.btn(btns, "退出游戏", func() -> void: get_tree().quit(), "DangerButton", Vector2(340, 46))

	var bsp := UI.spacer(v, false); bsp.custom_minimum_size = Vector2(0, 8)
	var df := UI.vbox(v, 6); df.name = "DisclaimerFooter"
	UI.sep(df, Color(0.76, 0.86, 0.95, 0.55)).name = "DisclaimerFooterDivider"
	var crow := UI.hbox(df, 8, BoxContainer.ALIGNMENT_CENTER); crow.name = "DisclaimerFooterRow"
	var mn := UI.lbl(crow, "本作为《星塔旅人》个人非商业同人作品，与 Yostar 无关联。", 12, UITheme.MUTED, true, true)
	mn.name = "CopyrightMicroNotice"; mn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var dbtn := UI.btn(crow, "创作声明", _open_disclaimer_modal, "SecondaryButton", Vector2(96, 32))
	dbtn.name = "DisclaimerBtn"; dbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER; dbtn.add_theme_font_size_override("font_size", 12)
	UIMotion.enter_page(self); UIMotion.stagger_children(btns, 0.05)

func _open_disclaimer_modal() -> void:
	if get_node_or_null("DisclaimerOverlay") != null: return
	var ov := Control.new(); ov.name = "DisclaimerOverlay"; add_child(ov)
	var sh := UI.overlay_shell(ov, "Disclaimer", 820.0, 30)
	(sh["card"] as PanelContainer).custom_minimum_size = Vector2(820, 560)
	var body := sh["body"] as VBoxContainer; body.add_theme_constant_override("separation", 12)
	var close_cb := func() -> void:
		UISfx.play("click")
		if is_instance_valid(ov): ov.queue_free()
	var tr := UI.hbox(body, 10); tr.name = "DisclaimerTitleRow"
	var star := UIIcons.make_icon("star-four-points", 28, UITheme.GOLD); star.size_flags_vertical = Control.SIZE_SHRINK_CENTER; tr.add_child(star)
	var tl := UI.lbl(tr, "《星塔旅人》同人游戏创作声明", 22, UITheme.GOLD, true, true); tl.name = "DisclaimerTitle"; tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tc := UI.btn(tr, "关闭", close_cb, "SecondaryButton", Vector2(76, 32)); tc.name = "DisclaimerCloseTopBtn"; tc.size_flags_vertical = Control.SIZE_SHRINK_CENTER; tc.add_theme_font_size_override("font_size", 12)
	var sc := UI.scroll_vbox(body, 10); (sc[0] as ScrollContainer).name = "DisclaimerScroll"
	var content := sc[1] as VBoxContainer; content.name = "DisclaimerContent"
	var sp := UI.panel(content, "SubPanel"); sp.name = "DisclaimerSummary"
	var sv := UI.vbox(sp, 5); sv.name = "DisclaimerSummaryBody"
	UI.lbl(sv, "核心要点", 15, UITheme.GOLD, false).name = "DisclaimerSummaryTitle"
	for pt in SUMMARY_POINTS: UI.lbl(sv, pt, 13, UITheme.TEXT, true, true)
	for sec in DISCLAIMER_SECTIONS:
		UI.lbl(content, sec[0], 15, UITheme.CYAN, true)
		UI.lbl(content, sec[1], 13, UITheme.TEXT, true, true)
	var cr := UI.hbox(body, 8, BoxContainer.ALIGNMENT_CENTER); cr.name = "DisclaimerCloseRow"
	UI.btn(cr, "我已知晓", close_cb, "PrimaryButton", Vector2(180, 40)).name = "DisclaimerCloseBtn"

func _show_slots(parent: VBoxContainer) -> void:
	var old := parent.get_node_or_null("Slots")
	if old != null: old.queue_free(); return
	var box := UI.vbox(parent, 6); box.name = "Slots"
	var ar := c.save_manager.load_run(0)
	var ab := UI.btn(box, "自动存档：%dF ｜ HP %d/%d ｜ %d 币" % [ar.current_floor, ar.hp, ar.max_hp, ar.coins] if ar != null else "自动存档：暂无（每层开始时自动保存）", func() -> void:
		if c != null: c.load_game(0)
	, "PrimaryButton" if ar != null else "SecondaryButton", Vector2(340, 40), false, ar == null)
	if ar != null and ar.phase in ["RUN_FAILED", "RUN_VICTORY"]: ab.text = "自动存档：白色房间 ｜ %dF" % ar.current_floor
	ab.name = "AutoSaveSlotBtn"; ab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in range(1, 4):
		var si := i; var lr := c.save_manager.load_run(si); var lm := c.save_manager.load_meta_slot(si)
		var white := lr != null and lm != null and lm.rift_visited and lr.phase in ["RUN_FAILED", "RUN_VICTORY"]
		var txt := "空槽位" if lr == null else ("白色房间｜第 %d 次尝试" % lm.attempt_count if white else "槽位 %d：%dF ｜ HP %d/%d ｜ %d 币" % [si, lr.current_floor, lr.hp, lr.max_hp, lr.coins])
		var sb := UI.btn(box, txt, func() -> void:
			if c != null: c.load_game(si)
		, "", Vector2(340, 38))
		sb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.btn(box, "关闭", box.queue_free, "", Vector2(120, 36))
