shader_type canvas_item;
render_mode blend_mix;

// 2.5D Foliage Wind & Volumetric Lighting Shader for Indian Roads V2.
// Roots (v_world_uv.y >= 0.88) stay locked to the soil; upper crown sways gently in wind.
// Global phase uses world X from MODEL_MATRIX so one shared ShaderMaterial animates every tree independently.

varying vec2 v_world_uv;

void vertex() {
	v_world_uv = VERTEX * TEXTURE_PIXEL_SIZE + vec2(0.5);
	float canopy_flex = smoothstep(0.88, 0.08, v_world_uv.y);
	float world_phase = MODEL_MATRIX[3][0] * 0.017 + MODEL_MATRIX[3][1] * 0.011;
	float gust = sin(TIME * 1.45 + world_phase) * 0.65 + sin(TIME * 2.85 + world_phase * 1.9) * 0.35;
	// Divide sway in local scale units smoothly via tiny pixel displacement clamped vertically
	VERTEX.x += gust * canopy_flex * canopy_flex * (2.6 / max(0.001, TEXTURE_PIXEL_SIZE.y * 160.0));
}

void fragment() {
	vec4 tex_col = texture(TEXTURE, UV);
	// Upper-left key light rim + lower-right foliage self-occlusion
	float diag = clamp((1.0 - v_world_uv.x) * 0.45 + (1.0 - v_world_uv.y) * 0.55, 0.0, 1.0);
	float sun_crown = smoothstep(0.50, 0.94, diag) * smoothstep(0.85, 0.20, v_world_uv.y);
	float deep_shade = smoothstep(0.56, 0.08, diag);
	float root_ao = smoothstep(0.76, 1.0, v_world_uv.y);

	vec3 rgb = tex_col.rgb * (1.0 + sun_crown * 0.13 - deep_shade * 0.16 - root_ao * 0.16);
	rgb += vec3(0.032, 0.028, 0.010) * sun_crown * tex_col.a;
	rgb = mix(rgb, rgb * vec3(0.82, 0.88, 0.95), deep_shade * 0.38);

	COLOR = vec4(clamp(rgb, 0.0, 1.0), tex_col.a) * COLOR;
}
