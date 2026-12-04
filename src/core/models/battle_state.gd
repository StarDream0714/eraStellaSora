class_name BattleState
extends RefCounted

var turn: int = 1
var phase: String = "AWAITING_COMMAND"
var player_name: String = "菈露"
var player_hp: int = 500
var player_max_hp: int = 500
var player_atk: int = 40
var player_def: int = 10
var player_spd: int = 10
var player_crit: int = 5
var player_critdmg: int = 150
var player_shield: int = 0
var player_energy: int = 0
var player_en_max: int = 190

var enemy_id: int = 1
var enemy_name: String = ""
var enemy_tier: String = "normal"
var enemy_hp: int = 1
var enemy_max_hp: int = 1
var enemy_atk: int = 0
var enemy_def: int = 0
var enemy_spd: int = 0
var enemy_shield: int = 0
var enemy_atk_buff_pct: int = 0
var enemy_atk_buff_turns: int = 0
var enemy_reduce_pct: int = 0
var enemy_reduce_turns: int = 0
var enemy_reflect_pct: int = 0
var enemy_reflect_turns: int = 0
var enemy_charge_pct: int = 0
var enemy_charge_turns: int = 0

var toughness: int = 100
var toughness_remainder: int = 0
var staggered: bool = false
var stagger_recover_pending: bool = false
var stagger_skip_done: bool = false

var command_points: int = 1
var guard_active: bool = false
var dodge_ready: bool = false
var dodge_source: String = ""
var dodge_energy_reward: int = 50
var player_reflect_pct: int = 0
var player_reflect_turns: int = 0
var force_crit_next: bool = false
var next_attack_damage_pct: int = 0
var next_attack_pen: int = 0
var current_chip: int = 0
var current_sid: int = 0
var current_rule_index: int = -1
var current_rule_conditional: bool = false
var skill_damage_bonus: int = 0
var response_amp: int = 0
var enemy_next_attack_reduce: int = 0
var self_taken_up_turn: int = 0
var first_attack_pending: bool = false
var first_attack_used: bool = false
var slot0_used: int = 0
var last_skill_id: int = -1
var heal_half: bool = false
var chip2_used: bool = false
var chip2_second: bool = false
var attack_cmd_ready: bool = false
var attack_cmd_turns: int = 0
var attack_cmd_this_turn: bool = false
var damage_taken_this_turn: int = 0
var last_hp_loss: int = 0
var last_shield_absorbed: int = 0
var last_guard_reduced: int = 0
var last_dodged: bool = false
var bond_guard_active_this_turn: bool = false
var first_response_done: bool = false
var employee_ult_id: int = -1
var post_battle_heal_pct: int = 0
var battle_end_payload: Dictionary = {}

var player_cd: Dictionary = {}
var player_spd_temp: int = 0
var field_turns: int = 0
var flash_stacks: int = 0
var player_atk_temp: int = 0
var player_def_temp: int = 0
var extra_skill_ids: Array[int] = []
var enemy_rule_cd: Array[int] = []
var enemy_public_rules: Array = []
var enemy_met_rules: Array[bool] = []

var newly_seen_enemy_rules: Dictionary = {}
var bonus_coins: int = 0
var stats: Dictionary = {
	"turns": 0, "en_ovf": 0, "no_rule": 0,
	"resp_noen": 0, "resp_cd": 0, "max_dmg": 0, "max_src": "",
}

var battle_log: Array = []

func alive_player() -> bool: return player_hp > 0
func alive_enemy() -> bool: return enemy_hp > 0
func finish(p: String) -> void: phase = p
