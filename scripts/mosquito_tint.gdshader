shader_type canvas_item;

uniform int tint_mode = 0; // 0 = standard yellow, 1 = lime/cyan speedster, 2 = crimson/purple armored, 3 = radiant gold
uniform float hit_flash = 0.0;
uniform float shimmer_time = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.01) {
		discard;
	}
	vec3 col = tex.rgb;
	float max_c = max(col.r, max(col.g, col.b));
	float min_c = min(col.r, min(col.g, col.b));
	float sat = (max_c > 0.001) ? (max_c - min_c) / max_c : 0.0;

	// Detect yellow/amber body pixels while preserving black outlines and white eyes
	float is_warm = clamp((min(col.r, col.g) - col.b) * 3.2, 0.0, 1.0);
	float body_mask = smoothstep(0.18, 0.45, sat) * smoothstep(0.15, 0.32, max_c) * is_warm;

	// Detect light-blue wing pixels
	float is_wing = clamp((col.b - col.r) * 4.0, 0.0, 1.0) * smoothstep(0.4, 0.7, max_c);

	float lum = dot(col, vec3(0.299, 0.587, 0.114));

	if (tint_mode == 1) {
		// Flitzer-Muecke: vibrant lime-green body, electric cyan wings
		vec3 lime_body = mix(vec3(0.08, 0.62, 0.22), vec3(0.45, 1.0, 0.35), clamp(lum * 1.15, 0.0, 1.0));
		col = mix(col, lime_body, body_mask);
		col = mix(col, vec3(0.55, 0.98, 1.0), is_wing * 0.55);
	} else if (tint_mode == 2) {
		// Panzer-Brummer: deep crimson-red / purple armored body, smoky lavender wings
		vec3 armor_body = mix(vec3(0.32, 0.08, 0.36), vec3(0.88, 0.18, 0.34), clamp(lum * 1.12, 0.0, 1.0));
		col = mix(col, armor_body, body_mask);
		col = mix(col, vec3(0.76, 0.62, 0.88), is_wing * 0.65);
	} else if (tint_mode == 3) {
		// Gold-Koenigin: bright gleaming amber-gold with animated diagonal shimmer
		float wave = sin((UV.x * 10.0 + UV.y * 6.0) - shimmer_time * 5.5) * 0.5 + 0.5;
		float shine = pow(wave, 5.0) * 0.35;
		vec3 gold_body = mix(vec3(0.78, 0.45, 0.02), vec3(1.0, 0.92, 0.32), clamp(lum * 1.2, 0.0, 1.0));
		gold_body += vec3(1.0, 0.97, 0.78) * shine;
		col = mix(col, min(gold_body, vec3(1.0)), body_mask);
		col = mix(col, vec3(1.0, 0.96, 0.72), is_wing * 0.55);
	}

	col = mix(col, vec3(1.0, 1.0, 1.0), clamp(hit_flash, 0.0, 1.0));
	COLOR = vec4(col, tex.a) * COLOR;
}
