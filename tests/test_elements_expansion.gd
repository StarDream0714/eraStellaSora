extends SceneTree

## 批次 D 专项回归：六属性 / 破韧共鸣 / 魔王指令协同 / 六变体首领 / 14 秘纹 / 14 额外技能 / 条件 71·72 / 图鉴与教程。

var n: int = 0
var fail: Array[String] = []

func ck(ok: bool, msg: String) -> void:
    n += 1
    if not ok:
        fail.append(msg)
        print("FAIL ", msg)

func _initialize() -> void:
    var reg := EraDataRegistry.new()
    _test_elements(reg)
    _test_weakness_positive()
    _test_break_resonance()
    _test_command_synergy()
    _test_boss_variants(reg)
    _test_chips_and_skills(reg)
    _test_chip_mechanics()
    _test_extra_skill_mechanics()
    _test_conditions(reg)
    _test_tutorial(reg)
    await _test_gallery()
    print("CHECKS ", n, " FAILURES ", fail.size())
    if fail.is_empty():
        print("ELEMENTS_EXPANSION_PASS")
        quit(0)
    else:
        print("ELEMENTS_EXPANSION_FAIL")
        quit(1)

# ───────────────────────────── helpers ─────────────────────────────

func _eng(enemy_id: int = 1, config: Dictionary = {}) -> BattleEngine:
    var e := BattleEngine.new()
    var cfg := {"enemy_id": enemy_id, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}], "command_points": 5}
    for k in config.keys():
        cfg[k] = config[k]
    e.start_battle(cfg)
    return e

func _weak(e: BattleEngine, elems: Array) -> void:
    e.state.enemy_weaknesses.clear()
    for w in elems:
        e.state.enemy_weaknesses.append(str(w))

func _events_of(e: BattleEngine, t: String) -> Array:
    var out: Array = []
    for ev in e.events:
        if str(ev.type) == t:
            out.append(ev)
    return out

func _has_event(e: BattleEngine, t: String) -> bool:
    return not _events_of(e, t).is_empty()

func _seed_with_first_roll_at_most(threshold: int) -> int:
    for s in range(1, 500):
        var probe := RandomNumberGenerator.new()
        probe.seed = s
        if probe.randi_range(1, 100) <= threshold:
            return s
    return 1

func _scan_buttons(node: Node, needles: Array, hits: Array[String]) -> void:
    if node is Button:
        var t := str((node as Button).text)
        for needle in needles:
            if t.contains(str(needle)):
                hits.append(t)
    for ch in node.get_children():
        _scan_buttons(ch, needles, hits)

# ───────────────────── 1. 官方六属性统一校验 ─────────────────────

func _test_elements(reg: EraDataRegistry) -> void:
    var expected: Array[String] = ["光", "暗", "水", "火", "地", "风"]
    ck("、".join(ElementSystem.ELEMENTS) == "光、暗、水、火、地、风", "ELEMENTS order = 光暗水火地风")

    var partners: Array = reg.load_table("partners")
    var laru: Dictionary = {}
    var no_thunder := true
    for p in partners:
        if str(p.get("id", "")) == "laru":
            laru = p
        if str(p.get("element", "")) == "雷":
            no_thunder = false
    ck(not laru.is_empty() and str(laru.get("element", "")) == "光", "laru element = 光")
    ck(no_thunder, "partners.json has no 雷 element")
    ck(ElementSystem.normalize("雷") == "光", "normalize 雷 -> 光")
    ck(ElementSystem.normalize("火") == "火", "normalize 火 unchanged")

    for e in expected:
        var sp := ElementSystem.spec(e)
        ck(not sp.is_empty() and str(sp.get("name", "")) == e, "spec %s exists" % e)
        ck(str(sp.get("break_name", "")) != "" and str(sp.get("break_short", "")) != "" and str(sp.get("break_desc", "")) != "" and str(sp.get("cmd_short", "")) != "" and str(sp.get("cmd_desc", "")) != "", "spec %s complete fields" % e)
        ck(ElementSystem.build_element_tooltip(e) != "", "build_element_tooltip %s" % e)
        ck(ElementSystem.build_weakness_tooltip(["光"], e) != "", "build_weakness_tooltip %s" % e)
    var summary := ElementSystem.build_all_elements_summary()
    ck(summary != "", "build_all_elements_summary nonempty")
    var summary_ok := true
    for e in expected:
        if not summary.contains(e):
            summary_ok = false
    ck(summary_ok, "summary covers all six elements")
    ck(ElementSystem.matches_weakness("光", ["风", "光"]), "matches_weakness positive")
    ck(not ElementSystem.matches_weakness("光", ["暗", "火"]), "matches_weakness negative")

