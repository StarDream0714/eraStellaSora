extends Control

const ActionFeedback := preload("res://src/scenes/components/battle_action_feedback.gd")
const StatBarScene := preload("res://src/scenes/components/stat_bar.tscn")
const LOG_PLAYER_COLOR := Color.BLACK
const LOG_ENEMY_COLOR := Color("#C92A3E")
const LOG_COMMAND_COLOR := Color("#1E6CE0")
const LOG_NEUTRAL_COLOR := Color("#68809E")
const LOG_PRIMARY_MARK := "◆"
const FIELD_META := {
	"laru": ["雷域 %d回合", "【增益】雷域展开中（剩余 %d 回合）：每回合末对敌方造成攻击力 150％ 的追加伤害。"],
	"caramel": ["恶魔音响 %d回合", "【增益】恶魔音响架设中（剩余 %d 回合）：期间攻击触发 55％ 音波追击并叠加律动节拍。"],
	"chitose": ["镜影分身 %d回合", "【增益】镜影分身展开中（剩余 %d 回合）：每次攻击追加 75％ 攻击力的镜影斩击。"],
	"natsuka": ["花海领域 %d回合", "【增益】花海领域展开中（剩余 %d 回合）：每回合末对敌方造成持续花海伤害。"],
	"xiaohe": ["企鹅玩偶 %d回合", "【增益】延时企鹅玩偶部署中（剩余 %d 回合）：倒计时归零、再次施放主技或释放绝招时引爆，造成高额伤害、削韧并施加易伤。"],
}
const STACK_META := {
	"laru": ["闪点 ×%d", "【增益】闪点（%d/5 层）：每层提供暴击率 +5％、暴伤 +15％；释放绝招时清空并每层附加 +90％ 倍率。"],
	"caramel": ["律动节拍 ×%d", "【增益】律动节拍（%d 层）：每层使我方攻击力 +4％，并在绝招爆发时按层数追加爆发伤害。"],
	"chitose": ["水刃势 ×%d", "【增益】水刃势（%d 层）：叠满后【泷闪】进化为【强化泷闪】，倍率提升并无视防御削韧。"],
	"natsuka": ["风吟 ×%d", "【增益】风吟（%d 层）：顺风蓄势，为风怒与青岚龙卷提供额外倍率。"],
}

var c: GameController
var logbox: RichTextLabel
var player_bar: Control
var shield_bar: Control
var energy_bar: Control
var enemy_bar: Control
var tough_bar: Control
var player_card: PanelContainer
var enemy_card: PanelContainer
var player_status_row: HFlowContainer
var player_cd_row: HFlowContainer
var enemy_stats_row: HFlowContainer
var enemy_rules_box: VBoxContainer
var enemy_parsed_pill_host: HBoxContainer
var enemy_badges_row: HBoxContainer
var cmd_points_card: PanelContainer
var cmd_points_title: Label
var cmd_points_value: Label
var cmd_points_icon: Label
var cmd_buttons: Array[Button] = []
var action_buttons: Array[Button] = []
var _overlay_shown: bool = false
var _enemy_name_lbl: Label
var onboarding_bar: PanelContainer
var onboarding_text: Label

var _prev_player_hp: int = -1
var _prev_enemy_hp: int = -1
var _prev_staggered: bool = false
var _prev_log_count: int = 0
var _rendered_log_count: int = 0
var _sig_cp: int = -999
var _sig_pstatus: String = ""
var _sig_pcd: String = ""
var _sig_ebadge: String = ""
var _sig_estats: String = ""
var _sig_erules: String = ""
var _sig_bars: Dictionary = {}

var _pb_active: bool = false
var _pb_steps: Array[Dictionary] = []
var _pb_previous: Dictionary = {}
var _pb_log_at: int = 0
var _pb_tween: Tween
var _battle_skip_check: Button
var _pb_player_art: Control
var _pb_enemy_art: Control
var _pb_float_root: Control
var _pb_cue_label: Label
var _pb_cue_pill: PanelContainer
var _pb_effect_tweens: Array[Tween] = []

func setup(ctrl: GameController) -> void:
	c = ctrl; _build()

func _build() -> void:
	UI.clear(self)
	cmd_buttons.clear(); action_buttons.clear(); _sig_bars.clear()
	_overlay_shown = false; _prev_player_hp = -1; _prev_enemy_hp = -1
	_prev_staggered = false; _prev_log_count = 0; _rendered_log_count = 0
	_sig_cp = -999; _sig_pstatus = ""; _sig_pcd = ""; _sig_ebadge = ""; _sig_estats = ""; _sig_erules = ""
	_pb_float_root = null
	StellaBackdrop.attach(self, "battle")
	var m := MarginContainer.new(); m.name = "BattleMargins"; m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 14); m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 6); m.add_theme_constant_override("margin_bottom", 10)
	add_child(m)
	var root := UI.vbox(m, 8)
	_build_onboarding_bar(root)
	var split := UI.hbox(root, 12, BoxContainer.ALIGNMENT_BEGIN, false, true); split.name = "BattleSplit"

	var left_col := UI.vbox(split, 8, true, true); left_col.name = "LeftColumn"; left_col.size_flags_stretch_ratio = 1.06
	player_card = UI.panel(left_col, "CardPanel", true, false, Vector2.ZERO, true); player_card.name = "PlayerCard"
	var pv := UI.vbox(player_card, 5)
	var ph := UI.hbox(pv, 10)
	var pid := c.current_partner_id(); var pname := c.current_partner_name()
	var archetypes: Array = c.data.partner_by_id(pid).get("archetypes", []) as Array
	var arch_name := str((archetypes[0] as Dictionary).get("name", "")) if not archetypes.is_empty() and archetypes[0] is Dictionary else ""
	var player_elem := c.data.partner_element(pid)
	var pf := UI.portrait_frame(Vector2(102, 110), pid, pname, "搭档")
	_pb_player_art = pf.get_child(0).get_child(0) as Control; ph.add_child(pf)
	var pvv := UI.vbox(ph, 3, true)
	var pname_row := UI.hbox(pvv, 6)
	UI.lbl(pname_row, pname, 19, UITheme.GOLD, false)
	pname_row.add_child(UIIcons.make_element_pill(player_elem, false))
	if arch_name != "": pname_row.add_child(UIIcons.make_pill(arch_name, "flash", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.25), "搭档流派：%s" % arch_name))
	player_bar = StatBarScene.instantiate(); pvv.add_child(player_bar)
	shield_bar = StatBarScene.instantiate(); shield_bar.name = "ShieldBar"; pvv.add_child(shield_bar)
	energy_bar = StatBarScene.instantiate(); energy_bar.name = "EnergyBar"; energy_bar.setup("能量", 0, 1, "EnergyBar"); pvv.add_child(energy_bar)
	player_status_row = UI.flow(pv, 5, 4); player_status_row.name = "PlayerStatusRow"
	player_cd_row = UI.flow(pv, 5, 4); player_cd_row.name = "PlayerCDRow"

	var logp := UI.panel(left_col, "CardPanel", true, true, Vector2.ZERO, true); logp.name = "BattleLogPanel"
	var logv := UI.vbox(logp, 5)
	var log_head := UI.hbox(logv, 8); log_head.name = "BattleLogHeader"
	log_head.add_child(UIIcons.make_section_header("战斗记录", "book-open-variant", UITheme.CYAN, 16))
	UI.spacer(log_head)
	_pb_cue_pill = PanelContainer.new(); _pb_cue_pill.name = "ActionCuePill"; _pb_cue_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pb_cue_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER; log_head.add_child(_pb_cue_pill)
	_pb_cue_label = Label.new(); _pb_cue_label.name = "ActionCue"; _pb_cue_label.custom_minimum_size.x = 232
	_pb_cue_label.mouse_filter = Control.MOUSE_FILTER_IGNORE; _pb_cue_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_pb_cue_label.clip_text = true; _pb_cue_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_pb_cue_label.add_theme_font_size_override("font_size", 13); _pb_cue_pill.add_child(_pb_cue_label); _reset_action_cue()
	logbox = RichTextLabel.new(); logbox.name = "BattleLog"; logbox.bbcode_enabled = false; logbox.scroll_following = true
	logbox.size_flags_vertical = Control.SIZE_EXPAND_FILL; logbox.add_theme_font_size_override("font_size", 14)
	logbox.add_theme_color_override("default_color", UITheme.TEXT); logv.add_child(logbox)

	enemy_card = UI.panel(split, "CardPanel", true, true, Vector2.ZERO, true); enemy_card.name = "EnemyCard"; enemy_card.size_flags_stretch_ratio = 0.94
	var ev := UI.vbox(enemy_card, 8)
	var eh := UI.hbox(ev, 10)
	var mf := UI.portrait_frame(Vector2(112, 112), c.enemy(), "", "", true)
	_pb_enemy_art = mf.get_child(0).get_child(0) as Control; eh.add_child(mf)
	var evv := UI.vbox(eh, 5, true)
	var en_row := UI.hbox(evv, 6)
	_enemy_name_lbl = UI.ellipsis_lbl(en_row, "", 20, UITheme.GOLD); _enemy_name_lbl.name = "EnemyName"
	enemy_badges_row = UI.hbox(en_row, 5)
	evv.add_child(UIIcons.make_weakness_row(c.data.enemy_weaknesses(int(c.enemy().get("id", 0))), player_elem, true))
	enemy_bar = StatBarScene.instantiate(); evv.add_child(enemy_bar)
	tough_bar = StatBarScene.instantiate(); evv.add_child(tough_bar)
	enemy_stats_row = UI.flow(ev, 5, 4); enemy_stats_row.name = "EnemyStatsRow"
	UI.sep(ev)
	var intel_head := UI.hbox(ev, 8)
	intel_head.add_child(UIIcons.make_section_header("敌方行动规则", "eye", UITheme.GOLD, 16))
	UI.spacer(intel_head)
	enemy_parsed_pill_host = UI.hbox(intel_head, 4)
	var rs := UI.scroll_vbox(ev, 6)
	enemy_rules_box = rs[1] as VBoxContainer; enemy_rules_box.name = "EnemyRulesBox"

	var cmd := UI.hbox(root, 8, BoxContainer.ALIGNMENT_CENTER); cmd.name = "CommandRow"
	cmd_points_card = _build_cmd_points_card(); cmd.add_child(cmd_points_card)
	var defs: Array = c.commands(); var engine := c.battle
	var cmd_icons := ["shield", "flash", "sword-cross"]; var cmd_colors := [UITheme.CYAN, UITheme.GREEN, UITheme.RED]
	for i in range(3):
		var cdef: Dictionary = engine.command_def(i + 1) if engine != null else {}
		if cdef.is_empty() and i < defs.size() and defs[i] is Dictionary: cdef = defs[i] as Dictionary
		var b := _build_command_button(str(cdef.get("name", "")), command_sub_label(i + 1, cdef), cmd_icons[i], cmd_colors[i], i + 1)
		cmd.add_child(b); cmd_buttons.append(b)
	action_buttons.append(UI.btn(cmd, "推进一回合", func() -> void: _cmd(0), "AccentButton", Vector2(120, 64)))
	action_buttons.append(UI.btn(cmd, "自动至结束", func() -> void: _cmd(9), "SecondaryButton", Vector2(112, 64)))
	_battle_skip_check = _build_battle_skip_check(); cmd.add_child(_battle_skip_check)
	_pb_float_root = Control.new(); _pb_float_root.name = "BattleActionFeedback"
	_pb_float_root.mouse_filter = Control.MOUSE_FILTER_IGNORE; _pb_float_root.z_index = 10
	add_child(_pb_float_root); _pb_float_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	refresh(); UIMotion.enter_page(self)

