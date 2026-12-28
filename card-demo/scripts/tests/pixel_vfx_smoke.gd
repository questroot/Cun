extends SceneTree
const Skills = preload("res://scripts/scenes/boss_skills.gd")
const VFX = preload("res://scripts/scenes/pixel_vfx.gd")
const Catalog = preload("res://scripts/scenes/boss_catalog.gd")
const Loot = preload("res://scripts/scenes/loot_catalog.gd")
var game
var bosses
var checks := 0
var failures := 0

func _initialize() -> void:
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func frames() -> void:
	for i in range(3): await process_frame

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	game.model.position = game.player_foot
	game._update_camera()
	game._refresh_ui()
	game.world_canvas.queue_redraw()
	game.status_canvas.queue_redraw()
	game.get_node("Weather")._refresh()
	await frames()
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("user://vfx_"+label+".png")==OK,"capture "+label)
	print("VFX_CAPTURE: "+ProjectSettings.globalize_path("user://vfx_"+label+".png"))

func check_boss_layers(id: String) -> void:
	var art: Dictionary = game.EnemyFeedback.boss_layers(id)
	var atlas := Rect2(Vector2.ZERO, art.texture.get_size())
	var complete: bool = art.poses.size() == 76
	for pose: Array in art.poses:
		complete = complete and pose.size() >= 9
		for part: Array in pose:
			var region := Rect2(part[3], part[4], part[5], part[6])
			complete = complete and region.has_area() and atlas.encloses(region)
	check(complete, "all 76 layered poses within the atlas " + id)
	for i in 5:
		var charge: Array = art.poses[20 + i * 12]
		var release: Array = art.poses[21 + i * 12]
		var parts := {}
		for part: Array in charge: parts[part[0]] = part.slice(1)
		var changed := false
		for part: Array in release:
			if part[0] in parts and parts[part[0]] != part.slice(1): changed = true
		check(parts.has_all(game.EnemyFeedback.SKILL_PARTS[id.left(3)][i]) and changed, "active parts and new release pose %s/%d" % [id, i])

func check_storm_arc() -> void:
	var view := SubViewport.new()
	view.transparent_bg = true
	view.size = Vector2i(32, 40)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(view)
	var cue := Node2D.new()
	view.add_child(cue)
	cue.draw.connect(func():
		# Same 300px countdown ring as the snowridge storm, cropped at its right edge.
		VFX.cue_arc(cue, Vector2(-284, 4), 300, 0, TAU * 0.000001 / 2.8, 6, Color.WHITE)
		VFX.cue_arc(cue, Vector2(-284, 20), 300, 0, TAU * 0.02 / 2.8, 6, Color.WHITE))
	await RenderingServer.frame_post_draw
	var ink := view.get_texture().get_image().get_used_rect()
	check(ink.has_area() and ink.position.y >= 19, "storm arc skips subpixel sweep and keeps visible countdown")
	view.free()

func check_area(boss: Dictionary, skill: Dictionary) -> void:
	# Sample the actual warning material without scenery, sprites or the HUD.
	var area: ColorRect = bosses.area
	check(area.visible and area.get_rect().encloses(Skills.bounds(boss)), "complete hazard in view "+skill.name)
	var view := SubViewport.new()
	view.transparent_bg = true
	view.size = Vector2i(area.size.ceil())
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(view)
	var stamp := ColorRect.new()
	stamp.size = area.size
	stamp.material = area.material
	view.add_child(stamp)
	await RenderingServer.frame_post_draw
	var mask := view.get_texture().get_image()
	var mismatches := 0
	for y in range(4, view.size.y-4, 9):
		for x in range(4, view.size.x-4, 9):
			var p := area.position + Vector2(x+.5, y+.5)
			var filled := mask.get_pixel(x,y).a > .25
			if Skills.hits(boss, p):
				if not filled: mismatches += 1
			elif filled:
				# The outline may extend three world units past a damage edge.
				var border := false
				for offset in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
					if Skills.hits(boss, p + offset * 5.0): border = true
				if not border: mismatches += 1
	check(mismatches == 0, "%s warning vs damage, %d mismatched samples" % [skill.name,mismatches])
	view.free()

