extends SceneTree

## Comprehensive Property & Invariant Test Suite
## Turns every regression fixed during optimization into a permanent property test
## and checks all implicit UI geometry, immutability, lifecycle, and parity invariants.

const VP := Vector2(1280, 720)
var checks: int = 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _expect(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)
		print("FAIL: " + msg)

func _collect_gd_files(root_dir: String) -> Array[String]:
	var out: Array[String] = []
	var stack: Array[String] = [root_dir]
	while not stack.is_empty():
		var cur: String = stack.pop_back()
		var d := DirAccess.open(cur)
		if d == null: continue
		d.list_dir_begin()
		var f := d.get_next()
		while f != "":
			if not f.begins_with("."):
				var p := cur.path_join(f)
				if d.current_is_dir(): stack.append(p)
				elif f.ends_with(".gd"): out.append(p)
			f = d.get_next()
		d.list_dir_end()
	out.sort()
	return out

func _settle() -> void:
	await process_frame
	await process_frame

func _inside_scroll(n: Node) -> bool:
	var p := n.get_parent()
	while p != null:
		if p is ScrollContainer: return true
		p = p.get_parent()
	return false

# ── P1a + P3 + P7 + P8 + P12: Static Source & Boot Invariants ────────────────
func _test_static_invariants() -> void:
	var files := _collect_gd_files("res://src") + _collect_gd_files("res://story")
	_expect(files.size() >= 65, "P12: expected >= 65 .gd files, got %d" % files.size())

	# P1a: Zero unsafe set_anchors_preset(PRESET_FULL_RECT / PRESET_TOP_LEFT) anywhere
	var bad_anchors: Array[String] = []
	# P8: Every literal icon name used in UIIcons/UI.notice exists in UIIcons._GLYPHS
	var rx_icon := RegEx.new()
	rx_icon.compile("(?:make_icon\\(|make_section_header\\([^,]+,\\s*|make_pill\\([^,]+,\\s*|UI\\.notice\\([^,]+,\\s*)\"([a-z0-9-]+)\"")
	var missing_glyphs: Array[String] = []
	for p in files:
		var txt := FileAccess.open(p, FileAccess.READ).get_as_text()
		if txt.contains("set_anchors_preset(Control.PRESET_FULL_RECT)") or txt.contains("set_anchors_preset(Control.PRESET_TOP_LEFT)"):
			bad_anchors.append(p)
		for m in rx_icon.search_all(txt):
			var g := m.get_string(1)
			if not UIIcons._GLYPHS.has(g) and not missing_glyphs.has(g):
				missing_glyphs.append(g)
		# P12: Every script compiles cleanly
		var scr := load(p)
		_expect(scr != null, "P12: script failed to load: %s" % p)
	_expect(bad_anchors.is_empty(), "P1a: unsafe set_anchors_preset(PRESET_FULL_RECT/PRESET_TOP_LEFT) in %s" % str(bad_anchors))
	_expect(missing_glyphs.is_empty(), "P8: icon names missing from UIIcons._GLYPHS (triggers 232KB json): %s" % str(missing_glyphs))

	# P3: No static audio stream caches (causes AudioStreamMP3 exit leak)
	var bgm_src := FileAccess.open("res://src/ui/bgm_manager.gd", FileAccess.READ).get_as_text()
	var sfx_src := FileAccess.open("res://src/ui/ui_sfx.gd", FileAccess.READ).get_as_text()
	_expect(not bgm_src.contains("static var _stream_cache"), "P3: BgmManager must not keep static AudioStream cache")
	_expect(not sfx_src.contains("static var _streams"), "P3: UISfx must not keep static AudioStream cache")

	# P7: stella_portrait extends Node -> must use self.modulate, never bare modulate
	var sp_src := FileAccess.open("res://story/styles/stella_portrait.gd", FileAccess.READ).get_as_text()
	_expect(sp_src.contains("self.modulate"), "P7: stella_portrait must use self.modulate")

	# P8: project.godot has no unused SoundManager / IconsFonts autoloads
	var proj := FileAccess.open("res://project.godot", FileAccess.READ).get_as_text()
	_expect(not proj.contains("SoundManager="), "P8: unused SoundManager autoload present")
	_expect(not proj.contains("IconsFonts="), "P8: unused IconsFonts autoload present")

	# P12: UI.box cache purity & key separation
	var b1 := UI.box(UITheme.AZURE_SOFT, UITheme.BORDER, 10, 8, 4, 1)
	var b2 := UI.box(UITheme.AZURE_SOFT, UITheme.BORDER, 10, 8, 4, 1)
	var b3 := UI.box(UITheme.GOLD_SOFT, UITheme.BORDER, 10, 8, 4, 1)
	_expect(b1 == b2, "P12: UI.box must return cached StyleBoxFlat for equal args")
	_expect(b1 != b3, "P12: UI.box must distinguish different colors")