func _build_onboarding_bar(root: VBoxContainer) -> void:
	onboarding_bar = PanelContainer.new(); onboarding_bar.name = "OnboardingBanner"
	onboarding_bar.add_theme_stylebox_override("panel", UI.box(UITheme.AZURE_SOFT, Color(UITheme.CYAN, 0.30), 9, 10, 3))
	var h := UI.hbox(onboarding_bar, 8)
	h.add_child(UIIcons.make_icon("information", 15, UITheme.CYAN))
	onboarding_text = UI.ellipsis_lbl(h, "", 12, UITheme.TEXT); onboarding_text.name = "OnboardingText"
	var b := UI.btn(h, "关闭引导", _dismiss_onboarding, "SecondaryButton", Vector2(88, 26))
	b.name = "DismissOnboardingBtn"
	root.add_child(onboarding_bar)
	_refresh_onboarding(c.battle.state if c.battle != null else null)

var _skip_hint_turn := 0

func _refresh_onboarding(s: BattleState) -> void:
	if onboarding_bar == null or c == null or c.run == null: return
	var show_it := not c.onboarding_dismissed and c.run.act == 1 and c.run.current_floor <= 5
	onboarding_bar.visible = show_it
	if not show_it: return
	onboarding_text.text = "引导：本战结束或重试时，可在「战术规则」修改响应和秘纹。"
	if c.run.current_floor != 1 or s == null: return
	onboarding_text.text = "引导：搭档从上到下检查已启用的行动规则，执行第一条满足条件且能释放的技能。"
	if s.turn <= 1: return
	onboarding_text.text = "引导：指令点全战共用。悬停指令点卡片，可查看下令后的能量、护盾和行动顺序。"
	if _skip_hint_turn != 0 and _skip_hint_turn != s.turn: return
	for idx in s.stats.get("rule_stats", {}):
		var st: Dictionary = s.stats.rule_stats[idx]
		if int(st.en_skip) + int(st.cd_skip) == 0: continue
		if GambitEvaluator.is_response(c.battle.rules[int(idx)].cond1): continue
		_skip_hint_turn = s.turn
		onboarding_text.text = "引导：第 %d 条行动规则曾因%s被跳过，搭档会继续检查后面的规则。" % [int(idx) + 1, "能量不足" if int(st.en_skip) > 0 else "技能冷却"]
		break

func _dismiss_onboarding() -> void:
	c.dismiss_onboarding()
	if onboarding_bar != null: onboarding_bar.visible = false

func _build_battle_skip_check() -> Button:
	var sw := Button.new(); sw.name = "BattleSkipCheck"; sw.theme_type_variation = "SecondaryButton"
	sw.text = "跳过战斗演出"; sw.alignment = HORIZONTAL_ALIGNMENT_LEFT; sw.toggle_mode = true
	sw.button_pressed = c.battle_skip_animation; sw.custom_minimum_size = Vector2(166, 64)
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER; sw.focus_mode = Control.FOCUS_ALL
	sw.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; sw.add_theme_font_size_override("font_size", 13)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		sw.add_theme_color_override(key, UITheme.TEXT)
	var ts := UITheme.load_theme()
	sw.add_theme_stylebox_override("pressed", ts.get_stylebox("normal", "SecondaryButton"))
	sw.add_theme_stylebox_override("hover_pressed", ts.get_stylebox("hover", "SecondaryButton"))
	var sp := UI.spacer(sw); sp.name = "SkipSwitchSpacer"
	var th := Control.new(); th.name = "SkipSwitchTrack"; th.mouse_filter = Control.MOUSE_FILTER_IGNORE
	th.custom_minimum_size = Vector2(36, 20); th.anchor_left = 1.0; th.anchor_right = 1.0; th.anchor_top = 0.5; th.anchor_bottom = 0.5
	th.offset_left = -50.0; th.offset_right = -14.0; th.offset_top = -10.0; th.offset_bottom = 10.0; sw.add_child(th)
	var track := Panel.new(); track.name = "Track"; track.mouse_filter = Control.MOUSE_FILTER_IGNORE; track.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var apply_track := func(on: bool) -> void:
		track.add_theme_stylebox_override("panel", UI.box(UITheme.CYAN if on else UITheme.MUTED, Color(UITheme.CYAN, 0.55) if on else Color(UITheme.MUTED, 0.35), 10, 0, 0))
	apply_track.call(sw.button_pressed); th.add_child(track)
	var knob := Panel.new(); knob.name = "Knob"; knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knob.anchor_top = 0.5; knob.anchor_bottom = 0.5; knob.offset_top = -7.0; knob.offset_bottom = 7.0
	knob.add_theme_stylebox_override("panel", UI.box(Color.WHITE, Color(0.14, 0.30, 0.54, 0.22), 7, 0, 0, 1, 1, Color(0.14, 0.30, 0.54, 0.18), 1))
	th.add_child(knob); _place_skip_knob(knob, sw.button_pressed, false)
	sw.toggled.connect(func(on: bool) -> void:
		apply_track.call(on); _place_skip_knob(knob, on, true)
		if c.battle_skip_animation != on: c.set_battle_skip_animation(on)
		if on and _pb_active: stop_battle_playback()
	)
	return sw

func _place_skip_knob(knob: Panel, on: bool, animate: bool) -> void:
	var x := 18.0 if on else 3.0
	var cur := knob.offset_left if knob.has_meta("placed") else x
	if animate and not is_equal_approx(cur, x):
		var tw := knob.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(knob, "offset_left", x, 0.14); tw.parallel().tween_property(knob, "offset_right", x + 14.0, 0.14)
	else:
		knob.offset_left = x; knob.offset_right = x + 14.0
	knob.set_meta("placed", true)

func _build_cmd_points_card() -> PanelContainer:
	var p := UI.panel(null, "", false, false, Vector2(158, 64)); p.name = "CmdPointsCard"
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := UI.vbox(p, 1); v.alignment = BoxContainer.ALIGNMENT_CENTER
	cmd_points_title = UI.lbl(v, "魔王指令点", 12, UITheme.MUTED, false, false, HORIZONTAL_ALIGNMENT_CENTER)
	var vr := UI.hbox(v, 4, BoxContainer.ALIGNMENT_CENTER)
	cmd_points_icon = UIIcons.make_icon("star-four-points", 22, UITheme.GOLD); vr.add_child(cmd_points_icon)
	cmd_points_value = UI.lbl(vr, "1", 26, UITheme.GOLD, false); cmd_points_value.name = "CmdPointsValue"
	return p

func _cmd_points_tip(s: BattleState) -> String:
	var lines: PackedStringArray = ["本战已用尽：本场不会每回合自动补回，仅【重整旗鼓】等效果可恢复。" if s.command_points <= 0 else "魔王指令点：当前剩余 %d（本战有限，不会每回合自动补回，仅【重整旗鼓】等效果可恢复）。" % s.command_points]
	var labels := ["防御", "闪避", "攻击"]
	for i in 3:
		var pv := c.battle.preview_command(i + 1)
		if pv.length() > 80: pv = pv.replace("；速度 ", "\n　　　速度 ")
		if pv != "": lines.append("%s｜%s" % [labels[i], pv])
	return "\n".join(lines)

static func command_sub_label(cmd_id: int, cdef: Dictionary) -> String:
	var en := int(cdef.get("energy_gain", 0))
	match cmd_id:
		1: return "+%d 能 · %d％ 盾 · 减伤 %d％" % [en, int(cdef.get("shield_pct", 0)), int(cdef.get("damage_reduction_pct", 0))]
		2: return "完全闪避 · +%d 能" % int(cdef.get("energy_on_dodge_success", 0))
		3: return "+%d 能 · 下次攻击 +%d％" % [en, int(cdef.get("damage_bonus_pct", 0))]
	return ""

