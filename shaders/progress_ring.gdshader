shader_type spatial;
render_mode diffuse_lambert_wrap;

// Progress settings
uniform float progress : hint_range(0.0, 1.0, 0.1) = 0.75;
uniform vec4 empty_color : source_color = vec4(0.2, 0.2, 0.2, 0.3);
uniform vec4 filled_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

// Pass ground-plane coordinates from Vertex to Fragment
varying vec3 obj_vertex;

void vertex() {
    obj_vertex = VERTEX;
}

void fragment() {
    // ----------------------------------------
    // SNAP PROGRESS TO 0.1 INCREMENTS
    // ----------------------------------------

    float snapped_progress = floor(progress * 10.0 + 0.5) / 10.0;


    // ----------------------------------------
    // GROUND PLANE
    // ----------------------------------------

    vec2 center_coords = obj_vertex.xz;


    // ----------------------------------------
    // RADIAL ANGLE
    // ----------------------------------------

    float angle = (atan(center_coords.y, center_coords.x) + PI)
        / (2.0 * PI);

    // Start at 12 o'clock
    angle = fract(angle + 0.25);

    // Clockwise
    angle = 1.0 - angle;


    // ----------------------------------------
    // APPLY PROGRESS
    // ----------------------------------------

    if (angle <= snapped_progress) {
        ALBEDO = filled_color.rgb;
        ALPHA = filled_color.a;
    }
    else {
        ALBEDO = empty_color.rgb;
        ALPHA = empty_color.a;
    }
}