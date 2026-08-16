shader_type spatial;

render_mode blend_mix, depth_draw_always, cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

// --- UNIFORMS ---
group_uniforms Colors;
uniform vec3 water_color : source_color = vec3(0.2, 0.6, 0.8);
uniform vec3 deep_water_color : source_color = vec3(0.1, 0.3, 0.6);
uniform vec3 foam_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float transparency : hint_range(0.0, 1.0) = 0.85;

group_uniforms Water_Depth;
uniform float depth_distance : hint_range(0.0, 10.0) = 2.0; 

group_uniforms Mesh_Outline;
// You MUST input the exact physical width and length of your MagicaVoxel mesh here
uniform vec2 mesh_size = vec2(10.0, 10.0); 
// Thickness of the foam outline in physical world units
uniform float outline_thickness : hint_range(0.0, 2.0) = 0.2;

group_uniforms Waves;
uniform float wave_speed = 1.5;
uniform float wave_height = 0.15;
uniform float wave_frequency = 2.0;

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;

// Pass the physical position and normal direction to the fragment step
varying vec2 local_pos;
varying vec3 local_normal;

void vertex() {
	// Capture the X and Z position
	local_pos = VERTEX.xz;
	
	// Capture which way the face is pointing before the waves distort it
	local_normal = NORMAL;
	
	// Waves
	float wave = sin(VERTEX.x * wave_frequency + TIME * wave_speed) * cos(VERTEX.z * wave_frequency + TIME * wave_speed);
	VERTEX.y += wave * wave_height;
}

void fragment() {
	// 1. Water Depth
	float raw_depth = texture(depth_texture, SCREEN_UV).x;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, raw_depth);
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	view.xyz /= view.w;
	float linear_depth = -view.z;
	float vertex_depth = -VERTEX.z;
	float depth_diff = linear_depth - vertex_depth;
	
	float is_deep = step(depth_distance, depth_diff);
	vec3 base_color = mix(water_color, deep_water_color, is_deep);
	
	// 2. Physical Mesh Outline
	vec2 normalized_pos = (local_pos / mesh_size) + 0.5;
	float dist_to_edge_x = min(normalized_pos.x, 1.0 - normalized_pos.x);
	float dist_to_edge_y = min(normalized_pos.y, 1.0 - normalized_pos.y);
	
	float nearest_edge = min(dist_to_edge_x, dist_to_edge_y);
	float adjusted_thickness = outline_thickness / min(mesh_size.x, mesh_size.y);
	
	float is_outline = 1.0 - step(adjusted_thickness, nearest_edge);
	
	// 3. Restrict outline to the top faces only
	// Voxel top faces always point straight up, so local_normal.y will be 1.0.
	// We use step() to only grab faces pointing upwards.
	float is_top_face = step(0.5, local_normal.y);
	
	// Multiply the outline by our top-face check.
	// If it's a side wall (local_normal.y = 0), this cancels out the outline entirely.
	is_outline *= is_top_face;
	
	vec3 final_color = mix(base_color, foam_color, is_outline);
	
	// 4. Output
	ALBEDO = final_color;
	ALPHA = transparency;
	ROUGHNESS = 0.15;
	METALLIC = 0.0;
}