# ─────────────── 2. 纯正向弱点克制（削韧 +35％，零负惩罚） ───────────────
# 备注：若 battle_engine.gd 的 _apply_toughness_damage() 仍引用不存在的
# state.enemy_toughness，则本段与 chip8 / skill21 的削韧断言会失败并打印
# Invalid access to property 'enemy_toughness'；应改用 BattleState.toughness。

func _test_weakness_positive() -> void:
    var matched := _eng(1)
    matched.state.player_element = "光"
    _weak(matched, ["光"])
    matched.state.toughness = 100
    var t0: int = matched.state.toughness
    matched._apply_toughness_damage(20, 0)
    var drop_match: int = t0 - matched.state.toughness

    var unmatched := _eng(1)
    unmatched.state.player_element = "光"
    _weak(unmatched, ["火"])
    unmatched.state.toughness = 100
    var u0: int = unmatched.state.toughness
    unmatched._apply_toughness_damage(20, 0)
    var drop_unmatch: int = u0 - unmatched.state.toughness

    ck(drop_match == 27 and drop_unmatch == 20, "weakness toughness 20 -> 27 (+35%), unmatched stays 20")
    ck(drop_match > drop_unmatch, "matched toughness clearly higher")

    var dh_match := _eng(1)
    dh_match.state.player_element = "光"
    _weak(dh_match, ["光"])
    dh_match.state.enemy_def = 0
    dh_match.state.player_crit = 0
    dh_match.state.staggered = false
    dh_match.state.attack_cmd_ready = false
    var dmg_match: int = dh_match._damage_player(100, 0)

    var dh_unmatch := _eng(1)
    dh_unmatch.state.player_element = "光"
    _weak(dh_unmatch, ["火"])
    dh_unmatch.state.enemy_def = 0
    dh_unmatch.state.player_crit = 0
    dh_unmatch.state.staggered = false
    dh_unmatch.state.attack_cmd_ready = false
    var dmg_unmatch: int = dh_unmatch._damage_player(100, 0)

    ck(dmg_match == dmg_unmatch and dmg_unmatch > 0, "unmatched HP damage has zero penalty")
    ck(drop_unmatch == 20, "unmatched base toughness has zero penalty")

# ─────────── 3. 通用六属性「破韧共鸣」全 6 种实战验证 ───────────

func _res(elem: String) -> BattleEngine:
    var e := _eng(1)
    e.state.player_element = elem
    e.state.player_energy = 0
    e.state.player_shield = 0
    return e

func _test_break_resonance() -> void:
    # 光：+25 能量 & 下次必暴/穿甲 30％
    var light := _res("光")
    light._trigger_stagger(0)
    ck(int(light.state.player_energy) == 25, "break 光 energy +25")
    ck(bool(light.state.resonance_next_crit) and int(light.state.resonance_next_pierce) == 30, "break 光 next crit/pierce 30")
    light._flush_resonance_next_attack()
    ck(bool(light.state.force_crit_next) and int(light.state.next_attack_pen) == 30, "break 光 flushed to next attack")

    # 暗：2 回合 20％ 易伤 & 真实伤害
    var dark := _res("暗")
    dark.state.enemy_hp = 1000
    dark.state.enemy_max_hp = 1000
    var dark_hp0: int = dark.state.enemy_hp
    dark._trigger_stagger(0)
    ck(int(dark.state.enemy_vuln_pct) == 20 and int(dark.state.enemy_vuln_turns) == 2, "break 暗 vuln 20/2")
    ck(dark_hp0 - dark.state.enemy_hp == 60, "break 暗 true damage 6% max hp")

    # 水：2 回合水浸 & 2 回合破防 25％
    var water := _res("水")
    water._trigger_stagger(0)
    ck(int(water.state.enemy_soak_turns) == 2, "break 水 soak 2")
    ck(int(water.state.enemy_def_reduce_pct) == 25 and int(water.state.enemy_def_reduce_turns) == 2, "break 水 def -25/2")

    # 火：3 回合灼烧 + 2 回合 15％ 易伤，且回合末实际灼烧
    var fire := _res("火")
    fire.state.enemy_hp = 1000
    fire.state.enemy_max_hp = 1000
    fire._trigger_stagger(0)
    ck(int(fire.state.enemy_burn_turns) == 3, "break 火 burn turns 3")
    ck(int(fire.state.enemy_vuln_pct) == 15 and int(fire.state.enemy_vuln_turns) == 2, "break 火 vuln 15/2")
    var burn: int = int(fire.state.enemy_burn_dmg)
    ck(burn == 42, "break 火 burn formula = max(4% maxhp, 90% atk)")
    var fire_hp0: int = fire.state.enemy_hp
    fire._end_turn()
    ck(fire_hp0 - fire.state.enemy_hp == burn, "break 火 burn tick actually damages")
    ck(_has_event(fire, "BURN_TICK"), "break 火 emits BURN_TICK")

    # 地：8％ 最大 HP 护盾 & 2 回合防 +25％
    var earth := _res("地")
    earth._trigger_stagger(0)
    ck(int(earth.state.player_shield) == earth.state.player_max_hp * 8 / 100, "break 地 shield 8% max hp")
    ck(int(earth.state.player_def_buff_pct) == 25 and int(earth.state.player_def_buff_turns) == 2, "break 地 def +25/2")

    # 风：冷却中技能 CD -1 & 2 回合迅风（速度 +4、终伤 +15％）
    var wind := _res("风")
    wind.state.player_cd = {1: 3, 2: 2, 3: 1}
    wind._trigger_stagger(0)
    ck(int(wind.state.player_cd[1]) == 2 and int(wind.state.player_cd[2]) == 1 and int(wind.state.player_cd[3]) == 0, "break 风 all cooldowns -1")
    ck(int(wind.state.player_spd_buff_val) == 4 and int(wind.state.player_spd_buff_turns) == 2, "break 风 spd +4/2")
    ck(int(wind.state.element_dmg_buff_pct) == 15 and int(wind.state.element_dmg_buff_turns) == 2, "break 风 final dmg +15/2")

