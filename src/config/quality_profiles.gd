class_name QualityProfiles
extends RefCounted
## Perfiles de calidad gráfica Bajo / Medio / Alto.
##
## Se aplican sobre el Viewport, el Environment, la luz del sol y la cámara.
## Los efectos que solo existen en Forward+ (SSAO, SSR, niebla volumétrica) se
## activan solo si el renderizador actual es Forward+; en Compatibilidad (web)
## quedan apagados aunque el perfil los pida, y renderer_supports() lo informa.

const ORDER := ["bajo", "medio", "alto"]
const LABELS := {"bajo": "Bajo", "medio": "Medio", "alto": "Alto"}

const PROFILES := {
	"bajo": {
		"render_scale": 0.75,
		"msaa": Viewport.MSAA_DISABLED,
		"fxaa": true,
		"shadow_size": 1024,
		"shadow_distance": 30.0,
		"shadow_cascades": 2,
		"draw_distance": 150.0,
		"ssao": false,
		"ssr": false,
		"volumetric_fog": false,
		"ssil": false,
		"glow": false,
		"sdfgi": false,
		"soft_shadows": 0.0,       ## Tamaño angular del sol (sombras suaves; 0 = duras).
		"rain_density": 0.3,       ## Fracción de gotas de lluvia.
		"decor_range": 55.0,       ## Distancia a la que desaparecen los detalles chicos.
		"grass": 0.0,              ## Densidad de las matas de pasto.
		"ambient_particles": false,
	},
	"medio": {
		"render_scale": 1.0,
		"msaa": Viewport.MSAA_2X,
		"fxaa": false,
		"shadow_size": 2048,
		"shadow_distance": 60.0,
		"shadow_cascades": 2,
		"draw_distance": 300.0,
		"ssao": true,
		"ssr": false,
		"volumetric_fog": false,
		"ssil": false,
		"glow": true,
		"sdfgi": false,
		"soft_shadows": 0.4,
		"rain_density": 0.6,
		"decor_range": 100.0,
		"grass": 0.45,
		"ambient_particles": true,
	},
	"alto": {
		"render_scale": 1.0,
		"msaa": Viewport.MSAA_4X,
		"fxaa": false,
		"shadow_size": 4096,
		"shadow_distance": 100.0,
		"shadow_cascades": 4,
		"draw_distance": 500.0,
		"ssao": true,
		"ssr": true,
		"volumetric_fog": true,
		"ssil": true,
		"glow": true,
		"sdfgi": true,
		"soft_shadows": 0.8,
		"rain_density": 1.0,
		"decor_range": 170.0,
		"grass": 1.0,
		"ambient_particles": true,
	},
}


static func is_forward_plus() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


static func renderer_name() -> String:
	match RenderingServer.get_current_rendering_method():
		"forward_plus":
			return "Forward+"
		"mobile":
			return "Mobile"
		"gl_compatibility":
			return "Compatibilidad (WebGL 2 / OpenGL 3)"
		"dummy":
			return "Sin renderizado (headless)"
	return RenderingServer.get_current_rendering_method()


## Aplica el perfil. Cualquier argumento puede ser null (por ejemplo en menús).
static func apply(profile_id: String, viewport: Viewport, env: Environment,
		sun: DirectionalLight3D, camera: Camera3D) -> Dictionary:
	var p: Dictionary = PROFILES.get(profile_id, PROFILES["medio"])
	var fp := is_forward_plus()
	if viewport != null:
		viewport.scaling_3d_scale = p["render_scale"]
		# FXAA no existe en Compatibilidad: allí se usa MSAA 2× en su lugar.
		var fxaa_ok := RenderingServer.get_current_rendering_method() != "gl_compatibility"
		var use_fxaa: bool = p["fxaa"] and fxaa_ok
		viewport.msaa_3d = Viewport.MSAA_2X if (p["fxaa"] and not fxaa_ok) else p["msaa"]
		viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if use_fxaa else Viewport.SCREEN_SPACE_AA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size(p["shadow_size"], true)
	if sun != null:
		sun.directional_shadow_max_distance = p["shadow_distance"]
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if p["shadow_cascades"] >= 4 \
				else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	if sun != null:
		sun.light_angular_distance = p["soft_shadows"]
	if camera != null:
		camera.far = p["draw_distance"]
		# Alto: desenfoque muy leve de lo lejano (profundidad cinematográfica).
		if fp and profile_id == "alto":
			var attrs := CameraAttributesPractical.new()
			attrs.dof_blur_far_enabled = true
			attrs.dof_blur_far_distance = 110.0
			attrs.dof_blur_far_transition = 60.0
			attrs.dof_blur_amount = 0.03
			camera.attributes = attrs
		else:
			camera.attributes = null
	if viewport != null and viewport.is_inside_tree():
		_apply_ranges(viewport.get_tree(), p)
	if env != null:
		env.ssao_enabled = fp and p["ssao"]
		env.ssr_enabled = fp and p["ssr"]
		env.volumetric_fog_enabled = fp and p["volumetric_fog"]
		env.ssil_enabled = fp and p["ssil"]
		env.sdfgi_enabled = fp and p["sdfgi"]
		env.glow_enabled = p["glow"]
		# Bruma baja entre los edificios (solo Forward+ tiene niebla por altura).

		# La niebla por distancia se ajusta para ocultar el límite de dibujo.
		env.fog_depth_end = p["draw_distance"]
		env.fog_depth_begin = p["draw_distance"] * 0.35
	return p


## Perfil actual (diccionario completo).
static func current() -> Dictionary:
	return PROFILES.get(Settings.quality_profile(), PROFILES["medio"])


## Los detalles chicos de la ciudad (grupo "quality_decor") desaparecen a la
## distancia del perfil; los que solo existen en Medio/Alto (grupo
## "quality_extra") se ocultan en Bajo.
static func _apply_ranges(tree: SceneTree, p: Dictionary) -> void:
	for n in tree.get_nodes_in_group("quality_decor"):
		var g := n as GeometryInstance3D
		if g != null:
			var factor: float = g.get_meta("range_factor", 1.0)
			g.visibility_range_end = float(p["decor_range"]) * factor
	for n in tree.get_nodes_in_group("quality_extra"):
		(n as Node3D).visible = float(p["grass"]) > 0.0
