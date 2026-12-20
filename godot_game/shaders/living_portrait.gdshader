shader_type canvas_item;

// POSKI 5-Layer Living Portrait GPU Shader:
// 1) Subtle Breath (upper 84%, gothic frame stays 100% locked)
// 2) Torch Flicker (warm organic highlight shimmer)
// 3) Shadow Pulse (moody radial dark-gothic vignette breathe)
// 4) 2x2 Ordered Bayer Dither Shimmer (on dark shadows & metal highlights)
// 5) Character-Themed Floating Particles (amber / emerald / ash / crimson / cyan)

uniform bool enabled = true;
uniform vec3 particle_color : source_color = vec3(1.0, 0.75, 0.30);
uniform float frame_margin_x = 0.065;
uniform float frame_margin_y = 0.095;
uniform float breath_amount = 0.008;
uniform float voice_amp : hint_range(0.0, 1.0) = 0.0;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0, 0.92, 0.68);
uniform float desaturate : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	bool in_inner = (uv.x > frame_margin_x && uv.x < 1.0 - frame_margin_x &&
	                 uv.y > frame_margin_y && uv.y < 1.0 - frame_margin_y);

	if (!enabled || !in_inner) {
		COLOR = texture(TEXTURE, uv);
	} else {
		float t = TIME;

		// 1. Subtle Breath + Voice-Synced Micro-Bob (upper 84% of inner portrait)
		vec2 sample_uv = uv;
		float breath_step = step(0.0, sin(t * 2.2));
		float voice_bob = step(0.28, voice_amp) * 0.0055;
		if (uv.y < 1.0 - frame_margin_y - 0.14) {
			sample_uv.y = max(frame_margin_y + 0.005, uv.y - (breath_step * breath_amount + voice_bob));
		}

		vec4 col = texture(TEXTURE, sample_uv);
		float luma = dot(col.rgb, vec3(0.299, 0.587, 0.114));

		// 2. Torch Flicker (organic warm highlight flicker boosted subtly by speech)
		float flick = 1.0 + (0.055 + voice_amp * 0.06) * sin(t * 7.3) + 0.03 * sin(t * 13.7 + 1.4);
		if (luma > 0.20) {
			col.r = clamp(col.r * flick, 0.0, 1.0);
			col.g = clamp(col.g * (1.0 + (flick - 1.0) * 0.65), 0.0, 1.0);
			col.b = clamp(col.b * (1.0 + (flick - 1.0) * 0.30), 0.0, 1.0);
		}

		// 3. Shadow Pulse (moody radial gothic vignette breathe)
		vec2 inner_uv = (uv - vec2(frame_margin_x, frame_margin_y)) /
		                vec2(1.0 - 2.0 * frame_margin_x, 1.0 - 2.0 * frame_margin_y);
		float dist_c = length((inner_uv - vec2(0.48, 0.50)) * vec2(1.1, 1.1));
		float pulse = sin(t * 2.6);
		float vig = 1.0 - clamp(dist_c - 0.38, 0.0, 1.0) * (0.24 + 0.12 * pulse);
		col.rgb *= vig;

		// 4. 2x2 Ordered Bayer Dither Shimmer on dark shadows & metallic highlights
		vec2 px = floor(uv / TEXTURE_PIXEL_SIZE);
		int bx = int(mod(px.x, 2.0));
		int by = int(mod(px.y, 2.0));
		float bayer = (bx == 0 && by == 0) ? 0.0 : ((bx == 1 && by == 0) ? 0.5 : ((bx == 0 && by == 1) ? 0.75 : 0.25));
		float phase = mod(floor(t * 5.0), 4.0) * 0.25;
		if (abs(bayer - phase) < 0.15) {
			if (luma < 0.20) {
				col.rgb = clamp(col.rgb + vec3(0.038), 0.0, 1.0);
			} else if (luma > 0.54 && abs(col.r - col.b) < 0.12) {
				col.rgb = clamp(col.rgb + vec3(0.065), 0.0, 1.0);
			}
		}

		// 5. Character-Themed Floating Pixel Particles (drifting upward inside inner portrait)
		vec2 pgrid = floor(inner_uv * vec2(44.0, 28.0));
		for (int k = 0; k < 6; k++) {
			float fk = float(k);
			float rx = fract(sin(fk * 91.7 + 13.1) * 43758.5453);
			float ry = fract(sin(fk * 47.3 + 29.5) * 23421.6312);
			float py = fract(ry - t * (0.09 + 0.03 * mod(fk, 3.0)));
			float px_pos = fract(rx + sin(t * 1.4 + fk * 2.1) * 0.025);
			vec2 target = floor(vec2(px_pos, py) * vec2(44.0, 28.0));
			float d = length(pgrid - target);
			if (d < 0.5) {
				col.rgb = mix(col.rgb, particle_color, 0.90);
			} else if (d < 1.35) {
				col.rgb = mix(col.rgb, particle_color, 0.25);
			}
		}

		// 6. Dynamic Rim Light (subtle themed edge highlight along silhouette when speaking/lit)
		float edge_l = smoothstep(0.08, 0.24, luma) * (1.0 - smoothstep(0.55, 0.85, luma));
		float rim_dir = smoothstep(0.65, 0.15, inner_uv.x) * smoothstep(0.85, 0.15, inner_uv.y);
		float rim_power = (0.10 + voice_amp * 0.18) * edge_l * rim_dir;
		col.rgb = clamp(col.rgb + particle_color * rim_power, 0.0, 1.0);

		float gray = dot(col.rgb, vec3(0.299, 0.587, 0.114));
		col.rgb = mix(col.rgb, vec3(gray), desaturate);
		col.rgb = mix(col.rgb, flash_color, hit_flash * 0.65);
		COLOR = col;
	}
}
