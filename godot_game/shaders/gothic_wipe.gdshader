shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec3 ink_color : source_color = vec3(0.04, 0.04, 0.06);
uniform vec3 edge_gold : source_color = vec3(0.68, 0.50, 0.24);

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 px = floor(UV * vec2(480.0, 270.0));
	int bx = int(mod(px.x, 2.0));
	int by = int(mod(px.y, 2.0));
	float bayer = (bx == 0 && by == 0) ? 0.0 : ((bx == 1 && by == 0) ? 0.5 : ((bx == 0 && by == 1) ? 0.75 : 0.25));
	float radial = length((UV - vec2(0.5)) * vec2(1.25, 1.0));
	float noise = hash21(floor(px / 4.0)) * 0.28 + bayer * 0.14;
	float threshold = (1.0 - radial * 0.72) + noise;
	float cutoff = progress * 1.45;
	if (cutoff <= 0.001) {
		COLOR = vec4(0.0);
	} else if (threshold < cutoff - 0.04) {
		COLOR = vec4(ink_color, 1.0);
	} else if (threshold < cutoff) {
		COLOR = vec4(edge_gold, 0.95);
	} else {
		COLOR = vec4(0.0);
	}
}
