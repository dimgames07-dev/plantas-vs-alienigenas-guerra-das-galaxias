shader_type canvas_item;

// Animated glowing Quantum Energy Conduits for Stage 6 Dark Star Hangar!
void fragment() {
    vec2 uv = UV;
    float pulse = sin(uv.x * 24.0 - TIME * 3.8) * 0.5 + 0.5;
    float wave = cos(uv.x * 14.0 + TIME * 2.4 + uv.y * 12.0) * 0.5 + 0.5;
    float core = pow(pulse * wave, 1.4);
    vec3 col = mix(vec3(0.32, 0.06, 0.42), vec3(0.92, 0.22, 0.85), core);
    col = mix(col, vec3(0.28, 0.95, 1.0), pow(wave, 3.0) * 0.55);
    float edge = smoothstep(0.44, 0.50, abs(uv.y - 0.5));
    col = mix(col, vec3(1.0, 0.42, 0.92), edge * 0.75);
    COLOR = vec4(col, 0.30 + core * 0.40 + edge * 0.26);
}
