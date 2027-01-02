shader_type canvas_item;

// Animated crystalline ice reflection & drifting blizzard frost for Stage 5 Hoth Ice Lanes!
void fragment() {
    vec2 uv = UV;
    float glint = pow(max(0.0, sin(uv.x * 28.0 + TIME * 2.2 + uv.y * 8.0) * cos(uv.x * 16.0 - TIME * 1.4)), 2.2);
    float wind = sin(uv.x * 42.0 + TIME * 6.5 + uv.y * 22.0) * 0.5 + 0.5;
    vec3 ice = mix(vec3(0.56, 0.86, 1.0), vec3(0.92, 0.98, 1.0), glint * 0.75 + wind * 0.25);
    float rim = smoothstep(0.45, 0.50, abs(uv.y - 0.5));
    ice = mix(ice, vec3(0.98, 1.0, 1.0), rim * 0.70);
    COLOR = vec4(ice, 0.28 + glint * 0.34 + rim * 0.24);
}