# ───────── 4. 通用六属性「魔王指令属性协同」全 6 种实战验证 ─────────

func _cmd_engine(elem: String) -> BattleEngine:
    var e := _eng(1)
    e.state.player_element = elem
    e.state.command_points = 5
    e.state.player_energy = 0
    return e

func _test_command_synergy() -> void:
    var light := _cmd_engine("光")
    light._apply_command(2)
    ck(int(light.state.player_energy) == 15 and int(light.state.next_attack_crit_bonus) == 25, "cmd 光 energy +15 / crit +25")

    var dark := _cmd_engine("暗")
    dark._apply_command(2)
    ck(int(dark.state.enemy_vuln_pct) == 15 and int(dark.state.enemy_vuln_turns) == 2, "cmd 暗 vuln 15/2")

    var water := _cmd_engine("水")
    water.state.player_hp = water.state.player_max_hp - 200
    water._apply_command(2)
    ck(int(water.state.enemy_soak_turns) == 1, "cmd 水 soak 1")
    ck(int(water.state.player_hp) == water.state.player_max_hp - 200 + water.state.player_max_hp * 6 / 100, "cmd 水 heal 6% max hp")

    var fire := _cmd_engine("火")
    fire._apply_command(2)
    ck(int(fire.state.enemy_burn_turns) == 2 and int(fire.state.enemy_burn_dmg) > 0, "cmd 火 burn 2")
    ck(int(fire.state.next_attack_bonus_dmg_pct) == 20, "cmd 火 next final dmg +20")

    var earth := _cmd_engine("地")
    earth._apply_command(2)
    ck(int(earth.state.player_shield) == earth.state.player_max_hp * 6 / 100, "cmd 地 shield 6% max hp")
    ck(int(earth.state.next_attack_extra_toughness) == 15, "cmd 地 next extra toughness 15")

    var wind := _cmd_engine("风")
    wind.state.player_cd = {1: 3, 2: 2}
    wind._apply_command(2)
    ck(int(wind.state.player_cd[1]) == 2, "cmd 风 longest cd -1")
    ck(int(wind.state.next_attack_bonus_dmg_pct) == 15, "cmd 风 next final dmg +15")
    ck(int(wind.state.player_spd_buff_val) == 3 and int(wind.state.player_spd_buff_turns) == 2, "cmd 风 spd +3/2")

# ───── 5. 新变体首领 106/107/116/117/131/132 与 30 敌图鉴/持久化 ─────

