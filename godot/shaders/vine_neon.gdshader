shader_type canvas_item;

uniform float neon_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float hover_boost : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec4 col = texture(TEXTURE, UV);
    if (col.a < 0.03) {
        discard;
    }

    // Subtle edge glow detection so fluorescent neon green radiates around vine letters
    float a_l = texture(TEXTURE, UV + vec2(-0.008, 0.0)).a;
    float a_r = texture(TEXTURE, UV + vec2(0.008, 0.0)).a;
    float a_u = texture(TEXTURE, UV + vec2(0.0, -0.008)).a;
    float a_d = texture(TEXTURE, UV + vec2(0.0, 0.008)).a;
    float edge = clamp(1.0 - min(min(a_l, a_r), min(a_u, a_d)), 0.0, 1.0);

    // Transform smoothly toward glowing fluorescent neon green once word finishes growing
    vec3 neon_green = vec3(0.22, 1.0, 0.36);
    float lum = dot(col.rgb, vec3(0.299, 0.587, 0.114));
    vec3 shifted = mix(col.rgb, mix(col.rgb * vec3(0.75, 1.38, 0.80), neon_green * (0.65 + lum * 0.85), 0.58), neon_pulse);
    shifted += neon_green * edge * (0.45 + 0.65 * neon_pulse + 0.40 * hover_boost);
    shifted += neon_green * 0.14 * neon_pulse + vec3(0.18, 0.32, 0.20) * hover_boost;

    COLOR = vec4(shifted, col.a) * COLOR;
}
