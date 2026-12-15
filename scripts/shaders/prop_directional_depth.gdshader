shader_type canvas_item;
render_mode blend_mix;

// Lightweight shared directional depth shader for small 2D roadside props across all 6 Indian Roads states.
// Uses VERTEX * TEXTURE_PIXEL_SIZE so lighting direction always matches the global upper-left sun even when flip_h = true.
// One ShaderMaterial instance is shared across all small props (zero extra textures or per-instance uniforms).

varying vec2 v_world_uv;

void vertex() {
	v_world_uv = VERTEX * TEXTURE_PIXEL_SIZE + vec2(0.5);
}

void fragment() {
	vec4 tex_col = texture(TEXTURE, UV);
	// Upper-left key light vs lower-right shade in unflipped sprite-space
	float diag = clamp((1.0 - v_world_uv.x) * 0.45 + (1.0 - v_world_uv.y) * 0.55, 0.0, 1.0);
	float rim_lit = smoothstep(0.52, 0.96, diag);
	float shade_side = smoothstep(0.50, 0.06, diag);
	// Subtle ambient occlusion near base where prop meets road shoulder
	float ground_ao = smoothstep(0.74, 1.0, v_world_uv.y);

	vec3 lit_rgb = tex_col.rgb * (1.0 + rim_lit * 0.10 - shade_side * 0.14 - ground_ao * 0.12);
	// Slight warm sun kiss on lit edge and cool neutral shadow tint
	lit_rgb += vec3(0.025, 0.020, 0.008) * rim_lit * tex_col.a;
	lit_rgb = mix(lit_rgb, lit_rgb * vec3(0.88, 0.90, 0.96), shade_side * 0.35);

	COLOR = vec4(clamp(lit_rgb, 0.0, 1.0), tex_col.a) * COLOR;
}
