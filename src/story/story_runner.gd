class_name StoryRunner
extends RefCounted

const COMMON_TIMELINES := {"opening": "res://story/common/opening.dtl"}
const PARTNER_IDS := ["laru", "caramel", "chitose", "natsuka", "xiaohe"]
const PARTNER_KEYS := ["intro", "bond_lv1", "bond_lv2", "bond_lv3", "bond_lv4", "bond_lv5", "truth_deja_vu", "ending_01_normal", "ending_02_true", "ending_03_special"]
const EMPLOYEE_SLUGS := {1: "betty", 2: "portia", 3: "perna", 4: "vega"}

func _init(_registry: Variant = null) -> void: pass

func get_common_timeline(key: String) -> String: return str(COMMON_TIMELINES.get(key, ""))

func get_employee_timeline(emp_id: int, ch: int) -> String:
	var slug := str(EMPLOYEE_SLUGS.get(emp_id, ""))
	return "res://story/common/employees/%s_ch%d.dtl" % [slug, ch] if slug != "" and ch >= 1 and ch <= 3 else ""

func get_partner_timeline(partner_id: String, key: String) -> String:
	return "res://story/partners/%s/%s.dtl" % [partner_id, key] if PARTNER_IDS.has(partner_id) and PARTNER_KEYS.has(key) else ""

func list_all_timelines() -> Array[String]:
	var out: Array[String] = []
	for k in COMMON_TIMELINES: out.append(str(COMMON_TIMELINES[k]))
	for pid in PARTNER_IDS:
		for k in PARTNER_KEYS: out.append("res://story/partners/%s/%s.dtl" % [pid, k])
	for eid in EMPLOYEE_SLUGS:
		for ch in range(1, 4): out.append("res://story/common/employees/%s_ch%d.dtl" % [EMPLOYEE_SLUGS[eid], ch])
	return out

func format_text(raw: String, ctx: Dictionary = {}) -> String:
	return raw.replace("{master_name}", str(ctx.get("master_name", "魔王"))) \
		.replace("{partner_name}", str(ctx.get("partner_name", "菈露"))) \
		.replace("{floor}", str(ctx.get("floor", 1))) \
		.replace("{attempt}", str(ctx.get("attempt", 0))) \
		.replace("{coins}", str(ctx.get("coins", 0)))
