# -*- coding: utf-8 -*-
"""erastellasora: one-shot ERB/CSV -> Godot-readable JSON exporter.

原则：
1) 只读扫描源工程 ERB/CSV，绝不写回源工程；
2) 每张表要么从 ERB 直接解析，要么在代码里逐条对照源行号维护常量；
3) 不用旧版（.dsh-bak / v17 之前）的名字与字段；
4) 汇总计数写进 data/manifest.json，供 tools/validate_import.py 与
   src/core/data_registry.gd 双向核对。

重跑：python tools/import_era.py && python tools/validate_import.py
"""
import csv, hashlib, json, os, re, sys
from collections import Counter, defaultdict

SRC = os.environ.get("ERA_SRC", r"D:\Galgame\星塔旅人\03_era\eraStellaSora")
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data")
STORY = os.path.join(ROOT, "story")
DOCS = os.path.join(ROOT, "docs")
CSVOUT = os.path.join(DATA, "csv")
for p in (DATA, STORY, DOCS, CSVOUT):
    os.makedirs(p, exist_ok=True)

# 源文件相对路径
F_BATTLE = "ERB/BATTLE_V052.ERB"
F_UI = "ERB/BATTLE_V052_UI.ERB"
F_TOWER = "ERB/TOWER_V052.ERB"
F_MILESTONE = "ERB/MILESTONE_052.ERB"
F_RIFT = "ERB/RIFT_V052.ERB"
F_TUTORIAL = "ERB/TUTORIAL_V052.ERB"
F_SKILL = "ERB/SKILL_V052.ERB"
F_POTENTIAL = "ERB/POTENTIAL_V052.ERB"
F_MONSTER = "ERB/MONSTER_V052.ERB"
F_COMMON = "ERB/COMMON_V052.ERB"

_cache = {}


def dump(name, obj):
    p = os.path.join(DATA, name)
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        json.dump(obj, f, ensure_ascii=False, indent=2)
        f.write("\n")
    return p


def read(p):
    with open(p, "r", encoding="utf-8-sig") as f:
        return f.read().replace("\r\n", "\n").replace("\r", "\n")


def erb(rel):
    if rel not in _cache:
        _cache[rel] = read(os.path.join(SRC, rel))
    return _cache[rel]


def clean(t):
    t = t.strip()
    if t.startswith('"') and t.endswith('"'):
        t = t[1:-1]
    t = t.replace("\\n", " ").replace("\\t", " ")
    return t.strip()


FUNC_RE = re.compile(r"^@([A-Za-z0-9_]+)(?:\((.*?)\))?\s*$", re.M)
CALL_RE = re.compile(r"\bCALL\s+([A-Z_][A-Z0-9_]*)")
PRINT_RE = re.compile(r"^\s*(PRINTFORML|PRINTPLAINFORM|PRINTFORM|PRINTL|PRINT)\s+(.*)$")
SAY_RE = re.compile(r'CALL\s+SAY[WL]\("(.*)"\)')
BTN_RE = re.compile(r'PRINTBUTTON\s+"(.*?)"\s*,')
FLAG_RE = re.compile(r"\b(FLAG|CFLAG|TFLAG|ABL|TALENT|EXP|BASE|MAXBASE|PALAM|MARK)\b(?::([^\s=<>+\-*/%]+))?")
PARAM_RE = re.compile(r"#DIM(S)?\s+([A-Za-z0-9_]+)")


# ---------------------------------------------------------------- 通用 ERB 切片
def func_body(src, name):
    """返回 @NAME 的函数体（不含函数头）。"""
    m = re.search(r"^@" + re.escape(name) + r"(?:\((.*?)\))?\s*$", src, re.M)
    if not m:
        raise SystemExit("function not found: " + name)
    start = m.end()
    m2 = re.search(r"^@", src[start:], re.M)
    return (src[start:start + m2.start()] if m2 else src[start:])


def if_chain(body):
    """把一级缩进的 IF/ELSEIF 链拆成 [(header, block)]。

    源 ERB 的分支头固定为一个 tab，内层嵌套是两/三个 tab，不会误切。
    """
    heads = list(re.finditer(r"^\t(?:IF|ELSEIF) (.*)$", body, re.M))
    out = []
    for i, m in enumerate(heads):
        start = m.end()
        stops = []
        if i + 1 < len(heads):
            stops.append(heads[i + 1].start())
        # 一级缩进的 ELSE/ENDIF 一定属于当前链，先截断可避免把链后代码算进最后一段
        tail = re.search(r"^\t(?:ELSE|ENDIF)\s*$", body[start:], re.M)
        if tail:
            stops.append(start + tail.start())
        end = min(stops) if stops else len(body)
        out.append((m.group(1).strip(), body[start:end]))
    return out


def split_ids(header):
    """从 'nm == 30 || nm == 39' / 'sk == 13' 这类标题里取出等值 id。"""
    return [int(x) for x in re.findall(r"==\s*(\d+)", header)]


def as_int(v, default=0):
    try:
        return int(str(v).strip())
    except (TypeError, ValueError):
        return default


