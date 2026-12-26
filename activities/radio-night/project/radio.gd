extends Node2D
## Standalone interaction slice. Temporary procedural drawings are not final art.
const WALK_MIN := 110.0
const WALK_MAX := 1060.0
const LIP := 646.0 # Player, rain, roof drips and sound share this edge.
const DRIP_OUTLET := Vector2(LIP-11.0,373.0)
const DRIP_SPEED := 430.0
const SWITCH_X := 838.0
const SWITCH_REST := Vector2(874,441)
const SWITCH_STEP_SPEED := 72.0
const REACH_DURATION := 0.64
const REACH_CONTACT := 0.29
const REACH_RELEASE := 0.47
const LEVER_TRAVEL := 0.16
const FLOOR_Y := 520.0
const BULB := Vector2(793,376)
const RIGHT_POST_X := 1130.0
const POST_FOOT := Rect2(-3,517,25,11)
const Response := preload("res://rain_response.gd")
@export var response: Response = preload("res://rain-night.tres")
const LocalLight := preload("res://local_light.gd")
@export var light_profile: LocalLight = preload("res://lantern-soft.tres")
var spatial_grade := true
var quiet_guide := true
var soft_cast_entry := true
var grounded_rail := true
var rain_layering := true
var runoff_lensing := true
var stride_posture := true
var pull_posture := true
var pull_load := 0.0
const OUTSIDE := "res://audio/open-rain.wav"
const INSIDE := "res://audio/canopy.wav"
const SPEED := 192.0
# The source walk is 24 fps, with four contacts per 24-frame sheet.
# Keep the inspector at a brisk walk rather than time-compressing a short step.
const MAX_BAKED_STEPS_PER_SECOND := 3.6
const BRAKE := 2700.0
const SIM_STEP := 1.0/60.0
const TURN_DURATION := 0.13
var turn_clock := -1.0
var turn_target := 1.0
var turn_width := 1.0
var authored_front_pivot := false
var authored_short_start := false
var authored_early_settle := false
var authored_release := false
var release_shift := Vector2.ZERO
var early_settle_active := false
var visible_landing_load := true
var landing_load_clock := -1.0
var landing_load_facing := 1.0
var landing_recover := Vector2.ZERO
var sim_remainder := 0.0
var preview_axis := 0.0 # Used only by the isolated project-only recording driver.
var review_note := ""
var review_capture := false
var capture_player_guide := false
var x := 224.0
var face := 1.0
var rain_goal := 1.0
var rain := 1.0
var film := 0.32
var pool := 0.0
var roof_mix := 0.0
var shutter := 0.0
var is_open := false
var active_lights := true
var trail := 0.0
var time := 0.0
var step_phase := 0.0
var drop_bank := 0.0
var edge_bank := 0.0
var gutter_water := 0.42
var roof_response := true
var roof_wetness := 0.28
var roof_drops: Array[Vector3] = [] # landing x, y, remaining height
var roof_splashes: Array[Vector3] = [] # landing x, y, age
var gutter_random := RandomNumberGenerator.new()
class WetFootfall:
	var at: Vector2
	var age := 0.0
	var depth: float
	var direction: float

	func _init(point: Vector2, water: float, facing: float) -> void:
		at=point
		depth=water
		direction=facing

var footfalls: Array[WetFootfall] = []
var review_wet_steps := 0
var splashes: Array[Vector4] = [] # x, y, age, variation
var drops: Array[Vector4] = [] # x, landing y, remaining height, fall speed
var random := RandomNumberGenerator.new()
var outdoor: AudioStreamPlayer
var indoor: AudioStreamPlayer
var contacts: Array[AudioStreamPlayer2D] = []
var gutter_cue: AudioStreamPlayer2D
var gutter_contact_count := 0
var grounded_contact_count := 0
var hint: Label
var state: Label
var patrol_line: Label
var patrol_panels: Array[ColorRect] = []
var checked_shutter := false
var crossed_back := false
var sampled_puddle := false
var stopped_outside := false
var patrol_done := false
# Fixed-camera source plates: straight-alpha, unlit and full viewport, with
# no lamp/lever hardware painted in. Bind both together in the station scene.
@export var station_back_plate: Texture2D
@export var station_near_plate: Texture2D
# Optional full-viewport linear masks for the plate pair. R: direct, G: bounce;
# both attenuated by alpha (transparent texels receive no lamp contribution).
@export var station_back_lamp_mask: Texture2D
@export var station_near_lamp_mask: Texture2D
# Opaque fixed-camera crops of TERRACE. Relief R: recess to face;
# G: low to high wet sheen. No prepainted wetness, highlights or shadows.
@export var terrace_albedo: Texture2D
@export var terrace_relief: Texture2D
var use_station_plates := false
var background: Texture2D
const ActorAtlas := preload("res://actor_atlas.gd")
# Optional project-local packaged bake. Empty preserves the original actor.
@export_file("*.json") var actor_atlas_path := ""
var baked_actor: ActorAtlas
var baked_pose := {}
var weight_shift := Vector2.ZERO
var weight_velocity := Vector2.ZERO
var knee_settle := 0.0
var baked_clip := "idle"
var baked_facing := 1.0
var inspector: Texture2D
var walk_atlas: Texture2D
var walk_transition_atlas: Texture2D
var switch_body: Texture2D
var switch_arm: Texture2D
var reach_clock := -1.0
var reach_target := false
var reach_request := false
var reach_aligning := false
var velocity_x := 0.0
var travel_pixels := 0.0
const WALK_STANCE_TRAVEL := 42.0
var gait_step := WALK_STANCE_TRAVEL
var gait_lead := WALK_STANCE_TRAVEL*0.5
var gait_cycle := 2.0*WALK_STANCE_TRAVEL
const WALK_CELL := Rect2(0,0,380,720)
const TERRACE := Rect2(0,465,1152,183)
const DRAIN_SIZE := Vector2i(384,61)
var drainage := Image.new()
var drainage_peak := 0.0
var stone: ShaderMaterial
var wall_layer: Node2D
var finish: ShaderMaterial
var near_finish: ShaderMaterial
var effects_layer: Node2D
var near_rain_layer: Node2D
var cast_layer: Node2D
var cast_material: ShaderMaterial
var actor_layer: Node2D
var near_eave_layer: Node2D
var actor_material: ShaderMaterial
var coat_damp := 0.0

