import json
import shutil
from pathlib import Path

SRC_ROOT = Path(r"D:\Galgame\星塔旅人\10_游戏素材")
PROJ = Path(r"d:\Galgame\Github\eraStellaSora")

PORTRAITS = {
    "mc_male.png": SRC_ROOT / "图片资源" / "魔王（男）" / "01_官方立绘" / "官方_全身.png",
    "mc_female.png": SRC_ROOT / "图片资源" / "魔王（女）" / "01_官方立绘" / "官方_全身.png",
    "emp1.png": SRC_ROOT / "图片资源" / "星塔员工" / "贝缇丽" / "01_贝缇丽.png",
    "emp2.png": SRC_ROOT / "图片资源" / "星塔员工" / "波西亚" / "01_默认.png",
    "emp3.png": SRC_ROOT / "图片资源" / "星塔员工" / "珀尔娜" / "01_标准.png",
    "emp4.png": SRC_ROOT / "图片资源" / "星塔员工" / "维嘉尔" / "01_标准.png",
}

BGMS = {
    "title.mp3": SRC_ROOT / "BGM" / "芝麻芝麻芝麻凛 - 01. 夜明けのソラ.mp3",
    "partner_laru.mp3": SRC_ROOT / "BGM" / "芝麻芝麻芝麻凛 - 58. メリーサプライズ.mp3",
    "tower.mp3": SRC_ROOT / "BGM" / "芝麻芝麻芝麻凛 - 04. いざ、星ノ塔へ.mp3",
    "shop.mp3": SRC_ROOT / "BGM" / "芝麻芝麻芝麻凛 - 07. Fan Fun Shopping.mp3",
    "campfire.mp3": SRC_ROOT / "BGM" / "芝麻芝麻芝麻凛 - 11. おかえり.mp3",
    "battle_normal.mp3": SRC_ROOT / "BGM" / "芝麻芝麻芝麻凛 - 08. 骸魔防衛戦.mp3",
    "battle_elite.mp3": SRC_ROOT / "BGM" / "芝麻芝麻芝麻凛 - 35. 暴風と雷光.mp3",
    "battle_boss.mp3": SRC_ROOT / "BGM" / "芝麻芝麻芝麻凛 - 10. 大討伐作戦.mp3",
    "white_room.mp3": SRC_ROOT / "BGM" / "芝麻芝麻芝麻凛 - 28. セピア色の記憶.mp3",
}

ICONS = {
    "coin.png": SRC_ROOT / "图片资源" / "道具" / "item_11.png",
    "spirit_0.png": SRC_ROOT / "图片资源" / "道具" / "item_21063.png",  # 骇浪精魄
    "spirit_1.png": SRC_ROOT / "图片资源" / "道具" / "item_21003.png",  # 森灵精魄
    "spirit_2.png": SRC_ROOT / "图片资源" / "道具" / "item_21023.png",  # 巨像精魄
    "spirit_3.png": SRC_ROOT / "图片资源" / "道具" / "item_21043.png",  # 流风精魄
    "spirit_4.png": SRC_ROOT / "图片资源" / "道具" / "item_21053.png",  # 煌冠精魄
    "spirit_5.png": SRC_ROOT / "图片资源" / "道具" / "item_21013.png",  # 孽华精魄
}

