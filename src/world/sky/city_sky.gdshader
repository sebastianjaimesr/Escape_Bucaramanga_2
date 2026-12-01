shader_type sky;
// Cielo de Bucaramanga (3.0): degradado físico aproximado, disco y halo del
// sol, nubes de cúmulo por ruido FBM proyectadas en una cúpula, estrellas de
// noche y bruma en el horizonte. No usa TIME, así el mapa de radiancia solo se
// recalcula cuando cambian los parámetros (funciona igual en Compatibilidad).

uniform vec3 sky_top : source_color = vec3(0.24, 0.42, 0.74);
uniform vec3 sky_horizon : source_color = vec3(0.92, 0.76, 0.6);
uniform vec3 ground_horizon : source_color = vec3(0.72, 0.62, 0.54);
uniform vec3 ground_bottom : source_color = vec3(0.2, 0.19, 0.2);
uniform float sky_curve = 0.14;
uniform float sky_energy = 1.0;
// Nubes: cobertura 0..1, color iluminado y en sombra.
uniform float cloud_coverage = 0.45;
uniform float cloud_sharpness = 0.55;
uniform vec3 cloud_light : source_color = vec3(1.0, 0.95, 0.9);
uniform vec3 cloud_shade : source_color = vec3(0.55, 0.58, 0.68);
uniform vec2 cloud_offset = vec2(0.0, 0.0);
// Cielo cubierto (lluvia): mezcla todo hacia un gris uniforme.
uniform float overcast = 0.0;
uniform vec3 overcast_color : source_color = vec3(0.32, 0.34, 0.37);
uniform float stars = 0.0;
uniform float sun_disk = 1.0;
uniform float sun_halo = 0.45;
uniform float haze = 0.35;
// Destello del relámpago (0..1), lo mueve RainFx.
uniform float flash = 0.0;
// Cerros que rodean la meseta (más altos hacia el oriente), con la bruma de
// la distancia; de noche, lucecitas de los barrios en las laderas.
uniform vec3 mountain_color : source_color = vec3(0.45, 0.5, 0.56);
uniform float mountain_lights = 0.0;
// Octavas de ruido de las nubes (3 en Bajo, 4 en Medio, 5 en Alto).
uniform int detail = 5;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p, int octaves) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 5; i++) {
		if (i >= octaves) {
			break;
		}
		v += a * vnoise(p);
		p = rot * p * 2.03 + vec2(17.1, 3.7);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float up = dir.y;
	// Degradado del cielo y del suelo (debajo del horizonte).
	float va = acos(clamp(up, 0.0, 1.0)) / (PI * 0.5);
	float t_sky = clamp(1.0 - pow(va, 0.55 / max(sky_curve, 0.01)), 0.0, 1.0);
	// Del horizonte al cenit pasando por un azul pálido (no por lavanda).
	vec3 mid = mix(sky_top, vec3(0.92, 0.95, 1.0), 0.42);
	vec3 col = t_sky < 0.35 ? mix(sky_horizon, mid, t_sky / 0.35) : mix(mid, sky_top, (t_sky - 0.35) / 0.65);
	float t_ground = clamp(pow(max(-up, 0.0), 0.35), 0.0, 1.0);
	vec3 ground = mix(ground_horizon, ground_bottom, t_ground);
	col = up >= 0.0 ? col : ground;

	vec3 sun_dir = vec3(0.0, 1.0, 0.0);
	vec3 sun_col = vec3(1.0);
	float sun_e = 0.0;
	if (LIGHT0_ENABLED) {
		sun_dir = LIGHT0_DIRECTION;
		sun_col = LIGHT0_COLOR;
		sun_e = LIGHT0_ENERGY;
	}
	float mu = dot(dir, sun_dir);
	// Halo (dispersión hacia adelante) que calienta el horizonte junto al sol.
	float halo = pow(max(mu, 0.0), 8.0) * sun_halo + pow(max(mu, 0.0), 64.0) * sun_halo;
	col += sun_col * halo * sun_e * 0.35 * (1.0 - overcast);
	// Bruma del horizonte.
	float horizon = exp(-abs(up) * 9.0);
	col = mix(col, mix(sky_horizon, sun_col, 0.25 * max(mu, 0.0)), horizon * haze);

	// Estrellas (solo arriba del horizonte y sin nubes).
	float star_mask = 0.0;
	if (stars > 0.0 && up > 0.0) {
		vec2 sp = dir.xz / (up + 0.25) * 140.0;
		vec2 cell = floor(sp);
		float h = hash12(cell);
		vec2 fp = fract(sp) - 0.5 - (vec2(hash12(cell + 1.3), hash12(cell + 7.1)) - 0.5) * 0.6;
		float s = smoothstep(0.08, 0.0, length(fp)) * step(0.985, h);
		star_mask = s * stars * smoothstep(0.0, 0.25, up);
	}

	// Nubes en una cúpula: más planas y pequeñas cerca del horizonte.
	float cloud = 0.0;
	if (up > 0.03) {
		vec2 cp = dir.xz / (max(up, 0.0) + 0.12) * 0.9 + cloud_offset;
		float n = fbm(cp * 0.55, detail);
		float n2 = fbm(cp * 1.7 + 11.0, max(detail - 2, 2));
		float shape = n * 0.75 + n2 * 0.25;
		float cov = mix(cloud_coverage, 1.0, overcast);
		float thr = 1.0 - cov;
		cloud = smoothstep(thr - 0.02, thr + mix(0.35, 0.05, cloud_sharpness), shape);
		cloud *= smoothstep(0.03, 0.22, up);
		// Iluminación de la nube: más clara del lado del sol, borde plateado.
		float lit = clamp(0.55 + 0.45 * (n2 - n) * 2.0 + max(mu, 0.0) * 0.35, 0.0, 1.0);
		vec3 ccol = mix(cloud_shade, cloud_light, lit);
		ccol += sun_col * pow(max(mu, 0.0), 12.0) * (1.0 - cloud) * 0.8 * sun_e;
		ccol = mix(ccol, mix(sky_horizon, cloud_shade, 0.5), horizon * 0.6);
		col = mix(col, ccol, cloud * 0.88);
	}

	// Cerros en el horizonte (tapan nubes y estrellas).
	vec2 ring = vec2(dir.x, dir.z) / max(length(dir.xz), 0.001);
	float east = max(0.0, ring.x);
	float ridge = 0.03 + 0.045 * fbm(ring * 2.3 + 5.0, 3) + 0.06 * east * east + 0.01 * vnoise(ring * 40.0);
	if (up > -0.08 && up < ridge) {
		float k = clamp(up / ridge, 0.0, 1.0);
		vec3 m = mix(mountain_color * 0.8, mountain_color, k);
		// Más claro (más bruma) cuanto más bajo y lejos.
		m = mix(m, sky_horizon, 0.35 * (1.0 - k));
		float lights = 0.0;
		if (mountain_lights > 0.0) {
			vec2 lp = vec2(atan(ring.x, ring.y) * 260.0, up * 900.0);
			lights = step(0.992, hash12(floor(lp))) * mountain_lights * (1.0 - k * 0.6);
		}
		col = m + vec3(1.0, 0.78, 0.45) * lights;
		star_mask = 0.0;
		cloud = 0.0;
	}
	col += vec3(0.85, 0.9, 1.0) * star_mask * (1.0 - cloud);

	// Disco del sol (escondido detrás de las nubes).
	float disk = smoothstep(0.9993, 0.99965, mu) * sun_disk * (1.0 - cloud) * (1.0 - overcast);
	col += sun_col * disk * 18.0 * max(sun_e, 0.2);

	// Cielo cubierto.
	vec3 grey = overcast_color * (0.75 + 0.35 * clamp(up, 0.0, 1.0));
	col = up >= 0.0 ? mix(col, grey, overcast * 0.85) : mix(col, ground * 0.7, overcast * 0.5);
	col += vec3(0.75, 0.8, 1.0) * flash * 2.5 * (0.4 + cloud);
	COLOR = col * sky_energy;
}