func _test_boss_variants(reg: EraDataRegistry) -> void:
    var all_enemies: Array = reg.enemies()
    ck(all_enemies.size() == 30, "enemies 30")
    var legal_weak := true
    var covered: Dictionary = {}
    for e in all_enemies:
        var ws: Array = e.get("weaknesses", [])
        if ws.size() < 1 or ws.size() > 2:
            legal_weak = false
        for w in ws:
            if not ElementSystem.ELEMENTS.has(str(w)):
                legal_weak = false
            covered[str(w)] = true
    ck(legal_weak, "all 30 enemies have 1-2 legal six-element weaknesses")
    ck(covered.size() == 6, "weakness distribution covers all six elements")

    var action_ids: Dictionary = {}
    for a in reg.actions():
        action_ids[int(a.get("id", -1))] = true
    var wr := WhiteRoomSystem.new(reg)
    var meta := MetaProfile.new()
    var boss_act := {106: 1, 107: 1, 116: 2, 117: 2, 131: 3, 132: 3}
    for eid in [106, 107, 116, 117, 131, 132]:
        var be: Dictionary = reg.enemy_by_id(eid)
        ck(not be.is_empty(), "boss %d exists" % eid)
        var image_path := str(be.get("image", ""))
        ck(FileAccess.file_exists(image_path), "boss %d image file exists" % eid)
        var tex := load(image_path) as Texture2D
        ck(tex != null, "boss %d texture loads" % eid)
        ck(action_ids.has(int(be.get("default_action_id", -1))), "boss %d default action exists" % eid)
        var rules_ok := true
        for r in be.get("rules", []):
            if not action_ids.has(int(r.get("action_id", -1))):
                rules_ok = false
        ck(rules_ok, "boss %d all rule actions exist" % eid)
        ck(int(wr.get_enemy_entry(eid, meta).get("act", 0)) == int(boss_act[eid]), "boss %d white room act" % eid)

        var battle := _eng(eid, {"player_hp": 99999, "player_max_hp": 99999, "player_atk": 80, "player_spd": 20})
        var steps := 0
        for i in range(5):
            if battle.state.phase != "AWAITING_COMMAND":
                break
            var evs := battle.submit_command(0)
            ck(evs.size() > 0, "boss %d turn %d emits events" % [eid, i + 1])
            steps += 1
        ck(steps >= 3, "boss %d runs battle steps" % eid)
        ck(battle.state.player_hp > 0 and battle.state.enemy_hp > 0, "boss %d battle stable" % eid)

    var run := RunState.create(1, 1)
    run.act_bosses = {"1": 106, "2": 117, "3": 131}
    var rt := RunState.from_dict(run.to_dict())
    ck(rt.act_bosses == {"1": 106, "2": 117, "3": 131}, "act_bosses to_dict/from_dict roundtrip")
    ck(rt.get_act_boss(1) == 106 and rt.get_act_boss(2) == 117 and rt.get_act_boss(3) == 131, "restored get_act_boss")
    var old := RunState.from_dict({"run_seed": 1})
    ck(old.act_bosses == {"1": 105, "2": 115, "3": 130}, "old save missing act_bosses falls back to 105/115/130")
    ck(old.get_act_boss(1) == 105 and old.get_act_boss(2) == 115 and old.get_act_boss(3) == 130, "old save fallback get_act_boss")

    var rng2 := RandomNumberGenerator.new()
    rng2.seed = 3
    var tower := TowerEngine.new(reg, rng2)
    tower.start_new_run(1, 21)
    ck([105, 106, 107].has(int(tower.run.act_bosses["1"])), "tower act1 boss in pool")
    ck([115, 116, 117].has(int(tower.run.act_bosses["2"])), "tower act2 boss in pool")
    ck([130, 131, 132].has(int(tower.run.act_bosses["3"])), "tower act3 boss in pool")
    tower.run.act_bosses = {"1": 107, "2": 116, "3": 132}
    tower.run.current_floor = 6
    tower.run.phase = "ROUTE_SELECT"
    tower.begin_floor()
    ck(tower.current_enemy_id == 107, "6F reads act_bosses[1]")
    tower.run.current_floor = 13
    tower.run.phase = "ROUTE_SELECT"
    tower.begin_floor()
    ck(tower.current_enemy_id == 116, "13F reads act_bosses[2]")
    tower.run.current_floor = 20
    tower.run.phase = "ROUTE_SELECT"
    tower.begin_floor()
    ck(tower.current_enemy_id == 132, "20F reads act_bosses[3]")

# ───────── 6. 14 秘纹（1..14）与 14 额外技能（13..26）资源与实战机制 ─────────

