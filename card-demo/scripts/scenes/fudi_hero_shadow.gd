extends RefCounted
const Art := preload("res://scripts/scenes/fudi_material_art.gd")
const Landscape := preload("res://scripts/scenes/fudi_landscape.gd")
const Buildings := preload("res://scripts/scenes/building_catalog.gd")
const Facade := preload("res://scripts/scenes/fudi_facade.gd")
static var masks: Dictionary[Texture2D, BitMap] = {}

# Sample the sprite's cached alpha mask at the centre and edges of the footprint.
static func _coverage(art: Texture2D, source: Rect2, uv: Vector2, step: Vector2) -> float:
	if not masks.has(art):
		var bitmap := BitMap.new()
		bitmap.create_from_image_alpha(art.get_image())
		masks[art] = bitmap
	var mask := masks[art]
	var covered := 0
	for y in range(-1, 2):
		for x in range(-1, 2):
			var p := uv + Vector2(x, y) * step
			if not Rect2(0, 0, 1, 1).has_point(p): continue
			var texel := source.position + p * source.size
			if mask.get_bitv(Vector2i(texel)):
				covered += 1
	return covered / 9.0

# x: cast shadow on the ground, y: leaves between the camera and the hero.
static func cover(id: String, foot: Vector2, season: int, hour: float) -> Vector2:
	var building := Art.building_rect(id, Buildings.entrance(id))
	var uv := Facade.shadow_transform(building, hour).affine_inverse() * foot
	var sun := Art.sun_height(hour)
	var shade := 0.0
	var occluded := 0.0
	if Rect2(0, 0, 1, 1).grow(0.08).has_point(uv):
		var house: Texture2D = Art.BUILDINGS[id]
		shade = _coverage(house, Rect2(Vector2.ZERO, house.get_size()), uv, Vector2(0.025, 0.07))
	if id in Landscape.Maps.TOWNS:
		for block: Array in Landscape.Maps.Art.BLOCKS[id]:
			var rect: Rect2 = block[1]
			if not rect.has_point(foot): continue
			var house: Texture2D = Art.BUILDINGS[block[0]]
			uv = (foot - rect.position) / rect.size
			shade = maxf(shade, _coverage(house, Rect2(Vector2.ZERO, house.get_size()), uv, Vector2(0.04, 0.04)))
	for prop: Array in Landscape.SCENERY[id]:
		if prop[0] not in ["camphor", "pine", "charred_pine", "snow_pine"]: continue
		var root: Vector2 = prop[1] * Landscape.Maps.MAPS[id].size
		var rect := Landscape.scenery_rect(prop[0], root)
		if building.intersects(rect): continue
		var shadow := Landscape.shadow_transform(rect, sun)
		uv = shadow.affine_inverse() * foot
		if not rect.grow(62).has_point(foot) and not Rect2(0, 0, 1, 1).grow(0.08).has_point(uv): continue
		var frame := Art.scenery_frame(prop[0], season)
		var step := Vector2(14 / rect.size.x, 4 / absf(shadow.y.y))
		shade = maxf(shade, _coverage(frame[0], frame[1], uv, step))
		if foot.y < root.y:
			var chest := foot - Vector2(0, 62)
			var leaves := _coverage(frame[0], frame[1], (chest - rect.position) / rect.size, Vector2(18, 30) / rect.size)
			occluded = maxf(occluded, leaves * smoothstep(0, 26, root.y - foot.y))
	return Vector2(maxf(shade, occluded), occluded)

static func draw(game) -> void:
	var hero: Sprite2D = game.model
	if not hero.visible: return
	var canvas: Control = game.world_canvas
	var foot := hero.position
	var weather = game.get_node("Weather")
	var hour: float = weather.hour()
	var sun := Art.sun_height(hour)
	var shadow := Vector2.ZERO if game.boss_room.active else cover(game.region, foot, Art.season(weather.elapsed), hour)
	hero.self_modulate = Color.WHITE.lerp(Color("#bbd4e5"), sun * shadow.x)
	hero.self_modulate.a = 1.0 - shadow.y * 0.30
	var cell := hero.get_rect()
	var region := Rect2(Vector2(hero.frame_coords) * cell.size, cell.size)
	var opacity := sun * (1.0 - shadow.x) * 0.46
	if opacity > 0.0:
		# Flatten the same animated frame as the hero about the live foot pivot.
		var projection := Art.shadow_projection(Vector2.ZERO, sun) * hero.transform
		projection.origin = foot
		Art.draw_shadow(canvas, hero.texture, cell, region, projection, opacity)
	if shadow.y > 0.0:
		# Keep the moving outline readable against dense leaves.
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			canvas.draw_set_transform_matrix(hero.transform.translated(d * 2.0))
			canvas.draw_texture_rect_region(hero.texture, cell, region, Color(0.06, 0.10, 0.18, 0.55 * shadow.y))
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	canvas.draw_ellipse(foot, 36, 10, Color(0.02, 0.04, 0.08, 0.26))
	canvas.draw_ellipse(foot, 24, 6, Color(0.02, 0.04, 0.08, 0.38))
