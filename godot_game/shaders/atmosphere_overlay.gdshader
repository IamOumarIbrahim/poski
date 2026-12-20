shader_type canvas_item;

// Clean Pixel-Art Atmosphere Overlay (ZERO muddiness — no film grain, no gray fog wash, no blurry god rays):
// - Subtle dark-edge gothic vignette (leaves center 100% crisp)
// - Pixel-locked floating candle embers / dust motes (480x270 integer grid)
// - Boss duel crimson edge tension pulse

uniform vec3 ember_color : source_color = vec3(1.0, 0.72, 0.28);
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.48;
uniform float tension : hint_range(0.0, 1.0) = 0.0;
uniform float ember_density : hint_range(0.0, 1.0) = 0.65;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;

	vec2 pgrid = floor(uv * vec2(480.0, 270.0));
	vec3 col = vec3(0.0);
	float alpha = 0.0;

	// Clean dark-edge vignette (center stays 100% crystal-clear)
	vec2 c = (uv - vec2(0.5, 0.45)) * vec2(1.12, 1.05);
	float dist = length(c);
	float pulse = 0.5 + 0.5 * sin(t * (1.8 + tension * 5.0));
	float vig = smoothstep(0.46, 0.96, dist) * (vignette_strength + 0.05 * pulse);
	vec3 vig_tint = mix(vec3(0.03, 0.04, 0.07), vec3(0.22, 0.03, 0.05), tension * (0.45 + 0.55 * pulse));
	col = vig_tint;
	alpha = clamp(vig, 0.0, 0.78);

	// Crisp 1-virtual-pixel floating embers
	for (int i = 0; i < 16; i++) {
		float fi = float(i);
		if (fi / 16.0 > ember_density) continue;
		float sx = hash12(vec2(fi, 11.7));
		float sy = hash12(vec2(fi, 43.2));
		float speed = 0.024 + 0.032 * hash12(vec2(fi, 7.1));
		float py = fract(sy - t * speed);
		float px = fract(sx + sin(t * (0.8 + 0.3 * mod(fi, 3.0)) + fi * 2.7) * 0.016);
		vec2 target = floor(vec2(px, py) * vec2(480.0, 270.0));
		float d = length(pgrid - target);
		float twinkle = 0.60 + 0.40 * sin(t * 4.0 + fi * 1.9);
		float fade_edge = smoothstep(0.0, 0.14, py) * smoothstep(1.0, 0.84, py);
		if (d < 0.65) {
			col = mix(col, ember_color, 0.95);
			alpha = max(alpha, 0.88 * twinkle * fade_edge);
		}
	}

	COLOR = vec4(col, alpha);
}
