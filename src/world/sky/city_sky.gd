class_name CitySky
extends RefCounted
## Cielo del juego (3.0): crea el Sky con el shader city_sky.gdshader y traduce
## los preajustes de TimeOfDay a sus parámetros. Reemplaza al
## ProceduralSkyMaterial de las versiones anteriores (que no tenía nubes).

const SHADER := preload("res://src/world/sky/city_sky.gdshader")


static func create(profile: String) -> Sky:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	var sky := Sky.new()
	sky.sky_material = mat
	# La radiancia (reflejos y luz ambiente del cielo) se calcula a menor
	# resolución en los perfiles modestos.
	# Las nubes usan menos octavas de ruido en los perfiles modestos (el cielo
	# se dibuja en cada píxel visible).
	match profile:
		"bajo":
			sky.radiance_size = Sky.RADIANCE_SIZE_64
			mat.set_shader_parameter("detail", 3)
		"medio":
			sky.radiance_size = Sky.RADIANCE_SIZE_128
			mat.set_shader_parameter("detail", 4)
		_:
			sky.radiance_size = Sky.RADIANCE_SIZE_256
			mat.set_shader_parameter("detail", 5)
	return sky


## p usa las claves de TimeOfDay.PRESETS. overcast 0..1 (1 = lluvia).
static func set_params(sky: Sky, p: Dictionary, overcast: float) -> void:
	var mat := sky.sky_material as ShaderMaterial
	if mat == null:
		return
	mat.set_shader_parameter("sky_top", p["sky_top"])
	mat.set_shader_parameter("sky_horizon", p["sky_horizon"])
	mat.set_shader_parameter("ground_horizon", p["ground_horizon"])
	mat.set_shader_parameter("ground_bottom", (p["ground_horizon"] as Color).darkened(0.7))
	mat.set_shader_parameter("cloud_coverage", float(p.get("clouds", 0.45)))
	mat.set_shader_parameter("cloud_light", p.get("cloud_light", Color(1, 0.95, 0.9)))
	mat.set_shader_parameter("cloud_shade", p.get("cloud_shade", Color(0.55, 0.58, 0.68)))
	mat.set_shader_parameter("stars", float(p.get("stars", 0.0)))
	mat.set_shader_parameter("overcast", overcast)
	var horizon: Color = p["sky_horizon"]
	var mountains := horizon.lerp(p["sky_top"], 0.45).darkened(0.32).lerp(Color(0.32, 0.38, 0.34), 0.2)
	mat.set_shader_parameter("mountain_color", mountains.lerp(Color(0.3, 0.32, 0.35), overcast * 0.5))
	mat.set_shader_parameter("mountain_lights", float(p.get("stars", 0.0)))


static func set_flash(sky: Sky, amount: float) -> void:
	var mat := sky.sky_material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("flash", amount)
