extends SceneTree

var _failures: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var controller: GameController = load("res://src/scenes/main.tscn").instantiate()
	root.add_child(controller)
	await process_frame
	_prepare_battle(controller)
	var view: Node = controller.current_battle_view
	var toggle := view.find_child("BattleSkipCheck", true, false) as BaseButton
	var log := view.find_child("BattleLog", true, false) as RichTextLabel
	_check(toggle != null and toggle.button_pressed == controller.battle_skip_animation, "checkbox uses saved preference")

	controller.battle_skip_animation = false
	view.action_buttons[0].pressed.emit()
	_check(controller._battle_animating and view.action_buttons[0].disabled, "automatic playback locks battle input")
	_check(not log.get_parsed_text().contains("第 2 回合"), "next turn stays hidden until playback finishes")
	controller.submit_command(0)
	_check(controller.battle.state.turn == 2, "repeated command did not resolve another turn")
	await create_timer(0.18).timeout
	var cue := view.find_child("ActionCue", true, false) as Label
	_check(cue != null and cue.text.begins_with("我方 1"), "first action names the acting side")
	_check(view.find_child("BattleImpact", true, false) != null, "impact has a visible value")
	await create_timer(2.15).timeout
	_check(not controller._battle_animating and not view.action_buttons[0].disabled, "turn playback automatically unlocks input")
	_check(log.get_parsed_text().contains("第 2 回合"), "full log restored after playback")
	_check(not cue.is_visible_in_tree() and view.find_child("BattleImpact", true, false) == null, "feedback clears after playback")
	_check_feedback_values()
	var reference := _snapshot(controller.battle)
	controller.battle_skip_animation = true
	_prepare_battle(controller)
	for i in 8:
		controller.battle.preview_turn_order()
		for cmd in [1,2,3]: controller.battle.preview_command(cmd)
	controller.submit_command(0)
	_check(_snapshot(controller.battle) == reference, "skip and repeated previews preserve complete turn")
	controller.battle_skip_animation = false
	view = controller.current_battle_view
	_force_defeat(controller.battle.state)
	controller.submit_command(0)
	_check(controller.run.phase == "BATTLE_DEFEAT" and view.find_child("ResultCard", true, false) == null, "defeat waits for animation")
	await create_timer(0.95).timeout
	var result: Node = view.find_child("ResultCard", true, false)
	_check(result != null, "defeat card appears after playback")
	if result != null:
		var labels: Array[String] = []
		for item in result.find_children("*", "Label", true, false):
			labels.append(str(item.text))
		var summary := "\n".join(labels)
		_check(summary.contains("击倒") and summary.contains("调整提示") and summary.contains("闪避"), "defeat card shows cause and actionable command advice")
		_check(result.find_child("RetryButton", true, false) != null and result.find_child("AbandonButton", true, false) != null, "retry and abandon remain available")
	_prepare_battle(controller)
	_check(not controller.current_battle_view.find_child("BattleSkipCheck", true, false).button_pressed, "switch remains off in the next battle")
	_force_defeat(controller.battle.state)
	controller.submit_command(9)
	_check(not controller._battle_animating and controller.current_battle_view.find_child("ResultCard", true, false) != null, "skip whole battle stays instant")

	controller.queue_free()
	await process_frame
	print("BATTLE_PRESENTATION: %d failures" % _failures)
	quit(0 if _failures == 0 else 1)

func _snapshot(b: BattleEngine) -> Array:
	var s := b.state
	return [s.player_hp, s.enemy_hp, s.player_energy, s.command_points, s.player_cd.duplicate(), s.phase, b.rng.state, s.battle_log.map(func(ev): return ev.format())]

func _prepare_battle(controller: GameController) -> void:
	controller.tower = TowerEngine.new(controller.data, RandomNumberGenerator.new())
	controller.run = controller.tower.start_new_run(1, 42, "xiaohe")
	controller.meta = controller.tower.meta
	controller.run.current_floor = 6
	controller.run.phase = "BATTLE_PREP"
	controller.run.spd = 60
	controller.tower.current_enemy_id = 105
	controller.start_battle()
	controller.battle.state.enemy_spd = 15

func _force_defeat(state: BattleState) -> void:
	state.player_hp = 1
	state.player_shield = 0
	state.enemy_atk = 9999
	state.enemy_spd = 999

func _check(passed: bool, message: String) -> void:
	if not passed:
		_failures += 1
		push_error(message)


func _check_feedback_values() -> void:
	var feedback = preload("res://src/scenes/components/battle_action_feedback.gd")
	var before := {"hp":50,"enemy_hp":300,"shield":9,"energy":20}
	var after := {"hp":22,"enemy_hp":300,"shield":0,"energy":20}
	var enemy_hit := BattleEvent.new("ENEMY_DAMAGE", {"hp_before":50,"hp_after":22,"shield":9})
	var landed: Dictionary = feedback.summarize([enemy_hit], "enemy", before, after)
	_check(landed.player_effect == "hit" and landed.player[0].text == "−28 HP" and landed.player[1].text == "护盾 −9", "one hit reports damage and absorbed shield")
	after.hp = 50
	enemy_hit.data.hp_after = 50
	var shield_only: Dictionary = feedback.summarize([enemy_hit], "enemy", before, after)
	_check(shield_only.player_effect == "shield" and shield_only.player[0].text == "护盾 −9", "shield-only impact uses blue feedback")
	var skip := BattleEvent.new("ENEMY_STAGGER_SKIP")
	var skipped: Dictionary = feedback.summarize([skip], "enemy", before, before)
	_check(skipped.enemy_effect == "" and skipped.enemy[0].text.contains("跳过"), "stagger skip does not animate a hit")
