shader_type spatial;
// Follaje (3.0): racimos de hojas por ruido celular en coordenadas del mundo,
// más claro arriba y afuera (donde da el sol) y oscuro adentro y abajo,
// translucidez falsa en el borde y un vaivén suave por el viento.
// Funciona igual en Forward+ y en Compatibilidad (WebGL 2).
render_mode diffuse_lambert_wrap, specular_schlick_ggx;

uniform vec3 base_color : source_color = vec3(0.13, 0.27, 0.08);
uniform vec3 tip_color : source_color = vec3(0.42, 0.58, 0.2);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float wind = 1.0;

varying vec3 world_pos;
varying float local_up;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_up = NORMAL.y;
	float h = clamp(VERTEX.y * 0.5 + 0.5, 0.0, 1.0);
	float t = TIME * 1.1 + origin.x * 0.21 + origin.z * 0.17;
	vec3 sway = vec3(sin(t), 0.0, cos(t * 0.8)) * 0.035;
	sway += vec3(sin(TIME * 3.1 + world_pos.y * 2.0 + world_pos.x), 0.0, 0.0) * 0.012;
	VERTEX += sway * wind * h;
}

void fragment() {
	// Dos escalas de racimos, proyectadas desde arriba y de lado.
	float n1 = texture(noise_tex, world_pos.xz * 1.7 + world_pos.y * 0.5).r;
	float n2 = texture(noise_tex, world_pos.xy * 3.1 + world_pos.z * 0.8).r;
	float clusters = n1 * 0.6 + n2 * 0.4;
	float leaf = smoothstep(0.3, 0.75, clusters);
	float up = clamp(local_up * 0.5 + 0.5, 0.0, 1.0);
	vec3 col = mix(base_color, tip_color, clamp(leaf * 0.55 + up * 0.45, 0.0, 1.0));
	// Huecos oscuros entre racimos (oclusión interna).
	col *= mix(0.78, 1.0, smoothstep(0.15, 0.45, clusters));
	ALBEDO = col;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
	// Borde iluminado: la luz que atraviesa las hojas del contorno.
	RIM = 0.35;
	RIM_TINT = 0.8;
	AO = mix(0.5, 1.0, up);
}