# ── P2: Acyclic Tower/Shop Ownership (Zero RefCounted Cycle Leaks) ───────────
func _test_shop_acyclic_property() -> void:
	var reg := EraDataRegistry.shared()
	var refs: Array[WeakRef] = []
	for i in range(10):
		var meta := MetaProfile.new()
		var run := RunState.create(100 + i, 1, "laru")
		var eng := TowerEngine.new(reg, RandomNumberGenerator.new())
		eng.meta = meta; eng.run = run
		var sess := eng.shop.begin_session(run)
		eng.shop_session = sess
		refs.append(weakref(eng))
		refs.append(weakref(sess))
	for wr in refs:
		_expect(wr.get_ref() == null, "P2: TowerEngine/ShopSession RefCounted cycle leaked")

# ── P4 + P5: DataRegistry Immutability, Index Parity & BattleModifiers Purity ─
func _test_data_and_modifier_properties() -> void:
	var reg := EraDataRegistry.shared()
	var partners := reg.partner_ids()
	_expect(partners.size() == 5, "P4: expected 5 partners")

	# Snapshot raw table JSON before running battles
	var snap_skills := JSON.stringify(reg.skills())
	var snap_actions := JSON.stringify(reg.actions())
	var snap_pots := JSON.stringify(reg.potentials())
	var snap_enemies := JSON.stringify(reg.enemies())
	var snap_chips := JSON.stringify(reg.chips())
	var snap_partner_skills: Dictionary = {}
	for pid in partners:
		snap_partner_skills[pid] = JSON.stringify(reg.skills_map_for_partner(pid))

	# O(1) index parity with linear table scans
	for s in reg.skills():
		var sd := s as Dictionary
		_expect(reg.skill_by_id(int(sd["id"])) == sd, "P4: skill_by_id mismatch")
	for a in reg.actions():
		var ad := a as Dictionary
		_expect(reg.action_by_id(int(ad["id"])) == ad, "P4: action_by_id mismatch")
		_expect(reg.actions_map().get(int(ad["id"])) == ad, "P4: actions_map mismatch")
	for e in reg.enemies():
		var ed := e as Dictionary
		_expect(reg.enemy_by_id(int(ed["id"])) == ed, "P4: enemy_by_id mismatch")
	for p in reg.potentials():
		var pd := p as Dictionary
		_expect(reg.potential_by_id(int(pd["id"])) == pd, "P4: potential_by_id mismatch")
	for ch in reg.chips():
		var cd := ch as Dictionary
		_expect(reg.chip_by_id(int(cd["id"])) == cd, "P4: chip_by_id mismatch")

	# P5: BattleModifiers mixed int/string key parity & non-mutation of spec
	var rng := RandomNumberGenerator.new(); rng.seed = 424242
	for trial in range(25):
		var pots: Dictionary = {}
		var truth: Dictionary = {}
		for id in range(28):
			if rng.randi_range(0, 2) == 0:
				var lv := rng.randi_range(1, 3)
				truth[id] = lv
				if rng.randi_range(0, 1) == 0: pots[id] = lv
				else: pots[str(id)] = lv
		var bm := BattleModifiers.new()
		var pid: String = partners[trial % partners.size()]
		bm.setup({"partner_id": pid, "potentials": pots})
		for id in range(28):
			var exp_lv: int = int(truth.get(id, 0))
			_expect(bm.lv(id) == exp_lv, "P5: lv(%d) got %d expected %d" % [id, bm.lv(id), exp_lv])
			_expect(bm.has(id) == (exp_lv > 0), "P5: has(%d) mismatch" % id)
		var st := BattleState.new(); st.partner_id = pid; st.flash_stacks = 3
		for sid in [0, 1, 2, 3]:
			var spec := reg.skill_for_partner(pid, sid)
			var before := JSON.stringify(spec)
			var _mod := bm.modify_skill(sid, spec, st)
			_expect(JSON.stringify(spec) == before, "P5: modify_skill mutated input spec for %s sid=%d" % [pid, sid])

	# Run real battles across ALL 5 partners (specifically exercising Chitose enhanced skill 1!)
	for i in range(15):
		var pid: String = partners[i % partners.size()]
		var eng := BattleEngine.new()
		eng.start_battle({
			"partner_id": pid, "enemy_id": 1 + (i % 5), "seed": 700 + i,
			"potentials": {0: 1, 3: 1, 6: 1, 9: 1, 12: 2, 15: 2, 22: 1},
			"rules": [
				{"cond1": 4, "skill_id": 3, "enabled": true, "chip_id": 1},
				{"cond1": 0, "skill_id": 1, "enabled": true, "chip_id": 5},
				{"cond1": 0, "skill_id": 2, "enabled": true, "chip_id": 8},
				{"cond1": 0, "skill_id": 0, "enabled": true, "chip_id": 0},
			],
		})
		if pid == "chitose": eng.state.flash_stacks = 3
		eng.submit_command(9)

	# Assert zero mutation to any cached EraDataRegistry table
	_expect(JSON.stringify(reg.skills()) == snap_skills, "P4: skills table mutated during battle")
	_expect(JSON.stringify(reg.actions()) == snap_actions, "P4: actions table mutated during battle")
	_expect(JSON.stringify(reg.potentials()) == snap_pots, "P4: potentials table mutated during battle")
	_expect(JSON.stringify(reg.enemies()) == snap_enemies, "P4: enemies table mutated during battle")
	_expect(JSON.stringify(reg.chips()) == snap_chips, "P4: chips table mutated during battle")
	for pid in partners:
		_expect(JSON.stringify(reg.skills_map_for_partner(pid)) == str(snap_partner_skills[pid]), "P4: partner skills map mutated for %s" % pid)

