shader_type canvas_item;

// Godot 4.7 Lightweight Atmospheric Volcanic Heat Shimmer Shader
// Single-pass translucent UV-wobble thermal haze above the lava horizon (zero full-screen blur/refraction cost).

uniform float distortion_strength : hint_range(0.0, 0.05) = 0.008;
uniform vec2 scroll_velocity = vec2(0.015, -0.045);

void fragment() {
    vec2 p = UV * vec2(12.0, 4.0) + scroll_velocity * TIME * 3.2;
    float w1 = sin(p.x * 2.4 + cos(p.y * 3.1 - TIME * 2.2) * 1.6);
    float w2 = cos(p.x * 4.1 - p.y * 2.7 + TIME * 3.1);
    float shimmer = 0.5 + 0.5 * sin((p.y + w1 * 0.35 + w2 * 0.25) * 6.2831);

    // Smooth vertical bell envelope concentrated above lava horizon, zero hard top/bottom cuts
    float env = smoothstep(0.0, 0.45, UV.y) * smoothstep(1.0, 0.55, UV.y);
    float alpha = env * mix(0.04, 0.16, shimmer) * clamp(distortion_strength * 140.0, 0.2, 1.0);
    vec3 col = mix(vec3(0.95, 0.34, 0.08), vec3(1.0, 0.62, 0.20), shimmer * 0.65);
    COLOR = vec4(col, alpha);
}
