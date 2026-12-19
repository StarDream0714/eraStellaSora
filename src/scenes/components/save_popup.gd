extends PanelContainer

var c: GameController
var status_text: String = ""
var status_color: Color = UITheme.MUTED
var status_label: Label
var pending_action: String = ""
var pending_slot: int = -1
var _slot_cache: Dictionary = {}

func setup(ctrl: GameController) -> void:
	c = ctrl
	status_text = "请选择手动存档槽位（当前为自动档）" if c.current_slot == 0 else "请选择存档槽位（当前槽位：%d）" % c.current_slot
	status_color = UITheme.MUTED; pending_action = ""; pending_slot = -1; _slot_cache.clear(); _build()

func _slot_info(slot: int) -> Dictionary:
	if not _slot_cache.has(slot):
		var lr := c.save_manager.load_run(slot); var lm := c.save_manager.load_meta_slot(slot)
		var detail := "空槽位"
		if lr != null:
			var white := lm != null and lm.rift_visited and lr.phase in ["RUN_FAILED", "RUN_VICTORY"]
			detail = "白色房间 ｜ 第 %d 次尝试" % lm.attempt_count if white else "%dF ｜ 第%d幕 ｜ HP %d/%d ｜ %d 币" % [lr.current_floor, lr.act, lr.hp, lr.max_hp, lr.coins]
		_slot_cache[slot] = {"has": lr != null, "detail": detail}
	return _slot_cache[slot] as Dictionary

func _build() -> void:
	UI.clear(self); size_flags_horizontal = Control.SIZE_EXPAND_FILL; size_flags_vertical = Control.SIZE_EXPAND_FILL; clip_contents = true
	var root := UI.vbox(self, 8, true, true)
	status_label = UI.lbl(root, status_text, 0, status_color, true, true); status_label.name = "StatusLabel"
	if c.run != null and c.run.phase == "IN_BATTLE":
		var nb := UI.panel(root, "SubPanel", true); nb.name = "InBattleSaveNotice"
		nb.add_theme_stylebox_override("panel", UI.box(UITheme.GOLD_SOFT, Color(UITheme.GOLD, 0.45), 10, 12, 6, 2))
		UI.lbl(nb, "当前处于战斗中：保存将记录本战开始前的战前准备状态（读档后从本战战前继续）", 14, UITheme.GOLD, true, true)
	var ai := _slot_info(0)
	var ab := UI.panel(root, "SubPanel", true); ab.name = "AutoSaveBanner"
	UI.lbl(ab, "自动存档（每层开始自动保存）：%s" % (str(ai["detail"]) if bool(ai["has"]) else "暂无"), 13, UITheme.MUTED, true, true)
	if pending_action != "" and pending_slot > 0:
		var is_del := pending_action == "delete"; var fg := UITheme.RED if is_del else UITheme.GOLD
		var cp := UI.panel(root, "", true); cp.name = "ConfirmPanel"
		cp.add_theme_stylebox_override("panel", UI.box(UITheme.RED_SOFT if is_del else UITheme.GOLD_SOFT, Color(fg, 0.45), 10, 12, 6, 2))
		var cv := UI.vbox(cp, 6); var det := str(_slot_info(pending_slot)["detail"])
		UI.lbl(cv, ("确认永久删除槽位 %d 的存档？（%s）此操作不可撤销！" if is_del else "确认覆盖槽位 %d 的已有存档？（%s）") % [pending_slot, det], 14, fg, true, true)
		var btns := UI.hbox(cv, 8, BoxContainer.ALIGNMENT_END)
		UI.btn(btns, "确认删除" if is_del else "确认覆盖", confirm_pending, "DangerButton" if is_del else "AccentButton", Vector2(128, 36))
		UI.btn(btns, "取消", cancel_pending, "SecondaryButton", Vector2(96, 36))
	for slot in range(1, 4):
		var si := slot; var info := _slot_info(si); var has := bool(info["has"])
		var row := UI.panel(root, "SubPanel", true, false, Vector2(0, 78), true); row.name = "SlotRow%d" % si
		var h := UI.hbox(row, 12); var iv := UI.vbox(h, 4, true)
		UI.lbl(iv, "槽位 %d%s" % [si, "（当前）" if si == c.current_slot else ""], 17, UITheme.GOLD if si == c.current_slot else UITheme.TEXT, false)
		UI.lbl(iv, str(info["detail"]), 0, UITheme.MUTED)
		UI.btn(h, "覆盖保存" if has else "保存至此槽", (func() -> void: request_overwrite(si)) if has else (func() -> void: save_to_slot(si)), "PrimaryButton" if has else "SecondaryButton", Vector2(128, 42)).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UI.btn(h, "删除", (func() -> void: request_delete(si)) if has else Callable(), "DangerButton", Vector2(96, 42), false, not has).size_flags_vertical = Control.SIZE_SHRINK_CENTER

func request_overwrite(slot: int) -> void:
	if slot > 0 and slot <= 3: pending_action = "overwrite"; pending_slot = slot; _build()
func request_delete(slot: int) -> void:
	if slot > 0 and slot <= 3: pending_action = "delete"; pending_slot = slot; _build()
func cancel_pending() -> void: pending_action = ""; pending_slot = -1; _build()

func confirm_pending() -> bool:
	var act := pending_action; var sl := pending_slot
	if act == "" or sl <= 0: return false
	pending_action = ""; pending_slot = -1
	if act == "overwrite": return save_to_slot(sl)
	if act == "delete": return delete_slot(sl)
	_build(); return false

func delete_slot(slot: int) -> bool:
	if c == null or c.save_manager == null: return false
	var ok := c.delete_save(slot); pending_action = ""; pending_slot = -1; _slot_cache.erase(slot)
	status_text = ("已删除槽位 %d 的存档。" if ok else "删除失败：槽位 %d 不存在存档或无法删除。") % slot
	status_color = UITheme.GREEN if ok else UITheme.RED; _build(); return ok

func save_to_slot(slot: int) -> bool:
	if c == null or c.run == null: return false
	pending_action = ""; pending_slot = -1; var ok := c.save_game(slot); _slot_cache.erase(slot)
	status_text = ("已保存当前进度至槽位 %d！" if ok else "保存失败：槽位 %d") % slot
	status_color = UITheme.GREEN if ok else UITheme.RED; _build(); return ok