# ── P1b + P6 + P7 + P9 + P10 + P11: Dynamic UI Geometry & Runtime Parity ─────
func _audit_tree(tag: String, node: Node) -> void:
	if node == null: return
	if node is CanvasItem and not (node as CanvasItem).visible: return
	if node is Control:
		var c := node as Control
		var r := c.get_global_rect()
		if c is ScrollContainer:
			_expect(r.size.x >= 150.0 and r.size.y >= 80.0, "P1b [%s] collapsed ScrollContainer '%s' rect=%s" % [tag, c.name, str(r)])
		if is_equal_approx(c.anchor_left, 0.0) and is_equal_approx(c.anchor_top, 0.0) and is_equal_approx(c.anchor_right, 1.0) and is_equal_approx(c.anchor_bottom, 1.0):
			_expect(c.offset_right >= -2.0 and c.offset_bottom >= -2.0, "P1b [%s] broken FULL_RECT offsets on '%s' offsets=(%.1f,%.1f,%.1f,%.1f)" % [tag, c.name, c.offset_left, c.offset_top, c.offset_right, c.offset_bottom])
		if c.get_script() != null and str(c.get_script().resource_path).ends_with("stat_bar.gd"):
			var lbl: Control = c.get("label") as Control
			if bool(c.get("_inline")) and lbl != null:
				var lr := lbl.get_global_rect()
				_expect(absf(lr.size.x - r.size.x) <= 4.0 and absf(lr.size.y - r.size.y) <= 4.0, "P1b [%s] inline StatBar label mismatch bar=%s lbl=%s" % [tag, str(r.size), str(lr.size)])
		if c is Button and not _inside_scroll(c):
			_expect(r.size.x >= 16.0 and r.size.y >= 16.0, "P1b [%s] tiny button '%s' rect=%s" % [tag, (c as Button).text, str(r)])
			_expect(r.position.x >= -2.0 and r.position.y >= -2.0 and r.end.x <= VP.x + 2.0 and r.end.y <= VP.y + 2.0, "P1b [%s] button out of viewport '%s' rect=%s" % [tag, (c as Button).text, str(r)])
	# Check no sibling button overlaps inside direct container
	var sib_btns: Array[Rect2] = []
	for ch in node.get_children():
		if ch is Button and (ch as Button).visible and not _inside_scroll(ch):
			var br := (ch as Button).get_global_rect()
			for prev in sib_btns:
				var inter := prev.intersection(br)
				_expect(inter.size.x <= 1.0 or inter.size.y <= 1.0, "P1b [%s] overlapping sibling buttons in '%s': %s vs %s" % [tag, node.name, str(prev), str(br)])
			sib_btns.append(br)
		_audit_tree(tag, ch)