func _test_chips_and_skills(reg: EraDataRegistry) -> void:
    var skills: Array = reg.skills()
    ck(skills.size() == 18, "skills 18")
    var skill13: Dictionary = {}
    for sk in skills:
        if int(sk.get("id", -1)) == 13:
            skill13 = sk
    ck(not skill13.is_empty() and str(skill13.get("name", "")) == "破甲斩击", "skills[13].name = 破甲斩击")
    var chips: Array = reg.chips()
    ck(chips.size() == 14, "chips 14")

    for cid in range(1, 15):
        ck(UIIcons.chip_texture(cid) != null, "chip_texture %d non-null" % cid)
    for sid in range(13, 27):
        ck(UIIcons.skill_texture(sid) != null, "skill_texture %d non-null" % sid)

    var rng := RandomNumberGenerator.new()
    rng.seed = 123
    var rd := RewardDraft.new(reg, rng)
    var run := RunState.create(1, 1)

    # 秘纹抽取池：13 张常规（2 为羁绊专属，不入池）
    for cid in range(1, 15):
        run.chips.clear()
        for x in range(1, 15):
            run.chips[str(x)] = 3
        run.chips[str(cid)] = 0
        var got: Array[int] = rd.draft_chips(run)
        if cid == 2:
            ck(not got.has(2), "bond chip 2 excluded from draft pool")
        else:
            ck(got.has(cid), "draft chip pool covers %d" % cid)

    # 额外技能抽取池：12 个常规（16/17 羁绊专属，不入池）
    for sid in range(13, 27):
        run.unlocked_extra_skills.clear()
        for x in range(13, 27):
            if x != sid and x != 16 and x != 17:
                run.unlocked_extra_skills.append(x)
        var got2: Array[int] = rd.draft_extra_skills(run)
        if sid == 16 or sid == 17:
            ck(not got2.has(sid), "bond skill %d excluded from draft pool" % sid)
        else:
            ck(got2.has(sid), "draft extra skill pool covers %d" % sid)

func _test_chip_mechanics() -> void:
    # 秘纹 8：削韧 +40％；触发失衡额外回能 20
    var c8a := _eng(1)
    c8a.state.player_element = "光"
    _weak(c8a, ["火"])
    c8a.state.toughness = 100
    var c8t0: int = c8a.state.toughness
    c8a._apply_toughness_damage(20, 8)
    ck(c8t0 - c8a.state.toughness == 28, "chip8 toughness +40% (20 -> 28)")
    var c8b := _eng(1)
    c8b.state.player_element = "暗"
    _weak(c8b, ["火"])
    c8b.state.enemy_hp = 1000
    c8b.state.enemy_max_hp = 1000
    c8b.state.toughness = 1
    c8b.state.player_energy = 0
    c8b._apply_toughness_damage(10, 8)
    ck(bool(c8b.state.staggered) and int(c8b.state.player_energy) == 20, "chip8 break +20 energy")

    # 秘纹 9：暴击率 +30、暴伤 +35
    var crit_seed := _seed_with_first_roll_at_most(30)
    var c9 := _eng(1, {"seed": crit_seed})
    c9.state.enemy_def = 0
    c9.state.player_crit = 0
    c9.rules[0].chip_id = 9
    var c9hp0: int = c9.state.enemy_hp
    c9._execute_player_skill(13, c9._skill_spec(13), c9.rules[0])
    var c9dmg: int = c9hp0 - c9.state.enemy_hp
    var c0 := _eng(1, {"seed": crit_seed})
    c0.state.enemy_def = 0
    c0.state.player_crit = 0
    var c0hp0: int = c0.state.enemy_hp
    c0._execute_player_skill(13, c0._skill_spec(13), c0.rules[0])
    var c0dmg: int = c0hp0 - c0.state.enemy_hp
    ck(c9dmg > c0dmg, "chip9 +30% crit rate converts into crit")
    var c9f := _eng(1)
    c9f.state.enemy_def = 0
    c9f.state.player_crit = 0
    c9f.state.force_crit_next = true
    c9f.rules[0].chip_id = 9
    var c9fhp0: int = c9f.state.enemy_hp
    c9f._execute_player_skill(13, c9f._skill_spec(13), c9f.rules[0])
    var c9fdmg: int = c9fhp0 - c9f.state.enemy_hp
    var c0f := _eng(1)
    c0f.state.enemy_def = 0
    c0f.state.player_crit = 0
    c0f.state.force_crit_next = true
    var c0fhp0: int = c0f.state.enemy_hp
    c0f._execute_player_skill(13, c0f._skill_spec(13), c0f.rules[0])
    var c0fdmg: int = c0fhp0 - c0f.state.enemy_hp
    ck(c9fdmg > c0fdmg, "chip9 +35% crit damage")

    # 秘纹 10：弱点匹配终伤 +35％
    var c10 := _eng(1)
    _weak(c10, ["光"])
    c10.state.enemy_def = 0
    c10.state.player_crit = 0
    c10.state.force_crit_next = true
    c10.rules[0].chip_id = 10
    var c10hp0: int = c10.state.enemy_hp
    c10._execute_player_skill(13, c10._skill_spec(13), c10.rules[0])
    var c10dmg: int = c10hp0 - c10.state.enemy_hp
    var c10b := _eng(1)
    _weak(c10b, ["光"])
    c10b.state.enemy_def = 0
    c10b.state.player_crit = 0
    c10b.state.force_crit_next = true
    var c10bhp0: int = c10b.state.enemy_hp
    c10b._execute_player_skill(13, c10b._skill_spec(13), c10b.rules[0])
    var c10bdmg: int = c10bhp0 - c10b.state.enemy_hp
    ck(c10dmg > c10bdmg, "chip10 weakness final damage +35%")

    # 秘纹 11：除本技能外最长冷却 CD -1
    var c11 := _eng(1)
    c11.state.player_cd = {1: 3}
    c11.rules[0].chip_id = 11
    c11._execute_player_skill(0, c11._skill_spec(0), c11.rules[0])
    ck(int(c11.state.player_cd[1]) == 2, "chip11 longest other cooldown -1")

    # 秘纹 12：2 回合 15％ 易伤 + 15％ 破防
    var c12 := _eng(1)
    c12.rules[0].chip_id = 12
    c12._execute_player_skill(13, c12._skill_spec(13), c12.rules[0])
    ck(int(c12.state.enemy_vuln_pct) == 15 and int(c12.state.enemy_vuln_turns) == 2, "chip12 vuln 15/2")
    ck(int(c12.state.enemy_def_reduce_pct) == 15 and int(c12.state.enemy_def_reduce_turns) == 2, "chip12 def reduce 15/2")

    # 秘纹 13：敌方持有减益时回复 6％ 最大 HP
    var c13 := _eng(1)
    c13.state.enemy_vuln_turns = 1
    c13.state.enemy_vuln_pct = 15
    c13.state.player_hp = c13.state.player_max_hp - 100
    c13.rules[0].chip_id = 13
    var c13hp0: int = c13.state.player_hp
    c13._execute_player_skill(13, c13._skill_spec(13), c13.rules[0])
    ck(c13.state.player_hp - c13hp0 == c13.state.player_max_hp * 4 / 100, "chip13 heals 4% max hp on debuffed target")

    # 秘纹 14：低血 / 响应时终效 +35％ 并获 7％ 最大 HP 护盾
    var c14 := _eng(1)
    c14.state.player_hp = c14.state.player_max_hp * 50 / 100
    c14.state.player_shield = 0
    c14.rules[0].chip_id = 14
    c14._execute_player_skill(13, c14._skill_spec(13), c14.rules[0])
    ck(int(c14.state.player_shield) >= c14.state.player_max_hp * 7 / 100, "chip14 low hp grants 7% max hp shield")

