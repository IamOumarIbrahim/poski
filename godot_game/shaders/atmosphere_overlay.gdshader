shader_type canvas_item;

uniform vec3 ember_color : source_color = vec3(1.0, 0.72, 0.28);
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.56;
uniform float tension : hint_range(0.0, 1.0) = 0.0;
uniform float ember_density : hint_range(0.0, 1.0) = 0.75;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;

	// Pixel-snapped 480x270 virtual grid (exact 4x integer scale of 1920x1080)
	vec2 pgrid = floor(uv * vec2(480.0, 270.0));
	vec3 col = vec3(0.0);
	float alpha = 0.0;

	// Breathing Gothic Radial Vignette + Bottom UI Shadow Band
	vec2 c = (uv - vec2(0.5, 0.44)) * vec2(1.15, 1.05);
	float dist = length(c);
	float pulse = 0.5 + 0.5 * sin(t * (1.8 + tension * 5.5));
	float vig = smoothstep(0.38, 0.92, dist) * (vignette_strength + 0.08 * pulse);
	float bottom_band = smoothstep(0.45, 0.72, uv.y) * 0.48;
	vec3 vig_tint = mix(vec3(0.04, 0.05, 0.08), vec3(0.24, 0.03, 0.05), tension * (0.45 + 0.55 * pulse));
	col = vig_tint;
	alpha = clamp(max(vig, bottom_band), 0.0, 0.86);

	// Subtle Floating Pixel Embers / Dust Motes (18 crisp virtual-pixel motes)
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

	COLOR = vec4(col, alpha);
}