func _ready() -> void:
	if self==get_tree().current_scene: get_tree().auto_accept_quit = false
	var plate_size := Vector2(1152,648)
	use_station_plates=station_back_plate!=null and station_near_plate!=null and station_back_plate.get_size()==plate_size and station_near_plate.get_size()==plate_size
	if not use_station_plates and (station_back_plate!=null or station_near_plate!=null):
		push_warning("Rain Station needs both full-size unlit plates; using the existing scenery")
	random.seed = 73654
	gutter_random.seed = 10647
	outdoor = _track(OUTSIDE)
	indoor = _track(INSIDE)
	for file: String in ["lever.wav","boot-stone.wav","boot-water.wav"]:
		var cue := AudioStreamPlayer2D.new()
		# Fixed-camera sound placement, with no level drop as the player crosses.
		cue.attenuation=0.0
		cue.max_distance=2048.0
		cue.panning_strength=0.52
		var source := "res://audio/"+file
		if ResourceLoader.exists(source): cue.stream = load(source) as AudioStream
		add_child(cue)
		contacts.append(cue)
	var drip_asset := "res://audio/gutter-drip.wav"
	if ResourceLoader.exists(drip_asset):
		gutter_cue = AudioStreamPlayer2D.new()
		gutter_cue.stream = load(drip_asset) as AudioStream
		gutter_cue.attenuation = 0.0
		gutter_cue.max_distance = 2048.0
		gutter_cue.panning_strength = 0.52
		gutter_cue.max_polyphony = 2
		add_child(gutter_cue)
	if not actor_atlas_path.is_empty():
		var candidate := ActorAtlas.new()
		if actor_atlas_path.begins_with("res://") and actor_atlas_path.simplify_path()==actor_atlas_path and candidate.load_atlas(actor_atlas_path) and _atlas_matches_station(candidate):
			baked_actor=candidate
			authored_front_pivot=FileAccess.get_sha256(actor_atlas_path.get_base_dir().path_join("turn-00.png"))=="5ff2426720bd5ad0425f655a2176fd1747bf46e2e92e6dbfc6bdc6e50945b196"
			var stride := candidate.walk_stride()
			if stride.x>0.0:
				gait_step=stride.x
				gait_lead=stride.y
				gait_cycle=stride.z
				# This bake's start clip covers 22.4 px. The runtime enters
				# the walk after barely 6 px, so only use its approach poses.
				var atlas_dir := actor_atlas_path.get_base_dir()
				authored_short_start=candidate.sheet.start.size()==8 and candidate.sheet.walk.size()==24 and FileAccess.get_sha256(atlas_dir.path_join("start-00.png"))=="3ba088c05b1b0843a3ed9653fa14f3c8bf2bc22924f517d3fe00ab68199a86ea" and FileAccess.get_sha256(atlas_dir.path_join("walk-00.png"))=="baf92c2582cf749e7fff8b8acb9eb64fd5d8272bd9f5998df6e43454ac0cc943"
				authored_early_settle=authored_short_start and candidate.sheet.idle.size()==6 and FileAccess.get_sha256(atlas_dir.path_join("idle-00.png"))=="df48a5645af7d685dcf33deadd7e49af7d59685f0e766966143c88e618c96885"
			authored_release=candidate.reach_first==5 and candidate.reach_last==11 and FileAccess.get_sha256(actor_atlas_path.get_base_dir().path_join("reach-00.png"))=="d9aa19fab121ea1b9a0a5b5c7d612ca9fdbf49dacd29915b1a449ed1377b7bd5"
			_update_baked_pose()
		else:
			push_warning("Actor atlas rejected; keeping the cutout and its shadow")
	if ResourceLoader.exists("res://art/mountains.png"): background = load("res://art/mountains.png") as Texture2D
	if ResourceLoader.exists("res://art/inspector.png"): inspector = load("res://art/inspector.png") as Texture2D
	if ResourceLoader.exists("res://art/walk.png"): walk_atlas = load("res://art/walk.png") as Texture2D
	if ResourceLoader.exists("res://art/walk-transition.png"):
		var transition := load("res://art/walk-transition.png") as Texture2D
		if transition != null and transition.get_size()==Vector2(1520,1440): walk_transition_atlas=transition
	if ResourceLoader.exists("res://art/switch-body.png"): switch_body = load("res://art/switch-body.png") as Texture2D
	if ResourceLoader.exists("res://art/switch-arm.png"): switch_arm = load("res://art/switch-arm.png") as Texture2D
	var floor_node := ColorRect.new()
	floor_node.position = TERRACE.position
	floor_node.size = TERRACE.size
	floor_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stone = ShaderMaterial.new()
	stone.shader = preload("stone_air.gdshader")
	stone.set_shader_parameter("lamp_center",BULB)
	var post_center := POST_FOOT.get_center()
	var feet := Vector4(LIP+post_center.x,RIGHT_POST_X+post_center.x,POST_FOOT.end.y,POST_FOOT.size.x*0.5)
	var source_projection := Vector2(BULB.x,TERRACE.position.y+6.0)
	stone.set_shader_parameter("post_feet",feet)
	stone.set_shader_parameter("lamp_floor",source_projection)
	stone.set_shader_parameter("spatial_grade",spatial_grade)
	light_profile.bind_shape(stone)
	_make_drainage()
	stone.set_shader_parameter("drainage_map",ImageTexture.create_from_image(drainage))
	if terrace_albedo!=null and terrace_relief!=null and terrace_albedo.get_size()==TERRACE.size and terrace_relief.get_size()==TERRACE.size:
		stone.set_shader_parameter("terrace_albedo",terrace_albedo)
		stone.set_shader_parameter("terrace_relief",terrace_relief)
		stone.set_shader_parameter("has_terrace_plate",true)
	elif terrace_albedo!=null or terrace_relief!=null:
		push_warning("Rain Station needs matching 1152x183 albedo and relief plates; using the existing terrace")
	if background != null:
		stone.set_shader_parameter("mountain_plate",background)
		stone.set_shader_parameter("has_mountain",true)
	floor_node.material = stone
	add_child(floor_node)
	cast_layer = Node2D.new()
	cast_material = ShaderMaterial.new()
	cast_material.shader = preload("actor_cast.gdshader")
	cast_material.set_shader_parameter("bulb",BULB)
	cast_material.set_shader_parameter("floor_top",TERRACE.position.y)
	cast_material.set_shader_parameter("lamp_floor",source_projection)
	cast_material.set_shader_parameter("post_feet",feet)
	cast_material.set_shader_parameter("spatial_grade",spatial_grade)
	light_profile.bind_shape(cast_material)
	cast_layer.material=cast_material
	cast_layer.draw.connect(_draw_ground_cast)
	add_child(cast_layer)
	wall_layer = Node2D.new()
	finish = ShaderMaterial.new()
	finish.shader = preload("station_finish.gdshader")
	finish.set_shader_parameter("bulb",BULB)
	finish.set_shader_parameter("spatial_grade",spatial_grade)
	light_profile.bind_shape(finish)
	wall_layer.material = finish
	wall_layer.draw.connect(_draw_station)
	add_child(wall_layer)
	effects_layer = Node2D.new()
	effects_layer.draw.connect(_draw_foreground)
	add_child(effects_layer)
	actor_layer = Node2D.new()
	if inspector != null or baked_actor != null:
		actor_material = ShaderMaterial.new()
		actor_material.shader = preload("inspector_light.gdshader")
		actor_material.set_shader_parameter("bulb",BULB)
		actor_material.set_shader_parameter("spatial_grade",spatial_grade)
		actor_material.set_shader_parameter("near_post",Vector4(feet.x,369.0,feet.z,feet.w))
		light_profile.bind_shape(actor_material)
		actor_layer.material = actor_material
	actor_layer.draw.connect(_draw_walker.bind(actor_layer))
	actor_layer.position = Vector2(x,FLOOR_Y)
	actor_layer.scale.x = face
	add_child(actor_layer)
	# Rain landing toward the camera passes in front of the player, not through
	# the back of the coat. Near timber still draws after both rain passes.
	near_rain_layer = Node2D.new()
	near_rain_layer.draw.connect(_draw_streaks.bind(near_rain_layer,true))
	add_child(near_rain_layer)
	# Near timber is in front of the walking plane, unlike the wall and far brace.
	# Share the legacy finish unless both matching relight masks are present.
	near_finish = finish
	if station_back_lamp_mask!=null or station_near_lamp_mask!=null:
		if use_station_plates and station_back_lamp_mask!=null and station_near_lamp_mask!=null and station_back_lamp_mask.get_size()==plate_size and station_near_lamp_mask.get_size()==plate_size:
			near_finish = finish.duplicate() as ShaderMaterial
			finish.set_shader_parameter("has_lamp_mask",true)
			finish.set_shader_parameter("lamp_mask",station_back_lamp_mask)
			near_finish.set_shader_parameter("has_lamp_mask",true)
			near_finish.set_shader_parameter("lamp_mask",station_near_lamp_mask)
		else:
			push_warning("Rain Station needs both matching plate masks; using unmasked light response")
	near_eave_layer = Node2D.new()
	near_eave_layer.material = near_finish
	near_eave_layer.draw.connect(_draw_near_eave)
	add_child(near_eave_layer)
	var hud := CanvasLayer.new()
	add_child(hud)
	hint = _label(hud, Vector2(28,601), 19, Color("e5e8e7"))
	state = _label(hud, Vector2(28,25), 22, Color("eedcc2"))
	if not review_capture or capture_player_guide:
		for area: Rect2 in [Rect2(16,12,468,87),Rect2(16,587,548,48)]:
			var panel := ColorRect.new()
			panel.position=area.position
			panel.size=area.size
			panel.color=Color(0.039,0.069,0.090,0.93)
			if quiet_guide:
				panel.color.a=0.73
				if patrol_panels.is_empty(): panel.size=Vector2(450,80)
				else: panel.size.x=560.0
			panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
			hud.add_child(panel)
			hud.move_child(panel,0)
			patrol_panels.append(panel)
		patrol_line = _label(hud,Vector2(28,61),19,Color("dce7e3"))
		if quiet_guide:
			state.add_theme_font_size_override("font_size",17)
			state.add_theme_color_override("font_color",Color("afc3c7"))
			patrol_line.position.y=55.0
			patrol_line.add_theme_font_size_override("font_size",21)
			for label: Label in [state,hint,patrol_line]:
				label.add_theme_color_override("font_shadow_color",Color(0.0,0.0,0.0,0.58))
				label.add_theme_constant_override("shadow_offset_y",1)
		if self==get_tree().current_scene and get_tree().root.has_meta("rain_station_replay_guide"):
			_set_guide_visible(bool(get_tree().root.get_meta("rain_station_replay_guide")))
			get_tree().root.remove_meta("rain_station_replay_guide")

func has_relit_station_plates() -> bool:
	return use_station_plates and near_finish!=null and near_finish!=finish

func _label(hud: CanvasLayer, pos: Vector2, size: int, tint: Color) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", tint)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(label)
	return label

