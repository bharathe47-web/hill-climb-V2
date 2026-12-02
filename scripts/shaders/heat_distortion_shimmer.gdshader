shader_type canvas_item;

// Godot 4.7 Heat Distortion Shimmer Shader
// Lightweight screen-reading refraction shader for volcanic lava heat haze

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D noise_texture : hint_default_white, repeat_enable;
uniform float distortion_strength : hint_range(0.0, 0.05) = 0.008;
uniform vec2 scroll_velocity = vec2(0.02, -0.06);

void fragment() {
    vec2 noise_uv = UV + scroll_velocity * TIME;
    vec2 noise_sample = texture(noise_texture, noise_uv).rg * 2.0 - 1.0;
    // Procedural thermal wave fallback when no custom noise_texture is bound (defaults to white)
    float wave_a = sin(UV.y * 28.0 + TIME * 7.5 + UV.x * 9.0);
    float wave_b = cos(UV.x * 22.0 - TIME * 5.2 + UV.y * 11.0);
    vec2 procedural_offset = vec2(wave_a * 0.45 + wave_b * 0.25, wave_b * 0.35);
    vec2 noise_offset = mix(procedural_offset, noise_sample, step(0.05, length(noise_sample - vec2(1.0))));
    
    // Taper distortion near top of bounding box
    float height_fade = smoothstep(0.0, 0.35, UV.y);
    vec2 distorted_screen_uv = clamp(SCREEN_UV + noise_offset * distortion_strength * height_fade, vec2(0.001), vec2(0.999));
    
    vec4 screen_color = texture(screen_texture, distorted_screen_uv);
    
    // Subtle warm thermal tinting
    vec4 heat_tint = vec4(1.05, 0.98, 0.92, 1.0);
    COLOR = screen_color * heat_tint;
}
