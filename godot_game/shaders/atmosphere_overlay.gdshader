shader_type canvas_item;

// POSKI Graphics-Keywords 2D Atmosphere Shader (gl_compatibility safe):
// - Crepuscular God Rays (diagonal cathedral light shafts)
// - Animated Height Fog (drifting low mist along the Lake / cobblestone floor)
// - Breathing Gothic Vignette + Boss Tension Crimson Pulse
// - Pixel-Locked Floating Candle Embers / Dust Motes (480x270 virtual grid)
// - Subtle Cinematic Film Grain

uniform vec3 ember_color : source_color = vec3(1.0, 0.72, 0.28);
uniform vec3 fog_color : source_color = vec3(0.14, 0.18, 0.26);
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.56;
uniform float tension : hint_range(0.0, 1.0) = 0.0;
uniform float ember_density : hint_range(0.0, 1.0) = 0.75;
uniform float god_ray_strength : hint_range(0.0, 1.0) = 0.18;
uniform float fog_density : hint_range(0.0, 1.0) = 0.28;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;

	vec2 pgrid = floor(uv * vec2(480.0, 270.0));
	vec3 col = vec3(0.0);
	float alpha = 0.0;

	// 1. Breathing Gothic Radial Vignette + Bottom UI Shadow Band
	vec2 c = (uv - vec2(0.5, 0.44)) * vec2(1.15, 1.05);
	float dist = length(c);
	float pulse = 0.5 + 0.5 * sin(t * (1.8 + tension * 5.5));
	float vig = smoothstep(0.38, 0.92, dist) * (vignette_strength + 0.08 * pulse);
	float bottom_band = smoothstep(0.46, 0.74, uv.y) * 0.46;
	vec3 vig_tint = mix(vec3(0.04, 0.05, 0.08), vec3(0.24, 0.03, 0.05), tension * (0.45 + 0.55 * pulse));
	col = vig_tint;
	alpha = clamp(max(vig, bottom_band), 0.0, 0.86);

	// 2. Crepuscular God Rays (diagonal light shafts descending from top-left)
	float ray_coord = uv.x * 5.5 - uv.y * 2.2;
	float ray_wave = pow(0.5 + 0.5 * sin(ray_coord * 3.1 + t * 0.35), 3.0) *
	                 pow(0.5 + 0.5 * sin(ray_coord * 7.4 - t * 0.22), 2.0);
	float ray_mask = smoothstep(0.85, 0.0, uv.y) * smoothstep(0.0, 0.25, uv.x) * smoothstep(1.0, 0.65, uv.x);
	float ray_a = ray_wave * ray_mask * god_ray_strength;
	col = mix(col, ember_color * 1.15, clamp(ray_a * 2.5, 0.0, 0.55));
	alpha = clamp(alpha + ray_a * 0.45, 0.0, 0.90);

	// 3. Layered Scrolling Height Fog (low atmospheric mist)
	float fog_y = smoothstep(0.36, 0.88, uv.y) * smoothstep(1.0, 0.80, uv.y);
	float fn1 = vnoise(vec2(uv.x * 4.5 + t * 0.06, uv.y * 3.0));
	float fn2 = vnoise(vec2(uv.x * 9.0 - t * 0.09, uv.y * 5.0 + 3.1));
	float fog_a = (fn1 * 0.6 + fn2 * 0.4) * fog_y * fog_density;
	col = mix(col, fog_color, clamp(fog_a * 1.8, 0.0, 0.65));
	alpha = max(alpha, fog_a * 0.65);

	// 4. Pixel-Locked Floating Embers / Dust Motes (18 crisp 480x270 motes)
	for (int i = 0; i < 18; i++) {
		float fi = float(i);
		if (fi / 18.0 > ember_density) continue;
		float sx = hash12(vec2(fi, 11.7));
		float sy = hash12(vec2(fi, 43.2));
		float speed = 0.025 + 0.035 * hash12(vec2(fi, 7.1));
		float py = fract(sy - t * speed);
		float px = fract(sx + sin(t * (0.8 + 0.3 * mod(fi, 3.0)) + fi * 2.7) * 0.018);
		vec2 target = floor(vec2(px, py) * vec2(480.0, 270.0));
		float d = length(pgrid - target);
		float twinkle = 0.55 + 0.45 * sin(t * 4.2 + fi * 1.9);
		float fade_edge = smoothstep(0.0, 0.15, py) * smoothstep(1.0, 0.82, py);
		if (d < 0.65) {
			col = mix(col, ember_color, 0.92);
			alpha = max(alpha, 0.85 * twinkle * fade_edge);
		} else if (d < 1.5) {
			col = mix(col, ember_color, 0.35);
			alpha = max(alpha, 0.28 * twinkle * fade_edge);
		}
	}

	// 5. Subtle Cinematic Film Grain (quantized to 480x270 pixel grid)
	float grain = (hash12(pgrid + floor(t * 16.0)) - 0.5) * 0.045;
	col = clamp(col + vec3(grain), 0.0, 1.0);

	COLOR = vec4(col, alpha);
}