# ---------------------------------------------------------------- 索引表
def parse_erb():
    funcs, texts = [], []
    flags = defaultdict(lambda: {"count": 0, "files": set(), "functions": set()})
    erb_dir = os.path.join(SRC, "ERB")
    files = []
    for base, dirs, fs in os.walk(erb_dir):
        for f in fs:
            if f.lower().endswith((".erb", ".erh")):
                files.append(os.path.join(base, f))
    for p in sorted(files):
        rel = os.path.relpath(p, SRC).replace("\\", "/")
        src = read(p)
        ms = list(FUNC_RE.finditer(src))
        for i, m in enumerate(ms):
            name = m.group(1); sig = m.group(2) or ""
            body = src[m.end():ms[i+1].start() if i+1 < len(ms) else len(src)]
            lines = body.split("\n")
            calls = CALL_RE.findall(body)
            params = [x.strip() for x in sig.split(",") if x.strip()]
            for d in PARAM_RE.findall(body):
                if d[1] not in params: params.append(d[1])
            texts_here = 0; choices = []
            for ln, raw in enumerate(lines, 1):
                s = raw.strip()
                if not s or s.startswith(";"): continue
                mm = SAY_RE.search(s)
                if mm:
                    texts.append({"file": rel, "function": name, "line": ln, "kind": "say", "text": mm.group(1)})
                    texts_here += 1; continue
                bm = BTN_RE.search(s)
                if bm: choices.append(clean(bm.group(1)))
                pm = PRINT_RE.match(s)
                if pm:
                    texts.append({"file": rel, "function": name, "line": ln, "kind": pm.group(1).lower(), "text": clean(pm.group(2))})
                    texts_here += 1
                for fm in FLAG_RE.finditer(s):
                    k = fm.group(1) + (":" + fm.group(2) if fm.group(2) else "")
                    flags[k]["count"] += 1; flags[k]["files"].add(rel); flags[k]["functions"].add(name)
            funcs.append({"name": name, "file": rel, "params": params, "calls": sorted(set(calls)),
                          "print_count": texts_here, "choices": choices,
                          "is_kojo": ("口上" in rel or name.startswith("KOJO_"))})
    flag_list = [{"name": k, "count": v["count"], "files": sorted(v["files"]), "functions": sorted(v["functions"])}
                 for k, v in sorted(flags.items())]
    return funcs, texts, flag_list


def parse_kv(rel, prefix):
    src = erb(rel)
    rows = defaultdict(dict)
    pat = re.compile(r"^\s*" + re.escape(prefix) + r"_([A-Z0-9_]+):(\d+)\s*=\s*(.*?)\s*$", re.M)
    for m in pat.finditer(src):
        rows[int(m.group(2))][m.group(1).lower()] = m.group(3)
    return [{"id": k, **rows[k]} for k in sorted(rows)]


# ---------------------------------------------------------------- 技能
# 0~3 的每段倍率写在 SKILL_V052.ERB 的 SK_M1~M4；
# 13~20 的能量/效果写在 BATTLE_V052.ERB 的 @BT_EXT_ACT 分支里。
SK_KIND = {0: "basic", 1: "main", 2: "sub", 3: "ultimate"}


def parse_ext_act():
    """解析 @BT_EXT_ACT(sk) 各分支，返回 {sk: {在源里出现的数字}}。"""
    body = func_body(erb(F_BATTLE), "BT_EXT_ACT")
    out = {}
    for header, blk in if_chain(body):
        if not header.startswith("sk =="):
            continue
        for sid in split_ids(header):
            e = {}
            m = re.search(r"BT_EN_GAIN_SKILL\((\d+)\)", blk)
            if m: e["energy_gain"] = int(m.group(1))
            m = re.search(r"BT_EN_GAIN\((\d+)\)", blk)
            if m: e["conditional_energy_gain"] = int(m.group(1))
            m = re.search(r"BT_PIERCE = (\d+)", blk)
            if m: e["pierce"] = int(m.group(1))
            m = re.search(r"BT_PMAX \* (\d+) / 100", blk)
            if m: e["pct_max_hp"] = int(m.group(1))
            m = re.search(r"BT_DODGE_GAIN = (\d+)", blk)
            if m: e["dodge_gain"] = int(m.group(1))
            m = re.search(r"BT_TOUGH -= (\d+)", blk)
            if m: e["toughness"] = int(m.group(1))
            cds = [int(x) for x in re.findall(r"SK_CD:(\d) -= 1", blk)]
            if cds: e["cd_reduce_skills"] = cds
            out[sid] = e
    return out


EXT_EFFECT_KEYS = {
    # 13 破甲斩：无视 60% 防御
    13: lambda e: {"pierce_def_pct": e["pierce"]},
    # 14 过载充能：主/辅技能当前 CD -1
    14: lambda e: {"cd_reduce": {"main": 1, "sub": 1}},
    # 15 铁壁反击：25% 最大 HP 护盾；本回合受击反弹 40%
    15: lambda e: {"shield_pct_max_hp": e["pct_max_hp"], "reflect_pct": 40, "reflect_turns": 1},
    # 16 声东击西：下一次攻击无视 60% 防御且必定暴击
    16: lambda e: {"next_attack_pierce_pct": e["pierce"], "next_attack_guaranteed_crit": True},
    # 17 分散注意：完全闪避下一次完整敌方攻击；成功闪避回 20
    17: lambda e: {"dodge_next_full_attack": True, "dodge_success_energy": e["dodge_gain"]},
    # 18 净空驱散：驱散敌方全部增益；成功至少 1 项时回 25
    18: lambda e: {"dispel_enemy_buffs": True, "energy_gain_on_dispel": e["conditional_energy_gain"]},
    # 19 震荡破韧：额外削 25 韧性；击破失衡时回 25
    19: lambda e: {"toughness_damage": e["toughness"], "energy_gain_on_stagger_break": e["conditional_energy_gain"]},
    # 20 应急处置：回复 30% 最大 HP 与 30 能量
    20: lambda e: {"heal_pct_max_hp": e["pct_max_hp"]},
    # 3 疾雷落枪：能量满时释放并清空
    3: lambda e: {"requires_full_energy": True, "consumes_all_energy": True},
}


def parse_skills():
    rows = parse_kv(F_SKILL, "SK")
    ext = parse_ext_act()
    by_id = {r["id"]: r for r in rows}
    out = []
    for i in sorted(by_id):
        r = by_id[i]
        hits = as_int(r.get("hits"), 0)
        segs = [as_int(r.get("m1")), as_int(r.get("m2")), as_int(r.get("m3")), as_int(r.get("m4"))]
        hit_mults = segs[:hits] if hits > 0 else []
        kind = SK_KIND.get(i, "extra")
        if i in (0, 1, 2):
            energy_gain = as_int(r.get("en"))
        elif i == 3:
            energy_gain = 0
        else:
            energy_gain = ext.get(i, {}).get("energy_gain", 0)
        eff = {}
        if i in EXT_EFFECT_KEYS:
            eff = EXT_EFFECT_KEYS[i](ext.get(i, {}))
        out.append({
            "id": i,
            "name": r.get("name", ""),
            "desc": r.get("desc", ""),
            "kind": kind,
            "cd": as_int(r.get("cdmax")),
            "hits": hits,
            "hit_multipliers": hit_mults,
            "multiplier": as_int(r.get("mul")),
            "energy_gain": energy_gain,
            "is_attack": hits > 0,
            "ignore_def_pct": ext.get(i, {}).get("pierce", 0) if (kind == "extra" and hits > 0) else 0,
            "element": as_int(r.get("elem")),
            "effects": eff,
        })
    return out


