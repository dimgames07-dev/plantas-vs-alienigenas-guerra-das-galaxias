shader_type canvas_item;

uniform sampler2D normal_tex : hint_normal;
uniform float sway_amp : hint_range(0.0, 0.06) = 0.012;
uniform float sway_speed : hint_range(0.0, 10.0) = 2.4;
uniform float sway_phase = 0.0;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float freeze_amount : hint_range(0.0, 1.0) = 0.0;
uniform float glow_amount : hint_range(0.0, 1.5) = 0.0;
uniform vec4 rim_color : source_color = vec4(1.0, 0.78, 0.42, 0.65);
uniform vec3 light_dir = vec3(0.55, -0.62, 0.56);

void fragment() {
    // Organic subtle top-weighted sway anchored at the feet (UV.y == 1.0)
    float height_factor = clamp(1.0 - UV.y, 0.0, 1.0);
    vec2 uv = UV;
    uv.x += sin(TIME * sway_speed + sway_phase) * sway_amp * height_factor * height_factor;

    vec4 col = texture(TEXTURE, uv);
    if (col.a < 0.02) {
        discard;
    }

    // 2.5D Normal Map directional twin-sun lighting
    vec3 n = texture(normal_tex, uv).rgb * 2.0 - 1.0;
    n = normalize(n);
    vec3 ldir = normalize(light_dir);
    float ndl = clamp(dot(n, ldir), 0.0, 1.0);

    // Warm twin-sun key light + cool galactic ambient fill
    vec3 ambient = vec3(0.76, 0.80, 0.88);
    vec3 key_light = vec3(1.18, 1.04, 0.88) * (0.48 + 0.62 * ndl);
    vec3 lit = col.rgb * mix(ambient, key_light, 0.78);

    // Subtle cinema Fresnel rim light along alpha silhouette
    float a_l = texture(TEXTURE, uv + vec2(-0.012, 0.0)).a;
    float a_r = texture(TEXTURE, uv + vec2(0.012, 0.0)).a;
    float a_t = texture(TEXTURE, uv + vec2(0.0, -0.012)).a;
    float edge = clamp(1.0 - min(min(a_l, a_r), a_t), 0.0, 1.0);
    lit += rim_color.rgb * edge * rim_color.a * 0.55;

    // Cryo freeze crystalline tint
    if (freeze_amount > 0.01) {
        vec3 ice_tint = vec3(0.45, 0.84, 1.0);
        lit = mix(lit, lit * ice_tint + vec3(0.06, 0.16, 0.24), freeze_amount * 0.75);
    }

    // Energy glow pulse (solar generation / charge)
    lit += col.rgb * glow_amount * 0.55;

    // Impact flash
    lit = mix(lit, vec3(1.0, 0.96, 0.86), hit_flash * 0.82);

    COLOR = vec4(lit, col.a) * COLOR;
}
