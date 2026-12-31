shader_type canvas_item;

// Animated molten volcanic magma flow & glowing embers for Stage 4 Mustafar Lava Rifts!
void fragment() {
    vec2 uv = UV;
    float w1 = sin(uv.x * 22.0 - TIME * 1.9 + sin(uv.y * 10.0 + TIME * 1.1)) * 0.5 + 0.5;
    float w2 = cos(uv.x * 15.0 + TIME * 1.5 + uv.y * 13.0) * 0.5 + 0.5;
    float vein = pow(w1 * w2, 1.55);
    vec3 crust = vec3(0.38, 0.06, 0.02);
    vec3 magma = mix(vec3(0.95, 0.24, 0.04), vec3(1.0, 0.86, 0.26), vein);
    vec3 col = mix(crust, magma, 0.45 + 0.55 * vein);
    float edge = smoothstep(0.44, 0.50, abs(uv.y - 0.5));
    col = mix(col, vec3(1.0, 0.52, 0.10), edge * 0.55);
    COLOR = vec4(col, 0.36 + vein * 0.42 + edge * 0.20);
}
