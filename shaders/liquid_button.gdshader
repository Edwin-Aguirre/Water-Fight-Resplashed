shader_type canvas_item;

// Water appearance
uniform vec4 liquid_color : source_color = vec4(0.12, 0.55, 0.92, 0.85);

// Water settings
uniform float fill_amount : hint_range(0.0, 1.0) = 0.5;
uniform float wave_height : hint_range(0.0, 0.05) = 0.015;
uniform float wave_speed : hint_range(0.0, 5.0) = 5.0;
uniform float wave_frequency : hint_range(1.0, 25.0) = 25.0;

// Hover animation
uniform float hover_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {

    // Preserve the button's original background color.
    vec4 original_color = COLOR;

    // Increase wave movement when hovering.
    float motion = 1.0 + hover_amount * 2.0;

    // Create two overlapping waves.
    float wave = sin(
        UV.x * wave_frequency + TIME * wave_speed
    ) * wave_height * motion;

    wave += sin(
        UV.x * wave_frequency * 0.6 - TIME * wave_speed * 0.8
    ) * wave_height * motion * 0.35;

    // Calculate liquid surface.
    float surface_y = clamp(
        1.0 - fill_amount + wave,
        0.0,
        1.0
    );

    // Determine water coverage.
    float water_mask = smoothstep(
        surface_y - 0.003,
        surface_y + 0.003,
        UV.y
    );

    // Calculate liquid depth.
    float depth = clamp(
        (UV.y - surface_y) / max(fill_amount, 0.001),
        0.0,
        1.0
    );

    // Add a subtle depth gradient.
    vec3 water_color = mix(
        liquid_color.rgb * 1.15,
        liquid_color.rgb * 0.8,
        depth
    );

    // Blend water with the existing button background.
    vec3 final_color = mix(
        original_color.rgb,
        water_color,
        water_mask * liquid_color.a
    );

    // Add a highlight along the water surface.
    float surface_highlight = 1.0 - smoothstep(
        0.0,
        0.012,
        abs(UV.y - surface_y)
    );

    final_color = mix(
        final_color,
        vec3(1.0),
        surface_highlight * 0.3
    );

    // Preserve original button transparency.
    COLOR = vec4(final_color, original_color.a);
}