func _build_command_button(title: String, sub: String, icon_name: String, accent: Color, cmd_id: int) -> Button:
	var b := UI.btn(null, "", func() -> void: _cmd(cmd_id), "PrimaryButton", Vector2(198, 64), true)
	b.set_meta("sfx_key", "cmd")
	var pad := MarginContainer.new(); pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 10); pad.add_theme_constant_override("margin_right", 8)
	pad.add_theme_constant_override("margin_top", 6); pad.add_theme_constant_override("margin_bottom", 6); b.add_child(pad)
	var h := UI.hbox(pad, 8); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge := UI.panel(h, "", false, false, Vector2(36, 36)); badge.mouse_filter = Control.MOUSE_FILTER_IGNORE; badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", UI.box(Color(accent, 0.14), Color(accent, 0.35), 999, 4, 4))
	var cc := CenterContainer.new(); cc.mouse_filter = Control.MOUSE_FILTER_IGNORE; badge.add_child(cc)
	cc.add_child(UIIcons.make_icon(icon_name, 20, accent))
	var tv := UI.vbox(h, 1, true); tv.mouse_filter = Control.MOUSE_FILTER_IGNORE; tv.alignment = BoxContainer.ALIGNMENT_CENTER
	UI.lbl(tv, title, 15, Color("#7A4200"), false).mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.ellipsis_lbl(tv, sub, 12, UITheme.MUTED)
	return b

func _cmd(id: int) -> void:
	if not _pb_active and not c._battle_animating: c.submit_command(id)

func _sync_cmd_buttons() -> void:
	var s: BattleState = c.battle.state if c.battle != null else null
	var over := s == null or s.phase != "AWAITING_COMMAND" or c.run.phase != "IN_BATTLE"
	for b in cmd_buttons:
		if not is_instance_valid(b): continue
		b.disabled = s == null or s.command_points <= 0 or over or _pb_active
		b.modulate.a = 0.55 if b.disabled else 1.0
		if b.disabled and b.has_focus(): b.release_focus()
	for b in action_buttons:
		if not is_instance_valid(b): continue
		b.disabled = over or _pb_active
		if b.disabled and b.has_focus(): b.release_focus()

func _set_bar(key: String, bar: Control, lbl: String, cur: int, mx: int, v: String, anim: bool, pct: bool) -> void:
	if bar == null: return
	var sig := "%d|%d|%s" % [cur, mx, v]
	if _sig_bars.get(key, "") == sig: return
	_sig_bars[key] = sig
	bar.setup(lbl, cur, mx, v, false, anim, pct, true)

func refresh() -> void:
	if c.battle == null or c.battle.state == null: return
	var s := c.battle.state
	_refresh_onboarding(s)
	if _pb_active: _sync_cmd_buttons(); return
	var initial := _prev_player_hp < 0; var animate := not initial
	var over := s.phase != "AWAITING_COMMAND" or c.run.phase != "IN_BATTLE"
	_reset_action_cue()
	if cmd_points_card != null and cmd_points_value != null:
		var has_cp := s.command_points > 0 and not over
		var cp_sig := s.command_points * 2 + (1 if has_cp else 0)
		if cp_sig != _sig_cp:
			_sig_cp = cp_sig; cmd_points_value.text = str(s.command_points)
			cmd_points_value.add_theme_color_override("font_color", UITheme.GOLD if has_cp else UITheme.DISABLED)
			if cmd_points_icon != null: cmd_points_icon.add_theme_color_override("font_color", UITheme.GOLD_BRIGHT if has_cp else UITheme.DISABLED)
			cmd_points_card.add_theme_stylebox_override("panel", UI.box(UITheme.GOLD_SOFT if has_cp else Color("#F1F5FA"), UITheme.GOLD_BRIGHT if has_cp else Color("#CFDCEB"), 12, 10, 4, 2))
			var spent := s.command_points <= 0
			if cmd_points_title != null:
				cmd_points_title.text = "本战已用尽" if spent else "魔王指令点"
				cmd_points_title.add_theme_color_override("font_color", UITheme.RED if spent else UITheme.MUTED)
		cmd_points_card.tooltip_text = _cmd_points_tip(s)
	_sync_cmd_buttons()
	_set_bar("hp", player_bar, "HP", s.player_hp, s.player_max_hp, "HpBar", animate, true)
	_set_bar("sh", shield_bar, "护盾", s.player_shield, maxi(s.player_max_hp, maxi(1, s.player_shield)), "ShieldBar", animate, false)
	_set_bar("en", energy_bar, "能量", s.player_energy, s.player_en_max, "EnergyBar", animate, true)
	_refresh_player_status(s); _refresh_player_cds(s); _refresh_enemy_panel(s, animate)
	var log_len := s.battle_log.size()
	if not initial:
		if _prev_enemy_hp >= 0 and s.enemy_hp < _prev_enemy_hp: UISfx.play("hit"); UIMotion.shake_hit(enemy_card, 10.0)
		if _prev_player_hp >= 0 and s.player_hp < _prev_player_hp: UISfx.play("enemy_hit"); UIMotion.shake_hit(player_card, 10.0)
		if s.staggered and not _prev_staggered: UISfx.play("stagger"); UIMotion.shake_hit(enemy_card, 14.0, Color(1.0, 0.88, 0.65, 1.0))
	var start_i := _prev_log_count if _prev_log_count >= 0 and _prev_log_count <= log_len else 0
	var dodged := false; var used_cmd := false
	for i in range(start_i, log_len):
		var et := str(s.battle_log[i].type)
		if et == "ENEMY_DODGED": dodged = true
		elif et == "COMMAND_USED": used_cmd = true
	if dodged: UISfx.play("dodge"); UIMotion.pulse_node(player_card, Color(0.85, 1.0, 0.90, 1.0))
	if used_cmd: UISfx.play("cmd")
	_prev_player_hp = s.player_hp; _prev_enemy_hp = s.enemy_hp; _prev_staggered = s.staggered; _prev_log_count = log_len
	if _rendered_log_count < 0 or log_len < _rendered_log_count:
		logbox.clear(); _rendered_log_count = 0
	for i in range(_rendered_log_count, log_len): _append_log_event(s.battle_log[i])
	_rendered_log_count = log_len

func _log_color(ev: BattleEvent) -> Color:
	var t := str(ev.type)
	if t.begins_with("TURN_") or t == "BATTLE_START" or t == "BATTLE_END": return LOG_NEUTRAL_COLOR
	if t.begins_with("COMMAND") or t == "ELEMENT_SYNERGY" or bool(ev.data.get("command_related", false)): return LOG_COMMAND_COLOR
	if t == "ENEMY_DODGED": return LOG_COMMAND_COLOR if bool(ev.data.get("from_command", false)) else LOG_PLAYER_COLOR
	if t.begins_with("ENEMY") or t == "STAGGER_TRIGGERED" or t == "STAGGER_RECOVERED" or t == "REFLECT_DAMAGE": return LOG_ENEMY_COLOR
	return LOG_PLAYER_COLOR

func _append_log_event(ev: BattleEvent) -> void:
	if ev == null: return
	var txt := ev.format(); var fb := str(ev.data.get("command_feedback", ""))
	var t := str(ev.type)
	var seq := maxi(1, int(ev.data.get("seq", 1))) if (t == "ENEMY_ACTION" or (t == "PLAYER_SKILL" and bool(ev.data.get("primary_action", false)))) else 0
	if seq > 0:
		logbox.push_color(LOG_ENEMY_COLOR if t.begins_with("ENEMY") else LOG_PLAYER_COLOR); logbox.push_bold()
		logbox.add_text("%s%d " % [LOG_PRIMARY_MARK, seq]); logbox.pop(); logbox.pop()
	logbox.push_color(_log_color(ev)); logbox.add_text(txt.trim_suffix(fb)); logbox.pop()
	if fb != "": logbox.push_color(LOG_COMMAND_COLOR); logbox.push_bold(); logbox.add_text(fb); logbox.pop(); logbox.pop()
	logbox.add_text("\n")

func _set_cue_text(text: String, focus: String) -> void:
	_pb_cue_pill.visible = text != ""
	if text == "": return
	_pb_cue_label.text = text
	var ac := UITheme.YELLOW if focus == ActionFeedback.FOCUS_PLAYER else (LOG_ENEMY_COLOR if focus == ActionFeedback.FOCUS_ENEMY else UITheme.TEXT)
	var bg := UITheme.GOLD_SOFT if focus == ActionFeedback.FOCUS_PLAYER else (UITheme.RED_SOFT if focus == ActionFeedback.FOCUS_ENEMY else UITheme.AZURE_SOFT)
	_pb_cue_pill.add_theme_stylebox_override("panel", UI.box(bg, Color(ac, 0.45), 999, 9, 2))
	_pb_cue_label.add_theme_color_override("font_color", ac); _pb_cue_pill.tooltip_text = text

func _reset_action_cue() -> void: _pb_cue_pill.hide()

func _add_pill(row: Control, text: String, icon: String, bg: Color, fg: Color, ba: float, tip: String) -> void:
	row.add_child(UIIcons.make_pill(text, icon, bg, fg, Color(fg, ba), tip))

