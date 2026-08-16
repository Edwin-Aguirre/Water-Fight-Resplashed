shader_type canvas_item;

uniform float block_size : hint_range(0.1, 128.0) = 4.0;
uniform float pixel_size : hint_range(1.0, 64.0) = 8.0;

uniform float wave_amplitude : hint_range(0.0, 2.0) = 0.5;
uniform float wave_frequency : hint_range(0.1, 20.0) = 6.0;
uniform float wave_speed : hint_range(0.0, 5.0) = 1.5;

uniform vec3 color_a : source_color = vec3(0.6, 0.8, 1.0);
uniform vec3 color_b : source_color = vec3(0.4, 0.6, 0.9);

void fragment() {
    vec2 uv = UV * 10.0;

    // --- Diagonal coordinate ---
    float diag = uv.x + uv.y;

    // --- Wave (diagonal flow + time animation) ---
    float wave = sin(diag * wave_frequency + TIME * wave_speed);

    // Distort perpendicular to the diagonal
    uv += vec2(-wave, wave) * wave_amplitude;

    // --- Pixelation ---
    uv = floor(uv * pixel_size) / pixel_size;

    vec2 grid = uv / block_size;

    // --- Diagonal stripes ---
    float stripe = mod(floor(grid.x + grid.y), 2.0);

    vec3 col = mix(color_a, color_b, stripe);

    COLOR = vec4(col, 1.0);
}