class_name ElementSystem
extends RefCounted

## 官方六属性统一规范（SSOT）。唯一合法枚举：光/暗/水/火/地/风。
## 纯正向弱点克制：攻击匹配我方属性的敌人时削韧效率 +35％，零负面惩罚。

const ELEMENTS: Array[String] = ["光", "暗", "水", "火", "地", "风"]
const WEAKNESS_TOUGHNESS_BONUS_PCT := 35

const _SPECS := {
	"光": {
		"id": "light", "name": "光", "icon": "white-balance-sunny",
		"bg": Color("#FFF6DB"), "fg": Color("#B87A00"), "border": Color("#E6B84C"),
		"break_name": "耀光爆裂", "break_short": "回能·必暴·破防",
		"break_desc": "立即回复 25 能量，且下一次攻击必定暴击并无视 30％ 防御。",
		"cmd_short": "回能·暴击率",
		"cmd_desc": "额外回复 15 能量，且下一次攻击暴击率 +25％。",
	},
	"暗": {
		"id": "dark", "name": "暗", "icon": "weather-night",
		"bg": Color("#F1E8FF"), "fg": Color("#6D3EC4"), "border": Color("#B794F4"),
		"break_name": "暗蚀侵染", "break_short": "易伤·真实伤害",
		"break_desc": "对敌方施加 2 回合 20％【易伤】，并立即造成敌方最大 HP 6％ 的真实伤害（上限自身攻击力 220％）。",
		"cmd_short": "易伤",
		"cmd_desc": "对敌方施加 2 回合 15％【易伤】。",
	},
	"水": {
		"id": "water", "name": "水", "icon": "water",
		"bg": Color("#E3F5FF"), "fg": Color("#0F72B8"), "border": Color("#60B5EE"),
		"break_name": "激流浸润", "break_short": "水浸·降防",
		"break_desc": "对敌方施加 2 回合【水浸】（受伤 +15％、受削韧 +40％），并使敌方防御力降低 25％（2 回合）。",
		"cmd_short": "水浸·回血",
		"cmd_desc": "对敌方施加 1 回合【水浸】，并回复 6％ 最大 HP。",
	},
	"火": {
		"id": "fire", "name": "火", "icon": "fire",
		"bg": Color("#FFEAE6"), "fg": Color("#C93B2B"), "border": Color("#F08070"),
		"break_name": "灼炎引燃", "break_short": "灼烧·易伤",
		"break_desc": "对敌方施加 3 回合【灼烧】（每回合末造成敌方最大 HP 4％ 或自身攻击力 90％ 取高者的火焰伤害，上限自身攻击力 180％），并施加 2 回合 15％【易伤】。",
		"cmd_short": "灼烧·增伤",
		"cmd_desc": "对敌方施加 2 回合【灼烧】，且下一次攻击最终伤害 +20％。",
	},
	"地": {
		"id": "earth", "name": "地", "icon": "terrain",
		"bg": Color("#F4EDE1"), "fg": Color("#8F5B1E"), "border": Color("#C99D62"),
		"break_name": "岩垒回响", "break_short": "护盾·升防",
		"break_desc": "立即获得 14％ 最大 HP 护盾，并使我方防御力提升 25％（2 回合）。",
		"cmd_short": "护盾·削韧",
		"cmd_desc": "额外获得 10％ 最大 HP 护盾，且下一次攻击额外削韧 15。",
	},
	"风": {
		"id": "wind", "name": "风", "icon": "weather-windy",
		"bg": Color("#E4F9F0"), "fg": Color("#168560"), "border": Color("#67CBA4"),
		"break_name": "疾风迅捷", "break_short": "减CD·迅风",
		"break_desc": "立即使全部冷却中的技能 CD -1，并获得 2 回合【迅风】（速度 +4、最终伤害 +15％）。",
		"cmd_short": "减CD·增伤",
		"cmd_desc": "当前最长冷却中的技能 CD -1，且下一次攻击最终伤害 +15％（速度 +3，2 回合）。",
	},
}


static func normalize(elem: String) -> String:
	# 兼容旧存档/旧文本：将历史属性分类「雷」统一映射为「光」。
	if elem == "雷":
		return "光"
	if ELEMENTS.has(elem):
		return elem
	return "光"


static func spec(elem: String) -> Dictionary:
	var key := normalize(elem)
	return _SPECS.get(key, _SPECS["光"]) as Dictionary


static func matches_weakness(player_elem: String, weaknesses: Array) -> bool:
	var p := normalize(player_elem)
	for w in weaknesses:
		if normalize(str(w)) == p:
			return true
	return false


static func build_element_tooltip(elem: String) -> String:
	var s := spec(elem)
	var lines: Array[String] = []
	lines.append("【%s】%s" % [str(s["name"]), str(s["break_name"])])
	lines.append("弱点克制：攻击匹配我方属性的敌人时，削韧效率 +35％（无任何负面惩罚）。")
	lines.append("破韧共鸣 · %s：%s" % [str(s["break_name"]), str(s["break_desc"])])
	lines.append("魔王指令协同：%s" % str(s["cmd_desc"]))
	return "\n".join(lines)


static func build_weakness_tooltip(weaknesses: Array, player_elem: String = "") -> String:
	var lines: Array[String] = []
	if weaknesses.is_empty():
		lines.append("敌方弱点：无")
	else:
		var names: Array[String] = []
		for w in weaknesses:
			names.append(str(spec(str(w))["name"]))
		lines.append("敌方弱点：%s" % "、".join(names))
	if player_elem != "":
		var p := normalize(player_elem)
		if matches_weakness(p, weaknesses):
			lines.append("当前搭档属性「%s」匹配弱点：削韧效率 +35％。" % str(spec(p)["name"]))
			lines.append("破韧共鸣预告 · %s：%s" % [str(spec(p)["break_name"]), str(spec(p)["break_desc"])])
		else:
			lines.append("当前搭档属性「%s」未匹配弱点（无任何负面惩罚）。" % str(spec(p)["name"]))
	return "\n".join(lines)


static func build_all_elements_summary() -> String:
	var lines: Array[String] = []
	lines.append("六属性破韧共鸣与魔王指令协同速查")
	for e in ELEMENTS:
		var s := spec(e)
		lines.append("—— %s ——" % str(s["name"]))
		lines.append("破韧共鸣 · %s：%s" % [str(s["break_name"]), str(s["break_desc"])])
		lines.append("魔王指令协同：%s" % str(s["cmd_desc"]))
	return "\n".join(lines)
