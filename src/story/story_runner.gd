class_name StoryRunner
extends RefCounted

## Godot 原生剧情索引（告别旧 era 口上）：按搭档 / 通用 / 员工分类的 .dtl 目录表。
## 不再扫描 data/story_*.json，不再使用 KOJO_K1_* 或 %CALLNAME:1%。

## 公共剧情时间轴。
const COMMON_TIMELINES := {
	"opening": "res://story/common/opening.dtl",
}

## 员工剧情时间轴：员工 1..4 × 章节 1..3。
const EMPLOYEE_TIMELINES := {
	1: {
		1: "res://story/common/employees/betty_ch1.dtl",
		2: "res://story/common/employees/betty_ch2.dtl",
		3: "res://story/common/employees/betty_ch3.dtl",
	},
	2: {
		1: "res://story/common/employees/portia_ch1.dtl",
		2: "res://story/common/employees/portia_ch2.dtl",
		3: "res://story/common/employees/portia_ch3.dtl",
	},
	3: {
		1: "res://story/common/employees/perna_ch1.dtl",
		2: "res://story/common/employees/perna_ch2.dtl",
		3: "res://story/common/employees/perna_ch3.dtl",
	},
	4: {
		1: "res://story/common/employees/vega_ch1.dtl",
		2: "res://story/common/employees/vega_ch2.dtl",
		3: "res://story/common/employees/vega_ch3.dtl",
	},
}

## 搭档剧情时间轴：按搭档 ID 索引（未来新增搭档只需新增键）。
const PARTNER_TIMELINES := {
	"laru": {
		"intro": "res://story/partners/laru/intro.dtl",
		"bond_lv1": "res://story/partners/laru/bond_lv1.dtl",
		"bond_lv2": "res://story/partners/laru/bond_lv2.dtl",
		"bond_lv3": "res://story/partners/laru/bond_lv3.dtl",
		"bond_lv4": "res://story/partners/laru/bond_lv4.dtl",
		"bond_lv5": "res://story/partners/laru/bond_lv5.dtl",
		"truth_deja_vu": "res://story/partners/laru/truth_deja_vu.dtl",
		"ending_01_normal": "res://story/partners/laru/ending_01_normal.dtl",
		"ending_02_true": "res://story/partners/laru/ending_02_true.dtl",
		"ending_03_special": "res://story/partners/laru/ending_03_special.dtl",
	},
	"caramel": {
		"intro": "res://story/partners/caramel/intro.dtl",
		"bond_lv1": "res://story/partners/caramel/bond_lv1.dtl",
		"bond_lv2": "res://story/partners/caramel/bond_lv2.dtl",
		"bond_lv3": "res://story/partners/caramel/bond_lv3.dtl",
		"bond_lv4": "res://story/partners/caramel/bond_lv4.dtl",
		"bond_lv5": "res://story/partners/caramel/bond_lv5.dtl",
		"truth_deja_vu": "res://story/partners/caramel/truth_deja_vu.dtl",
		"ending_01_normal": "res://story/partners/caramel/ending_01_normal.dtl",
		"ending_02_true": "res://story/partners/caramel/ending_02_true.dtl",
		"ending_03_special": "res://story/partners/caramel/ending_03_special.dtl",
	},
	"chitose": {
		"intro": "res://story/partners/chitose/intro.dtl",
		"bond_lv1": "res://story/partners/chitose/bond_lv1.dtl",
		"bond_lv2": "res://story/partners/chitose/bond_lv2.dtl",
		"bond_lv3": "res://story/partners/chitose/bond_lv3.dtl",
		"bond_lv4": "res://story/partners/chitose/bond_lv4.dtl",
		"bond_lv5": "res://story/partners/chitose/bond_lv5.dtl",
		"truth_deja_vu": "res://story/partners/chitose/truth_deja_vu.dtl",
		"ending_01_normal": "res://story/partners/chitose/ending_01_normal.dtl",
		"ending_02_true": "res://story/partners/chitose/ending_02_true.dtl",
		"ending_03_special": "res://story/partners/chitose/ending_03_special.dtl",
	},
	"natsuka": {
		"intro": "res://story/partners/natsuka/intro.dtl",
		"bond_lv1": "res://story/partners/natsuka/bond_lv1.dtl",
		"bond_lv2": "res://story/partners/natsuka/bond_lv2.dtl",
		"bond_lv3": "res://story/partners/natsuka/bond_lv3.dtl",
		"bond_lv4": "res://story/partners/natsuka/bond_lv4.dtl",
		"bond_lv5": "res://story/partners/natsuka/bond_lv5.dtl",
		"truth_deja_vu": "res://story/partners/natsuka/truth_deja_vu.dtl",
		"ending_01_normal": "res://story/partners/natsuka/ending_01_normal.dtl",
		"ending_02_true": "res://story/partners/natsuka/ending_02_true.dtl",
		"ending_03_special": "res://story/partners/natsuka/ending_03_special.dtl",
	},
	"xiaohe": {
		"intro": "res://story/partners/xiaohe/intro.dtl",
		"bond_lv1": "res://story/partners/xiaohe/bond_lv1.dtl",
		"bond_lv2": "res://story/partners/xiaohe/bond_lv2.dtl",
		"bond_lv3": "res://story/partners/xiaohe/bond_lv3.dtl",
		"bond_lv4": "res://story/partners/xiaohe/bond_lv4.dtl",
		"bond_lv5": "res://story/partners/xiaohe/bond_lv5.dtl",
		"truth_deja_vu": "res://story/partners/xiaohe/truth_deja_vu.dtl",
		"ending_01_normal": "res://story/partners/xiaohe/ending_01_normal.dtl",
		"ending_02_true": "res://story/partners/xiaohe/ending_02_true.dtl",
		"ending_03_special": "res://story/partners/xiaohe/ending_03_special.dtl",
	},
}


