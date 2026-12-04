# -*- coding: utf-8 -*-
"""erastellasora: data/*.json 硬断言。

任何一条不满足直接 FAIL（exit 1）。断言值与源 ERB 逐条对照：
  SKILL_V052.ERB / POTENTIAL_V052.ERB / MONSTER_V052.ERB / BATTLE_V052.ERB / TOWER_V052.ERB
"""
import json, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data")
errors = []


def load(n):
    p = os.path.join(DATA, n)
    if not os.path.exists(p):
        errors.append("missing " + n)
        return None
    try:
        with open(p, encoding="utf-8") as f:
            return json.load(f)
    except Exception as e:
        errors.append("bad json " + n + ": " + str(e))
        return None


def check(cond, msg):
    if not cond:
        errors.append(msg)


def by_id(rows):
    return {int(r.get("id", -1)): r for r in rows or []}


# ---------------------------------------------------------------- manifest
m = load("manifest.json") or {}
counts = m.get("counts", {})
expect = {"erb_functions": 580, "potentials": 28, "enemies": 24, "events": 12,
          "skills": 12, "kojo_functions": 56, "actions": 52, "csv_files": 20,
          "chips": 7, "commands": 3, "responses": 8, "milestones": 5, "employee_events": 4}
for k, v in expect.items():
    check(int(counts.get(k, -1)) == v, "counts.%s expected %s got %s" % (k, v, counts.get(k)))
save = m.get("save", {})
check(save.get("format") == "godot_json", "manifest.save.format must be godot_json")
check(save.get("legacy_sav_parsing") is False, "manifest.save.legacy_sav_parsing must be false")
check(save.get("inherited_semantics") == ["mem_sealed", "evt_seen_ids", "enemy_met_ids",
                                          "enemy_seen_rules", "tactic_presets"],
      "manifest.save.inherited_semantics mismatch")
check(m.get("reference_tables") == ["functions.json", "flags.json"],
      "manifest.reference_tables must mark functions/flags as reference only")

# ---------------------------------------------------------------- skills
skills = load("skills.json") or []
S = by_id(skills)
check(len(skills) == 12, "skills count %s != 12" % len(skills))
check(len(S) == 12, "skills ids not unique")

# 0 = 50% x2（基础），1 = 100% + 200%（两段）
check(S.get(0, {}).get("hit_multipliers") == [50, 50], "skill0 hit_multipliers != [50,50]")
check(S.get(0, {}).get("hits") == 2, "skill0 hits != 2")
check(S.get(0, {}).get("multiplier") == 100, "skill0 multiplier != 100")
check(S.get(0, {}).get("energy_gain") == 10, "skill0 energy_gain != 10")
check(S.get(1, {}).get("hit_multipliers") == [100, 200], "skill1 hit_multipliers != [100,200]")
check(S.get(1, {}).get("multiplier") == 300, "skill1 multiplier != 300")
check(S.get(1, {}).get("cd") == 3, "skill1 cd != 3")
check(S.get(2, {}).get("hit_multipliers") == [50, 50, 50, 50], "skill2 hit_multipliers != 50x4")
check(S.get(3, {}).get("hit_multipliers") == [600], "skill3 hit_multipliers != [600]")

# 16 / 17 / 20 名称与 CD（旧版曾串名）
check(S.get(16, {}).get("name") == "声东击西", "skill16 name != 声东击西 / got %s" % S.get(16, {}).get("name"))
check(S.get(16, {}).get("cd") == 5, "skill16 cd != 5")
check(S.get(17, {}).get("name") == "分散注意", "skill17 name != 分散注意 / got %s" % S.get(17, {}).get("name"))
check(S.get(17, {}).get("cd") == 5, "skill17 cd != 5")
check(S.get(20, {}).get("name") == "应急处置", "skill20 name != 应急处置 / got %s" % S.get(20, {}).get("name"))
check(S.get(20, {}).get("cd") == 99, "skill20 cd != 99")
check(S.get(20, {}).get("is_attack") is False, "skill20 must not be an attack")