func _check_modal_centered(tag: String, frame: ModalFrame) -> void:
	_expect(frame != null, "P1b [%s] modal frame null" % tag)
	if frame == null: return
	var fr := frame.get_global_rect()
	_expect(absf(fr.size.x - VP.x) <= 2.0 and absf(fr.size.y - VP.y) <= 2.0, "P1b [%s] modal frame size=%s" % [tag, str(fr.size)])
	if frame.card != null:
		var cr := frame.card.get_global_rect()
		var cx := cr.position.x + cr.size.x * 0.5
		var cy := cr.position.y + cr.size.y * 0.5
		_expect(absf(cx - VP.x * 0.5) <= 4.0 and absf(cy - VP.y * 0.5) <= 4.0, "P1b [%s] modal card off-center rect=%s" % [tag, str(cr)])

func _test_ui_and_runtime_properties() -> void:
	var ctrl: GameController = (load("res://src/scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(ctrl)
	await _settle()
	ctrl.page_root.grow_horizontal = Control.GROW_DIRECTION_END
	ctrl.page_root.grow_vertical = Control.GROW_DIRECTION_END
	ctrl.page_root.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	ctrl.page_root.position = Vector2.ZERO
	ctrl.page_root.size = VP
	ctrl.show_title()
	await _settle()

	# P6: GalleryView with c.tower == null must not crash
	ctrl.meta = MetaProfile.new()
	ctrl.show_gallery(); await _settle(); _audit_tree("GalleryNoTower", ctrl.page_root)

	# Title, MaouSetup, PartnerSelect
	ctrl.show_title(); await _settle(); _audit_tree("TitleScreen", ctrl.page_root)
	ctrl.show_maou_setup(); await _settle(); _audit_tree("MaouSetup", ctrl.page_root)
	ctrl.show_partner_select(); await _settle(); _audit_tree("PartnerSelect", ctrl.page_root)

	# Start Run -> BattlePrep (Pic 1 / Pic 2 regression proof!)
	ctrl.start_new_game(1)
	DialogicStoryBridge.stop_if_running()
	await _settle()
	var shell_r := (ctrl.shell as Control).get_global_rect()
	_expect(absf(shell_r.size.x - VP.x) <= 2.0 and absf(shell_r.size.y - VP.y) <= 2.0, "P1b [TowerShell] size=%s" % str(shell_r.size))
	var hud: Control = ctrl.shell.get("hud") as Control
	var hud_r := hud.get_global_rect()
	_expect(hud_r.size.x >= 1240.0 and hud_r.size.y >= 70.0, "P1b [BattlePrep:HUD] rect=%s" % str(hud_r))
	var pcard := ctrl.page_root.find_child("PlayerPrepCard", true, false) as Control
	var ecard := ctrl.page_root.find_child("EnemyPrepCard", true, false) as Control
	_expect(pcard != null and pcard.get_global_rect().size.x >= 580.0 and pcard.get_global_rect().size.y >= 460.0, "P1b [BattlePrep] PlayerPrepCard rect=%s" % str(pcard.get_global_rect() if pcard else Rect2()))
	_expect(ecard != null and ecard.get_global_rect().size.x >= 580.0 and ecard.get_global_rect().size.y >= 460.0, "P1b [BattlePrep] EnemyPrepCard rect=%s" % str(ecard.get_global_rect() if ecard else Rect2()))
	_audit_tree("BattlePrep", ctrl.page_root)

	# P10: TowerHUD in-place refresh parity across all 5 partners & stat mutations
	var hud_child_count := hud.get_child_count()
	for idx in range(5):
		var pid: String = ["laru", "caramel", "chitose", "natsuka", "xiaohe"][idx]
		ctrl.run.partner_id = pid; ctrl.run.current_floor = idx + 2; ctrl.run.coins = idx * 77
		ctrl.run.phase = "IN_BATTLE" if idx % 2 == 1 else "BATTLE_PREP"
		hud.call("refresh")
		_expect(hud.get_child_count() == hud_child_count, "P10: TowerHUD leaked/rebuilt children")
		_expect((hud.get("_floor_lbl") as Label).text.contains("%dF" % (idx + 2)), "P10: HUD floor label stale")
		_expect((hud.get("gambit_btn") as Button).disabled == (ctrl.run.phase == "IN_BATTLE"), "P10: HUD gambit_btn disabled parity failed")
	ctrl.run.partner_id = "laru"; ctrl.run.current_floor = 1; ctrl.run.phase = "BATTLE_PREP"; hud.call("refresh")

	# GalleryView (all 7 tabs)
	ctrl.show_gallery(); await _settle()
	var gv := ctrl.page_root.get_child(0)
	for gti in range(7):
		gv.set("tab", gti); gv.call("_build"); await _settle()
		_audit_tree("Gallery:Tab%d" % gti, ctrl.page_root)

	# EmployeeSelect, WhiteRoom, GambitEditor + all 5 Gambit modals, SkillConfig
	ctrl.show_employee_select(); await _settle(); _audit_tree("EmployeeSelect", ctrl.page_root)
	ctrl.show_white_room(); await _settle(); _audit_tree("WhiteRoom", ctrl.page_root)
	ctrl.show_gambit_editor(); await _settle(); _audit_tree("GambitEditor", ctrl.page_root)
	for mcall in [
		["PresetPopup", func(): ctrl.show_presets()],
		["SkillPicker", func(): ctrl.show_skill_picker(0)],
		["ChipMount", func(): ctrl.show_chip_mount(0)],
		["CondPicker", func(): ctrl.show_condition_picker(0, false)],
		["ArgPicker", func(): ctrl.show_arg_picker(0, false, 1)],
	]:
		(mcall[1] as Callable).call(); await _settle()
		_check_modal_centered(str(mcall[0]), ctrl.active_modal)
		_audit_tree(str(mcall[0]), ctrl.active_modal)
		ctrl.active_modal.close(); await _settle()
	ctrl.show_skill_config(); await _settle(); _audit_tree("SkillConfig", ctrl.page_root)

	# P11: SavePopup cache coherence (using isolated temp dir!)
	var tmp_save_dir := "user://test_prop_saves_%d" % Time.get_ticks_usec()
	var old_sm := ctrl.save_manager
	ctrl.save_manager = SaveManager.new(tmp_save_dir)
	ctrl.show_save_popup(); await _settle()
	_check_modal_centered("SavePopup", ctrl.active_modal)
	_audit_tree("SavePopup", ctrl.active_modal)
	var spop := ctrl.active_modal.body.get_child(0)
	_expect(spop.call("save_to_slot", 2) == true, "P11: save_to_slot(2) failed")
	_expect(ctrl.save_manager.load_run(2) != null, "P11: slot 2 not persisted")
	_expect(bool((spop.call("_slot_info", 2) as Dictionary)["has"]) == true, "P11: SavePopup cache stale after save")
	_expect(spop.call("delete_slot", 2) == true, "P11: delete_slot(2) failed")
	_expect(ctrl.save_manager.load_run(2) == null, "P11: slot 2 still on disk after delete")
	_expect(bool((spop.call("_slot_info", 2) as Dictionary)["has"]) == false, "P11: SavePopup cache stale after delete")
	ctrl.active_modal.close(); await _settle()
	ctrl.save_manager.delete_slot(0); DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_save_dir))
	ctrl.save_manager = old_sm

	# TutorialView & StatusPopup (all 5 tabs)
	ctrl.show_tutorial(); await _settle()
	for ch in ctrl.page_root.get_children():
		if ch.get_script() != null and str(ch.get_script().resource_path).ends_with("tutorial_view.gd"):
			_check_modal_centered("TutorialView", ch.get("frame") as ModalFrame); _audit_tree("TutorialView", ch); ch.queue_free()
	await _settle()
	ctrl.show_status(); await _settle()
	for ch in ctrl.page_root.get_children():
		if ch.get_script() != null and str(ch.get_script().resource_path).ends_with("status_popup.gd"):
			_check_modal_centered("StatusPopup", ch.get("frame") as ModalFrame)
			for ti in range(5):
				ch.set("tab", ti); ch.call("_build"); await _settle()
				_audit_tree("StatusPopup:Tab%d" % ti, ch)
			ch.queue_free()
	await _settle()

	# All Tower sub-views + P6 EventView invalid id + P7 LootDraftView._title
	ctrl.show_shell(); await _settle()
	ctrl.tower.shop_session = ctrl.tower.shop.begin_session(ctrl.run); ctrl.show_shop(); await _settle(); _audit_tree("ShopView", ctrl.page_root)
	ctrl.show_campfire(); await _settle(); _audit_tree("CampfireView", ctrl.page_root)
	ctrl.tower.current_event_id = -1; ctrl.show_event(); await _settle(); _audit_tree("EventViewInvalidId", ctrl.page_root)
	ctrl.tower.current_event_id = 1; ctrl.show_event(); await _settle(); _audit_tree("EventViewValid", ctrl.page_root)
	ctrl.run.selected_employee_id = 1; ctrl.show_employee(); await _settle(); _audit_tree("EmployeeView", ctrl.page_root)
	ctrl.pending_draft_cache_valid = true; ctrl.pending_draft_kind = "POTENTIAL"; ctrl.pending_draft_options = [0, 1, 2]
	ctrl.show_loot(); await _settle(); _audit_tree("LootDraftView", ctrl.page_root)
	var ldv := (ctrl.shell.get("content_host") as Node).get_child(0)
	_expect(str(ldv.call("_title", 0)) != "", "P7: LootDraftView._title(0) empty")
	ctrl.show_content("res://src/scenes/route_view.tscn", func(n): n.setup(ctrl)); await _settle(); _audit_tree("RouteView", ctrl.page_root)

	# P9: BattleView layout + incremental refresh parity
	ctrl.run.phase = "BATTLE_PREP"; ctrl.start_battle(); await _settle()
	_audit_tree("BattleView", ctrl.page_root)
	var bv := ctrl.current_battle_view
	for _t in range(4):
		if ctrl.battle.state.phase != "AWAITING_COMMAND": break
		ctrl.battle.submit_command(0)
		bv.call("refresh")
		await _settle()
		_expect(int(bv.get("_rendered_log_count")) == ctrl.battle.state.battle_log.size(), "P9: BattleView incremental log count drift")
		_expect((bv.get("cmd_points_value") as Label).text == str(ctrl.battle.state.command_points), "P9: BattleView CP label drift")
		_expect(int((bv.get("player_bar") as Control).get("bar").value) == ctrl.battle.state.player_hp, "P9: BattleView player HP bar drift")
		_expect(int((bv.get("enemy_bar") as Control).get("bar").value) == ctrl.battle.state.enemy_hp, "P9: BattleView enemy HP bar drift")

	# Overlays: StoryOverlay, BondRewardOverlay, EmployeeUltOverlay
	for ov in [
		["StoryOverlay", ctrl.show_story(["第一句", "第二句"], "标题", "横幅") as Control],
		["BondRewardOverlay", ctrl.show_bond_reward_overlay([1]) as Control],
		["EmployeeUltOverlay", ctrl.show_employee_ult_overlay(1) as Control],
	]:
		var node := ov[1] as Control
		await _settle()
		var r := node.get_global_rect()
		_expect(absf(r.size.x - VP.x) <= 2.0 and absf(r.size.y - VP.y) <= 2.0, "P1b [%s] overlay size=%s" % [str(ov[0]), str(r.size)])
		_audit_tree(str(ov[0]), node)
		node.queue_free(); await _settle()

	# P3: Dynamic BgmManager cleanup on tree exit
	var test_bgm := BgmManager.new()
	root.add_child(test_bgm)
	test_bgm.play_track("tower")
	root.remove_child(test_bgm)
	_expect(test_bgm.player.stream == null, "P3: BgmManager did not clear stream on _exit_tree")
	_expect((test_bgm.get("_stream_cache") as Dictionary).is_empty(), "P3: BgmManager did not clear _stream_cache on _exit_tree")
	test_bgm.free()

	root.remove_child(ctrl)
	ctrl.free()
	await _settle()

func _run() -> void:
	_test_static_invariants()
	_test_shop_acyclic_property()
	_test_data_and_modifier_properties()
	await _test_ui_and_runtime_properties()
	print("CHECKS %d FAILURES %d" % [checks, failures.size()])
	print("INVARIANTS_PROPERTIES_PASS" if failures.is_empty() else "INVARIANTS_PROPERTIES_FAIL")
	quit(0 if failures.is_empty() else 1)
