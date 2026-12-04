shader_type canvas_item;

uniform vec4 color_top : source_color = vec4(0.75, 0.89, 1.0, 1.0);
uniform vec4 color_mid : source_color = vec4(0.91, 0.96, 1.0, 1.0);
uniform vec4 color_bottom : source_color = vec4(0.98, 0.99, 1.0, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.95, 0.82, 1.0);
uniform float sparkle_strength : hint_range(0.0, 1.0) = 0.45;
uniform float speed : hint_range(0.0, 2.0) = 0.25;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float star4(vec2 uv, float size) {
	vec2 a = abs(uv);
	float d = min(a.x, a.y) * 4.5 + max(a.x, a.y);
	return smoothstep(size, 0.0, d);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * speed;

	// Smooth 3-stop daylight sky gradient
	vec3 sky = mix(color_top.rgb, color_mid.rgb, smoothstep(0.0, 0.55, uv.y));
	sky = mix(sky, color_bottom.rgb, smoothstep(0.45, 1.0, uv.y));

	// Soft upper-right sunlit celestial halo
	float sun_dist = length((uv - vec2(0.82, 0.12)) * vec2(1.4, 1.0));
	float halo = exp(-sun_dist * 2.4) * 0.28;
	sky = mix(sky, glow_color.rgb, clamp(halo, 0.0, 0.35));

	// Subtle diagonal sunbeam ribbons
	float ray_coord = (uv.x * 0.75 + uv.y * 0.45) * 6.0 - t * 0.35;
	float rays = pow(max(0.0, sin(ray_coord)), 4.0) * (1.0 - uv.y * 0.75) * 0.06;
	sky += glow_color.rgb * rays;

	// Soft floating cloud bands near horizon
	float wave1 = sin(uv.x * 4.2 + t * 0.4) * 0.035 + cos(uv.x * 2.1 - t * 0.25) * 0.025;
	float cloud = smoothstep(0.68 + wave1, 0.98 + wave1, uv.y) * 0.16;
	sky = mix(sky, vec3(1.0), cloud);

	// Delicate drifting 4-point Stella Sora starlight motes
	vec2 grid_uv = uv * vec2(14.0, 8.0) + vec2(0.0, t * 0.22);
	vec2 cell_id = floor(grid_uv);
	vec2 cell_f = fract(grid_uv) - 0.5;
	float rnd = hash21(cell_id);
	if (rnd > 0.76) {
		vec2 jitter = (vec2(hash21(cell_id + 7.1), hash21(cell_id + 13.7)) - 0.5) * 0.45;
		float twinkle = 0.45 + 0.55 * sin(t * 5.0 + rnd * 25.0);
		float s = star4(cell_f - jitter, 0.18 + 0.08 * twinkle);
		sky += mix(vec3(1.0, 0.98, 0.9), glow_color.rgb, 0.4) * s * twinkle * sparkle_strength;
	}

	COLOR = vec4(clamp(sky, 0.0, 1.0), 1.0);
}