SKILL_NAMES = {0: "雷霆枪舞", 1: "震雷刺击", 2: "天雷地涌", 3: "疾雷落枪",
               13: "破甲斩", 14: "过载充能", 15: "铁壁反击", 16: "声东击西",
               17: "分散注意", 18: "净空驱散", 19: "震荡破韧", 20: "应急处置"}
for i, n in SKILL_NAMES.items():
    check(S.get(i, {}).get("name") == n, "skill%d name expected %s got %s" % (i, n, S.get(i, {}).get("name")))
    for f in ("kind", "cd", "hits", "hit_multipliers", "multiplier", "energy_gain",
              "is_attack", "ignore_def_pct", "effects"):
        check(f in S.get(i, {}), "skill%d missing field %s" % (i, f))
check(S.get(13, {}).get("ignore_def_pct") == 60, "skill13 ignore_def_pct != 60")
check(S.get(13, {}).get("energy_gain") == 15, "skill13 energy_gain != 15")

# ---------------------------------------------------------------- potentials
pots = load("potentials.json") or []
P = by_id(pots)
check(len(pots) == 28, "potentials count %s != 28" % len(pots))
check([p["id"] for p in pots] == list(range(28)), "potential ids not 0..27")
CORE_NAMES = ["【连缀枪舞】（普）", "【蓄电枪舞】（普）", "【引雷点刺】（普）", "【雷域展开】（主）",
              "【净蚀突刺】（主）", "【爆盾雷枪】（主）", "【超导引流】（辅）", "【雷幕护壁】（辅）",
              "【过载雷暴】（辅）", "【闪点核爆】（绝）", "【余震循环】（绝）", "【瞬雷截击】（绝）"]
core = [p for p in pots if p.get("category") == "core"]
check(len(core) == 12, "core potentials %s != 12" % len(core))
check([p["name"] for p in core] == CORE_NAMES, "core potential names mismatch")
# 旧版潜能名（POTENTIAL.ERB.dsh-bak）不得出现
OLD_POT = ["破光", "圣光洗礼", "瞬袭", "光雨磅礴", "炫雷", "擒王", "疾风鞭挞",
           "玩具军团", "礼炮双响", "童话法则", "庆典再启", "礼炮合奏"]
for p in pots:
    for w in OLD_POT:
        check(w not in p.get("name", ""), "potential %s still uses old name %s" % (p.get("id"), w))
    check(p.get("desc"), "potential %s empty desc" % p.get("id"))
