extends PanelContainer

var c: GameController
var warnings: Array[String] = []

func setup(ctrl: GameController) -> void: c = ctrl; _build()

func _build() -> void:
	UI.clear(self); var v := UI.vbox(self, 9); var head := UI.hbox(v, 8)
	head.add_child(UIIcons.make_section_header("战术预设（跨存档 5 组）", "cards-outline", UITheme.GOLD, 20)); UI.spacer(head)
	head.add_child(UIIcons.make_pill("5 组槽位", "cards", UITheme.AZURE_SOFT, UITheme.CYAN))
	UI.lbl(v, "将当前 8 条战术规则保存为跨存档预设；套用时若缺少核心潜能或额外技能，会自动降级并给出提示。", 13, UITheme.MUTED)
	var presets := c.save_manager.load_presets(); var rows := UI.vbox(v, 6)
	for i in range(5):
		var idx := i; var row: Dictionary = presets[idx] as Dictionary if idx < presets.size() else {}
		var empty := row.is_empty(); var pname := "空槽位" if empty else str(row.get("preset_name", row.get("name", "预设%d" % (idx + 1))))
		var h := UI.hbox(UI.panel(rows, "SubPanel", true), 8)
		h.add_child(UIIcons.make_pill("槽位 %d" % (idx + 1), "cards-outline", UITheme.SUB if empty else UITheme.GOLD_SOFT, UITheme.MUTED if empty else UITheme.GOLD))
		var inf := UI.vbox(h, 2, true)
		UI.lbl(inf, "%d. %s" % [idx + 1, pname], 15, UITheme.MUTED if empty else UITheme.TEXT)
		UI.lbl(inf, "空槽位，可保存当前战术" if empty else "已保存战术预设", 12, UITheme.MUTED, false)
		UI.btn(h, "保存当前", func() -> void: save_slot(idx), "SecondaryButton", Vector2(108, 36))
		UI.btn(h, "套用", func() -> void: apply_slot(idx), "AccentButton", Vector2(80, 36), false, empty)
		UI.btn(h, "清空", func() -> void: clear_slot(idx), "DangerButton", Vector2(80, 36), false, empty)
	for w in warnings: v.add_child(UI.notice(w))
	UIMotion.stagger_children(rows, 0.03)

func save_slot(idx: int, preset_name: String = "") -> bool:
	var presets := c.save_manager.load_presets()
	while presets.size() <= idx: presets.append({})
	var rules: Array = []
	for r: GambitRule in c.run.gambit_rules:
		rules.append({"enabled": r.enabled, "cond1": r.cond1, "arg1": r.arg1, "cond2": r.cond2, "arg2": r.arg2, "skill_id": r.skill_id, "chip_id": r.chip_id})
	presets[idx] = {"name": preset_name if preset_name != "" else "预设%d" % (idx + 1), "rules": rules}
	c.meta.tactic_presets = presets; var ok := c.save_manager.save_presets(c.meta); _build(); return ok

func apply_slot(idx: int) -> bool:
	c.meta.tactic_presets = c.save_manager.load_presets()
	warnings = c.save_manager.apply_preset(idx, c.run, c.meta)
	if c.gambit_editor != null and is_instance_valid(c.gambit_editor): c.gambit_editor._build()
	_build(); return warnings.is_empty()

func clear_slot(idx: int) -> void:
	var presets := c.save_manager.load_presets()
	if idx < presets.size(): presets[idx] = {}
	c.meta.tactic_presets = presets; c.save_manager.save_presets(c.meta); _build()
