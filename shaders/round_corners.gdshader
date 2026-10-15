shader_type canvas_item;

uniform vec2 rect_size = vec2(250.0, 250.0);
uniform float corner_radius = 20.0;
uniform float antialiasing = 1.0;

void fragment() {
    vec2 p = UV * rect_size;
    vec2 half_size = rect_size * 0.5;
    vec2 q = abs(p - half_size) - (half_size - vec2(corner_radius));
    float distance = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - corner_radius;
    
    float corner_alpha = 1.0 - smoothstep(0.0, antialiasing, distance);
    
    COLOR.a *= corner_alpha;
}