func _test_extra_skill_mechanics() -> void:
    # 21 弱点狙击：匹配时额外削韧 20 且终伤 +35％
    var s21m := _eng(1)
    _weak(s21m, ["光"])
    s21m.state.enemy_def = 0
    s21m.state.player_crit = 0
    s21m.state.enemy_hp = 99999
    s21m.state.enemy_max_hp = 99999
    s21m.state.toughness = 100
    var s21m_hp0: int = s21m.state.enemy_hp
    var s21m_t0: int = s21m.state.toughness
    s21m._execute_player_skill(21, s21m._skill_spec(21), s21m.rules[0])
    var s21m_dmg: int = s21m_hp0 - s21m.state.enemy_hp
    var s21m_td: int = s21m_t0 - s21m.state.toughness
    var s21n := _eng(1)
    _weak(s21n, ["火"])
    s21n.state.enemy_def = 0
    s21n.state.player_crit = 0
    s21n.state.enemy_hp = 99999
    s21n.state.enemy_max_hp = 99999
    s21n.state.toughness = 100
    var s21n_hp0: int = s21n.state.enemy_hp
    var s21n_t0: int = s21n.state.toughness
    s21n._execute_player_skill(21, s21n._skill_spec(21), s21n.rules[0])
    var s21n_dmg: int = s21n_hp0 - s21n.state.enemy_hp
    var s21n_td: int = s21n_t0 - s21n.state.toughness
    ck(s21m_dmg > s21n_dmg, "skill21 weakness final damage +35%")
    ck(s21m_td == 27 and s21n_td == 0, "skill21 weakness-gated extra toughness 20 -> 27 (no extra when unmatched)")

    # 22 蚀痕连刺：4 段 & 2 回合 15％ 易伤
    var s22 := _eng(1)
    s22.state.enemy_def = 0
    s22.state.enemy_hp = 99999
    s22.state.enemy_max_hp = 99999
    s22._execute_player_skill(22, s22._skill_spec(22), s22.rules[0])
    var hits22 := 0
    for ev in _events_of(s22, "PLAYER_SKILL"):
        if int(ev.data.get("skill_id", -1)) == 22:
            hits22 = int(ev.data.get("hits", 0))
    ck(hits22 == 4, "skill22 4-hit")
    ck(int(s22.state.enemy_vuln_pct) == 15 and int(s22.state.enemy_vuln_turns) == 2, "skill22 vuln 15/2")

    # 23 律动回响：回能 / 护盾 / field_turns +1
    var s23 := _eng(1)
    s23.state.field_turns = 2
    s23.state.player_energy = 0
    s23.state.player_shield = 0
    s23._execute_player_skill(23, s23._skill_spec(23), s23.rules[0])
    ck(int(s23.state.field_turns) == 3, "skill23 field_turns +1")
    ck(int(s23.state.player_energy) >= 30, "skill23 energy +30")
    ck(int(s23.state.player_shield) >= s23.state.player_max_hp * 9 / 100, "skill23 shield 9% max hp")

    # 24 炽焰烙印：3 回合灼烧 + 2 回合 15％ 易伤
    var s24 := _eng(1)
    s24.state.enemy_hp = 1000
    s24.state.enemy_max_hp = 1000
    s24._execute_player_skill(24, s24._skill_spec(24), s24.rules[0])
    ck(int(s24.state.enemy_burn_turns) == 3 and int(s24.state.enemy_burn_dmg) > 0, "skill24 burn 3")
    ck(int(s24.state.enemy_vuln_pct) == 15 and int(s24.state.enemy_vuln_turns) == 2, "skill24 vuln 15/2")

    # 25 迅捷步法：速度 +5、攻击 +20％、其他冷却技能 CD -1
    var s25 := _eng(1)
    s25.state.player_cd = {1: 2, 2: 1}
    s25._execute_player_skill(25, s25._skill_spec(25), s25.rules[0])
    ck(int(s25.state.player_spd_buff_val) == 5 and int(s25.state.player_spd_buff_turns) == 2, "skill25 spd +5/2")
    ck(int(s25.state.player_atk_buff_pct) == 20 and int(s25.state.player_atk_buff_turns) == 2, "skill25 atk +20/2")
    ck(int(s25.state.player_cd[1]) == 1 and int(s25.state.player_cd[2]) == 0, "skill25 other cooldowns -1")

    # 26 破势终结：异常条件增益 + 回复 10％ 最大 HP
    var s26c := _eng(1)
    s26c.state.enemy_def = 0
    s26c.state.enemy_hp = 99999
    s26c.state.enemy_max_hp = 99999
    s26c.state.player_crit = 0
    s26c.state.player_hp = 300
    s26c.state.enemy_vuln_turns = 2
    s26c.state.enemy_vuln_pct = 15
    var s26c_hp0: int = s26c.state.enemy_hp
    var s26c_php0: int = s26c.state.player_hp
    s26c._execute_player_skill(26, s26c._skill_spec(26), s26c.rules[0])
    var s26c_dmg: int = s26c_hp0 - s26c.state.enemy_hp
    var s26c_heal: int = s26c.state.player_hp - s26c_php0
    var s26n := _eng(1)
    s26n.state.enemy_def = 0
    s26n.state.enemy_hp = 99999
    s26n.state.enemy_max_hp = 99999
    s26n.state.player_crit = 0
    s26n.state.player_hp = 300
    var s26n_hp0: int = s26n.state.enemy_hp
    s26n._execute_player_skill(26, s26n._skill_spec(26), s26n.rules[0])
    var s26n_dmg: int = s26n_hp0 - s26n.state.enemy_hp
    ck(s26c_dmg > s26n_dmg, "skill26 conditional final damage +45%")
    ck(s26c_heal == s26c.state.player_max_hp * 6 / 100, "skill26 conditional heal 6% max hp")

