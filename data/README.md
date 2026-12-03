# data schema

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
