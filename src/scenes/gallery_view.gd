extends Control

const CompendiumViewScript := preload("res://src/scenes/components/compendium_view.gd")
const BestiaryScene := preload("res://src/scenes/components/bestiary_view.tscn")
const ENDING_KEYS := {"wind_at_summit": "ending_01_normal", "place_to_return": "ending_02_true", "star_track": "ending_03_special"}
const BOND_META := [
	["当前搭档好感达到 20（羁绊 LV1）时自动触发。", "习得额外技能《声东击西》；解锁「默契补拍」（能量不足时强行响应，每场 1 次，LV4 前与羁绊守护共享次数）。"],
	["当前搭档好感达到 40（羁绊 LV2）时自动触发。", "解锁「战前默契」（每场战斗开战时初始能量 +20）。"],
	["当前搭档好感达到 60（羁绊 LV3）时自动触发。", "习得额外技能《分散注意》；解锁「羁绊守护」（受致命伤当回合锁 1 HP，每场 1 次，LV4 前与默契补拍共享次数）。"],
	["当前搭档好感达到 80（羁绊 LV4）时自动触发。", "「默契补拍」与「羁绊守护」拆分，每场战斗各自独立触发 1 次。"],
	["当前搭档好感达到 100（羁绊 LV5）时自动触发。", "获得专属秘纹《星光的印记》，基础魔王指令由 1 升至 2；同时是结局 2、结局 3 与「既视感的彼端」的好感前置。"],
]
const ENDING_ROWS := [
	["star_track", "未曾坠落的星轨", "特殊结局（结局 3）", "未携带【记忆馈赠】（首次探索，或在白色房间选择【封存记忆馈赠】出发）＋ 好感达到 100 ＋ 本局零战败重试通关 20F（与尝试次数无关）。", "最高优先级结局。不依赖白色房间增减伤与出发赠币，以纯粹一命满好感攻略星塔达成；战斗中战败后使用「重试」将记为曾战败重试，无法进入本结局。"],
	["place_to_return", "一起回去的地方", "真结局（结局 2）", "好感达到 100 通关 20F，且未满足结局 3 条件（例如携带了【记忆馈赠】，或本局曾战败重试）。", "次优先级结局。任意尝试次数均可触发，携带【记忆馈赠】或使用战败重试调整战术通关时，只要满好感即可达成。"],
	["wind_at_summit", "塔顶的风", "普通结局（结局 1）", "好感低于 100 通关 20F（无论是否携带【记忆馈赠】、是否战败重试或第几次尝试）。", "基础通关结局。通关后同样记录敌人档案并进入白色房间，开启后续尝试与【记忆馈赠】机制。"],
]

var c: GameController
var tab: int = 0
var selected_enemy: int = 1
var enemy_filter: int = 0
var selected_partner: String = "laru"
var _bestiary: Control = null

func setup(ctrl: GameController) -> void:
	c = ctrl
	selected_partner = c.current_partner_id() if c != null else "laru"
	if selected_partner == "": selected_partner = "laru"
	_build()

func open_ending(eid: String) -> void:
	var k := str(ENDING_KEYS.get(eid, ""))
	if k != "": DialogicStoryBridge.play_partner_timeline(selected_partner, k, c._dialogic_ctx(selected_partner))

func select_enemy(eid: int) -> void:
	selected_enemy = eid
	if _bestiary != null and is_instance_valid(_bestiary): _bestiary.call("select_enemy", eid)

func _switch_partner(pid: String) -> void:
	if pid == selected_partner: return
	selected_partner = pid; _build()

