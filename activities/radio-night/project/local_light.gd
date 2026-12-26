extends Resource
## A planar soft aperture. The emitter point and current shutter belong to each host.
@export_range(1.0,4096.0) var reach := 300.0
@export_range(0.0,4.0) var inner_slope := 0.14
@export_range(0.005,4.0) var feather_slope := 0.13
@export_range(0.0,4.0) var opening_slope := 0.92

func bind_shape(material: ShaderMaterial) -> void:
	material.set_shader_parameter("aperture_profile",Vector4(reach,inner_slope,inner_slope+feather_slope,opening_slope))

## Used by contact shadows; keep this expression in step with the shader include.
func incident(sample_pos: Vector2, emitter_pos: Vector2, openness: float, enabled: bool) -> float:
	if not enabled: return 0.0
	var ray := sample_pos-emitter_pos
	if ray.y<5.0: return 0.0
	var offset := opening_slope*openness
	var beam := 1.0-smoothstep(inner_slope+offset,inner_slope+feather_slope+offset,absf(ray.x/ray.y))
	var falloff := clampf(1.0-ray.length()/reach,0.0,1.0)
	return falloff*falloff*beam
