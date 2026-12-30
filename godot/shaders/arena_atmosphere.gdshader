shader_type canvas_item;

uniform float vignette_strength : hint_range(0.0, 0.8) = 0.28;
uniform float sunbeam_strength : hint_range(0.0, 0.4) = 0.12;

void fragment() {
    vec2 uv = UV;
    // Subtle warm twin-sun volumetric rays from top-right
    float angle = atan(uv.y + 0.15, uv.x - 0.82);
    float rays = sin(angle * 14.0 + TIME * 0.45) * 0.5 + 0.5;
    float dist_sun = length(uv - vec2(0.84, 0.08));
    float beam = rays * smoothstep(1.05, 0.05, dist_sun) * sunbeam_strength;

    // Cinema edge vignette
    vec2 c = uv - vec2(0.5);
    float vig = smoothstep(0.42, 0.92, length(c)) * vignette_strength;

    vec3 warm = vec3(1.0, 0.78, 0.42) * beam;
    COLOR = vec4(warm, clamp(beam * 0.85, 0.0, 0.25));
    // Darken edges softly by blending toward dark indigo
    COLOR.rgb = mix(COLOR.rgb, vec3(0.02, 0.03, 0.07), vig);
    COLOR.a = max(COLOR.a, vig);
}