func _track(path: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var stream := load(path) as AudioStreamWAV if ResourceLoader.exists(path) else null
	if stream != null:
		stream = stream.duplicate() as AudioStreamWAV
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = roundi(stream.get_length()*stream.mix_rate)
		p.stream = stream
	p.volume_db = -80.0
	add_child(p)
	return p

var closing := false
var restarting := false

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and self==get_tree().current_scene:
		close_station()

func close_station() -> void:
	if closing: return
	closing=true
	set_process(false)
	stop_station_audio()
	# The mixer must drain before SceneTree destroys its streaming playbacks.
	await get_tree().create_timer(0.16).timeout
	get_tree().quit()

func restart_patrol() -> void:
	if restarting or closing or self!=get_tree().current_scene: return
	restarting=true
	set_process(false)
	stop_station_audio()
	await get_tree().create_timer(0.16).timeout
	if closing: return
	# Reinstantiate the original authored state, including the deterministic rain
	# seed, without writing a save or carrying over the previous attempt's state.
	var root := get_tree().root
	if patrol_line!=null: root.set_meta("rain_station_replay_guide",state.visible)
	var result := get_tree().reload_current_scene()
	if result!=OK:
		if root.has_meta("rain_station_replay_guide"): root.remove_meta("rain_station_replay_guide")
		restarting=false
		set_process(true)
		push_error("Could not restart rain station: %s" % error_string(result))

func stop_station_audio() -> void:
	for player in [outdoor,indoor,gutter_cue]+contacts:
		if is_instance_valid(player): player.stop()

func at_switch() -> bool:
	return absf(x-SWITCH_X) <= 21.0

func lever_tip(openness: float) -> Vector2:
	return SWITCH_REST + Vector2(0,openness*9.0)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	command(event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode)

func command(key: Key) -> void:
	if restarting or closing: return
	match key:
		KEY_R:
			if patrol_done: restart_patrol()
		KEY_E:
			if at_switch() and reach_clock < 0.0:
				reach_request = true
		KEY_T:
			# The completed patrol is a dry end state. R starts another cycle.
			if patrol_done: return
			rain_goal = 0.0 if rain_goal > 0.0 else 1.0
			stopped_outside = rain_goal==0.0 and sampled_puddle and x<LIP-28.0 and has_standing_water()
		KEY_L: active_lights = not active_lights
		KEY_H:
			if patrol_line!=null: _set_guide_visible(not state.visible)

func _set_guide_visible(show_hud: bool) -> void:
	state.visible=show_hud
	hint.visible=show_hud
	patrol_line.visible=show_hud
	for panel: ColorRect in patrol_panels: panel.visible=show_hud

func has_standing_water() -> bool:
	return film>0.0 and drainage_peak>1.08-0.58*pool

func _patrol_hud() -> void:
	state.text = "RAIN STATION  /  %s" % ("UNDER EAVES" if x>=LIP else "TERRACE")
	if patrol_done: patrol_line.text = "Patrol complete · Terrace dry   /   R  Replay"
	# Contact changes the shutter and sound immediately. The next walking
	# instruction must wait for the remaining travel and release animation.
	elif reach_clock>=0.0 or reach_request or not checked_shutter:
		var step := "1 / 3   " if not crossed_back else ""
		if reach_clock>=0.0:
			patrol_line.text = step+"Pulling the shutter lever"
		elif reach_request:
			patrol_line.text = step+("Stepping into reach" if x!=SWITCH_X else "Hold still to pull the lever")
		elif at_switch():
			patrol_line.text = "1 / 3   Press E to pull the lever" if velocity_x==0.0 and turn_clock<0.0 else "1 / 3   Release movement, then E to pull"
		else:
			patrol_line.text = "1 / 3   Walk %s to the shutter lever" % ("right" if x<SWITCH_X else "left")
	elif not crossed_back:
		patrol_line.text = "2 / 3   Press T to bring back rain" if rain_goal==0.0 else "2 / 3   Return left past the eaves"
	elif not stopped_outside:
		if rain_goal==0.0: patrol_line.text = "3 / 3   Press T to bring back rain"
		elif x>=LIP-28.0: patrol_line.text = "3 / 3   Return to the open terrace"
		elif not has_standing_water(): patrol_line.text = "3 / 3   Wait for puddles to form"
		elif not sampled_puddle: patrol_line.text = "3 / 3   Step through the terrace puddle"
		else: patrol_line.text = "3 / 3   Press T to stop the rain"
	elif rain>0.001: patrol_line.text = "3 / 3   Rain easing"
	# Bilinear interpolation cannot exceed the largest actual texel. Once the
	# shader's lower edge is above it, only the wet film is left in the picture.
	elif has_standing_water():
		patrol_line.text = "3 / 3   Rain stopped · Puddles draining"
	elif film==0.0 and pool==0.0 and x>=LIP-28.0:
		patrol_line.text = "3 / 3   Return to the dry terrace"
	else: patrol_line.text = "3 / 3   Puddles gone · Stone still drying"
	var weather_key := "" if patrol_done else "T   Rain     "
	var pull_available := at_switch() and velocity_x==0.0 and turn_clock<0.0 and reach_clock<0.0 and not reach_request
	hint.text = "A / D   Walk     %s%sL   Lamp     H   Hide guide" % [("E   Pull     " if pull_available else ""),weather_key]


func _process(dt: float) -> void:
	var axis := float(Input.is_physical_key_pressed(KEY_D) or Input.is_action_pressed("ui_right")) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"))
	_tick_scene(dt,preview_axis if preview_axis != 0.0 else axis)
	if patrol_line != null: _patrol_hud()
	else:
		state.text = "RAIN STATION   /   %s" % ("UNDER THE EAVES" if x>=LIP else "EXPOSED TERRACE")
		hint.text = "A / D   Walk     %s   T   Rain on / off     L   Lamp on / off" % ("E   Move the shutter   " if at_switch() else "")
		if review_note != "": hint.text = review_note
	stone.set_shader_parameter("film",film)
	stone.set_shader_parameter("pool",pool)
	stone.set_shader_parameter("precipitation",rain)
	stone.set_shader_parameter("sim_seconds",time)
	stone.set_shader_parameter("aperture",shutter)
	stone.set_shader_parameter("lamp",1.0 if active_lights else 0.0)
	finish.set_shader_parameter("shutter",shutter)
	finish.set_shader_parameter("roof_wetness",roof_wetness if roof_response else 0.0)
	finish.set_shader_parameter("lamp",1.0 if active_lights else 0.0)
	if near_finish!=finish:
		near_finish.set_shader_parameter("shutter",shutter)
		near_finish.set_shader_parameter("lamp",1.0 if active_lights else 0.0)
	wall_layer.queue_redraw()
	var viewed_weight := weight_shift+_landing_load_shape()
	if actor_material != null:
		actor_material.set_shader_parameter("shutter",shutter)
		actor_material.set_shader_parameter("lamp",1.0 if active_lights else 0.0)
		actor_material.set_shader_parameter("damp",coat_damp)
		actor_material.set_shader_parameter("actor_x",x)
		actor_material.set_shader_parameter("release_shift",release_shift)
		actor_material.set_shader_parameter("weight_shift",viewed_weight)
		actor_material.set_shader_parameter("knee_settle",knee_settle)
		actor_material.set_shader_parameter("pull_load",pull_load)
	cast_material.set_shader_parameter("shutter",shutter)
	cast_material.set_shader_parameter("lamp",1.0 if active_lights else 0.0)
	cast_material.set_shader_parameter("weight_shift",viewed_weight*Vector2(_actor_scale_x(),1.0))
	cast_material.set_shader_parameter("knee_settle",knee_settle*_actor_scale_x())
	cast_material.set_shader_parameter("pull_load",pull_load)
	cast_material.set_shader_parameter("release_shift",release_shift)
	cast_layer.queue_redraw()
	effects_layer.queue_redraw()
	near_rain_layer.queue_redraw()
	actor_layer.position = Vector2(x,FLOOR_Y)
	actor_layer.scale.x = _actor_scale_x()
	actor_layer.queue_redraw()

func _tick_scene(dt: float, axis: float) -> void:
	# The same 60 Hz movement/footfall/weather clock runs in play and 30 fps Movie Maker.
	# A long stall may slow simulation; it cannot teleport a foot across several poses.
	sim_remainder += clampf(dt,0.0,0.10)
	while sim_remainder+0.00000001>=SIM_STEP:
		sim_remainder=maxf(0.0,sim_remainder-SIM_STEP)
		advance(SIM_STEP,axis)

func advance(dt: float, axis: float) -> void:
	time += dt
	if reach_request:
		if axis!=0.0 or not at_switch(): reach_request=false
		elif velocity_x==0.0: reach_aligning=true
	if not reach_request: reach_aligning=false
	if reach_request:
		if x==SWITCH_X and velocity_x==0.0 and turn_clock<0.0 and face==1.0:
			reach_request=false
			reach_aligning=false
			reach_clock=0.0
			reach_target=not is_open
	# A sub-pixel overshoot after braking is a stance adjustment, not a
	# step that needs a 180° turn in each direction. Larger overshoots still
	# use the actual walk/pivot. Keep the measured grip origin exact.
	var trim_reach := reach_aligning and face==1.0 and turn_clock<0.0 and velocity_x==0.0 and x>SWITCH_X and x-SWITCH_X<=0.70
	if reach_clock >= 0.0:
		reach_clock += dt
		velocity_x = 0.0
		if reach_clock >= REACH_CONTACT and is_open != reach_target:
			is_open = reach_target
			checked_shutter = true
			_play_contact(0,"lever",lever_tip(shutter).x,1.0)
		if reach_clock >= REACH_DURATION: reach_clock = -1.0
	else:
		# Brake before pivoting. A direction reversal never moves a mirrored stride
		# backwards across the floor. An E request walks to the authored
		# standing point before the final right-facing pivot and grip.
		var aligning := reach_aligning and x!=SWITCH_X
		var move_axis := signf(SWITCH_X-x) if aligning else axis
		var wanted := 1.0 if trim_reach or (reach_aligning and not aligning) else signf(move_axis)
		if trim_reach: move_axis=0.0
		if turn_clock>=0.0:
			# Before the planted frame commits to the new facing, a short tap
			# can release back into the original silhouette. After the commit,
			# finish settling to avoid flipping twice for a late release.
			var unwind := face!=turn_target and wanted!=turn_target
			turn_clock=clampf(turn_clock+(-dt if unwind else dt),0.0,TURN_DURATION)
			var during := turn_clock/TURN_DURATION
			if during>=0.5: face=turn_target
			turn_width=1.0-0.33*sin(PI*during)
			if turn_clock>=TURN_DURATION or (unwind and turn_clock==0.0):
				turn_width=1.0
				turn_clock=-1.0
		elif wanted!=0.0 and wanted!=face:
			velocity_x=move_toward(velocity_x,0.0,BRAKE*dt)
			if velocity_x==0.0:
				turn_target=wanted
				turn_clock=0.0
		else:
			var cap := minf(SWITCH_STEP_SPEED,walk_speed()) if aligning else walk_speed()
			var target_speed := move_axis*cap
			if move_axis!=0.0:
				var remaining := absf(SWITCH_X-x) if aligning else maxf(0.0,(WALK_MAX-x) if axis>0.0 else (x-WALK_MIN))
				# Limit the speed by room to stop. A discrete tick steps first,
				# then brakes, so include the half-tick correction to v²/2a.
				var half_tick_drop := BRAKE*dt*0.5
				var edge_speed := sqrt(2.0*BRAKE*remaining+half_tick_drop*half_tick_drop)-half_tick_drop
				target_speed=move_axis*minf(cap,edge_speed)
				if aligning: target_speed=move_axis*minf(absf(target_speed),remaining/dt)
			velocity_x=move_toward(velocity_x,target_speed,dt*(BRAKE if absf(target_speed)<absf(velocity_x) else 2100.0))
	var old_x := x
	x = move_toward(x,SWITCH_X,17.0*dt) if trim_reach else clampf(x+velocity_x*dt,WALK_MIN,WALK_MAX)
	if reach_aligning and (absf(x-SWITCH_X)<0.0001 or (old_x-SWITCH_X)*(x-SWITCH_X)<0.0):
		x=SWITCH_X
		velocity_x=0.0
	# Clipping to the edge is a stop, not hidden momentum against the limit.
	if (x==WALK_MIN and velocity_x<0.0) or (x==WALK_MAX and velocity_x>0.0):
		velocity_x=0.0
	if checked_shutter and x<LIP-28.0: crossed_back=true
	var previous_trail := trail
	# Stance alignment slides the origin less than a pixel, but it does not
	# put down a new heel or spend any of the player's next walking stride.
	var walked := 0.0 if trim_reach else absf(x-old_x)
	var stride := travel_pixels+walked
	if floori(stride/gait_step)>floori(travel_pixels/gait_step):
		# Intersect the traveled segment with the actual landing phase, before sampling water.
		var landed_at := floorf(stride/gait_step)*gait_step
		var direction := signf(x-old_x)
		var heel := _walk_landing_offset(landed_at)
		var contact_x := x+direction*(heel.x-(stride-landed_at))
		var contact := Vector2(contact_x,FLOOR_Y+heel.y)
		var depth := standing_water(contact)
		grounded_contact_count += 1
		_play_contact(2 if depth>0.055 else 1,"water" if depth>0.055 else "stone",contact.x,0.95+0.034*(grounded_contact_count%4),contact.y)
		if depth>0.055:
			footfalls.append(WetFootfall.new(contact,depth,direction))
			if crossed_back: sampled_puddle=true
			review_wet_steps += 1
			if review_capture:
				print("RADIO_SPLASH_X: ",time," ",contact.x," ",depth)
				if gait_step!=WALK_STANCE_TRAVEL: print("RADIO_WET_HEEL: ",time," ",contact.x," ",contact.y)
	travel_pixels = fposmod(stride,gait_cycle)
	for i in range(footfalls.size()-1,-1,-1):
		var mark := footfalls[i]
		mark.age += dt
		if mark.age>0.32: footfalls.remove_at(i)
	step_phase += walked*0.037
	# Start easing on the first millimetre; finish settling during the brake,
	# instead of holding a lifted foot for several stationary frames.
	var pose_target := smoothstep(0.0,walk_speed(),walked/dt)
	if walk_transition_atlas==null: pose_target=1.0 if walked>0.0 else 0.0
	trail = move_toward(trail,pose_target,dt*(9.0 if pose_target>trail else 15.0))
	# Once the pose has actually settled, the next start is a new stride.
	# Keep the phase through brief releases and the moving part of a brake.
	if velocity_x==0.0 and trail==0.0: travel_pixels=0.0
	rain = response.rain_step(rain,rain_goal,dt)
	shutter = move_toward(shutter,1.0 if is_open else 0.0,dt/LEVER_TRAVEL)
	if baked_actor!=null:
		_update_baked_pose(previous_trail)
		if visible_landing_load and axis==0.0 and x<LIP-28.0 and not footfalls.is_empty() and reach_clock<0.0 and turn_clock<0.0 and absf(velocity_x)<.01 and previous_trail>.5 and trail<previous_trail and landing_load_clock<0.0 and landing_recover==Vector2.ZERO and footfalls.back().age<.18:
			landing_load_clock=0.0
			landing_load_facing=face
		_update_landing_load(dt,axis)
		_update_weight_shift(dt)
	var inside := smoothstep(LIP-28.0,LIP+28.0,x)
	var coat_exposure := rain*(1.0-inside)
	coat_damp = clampf(coat_damp+dt*(0.32*coat_exposure-0.068*(1.0-coat_exposure)),0.0,1.0)
	roof_mix = response.shelter_step(roof_mix,inside,dt)
	# Stream bindings stay with the host; the recipe only returns gains.
	_bus(outdoor,response.gain_open(rain,roof_mix))
	_bus(indoor,response.gain_covered(rain,roof_mix))
	film = response.film_step(film,pool,rain,dt)
	pool = response.pool_step(pool,film,rain,dt)
	# A completed sample remains valid during its own drydown. If no valid
	# drydown was started (e.g. T under the roof), an emptied basin can't
	# grant the next rain cycle credit for an old splash.
	if sampled_puddle and not stopped_outside and not has_standing_water():
		sampled_puddle=false
	if stopped_outside and rain==0.0 and film==0.0 and pool==0.0 and x<LIP-28.0: patrol_done=true
	_weather(dt)

func _walk_landing_offset(landed_at: float) -> Vector2:
	if baked_actor==null or gait_step==WALK_STANCE_TRAVEL:
		return Vector2(gait_lead,0.0)
	# Read the incoming support heel from the same walk row shown on screen.
	# Use the index at the distance threshold, not the later display tick.
	var poses: Array=baked_actor.sheet["walk"]
	var ordinal := roundi(landed_at/gait_step)
	var cell := posmod(roundi(landed_at/gait_cycle*poses.size()),poses.size())
	var side := "left" if ordinal%2==0 else "right"
	return baked_actor.pair(poses[cell].planted[side])-baked_actor.cell_anchor

func _play_contact(index: int, kind: String, source_x: float, pitch: float, source_y: float = FLOOR_Y) -> void:
	var cue := contacts[index]
	if cue.stream == null: return
	cue.position=Vector2(source_x,source_y if index!=0 else SWITCH_REST.y)
	cue.pitch_scale = pitch
	cue.volume_db = [-7.0,-14.0,-9.0][index]
	cue.play()
	if review_capture: print("RADIO_CONTACT: ",kind," ",time," ",source_x," ",pitch)

func _bus(p: AudioStreamPlayer, gain: float) -> void:
	if p.stream == null: return
	if rain > 0.001:
		# Below the audio floor the track remains running, not restarted at the edge.
		p.volume_db = linear_to_db(maxf(gain,0.000001))
		if not p.playing: p.play()
	elif p.playing: p.stop()

# One authored drainage field drives wet stone, pool reflections, and impact rings.
func _make_drainage() -> void:
	drainage = Image.create_empty(DRAIN_SIZE.x,DRAIN_SIZE.y,false,Image.FORMAT_RGB8)
	drainage_peak=0.0
	var noise := FastNoiseLite.new()
	noise.seed=274531
	noise.frequency=1.0
	noise.fractal_type=FastNoiseLite.FRACTAL_NONE
	for iy in range(DRAIN_SIZE.y):
		for ix in range(DRAIN_SIZE.x):
			var p := TERRACE.position+(Vector2(ix,iy)+Vector2(0.5,0.5))*3.0
			var lip := LIP+(p.y-523.0)*0.14+11.0*noise.get_noise_2d(p.y*0.067,21.7)
			var exposure := 1.0-smoothstep(lip-32.0,lip+15.0,p.x)
			var retention := 1.0-smoothstep(lip-41.0,lip-5.0,p.x)
			# Runoff connects three uneven low pockets. Raised stone between them dries first.
			# Sample this exact field for reflections, rain impacts and boot contacts.
			var bend := noise.get_noise_2d(p.x*0.023,p.y*0.083)
			var ground := p+Vector2(17.0*bend,4.0*noise.get_noise_2d(p.x*0.031,p.y*0.079+31.0))
			var spine := 274.0+(p.y-508.0)*1.15+28.0*noise.get_noise_2d(p.y*0.021,14.1)
			var channel := (1.0-smoothstep(8.0,70.0,absf(ground.x-spine)))*0.38
			var back_pocket := _pool_pocket(ground,Vector2(267,510),Vector2(94,23),0.13)
			var middle_pocket := _pool_pocket(ground,Vector2(323,548),Vector2(96,20),-0.19)
			var front_pocket := _pool_pocket(ground,Vector2(359,594),Vector2(82,24),0.27)
			var side_pocket := maxf(_pool_pocket(ground,Vector2(132,501),Vector2(62,20),0.2),_pool_pocket(ground,Vector2(483,548),Vector2(77,24),0.34))
			var low := maxf(channel,maxf(maxf(back_pocket,middle_pocket),maxf(front_pocket,side_pocket*0.80)))
			var rough := noise.get_noise_2d(p.x*0.035,p.y*0.14)*0.086
			var basin := clampf(0.36+0.43*low+rough,0.0,1.0)
			drainage.set_pixel(ix,iy,Color(basin,exposure,retention))
			drainage_peak=maxf(drainage_peak,drainage.get_pixel(ix,iy).r)

func _pool_pocket(p: Vector2, center: Vector2, radii: Vector2, turn: float) -> float:
	var q := (p-center).rotated(turn)/radii
	return 1.0-smoothstep(0.31,1.0,q.length())

func standing_water(p: Vector2) -> float:
	if not TERRACE.has_point(p): return 0.0
	var pos := (p-TERRACE.position)/3.0-Vector2(0.5,0.5)
	var a := Vector2i(pos.floor()).clamp(Vector2i.ZERO,DRAIN_SIZE-Vector2i.ONE)
	var b := (a+Vector2i.ONE).min(DRAIN_SIZE-Vector2i.ONE)
	var f := (pos-Vector2(a)).clamp(Vector2.ZERO,Vector2.ONE)
	var c := drainage.get_pixel(a.x,a.y).lerp(drainage.get_pixel(b.x,a.y),f.x).lerp(drainage.get_pixel(a.x,b.y).lerp(drainage.get_pixel(b.x,b.y),f.x),f.y)
	return smoothstep(1.08-0.58*pool,1.20-0.58*pool,c.r)*film*c.g*c.b

func _weather(dt: float) -> void:
	drop_bank += dt*rain*184.0
	while drop_bank >= 1.0:
		drop_bank -= 1.0
		drops.append(Vector4(random.randf_range(0.0,LIP-8.0),random.randf_range(470.0,589.0),random.randf_range(295.0,610.0),random.randf_range(470.0,730.0)))
	_roof_runoff(dt)
	for i in range(drops.size()-1,-1,-1):
		var d := drops[i]
		d.z -= d.w*dt
		if d.z <= 0.0:
			drops.remove_at(i)
			splashes.append(Vector4(d.x,d.y,0.0,random.randf()))
		else: drops[i]=d
	for i in range(splashes.size()-1,-1,-1):
		var s := splashes[i]
		s.z += dt
		if s.z>0.24: splashes.remove_at(i)
		else: splashes[i]=s

func _roof_runoff(dt: float) -> void:
	# Water clinging to the sloped metal lasts beyond the last falling rain.
	# This is a visual film only; it doesn't alter runoff volume or the floor.
	roof_wetness=lerpf(roof_wetness,rain,1.0-exp(-dt*(0.86 if rain>roof_wetness else 0.43)))
	if roof_wetness<0.001: roof_wetness=0.0
	# Rain fills the lip quickly; after supply stops there are a few residual
	# drips, but never more than a few seconds. This is authored roof runoff,
	# not a second standing-water simulation and not a rain-audio restart.
	gutter_water=move_toward(gutter_water,rain,dt*(1.2 if rain>gutter_water else 0.4))
	edge_bank+=dt*gutter_water*9.0
	while edge_bank>=1.0:
		edge_bank-=1.0
		var landing := DRIP_OUTLET+Vector2(gutter_random.randf_range(-7.0,-1.5),gutter_random.randf_range(141.0,166.0))
		roof_drops.append(Vector3(landing.x,landing.y,landing.y-DRIP_OUTLET.y))
	for i in range(roof_drops.size()-1,-1,-1):
		var drop := roof_drops[i]
		drop.z-=dt*DRIP_SPEED
		if drop.z<=0.0:
			roof_drops.remove_at(i)
			roof_splashes.append(Vector3(drop.x,drop.y,0.0))
			_play_roof_contact(Vector2(drop.x,drop.y))
		else: roof_drops[i]=drop
	for i in range(roof_splashes.size()-1,-1,-1):
		var hit := roof_splashes[i]
		hit.z+=dt
		if hit.z>0.19: roof_splashes.remove_at(i)
		else: roof_splashes[i]=hit

func _play_roof_contact(at: Vector2) -> void:
	if gutter_cue==null or gutter_cue.stream==null: return
	gutter_contact_count+=1
	gutter_cue.position=at
	# A narrow, low-level source next to the eave; don't replace rain-bed gain.
	var nearby := 1.0-smoothstep(68.0,285.0,absf(x-at.x))
	var tail := 0.57+0.43*gutter_water
	gutter_cue.volume_db=linear_to_db((0.11+0.27*nearby)*tail)
	gutter_cue.pitch_scale=lerpf(0.86,1.13,clampf((at.y-514.0)/25.0,0.0,1.0))
	gutter_cue.play()
	if review_capture: print("RADIO_DRIP: ",time," ",at.x," ",at.y," ",rain," ",gutter_cue.volume_db)

# Illumination is evaluated in this scene's coordinates, independently of weather.
# Real art will use the same shutter/aperture contract rather than painted highlights.
func incident(p: Vector2) -> float:
	return light_profile.incident(p,BULB,shutter,active_lights)

func _draw() -> void:
	# Stable render coordinates for the camera-locked art replacement.
	for i in range(37):
		var y := i*12.0
		var c := Color("182737").lerp(Color("6a888e"),pow(i/36.0,0.83))
		draw_rect(Rect2(0,y,1152,12),c)
	if background != null:
		draw_texture_rect(background,Rect2(0,0,1152,465),false)
		if spatial_grade:
			# Distant ridge contrast stays below the playable terrace. A deeper
			# layer behind the railing gives the warm coat a readable silhouette.
			var haze := PackedColorArray([Color(0.14,0.24,0.29,0.04),Color(0.14,0.24,0.29,0.04),Color(0.08,0.16,0.20,0.27),Color(0.08,0.16,0.20,0.27)])
			draw_polygon(PackedVector2Array([Vector2(0,0),Vector2(1152,0),Vector2(1152,465),Vector2(0,465)]),haze)
	else:
		for i in range(7):
			var points := PackedVector2Array()
			var samples := 115
			for j in range(samples+1):
				var px := j*1152.0/samples
				var ridge := sin(px*(0.006+i*0.002)+i*1.36)*32 + sin(px*0.021+i)*13 + sin(px*0.049+i*2.4)*5
				points.append(Vector2(px,187.0+i*37.0+ridge))
			points.append(Vector2(1152,490))
			points.append(Vector2(0,490))
			draw_colored_polygon(points,Color("657e88").lerp(Color("183638"),i/6.0))
			for j in range(3,samples-1):
				var p := points[j]
				var size := 4.0+float(i)*2.2+float((j*61+i*23)%11)
				var tint := Color("59727d").lerp(Color("1d3537"),i/6.0)
				draw_colored_polygon(PackedVector2Array([p-Vector2(0,size),p+Vector2(-size*0.25,2),p+Vector2(size*0.25,2)]),tint)
	# Keep the railing behind the whole playable lane, never over the player.
	if spatial_grade and grounded_rail:
		_draw_overlook_rail()
	else:
		draw_rect(Rect2(0,456,LIP,9),Color("172b31"))
		for j in range(8):
			var p := Vector2(20+float(j)*84.0,441)
			draw_rect(Rect2(p,Vector2(4,24)),Color("263c43"))
		draw_line(Vector2(0,441),Vector2(LIP,441),Color("52696c"),2.0)

func _draw_overlook_rail() -> void:
	# Dark embedded iron and a soft cool top edge, not a single white stroke
	# through the actor or scenery. Natural breaks are tied to the uprights.
	draw_rect(Rect2(0,458,LIP,7),Color("17282f"))
	draw_line(Vector2(0,458),Vector2(LIP,458),Color("2b424a"),1.0,true)
	for j in range(8):
		var px := 19.0+float(j)*84.0
		var face := Color("354b51").lerp(Color("293a42"),float((j*7)%5)*0.20)
		draw_rect(Rect2(px-2.0,460,9,5),Color("182a31"))
		draw_rect(Rect2(px,441,4,22),face)
		draw_line(Vector2(px+0.5,443),Vector2(px+0.5,459),Color("435760"),1.0,true)
		draw_rect(Rect2(px-1,439,6,3),face.lightened(.12))
	for j in range(9):
		var left := maxf(0.0,22.0+float(j-1)*84.0)
		var right := minf(LIP,22.0+float(j)*84.0)
		if right<=left: continue
		var tone := Color("40545d").lerp(Color("2f424c"),float((j*9)%7)/7.0)
		draw_rect(Rect2(left,440,right-left,3),tone)
		draw_line(Vector2(left+minf(2.0,(right-left)*.25),440.5),Vector2(right-minf(2.0,(right-left)*.25),440.5),tone.lightened(.12),1.0,true)

func _draw_station() -> void:
	var c := wall_layer
	if use_station_plates:
		c.draw_texture(station_back_plate,Vector2.ZERO)
		_draw_lamp_fitting(c)
		return
	c.draw_rect(Rect2(LIP,344,506,122),Color("26373d"))
	for j in range(33):
		var x0 := LIP+float(j)*16.0
		var age := fposmod(float(j)*0.618034,1.0)
		var paint := Color("405650").lerp(Color("50636a"),age)
		c.draw_rect(Rect2(x0,355,14,110),paint)
		c.draw_rect(Rect2(x0,355,1,110),paint.lightened(0.10))
		c.draw_rect(Rect2(x0+12,355,2,110),paint.darkened(0.21))
		# End grain breaks short of the footing; fasteners belong to the planks.
		if j%4!=3: c.draw_circle(Vector2(x0+6.0,447.0+fmod(float(j)*2.7,4.0)),0.85,paint.darkened(0.42),true,-1.0,true)
	c.draw_rect(Rect2(LIP,457,506,9),Color("2d3837"))
	c.draw_rect(Rect2(LIP,457,506,2),Color("58645a"))
	c.draw_rect(Rect2(LIP,464,506,2),Color("17262c"))
	c.draw_rect(Rect2(965,386,118,79),Color("263c47"))
	c.draw_rect(Rect2(961,383,125,5),Color("86918c"))
	c.draw_rect(Rect2(973,391,102,66),Color("1f3439"))
	for j in range(5): c.draw_line(Vector2(975,400+11*j),Vector2(1072,400+11*j),Color("354f51"),2.0,true)
	c.draw_rect(Rect2(971,452,109,6),Color("9c8c68"))
	c.draw_rect(Rect2(971,458,109,5),Color("302b20"))
	c.draw_rect(Rect2(958,462,135,5),Color("202b2e"))
	# Dark glass and the spring aerial feed make the shed read as a working outpost.
	c.draw_rect(Rect2(902,416,33,47),Color("223639"))
	c.draw_rect(Rect2(906,420,25,33),Color("294952"))
	c.draw_line(Vector2(908,445),Vector2(929,425),Color(0.48,0.64,0.66,0.22),1.6,true)
	c.draw_line(Vector2(919,420),Vector2(919,452),Color("192c35"),1.0,true)
	var roof := PackedVector2Array([Vector2(LIP-18,362),Vector2(LIP+95,250),Vector2(1152,250),Vector2(1152,361)])
	c.draw_colored_polygon(roof,Color("526769"))
	for j in range(12):
		var p0 := Vector2(LIP-18+float(j)*44.0,359)
		var top := Vector2(p0.x+111,250)
		var to := p0.lerp(top,minf(1.0,(1151.0-p0.x)/111.0))
		c.draw_colored_polygon(PackedVector2Array([p0,to,to+Vector2(10,0),p0+Vector2(8,0)]),Color(0.23,0.32,0.34,0.42))
		c.draw_line(p0,to,Color("273f44"),2.1,true)
		c.draw_line(p0+Vector2(2,0),to+Vector2(2,0),Color("859792"),1.0,true)
		c.draw_circle(p0+Vector2(4,-7),1.2,Color("a9ad95"),true,-1.0,true)
	c.draw_rect(Rect2(746,246,407,6),Color("455e60"))
	c.draw_line(Vector2(747,247),Vector2(1152,247),Color("7d9188"),2,true)
	var aerial := Vector2(1046,250)
	c.draw_line(aerial,aerial+Vector2(0,-88),Color("233e43"),4.0,true)
	c.draw_line(aerial+Vector2(1,0),aerial+Vector2(1,-89),Color("a2b6ab"),1.0,true)
	for j in range(3):
		var level := aerial.y-42.0-j*17.0
		c.draw_line(Vector2(aerial.x-22-j*3,level+5),Vector2(aerial.x+24+j*3,level-5),Color("4b6264"),2.2,true)
	# Underside runs back to the wall; posts sit in front of the wall, not on its plane.
	c.draw_colored_polygon(PackedVector2Array([Vector2(628,363),Vector2(1152,363),Vector2(1152,375),Vector2(685,404)]),Color("253338"))
	for j in range(8):
		var rx := 650.0+float(j)*57.0
		c.draw_colored_polygon(PackedVector2Array([Vector2(rx,366),Vector2(rx+9,366),Vector2(rx+43,397),Vector2(rx+35,398)]),Color("566161"))
	c.draw_rect(Rect2(LIP-15,359,521,14),Color("27373b"))
	c.draw_line(Vector2(LIP-15,361),Vector2(1152,361),Color("829599"),2.0,true)
	c.draw_rect(Rect2(DRIP_OUTLET-Vector2(5,3),Vector2(10,3)),Color("1b282d"))
	c.draw_line(DRIP_OUTLET-Vector2(4,0),DRIP_OUTLET+Vector2(1,0),Color("789090"),1.0,true)
	c.draw_string(ThemeDB.fallback_font,Vector2(982,420),"R  /  07",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("94a6a6"))
	_draw_lamp_fitting(c)

func _draw_near_eave() -> void:
	var c := near_eave_layer
	if use_station_plates:
		c.draw_texture(station_near_plate,Vector2.ZERO)
		return
	for px: float in [LIP,RIGHT_POST_X]:
		c.draw_colored_polygon(PackedVector2Array([Vector2(px,373),Vector2(px+18.0,373),Vector2(px+18.0,523),Vector2(px,528)]),Color("3c484a"))
		c.draw_colored_polygon(PackedVector2Array([Vector2(px+18.0,373),Vector2(px+27.0,384),Vector2(px+27.0,514),Vector2(px+18.0,523)]),Color("222d31"))
		c.draw_line(Vector2(px+1.0,374),Vector2(px+1.0,525),Color("879290"),2.0,true)
		var shoe := Rect2(Vector2(px,0)+POST_FOOT.position,POST_FOOT.size)
		c.draw_rect(shoe,Color("232e36"))
		c.draw_rect(Rect2(shoe.position,Vector2(shoe.size.x,2)),Color("505a59"))
		c.draw_rect(Rect2(shoe.position+Vector2(20,2),Vector2(5,9)),Color("18242a"))
		for bolt_x: float in [4.0,15.0]:
			c.draw_circle(shoe.position+Vector2(bolt_x,5.5),1.25,Color("6e746a"),true,-1.0,true)
	c.draw_line(Vector2(653,413),Vector2(698,370),Color("5f6d6e"),7.0,true)

func _draw_lamp_fitting(c: Node2D) -> void:
	# Compatibility art study: make the source and the mechanical connection readable
	# without moving the emitter or hand contact points. Keep broad light in the shaders.
	var iron := Color("222c30")
	var rim := Color("626b65")
	var brass := Color("9b8060")
	var cable := PackedVector2Array([Vector2(881,436),Vector2(890,429),Vector2(890,399),Vector2(884,389),Vector2(814,389),Vector2(805,377)])
	c.draw_polyline(cable,Color("1b272a"),3.2,true)
	c.draw_polyline(cable,Color("515b55"),1.1,true)
	for clip_at: Vector2 in [Vector2(890,414),Vector2(867,389),Vector2(832,389)]:
		c.draw_rect(Rect2(clip_at-Vector2(2,2),Vector2(4,4)),Color("6a7062"))
	c.draw_rect(Rect2(774,365,38,6),iron)
	c.draw_line(Vector2(778,367),Vector2(809,367),rim,1.0,true)
	for mount_x: float in [781.0,805.0]:
		c.draw_line(Vector2(mount_x,367),Vector2(mount_x,377),iron,3.0,true)
		c.draw_circle(Vector2(mount_x,367),1.2,brass,true,-1.0,true)
	c.draw_colored_polygon(PackedVector2Array([Vector2(781,371),Vector2(805,371),Vector2(812,380),Vector2(809,392),Vector2(777,392),Vector2(774,380)]),iron)
	c.draw_line(Vector2(775,380),Vector2(782,372),rim,1.4,true)
	c.draw_rect(Rect2(780,377,26,12),Color("171e21"))
	var glass := Color("ffd79a") if active_lights else Color("57594e")
	c.draw_rect(Rect2(782,379,22,8),glass)
	if active_lights:
		c.draw_line(Vector2(785,380),Vector2(801,380),Color("fff0cb"),1.0,true)
	var vane := 5.0*(1.0-shutter)
	if vane>0.04:
		c.draw_rect(Rect2(782,382-vane*0.5,22,vane),Color("524e3c") if active_lights else iron)
		c.draw_line(Vector2(782,382+vane*0.5),Vector2(804,382+vane*0.5),brass,0.8,true)
	c.draw_line(Vector2(777,392),Vector2(809,392),brass if active_lights else rim,1.2,true)
	c.draw_rect(Rect2(866,432,17,29),iron)
	c.draw_rect(Rect2(868,433,12,26),rim)
	c.draw_rect(Rect2(872,437,5,19),Color("292e2b"))
	for screw_y: float in [435.0,458.0]:
		c.draw_circle(Vector2(879,screw_y),1.2,brass,true,-1.0,true)
	var tip := lever_tip(shutter)
	c.draw_line(Vector2(879,446),tip,Color("443a30"),3.5,true)
	c.draw_circle(tip,3.4,Color("c49a61") if active_lights else Color("818179"),true,-1.0,true)
	c.draw_line(tip+Vector2(-1.5,-1.4),tip+Vector2(0.8,-1.6),Color("eee0ba"),0.8,true)

func _draw_ground_cast() -> void:
	var c := cast_layer
	var p0 := Vector2(x,FLOOR_Y)
	var light := clampf(incident(p0)*3.8,0.0,0.72)
	var shadow := Vector2(x-BULB.x,108.0).normalized()*(27.0+62.0*light)
	# The receiver already masks the beam, but its wider ellipse reaches past
	# the source-side edge. Fade this cast at the same origin instead of
	# submitting a full shadow as soon as the root passes an arbitrary cutoff.
	var gate := smoothstep(0.0,0.12,light) if soft_cast_entry and spatial_grade else float(light>0.01)
	cast_material.set_shader_parameter("source_gate",gate)
	if (inspector != null or baked_actor != null) and gate>0.0:
		var h := 125.0
		var w := inspector.get_width()*h/inspector.get_height() if inspector!=null else 0.0
		for i in range(7):
			var edge := float(i)-3.0
			# The projected sprite uses the actor's own horizontal scale at y=0.
			# Spread samples with height only, so both boots keep their own origins.
			var shear := (-shadow+Vector2(3.1*edge,0.8*absf(edge)))/h
			c.draw_set_transform_matrix(Transform2D(Vector2(_actor_scale_x(),0.0),shear,p0))
			_draw_actor_sprite(c,w,h,Color(1.0,1.0,1.0,0.54-absf(edge)*0.075))
		c.draw_set_transform(Vector2.ZERO)

func _draw_foot_contacts(c: Node2D) -> void:
	var root := Vector2(x,FLOOR_Y)
	if baked_actor!=null:
		for side: String in baked_pose.planted:
			var offset := baked_actor.pair(baked_pose.planted[side])-baked_actor.cell_anchor
			c.draw_set_transform(root+offset*Vector2(baked_facing,1.0),0.0,Vector2(1,0.36))
			c.draw_circle(Vector2.ZERO,8.0,Color(0.035,0.067,0.08,0.19 if spatial_grade else 0.13),true,-1.0,true)
			c.draw_circle(Vector2.ZERO,4.2,Color(0.035,0.067,0.08,0.42 if spatial_grade else 0.27),true,-1.0,true)
	elif inspector==null:
		c.draw_set_transform(root+Vector2(0,3),0.0,Vector2(1,0.40))
		c.draw_circle(Vector2.ZERO,10,Color(0.035,0.067,0.08,0.24),true,-1.0,true)
	else:
		# Match the temporary atlas's selected frame and transition row. The
		# lifted boot loses contact, unlike the actual lamp's projected shadow.
		var mix_walk := gait_pose_row()/9.0 if walk_atlas!=null and reach_clock<0.0 else 0.0
		var t := floorf(travel_pixels/(WALK_STANCE_TRAVEL*2.0)*16.0)/16.0
		for boot in range(2):
			var phase := fposmod(t+boot*0.5,1.0)
			var stride := WALK_STANCE_TRAVEL*(0.5-2.0*phase) if phase<0.5 else WALK_STANCE_TRAVEL*(2.0*phase-1.5)
			var lift := 0.0 if phase<0.5 else 10.0*pow(maxf(0.0,sin(PI*(phase-0.5)*2.0)),1.2)
			var support := 1.0-smoothstep(0.5,5.0,lift*mix_walk)
			if support<=0.0: continue
			var dx := lerpf(-15.0 if boot==0 else 14.0,stride,mix_walk)*face*turn_width
			var dy := lerpf(0.7 if boot==0 else -0.5,0.5,mix_walk)
			c.draw_set_transform(root+Vector2(dx,dy),0.0,Vector2(1,0.36))
			c.draw_circle(Vector2.ZERO,8.0,Color(0.035,0.067,0.08,0.13*support),true,-1.0,true)
			c.draw_circle(Vector2.ZERO,4.2,Color(0.035,0.067,0.08,0.27*support),true,-1.0,true)
	c.draw_set_transform(Vector2.ZERO)

func _draw_streaks(c: Node2D, in_front: bool) -> void:
	for d in drops:
		if (d.y>FLOOR_Y)!=in_front: continue
		var p := Vector2(d.x+d.z*0.13,d.y-d.z)
		# Clip the entire free-rain streak against the dry side, with room for
		# the antialiased edge. The separate authored gutter drip is unchanged.
		var edge := LIP-1.0
		if p.x<edge:
			var streak := minf(minf(19.0,d.z+1.0),(edge-p.x)/0.13)
			var depth := smoothstep(468.0,583.0,d.y)
			var tint := Color(0.46,0.67,0.76,0.22+0.16*depth)
			var width := 0.7+depth*0.65
			if rain_layering and spatial_grade:
				# The rain has a depth coordinate already: projected landing y.
				# Quieter shorter drops behind the walk plane, a soft tail in front.
				# No new drops, random draws, or contact changes.
				var lift := (1.0-depth)*0.26
				streak*=1.0-lift
				width*=0.83+0.18*depth
				tint.a*=0.61+0.42*depth
				var tail := p+Vector2(streak*0.13,-streak)
				var split := p.lerp(tail,0.62)
				c.draw_line(split,tail,Color(tint,tint.a*0.40),width*0.73,true)
				c.draw_line(p,split,tint,width,true)
			else:
				c.draw_line(p,p+Vector2(streak*0.13,-streak),tint,width,true)

func _draw_foreground() -> void:
	var c := effects_layer
	_draw_foot_contacts(c)
	# Only the air streaks change order; all contacts stay on the floor layer.
	_draw_streaks(c,false)
	for drip in roof_drops:
		var fall := drip.y-drip.z-DRIP_OUTLET.y
		var p := DRIP_OUTLET.lerp(Vector2(drip.x,drip.y),fall/(drip.y-DRIP_OUTLET.y))
		var tail := p.lerp(DRIP_OUTLET,minf(fall,12.0)/maxf(fall,0.1))
		if runoff_lensing and spatial_grade:
			# A round water head falls beneath its softer tail. Reuse the exact
			# world path and source aperture so visuals can't lead the drip sound.
			var lit := clampf(incident(p)*4.0,0.0,1.0)
			var body := Color(.49,.69,.74,.56).lerp(Color(.88,.73,.52,.66),lit)
			c.draw_line(p,tail,Color(body,body.a*.42),1.1,true)
			c.draw_circle(p,1.27,body,true,-1.0,true)
		else:
			c.draw_line(p,tail,Color(0.56,0.75,0.78,0.54),1.5,true)
	for hit in roof_splashes:
		var at := Vector2(hit.x,hit.y)
		var fade := 1.0-hit.z/0.19
		for dir: float in [-1.0,1.0]:
			var point := at+Vector2(dir*46.0*hit.z,hit.z*(150.0*hit.z-29.0))
			c.draw_line(point,point+Vector2(-dir*2.0,1.5),Color(0.63,0.79,0.82,fade*0.55),1.2,true)
	for s in splashes:
		var at := Vector2(s.x,s.y)
		var depth := 0.53+smoothstep(468.0,589.0,s.y)*0.75
		var push := (s.w-0.5)*23.0
		var a := clampf(1.0-s.z/0.24,0.0,1.0)
		var splash_color := Color(0.56,0.79,0.91,a*(0.31+0.38*s.w))
		for j in range(2+(1 if s.w>0.47 else 0)):
			var speed := (float(j)-0.90)*37.0+push
			var lift := maxf(0.0,(32.0+12.0*s.w-float(j)*4.0)*s.z-147*s.z*s.z)
			var p := at+Vector2(speed*s.z,-lift)*depth
			var end := p+Vector2(-speed*0.027,1.7+lift*0.41)*depth
			_draw_open_splash_line(c,p,end,splash_color,0.6+depth*0.6)
		var water := standing_water(at)
		if water>0.045 and s.w>0.29:
			# Puddle coverage is the same bilinear field sampled by the floor shader.
			var ring := (1.0+s.z*(18.0+s.w*19.0))*depth
			var hue := Color(0.64,0.83,0.89,a*water*0.36)
			_draw_ring(c,at,ring,hue)
		elif s.z<0.055:
			c.draw_circle(at,1.4*depth,splash_color,true,-1.0,true)
	for step in footfalls:
		var at := step.at
		var strength := sqrt(step.depth)*(1.0-step.age/0.32)
		if spatial_grade:
			# The heel opens an elongated wave along the boot, not a circular
			# raindrop at a point. Shorelines still clip the propagating wave.
			var pressure_center := at+Vector2(step.direction*(4.0+step.age*7.0),0.0)
			_draw_ring(c,pressure_center,4.0+step.age*36.0,Color(0.68,0.83,0.89,strength*0.61),Vector2(1.27,0.32))
		else:
			_draw_ring(c,at,3.0+step.age*36.0,Color(0.68,0.83,0.89,strength*0.57))
		# Short fan starts under the heel; the spreading water stays in world space.
		for j in range(6):
			var k := float(j)
			var launch := 40.0+k*13.0
			var rise := maxf(0.0,step.age*(59.0+k*9.0)-470.0*step.age*step.age)
			if rise<=0.0: continue
			var drop := at+Vector2(step.direction*(launch*step.age)*(1.0 if j%3!=0 else -0.53),-rise)
			var tail := Vector2(-step.direction*1.25,1.2+0.31*rise)
			c.draw_line(drop,drop+tail,Color(0.73,0.87,0.92,strength*(0.61-0.05*k)),1.1,true)

# Rooftop runoff and boot spray are distinct sources; only free rain uses
# this cutoff. Leave room for the antialiased end cap on the exposed side.
func _draw_open_splash_line(c: Node2D, a: Vector2, b: Vector2, tint: Color, width: float) -> void:
	var edge := LIP-1.0
	if a.x>=edge and b.x>=edge: return
	if a.x>edge: a=a.lerp(b,(a.x-edge)/(a.x-b.x))
	if b.x>edge: b=b.lerp(a,(b.x-edge)/(b.x-a.x))
	c.draw_line(a,b,tint,width,true)

func _draw_ring(c: Node2D, origin: Vector2, radius: float, tint: Color, spread := Vector2(1,0.29)) -> void:
	# Attenuate the wave along its circumference, not just at the impact.
	# A curved shoreline may interrupt different arcs of the same ring.
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	const SEGMENTS := 24
	for i in range(SEGMENTS+1):
		var offset := Vector2.from_angle(TAU*float(i % SEGMENTS)/SEGMENTS)*radius
		var depth := standing_water(origin+offset*spread)
		points.append(offset)
		colors.append(Color(tint,tint.a*smoothstep(0.04,0.33,depth)))
	c.draw_set_transform(origin,0.0,spread)
	c.draw_polyline_colors(points,colors,0.95,true)
	c.draw_set_transform(Vector2.ZERO)

func arm_pose() -> Dictionary:
	var ratio := 125.0/676.0
	var shoulder := Vector2((186.0-121.5)*ratio,(162.0-676.0)*ratio)
	var natural := shoulder+Vector2(19,204)*ratio
	var contact := clampf(reach_clock/REACH_CONTACT,0.0,1.0)
	if reach_clock > REACH_RELEASE: contact = 1.0-smoothstep(REACH_RELEASE,REACH_DURATION,reach_clock)
	else: contact = smoothstep(0.0,1.0,contact)
	var grip := natural.lerp(lever_tip(shutter)-Vector2(x,FLOOR_Y),contact)
	var along := grip-shoulder
	var across := Vector2(along.y,-along.x).normalized()*ratio
	# The cutout's elbow sits near (29,112), before the cuff. Bend it down
	# during reach/travel while leaving the two visible contact anchors fixed.
	var sleeve_axis := (along-across*19.0)/204.0
	var elbow := shoulder+14.0*across+101.0*sleeve_axis
	var bend := Vector2(-along.y,along.x).normalized()*contact
	elbow+=bend*(6.5+1.5*shutter)
	return {"shoulder":shoulder,"elbow":elbow,"grip":grip,"blend":contact,"across":across}

func sleeve_rows(pose: Dictionary) -> PackedVector2Array:
	var across: Vector2 = pose.across
	var shoulder_row: Vector2 = pose.shoulder-across*15.0
	var elbow_row: Vector2 = pose.elbow-across*29.0
	var grip_row: Vector2 = pose.grip-across*34.0
	return PackedVector2Array([shoulder_row-(elbow_row-shoulder_row)*(11.0/101.0),elbow_row,grip_row+(grip_row-elbow_row)*(24.0/103.0)])

func gait_pose_row() -> int:
	# 0 = original idle; 9 = original full stride; the eight in-between rows
	# preserve a single silhouette rather than mixing two legs per limb.
	if walk_transition_atlas==null: return 9 if trail>0.001 else 0
	return clampi(roundi(trail*9.0),0,9)

func walk_speed() -> float:
	return minf(SPEED,gait_step*MAX_BAKED_STEPS_PER_SECOND) if baked_actor!=null and gait_step!=WALK_STANCE_TRAVEL else SPEED

func _atlas_matches_station(atlas: ActorAtlas) -> bool:
	var ref := atlas.reach_reference
	return not ref.is_empty() and atlas.pair(ref.origin)==Vector2(SWITCH_X,FLOOR_Y) and atlas.pair(ref.contact)==lever_tip(0.0) and atlas.pair(ref.pulled)==lever_tip(1.0)

func _actor_scale_x() -> float:
	return baked_facing if baked_actor!=null else face*turn_width

func _update_baked_pose(previous_trail: float = 0.0) -> void:
	var clip := "idle"
	var phase := 0.0
	baked_facing=face
	release_shift=Vector2.ZERO
	var settling := trail>0.0 and (trail<previous_trail or (trail==previous_trail and (baked_clip=="stop" or early_settle_active)))
	if not settling or reach_clock>=0.0 or turn_clock>=0.0: early_settle_active=false
	if reach_clock>=0.0:
		baked_clip="reach"
		var count: int=baked_actor.sheet.reach.size()
		var first := float(baked_actor.reach_first)
		var last := float(baked_actor.reach_last)
		var frame := 0.0
		if reach_clock<REACH_CONTACT:
			var p := reach_clock/REACH_CONTACT
			# Both pulls start from the authored resting silhouette. The cells
			# after the pulled hold in this atlas repeat the fully extended pose.
			frame=lerpf(0.0,first-1.0,p)
			if authored_release and not reach_target:
				# The free-hand bake leads to the high knob (opening). Aim the
				# last part of the closing reach at the lowered knob instead.
				# At contact the authored low grip takes over unchanged.
				var low_gap := lever_tip(1.0).y-lever_tip(0.0).y
				release_shift=Vector2(0.0,0.52*low_gap*smoothstep(0.72,0.98,p))
		elif reach_clock<=REACH_RELEASE:
			# Use actual lever travel, so both open/close use the same grip poses.
			# At the first contact tick the mechanical travel has just begun;
			# expose the authored contact endpoint before following the ramp.
			if reach_clock<REACH_CONTACT+SIM_STEP:
				frame=first if reach_target else last
			else:
				frame=float(baked_actor.grip_frame(shutter))
		else:
			var p := (reach_clock-REACH_RELEASE)/(REACH_DURATION-REACH_RELEASE)
			# Reverse the free-hand approach cells on release, not the live
			# grip track. Shutter and illumination remain fully pulled.
			frame=lerpf(first,0.0,p)
			if reach_target and p<0.12: frame=last
			elif reach_target:
				frame=minf(frame,first-1.0)
				if authored_release and roundi(frame)==4:
					# The free hand is above the lowered knob in this baked cell.
					# Lift out of the final grip over the first retracting cell,
					# without moving the body, planted boots, or live lever.
					release_shift=Vector2(0.0,6.0*(1.0-smoothstep(0.12,0.36,p)))
		baked_pose=baked_actor.sheet.reach[clampi(roundi(frame),0,count-1)]
		return
	elif turn_clock>=0.0:
		var p:=turn_clock/TURN_DURATION
		var poses: Array=baked_actor.sheet.turn
		if poses.size()==12 and authored_front_pivot:
			# This atlas starts in the right-facing rest view. Approach the
			# near-frontal pose, then mirror the approach into left rest;
			# the second half of the 3D turn is a different camera-facing view.
			var q:=1.0-absf(2.0*p-1.0)
			baked_facing=-turn_target if p<0.5 else turn_target
			baked_clip="turn"
			baked_pose=poses[clampi(roundi(q*4.0),0,4)]
			return
		clip="turn"
		phase=p
		baked_facing=-turn_target
	elif settling:
		clip="stop"
		phase=1.0-trail
		if authored_early_settle:
			if baked_clip=="walk":
				var frame := floori(travel_pixels/gait_cycle*24.0)%12
				early_settle_active=frame==6 and previous_trail==1.0
			if early_settle_active:
				# At right heel strike the generic stop clip retracts an
				# already grounded boot by 11 px. The reversed middle start
				# poses preserve the visible stance better at this boundary.
				clip="start"
				phase=float(clampi(6-floori(phase*4.0),3,5))/8.0
	elif trail>0.0 and trail<0.92:
		clip="start"
		phase=trail/0.92
		if authored_short_start:
			# Match about six pixels of root travel to cells 1–3, not
			# the end of the authored step; leave the calibrated walk phase alone.
			baked_clip=clip
			baked_pose=baked_actor.sheet.start[clampi(1+floori(phase*3.0),1,3)]
			return
	elif trail>0.0:
		clip="walk"
		phase=travel_pixels/gait_cycle
	var frames: Array=baked_actor.sheet[clip]
	baked_clip=clip
	baked_pose=frames[clampi(floori(phase*frames.size()),0,frames.size()-1)]

func _update_landing_load(dt: float, axis: float) -> void:
	if not visible_landing_load or reach_clock>=0.0 or face!=landing_load_facing:
		landing_load_clock=-1.0
		landing_recover=Vector2.ZERO
		return
	if axis!=0.0 or absf(velocity_x)>0.01 or turn_clock>=0.0:
		if landing_load_clock>=0.0: landing_recover=_landing_load_shape()
		landing_load_clock=-1.0
	elif landing_load_clock>=0.0:
		landing_load_clock+=dt
		if landing_load_clock>=.19: landing_load_clock=-1.0
	# Braking and new input still act on the original tick; only release
	# the upper-body residual over a few frames instead of snapping to zero.
	landing_recover=landing_recover.move_toward(Vector2.ZERO,132.0*dt)

func _update_weight_shift(dt: float) -> void:
	if not spatial_grade or not authored_early_settle: return
	# Let a planted boot carry the visual weight as travel runs out. Keep
	# grip and ground anchors have been measured; the pull correction only
	# changes knees and hips between those two anchors.
	pull_load=0.0
	if pull_posture and authored_release and reach_clock>=0.0:
		pull_load=smoothstep(0.04,0.23,reach_clock)*(1.0-smoothstep(REACH_RELEASE,REACH_DURATION,reach_clock))
	if reach_clock>=0.0 or turn_clock>=0.0:
		# Shed the resting correction over the free-hand approach; exactly
		# zero before contact, so the hand still meets the original lever.
		var release_rate := 21.0 if reach_clock>=0.0 else 30.0
		weight_shift=weight_shift.move_toward(Vector2.ZERO,46.0*dt)
		knee_settle=move_toward(knee_settle,0.63*pull_load,release_rate*dt)
		weight_velocity=Vector2.ZERO
		return
	var quiet := 1.0-smoothstep(0.08,0.90,trail)
	var rolling := 0.0
	if stride_posture:
		# Load the support leg in midstance, not at the instant the next
		# heel hits. Zero at either transfer; the authoring footprint is fixed.
		var along := fposmod(travel_pixels/gait_step,1.0)
		rolling=pow(sin(PI*along),1.4)*smoothstep(0.22,0.94,trail)
	var support := 0.0
	for side: String in baked_pose.planted:
		support+=(baked_actor.pair(baked_pose.planted[side])-baked_actor.cell_anchor).x
	support/=float(baked_pose.planted.size())
	var target := Vector2(clampf(support-2.0,-3.5,5.0)*0.62,-7.0)*quiet
	# The shift is a slow balance correction, not a translation of either boot.
	# A smaller lift at the lever makes a reach feel like a lean from standing.
	var close_to_grip := 1.0-smoothstep(4.0,21.0,absf(x-SWITCH_X))
	target*=1.0-0.29*close_to_grip
	target+=Vector2(-1.6,-5.3)*rolling
	knee_settle=move_toward(knee_settle,quiet*(1.0-0.20*close_to_grip)+0.65*rolling,8.0*dt)
	weight_velocity+=(23.0*23.0*(target-weight_shift)-2.0*23.0*weight_velocity)*dt
	weight_shift+=weight_velocity*dt

func _landing_load_shape() -> Vector2:
	if landing_load_clock<0.0: return landing_recover
	var phase := smoothstep(0.0,.055,landing_load_clock)*(1.0-smoothstep(.055,.19,landing_load_clock))
	# Compressive pelvis cue only. The shared body/ground-cast masks
	# remain exactly zero at the feet.
	return Vector2(4.4,7.0)*phase

func _draw_actor_sprite(c: Node2D, w: float, h: float, tint: Color) -> void:
	if baked_actor!=null:
		baked_actor.draw_frame(c,baked_pose,tint)
	elif reach_clock >= 0.0 and switch_body != null and switch_arm != null:
		c.draw_texture_rect(switch_body,Rect2(-w/2,-h,w,h),false,tint)
		var pose := arm_pose()
		var armlines := sleeve_rows(pose)
		var tex_rows := [0.0,112.0/239.0,1.0]
		# Two welded texture bands: end of upper sleeve is start of forearm.
		# The same mesh feeds the lit actor and projected silhouette.
		for i in range(2):
			var lo: Vector2 = armlines[i]
			var hi: Vector2 = armlines[i+1]
			var band := Vector2(pose.across)*66.0
			var poly := PackedVector2Array([lo,lo+band,hi+band,hi])
			var uv := PackedVector2Array([Vector2(0,tex_rows[i]),Vector2(1,tex_rows[i]),Vector2(1,tex_rows[i+1]),Vector2(0,tex_rows[i+1])])
			c.draw_polygon(poly,PackedColorArray([tint]),uv,switch_arm)
	elif walk_atlas != null and gait_pose_row()>0:
		var at := travel_pixels/(WALK_STANCE_TRAVEL*2.0)*16.0
		var index := floori(at) % 16
		var row := gait_pose_row()
		if row<9:
			var cell := Vector2(95,180)
			var origin := Vector2(index,row-1)*cell
			c.draw_texture_rect_region(walk_transition_atlas,Rect2(Vector2(-190,-694)*h/720.0,WALK_CELL.size*h/720.0),Rect2(origin,cell),tint)
			return
		var ratio := h/WALK_CELL.size.y
		var dest := Rect2(Vector2(-190,-694)*ratio,WALK_CELL.size*ratio)
		var rect := Rect2(Vector2((index%4)*380,floori(index/4.0)*720),WALK_CELL.size)
		c.draw_texture_rect_region(walk_atlas,dest,rect,tint)
	else:
		c.draw_texture_rect(inspector,Rect2(-w/2,-h,w,h),false,tint)

func _draw_walker(c: Node2D) -> void:
	if baked_actor!=null:
		_draw_actor_sprite(c,0.0,0.0,Color.WHITE)
		return
	if inspector != null:
		var h := 125.0
		var w := inspector.get_width()*h/inspector.get_height()
		_draw_actor_sprite(c,w,h,Color.WHITE)
		return
	var warm := incident(Vector2(x,462))*2.4
	var coat := Color("995247").lerp(Color("f9a14d"),clampf(warm,0.0,1.0))
	var p := Vector2.ZERO
	var stride := sin(step_phase)*trail*8.0
	c.draw_line(p+Vector2(3,-19),p+Vector2(stride,0),Color("252932"),8.0,true)
	c.draw_line(p+Vector2(-3,-19),p+Vector2(-stride,0),Color("323639"),7.0,true)
	var q := p-Vector2(0,absf(stride)*0.23)
	c.draw_colored_polygon(PackedVector2Array([q+Vector2(-7,-49),q+Vector2(8,-47),q+Vector2(14,-19),q+Vector2(-12,-19)]),coat)
	c.draw_circle(q+Vector2(1,-55),11.0,coat.darkened(0.28))
	c.draw_circle(q+Vector2(face*5,-55),7.0,Color("b18969").lerp(Color("ffcf8f"),clampf(warm,0.0,1.0)))
	c.draw_line(q+Vector2(-face*6,-44),q+Vector2(face*8,-27),Color("514940"),3.0,true)
	c.draw_rect(Rect2(q+Vector2(face*5-5,-31),Vector2(11,10)),Color("bcb5a1"))