# ---------------------------------------------------------------- 潜能
def parse_potentials():
    rows = parse_kv(F_POTENTIAL, "P2")
    src = erb(F_POTENTIAL)
    m = re.search(r"IF id >= (\d+) && id <= (\d+)\s*\n\s*RETURNF (\d+)", func_body(src, "P2_MAXLV"))
    if not m:
        raise SystemExit("P2_MAXLV shape changed")
    lv_lo, lv_hi, lv_val = int(m.group(1)), int(m.group(2)), int(m.group(3))
    gm = re.search(r"IF id >= (\d+) && id <= (\d+)\s*\n\s*RETURNF id / (\d+)", func_body(src, "P2_GROUP"))
    if not gm:
        raise SystemExit("P2_GROUP shape changed")
    g_lo, g_hi, g_div = int(gm.group(1)), int(gm.group(2)), int(gm.group(3))
    out = []
    for r in rows:
        i = r["id"]
        cat = "core" if i < 12 else ("general" if i < 24 else "employee")
        lv = lv_val if lv_lo <= i <= lv_hi else 1
        out.append({
            "id": i,
            "name": r.get("name", ""),
            "desc": r.get("desc", ""),
            "category": cat,
            "max_lv": lv,
            "max_level": lv,  # 旧字段别名；新代码用 max_lv
            "mutex_group": (i // g_div) if g_lo <= i <= g_hi else -1,
        })
    return out


# ---------------------------------------------------------------- 敌人
TIER_NAMES = {1: "normal", 2: "elite", 3: "boss"}


def parse_enemy_rules():
    """@BT_M_SCRIPT_INIT：每只敌人的公开 Gambit（条件/参数/行动/CD）与默认行动。"""
    body = func_body(erb(F_BATTLE), "BT_M_SCRIPT_INIT")
    rules = {}
    for header, blk in if_chain(body):
        if not header.startswith("BT_MN =="):
            continue
        for eid in split_ids(header):
            nm = re.search(r"BT_EG_N = (\d+)", blk)
            n = int(nm.group(1)) if nm else 0
            slots = []
            for i in range(n):
                def num(key):
                    mm = re.search(r"BT_EG_%s:%d = (-?\d+)" % (key, i), blk)
                    return int(mm.group(1)) if mm else 0
                slots.append({
                    "slot": i,
                    "cond_type": num("COND"),
                    "cond_arg": num("ARG"),
                    "cd": num("CDMAX"),
                    "action_id": num("ACT"),
                })
            fm = re.search(r"BT_M_FALLBACK = (\d+)", blk)
            rules[eid] = {"rules": slots, "default_action_id": int(fm.group(1)) if fm else 0}
    return rules


def parse_enemies():
    rows = parse_kv(F_MONSTER, "MN")
    rules = parse_enemy_rules()
    out = []
    for r in rows:
        i = r["id"]
        tier = as_int(r.get("rank"), 1)
        rr = rules.get(i, {"rules": [], "default_action_id": 0})
        out.append({
            "id": i,
            "name": r.get("name", ""),
            "level": as_int(r.get("lv")),
            "hp": as_int(r.get("hp")),
            "atk": as_int(r.get("atk")),
            "def": as_int(r.get("def")),
            "spd": as_int(r.get("spd")),
            "tier": tier,
            "tier_name": TIER_NAMES.get(tier, "normal"),
            "rank": tier,  # 旧字段别名；新代码用 tier
            "danger": as_int(r.get("danger")),
            "rules": rr["rules"],
            "default_action_id": rr["default_action_id"],
        })
    return out


# ---------------------------------------------------------------- 敌方行动
# 这些行动在源里写在同一个分支的内层 IF nm == X（倍率各不相同），
# 无法按顺序扫 BT_M_HIT，逐条对照 BATTLE_V052.ERB:L2199-2254。
NESTED_ACTIONS = {
    35: {"hit_multipliers": [65, 65]},
    45: {"hit_multipliers": [60, 65]},
    47: {"hit_multipliers": [70, 65]},
    52: {"hit_multipliers": [65, 65]},
    66: {"hit_multipliers": [60, 65]},
    67: {"hit_multipliers": [75, 65]},
    43: {"hit_multipliers": [130], "break_shield": True},
    51: {"hit_multipliers": [180], "break_shield": True},
    58: {"hit_multipliers": [135], "break_shield": True},
}

HIT_RE = re.compile(r"BT_M_HIT\(\s*(\d+)\s*,\s*(\d+)\s*\)")
FOR_RE = re.compile(r"FOR\s+[A-Za-z0-9_]+,\s*(-?\d+)\s*,\s*(-?\d+)")


def scan_hits(block):
    """按 ERB 的 FOR/NEXT 次数展开 BT_M_HIT，返回 (倍率列表, 首个穿防值)。"""
    hits, pierce = [], None
    stack = []
    for raw in block.split("\n"):
        s = raw.strip()
        f = FOR_RE.match(s)
        if f:
            stack.append(max(0, int(f.group(2)) - int(f.group(1))))
            continue
        if s == "NEXT":
            if stack: stack.pop()
            continue
        mult = 1
        for v in stack: mult *= v
        for hm in HIT_RE.finditer(s):
            for _ in range(mult):
                hits.append(int(hm.group(1)))
                if pierce is None: pierce = int(hm.group(2))
    return hits, pierce


def scan_attrs(block):
    a = {"break_shield": False, "ignore_shield": False, "drain_energy": 0, "heal_pct": 0.0,
         "buff_attack_pct": 0, "reduce_pct": 0, "reflect_pct": 0}
    if re.search(r"BT_SHIELD = 0", block): a["break_shield"] = True
    if re.search(r"BT_IGNORE_SHIELD = 1", block): a["ignore_shield"] = True
    m = re.search(r"BT_PEN -= (\d+)", block)
    if m: a["drain_energy"] = int(m.group(1))
    m = re.search(r"BT_MATK_BUFF = (\d+)", block)
    if m: a["buff_attack_pct"] = int(m.group(1))
    m = re.search(r"BT_MRED = (\d+)", block)
    if m: a["reduce_pct"] = int(m.group(1))
    m = re.search(r"BT_MREFLECT = (\d+)", block)
    if m: a["reflect_pct"] = int(m.group(1))
    m = re.search(r"BT_MHPMAX \* (\d+) / 100", block) or re.search(r"MN_HP:BT_MN \* (\d+) / 100", block)
    if m: a["heal_pct"] = round(int(m.group(1)) / 100.0, 2)
    return a


def parse_action_names():
    body = func_body(erb(F_BATTLE), "BT_M_ACTION_NAME")
    names = {}
    for m in re.finditer(r'(?:IF|ELSEIF) id == (\d+)\s*\n\s*RETURNF "([^"]*)"', body):
        names[int(m.group(1))] = m.group(2)
    if not names:
        raise SystemExit("BT_M_ACTION_NAME shape changed")
    return names


def parse_actions():
    bt = erb(F_BATTLE)
    names = parse_action_names()
    raw = {}

    # 0~12 / 23：@BT_ENEMY_ACT 的 BT_M_ACTION == 分支；兜底 ELSE = 常规攻击
    body = func_body(bt, "BT_ENEMY_ACT")
    for header, blk in if_chain(body):
        if header.startswith("BT_M_ACTION =="):
            for aid in split_ids(header):
                raw[aid] = blk
    m = re.search(r"^\tELSE\s*\n(.*?)^\tENDIF", body, re.M | re.S)
    if m:
        raw[0] = m.group(1)

    # 30~67：@BT_M_ACT_NEW 的 nm == 分支
    body = func_body(bt, "BT_M_ACT_NEW")
    for header, blk in if_chain(body):
        if header.startswith("nm =="):
            for aid in split_ids(header):
                raw[aid] = blk

    out = []
    for aid in sorted(names):
        if aid not in raw:
            raise SystemExit("action %d has no source branch" % aid)
        blk = raw[aid]
        hits, pierce = scan_hits(blk)
        attrs = scan_attrs(blk)
        if aid in NESTED_ACTIONS:
            ov = NESTED_ACTIONS[aid]
            hits = list(ov["hit_multipliers"])
            pierce = 0
            for k, v in ov.items():
                if k != "hit_multipliers":
                    attrs[k] = v
        mults = [int(x) for x in hits]
        out.append({
            "id": aid,
            "name": names[aid],
            "category": "generic" if aid < 30 else "extended",
            "hits": len(mults),
            "hit_multipliers": mults,
            "multiplier": sum(mults),
            "ignore_def_pct": pierce or 0,
            "ignore_shield": bool(attrs["ignore_shield"]),
            "break_shield": bool(attrs["break_shield"]),
            "drain_energy": int(attrs["drain_energy"]),
            "heal_pct": float(attrs["heal_pct"]),
            "buff_attack_pct": int(attrs["buff_attack_pct"]),
            "reduce_pct": int(attrs["reduce_pct"]),
            "reflect_pct": int(attrs["reflect_pct"]),
            "buffs": {
                "attack_pct": int(attrs["buff_attack_pct"]),
                "attack_turns": 2 if attrs["buff_attack_pct"] else 0,
                "reduce_pct": int(attrs["reduce_pct"]),
                "reduce_turns": 2 if attrs["reduce_pct"] else 0,
                "reflect_pct": int(attrs["reflect_pct"]),
                "reflect_turns": 2 if attrs["reflect_pct"] else 0,
            },
        })
    return out


# ---------------------------------------------------------------- 秘纹（chips）
CHIP_EFFECTS = {
    # 数字与 BATTLE_V052.ERB @BT_CHIP_BEFORE/@BT_CHIP_AFTER/@BT_HIT_ONE 对照
    1: {"energy_gain_after_release": 10},
    2: {"double_cast_per_battle": 1},
    3: {"overclock_cd_threshold": 1, "overclock_hp_cost_pct": 10},
    4: {"pierce_pct": 20},
    5: {"final_amp_pct": 25, "applies_to": ["damage", "shield", "heal"]},
    6: {"segment_multiplier_add": 50},
    7: {"shield_per_hit_pct_max_hp": 5, "final_amp_pct": 35, "requires_conditional_rule": True},
}


def parse_chips():
    ui = erb(F_UI)
    names, short, full = {}, {}, {}
    for m in re.finditer(r"(?:IF|ELSEIF) id == (\d+)\s*\n\s*GAMBIT_TEXT = ([^\n]+)", func_body(ui, "CHIP_NAME_WORD")):
        names[int(m.group(1))] = m.group(2).strip()
    for m in re.finditer(r'(?:IF|ELSEIF) id == (\d+)\s*\n\s*RETURNF "([^"]*)"', func_body(ui, "CHIP_SHORT_DESC")):
        short[int(m.group(1))] = m.group(2)
    for m in re.finditer(r'(?:IF|ELSEIF) id == (\d+)\s*\n\s*RETURNF "([^"]*)"', func_body(ui, "CHIP_EFFECT_STR")):
        full[int(m.group(1))] = m.group(2)
    cap_body = func_body(ui, "CHIP_CAP")
    m = re.search(r"SIF id == (\d+)\s*\n\s*RETURNF (\d+)", cap_body)
    special_id, special_cap = (int(m.group(1)), int(m.group(2))) if m else (2, 1)
    default_cap = int(re.findall(r"RETURNF (\d+)", cap_body)[-1])
    # 随机池：@CHIP_RANDOM_ADD 的 ids 列表；不在池里的只能靠羁绊获得
    pool = {int(v) for v in re.findall(r"ids:\d = (\d+)", func_body(erb(F_COMMON), "CHIP_RANDOM_ADD"))}
    out = []
    for cid in sorted(names):
        out.append({
            "id": cid,
            "name": names[cid],
            "short_desc": short.get(cid, ""),
            "full_desc": full.get(cid, ""),
            "max_own": special_cap if cid == special_id else default_cap,
            "is_bond_exclusive": cid not in pool,
            "effect": CHIP_EFFECTS.get(cid, {}),
        })
    return out


# ---------------------------------------------------------------- 魔王指令
def parse_commands():
    bt = erb(F_BATTLE)
    cmd = func_body(bt, "BT_CMD_TURN")
    guard_shield = int(re.search(r"BT_SHIELD_ADD\(1, BT_PMAX \* (\d+) / 100\)", cmd).group(1))
    en = [int(x) for x in re.findall(r"CALL BT_EN_GAIN\((\d+)\)", cmd)]
    guard_en, attack_en = en[0], en[-1]
    dodge_en = int(re.search(r"BT_DODGE_GAIN = (\d+)", cmd).group(1))
    guard_red = int(re.search(r"IF BT_GUARD == 1\s*\n\s*dmg = dmg \* (\d+) / 100", bt).group(1))
    charge = int(re.search(r"IF BT_CHARGE == 1\s*\n\s*bdmg = bdmg \* (\d+) / 100", bt).group(1))
    return [
        {"id": 1, "name": "防御指令", "command_kind": "guard", "point_cost": 1, "cd": 0,
         "energy_gain": guard_en, "shield_pct": guard_shield,
         "damage_reduction_pct": 100 - guard_red, "damage_bonus_pct": 0,
         "full_attack": False, "duration_turns": 1,
         "desc": "耗 1 指令点：回能 %d，获得 %d%% 最大HP护盾，本回合受伤 -%d%%。"
                 % (guard_en, guard_shield, 100 - guard_red)},
        {"id": 2, "name": "闪避指令", "command_kind": "dodge", "point_cost": 1, "cd": 0,
         "energy_gain": 0, "shield_pct": 0, "damage_reduction_pct": 100,
         "damage_bonus_pct": 0, "full_attack": True, "duration_turns": 1,
         "dodge_next_full_attack": True, "energy_on_dodge_success": dodge_en,
         "desc": "耗 1 指令点：完全闪避下一次完整敌方攻击，成功回能 %d。" % dodge_en},
        {"id": 3, "name": "攻击指令", "command_kind": "attack", "point_cost": 1, "cd": 0,
         "energy_gain": attack_en, "shield_pct": 0, "damage_reduction_pct": 0,
         "damage_bonus_pct": charge - 100, "full_attack": True, "duration_turns": 1,
         "desc": "耗 1 指令点：回能 %d，下一次完整攻击 +%d%%。" % (attack_en, charge - 100)},
    ]


# ---------------------------------------------------------------- 响应
# RULE_COND 20~27 = 八种响应；耗能取自 @BT_RESP_COST，触发名取自 UI @GAMBIT_COND_TEXT。
RESPONSE_TRIGGER_TYPES = {
    20: "shield_broken",
    21: "enemy_heal_or_buff",
    22: "heavy_hit_taken",
    23: "enemy_special_action",
    24: "enemy_staggered",
    25: "dodge_success",
    26: "energy_drained",
    27: "low_hp_after_hit",
}


def parse_responses():
    bt = erb(F_BATTLE)
    ui = erb(F_UI)
    cost_body = func_body(bt, "BT_RESP_COST")
    costs = {}
    for m in re.finditer(r"IF cid == (\d+)\s*\n\s*rc = (\d+)", cost_body):
        costs[int(m.group(1))] = int(m.group(2))
    m = re.search(r"ELSEIF cid == 4 \|\| cid == 5 \|\| cid == 6\s*\n\s*rc = (\d+)", cost_body)
    if m:
        for cid in (4, 5, 6):
            costs.setdefault(cid, int(m.group(1)))
    m = re.search(r"ELSEIF cid == 7\s*\n\s*rc = (\d+)", cost_body)
    if m:
        costs.setdefault(7, int(m.group(1)))
    names = {}
    for m in re.finditer(r"ELSEIF cid == (\d+)\s*\n\s*GAMBIT_TEXT = ([^\n]+)", func_body(ui, "GAMBIT_COND_TEXT")):
        cid = int(m.group(1))
        if 20 <= cid <= 27:
            names[cid] = re.sub(r"（耗能\d+）\s*$", "", m.group(2).strip())
    out = []
    for i, cid in enumerate(range(20, 28)):
        out.append({
            "id": i,
            "rule_cond": cid,
            "trigger_type": RESPONSE_TRIGGER_TYPES[cid],
            "name": names.get(cid, ""),
            "energy_cost": costs[i],
        })
    return out


# ---------------------------------------------------------------- 里程碑 / 员工事件
def parse_sayw(block):
    return [mm.group(1) for mm in re.finditer(r'CALL SAYW\("([^"]*)"\)', block)]


def parse_milestones():
    ms = erb(F_MILESTONE)
    tw = erb(F_TOWER)
    cap = int(re.search(r"@MILESTONE_PHASE_CAP\s*\n#FUNCTION\s*\n\s*RETURNF (\d+)", ms).group(1))
    per = int(re.search(r"SIF C_FAVOR:1 < lv \* (\d+)", ms).group(1))
    favor_cap = int(re.search(r"IF C_FAVOR:1 > (\d+)", ms).group(1))
    # 奖励与解锁：MILESTONE_REWARD（源 L228-253）。LV5 给专属秘纹并把基础指令点 1→2。
    bond = {
        1: {"rewards": [{"type": "extra_skill", "id": 16, "name": "声东击西"}],
            "unlocks": ["默契补拍（能量不足时强行响应，每场 1 次）"]},
        2: {"rewards": [{"type": "battle_start_energy", "value": 20}],
            "unlocks": ["战前默契（每场开战初始能量 +20）"]},
        3: {"rewards": [{"type": "extra_skill", "id": 17, "name": "分散注意"}],
            "unlocks": ["羁绊守护（受致命伤当回合锁 1 HP，每场 1 次）"]},
        4: {"unlocks": ["默契补拍与羁绊守护拆分，每场各自独立 1 次"]},
        5: {"rewards": [{"type": "chip", "id": 2, "name": "星光的印记"},
                        {"type": "command_points_base", "value": 2}],
            "unlocks": ["专属秘纹《星光的印记》，基础魔王指令 1→2"]},
    }
    levels = []
    for lv in range(1, cap + 1):
        levels.append({
            "lv": lv,
            "favor_required": lv * per,
            "rewards": bond.get(lv, {}).get("rewards", []),
            "unlocks": bond.get(lv, {}).get("unlocks", []),
        })
    # 员工事件：3 步剧情 + 单步二选一 + 终极增益
    chapter = func_body(tw, "TWR_EMP_CHAPTER")
    reward = func_body(tw, "TWR_EMP_REWARD")
    emp_names = {0: "贝缇丽", 1: "波西亚", 2: "珀尔娜", 3: "维嘉尔"}
    ult_data = {
        0: {"name": "纯白护佑",
            "effect": {"win_heal_pct_max_hp": 20, "first_turn_shield_pct_max_hp": 20}},
        1: {"name": "后门全开",
            "effect": {"immediate_coin": 350, "immediate_random_chip": 1, "shop_price_pct": 75}},
        2: {"name": "深红盛宴",
            "effect": {"attack_final_damage_pct": 25, "win_heal_pct_max_hp": 15}},
        3: {"name": "全知镜域",
            "effect": {"enemy_atk_pct": -15, "response_reduce_longest_cd": 1}},
    }
    option_effects = {
        0: {1: {"heal_pct_max_hp": 40},
            2: {"next_battle_damage_reduction_pct": 25}},
        1: {1: {"random_chip": 1},
            2: {"coin": 350}},
        2: {1: {"hp_cost_pct_current": 15, "random_chip": 1, "coin": 350},
            2: {"coin": 200}},
        3: {1: {"mirror_battle": {"win_rewards": {"random_chip": 1, "coin": 450},
                                  "lose_penalty": "none"}},
            2: {"potential_offer": 1}},
    }
    employees = []
    for eid in range(4):
        steps = []
        for header, blk in if_chain(chapter):
            mm = re.search(r"eid == (\d+) && stp == (\d+)", header)
            if not mm or int(mm.group(1)) != eid:
                continue
            lines = parse_sayw(blk)
            title = ""
            head = lines[0].strip() if lines else ""
            if head.startswith("【") and head.endswith("】"):
                title = head[1:-1]
                lines = lines[1:]
            steps.append({"step": int(mm.group(2)), "title": title, "lines": lines})
        steps.sort(key=lambda s: s["step"])
        # 单步选项：TWR_EMP_REWARD 的 PRINTBUTTON 文本（维嘉尔写在 ELSE 分支）
        opts = []
        reward_blocks = []
        for header, blk in if_chain(reward):
            if header.startswith("eid ==") and eid in split_ids(header):
                reward_blocks.append(blk)
        if not reward_blocks and eid == 3:
            em = re.search(r"^\tELSE\s*\n(.*?)^\tENDIF", reward, re.M | re.S)
            reward_blocks.append(em.group(1) if em else "")
        for blk in reward_blocks:
            for oid, text in re.findall(r'PRINTBUTTON "\[(\d)\] ([^"]*?) ", \d+', blk):
                opts.append({"id": int(oid), "text": text.strip(),
                             "effect": option_effects[eid].get(int(oid), {})})
        employees.append({
            "employee_id": eid,
            "name": emp_names[eid],
            "potential_id": 24 + eid,
            "steps": steps,
            "options": opts,
            "ultimate": ult_data[eid],
        })
    return {
        "bond": {
            "levels": levels,
            "phase_cap": cap,
            "favor_per_level": per,
            "favor_cap": favor_cap,
        },
        "employee_events": employees,
    }


# ---------------------------------------------------------------- 经济
def parse_economy():
    tw = erb(F_TOWER)
    shop = func_body(tw, "TWR_SHOP")
    items = []
    for m in re.finditer(r'\[(\d)\] ([^（\n]+)（%TOSTR\(TWR_PRICE\((\d+)\)\)%', shop):
        idx = int(m.group(1))
        if idx > 4:
            continue
        items.append({"id": idx, "name": m.group(2).strip(), "price": int(m.group(3)),
                      "limit_per_shop": 1})
    for it in items:
        if it["name"] == "精美礼物":
            it["favor"] = 12  # TWR_SHOP_GIFT: FAV_ADD(12)
    # 6 精魄：价格 = TWR_PRICE(base + SHOP_UP_CNT:i * step)，每店限购 2
    spirits = []
    prices = re.findall(r"up(\d) = TWR_PRICE\((\d+) \+ SHOP_UP_CNT:\d \* (\d+)\)", shop)
    names = re.findall(r'\[(\d+)\] (骇浪|森灵|巨像|流风|煌冠|孽华)精魄【([^】]+)】', shop)
    for i in range(6):
        base, step = (int(prices[i][1]), int(prices[i][2])) if i < len(prices) else (150, 50)
        label = names[i] if i < len(names) else (str(6 + i), "", "")
        spirits.append({
            "id": i,
            "name": label[1] + "精魄",
            "shop_slot": int(label[0]),
            "effect_desc": label[2],
            "base_price": base,
            "price_step": step,
            "limit_per_shop": 2,
        })
    reset = func_body(tw, "TWR_SHOP_RESET")
    reset_price = int(re.search(r"price = TWR_PRICE\((\d+)\)", reset).group(1))
    reset_limit = int(re.search(r"IF TWR_REFRESH_CNT >= (\d+)", reset).group(1))
    # 波西亚折扣：TWR_PRICE
    tp = func_body(tw, "TWR_PRICE")
    ult_disc = int(re.search(r"RUN_EMP_ULT == 1 && RUN_EMP_ID == 1\s*\n\s*prc = prc \* (\d+) / 100", tp).group(1))
    pot_disc = int(re.search(r"P2_LV:25 > 0\s*\n\s*prc = prc \* (\d+) / 100", tp).group(1))
    # 辉光币掉落：TWR_BATTLE_REWARD。三幕数值已按 2 倍掉落写入源。
    gains = func_body(tw, "TWR_BATTLE_REWARD")
    normal = [(int(b), int(b) + int(a) - 1)
              for a, b in re.findall(r"gain = RAND:(\d+) \+ (\d+)", gains)]
    fixed = [int(x) for x in re.findall(r"gain = (\d+)", gains)]
    acts = {}
    act_names = ("act1", "act2", "act3")
    act_floors = ("1-6", "7-13", "14-20")
    for i, act in enumerate(act_names):
        acts[act] = {
            "floors": act_floors[i],
            "normal": list(normal[i]) if i < len(normal) else [],
            "elite": [fixed[i], fixed[i]] if i < len(fixed) else [],
            "boss": [fixed[i + 3], fixed[i + 3]] if i + 3 < len(fixed) else [],
        }
    rift_bonus = int(re.search(r"RETURNF G_EG_FULL_COUNT\(\) \* (\d+)",
                              func_body(erb(F_RIFT), "RIFT_BONUS_COIN")).group(1))
    camp = func_body(tw, "TWR_CAMPFIRE")
    camp_heal = int(re.search(r"COMMON_HEAL\(C_HPMAX:1 \* (\d+) / 100\)", camp).group(1))
    camp_favor = int(re.search(r"TWR_FAV_TMP = FAV_ADD\((\d+)\)", camp).group(1))
    camp_dmg = int(re.search(r"TWR_TEMP_DMG = (\d+)", camp).group(1))
    return {
        "currency": "辉光币",
        "shop": {
            "items": items,
            "refresh": {
                "price": reset_price,
                "limit_per_run": reset_limit,
                "restores": {"potential_drink": 1, "chip": 1, "extra_skill": 1, "gift": 1,
                             "spirit_each": 2},
                "keeps_spirit_price_steps": True,
            },
            "chip_reroll_price": 120,
            "potential_reroll_price": 120,
        },
        "spirits": spirits,
        "discounts": {
            "employee_poxia_potential_pct": pot_disc,
            "employee_poxia_ultimate_pct": ult_disc,
        },
        "act_coin_drops": {
            "multiplier": 2,
            "note": "源 ERB 数值已按三幕 2 倍掉落写入；multiplier 供迁移核对。",
            "acts": acts,
        },
        "white_room": {
            "coin_per_fully_recorded_enemy": rift_bonus,
            "note": "已完全记录敌人数 × %d，不设上限；记忆封存时不发放。" % rift_bonus,
        },
        "campfire": {
            "heal_pct_max_hp": camp_heal,
            "favor": camp_favor,
            "next_battle_damage_bonus_pct": camp_dmg,
        },
    }


# ---------------------------------------------------------------- 玩家 / 事件 / 遭遇 / CSV / 剧情
def parse_player():
    src = erb("ERB/CHARA.ERB")
    vals = {m.group(1).lower(): int(m.group(2)) for m in re.finditer(r"C_([A-Z0-9_]+):(?:idx|\d+)\s*=\s*(\d+)", src)}
    return {"id": 1, "name": "菈露", "hp": vals.get("hp", 300), "atk": vals.get("atk", 40),
            "def": vals.get("def", 10), "spd": vals.get("spd", 10), "crit": vals.get("crit", 5),
            "critdmg": vals.get("critdmg", 150), "en_max": vals.get("en_max", 190)}


def parse_events():
    src = erb(F_TOWER)
    t = src[src.index("@TWR_EVT_TEXT"):src.index("@TWR_EVT_APPLY")]
    names = {}
    for m in re.finditer(r"id == (\d+)\s*\n\s*CALL SAYW\(\"　([^：]+)：", t):
        names[int(m.group(1))] = m.group(2)
    m11 = re.search(r"ELSE\s*\n\s*CALL SAYW\(\"　([^：]+)：", t)
    if m11:
        names[11] = m11.group(1)
    l = src[src.index("@TWR_EVT_LABEL"):src.index("@TWR_EVT_COST")]
    opts = {}
    for m in re.finditer(r"id == (\d+)(.*?)(?=ELSEIF id ==|ELSE\b)", l, re.S):
        vals = [x for x in re.findall(r'RETURNF\s+"([^"]*)"', m.group(2)) if x]
        if len(vals) >= 3:
            opts[int(m.group(1))] = vals[:3]
    eo = [x for x in re.findall(r'RETURNF\s+"([^"]*)"', l[l.rindex('ELSE'):]) if x][:3]
    if eo:
        opts[11] = eo
    return [{"id": i, "name": names.get(i, "事件%d" % i), "options": opts.get(i, [])} for i in range(12)]


def parse_encounters(enemies):
    buckets = {"act1": [1, 2, 3, 4, 5, 101, 104, 105],
               "act2": [21, 22, 23, 24, 25, 111, 113, 115],
               "act3": [41, 42, 43, 44, 45, 121, 124, 130]}
    by = {e["id"]: e for e in enemies}
    return {k: [by[i] for i in v if i in by] for k, v in buckets.items()}


def parse_csv():
    out = {}
    csv_dir = os.path.join(SRC, "CSV")
    for f in sorted(os.listdir(csv_dir)):
        if not f.lower().endswith(".csv"):
            continue
        rows, comments = [], []
        try:
            with open(os.path.join(csv_dir, f), encoding="utf-8-sig", newline="") as fh:
                for row in csv.reader(fh):
                    if not row:
                        continue
                    if row[0].lstrip().startswith(";"):
                        comments.append(row)
                    else:
                        rows.append(row)
        except Exception as e:
            comments.append(["ERROR", str(e)])
        obj = {"file": f, "rows": rows, "comments": comments}
        out[f] = obj
        with open(os.path.join(CSVOUT, f + ".json"), "w", encoding="utf-8", newline="\n") as fh:
            json.dump(obj, fh, ensure_ascii=False, indent=2)
            fh.write("\n")
    return out


def parse_story(funcs, texts):
    groups = {"prologue": "PROLOGUE.ERB", "story": "STORY.ERB", "milestone": "MILESTONE_052.ERB",
              "tower": "TOWER_V052.ERB", "rift": "RIFT_V052.ERB", "ending": "ENDING_052.ERB",
              "event": "EVENT.ERB", "kojo": "口上"}
    text_by_func = defaultdict(list)
    for t in texts:
        text_by_func[(t["file"], t["function"])].append({"line": t["line"], "kind": t["kind"], "text": t["text"]})
    out = {}
    for g, token in groups.items():
        arr = []
        for f in funcs:
            if token not in f["file"]:
                continue
            if g != "kojo" and f["is_kojo"]:
                continue
            if g == "kojo" and not f["is_kojo"]:
                continue
            lines = text_by_func.get((f["file"], f["name"]), [])
            if lines or f["choices"]:
                arr.append({"function": f["name"], "file": f["file"], "params": f["params"],
                            "lines": lines, "choices": f["choices"]})
        out[g] = arr
    return out


def source_hashes():
    out = {}
    for sub in ("ERB", "CSV"):
        base = os.path.join(SRC, sub)
        for root, dirs, files in os.walk(base):
            for f in sorted(files):
                if f.lower().endswith((".erb", ".erh", ".csv")):
                    fp = os.path.join(root, f)
                    rel = os.path.relpath(fp, SRC).replace("\\", "/")
                    out[rel] = hashlib.sha256(open(fp, "rb").read()).hexdigest()
    return out


DATA_README = """# data schema

- manifest.json：源哈希、版本、计数、存档策略（Godot 原生 JSON，不解析旧 v17 .sav）
- **参考索引（不驱动数值）**：functions.json / flags.json / texts.json / csv/*.json
- skills.json：id/name/desc/kind/cd/hits/hit_multipliers/multiplier/energy_gain/is_attack/ignore_def_pct/element/effects
- potentials.json：id/name/desc/category/max_lv/mutex_group（max_level 为旧别名）
- enemies.json：id/name/level/hp/atk/def/spd/tier/tier_name/rank/danger/rules[]/default_action_id
  - rules[] = {slot, cond_type, cond_arg, cd, action_id}，对应源 @BT_M_SCRIPT_INIT 的 BT_EG_*
- actions.json：id/name/category/hits/hit_multipliers/multiplier/ignore_def_pct/ignore_shield/
  break_shield/drain_energy/heal_pct/buff_attack_pct/reduce_pct/reflect_pct/buffs
  - heal_pct 是 0~1 小数（0.08 = 8% 最大 HP）
- chips.json：7 枚秘纹（name/short_desc/full_desc/max_own/is_bond_exclusive/effect）
- commands.json：3 条无 CD 魔王指令（point_cost/energy_gain/shield_pct/damage_reduction_pct/damage_bonus_pct/full_attack）
- responses.json：8 种响应（rule_cond 20~27、trigger_type、energy_cost）
- milestones.json：好感 LV1~5 解锁 + 4 名员工事件（3 步剧情 / 单步二选一 / 终极增益）
- economy.json：商店价格、6 精魄、重置限购、折扣、三幕掉落、白色房间馈赠
- story_*.json：剧情与口上函数
- csv/*.json：原始 era CSV 行（保留引擎语义，不转普通配置表）
"""

STORY_README = """# story

剧情与口上导出位于 data/story_*.json。

每组按原 ERB 函数保留，lines 为正文/对话，choices 为选项文本；迁移时按函数名建立 Runner 注册表，不要按章节重排。
"""


def main():
    funcs, texts, flags = parse_erb()
    hashes = source_hashes()
    skills = parse_skills()
    pots = parse_potentials()
    enemies = parse_enemies()
    actions = parse_actions()
    chips = parse_chips()
    commands = parse_commands()
    responses = parse_responses()
    milestones = parse_milestones()
    economy = parse_economy()
    events = parse_events()
    csvs = parse_csv()
    story = parse_story(funcs, texts)
    encounters = parse_encounters(enemies)

    save = {
        "format": "godot_json",
        "version": 1,
        "legacy_sav_parsing": False,
        "inherited_semantics": ["mem_sealed", "evt_seen_ids", "enemy_met_ids",
                                "enemy_seen_rules", "tactic_presets"],
        "note": "不再解析旧 v17 .sav；只继承玩法语义，存档由 Godot 原生 JSON 读写。",
    }
    dump("manifest.json", {
        "source": SRC,
        "version": "0.9.2",
        "generated_by": "tools/import_era.py",
        "source_sha256": hashes,
        "save": save,
        "reference_tables": ["functions.json", "flags.json"],
        "counts": {
            "erb_functions": len(funcs), "texts": len(texts), "flags": len(flags),
            "skills": len(skills), "potentials": len(pots), "enemies": len(enemies),
            "events": len(events), "actions": len(actions), "csv_files": len(csvs),
            "kojo_functions": sum(1 for f in funcs if f["is_kojo"]),
            "chips": len(chips), "commands": len(commands), "responses": len(responses),
            "milestones": len(milestones["bond"]["levels"]),
            "employee_events": len(milestones["employee_events"]),
        },
    })
    # 参考索引（只读参考，不驱动数值）
    dump("functions.json", funcs)
    dump("texts.json", texts)
    dump("flags.json", flags)
    # 数值与玩法表
    dump("skills.json", skills)
    dump("potentials.json", pots)
    dump("enemies.json", enemies)
    dump("actions.json", actions)
    dump("chips.json", chips)
    dump("commands.json", commands)
    dump("responses.json", responses)
    dump("milestones.json", milestones)
    dump("economy.json", economy)
    dump("events.json", events)
    dump("encounters.json", encounters)
    dump("player.json", parse_player())
    for g, arr in story.items():
        dump("story_%s.json" % g, {"chapter": g, "functions": arr})
    dump("csv_index.json", {"files": sorted(csvs.keys()), "count": len(csvs)})
    with open(os.path.join(STORY, "README.md"), "w", encoding="utf-8") as f:
        f.write(STORY_README)
    with open(os.path.join(DATA, "README.md"), "w", encoding="utf-8") as f:
        f.write(DATA_README)
    print(json.dumps({
        "skills": len(skills), "potentials": len(pots), "enemies": len(enemies),
        "actions": len(actions), "chips": len(chips), "commands": len(commands),
        "responses": len(responses), "milestones": len(milestones["bond"]["levels"]),
        "employee_events": len(milestones["employee_events"]),
        "events": len(events), "csv": len(csvs),
        "functions": len(funcs), "texts": len(texts), "flags": len(flags),
        "kojo": sum(1 for f in funcs if f["is_kojo"]),
    }, ensure_ascii=False))


if __name__ == "__main__":
    main()
