shader_type canvas_item;

// Ultra-smooth 4K living-root emergence for "INICIAR" (matches "PLANTAS" title emerald root style!)
uniform float grow_progress : hint_range(0.0, 1.0) = 1.0;
uniform float neon_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float hover_boost : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    if (tex.a < 0.01) {
        discard;
    }
    // Organic root-fiber growth threshold: sprouts from desert floor (UV.y = 1 -> 0) and left-to-right (I -> N -> I -> C -> I -> A -> R)
    float noise = sin(UV.x * 46.0 + UV.y * 14.0) * 0.035 + cos(UV.x * 84.0 - UV.y * 28.0) * 0.022;
    float height_inv = 1.0 - UV.y; // 0 at ground roots, 1 at top leaves
    float req = UV.x * 0.56 + height_inv * 0.42 + noise;
    float edge = smoothstep(req - 0.06, req + 0.06, grow_progress * 1.12);
    if (edge < 0.01) {
        discard;
    }

    // Living sap glow right along the growing root tip!
    float tip_glow = smoothstep(0.0, 0.5, edge) * (1.0 - smoothstep(0.5, 1.0, edge));
    vec3 col = tex.rgb;
    // Slight warm earthy-root tint while emerging, blooming into vibrant emerald-neon matching "PLANTAS"!
    vec3 root_tone = mix(vec3(0.45, 0.34, 0.20), col, smoothstep(0.15, 0.85, edge));
    col = mix(root_tone, col, smoothstep(0.35, 1.0, grow_progress));

    // Emerald bioluminescent pulse matching "PLANTAS" title glow
    float glow = neon_pulse * 0.42 + hover_boost * 0.32 + tip_glow * 0.85;
    vec3 emerald_neon = vec3(0.22, 1.0, 0.42);
    col = col * (1.0 + glow * 0.55) + emerald_neon * (glow * 0.26);

    COLOR = vec4(col, tex.a * edge);
}
