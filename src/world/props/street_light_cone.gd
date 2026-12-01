class_name StreetLightCone
extends RefCounted
## Cono de luz bajo los faroles de noche (Medio y Alto): una malla abierta con
## degradado aditivo que se desvanece hacia el suelo y cerca de la cámara.
## Imita la luz que se ve en el aire húmedo sin el costo de la niebla
## volumétrica (que solo existe en Forward+).

static var _mesh: Mesh


static func mesh() -> Mesh:
	if _mesh != null:
		return _mesh
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.18
	cyl.bottom_radius = 2.4
	cyl.height = 5.0
	cyl.radial_segments = 16
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.78, 0.5);
uniform float strength = 0.11;
varying float h;
void vertex() {
	// La malla mide 5 m y su centro queda 2,5 m bajo la bombilla.
	VERTEX.y -= 2.5;
	h = clamp(-VERTEX.y / 5.0, 0.0, 1.0);
}
void fragment() {
	// Más intenso en el centro del cono (de frente) y arriba.
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float a = pow(facing, 2.0) * (1.0 - h) * (1.0 - h);
	// Se apaga cerca de la cámara para no tapar la vista.
	float d = length(VERTEX);
	a *= smoothstep(1.5, 5.0, d);
	ALBEDO = tint * a * strength * 3.0;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	cyl.material = mat
	_mesh = cyl
	return _mesh