MONSTER_MAP = {
    1: ("树树鼠战士", SRC_ROOT / "图片资源" / "怪物" / "常见" / "1000111_树树鼠战士.png"),
    2: ("树树鼠投手", SRC_ROOT / "图片资源" / "怪物" / "常见" / "1000211_树树鼠投手.png"),
    3: ("狂暴鼠战士", SRC_ROOT / "图片资源" / "怪物" / "常见" / "1000161_狂暴鼠战士.png"),
    4: ("剑盾先锋", SRC_ROOT / "图片资源" / "怪物" / "常见" / "5002100_剑盾先锋.png"),
    5: ("狂暴鼠投手", SRC_ROOT / "图片资源" / "怪物" / "常见" / "1000200_狂暴鼠投手.png"),
    21: ("狂风青枭", SRC_ROOT / "图片资源" / "怪物" / "精英" / "1000705_狂风青枭.png"),
    22: ("吠啸枭", SRC_ROOT / "图片资源" / "怪物" / "常见" / "1000641_吠啸枭.png"),
    23: ("獠牙追随者", SRC_ROOT / "图片资源" / "怪物" / "普通" / "1000411_獠牙追随者.png"),
    24: ("虹翼", SRC_ROOT / "图片资源" / "怪物" / "常见" / "1552041_虹翼.png"),
    25: ("飞旋霹雳爪", SRC_ROOT / "图片资源" / "怪物" / "精英" / "5028156_飞旋霹雳爪.png"),
    41: ("寄生之庭", SRC_ROOT / "图片资源" / "怪物" / "首领" / "1001066_寄生之庭.png"),
    42: ("静默之抗礼", SRC_ROOT / "图片资源" / "怪物" / "精英" / "1001205_静默之抗礼.png"),
    43: ("荆棘之抗礼", SRC_ROOT / "图片资源" / "怪物" / "精英" / "1001216_荆棘之抗礼.png"),
    44: ("污染风茄", SRC_ROOT / "图片资源" / "怪物" / "普通" / "1601141_污染风茄.png"),
    45: ("侵蚀风铃", SRC_ROOT / "图片资源" / "怪物" / "普通" / "1600141_侵蚀风铃.png"),
    101: ("树树鼠堡垒", SRC_ROOT / "图片资源" / "怪物" / "普通" / "1000311_树树鼠堡垒.png"),
    104: ("伐木蟹C8", SRC_ROOT / "图片资源" / "怪物" / "精英" / "1103105_伐木蟹C8.png"),
    105: ("猛进之灵", SRC_ROOT / "图片资源" / "怪物" / "首领" / "1000516_猛进之灵.png"),
    111: ("暴烈长尾蝎", SRC_ROOT / "图片资源" / "怪物" / "常见" / "1000800_暴烈长尾蝎.png"),
    113: ("炎渊龙", SRC_ROOT / "图片资源" / "怪物" / "首领" / "3180105_炎渊龙.png"),
    115: ("流风美人", SRC_ROOT / "图片资源" / "怪物" / "首领" / "1651046_流风美人.png"),
    121: ("苍穹之抗礼", SRC_ROOT / "图片资源" / "怪物" / "精英" / "1001246_苍穹之抗礼.png"),
    124: ("魔侍巨像", SRC_ROOT / "图片资源" / "怪物" / "首领" / "1305136_魔侍巨像.png"),
    130: ("翠煌之刃", SRC_ROOT / "图片资源" / "怪物" / "首领" / "1551056_翠煌之刃.png"),
}


def copy_map(mapping: dict[str, Path], dst_dir: Path) -> int:
    dst_dir.mkdir(parents=True, exist_ok=True)
    count = 0
    for name, src in mapping.items():
        if not src.exists():
            raise FileNotFoundError(f"Missing source asset: {src}")
        shutil.copy2(src, dst_dir / name)
        count += 1
    return count


def main() -> None:
    p_cnt = copy_map(PORTRAITS, PROJ / "assets" / "portraits")
    b_cnt = copy_map(BGMS, PROJ / "assets" / "audio" / "bgm")
    i_cnt = copy_map(ICONS, PROJ / "assets" / "icons")
    m_dir = PROJ / "assets" / "monsters"
    m_dir.mkdir(parents=True, exist_ok=True)
    m_cnt = 0
    for eid, (_name, src) in MONSTER_MAP.items():
        if not src.exists():
            raise FileNotFoundError(f"Missing monster image: {src}")
        shutil.copy2(src, m_dir / f"enemy_{eid}.png")
        m_cnt += 1

    enemies_path = PROJ / "data" / "enemies.json"
    enemies = json.loads(enemies_path.read_text(encoding="utf-8"))
    for e in enemies:
        eid = int(e["id"])
        if eid in MONSTER_MAP:
            e["name"] = MONSTER_MAP[eid][0]
            e["image"] = f"res://assets/monsters/enemy_{eid}.png"
    enemies_path.write_text(
        json.dumps(enemies, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(f"SYNC_OK portraits={p_cnt} bgms={b_cnt} icons={i_cnt} monsters={m_cnt} enemies={len(enemies)}")


if __name__ == "__main__":
    main()
