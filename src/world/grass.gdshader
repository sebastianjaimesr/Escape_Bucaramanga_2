shader_type spatial;
// Matas de pasto (3.0): hojas recortadas con alpha scissor, degradado de la
// base oscura a la punta clara y viento que mueve solo las puntas.
render_mode cull_disabled, diffuse_lambert_wrap;

uniform sampler2D blade_tex : filter_linear_mipmap;
uniform vec3 root_color : source_color = vec3(0.24, 0.38, 0.12);
uniform vec3 tip_color : source_color = vec3(0.5, 0.64, 0.24);

varying float tip;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tip = clamp(VERTEX.y / 0.22, 0.0, 1.0);
	float t = TIME * 1.6 + world_pos.x * 0.4 + world_pos.z * 0.3;
	VERTEX.x += sin(t) * 0.05 * tip * tip;
	VERTEX.z += cos(t * 0.7) * 0.03 * tip * tip;
}

void fragment() {
	vec4 b = texture(blade_tex, UV);
	ALPHA = b.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	// Variación de color por zona (pasto más seco en parches).
	float patch = fract(sin(dot(floor(world_pos.xz * 0.5), vec2(12.9898, 78.233))) * 43758.5453);
	vec3 tipc = mix(tip_color, vec3(0.6, 0.6, 0.28), patch * 0.35);
	ALBEDO = mix(root_color, tipc, b.r);
	// Iluminado como el suelo (normal hacia arriba): sin caras oscuras por detrás.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	AO = mix(0.4, 1.0, tip);
}
