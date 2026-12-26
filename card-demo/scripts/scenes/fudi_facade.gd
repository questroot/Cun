extends Sprite2D
const Art = preload("res://scripts/scenes/fudi_material_art.gd")
const Buildings = preload("res://scripts/scenes/building_catalog.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const OPENINGS := {
	"grove": Vector4(0.14, 0.35, 0.72, 0.47),
	"post": Vector4(0.18, 0.46, 0.59, 0.38),
	"quarry": Vector4(0.14, 0.45, 0.74, 0.35),
	"archive": Vector4(0.15, 0.37, 0.70, 0.44),
}
var surface := ShaderMaterial.new()

func _init() -> void:
	centered = false
	surface.shader = preload("res://scripts/scenes/fudi_facade.gdshader")
	surface.set_shader_parameter("faces", preload("res://assets/fudi/terrain/facades.png"))
	surface.set_shader_parameter("drifts", preload("res://assets/fudi/terrain/current.png"))
	material = surface

static func shadow_transform(rect: Rect2, hour: float) -> Transform2D:
	var elevation := maxf(0, sin((hour - 6.0) * PI / 12.0))
	var reach := Vector2(220, 160) * (1.0 - elevation * 0.63)
	return Transform2D(Vector2(rect.size.x, 0), -reach, rect.position + Vector2(0, rect.size.y * 0.91) + reach)

func draw(canvas: Node2D, game, id: String, rect: Rect2, hour: float, cover: float) -> void:
	if texture != Art.BUILDINGS[id]:
		texture = Art.BUILDINGS[id]
		position = rect.position
		scale = rect.size / texture.get_size()
		var cell := Maps.IDS.find(id)
		surface.set_shader_parameter("cell", Vector2(cell % 5, cell / 5))
		if id in OPENINGS:
			surface.set_shader_parameter("room", game.interiors.ART[id])
			surface.set_shader_parameter("opening", OPENINGS[id])
	var lift := 0.0
	if id in OPENINGS:
		lift = 1.0 - smoothstep(80, 255, game.player_foot.distance_to(Buildings.entrance(id)))
	var angle := sin((hour - 6.0) * PI / 12.0)
	var daylight := smoothstep(-0.17, 0.24, angle)
	surface.set_shader_parameter("sun", Vector3(-0.77, -0.58, maxf(0,angle)*1.8).normalized())
	surface.set_shader_parameter("daylight", daylight)
	surface.set_shader_parameter("snow", cover)
	surface.set_shader_parameter("lift", lift)
	show()

	# Project the silhouette on the ground before drawing the lit facade above it.
	canvas.draw_set_transform_matrix(shadow_transform(rect, hour))
	canvas.draw_texture_rect(texture, Rect2(0,0,1,1), false, Color(0.06,0.05,0.11,daylight * 0.38))
	canvas.draw_set_transform(Vector2.ZERO)
	canvas.draw_texture_rect_region(texture, Rect2(rect.position + Vector2(0, rect.size.y * 0.76 + 10), rect.size * Vector2(1, 0.24)),
		Rect2(0, texture.get_height() * 0.76, texture.get_width(), texture.get_height() * 0.24), Color(0.03, 0.02, 0.06, 0.52))
