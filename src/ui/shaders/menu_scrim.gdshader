shader_type canvas_item;
// Capa sobre el escenario 3D de la portada (3.0): oscurece el lado izquierdo
// para que el título y los botones se lean, viñeta suave y un grano muy leve.

uniform float reduce_motion = 0.0;
uniform vec2 resolution = vec2(1280.0, 720.0);
uniform float fade_in = 1.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	float left = mix(0.78, 0.05, smoothstep(0.02, 0.7, uv.x));
	float vig = 1.0 - smoothstep(1.2, 0.45, length((uv - 0.5) * vec2(1.25, 1.0)));
	float bottom = smoothstep(0.75, 1.0, uv.y) * 0.35;
	float a = clamp(left + vig * 0.45 + bottom, 0.0, 0.92);
	vec3 tint = vec3(0.02, 0.022, 0.035);
	float grain = (hash(uv * resolution + fract(TIME) * 100.0 * (1.0 - reduce_motion)) - 0.5) * 0.03;
	// fade_in: empieza negro y se aclara (transición suave al abrir el juego).
	COLOR = vec4(tint + grain, mix(1.0, a, fade_in));
}