for i in range(28):
    q = P.get(i, {})
    check(q.get("max_lv") == (3 if 12 <= i <= 23 else 1),
          "potential%d max_lv expected %d got %s" % (i, 3 if 12 <= i <= 23 else 1, q.get("max_lv")))
    check(q.get("mutex_group") == (i // 3 if i <= 11 else -1),
          "potential%d mutex_group wrong (%s)" % (i, q.get("mutex_group")))

# ---------------------------------------------------------------- enemies
enemies = load("enemies.json") or []
E = by_id(enemies)
check(len(enemies) == 24, "enemy count %s != 24" % len(enemies))
e1 = E.get(1, {})
check((e1.get("hp"), e1.get("atk"), e1.get("def"), e1.get("spd")) == (264, 36, 7, 9),
      "enemy1 stats %s" % str((e1.get("hp"), e1.get("atk"), e1.get("def"), e1.get("spd"))))
e130 = E.get(130, {})
check((e130.get("hp"), e130.get("atk"), e130.get("def"), e130.get("spd")) == (3600, 110, 30, 18),
      "enemy130 stats %s" % str((e130.get("hp"), e130.get("atk"), e130.get("def"), e130.get("spd"))))
ENEMY_NAMES = {1: "树树鼠战士", 2: "树树鼠投手", 21: "狂风青枭", 44: "污染风茄",
               105: "猛进之灵", 115: "流风美人", 130: "翠煌之刃"}
for i, n in ENEMY_NAMES.items():
    check(E.get(i, {}).get("name") == n, "enemy%d name expected %s got %s" % (i, n, E.get(i, {}).get("name")))
for e in enemies:
    for f in ("hp", "atk", "def", "spd", "tier", "tier_name", "rules", "default_action_id", "image"):
        check(f in e, "enemy %s missing field %s" % (e.get("id"), f))
    img_rel = str(e.get("image", "")).replace("res://", "")
    check(bool(img_rel) and os.path.exists(os.path.join(ROOT, img_rel)), "enemy %s missing image file %s" % (e.get("id"), img_rel))
    check(e.get("tier") in (1, 2, 3), "enemy %s bad tier" % e.get("id"))
    check(isinstance(e.get("rules"), list), "enemy %s rules must be list" % e.get("id"))
    for r in e.get("rules", []):
        for f in ("slot", "cond_type", "cond_arg", "cd", "action_id"):
            check(f in r, "enemy %s rule missing %s" % (e.get("id"), f))

actions = load("actions.json") or []
A = by_id(actions)
check(len(actions) == 52, "actions count %s != 52" % len(actions))
for a in actions:
    for f in ("hits", "hit_multipliers", "ignore_def_pct", "ignore_shield", "break_shield",
              "drain_energy", "heal_pct", "buffs"):
        check(f in a, "action %s missing field %s" % (a.get("id"), f))
    check(len(a.get("hit_multipliers", [])) == a.get("hits"),
          "action %s hits/hit_multipliers mismatch" % a.get("id"))
# 2 / 21 / 44 的公开行动里必须有一条 3 段攻击
for eid in (2, 21, 44):
    hits = [A.get(r.get("action_id"), {}).get("hits", 0) for r in E.get(eid, {}).get("rules", [])]
    check(3 in hits, "enemy%d has no 3-hit action (got %s)" % (eid, hits))
check(A.get(30, {}).get("hits") == 3, "action30 hits != 3")
check(A.get(30, {}).get("hit_multipliers") == [55, 55, 55], "action30 hit_multipliers != 55x3")
check(A.get(39, {}).get("hits") == 3, "action39 hits != 3")
check(A.get(59, {}).get("hits") == 3, "action59 hits != 3")
check(A.get(43, {}).get("break_shield") is True, "action43 must break shield")
check(A.get(44, {}).get("hit_multipliers") == [165], "action44 hit_multipliers != [165]")
check(A.get(44, {}).get("break_shield") is False, "action44 must not break shield")
check(A.get(42, {}).get("ignore_def_pct") == 40, "action42 ignore_def_pct != 40")
check(A.get(48, {}).get("ignore_def_pct") == 50, "action48 ignore_def_pct != 50")
check(A.get(57, {}).get("buff_attack_pct") == 20 and A.get(57, {}).get("reflect_pct") == 20,
      "action57 buff/reflect wrong")
check(A.get(53, {}).get("heal_pct") == 0.1, "action53 heal_pct != 0.1")

# ---------------------------------------------------------------- chips / commands / responses
chips = load("chips.json") or []
check(len(chips) == 7, "chips count %s != 7" % len(chips))
CHIP_NAMES = {1: "刀与斧的铮鸣", 2: "星光的印记", 3: "空与花之诗", 4: "午后间隙",
              5: "真相☆梦工厂", 6: "猫神降临", 7: "与骨共舞"}
for c in chips:
    i = c.get("id")
    check(c.get("name") == CHIP_NAMES.get(i), "chip%d name expected %s got %s" % (i, CHIP_NAMES.get(i), c.get("name")))
    for f in ("name", "short_desc", "full_desc", "max_own", "is_bond_exclusive"):
        check(f in c, "chip%d missing field %s" % (i, f))
    check(c.get("max_own") == (1 if i == 2 else 3), "chip%d max_own expected %d" % (i, 1 if i == 2 else 3))
check([c for c in chips if c.get("is_bond_exclusive")] == [c for c in chips if c.get("id") == 2],
      "only chip2 should be bond exclusive")

commands = load("commands.json") or []
check(len(commands) == 3, "commands count %s != 3" % len(commands))
CMD_NAMES = {1: "防御指令", 2: "闪避指令", 3: "攻击指令"}
for c in commands:
    i = c.get("id")
    check(c.get("name") == CMD_NAMES.get(i), "command%d name wrong" % i)
    check(c.get("cd") == 0, "command%d must have no cooldown" % i)
    check(c.get("point_cost") == 1, "command%d point_cost != 1" % i)
    for f in ("energy_gain", "shield_pct", "damage_reduction_pct", "damage_bonus_pct", "full_attack"):
        check(f in c, "command%d missing field %s" % (i, f))
C = by_id(commands)
check((C.get(1, {}).get("energy_gain"), C.get(1, {}).get("shield_pct"),
       C.get(1, {}).get("damage_reduction_pct")) == (15, 15, 50), "guard command numbers wrong")
check(C.get(2, {}).get("energy_on_dodge_success") == 50, "dodge command success energy != 50")
check((C.get(3, {}).get("energy_gain"), C.get(3, {}).get("damage_bonus_pct")) == (30, 60),
      "attack command numbers wrong")
check(C.get(2, {}).get("full_attack") is True and C.get(3, {}).get("full_attack") is True,
      "dodge/attack commands must apply to a full attack")

responses = load("responses.json") or []
check(len(responses) == 8, "responses count %s != 8" % len(responses))
costs = [r.get("energy_cost") for r in responses]
check(costs == [15, 20, 25, 40, 15, 15, 15, 20], "response energy costs %s" % costs)
check([r.get("rule_cond") for r in responses] == list(range(20, 28)), "response rule_cond must be 20..27")
for r in responses:
    check(r.get("trigger_type") and r.get("name"), "response %s empty trigger_type/name" % r.get("id"))

# ---------------------------------------------------------------- milestones / economy
milestones = load("milestones.json") or {}
bond = milestones.get("bond", {})
levels = bond.get("levels", [])
check(len(levels) == 5, "bond levels %s != 5" % len(levels))
check(bond.get("favor_per_level") == 20, "bond favor_per_level != 20")
check([l.get("favor_required") for l in levels] == [20, 40, 60, 80, 100], "bond favor thresholds wrong")
check([l.get("lv") for l in levels] == [1, 2, 3, 4, 5], "bond lv sequence wrong")
emps = milestones.get("employee_events", [])
check(len(emps) == 4, "employee events %s != 4" % len(emps))
for e in emps:
    check(len(e.get("steps", [])) == 3, "employee %s steps != 3" % e.get("employee_id"))
    check(e.get("potential_id") == 24 + e.get("employee_id"), "employee %s potential_id wrong" % e.get("employee_id"))
    check(len(e.get("options", [])) == 2, "employee %s must have single-step 2 options" % e.get("employee_id"))
    check(e.get("ultimate", {}).get("name"), "employee %s missing ultimate" % e.get("employee_id"))

economy = load("economy.json") or {}
shop = economy.get("shop", {})
prices = {i.get("name"): i.get("price") for i in shop.get("items", [])}
check(prices.get("潜能特饮") == 600, "shop 潜能特饮 price != 600")
check(prices.get("秘纹") == 400, "shop 秘纹 price != 400")
check(prices.get("额外技能") == 450, "shop 额外技能 price != 450")
check(prices.get("精美礼物") == 250, "shop 精美礼物 price != 250")
check(shop.get("refresh", {}).get("price") == 200, "shop refresh price != 200")
check(shop.get("refresh", {}).get("limit_per_run") == 3, "shop refresh limit != 3")
check(shop.get("chip_reroll_price") == 120, "chip reroll price != 120")
spirits = economy.get("spirits", [])
check(len(spirits) == 6, "spirits count %s != 6" % len(spirits))
check([s.get("name") for s in spirits] == ["骇浪精魄", "森灵精魄", "巨像精魄", "流风精魄", "煌冠精魄", "孽华精魄"],
      "spirit names mismatch")
check([s.get("base_price") for s in spirits] == [75, 100, 75, 100, 75, 75], "spirit base prices wrong")
check([s.get("limit_per_shop") for s in spirits] == [2] * 6, "spirit shop limits wrong")
check(economy.get("discounts") == {"employee_poxia_potential_pct": 85, "employee_poxia_ultimate_pct": 75},
      "shop discounts wrong")
acts = economy.get("act_coin_drops", {})
check(acts.get("multiplier") == 2, "act coin drop multiplier != 2")
act_data = acts.get("acts", {})
check(list(act_data.keys()) == ["act1", "act2", "act3"], "act keys wrong")
check(act_data.get("act1", {}).get("normal") == [300, 390], "act1 normal drop range wrong")
check(act_data.get("act3", {}).get("normal") == [720, 900], "act3 normal drop range wrong")
check(act_data.get("act1", {}).get("boss") == [900, 900], "act1 boss drop wrong")
check(act_data.get("act2", {}).get("boss") == [1420, 1420], "act2 boss drop wrong")
check(act_data.get("act3", {}).get("boss") == [1800, 1800], "act3 boss drop wrong")
check(economy.get("white_room", {}).get("coin_per_fully_recorded_enemy") == 40,
      "white room bonus != 40")

# ---------------------------------------------------------------- 其余表
events = load("events.json") or []
check(len(events) == 12, "event count %s != 12" % len(events))
for e in events:
    check(len(e.get("options", [])) == 3, "event %s options %s" % (e.get("id"), len(e.get("options", []))))
funcs = load("functions.json") or []
check(len(funcs) == 580, "function count %s != 580" % len(funcs))
kojo = [f for f in funcs if f.get("is_kojo")]
check(len(kojo) == 56, "kojo count %s != 56" % len(kojo))
for n in ("events.json", "actions.json", "encounters.json", "player.json", "csv_index.json",
          "chips.json", "commands.json", "responses.json", "milestones.json", "economy.json"):
    load(n)

tut = load("tutorial.json") or {}
check(len(tut.get("chapters", [])) >= 3, "tutorial chapters < 3")
tut_text = " ".join([str(c.get("title", "")) + " " + " ".join(c.get("lines", [])) for c in tut.get("chapters", [])])
check("%" not in tut_text, "tutorial has half-width %")

# ---------------------------------------------------------------- Dialogic 23 .dtl
dtl_rel = ["story/common/opening.dtl", "story/partners/laru/intro.dtl"]
for lv in range(1, 6):
    dtl_rel.append("story/partners/laru/bond_lv%d.dtl" % lv)
dtl_rel.append("story/partners/laru/truth_deja_vu.dtl")
for key in ("ending_01_normal", "ending_02_true", "ending_03_special"):
    dtl_rel.append("story/partners/laru/%s.dtl" % key)
for slug in ("betty", "portia", "perna", "vega"):
    for ch in range(1, 4):
        dtl_rel.append("story/common/employees/%s_ch%d.dtl" % (slug, ch))
check(len(dtl_rel) == 23, "dialogic dtl count %s != 23" % len(dtl_rel))
for rel in dtl_rel:
    p = os.path.join(ROOT, rel)
    if not os.path.exists(p):
        errors.append("missing dialogic dtl " + rel)
        continue
    with open(p, encoding="utf-8") as f:
        content = f.read()
    check(content.strip() != "", "empty dialogic dtl " + rel)
    check("%CALLNAME" not in content, "dialogic dtl has %%CALLNAME: " + rel)
    check("〔变量〕" not in content, "dialogic dtl has 〔变量〕: " + rel)

if errors:
    print("FAIL")
    for e in errors:
        print(" -", e)
    sys.exit(1)
print("PASS skills=%d(chips=%d commands=%d responses=%d) potentials=%d enemies=%d actions=%d "
      "events=%d employees=%d milestones=%d kojo=%d csv=%d dtl=%d" % (
          len(skills), len(chips), len(commands), len(responses), len(pots), len(enemies),
          len(actions), len(events), len(emps), len(levels), len(kojo),
          int(counts.get("csv_files", 0)), len(dtl_rel)))