# ───────────────── 7. 战术条件 71 / 72 ─────────────────

func _test_conditions(reg: EraDataRegistry) -> void:
    var s := BattleState.new()
    s.player_element = "光"
    s.enemy_weaknesses.clear()
    s.enemy_weaknesses.append("光")
    s.enemy_weaknesses.append("风")
    ck(GambitEvaluator.evaluate(71, 0, s), "cond71 positive")
    s.enemy_weaknesses.clear()
    s.enemy_weaknesses.append("火")
    ck(not GambitEvaluator.evaluate(71, 0, s), "cond71 negative")

    s.enemy_vuln_turns = 2
    ck(GambitEvaluator.evaluate(72, 0, s), "cond72 vuln positive")
    s.enemy_vuln_turns = 0
    s.enemy_soak_turns = 1
    ck(GambitEvaluator.evaluate(72, 0, s), "cond72 soak positive")
    s.enemy_soak_turns = 0
    s.enemy_burn_turns = 3
    ck(GambitEvaluator.evaluate(72, 0, s), "cond72 burn positive")
    s.enemy_burn_turns = 0
    ck(not GambitEvaluator.evaluate(72, 0, s), "cond72 negative")

    var run := RunState.create(1, 1)
    ck(GambitFormatter.condition_text(reg, run, 71, 0) == "敌方弱点匹配我方属性", "condition_text 71")
    ck(GambitFormatter.condition_text(reg, run, 72, 0) == "敌方持有属性异常（易伤/水浸/灼烧）", "condition_text 72")