func _init(_registry: Variant = null) -> void:
	pass


## 查询公共剧情时间轴路径；未命中返回空字符串。
func get_common_timeline(key: String) -> String:
	return str(COMMON_TIMELINES.get(key, ""))


## 查询员工剧情时间轴路径；未命中返回空字符串。
func get_employee_timeline(emp_id: int, ch: int) -> String:
	var emp: Dictionary = EMPLOYEE_TIMELINES.get(emp_id, {})
	return str(emp.get(ch, ""))


## 查询搭档剧情时间轴路径；未命中返回空字符串。
func get_partner_timeline(partner_id: String, key: String) -> String:
	var p: Dictionary = PARTNER_TIMELINES.get(partner_id, {})
	return str(p.get(key, ""))


## 列出全部 63 个 .dtl 时间轴路径。
func list_all_timelines() -> Array[String]:
	var out: Array[String] = []
	for k in COMMON_TIMELINES:
		out.append(str(COMMON_TIMELINES[k]))
	for pid in PARTNER_TIMELINES:
		var p: Dictionary = PARTNER_TIMELINES[pid]
		for k in p:
			out.append(str(p[k]))
	for eid in EMPLOYEE_TIMELINES:
		var emp: Dictionary = EMPLOYEE_TIMELINES[eid]
		for ch in emp:
			out.append(str(emp[ch]))
	return out


## 现代 Godot 占位符格式化：仅支持 {master_name} / {partner_name} / {floor} / {attempt} / {coins}。
func format_text(raw: String, ctx: Dictionary = {}) -> String:
	var s := raw
	s = s.replace("{master_name}", str(ctx.get("master_name", "魔王")))
	s = s.replace("{partner_name}", str(ctx.get("partner_name", "菈露")))
	s = s.replace("{floor}", str(ctx.get("floor", 1)))
	s = s.replace("{attempt}", str(ctx.get("attempt", 0)))
	s = s.replace("{coins}", str(ctx.get("coins", 0)))
	return s
