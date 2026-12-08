extends RefCounted

const FOCUS_PLAYER := "player"
const FOCUS_ENEMY := "enemy"
const FOCUS_NONE := ""
const CMD_NAMES := {"defend": "防御指令", "dodge": "闪避指令", "attack": "攻击指令"}

static func summarize(events: Array, kind: String, before: Dictionary, after: Dictionary) -> Dictionary:
	var caption := ""; var actor := FOCUS_NONE; var response := ""; var command := ""
	var dodged := false; var guard := false; var stagger := false; var skipped := false
	var recovered := false; var enemy_buff := false; var reflect := false
	var player_hit := false; var enemy_hit := false; var shield_abs := 0; var drained := 0
	for ev: BattleEvent in events:
		var d: Dictionary = ev.data
		match ev.type:
			"PLAYER_SKILL":
				if bool(d.get("primary_action", false)): caption = "我方 %d · %s" % [int(d.get("seq", 1)), str(d.get("name", "技能"))]; actor = FOCUS_PLAYER
				enemy_hit = enemy_hit or int(d.get("damage", 0)) > 0
			"ENEMY_ACTION": caption = "敌方 %d · %s" % [int(d.get("seq", 1)), str(d.get("name", "行动"))]; actor = FOCUS_ENEMY
			"ENEMY_DAMAGE": shield_abs += int(d.get("shield", 0)); player_hit = player_hit or int(d.get("hp_before", 0)) > int(d.get("hp_after", 0))
			"ENEMY_DODGED": dodged = true
			"ENEMY_DRAIN": drained += int(d.get("amount", 0))
			"ENEMY_BUFF": enemy_buff = true
			"RESPONSE_TRIGGERED": response = str(d.get("name", "响应"))
			"REFLECT_DAMAGE": reflect = reflect or int(d.get("hp_lost", 0)) > 0
			"ENEMY_STAGGER_SKIP": skipped = true
			"STAGGER_TRIGGERED": stagger = true
			"STAGGER_RECOVERED": recovered = true
			"BOND_GUARD_TRIGGERED": guard = true
			"FIELD_DAMAGE", "BURN_TICK": enemy_hit = enemy_hit or int(d.get("damage", 0)) > 0
			"COMMAND_USED": command = str(CMD_NAMES.get(str(d.get("cmd", "")), "魔王指令"))
	var player: Array[Dictionary] = []; var enemy: Array[Dictionary] = []
	var dhp := int(after.hp) - int(before.hp); var dehp := int(after.enemy_hp) - int(before.enemy_hp)
	var dsh := int(after.shield) - int(before.shield); var den := int(after.energy) - int(before.energy)
	var peff := ""; var eeff := ""
	if guard: _add(player, "羁绊守护", UITheme.GOLD)
	if dhp < 0 or player_hit or reflect: _add(player, "−%d HP" % -dhp if dhp < 0 else "受击", UITheme.RED); peff = "hit"
	if dodged:
		_add(player, "闪避", UITheme.CYAN)
		if peff == "": peff = "dodge"
	if shield_abs > 0:
		_add(player, "护盾 −%d" % shield_abs, UITheme.CYAN)
		if peff == "": peff = "shield"
	elif dsh > 0:
		_add(player, "护盾 +%d" % dsh, UITheme.CYAN)
		if peff == "": peff = "shield"
	elif dsh < 0 and int(after.shield) == 0: _add(player, "护盾破裂", UITheme.CYAN)
	if dhp > 0: _add(player, "+%d HP" % dhp, UITheme.GREEN)
	if drained > 0: _add(player, "能量 −%d" % drained, UITheme.CYAN)
	elif den > 0 and (player.is_empty() or command != ""): _add(player, "能量 +%d" % den, UITheme.CYAN)
	if dehp < 0 or enemy_hit: _add(enemy, "−%d HP" % -dehp if dehp < 0 else "受击", UITheme.RED); eeff = "hit"
	elif dehp > 0: _add(enemy, "+%d HP" % dehp, UITheme.GREEN)
	if skipped: _add(enemy, "失衡 · 跳过", UITheme.GOLD)
	elif stagger:
		_add(enemy, "失衡", UITheme.GOLD)
		if eeff == "": eeff = "stagger"
	elif recovered: _add(enemy, "韧性恢复", UITheme.CYAN)
	elif enemy_buff: _add(enemy, "强化", UITheme.GOLD)
	if caption == "":
		if command != "": caption = command
		elif skipped: caption = "敌方 · 行动跳过"
		elif kind == "turn_end": caption = "回合末结算"
		elif kind == "turn_start": caption = "回合开始"
	if response != "": caption = "响应 · " + response if caption == "" else caption + " · 响应"
	if reflect and caption != "": caption += " · 反伤"
	return {"caption": caption, "actor": actor, "command": command != "", "player": player, "enemy": enemy, "player_effect": peff, "enemy_effect": eeff}

static func _add(lines: Array[Dictionary], text: String, color: Color) -> void:
	if lines.size() < 2: lines.append({"text": text, "color": color})