# ───────────── 8. 图鉴删减校验 & 教程同步校验 ─────────────

func _test_tutorial(reg: EraDataRegistry) -> void:
    var tut: Dictionary = reg.load_table("tutorial")
    var all_text := ""
    for ch in tut.get("chapters", []):
        all_text += str(ch.get("title", "")) + " " + " ".join(ch.get("lines", [])) + " "
    var all_tooltips := ""
    for e in ElementSystem.ELEMENTS:
        ck(all_text.contains(e), "tutorial mentions element %s" % e)
        all_tooltips += ElementSystem.build_element_tooltip(e) + "\n"
        all_tooltips += ElementSystem.build_weakness_tooltip([e], e) + "\n"
        all_tooltips += ElementSystem.build_weakness_tooltip(["光"], e) + "\n"
    var summary := ElementSystem.build_all_elements_summary()
    ck(all_text.contains("破韧效果"), "tutorial mentions 破韧效果")
    ck(all_text.contains("魔王指令"), "tutorial mentions 魔王指令")
    ck(all_text.contains("破甲斩击"), "tutorial mentions 破甲斩击")
    ck(all_tooltips.contains("破韧效果"), "element tooltip mentions 破韧效果")
    ck(summary.contains("六属性破韧效果与魔王指令协同速查"), "element summary title synced")
    var banned: Array[String] = ["无任何负面惩罚", "无任何惩罚", "零负面惩罚", "耀光爆裂", "暗蚀侵染", "激流浸润", "灼炎引燃", "岩垒回响", "疾风迅捷", "破韧共鸣"]
    for phrase in banned:
        ck(not all_tooltips.contains(phrase), "element tooltip has no legacy phrase %s" % phrase)
        ck(not summary.contains(phrase), "element summary has no legacy phrase %s" % phrase)
        ck(not all_text.contains(phrase), "tutorial has no legacy phrase %s" % phrase)

func _test_gallery() -> void:
    var tmp := "user://elements_expansion_%d" % Time.get_ticks_usec()
    var main = load("res://src/scenes/main.tscn").instantiate()
    get_root().add_child(main)
    await process_frame
    var c: GameController = main
    c.save_manager = SaveManager.new(tmp)
    c.start_new_game(1)

    var gal = load("res://src/scenes/gallery_view.tscn").instantiate()
    c.page_root.add_child(gal)
    gal.setup(c)
    await process_frame

    var tab4: Button = null
    for b in gal.find_children("*", "Button", true, false):
        if str((b as Button).text).contains("羁绊回想"):
            tab4 = b as Button
    ck(tab4 != null, "gallery 羁绊回想 tab button exists")
    if tab4 != null:
        tab4.pressed.emit()
    await process_frame
    ck(int(gal.get("tab")) == 4, "gallery switched to tab 4")

    var forbidden: Array[String] = []
    _scan_buttons(gal, ["试看", "Dialogic"], forbidden)
    ck(forbidden.is_empty(), "gallery tab4 has no 试看/Dialogic button text (got %s)" % str(forbidden))

    main.queue_free()
    await process_frame
    _delete_dir(tmp)

func _delete_dir(path: String) -> void:
    var d := DirAccess.open(path)
    if d == null:
        return
    d.list_dir_begin()
    var f := d.get_next()
    while f != "":
        if d.current_is_dir():
            _delete_dir(path.path_join(f))
        else:
            d.remove(f)
        f = d.get_next()
    d.list_dir_end()
    DirAccess.remove_absolute(path)