func check_contact() -> void:
	game.enter_region("kilnwood")
	game.equipment.unequip_slot("weapon")
	game.cooldowns = {"j": 0.0, "k": 0.0, "l": 0.0}
	game.mana = 100
	game.facing = Vector2.RIGHT
	game.player_foot = Vector2(1680, 1650)
	game._update_camera()
	var hit = game.enemy_feedback
	var guards: Array = game.states.kilnwood.enemies
	guards.clear()
	game.pots.targets.clear()
	game.world_events.elite.clear()
	game.get_node("Chests").regions.kilnwood.clear()
	check(game._attack_targets().all(func(target): return game.player_foot.distance_to(target.position) > 126), "no incidental targets in first slash range including step")
	check(game.attack("j") and hit.kick_left == 0.0, "missed swing has no contact impulse")
	game.effects.clear()
	game.cooldowns.j = 0.0
	var point: Vector2 = game.player_foot + Vector2(84, 0)
	var enemy: Dictionary = game.Guards.create(point, "melee")
	game.guards.recover(enemy)
	guards.append(enemy)
	var hud: Vector2 = game.minimap.position
	check(game.attack("j") and hit.hitstop > 0.0 and game.model.frame == game.model.first_frame + 2, "direct swing holds the contact frame")
	game._process(0.01)
	check(hit.bursts[0].age == 0.0 and game.effects[0].life == VFX.LIFETIME and enemy.position.is_equal_approx(point + Vector2(1.2675, 0)), "second slash holds sparks and swing while knockback moves the target 1.2675 px")
	check(game.camera_offset.x > 0.0 and game.minimap.position == hud and game.model.rotation > 0.0, "world kicks in hit direction, HUD stays fixed")
	await capture("contact_slash")
	var left: float = hit.hitstop
	game.menu.show()
	game._process(1.0)
	game.menu.hide()
	check(hit.hitstop == left, "menu freezes contact")
	game._process(0.09)
	check(game.model.rotation < 0.0, "hero rebounds after impact")
	game._process(0.2)
	check(game.camera_offset == Vector2.ZERO and game.model.rotation == 0.0, "camera and posture settle")
	check(game.attack("k") and hit.hitstop == 0.0, "casting alone does not shake")
	game._tick_projectiles(0.1)
	check(hit.cool_light and hit.hitstop > 0.0 and hit.hitstop < left, "bolt contact gives a shorter cool flash")
	await capture("contact_bolt")
	guards.append(game.Guards.create(point - Vector2(168, 0), "melee"))
	check(game.attack("l") and is_equal_approx(hit.hitstop, 0.07) and hit.impulse.x == 0.0, "quake contact shares one vertical impulse across targets")
	await capture("contact_quake")
	game.enter_region("grove")
	check(hit.kick_left == 0.0 and hit.hitstop == 0.0 and game.camera_offset == Vector2.ZERO, "travel clears contact feedback")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name","")).begins_with("Cun-VFX-"):
		printerr("VFX checks require isolated saves.")
		quit(2)
		return
	await frames()
	var data = root.get_node("DataManager")
	data.write_save()
	var saved := FileAccess.get_file_as_string(data.SAVE_PATH)
	game = load("res://scenes/Fudi.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	await frames()
	bosses = game.get_node("Bosses")
	if DisplayServer.get_name() != "headless": await check_storm_arc()
	var manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/effects/pixel/manifest.json"))
	check(manifest.effects.size()==56,"56 authored VFX assets")
	for entry: Dictionary in manifest.effects:
		var art := VFX.texture(entry.key)
		check(art != null and art.resource_path == VFX.FUDI_ATLAS % entry.key and art.get_size() == Vector2(768, 96), "legacy effect has a pixelfx replacement " + entry.key)
	var pixelfx = JSON.parse_string(FileAccess.get_file_as_string("res://assets/effects/fudi-pixelfx/manifest.json"))
	for entry: Dictionary in pixelfx.effects:
		var art := VFX.texture(entry.key)
		check(art != null and art.resource_path == VFX.FUDI_ATLAS % entry.key and art.get_size() == Vector2(768, 96), "Fudi plays eight-frame pixelfx atlas " + entry.key)
	check(VFX.CUE_ART.get_size() == Vector2(96, 96), "pixelfx texture used for hazard boundaries")
	for key: String in VFX.STATUS_BY_EFFECT.values():
		check(VFX.texture(key, false).resource_path == VFX.ORIGINAL_ATLAS % key, "turn-based battle plays original aura " + key)
	check(VFX.frame_at(.0)==0 and VFX.frame_at(.17)==2 and VFX.frame_at(.22)==3 and VFX.frame_at(.699)==7,"nonuniform frame timings")
	check(Skills.SIGILS.get_size() == Vector2(192,32) and Skills.TIDE_SIGIL.get_size() == Vector2(32,32) and Skills.MOON_SIGIL.get_size() == Vector2(32,32), "eight boss seals")
	check_boss_layers("H07-tide")
	check_boss_layers("H08-eclipse")
	var names := {}
	for id: String in Skills.MOVES:
		check_boss_layers(id)
		check(Skills.ERUPTIONS[id].get_size() == Vector2(512,80), "eight impact frames "+id)
		var config: Dictionary = Catalog.DEFINITIONS[id]
		game.enter_region(config.region)
		game.boss_room.enter(id)
		var boss: Dictionary = bosses.bosses[id]
		var direction := Vector2.RIGHT.rotated(0.26)
		check(Skills.MOVES[id].size()==5,"five skills "+id)
		for index in range(Skills.MOVES[id].size()):
			var s: Dictionary = Skills.MOVES[id][index]
			if id in ["H07", "H08"]: check(VFX.texture(s.fx).get_size() == Vector2(768, 96), "eight frames " + s.name)
			names[s.name] = true
			boss.position = boss.home
			game.health = 100
			game.hurt_timer = 0.0
			game.player_foot = boss.home + direction * (150 if s.shape=="ring" else 65)
			bosses.begin_move(boss, index)
			var first := 16 + index * 12
			check(game.EnemyFeedback.boss_frame(boss,0)==first,"distinct opening stance "+s.name)
			check(boss.windup==s.windup and game.health==100,"telegraph before damage "+s.name)
			check(Skills.hits(boss,game.player_foot),"designated danger point "+s.name)
			var target: Vector2 = boss.target
			var heading: Vector2 = boss.direction
			var zones: Array = boss.zones.duplicate()
			var hit_point: Vector2 = game.player_foot
			var safe := Vector2.ZERO
			match str(s.shape):
				"ring": safe = boss.home
				"line", "sector": safe = boss.home-direction*100
				"cross": safe = boss.target+direction*90+direction.orthogonal()*90
				_: safe = boss.target+direction*280
			check(not Skills.hits(boss,safe),"safe gap lies outside damage "+s.name)
			game.player_foot = safe
			bosses.tick(.1)
			check(boss.target==target and boss.direction==heading and boss.zones==zones,"warning locks shape and aim "+s.name)
			game.menu.show()
			var windup: float = boss.windup
			bosses.tick(3)
			check(boss.windup==windup and game.health==100,"modal pause "+s.name)
			game.menu.hide()
			bosses.tick(float(boss.windup)-.02)
			check(game.EnemyFeedback.boss_frame(boss,0)==first+4,"fully charged pose "+s.name)
			var charge: Transform2D = game.EnemyFeedback.boss_pose(boss, first+4, 0, false)
			var mirror: Transform2D = game.EnemyFeedback.boss_pose(boss, first+4, 0, true)
			check(charge.origin == mirror.origin and charge.x == -mirror.x and charge.y.x == -mirror.y.x, "mirror stays on foot " + s.name)
			if id in ["H04", "H05", "H07"]:
				check(charge.origin.y < -10 and charge.origin.x == 0, "vertical lift on charge " + s.name)
			else:
				check(charge.origin == Vector2.ZERO and charge.y.y < game.EnemyFeedback.BOSS_SCALE, "charge bends over planted feet " + s.name)
			boss.flash = game.EnemyFeedback.HIT_FLASH
			boss.hit_direction = Vector2.RIGHT
			var struck: Transform2D = game.EnemyFeedback.boss_pose(boss, first+4, 0, false)
			check(struck.origin == charge.origin and struck.y.x < charge.y.x, "recoil shifts upper body, not the foot " + s.name)
			check(game.EnemyFeedback.boss_frame(boss,0) == first+4, "hit does not hide a charged skill " + s.name)
			boss.flash = 0.0
			await capture(id+"_"+str(index)+"_warning")
			if DisplayServer.get_name() != "headless": await check_area(boss,s)
			bosses.tick(float(boss.windup)+.01)
			check(game.EnemyFeedback.boss_frame(boss,0)==first+5,"release with damage check "+s.name)
			var release: Transform2D = game.EnemyFeedback.boss_pose(boss, first+5, 0, false)
			check(charge.y.x * release.y.x < 0, "anticipation reverses into release " + s.name)
			check(game.health==100 and boss.skill_index==index and boss.last_skill==index,"dodge and retain attack pose "+s.name)
			check(not bosses.casts.is_empty() and bosses.casts[-1].skill.fx==s.fx,"matching animated effect "+s.name)
			bosses.tick(.22)
			await capture(id+"_"+str(index)+"_impact")
			if DisplayServer.get_name() != "headless":
				check(bosses.area.visible and bosses.area.material.get_shader_parameter("released"), "impact replaces warning "+s.name)
			bosses.tick(.14)
			check(game.EnemyFeedback.boss_frame(boss,0)==first+10,"recover from released move "+s.name)
			var recovery: Transform2D = game.EnemyFeedback.boss_pose(boss, first+10, 0, false)
			check(absf(recovery.y.x) < absf(release.y.x) and recovery.origin.x == 0, "settling over the anchor " + s.name)
			bosses.casts.clear()
			boss.position = boss.home
			game.player_foot = hit_point
			bosses.begin_move(boss, index)
			bosses.tick(float(s.windup)+.01)
			check(game.health==100-int(s.damage),"single authored damage "+s.name)
			check(boss.cooldown==s.cooldown,"authored recovery "+s.name)
			var life: float = bosses.casts[-1].life
			game.journal.show()
			bosses.tick(1)
			check(bosses.casts[-1].life==life,"VFX freeze in journal "+s.name)
			game.journal.hide()
			bosses.tick(.8)
			check(bosses.casts.is_empty(),"effect expires without repeat damage "+s.name)
			bosses.begin_move(boss, index)
			game.hurt_timer = 1
			bosses.tick(float(s.windup)+.01)
			check(game.health==100-int(s.damage),"shared invulnerability "+s.name)
			bosses.casts.clear()
		check(bosses.summary(config.region).contains(Skills.MOVES[id][4].name),"map/journal lists five skills "+id)
	check(names.size()==40,"40 distinct opening-form move names")
	var tide: Dictionary = bosses.bosses.H07
	game.enter_region("wetland")
	game.boss_room.enter("H07")
	game._apply_enemy_damage(tide, tide.max_hp / 2)
	var final_moves := {0:"H07-tide", 1:"ultimate", 2:"H07-abyss", 4:"H07-mirror"}
	for index: int in final_moves:
		tide.position = tide.home
		tide.cooldown = 0.0
		game.player_foot = tide.position + Vector2(140, 0)
		if index == 1: bosses.tick(0.01)
		else: bosses.begin_move(tide, index)
		var skill := Skills.current(tide)
		check(skill.fx == final_moves[index], "final form move " + skill.name)
		bosses.tick(skill.windup - 0.2)
		check(Skills.hits(tide, game.player_foot), "final form danger " + skill.name)
		await capture("H07_final_%d" % index)
		if DisplayServer.get_name() != "headless": await check_area(tide, skill)
		game.hurt_timer = 0.0
		game.health = 100
		bosses.tick(0.21)
		check(game.health == 100 - skill.damage, "final form hit once " + skill.name)
		bosses.tick(0.8)
	# Switching maps cancels all visuals and pending casts; death cancels its own casts.
	game.enter_region("grove")
	game.boss_room.enter("H02")
	var target: Dictionary = bosses.bosses.H02
	target.skill_index = 0
	target.cooldown = 0.0
	game.player_foot = target.position+Vector2.RIGHT*65
	bosses.tick(.01)
	game.enter_region("post")
	check(target.windup==0 and bosses.casts.is_empty(),"travel cancels warnings and particles")
	game.enter_region("grove")
	game.boss_room.enter("H02")
	target.cooldown = 0.0
	game.player_foot = target.position+Vector2.RIGHT*65
	bosses.tick(.01)
	bosses.tick(2)
	target.hp = 0
	bosses.collect_defeated()
	check(target.windup==0 and bosses.casts.is_empty(),"death cancels remaining cast effects")
	# Mutated chest variants inherit all five moves and the existing 60% damage scale.
	var chests = game.get_node("Chests")
	for id: String in Skills.MOVES:
		var config: Dictionary = Catalog.DEFINITIONS[id]
		# Exercise all eight guard silhouettes in a battle-capable area, including
		# the two original archetypes whose resident gates are now in safe towns.
		var town: bool = config.region in game.Maps.TOWNS
		game.enter_region("kilnwood" if town else config.region)
		chests._add_chest(game.region,true)
		var chest: Dictionary = chests.regions[game.region][-1]
		if town: chest.position = Vector2(1680, 1650)
		elif id == "H07": chest.position = game.Maps.site_position("wetland", 2)
		else: chest.position = bosses.bosses[id].home
		game.player_foot = chest.position
		chests.interact(chest)
		check(chest.state == "guarding" and (town or chest.boss.id == id), "guard encounter " + id)
		var guard: Dictionary = chest.boss
		if town:
			guard.art = id
			guard.id = id
		guard.position = chest.position
		guard.home = chest.position
		var direction := Vector2.RIGHT
		for index in range(Skills.MOVES[id].size()):
			guard.skill_index = index
			guard.cooldown = 0.0
			guard.windup = 0.0
			game.health = 100
			game.hurt_timer = 0
			var s: Dictionary = Skills.current(guard)
			game.player_foot = guard.position+direction*(150 if s.shape=="ring" else 65)
			chests._tick_boss(chest,.01)
			check(guard.windup==s.windup,"chest warning "+s.name)
			chests._tick_boss(chest,float(s.windup)+.01)
			check(game.EnemyFeedback.boss_frame(guard,0)==21+index*12,"chest release pose "+s.name)
			check(game.health==100-ceili(float(s.damage)*.6),"chest scaled skill damage "+s.name)
			check(guard.skill_index==(index+1)%5 and guard.cast_fx.skill.fx==s.fx,"chest cycle and effect "+s.name)
			guard.cast_fx.life=VFX.LIFETIME-.22
			if index==2:
				await capture("chest_"+id)
				if DisplayServer.get_name() != "headless":
					check(chests.area.visible and chests.area.material.get_shader_parameter("released"),"chest impact "+id)
			chests._tick_boss(chest,.8)
			check(guard.cast_fx.is_empty(),"chest effect expires "+s.name)
		if id == "H01" and DisplayServer.get_name() != "headless":
			chest.warning = 0.0
			guard.skill_index = 1
			guard.cooldown = 0.0
			game.player_foot = guard.home + direction * 65
			chests.tick(.01)
			await capture("chest_warning")
			check(not bosses.area.visible and chests.area.visible, "outdoors only the chest guard projects a hazard")
			chests.tick(guard.windup)
			await capture("chest_release")
			check(chests.area.material.get_shader_parameter("released"), "outdoor chest warning becomes a strike")
			game.boss_room.enter(id)
			bosses.begin_move(bosses.bosses[id], 3)
			await capture("room_ring")
			check(bosses.area.visible and not chests.area.visible, "entering the room hides the chest strike, keeps the resident ring")
		game.enter_region("post")
		check(guard.windup==0 and guard.cast_fx.is_empty(),"chest travel cleanup "+id)
	if DisplayServer.get_name() != "headless":
		await frames()
		check(not bosses.area.visible and not chests.area.visible, "travel removes both floor layers")
	# Play consecutive full casts with the live selector.
	game.enter_region("causeway")
	game.boss_room.enter("H01")
	var fighter: Dictionary = bosses.bosses.H01
	for i in 10:
		fighter.cooldown = 0.0
		game.health = 100
		game.hurt_timer = 0
		var distance := 120 if i % 2 == 0 else 220
		game.player_foot = fighter.position + Vector2.RIGHT * distance
		bosses.tick(.01)
		var move := Skills.current(fighter)
		check(fighter.windup == move.windup and move.reach >= distance and fighter.skill_index != fighter.last_skill, "live selection in range without repetition " + move.name)
		bosses.tick(float(move.windup)+.01)
		check(fighter.last_skill == fighter.skill_index and bosses.casts.back().skill == move, "selected move resolves " + move.name)
	# All elemental guards emit the same element that actually dealt contact damage.
	game.enter_region("kilnwood")
	var weather = game.get_node("Weather")
	var enemy: Dictionary = game.states.kilnwood.enemies[0]
	for element: String in weather.Ecology.WEATHER:
		weather.climates.kilnwood = element
		weather.adapt_enemies("kilnwood")
		for other: Dictionary in game.states.kilnwood.enemies: other.position=game.player_foot+Vector2(900,0)
		enemy.position=game.player_foot
		enemy.behavior="melee"
		enemy.guard_phase="windup"
		enemy.guard_left=0.001
		enemy.guard_target=game.player_foot
		game.health=100
		game.hurt_timer=0
		game._process(.01)
		check(enemy.attack_weather==element and is_equal_approx(enemy.attack_fx, VFX.LIFETIME),"guard elemental effect starts at first frame "+element)
		check(game.health==100-int(weather.Ecology.WEATHER[element].damage),"guard charged damage preserved "+element)
		enemy.attack_fx=VFX.LIFETIME-.22
		weather.elapsed=.36
		await capture("guard_"+element)
		var elapsed: float = weather.elapsed
		game.menu.show()
		weather.tick(1)
		check(weather.elapsed==elapsed,"weather particles pause "+element)
		game.menu.hide()
	game.enter_region("grove")
	game.open_journal()
	game.book.select_page(3)
	for moves: Array in Skills.MOVES.values():
		for s: Dictionary in moves: check(game.journal_text.get_parsed_text().contains(s.name),"journal "+s.name)
	game.journal.hide()
	# Player swings and status auras must resolve to real atlas keys, not dead references.
	var keys := {}
	for entry: Dictionary in manifest.effects: keys[entry.key] = true
	for wid: String in ["w01","w02","w03","w05","w06"]:
		check(bool(keys.get("player-"+wid,false)),"player swing atlas "+wid)
	for aura: String in ["status-heal","status-burn","status-freeze"]+VFX.STATUS_BY_EFFECT.values():
		check(bool(keys.get(aura,false)),"status aura atlas "+aura)
	var unit := BattleUnit.new("hero","ally",0,0)
	check(VFX.status_for(unit)=="","no aura without an effect")
	unit.add_effect("stun",2)
	check(VFX.status_for(unit)=="status-stun","stun resolves to an aura")
	unit.add_effect("damage_up",2)
	check(VFX.status_for(unit).begins_with("status-"),"stacked effects still resolve")
	game.enter_region("causeway")
	game.states.causeway.enemies.clear()
	game.facing = Vector2.RIGHT
	game.cooldowns["j"] = 0.0
	check(game.attack("j") and game.effects[-1].fx == "attack-slash", "unarmed J plays the basic slash")
	game.effects[-1].life = VFX.LIFETIME - 0.11
	await capture("player_slash")
	check(not game.attack("j") and game.slash_step == 0, "rejected J leaves the visual sequence in place")
	game._process(0.34)
	check(game.attack("j") and game.effects[-1].fx == "attack-slash-rise", "second J reads as a rising slash")
	game.effects[-1].life = VFX.LIFETIME - 0.11
	await capture("player_slash_rise")
	game._process(0.34)
	check(game.attack("j") and game.effects[-1].fx == "attack-slash-cross", "third J plays the crossing slash")
	game.effects[-1].life = VFX.LIFETIME - 0.17
	await capture("player_slash_cross")
	game.menu.show()
	var chain_time: float = game.slash_chain_left
	game._process(1.0)
	check(game.slash_chain_left == chain_time, "menu pauses the slash sequence")
	game.menu.hide()
	game._process(0.91)
	check(game.attack("j") and game.effects[-1].fx == "attack-slash", "after a pause in swings J starts from the basic slash")
	game.enter_region("causeway")
	check(game.slash_chain_left == 0.0, "travel clears the slash sequence")
	game.cooldowns["k"] = 0.0
	check(game.attack("k") and game.effects[-1].fx == "attack-cast" and game.projectiles.size() == 1 and game.projectiles[0].fx == "attack-bolt", "basic K uses its own cast and projectile")
	for shot: Dictionary in game.projectiles:
		shot.position += shot.velocity * 0.14
		shot.life -= 0.14
	game.effects[-1].life = VFX.LIFETIME - 0.11
	await capture("player_bolt")
	game.effects.clear()
	game.inventory["w03-prism-saber"] = 1
	check(game.equipment.equip_item("w03-prism-saber"),"weapon equips from inventory")
	game.cooldowns["j"] = 0.0
	game.health = 100
	game.hurt_timer = 0.0
	check(game.attack("j"),"melee attack fires")
	check(game.effects.size() == 1 and game.effects[0].fx == "player-w03", "J plays the equipped weapon")
	check(VFX.texture("player-w03")!=null,"swing atlas loads")
	game.effects[0].life = VFX.LIFETIME - 0.17
	await capture("player_w03")
	game.effects.clear()
	game.cooldowns["k"] = 0.0
	check(game.attack("k") and game.effects[-1].fx == "attack-cast-prism" and game.projectiles.size() == 3, "prism K plays its own cast and fires three bolts")
	for shot: Dictionary in game.projectiles:
		check(shot.fx == "attack-bolt-prism", "each prism bolt carries the disc atlas")
	game.effects[0].life = VFX.LIFETIME - 0.09
	for shot: Dictionary in game.projectiles:
		shot.position += shot.velocity * 0.24
		shot.life -= 0.24
	await capture("player_cast")
	game.effects.clear()
	game.projectiles.clear()
	game.cooldowns["l"] = 0.0
	check(game.attack("l") and game.effects[-1].fx == "attack-quake", "L plays its own shockwave")
	game.effects[0].life = VFX.LIFETIME - 0.09
	await capture("player_quake")
	game.effects[0].life = VFX.LIFETIME - 0.26
	await capture("player_quake_wave")
	game.effects.clear()
	game.hurt_timer = 0.0
	game.enemy_feedback.tick(0.4)
	game.take_enemy_hit(11, "", Vector2.UP)
	check(game.health == 89 and game.player_hit_left == game.PLAYER_HIT_DURATION and is_equal_approx(game.player_hit_angle, Vector2.UP.angle()), "actual player damage starts directional impact")
	check(game.enemy_feedback.impulse.y < 0.0 and game.enemy_feedback.hitstop > 0.0, "actual player damage kicks in attack direction")
	await capture("player_hit")
	game.menu.show()
	game._process(0.3)
	check(game.player_hit_left == game.PLAYER_HIT_DURATION, "player impact pauses with menu")
	game.menu.hide()
	game._process(0.30)
	check(game.player_hit_left == 0.0 and game.model.modulate == Color.WHITE, "player impact expires during invulnerability")
	check(game.take_enemy_hit(11) == 0 and game.player_hit_left == 0.0, "invulnerability suppresses player impact")
	game.hurt_timer = 0.0
	game.take_enemy_hit(11)
	game.enter_region("snowridge")
	check(game.player_hit_left == 0.0 and game.model.modulate == Color.WHITE, "travel clears the hit animation and tint")
	for item: String in Loot.SETS["s3"]:
		game.inventory[item] = 1
		game.equipment.equip_item(item)
	game.equipment.effects.shield_points = 18
	await capture("status_shield")
	game.hurt_timer = 0.0
	check(game.take_enemy_hit(7) == 0 and game.player_hit_left == 0.0, "full shield absorption suppresses player impact")
	check(game.enemy_feedback.kick_left == 0.0, "full shield absorption suppresses camera shake")
	game.equipment.effects.shield_points = 0
	game.equipment.effects.heal_glow = 0.5
	game.equipment.effects.elapsed = 0.36
	await capture("status_heal")
	game.equipment.effects.heal_glow = 0.0
	await check_contact()
	check(FileAccess.get_file_as_string(data.SAVE_PATH)==saved,"existing isolated save unchanged")
	game.queue_free()
	await create_timer(.5).timeout
	print("VFX_RESULT: %d checks, %d failures" % [checks,failures])
	quit(0 if failures==0 else 1)