func _build() -> void:
	var v := UI.page_shell(self, "white_room", 28, 14, 10); _bestiary = null
	var hv := UI.vbox(UI.panel(v, "CardPanel"), 4); var header := UI.hbox(hv, 10)
	var back := UI.btn(header, "← 返回白色房间", func() -> void: c.show_white_room(), "SecondaryButton", Vector2(150, 38))
	back.set_meta("sfx_key", "cancel")
	header.add_child(UIIcons.make_section_header("图鉴与回忆", "book-open-variant", UITheme.GOLD, 26)); UI.spacer(header)
	var m: MetaProfile = c.tower.meta if c.tower != null else c.meta
	header.add_child(UIIcons.make_pill("完全记录 %d / %d" % [m.get_fully_seen_enemy_count(c.data.enemies()) if m != null else 0, c.data.enemies().size()], "book-open-variant", UITheme.GREEN_SOFT, UITheme.GREEN))
	var ec := m.get_partner_endings(selected_partner).size() if m != null else 0
	header.add_child(UIIcons.make_pill("结局 %d / 3" % ec, "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))
	UI.lbl(hv, "白色房间收藏着每一次旅途留下的星光：敌人、潜能、技能、秘纹全图鉴，以及羁绊回想、员工档案与结局收录。", 13, UITheme.MUTED)

	var tabs := UI.hbox(v, 6)
	var tnames := ["敌人图鉴", "潜能图鉴", "技能图鉴", "秘纹图鉴", "羁绊回想", "员工档案", "结局收录"]
	for i in range(7):
		var ti := i
		UI.btn(tabs, tnames[i], func() -> void: tab = ti; _build(), "PrimaryButton" if ti == tab else "SecondaryButton", Vector2(120, 36), true)

	if tab == 0:
		_bestiary = BestiaryScene.instantiate() as Control
		_bestiary.set("selected", selected_enemy); _bestiary.set("act_filter", enemy_filter)
		v.add_child(_bestiary); _bestiary.call("setup", c, selected_partner)
		UIMotion.enter_page(self); return
	if tab >= 1 and tab <= 3:
		var cc := UI.panel(v, "CardPanel", true, true, Vector2.ZERO, true)
		var comp := CompendiumViewScript.new() as Control; comp.name = "CompendiumView"
		comp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; comp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cc.add_child(comp); comp.call("setup", c, ["potentials", "skills", "chips"][tab - 1])
		UIMotion.enter_page(self); return

	var card_v := UI.vbox(UI.panel(v, "CardPanel", false, true, Vector2.ZERO, true), 8)
	var sc_pair := UI.scroll_vbox(null, 8); var scroll := sc_pair[0] as ScrollContainer; var cv := sc_pair[1] as VBoxContainer
	if tab == 4:
		card_v.add_child(UI.partner_bar(c.data, selected_partner, _switch_partner, "搭档", "查看 %s 的羁绊与结局"))
		card_v.add_child(UIIcons.make_section_header("羁绊回想", "heart", UITheme.GOLD, 18))
		card_v.add_child(UI.notice("好感提升途径：营火夜谈、星塔商店购买精美礼物（250 币，好感 +12）、击败首领及部分随机事件。达标后自动触发对应羁绊剧情与加成，并按搭档分别收录。", "information", UITheme.GOLD_SOFT, UITheme.GOLD, 12))
		card_v.add_child(scroll)
		for lv in range(1, 6):
			var li := lv; var ok := c.meta.get_partner_bond_max(selected_partner) >= li
			cv.add_child(_row("羁绊 LV%d 章节" % li, "heart", "已解锁" if ok else "尚未解锁", ok, func() -> void: DialogicStoryBridge.play_partner_timeline(selected_partner, "bond_lv%d" % li, c._dialogic_ctx(selected_partner)), "", BOND_META[li - 1][0], BOND_META[li - 1][1]))
		var tu := c.meta.has_partner_truth_seen(selected_partner)
		cv.add_child(_row("★ 既视感的彼端", "star-four-points", "已解锁" if tu else "尚未解锁", tu, (func() -> void: DialogicStoryBridge.play_partner_timeline(selected_partner, "truth_deja_vu", c._dialogic_ctx(selected_partner))) if tu else Callable(), "", "第 2 次及以上尝试（已进入过白色房间）＋ 携带【记忆馈赠】出发 ＋ 当前搭档好感达到 100 触发 LV5 时紧接自动触发。", "每位搭档独立收录一次；若在白色房间选择【封存记忆馈赠】出发，则本局满好感不会触发本事件。"))
	elif tab == 5:
		card_v.add_child(UIIcons.make_section_header("员工档案", "account-group", UITheme.GOLD, 18)); card_v.add_child(scroll)
		var emp_evs: Array = c.data.load_table("milestones").get("employee_events", []) as Array
		for eid in range(1, 5):
			var ed: Dictionary = emp_evs[eid - 1] as Dictionary if eid - 1 < emp_evs.size() else {}
			var ename := str(ed.get("name", EmployeeSystem.emp_name(eid)))
			var steps: Array = ed.get("steps", []) as Array
			for ch in range(1, 4):
				var seen := m != null and bool(m.employee_chapters_seen.get("emp%d_ch%d" % [eid, ch], false))
				var st := str((steps[ch - 1] as Dictionary).get("title", "")) if ch - 1 < steps.size() else ""
				var ce := eid; var cc2 := ch
				cv.add_child(_row("%s · 第%d章%s" % [ename, ch, (" · %s" % st) if seen and st != "" else ""], "account", "已解锁" if seen else "尚未解锁", seen, (func() -> void: DialogicStoryBridge.play_employee_timeline(ce, cc2, c._dialogic_ctx())) if seen else Callable(), "emp%d" % eid))
	else:
		card_v.add_child(UI.partner_bar(c.data, selected_partner, _switch_partner, "搭档", "查看 %s 的羁绊与结局"))
		card_v.add_child(UIIcons.make_section_header("结局收录", "star-four-points", UITheme.GOLD, 18))
		card_v.add_child(UI.notice("击败 20F 最终首领后按优先级结算：结局 3（特殊结局） ＞ 结局 2（真结局） ＞ 结局 1（普通结局）。【记忆馈赠】指白色房间提供的初始辉光币与已解析敌人规则加伤/减伤。", "star-four-points", UITheme.AZURE_SOFT, UITheme.CYAN, 12))
		card_v.add_child(scroll)
		for er in ENDING_ROWS:
			var eid := str(er[0]); var ok := c.meta.get_partner_endings(selected_partner).has(eid)
			cv.add_child(_row(("%s · %s" % [er[1], er[2]]) if ok else ("？？？ · %s" % er[2]), "star-four-points", "已收录" if ok else "尚未解锁", ok, func() -> void: open_ending(eid), "", er[3], er[4]))
	UIMotion.enter_page(self)

func _row(title: String, icon: String, status: String, ok: bool, cb: Callable, pkey: String = "", cond: String = "", mech: String = "") -> PanelContainer:
	var p := UI.panel(null, "SubPanel", true); var h := UI.hbox(p, 10)
	if pkey != "":
		var th := Control.new(); th.custom_minimum_size = Vector2(36, 36); th.clip_contents = true; th.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		PortraitLoader.apply_portrait(th, pkey, "", "")
		if not ok: th.modulate = Color(0.7, 0.75, 0.85, 0.55)
		h.add_child(th)
	else: h.add_child(UIIcons.make_icon(icon, 20, UITheme.GOLD if ok else UITheme.DISABLED))
	var mid := UI.vbox(h, 3, true)
	UI.lbl(mid, title, 15, UITheme.TEXT if ok else UITheme.MUTED, true, true)
	if cond != "": UI.lbl(mid, "触发条件：" + cond, 12, UITheme.CYAN, true, true)
	if mech != "": UI.lbl(mid, "机制说明：" + mech, 12, UITheme.MUTED, true, true)
	var sp := UIIcons.make_pill(status, "lock-open" if ok else "lock", UITheme.GREEN_SOFT if ok else UITheme.SUB, UITheme.GREEN if ok else UITheme.MUTED)
	sp.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(sp)
	var b := UI.btn(h, "查看", cb, "SecondaryButton", Vector2(88, 34), false, not ok or not cb.is_valid())
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; return p
