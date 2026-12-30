shader_type canvas_item;

// Animated crystal turquoise water caustics & ripples for Stage 3 aquatic canals!
void fragment() {
    vec2 uv = UV;
    float w1 = sin(uv.x * 26.0 + TIME * 2.6 + sin(uv.y * 12.0 + TIME * 1.4)) * 0.5 + 0.5;
    float w2 = cos(uv.x * 19.0 - TIME * 2.1 + uv.y * 15.0) * 0.5 + 0.5;
    float caustic = pow(w1 * w2, 1.85);
    vec3 water = mix(vec3(0.05, 0.52, 0.78), vec3(0.45, 0.96, 1.0), caustic);
    float edge_foam = smoothstep(0.46, 0.50, abs(uv.y - 0.5));
    water = mix(water, vec3(0.78, 0.98, 1.0), edge_foam * 0.65);
    COLOR = vec4(water, 0.34 + caustic * 0.38 + edge_foam * 0.22);
}
