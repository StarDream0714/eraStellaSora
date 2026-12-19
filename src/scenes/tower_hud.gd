extends PanelContainer

const StatBarScene := preload("res://src/scenes/components/stat_bar.tscn")

var c: GameController
var hp_bar: Control
var turn_order_pill: PanelContainer
var turn_order_lbl: Label
var gambit_btn: Button
var skill_btn: Button
var bgm_btn: Button
var stats_box: HBoxContainer
var stats_text_fallback: Label
var _floor_lbl: Label
var _next_lbl: Label
var _elem_host: HBoxContainer
var _elem_cached: String = ""
var _stat_lbls: Dictionary = {}

func setup(ctrl: GameController) -> void:
	c = ctrl; _build(); refresh()

func _nav(parent: Node, text: String, cb: Callable, min_w: float = 0.0) -> Button:
	var b := UI.btn(parent, text, cb, "SecondaryButton", Vector2(min_w, 30))
	b.add_theme_font_size_override("font_size", 13); return b

func _build() -> void:
	theme_type_variation = "HudPanel"
	add_theme_stylebox_override("panel", UI.box(Color(1.0, 1.0, 1.0, 0.94), Color("#BFD7F0"), 12, 10, 6, 1, 10, Color(0.12, 0.28, 0.52, 0.11), 4))
	var v := UI.vbox(self, 4); var row := UI.hbox(v, 6)
	var fp := UI.panel(row, "", false, false, Vector2(132, 30))
	fp.add_theme_stylebox_override("panel", UI.box(UITheme.AZURE_SOFT, Color(0.18, 0.48, 0.94, 0.28), 999, 10, 3))
	var fh := UI.hbox(fp, 5); fh.add_child(UIIcons.make_icon("star-four-points", 15, UITheme.CYAN))
	_floor_lbl = UI.lbl(fh, "", 14, UITheme.CYAN, false); _floor_lbl.name = "Floor"; _floor_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var nb := UI.hbox(row, 4, BoxContainer.ALIGNMENT_BEGIN, true)
	nb.add_child(UIIcons.make_icon("compass", 16, UITheme.MUTED))
	_next_lbl = UI.ellipsis_lbl(nb, "", 13, UITheme.MUTED); _next_lbl.name = "Next"
	gambit_btn = _nav(row, "战术规则", func() -> void: c.show_gambit_editor())
	skill_btn = _nav(row, "技能配置", func() -> void: c.show_skill_config())
	_nav(row, "状态/图鉴", func() -> void: c.show_status())
	_nav(row, "教程", func() -> void: c.show_tutorial())
	bgm_btn = _nav(row, "", func() -> void: c.toggle_bgm(); _sync_bgm(), 82.0); bgm_btn.name = "BgmButton"
	_nav(row, "保存进度", func() -> void: c.show_save_popup())
	_nav(row, "返回标题", func() -> void: c.request_return_to_title()).name = "ReturnTitleBtn"

	var row2 := UI.hbox(v, 8)
	stats_box = UI.hbox(row2, 12, BoxContainer.ALIGNMENT_BEGIN, true); stats_box.name = "StatsBox"
	_add_stat("partner", "account", UITheme.GOLD, UITheme.GOLD)
	_elem_host = UI.hbox(stats_box, 0); _elem_host.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_add_stat("atk", "sword-cross", UITheme.RED)
	_add_stat("def", "shield", UITheme.CYAN)
	_add_stat("spd", "flash", UITheme.GOLD)
	_add_stat("crit", "star-four-points", UITheme.GOLD)
	_add_stat("en", "lightning-bolt", UITheme.CYAN)
	var ch := UI.hbox(stats_box, 4); ch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UI.tex(ch, UIIcons.coin_texture(), Vector2(18, 18)).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stat_lbls["coins"] = UI.lbl(ch, "", 13, UITheme.GOLD, false); (_stat_lbls["coins"] as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_add_stat("favor", "heart", Color("#E24C7A"), Color("#B52B5A"))
	stats_text_fallback = UI.lbl(row2, "", 0, UITheme.TEXT, false); stats_text_fallback.name = "Stats"; stats_text_fallback.visible = false
	hp_bar = StatBarScene.instantiate(); hp_bar.custom_minimum_size = Vector2(180, 24); hp_bar.size_flags_horizontal = Control.SIZE_SHRINK_END; row2.add_child(hp_bar)
	turn_order_pill = UI.panel(row2, "", false, false); turn_order_pill.name = "TurnOrderPill"
	turn_order_pill.size_flags_horizontal = Control.SIZE_SHRINK_END; turn_order_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	turn_order_pill.add_theme_stylebox_override("panel", UI.box(UITheme.AZURE_SOFT, Color(0.18, 0.48, 0.94, 0.28), 999, 10, 3))
	var toh := UI.hbox(turn_order_pill, 5)
	var order_icon := "swap-horizontal" if UIIcons._GLYPHS.has("swap-horizontal") else "swap-vertical"
	toh.add_child(UIIcons.make_icon(order_icon, 15, UITheme.CYAN))
	turn_order_lbl = UI.lbl(toh, "", 13, UITheme.CYAN, false); turn_order_lbl.name = "TurnOrderLabel"
	turn_order_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	turn_order_lbl.clip_text = true; turn_order_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	turn_order_pill.visible = false
	_sync_bgm()

func _add_stat(key: String, icon: String, ic: Color, tc: Color = UITheme.TEXT) -> void:
	var h := UI.hbox(stats_box, 4); h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(UIIcons.make_icon(icon, 15, ic))
	var l := UI.lbl(h, "", 13, tc, false); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stat_lbls[key] = l

func _sync_bgm() -> void:
	if bgm_btn == null: return
	var m := c.bgm != null and c.bgm.muted
	bgm_btn.text = "静音" if m else "♪ 音乐"; bgm_btn.tooltip_text = "开启背景音乐" if m else "静音背景音乐"

func refresh() -> void:
	if c == null or c.run == null: return
	var r := c.run; var pname := c.current_partner_name(); var en_max := GambitFormatter.effective_en_max(r)
	_floor_lbl.text = "%dF ｜ 第%d幕" % [r.current_floor, r.act]
	_next_lbl.text = "下一固定层：%s" % c.next_fixed()
	if gambit_btn: gambit_btn.disabled = r.phase == "IN_BATTLE"
	if skill_btn: skill_btn.disabled = r.phase == "IN_BATTLE"
	var in_battle := r.phase == "IN_BATTLE" and c.battle != null and c.battle.state != null
	if hp_bar: hp_bar.setup("HP", r.hp, r.max_hp, "HpBar", true); hp_bar.visible = not in_battle
	if turn_order_pill:
		turn_order_pill.visible = in_battle
		if in_battle:
			var o := c.battle.preview_turn_order()
			var txt := str(o.get("label", ""))
			turn_order_lbl.text = txt
			turn_order_lbl.custom_minimum_size.x = minf(340.0, turn_order_lbl.get_theme_font("font").get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x)
			turn_order_pill.tooltip_text = "第 %d 回合行动顺序：我方速度 %d，敌方速度 %d → %s\n速度快者每回合最多行动 %d 次（同速我方先手）；每领先 1 倍速比多行动 1 次，最多 3 次。%s" % [int(o.get("turn", 1)), int(o.get("player_spd", 0)), int(o.get("enemy_spd", 0)), "我方先手" if bool(o.get("player_first", false)) else "敌方先手", int(o.get("fast_actions", 1)), "敌方失衡，本回合跳过行动。" if bool(o.get("staggered", false)) else ""]
	_sync_bgm()
	var elem := c.data.partner_element(c.current_partner_id())
	if elem != _elem_cached:
		_elem_cached = elem; UI.clear(_elem_host); _elem_host.add_child(UIIcons.make_element_pill(elem, true))
	(_stat_lbls["partner"] as Label).text = pname
	(_stat_lbls["atk"] as Label).text = "攻 %d" % r.atk
	(_stat_lbls["def"] as Label).text = "防 %d" % r.def
	(_stat_lbls["spd"] as Label).text = "速 %d" % r.spd
	(_stat_lbls["crit"] as Label).text = "暴击 %d％" % r.crit
	(_stat_lbls["en"] as Label).text = "能量上限 %d" % en_max
	(_stat_lbls["coins"] as Label).text = "辉光币 %d" % r.coins
	(_stat_lbls["favor"] as Label).text = "好感 %d（LV%d）" % [r.favor, r.bond_lv]
	stats_text_fallback.text = "%s ｜ 攻%d 防%d 速%d ｜ 暴击%d％ ｜ 能量上限%d ｜ 辉光币%d ｜ 好感%d LV%d" % [pname, r.atk, r.def, r.spd, r.crit, en_max, r.coins, r.favor, r.bond_lv]