func _refresh_player_status(s: BattleState) -> void:
	if player_status_row == null: return
	var mods: BattleModifiers = c.battle.modifiers if c.battle != null else null
	var eff_atk := mods.player_atk(s.player_atk, s) if mods != null else s.player_atk
	var eff_def := mods.player_def(s.player_def, s) if mods != null else s.player_def
	var eff_spd := mods.player_spd(s.player_spd, s) if mods != null else s.player_spd
	var pid := s.partner_id if s.partner_id != "" else c.current_partner_id()
	var low_hp := mods != null and mods.has(23) and s.player_hp * 100 < s.player_max_hp * 50
	var sig := "%s|%d|%d|%d|%d|%d|%d|%d|%s|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d" % [
		pid, eff_atk, eff_def, eff_spd, s.player_crit, s.player_critdmg,
		int(s.guard_active) * 1000 + s.guard_reduction_pct, int(s.dodge_ready), s.dodge_source, s.dodge_energy_reward,
		int(s.attack_cmd_ready), s.field_turns, s.flash_stacks, s.empowered_basic_hits,
		s.player_atk_buff_turns * 1000 + s.player_atk_buff_pct, s.next_ult_bonus_pct, s.tornado_turns, s.wind_fury_turns,
		s.player_reflect_turns * 1000 + s.player_reflect_pct, int(s.force_crit_next) * 1000 + s.next_attack_pen,
		int(s.bond_guard_active_this_turn), s.skill_damage_bonus,
		s.player_def_buff_turns * 1000 + s.player_def_buff_pct, s.player_spd_buff_turns * 1000 + s.player_spd_buff_val,
		s.element_dmg_buff_turns * 1000 + s.element_dmg_buff_pct, s.next_attack_crit_bonus, s.next_attack_bonus_dmg_pct,
		s.next_attack_extra_toughness, s.self_taken_up_turn, int(s.heal_half), int(low_hp),
		(int(mods.seize_ready) * 100 + mods.next_response_amp + mods.temp_dmg_bonus * 1000 + mods.temp_dmg_reduce * 10000 + mods.memory_seen * 100000) if mods != null else 0,
		int(mods.has(26)) if mods != null else 0]
	if sig == _sig_pstatus: return
	_sig_pstatus = sig; UI.clear(player_status_row)
	var any := false
	_add_pill(player_status_row, "攻 %d" % eff_atk, "sword-cross", UITheme.RED_SOFT, UITheme.RED, 0.28, "攻击力 %d（基础 %d）\n暴击 %d％ / 暴伤 %d％" % [eff_atk, c.run.atk, s.player_crit, s.player_critdmg])
	_add_pill(player_status_row, "防 %d" % eff_def, "shield", UITheme.AZURE_SOFT, UITheme.CYAN, 0.28, "防御力 %d（基础 %d）\n与减伤状态共同决定最终承伤。" % [eff_def, c.run.def])
	_add_pill(player_status_row, "速 %d" % eff_spd, "flash", UITheme.GOLD_SOFT, UITheme.GOLD, 0.28, "速度 %d（基础 %d）\n速度较快者先手（同速我方先手）；按速比每回合最多行动 3 次（较慢者穿插于前两次之间）。" % [eff_spd, c.run.spd])
	if s.guard_active: any = true; _add_pill(player_status_row, "防御指令 -%d％" % s.guard_reduction_pct, "shield", UITheme.AZURE_SOFT, UITheme.CYAN, 0.30, "【增益】魔王防御指令生效中：本回合受到的伤害降低 %d％（减伤乘区，最低仍保留 1 点）。" % s.guard_reduction_pct)
	if s.dodge_ready: any = true; _add_pill(player_status_row, "闪避指令" if s.dodge_source == "command" else "闪避", "flash", UITheme.GREEN_SOFT, UITheme.GREEN, 0.30, "【增益】完全闪避敌方下一次完整攻击；成功闪避回复 %d 点能量。" % s.dodge_energy_reward)
	if s.attack_cmd_ready: any = true; _add_pill(player_status_row, "攻击指令", "sword-cross", UITheme.GOLD_SOFT, UITheme.GOLD, 0.30, "【增益】下一次我方攻击技能最终伤害 +%d％（消耗后解除）。" % int(c.battle.command_def(3).damage_bonus_pct))
	if s.field_turns > 0:
		any = true; var fm: Array = FIELD_META.get(pid, ["领域 %d回合", "【增益】领域展开中（剩余 %d 回合）。"]) as Array
		_add_pill(player_status_row, str(fm[0]) % s.field_turns, "lightning-bolt", UITheme.AZURE_SOFT, UITheme.CYAN, 0.30, str(fm[1]) % s.field_turns)
	if s.flash_stacks > 0 and pid != "xiaohe":
		any = true; var sm: Array = STACK_META.get(pid, ["印记 ×%d", "【增益】印记堆叠中（%d 层）。"]) as Array
		_add_pill(player_status_row, str(sm[0]) % s.flash_stacks, "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD, 0.30, str(sm[1]) % s.flash_stacks)
	if pid == "xiaohe":
		any = true; _add_pill(player_status_row, "心花弩匣 %d/6" % s.flash_stacks, "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD, 0.30, "【增益】心花弩匣当前弹药 %d/6：普攻消耗弹药并强化箭矢，耗尽后需要重新装填。" % s.flash_stacks)
		if s.empowered_basic_hits > 0: _add_pill(player_status_row, "强化弩箭 ×%d" % s.empowered_basic_hits, "flash", UITheme.GOLD_SOFT, UITheme.GOLD, 0.30, "【增益】强化弩箭剩余 %d 次：下一次普通攻击附带额外倍率与削韧。" % s.empowered_basic_hits)
		if s.player_atk_buff_turns > 0: _add_pill(player_status_row, "零食增攻 +%d％(%d回合)" % [s.player_atk_buff_pct, s.player_atk_buff_turns], "sword-cross", Color("#FFF0E8"), Color("#C25A12"), 0.32, "【增益】零食投喂：我方攻击力 +%d％（剩余 %d 回合）。" % [s.player_atk_buff_pct, s.player_atk_buff_turns])
	if pid == "caramel" and s.next_ult_bonus_pct > 0: any = true; _add_pill(player_status_row, "聚光绝招 +%d％" % s.next_ult_bonus_pct, "star-four-points", Color("#F5EBFF"), Color("#7C3AED"), 0.30, "【增益】聚光舞台：下一次绝招最终伤害 +%d％。" % s.next_ult_bonus_pct)
	if pid == "chitose" and s.player_atk_buff_turns > 0: any = true; _add_pill(player_status_row, "织浪增攻 +%d％(%d回合)" % [s.player_atk_buff_pct, s.player_atk_buff_turns], "sword-cross", Color("#E0F2FE"), Color("#0284C7"), 0.30, "【增益】织浪成衣：我方攻击力 +%d％（剩余 %d 回合）。" % [s.player_atk_buff_pct, s.player_atk_buff_turns])
	if pid == "natsuka":
		if s.tornado_turns > 0: any = true; _add_pill(player_status_row, "青岚龙卷 %d回合" % s.tornado_turns, "lightning-bolt", Color("#E6F7F7"), Color("#0E7490"), 0.30, "【增益】青岚龙卷持续中（剩余 %d 回合）：每回合末对敌方造成风属性持续伤害。" % s.tornado_turns)
		if s.wind_fury_turns > 0: any = true; _add_pill(player_status_row, "风怒 %d回合" % s.wind_fury_turns, "flash", UITheme.GOLD_SOFT, UITheme.GOLD, 0.30, "【增益】风怒（剩余 %d 回合）：最终伤害 +30％、速度 +4，每回合初额外回复 15 能量。" % s.wind_fury_turns)
	if s.player_reflect_turns > 0: any = true; _add_pill(player_status_row, "反伤 %d回合" % s.player_reflect_turns, "auto-fix", Color("#F0EBFF"), Color("#6C5CE7"), 0.30, "【增益】铁壁反击（剩余 %d 回合）：受击时反弹受击前伤害的 %d％。" % [s.player_reflect_turns, maxi(40, s.player_reflect_pct)])
	if s.force_crit_next or s.next_attack_pen > 0: any = true; _add_pill(player_status_row, "必暴破甲", "sword-cross", UITheme.GOLD_SOFT, UITheme.GOLD, 0.30, "【增益】声东击西生效中：下一次攻击无视 %d％ 防御且必定暴击。" % maxi(60, s.next_attack_pen))
	if s.bond_guard_active_this_turn: any = true; _add_pill(player_status_row, "羁绊守护", "account-heart", UITheme.GREEN_SOFT, UITheme.GREEN, 0.30, "【增益】羁绊守护生效中：本回合受到致命伤害时保留 1 点 HP。")
	if mods != null:
		if mods.temp_dmg_bonus > 0: any = true; _add_pill(player_status_row, "夜谈增伤 +%d％" % mods.temp_dmg_bonus, "star-four-points", UITheme.AZURE_SOFT, UITheme.CYAN, 0.30, "【增益】营火夜谈效果：本场战斗所有攻击最终伤害 +%d％。" % mods.temp_dmg_bonus)
		if mods.temp_dmg_reduce > 0: any = true; _add_pill(player_status_row, "处方减伤 -%d％" % mods.temp_dmg_reduce, "heart-pulse", UITheme.AZURE_SOFT, UITheme.CYAN, 0.30, "【增益】营火处方效果：本场战斗受到的最终伤害 -%d％。" % mods.temp_dmg_reduce)
		if mods.memory_bonus() > 0: any = true; _add_pill(player_status_row, "记忆馈赠 +%d％" % mods.memory_bonus(), "book-open-variant", UITheme.AZURE_SOFT, UITheme.CYAN, 0.30, "【增益】白色房间记忆馈赠（已解析 %d 条规则）：终伤 +%d％、受伤 -%d％。" % [mods.memory_seen, mods.memory_bonus(), mods.memory_reduce()])
		if s.skill_damage_bonus > 0:
			any = true; _add_pill(player_status_row, ("引雷增伤 +%d％" if pid == "laru" else "下击增伤 +%d％") % s.skill_damage_bonus, "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD, 0.30, ("【增益】引雷点刺：下一次主动或[响应]攻击最终伤害 +%d％。" if pid == "laru" else "【增益】下一次主动攻击最终伤害 +%d％。") % s.skill_damage_bonus)
		if mods.seize_ready: any = true; _add_pill(player_status_row, "抓住时机", "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD, 0.30, "【增益】成功响应触发：下一次攻击必定暴击且暴伤 +%d％。" % (mods.lv(17) * 20))
		if mods.next_response_amp > 0: any = true; _add_pill(player_status_row, "超导引流", "flash", UITheme.AZURE_SOFT, UITheme.CYAN, 0.30, "【增益】本回合下一次[响应]耗能 -20，最终效果 +25％。")
		if low_hp: any = true; _add_pill(player_status_row, "背水一战", "heart-pulse", Color("#FFF0E6"), Color("#C45100"), 0.30, "【增益】HP 低于 50％ 生效：攻击、防御、速度提升 +%d％。" % (mods.lv(23) * 20))
		if mods.has(26): any = true; _add_pill(player_status_row, "猩红契约", "heart-pulse", Color("#FFF0F3"), UITheme.RED, 0.30, "【增益】珀尔娜的猩红契约：全攻击终伤 +35％，每回合初扣 5％ 当前HP并回 15 能量。")
	if s.player_def_buff_turns > 0: any = true; _add_pill(player_status_row, "防御提升 +%d％(%d回合)" % [s.player_def_buff_pct, s.player_def_buff_turns], "shield", UITheme.AZURE_SOFT, UITheme.CYAN, 0.30, "【增益】地属性破韧效果：我方防御力 +%d％（剩余 %d 回合）。" % [s.player_def_buff_pct, s.player_def_buff_turns])
	if s.player_spd_buff_turns > 0: any = true; _add_pill(player_status_row, "迅风 速+%d(%d回合)" % [s.player_spd_buff_val, s.player_spd_buff_turns], "flash", UITheme.GOLD_SOFT, UITheme.GOLD, 0.30, "【增益】风属性破韧效果：我方速度 +%d（剩余 %d 回合）。" % [s.player_spd_buff_val, s.player_spd_buff_turns])
	if s.player_atk_buff_turns > 0 and pid != "xiaohe" and pid != "chitose": any = true; _add_pill(player_status_row, "攻击增益 +%d％(%d回合)" % [s.player_atk_buff_pct, s.player_atk_buff_turns], "sword-cross", Color("#FFF0E8"), Color("#C25A12"), 0.32, "【增益】我方攻击力 +%d％（剩余 %d 回合）。" % [s.player_atk_buff_pct, s.player_atk_buff_turns])
	if s.element_dmg_buff_turns > 0: any = true; _add_pill(player_status_row, "属性增伤 +%d％(%d回合)" % [s.element_dmg_buff_pct, s.element_dmg_buff_turns], "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD, 0.30, "【增益】属性增伤：我方最终伤害 +%d％（剩余 %d 回合）。" % [s.element_dmg_buff_pct, s.element_dmg_buff_turns])
	if s.next_attack_crit_bonus > 0: any = true; _add_pill(player_status_row, "下击暴击 +%d％" % s.next_attack_crit_bonus, "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD, 0.30, "【增益】下一次攻击暴击率 +%d％（魔王指令协同 · 光）。" % s.next_attack_crit_bonus)
	if s.next_attack_bonus_dmg_pct > 0: any = true; _add_pill(player_status_row, "下击终伤 +%d％" % s.next_attack_bonus_dmg_pct, "sword-cross", UITheme.GOLD_SOFT, UITheme.GOLD, 0.30, "【增益】下一次攻击最终伤害 +%d％（魔王指令协同）。" % s.next_attack_bonus_dmg_pct)
	if s.next_attack_extra_toughness > 0: any = true; _add_pill(player_status_row, "下击削韧 +%d" % s.next_attack_extra_toughness, "lightning-bolt", UITheme.GOLD_SOFT, UITheme.GOLD, 0.30, "【增益】下一次攻击额外削韧 +%d（魔王指令协同 · 地）。" % s.next_attack_extra_toughness)
	if s.self_taken_up_turn > 0: any = true; _add_pill(player_status_row, "易伤 +%d％" % s.self_taken_up_turn, "alert-circle", UITheme.RED_SOFT, UITheme.RED, 0.32, "【减益】过载反噬：本回合自身受到的伤害提高 %d％。" % s.self_taken_up_turn)
	if s.heal_half: any = true; _add_pill(player_status_row, "治疗减半", "alert-circle", UITheme.RED_SOFT, UITheme.RED, 0.32, "【减益】背水一战代价：战斗中受到的所有生命回复效果减半。")
	if not any: _add_pill(player_status_row, "无状态", "star-four-points", UITheme.SUB, UITheme.MUTED, 0.18, "当前无生效中的增益或减益效果。")

func _refresh_player_cds(s: BattleState) -> void:
	if player_cd_row == null: return
	var pid := s.partner_id if s.partner_id != "" else c.current_partner_id()
	var ids: Array[int] = [1, 2, 3]
	var extras: Array = s.extra_skill_ids if not s.extra_skill_ids.is_empty() else (c.run.equipped_extra_skills if c.run != null else [])
	for v in extras:
		var xid := int(v)
		if xid > 0 and not ids.has(xid): ids.append(xid)
	var parts: PackedStringArray = [pid, str(s.player_energy), str(s.player_en_max)]
	for sid in ids: parts.append("%d:%d" % [sid, int(s.player_cd.get(sid, s.player_cd.get(str(sid), 0)))])
	var sig := "|".join(parts)
	if sig == _sig_pcd: return
	_sig_pcd = sig; UI.clear(player_cd_row)
	var lead := UI.lbl(player_cd_row, "技能CD", 12, UITheme.MUTED, false)
	lead.mouse_filter = Control.MOUSE_FILTER_IGNORE; lead.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for sid in ids:
		var sk := c.data.skill_for_partner(pid, sid)
		var cd_rem := int(s.player_cd.get(sid, s.player_cd.get(str(sid), 0)))
		var base_cd := int(sk.get("cd", 0))
		var sname := str(sk.get("name", GambitFormatter.skill_name(c.data, sid, pid)))
		var slabel := GambitFormatter.skill_label(c.data, sid, pid)
		var sdesc := str(sk.get("desc", "")).replace("%", "％")
		if cd_rem <= 0:
			if sid == 3 and s.player_energy < s.player_en_max:
				var need := s.player_en_max - s.player_energy
				var tip := "%s｜冷却已就绪（基础CD %d），但绝招需能量满方可释放：当前能量 %d/%d，还差 %d 点。\n%s" % [slabel, base_cd, s.player_energy, s.player_en_max, need, sdesc]
				_add_pill(player_cd_row, "%s · 差 %d 能" % [sname, need], "lightning-bolt", UITheme.GOLD_SOFT, UITheme.GOLD, 0.30, tip)
			else:
				var tip := "%s｜冷却已就绪（基础CD %d），非绝招无需满能量。\n%s" % [slabel, base_cd, sdesc]
				if sid == 3: tip = "%s｜冷却已就绪且能量已满（%d/%d），可释放绝招。\n%s" % [slabel, s.player_energy, s.player_en_max, sdesc]
				_add_pill(player_cd_row, "%s · 已就绪" % sname, "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN, 0.30, tip)
		else:
			_add_pill(player_cd_row, "%s · CD %d" % [sname, cd_rem], "timer-outline", Color("#FFF0E6"), Color("#C45100"), 0.35, "%s｜冷却中：剩余 %d 回合（基础CD %d）\n%s" % [slabel, cd_rem, base_cd, sdesc])

func _refresh_enemy_panel(s: BattleState, animate: bool) -> void:
	var ed := c.enemy(); var pid := s.partner_id if s.partner_id != "" else c.current_partner_id()
	_set_bar("ehp", enemy_bar, "敌方HP", s.enemy_hp, s.enemy_max_hp, "EnemyHpBar", animate, true)
	_set_bar("tgh", tough_bar, "韧性", s.toughness, 100, "StaggeredBar" if s.staggered else "ToughnessBar", animate, true)
	if _enemy_name_lbl != null and _enemy_name_lbl.text != s.enemy_name: _enemy_name_lbl.text = s.enemy_name
	var tier := int(ed.get("tier", ed.get("rank", 1)))
	var bsig := "%d|%d" % [tier, int(s.staggered)]
	if bsig != _sig_ebadge:
		_sig_ebadge = bsig; UI.clear(enemy_badges_row)
		enemy_badges_row.add_child(UIIcons.make_pill(GambitFormatter.enemy_tier_label(tier), "crown" if tier >= 2 else "shield", UITheme.RED_SOFT if tier >= 3 else (UITheme.GOLD_SOFT if tier == 2 else UITheme.AZURE_SOFT), UITheme.RED if tier >= 3 else (UITheme.GOLD if tier == 2 else UITheme.CYAN)))
		enemy_badges_row.add_child(UIIcons.make_pill("失衡！受伤+50％", "flash", UITheme.RED_SOFT, UITheme.RED) if s.staggered else UIIcons.make_pill("稳定", "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))
	var vega_ult := c.battle != null and c.battle.modifiers != null and c.battle.modifiers.employee_ult_id == 4
	var esig := "%s|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d" % [
		pid, s.enemy_atk, s.enemy_def, s.enemy_spd, int(s.staggered), s.enemy_vuln_pct, s.enemy_vuln_turns,
		s.enemy_soak_turns, s.enemy_next_attack_reduce, s.enemy_atk_buff_pct, s.enemy_atk_buff_turns,
		s.enemy_reduce_pct, s.enemy_reduce_turns, s.enemy_reflect_pct, s.enemy_reflect_turns,
		s.enemy_charge_turns, int(vega_ult), s.enemy_burn_turns, s.enemy_burn_dmg, s.enemy_def_reduce_pct, s.enemy_def_reduce_turns]
	if esig != _sig_estats:
		_sig_estats = esig; UI.clear(enemy_stats_row)
		_add_pill(enemy_stats_row, "攻 %d" % s.enemy_atk, "sword-cross", UITheme.RED_SOFT, UITheme.RED, 0.28, "敌方攻击力 %d（基础 %d）\n攻击增益与蓄力会进一步提升实际伤害。" % [s.enemy_atk, int(ed.get("atk", s.enemy_atk))])
		_add_pill(enemy_stats_row, "防 %d" % s.enemy_def, "shield", UITheme.AZURE_SOFT, UITheme.CYAN, 0.28, "敌方防御力 %d（基础 %d）\n减伤状态会进一步降低其受到的伤害。" % [s.enemy_def, int(ed.get("def", s.enemy_def))])
		_add_pill(enemy_stats_row, "速 %d" % s.enemy_spd, "flash", UITheme.GOLD_SOFT, UITheme.GOLD, 0.28, "敌方速度 %d（基础 %d）\n影响行动顺序与先手判定。" % [s.enemy_spd, int(ed.get("spd", s.enemy_spd))])
		var any := false
		if s.staggered: any = true; _add_pill(enemy_stats_row, "失衡", "flash", UITheme.RED_SOFT, UITheme.RED, 0.32, "【减益】韧性已击破：敌方陷入失衡，跳过本回合行动且受到的所有伤害 +50％。")
		if s.enemy_vuln_turns > 0: any = true; _add_pill(enemy_stats_row, "易伤 +%d％(%d回合)" % [s.enemy_vuln_pct, s.enemy_vuln_turns], "alert-circle", UITheme.RED_SOFT, UITheme.RED, 0.32, "【减益】易伤：受到全部伤害提升 %d％（剩余 %d 回合）。" % [s.enemy_vuln_pct, s.enemy_vuln_turns])
		if s.enemy_soak_turns > 0: any = true; _add_pill(enemy_stats_row, "水浸 %d回合" % s.enemy_soak_turns, "water", UITheme.AZURE_SOFT, UITheme.CYAN, 0.30, "【减益】水浸（剩余 %d 回合）：受到伤害 +15％、受到削韧 +40％。" % s.enemy_soak_turns)
		if s.enemy_next_attack_reduce > 0: any = true; _add_pill(enemy_stats_row, "虚弱 -%d％" % s.enemy_next_attack_reduce, "arrow-down-bold", UITheme.AZURE_SOFT, UITheme.CYAN, 0.30, "【减益】%s：敌方下一次攻击最终伤害降低 %d％。" % [("风向观测减伤" if pid == "natsuka" else ("雷幕护壁减伤" if pid == "laru" else "敌攻压制")), s.enemy_next_attack_reduce])
		if s.enemy_atk_buff_turns > 0: any = true; _add_pill(enemy_stats_row, "增攻 +%d％(%d回合)" % [s.enemy_atk_buff_pct, s.enemy_atk_buff_turns], "sword-cross", Color("#FFF0E8"), Color("#C25A12"), 0.32, "【增益】敌方攻击力提升 +%d％（剩余 %d 回合）。可被净空驱散或净蚀突刺驱散。" % [s.enemy_atk_buff_pct, s.enemy_atk_buff_turns])
		if s.enemy_reduce_turns > 0: any = true; _add_pill(enemy_stats_row, "减伤 %d％(%d回合)" % [s.enemy_reduce_pct, s.enemy_reduce_turns], "shield", UITheme.AZURE_SOFT, UITheme.CYAN, 0.30, "【增益】敌方受到的伤害降低 %d％（剩余 %d 回合）。可被驱散。" % [s.enemy_reduce_pct, s.enemy_reduce_turns])
		if s.enemy_reflect_turns > 0: any = true; _add_pill(enemy_stats_row, "反伤 %d％(%d回合)" % [s.enemy_reflect_pct, s.enemy_reflect_turns], "auto-fix", Color("#F0EBFF"), Color("#6C5CE7"), 0.30, "【增益】敌方反弹受到伤害的 %d％（剩余 %d 回合）。可被驱散。" % [s.enemy_reflect_pct, s.enemy_reflect_turns])
		if s.enemy_charge_turns > 0: any = true; _add_pill(enemy_stats_row, "蓄力(%d回合)" % s.enemy_charge_turns, "lightning-bolt", UITheme.GOLD_SOFT, UITheme.GOLD, 0.30, "【增益】敌方处于蓄力状态（剩余 %d 回合），下次攻击威力提高。" % s.enemy_charge_turns)
		if vega_ult: any = true; _add_pill(enemy_stats_row, "全知降攻 -15％", "eye", UITheme.AZURE_SOFT, UITheme.CYAN, 0.30, "【减益】维嘉尔【全知镜域】生效：敌方攻击力降低 15％。")
		if s.enemy_burn_turns > 0: any = true; _add_pill(enemy_stats_row, "灼烧 %d回合" % s.enemy_burn_turns, "fire", Color("#FFF0E6"), Color("#C45100"), 0.32, "【减益】灼烧（剩余 %d 回合）：每回合末造成 %d 点火焰伤害。" % [s.enemy_burn_turns, s.enemy_burn_dmg])
		if s.enemy_def_reduce_turns > 0: any = true; _add_pill(enemy_stats_row, "破防 -%d％(%d回合)" % [s.enemy_def_reduce_pct, s.enemy_def_reduce_turns], "arrow-down-bold", UITheme.RED_SOFT, UITheme.RED, 0.32, "【减益】破防：敌方防御力降低 %d％（剩余 %d 回合）。" % [s.enemy_def_reduce_pct, s.enemy_def_reduce_turns])
		if not any: _add_pill(enemy_stats_row, "无状态", "star-four-points", UITheme.SUB, UITheme.MUTED, 0.18, "敌方当前无生效中的增益或减益效果。")
	var rules_arr: Array = ed.get("rules", []) as Array
	var seen_meta: Array = c.tower.meta.enemy_seen_rules.get(str(s.enemy_id), []) as Array
	var rparts: PackedStringArray = [str(s.enemy_id)]
	var parsed := 0
	for i in range(rules_arr.size()):
		var rev := seen_meta.has(i) or s.newly_seen_enemy_rules.has(str(i))
		if rev: parsed += 1
		rparts.append("%d:%d" % [int(rev), int(s.enemy_rule_cd[i]) if i < s.enemy_rule_cd.size() else 0])
	var rsig := "|".join(rparts)
	if rsig == _sig_erules: return
	_sig_erules = rsig
	UI.clear(enemy_parsed_pill_host)
	enemy_parsed_pill_host.add_child(UIIcons.make_pill("已解析 %d / %d" % [parsed, rules_arr.size()], "book-open-variant", UITheme.AZURE_SOFT, UITheme.CYAN))
	UI.clear(enemy_rules_box)
	for i in range(rules_arr.size()):
		var r: Dictionary = rules_arr[i] as Dictionary
		var rev := seen_meta.has(i) or s.newly_seen_enemy_rules.has(str(i))
		var row := UI.panel(enemy_rules_box, "SubPanel", true)
		var rv := UI.vbox(row, 3); var th := UI.hbox(rv, 6)
		th.add_child(UIIcons.make_icon("check-circle" if rev else "lock", 16, UITheme.GREEN if rev else UITheme.MUTED))
		UI.lbl(th, "[%d] %s" % [i + 1, GambitFormatter.enemy_rule_text(c.data, s.enemy_id, r)] if rev else "[%d] [未解析] ？？？ → ？？？" % (i + 1), 14, UITheme.TEXT if rev else UITheme.MUTED, true, true)
		if rev:
			var bcd := int(r.get("cd", 0)); var cdr := int(s.enemy_rule_cd[i]) if i < s.enemy_rule_cd.size() else 0
			if cdr <= 0: _add_pill(th, "已就绪", "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN, 0.30, "敌方该规则技能冷却已就绪（基础CD %d），满足条件时将优先触发。" % bcd)
			else: _add_pill(th, "CD %d" % cdr, "timer-outline", UITheme.RED_SOFT, UITheme.RED, 0.32, "冷却中：还需 %d 回合后该规则技能才可再次触发（基础CD %d）。" % [cdr, bcd])
			var desc := GambitFormatter.enemy_action_summary(c.data, int(r.get("action_id", -1)))
			if desc != "": UI.lbl(rv, "效果：%s" % desc, 12, UITheme.MUTED)
	var def_id := int(ed.get("default_action_id", 0))
	var dc := UI.panel(enemy_rules_box, "SubPanel", true); var dv := UI.vbox(dc, 2); var dh := UI.hbox(dv, 6)
	dh.add_child(UIIcons.make_icon("sword-cross", 15, UITheme.MUTED))
	UI.lbl(dh, "[默认行动] → 【%s】" % GambitFormatter.enemy_action_name(c.data, def_id), 13, UITheme.MUTED, false, true)
	_add_pill(dh, "已就绪", "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN, 0.25, "无冷却默认行动：当上方所有条件规则均未触发时执行。")
	var dd := GambitFormatter.enemy_action_summary(c.data, def_id)
	if dd != "": UI.lbl(dv, "效果：%s" % dd, 12, UITheme.MUTED)

func _overlay() -> void: show_result_overlay()

func show_result_overlay() -> void:
	if _overlay_shown: return
	_overlay_shown = true
	var win := c.run.phase == "LOOT_DRAFT" or c.run.phase == "RUN_VICTORY"
	UISfx.play("victory" if win else "defeat")
	var sh := UI.overlay_shell(self, "Result", 600.0 if win else 720.0)
	var v := sh["body"] as VBoxContainer; v.add_theme_constant_override("separation", 8)
	var tr := UI.hbox(v, 8, BoxContainer.ALIGNMENT_CENTER)
	tr.add_child(UIIcons.make_icon("trophy" if win else "skull", 34, UITheme.GOLD if win else UITheme.RED))
	UI.lbl(tr, "战斗胜利！" if win else "战斗失败", 28, UITheme.GOLD if win else UITheme.RED, false, false, HORIZONTAL_ALIGNMENT_CENTER)
	if win:
		_build_victory_summary(v)
		UI.btn(v, "查看结局" if c.run.phase == "RUN_VICTORY" else "领取战利品 / 继续前进",
			func() -> void: (c.finish_run() if c.run.phase == "RUN_VICTORY" else c.show_loot()), "AccentButton", Vector2(280, 46))
	else:
		_build_defeat_summary(v)
		var btns := UI.hbox(v, 12, BoxContainer.ALIGNMENT_CENTER); btns.name = "DefeatActions"
		var rb := UI.btn(btns, "调整战术重试", func() -> void: c.retry_battle(), "AccentButton", Vector2(240, 44), true); rb.name = "RetryButton"
		rb.tooltip_text = "零消耗回到战前调整规则重新挑战（注意：本局发生战败/重试将无法达成无重试特殊结局）"
		var ab := UI.btn(btns, "放弃撤离", func() -> void: c.request_abandon_run(), "DangerButton", Vector2(160, 44)); ab.name = "AbandonButton"

func _defeat_box(parent: VBoxContainer, title: String, icon: String, ac: Color, bg: Color) -> VBoxContainer:
	var p := PanelContainer.new(); p.name = "Defeat" + title; p.add_theme_stylebox_override("panel", UI.box(bg, Color(ac, 0.35), 10, 12, 6)); parent.add_child(p)
	var h := UI.hbox(p, 8); h.add_child(UIIcons.make_icon(icon, 16, ac))
	var v := UI.vbox(h, 3, true); UI.lbl(v, title, 13, ac, false)
	return v

func _build_defeat_summary(v: VBoxContainer) -> void:
	var st: Dictionary = c.tower.last_battle_stats if c.tower != null else {}
	var s: BattleState = c.battle.state if c.battle != null else null
	var ev := _defeat_evidence(s)
	UI.lbl(_defeat_box(v, "失败原因", "alert-circle", UITheme.RED, UITheme.RED_SOFT), _defeat_reason_text(ev), 14, UITheme.TEXT, true, true)
	UI.lbl(_defeat_box(v, "本场摘要", "chart-bar", UITheme.CYAN, UITheme.AZURE_SOFT), _defeat_digest_text(st, s), 14, UITheme.TEXT, true, true)
	var tb := _defeat_box(v, "调整提示", "lightbulb", UITheme.GOLD, UITheme.GOLD_SOFT)
	for t in _defeat_tip_texts(st, s, ev):
		UI.lbl(tb, "· " + t, 14, UITheme.YELLOW, true, true).name = "DefeatTip"

func _defeat_evidence(s: BattleState) -> Dictionary:
	var ev := {"lethal": {}, "kind": "", "last": {}, "guard": false, "default": false, "enemy_name": str(c.battle.enemy.get("name", "")) if c != null and c.battle != null and c.battle.enemy is Dictionary else ""}
	if s == null or s.battle_log == null: return ev
	var turn := 1; var guard_this_turn := false; var last_default := false
	for i in range(s.battle_log.size()):
		var e: BattleEvent = s.battle_log[i]; var et := str(e.type)
		if et == "TURN_START": turn = int(e.data.get("turn", turn)); guard_this_turn = false; continue
		if et == "BOND_GUARD_TRIGGERED": guard_this_turn = true; continue
		if et == "ENEMY_ACTION": last_default = int(e.data.get("rule", 0)) < 0; continue
		if et != "REFLECT_DAMAGE" and et != "ENEMY_DAMAGE": continue
		var hp_after := int(e.data.get("hp_after", -1)); var hp_lost := int(e.data.get("hp_lost", -1))
		if hp_after < 0 or hp_lost <= 0: continue
		var act := "反伤"
		if et == "ENEMY_DAMAGE":
			act = str(e.data.get("name", ""))
			if act == "":
				for j in range(i - 1, -1, -1):
					var pe: BattleEvent = s.battle_log[j]
					if str(pe.type) == "ENEMY_ACTION": act = str(pe.data.get("name", "")); break
					if str(pe.type) == "TURN_START": break
		var rec := {"turn": turn, "hp_lost": hp_lost, "hp_after": hp_after, "index": i, "action": act, "default": et == "ENEMY_DAMAGE" and last_default}
		ev["last"] = rec
		if hp_after <= 0:
			ev["lethal"] = rec; ev["kind"] = "reflect" if et == "REFLECT_DAMAGE" else "enemy"; ev["guard"] = guard_this_turn; ev["default"] = bool(rec["default"]); break
	return ev

func _defeat_reason_text(ev: Dictionary) -> String:
	var lethal: Dictionary = ev.get("lethal", {}) as Dictionary
	if not lethal.is_empty():
		if bool(ev.get("guard", false)):
			var action := "反伤" if str(ev.get("kind", "")) == "reflect" else str(lethal.get("action", "行动"))
			return "第 %d 回合先触发【羁绊守护】保留 1 HP，随后被【%s】击倒（该次实际损失 %d HP，HP 归零）。" % [int(lethal.get("turn", 1)), action, int(lethal.get("hp_lost", 0))]
		if str(ev.get("kind", "")) == "reflect": return "第 %d 回合，搭档出手后被敌方【反伤】击倒（该次实际损失 %d HP，HP 归零）。" % [int(lethal.get("turn", 1)), int(lethal.get("hp_lost", 0))]
		return "第 %d 回合，敌方【%s】将搭档击倒（该次实际损失 %d HP，HP 归零）。" % [int(lethal.get("turn", 1)), str(lethal.get("action", "行动")), int(lethal.get("hp_lost", 0))]
	var last: Dictionary = ev.get("last", {}) as Dictionary
	if not last.is_empty():
		return "本场搭档 HP 归零，判定倒下；记录中无法确认具体致死来源。最后一次已确认的受伤为第 %d 回合【%s】，实际损失 %d HP。" % [int(last.get("turn", 1)), str(last.get("action", "行动")), int(last.get("hp_lost", 0))] if int(last.get("hp_after", 0)) <= 0 else "本场搭档 HP 耗尽。"
	return "本场搭档 HP 耗尽（战斗记录未保留可核对的致伤来源）。"

func _defeat_digest_text(st: Dictionary, s: BattleState) -> String:
	var turns := int(st.get("turns", 0))
	if turns <= 0 and s != null: turns = s.turn
	var ehp := s.enemy_hp if s != null else 0; var emx := s.enemy_max_hp if s != null else 0
	var parts: Array[String] = ["交锋 %d 回合" % turns, "敌方剩余 HP %d/%d" % [ehp, emx] if emx > 0 else "敌方剩余 HP %d" % ehp]
	var md := int(st.get("max_dmg", 0)); var ms := str(st.get("max_src", ""))
	if md > 0: parts.append("最高实际承伤 %d HP%s" % [md, "（%s）" % ms if ms != "" else ""])
	return " ｜ ".join(parts)

func _battle_log_has(s: BattleState, needle: String) -> bool:
	if s == null: return false
	for e in s.battle_log:
		if str(e.format()).contains(needle): return true
	return false

func _defeat_tip_texts(st: Dictionary, s: BattleState, ev: Dictionary) -> Array[String]:
	var tips: Array[String] = []; var act := str((ev.get("lethal", {}) as Dictionary).get("action", ""))
	var default_lethal := bool(ev.get("default", false))
	if not default_lethal and act != "" and c != null and c.tower != null:
		var ed := c.enemy()
		if not ed.is_empty(): default_lethal = GambitFormatter.enemy_action_name(c.data, int(ed.get("default_action_id", 0))) == act
	if str(ev.get("kind", "")) == "reflect":
		tips.append("把「敌方持有反伤」时的驱散或防护规则排在爆发规则前，等反伤结束再输出。")
	elif s != null and s.command_points > 0:
		var left := "本场还有 %d 点指令未用。" % s.command_points
		if _battle_log_has(s, "重整旗鼓"): left = "本场留有 %d 点指令（含【重整旗鼓】低血补点）。" % s.command_points
		var eacts := 0
		for i in range(s.battle_log.size() - 1, -1, -1):
			var et := str(s.battle_log[i].type)
			if et == "TURN_START": break
			if et == "ENEMY_ACTION": eacts += 1
		if eacts >= 2: tips.append(left + "在敌方连续行动的回合开始时用防御，覆盖整回合的多次攻击。")
		elif default_lethal and act != "": tips.append(left + "【%s】是敌方默认行动。重试时在第 %d 回合开始前用闪避，避开整次攻击。" % [act, int(ev.lethal.turn)])
		elif act != "": tips.append(left + "重试时留意【%s】出现的回合，提前下达闪避指令。" % act)
		else: tips.append(left + "把闪避留给敌方的关键攻击，能躲开一次完整行动。")
	if int(st.get("resp_noen", 0)) > 0: tips.append("有 %d 次响应因能量不足未放出。收窄触发时机，或换成消耗较低的响应条件。" % int(st["resp_noen"]))
	if int(st.get("resp_cd", 0)) > 0: tips.append("有 %d 次响应被技能冷却挡住。把常触发的响应换到低冷却技能，或让两条规则分工。" % int(st["resp_cd"]))
	if int(st.get("no_rule", 0)) > 0: tips.append("有 %d 次行动未命中主动规则，改用了普攻。可在规则末尾补一条容易触发、冷却短的兜底。" % int(st["no_rule"]))
	if int(st.get("en_ovf", 0)) > 0:
		var ult_first := false
		if c != null and c.run != null:
			for g in c.run.gambit_rules:
				if g.enabled and not GambitEvaluator.is_response(g.cond1):
					ult_first = g.skill_id == 3; break
		if ult_first:
			tips.append("本场溢出 %d 点能量，但绝招已在最高优先位；检查绝招冷却周期或能量是否在出手后才补满。" % int(st["en_ovf"]))
		else:
			tips.append("本场溢出 %d 点能量。检查绝招规则的优先级与触发条件，让满能量时能及时释放。" % int(st["en_ovf"]))
	if tips.is_empty():
		if default_lethal and act != "": tips.append("【%s】是敌方默认行动。重试时把闪避留给这次攻击。" % act)
		else: tips.append("重试时把防御或闪避留给【%s】出现的回合。" % act if act != "" else "重试前把最稳定的输出规则往上排，减少空档。")
	return tips.slice(0, 1)

func _build_victory_summary(v: VBoxContainer) -> void:
	var sm := c.tower.last_victory_summary; var ename := str(sm.get("enemy_name", ""))
	UI.lbl(v, "击败【%s】｜ 共 %d 回合" % [ename, int(sm.get("turns", 0))], 0, UITheme.CYAN, false, false, HORIZONTAL_ALIGNMENT_CENTER)
	var bc := int(sm.get("bonus_coins", 0))
	UI.lbl(v, "获得辉光币：+%d%s" % [int(sm.get("coins_gained", 0)), "（含额外 +%d）" % bc if bc > 0 else ""], 0, UITheme.GOLD)
	if int(sm.get("favor_gained", 0)) > 0: UI.lbl(v, "获得羁绊好感：+%d" % int(sm.get("favor_gained", 0)), 0, UITheme.GOLD)
	var heal := int(sm.get("heal_amount", 0))
	if heal > 0:
		var hp_after := int(sm.get("hp", c.run.hp))
		UI.lbl(v, "战后回复：+%d HP（%d → %d/%d）" % [heal, hp_after - heal, hp_after, int(sm.get("max_hp", c.run.max_hp))], 0, UITheme.GREEN)
	UI.lbl(v, "情报解析：已解析【%s】全部行动规则" % ename, 0, UITheme.TEXT)
	var hls: Array[String] = []
	for h in (c.tower.last_battle_stats.get("highlights", []) as Array): hls.append(str(h))
	if not hls.is_empty():
		var strip := UI.panel(v, "", true, false); strip.name = "VictoryHighlight"
		strip.add_theme_stylebox_override("panel", UI.box(UITheme.GOLD_SOFT, Color(UITheme.GOLD, 0.6), 9, 12, 5, 1))
		UI.lbl(strip, "本战亮点：%s" % " ｜ ".join(hls), 14, Color("#7A4200"), true, true).name = "VictoryHighlightLabel"
	UI.lbl(v, "当前状态：HP %d/%d ｜ 辉光币 %d" % [int(sm.get("hp", c.run.hp)), int(sm.get("max_hp", c.run.max_hp)), int(sm.get("coins", c.run.coins))], 0, UITheme.TEXT)
	var lt := "已登顶星塔！点击查看结局"
	if c.run.phase != "RUN_VICTORY":
		var nm := {"core": "核心潜能", "general": "通用潜能", "chip": "秘纹", "extra": "额外技能"}
		var names: Array[String] = []
		for r in (sm.get("pending_rewards", []) as Array): names.append(str(nm.get(str(r), str(r))))
		lt = "待领取战利品：%s" % ("、".join(names) if not names.is_empty() else "无")
	UI.lbl(v, lt, 0, UITheme.MUTED)

func _pb_snapshot(s: BattleState) -> Dictionary:
	return {"hp": s.player_hp, "max_hp": s.player_max_hp, "shield": s.player_shield, "energy": s.player_energy, "en_max": s.player_en_max, "enemy_hp": s.enemy_hp, "enemy_max": s.enemy_max_hp, "toughness": s.toughness, "staggered": s.staggered, "points": s.command_points}

func begin_battle_playback() -> void:
	var s := c.battle.state
	_pb_steps.clear(); _pb_log_at = s.battle_log.size(); _pb_previous = _pb_snapshot(s); _pb_active = true; _sync_cmd_buttons()

func on_step_resolved(kind: String, _side: String) -> void:
	if not _pb_active: return
	var s := c.battle.state; var evs := s.battle_log.slice(_pb_log_at); var snap := _pb_snapshot(s)
	_pb_steps.append({"events": evs, "snapshot": snap, "feedback": ActionFeedback.summarize(evs, kind, _pb_previous, snap), "kind": kind})
	_pb_previous = snap; _pb_log_at = s.battle_log.size()

func start_battle_playback() -> void:
	if _pb_steps.is_empty(): stop_battle_playback(); return
	_pb_tween = create_tween()
	for step in _pb_steps:
		var fb: Dictionary = step["feedback"] as Dictionary
		var main_act: bool = str(fb["actor"]) != ActionFeedback.FOCUS_NONE
		var has_fb: bool = not (fb["player"] as Array).is_empty() or not (fb["enemy"] as Array).is_empty()
		_pb_tween.tween_callback(_present_battle_cue.bind(fb))
		if main_act: _pb_tween.tween_interval(0.10)
		_pb_tween.tween_callback(_present_battle_hit.bind(step))
		if main_act or has_fb: _pb_tween.tween_interval(0.34)
		elif str(step["kind"]) == "enemy": _pb_tween.tween_interval(0.18)
	_pb_tween.tween_callback(stop_battle_playback)

func _present_battle_cue(fb: Dictionary) -> void:
	_clear_battle_effects(); _set_cue_text(str(fb["caption"]), str(fb["actor"]))
	var art: Control = _pb_player_art if str(fb["actor"]) == ActionFeedback.FOCUS_PLAYER else (_pb_enemy_art if str(fb["actor"]) == ActionFeedback.FOCUS_ENEMY else null)
	if art != null and DisplayServer.get_name() != "headless":
		art.pivot_offset = art.size * 0.5
		var tw := art.create_tween().set_trans(Tween.TRANS_SINE); _pb_effect_tweens.append(tw)
		tw.tween_property(art, "scale", Vector2(1.14, 1.045), 0.10); tw.tween_property(art, "scale", Vector2.ONE, 0.14)

func _present_battle_hit(step: Dictionary) -> void:
	for ev: BattleEvent in (step["events"] as Array):
		if ev.type != "BATTLE_END": _append_log_event(ev)
	var v: Dictionary = step["snapshot"] as Dictionary
	_sig_bars.clear()
	player_bar.setup("HP", v.hp, v.max_hp, "HpBar", false, true, true, true)
	shield_bar.setup("护盾", v.shield, maxi(v.max_hp, v.shield), "ShieldBar", false, true, false, true)
	energy_bar.setup("能量", v.energy, v.en_max, "EnergyBar", false, true, true, true)
	enemy_bar.setup("敌方HP", v.enemy_hp, v.enemy_max, "EnemyHpBar", false, true, true, true)
	tough_bar.setup("韧性", v.toughness, 100, "StaggeredBar" if v.staggered else "ToughnessBar", false, true, true, true)
	cmd_points_value.text = str(v.points)
	var fb: Dictionary = step["feedback"] as Dictionary
	if bool(fb["command"]): UISfx.play("cmd")
	_flash_battle_card(player_card, str(fb["player_effect"]), true)
	_flash_battle_card(enemy_card, str(fb["enemy_effect"]), false)
	_show_battle_floats(_pb_player_art, fb["player"] as Array)
	_show_battle_floats(_pb_enemy_art, fb["enemy"] as Array)

func _flash_battle_card(card: Control, eff: String, is_player: bool) -> void:
	if eff == "" or DisplayServer.get_name() == "headless": return
	match eff:
		"hit": card.modulate = Color(1.0, 0.69, 0.72); UISfx.play("enemy_hit" if is_player else "hit")
		"stagger": card.modulate = Color(1.0, 0.88, 0.65); UISfx.play("stagger")
		"shield": card.modulate = Color(0.78, 0.88, 1.0)
		"dodge": card.modulate = Color(0.80, 1.0, 0.94); UISfx.play("dodge")
	var tw := card.create_tween().set_parallel(true); _pb_effect_tweens.append(tw)
	tw.tween_property(card, "modulate", Color.WHITE, 0.27).set_trans(Tween.TRANS_CUBIC)
	if eff == "hit" or eff == "stagger":
		card.pivot_offset = card.size * 0.5
		var j := card.create_tween(); _pb_effect_tweens.append(j)
		j.tween_property(card, "rotation_degrees", -1.5, 0.035); j.tween_property(card, "rotation_degrees", 1.05, 0.05)
		j.tween_property(card, "rotation_degrees", -0.5, 0.05); j.tween_property(card, "rotation_degrees", 0.0, 0.065)

func _show_battle_floats(art: Control, lines: Array) -> void:
	if lines.is_empty(): return
	var card := PanelContainer.new(); card.name = "BattleImpact"; card.mouse_filter = Control.MOUSE_FILTER_IGNORE; card.custom_minimum_size.x = 86
	card.add_theme_stylebox_override("panel", UI.box(Color(1.0, 1.0, 1.0, 0.97), Color((lines[0] as Dictionary)["color"] as Color, 0.46), 9, 7, 3))
	var col := UI.vbox(card, 1); col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for line: Dictionary in lines:
		UI.lbl(col, str(line["text"]), 17, line["color"] as Color, false, false, HORIZONTAL_ALIGNMENT_CENTER).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pb_float_root.add_child(card); card.reset_size()
	var ar := art.get_global_rect(); var base := ar.get_center() - _pb_float_root.get_global_rect().position
	card.position = Vector2(base.x - card.size.x * 0.5, base.y + ar.size.y * 0.20 - card.size.y * 0.5)
	var tw := card.create_tween().set_parallel(true); _pb_effect_tweens.append(tw)
	tw.tween_property(card, "position:y", card.position.y - 14.0, 0.30).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(card, "modulate:a", 0.0, 0.11).set_delay(0.20)

func _clear_battle_effects() -> void:
	for tw in _pb_effect_tweens:
		if tw != null and tw.is_valid(): tw.kill()
	_pb_effect_tweens.clear(); UI.clear(_pb_float_root)
	for ctrl in [_pb_player_art, _pb_enemy_art, player_card, enemy_card]:
		if is_instance_valid(ctrl): ctrl.modulate = Color.WHITE; ctrl.scale = Vector2.ONE; ctrl.rotation_degrees = 0.0

func stop_battle_playback() -> void:
	if not _pb_active: return
	_pb_active = false; _cancel_pb_tween(); _clear_battle_effects(); _pb_steps.clear(); _reset_action_cue()
	_rendered_log_count = -1; _sig_bars.clear()
	if c == null or not is_instance_valid(c) or c.current_battle_view != self: return
	var s := c.battle.state
	_prev_log_count = s.battle_log.size(); _prev_player_hp = s.player_hp; _prev_enemy_hp = s.enemy_hp; _prev_staggered = s.staggered
	c.on_battle_playback_finished(self)

func _exit_tree() -> void: _cancel_pb_tween(); _clear_battle_effects()
func _cancel_pb_tween() -> void:
	if _pb_tween != null and _pb_tween.is_valid(): _pb_tween.kill()
	_pb_tween = null
