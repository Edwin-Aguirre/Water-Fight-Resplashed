shader_type spatial;

render_mode diffuse_lambert_wrap;

uniform vec4 target_color : source_color = vec4(1.0, 0.25, 0.1, 1.0);
uniform float ripple_speed : hint_range(0.1, 5.0, 0.1) = 1.5;
uniform float pixel_size : hint_range(2.0, 64.0, 1.0) = 16.0;
uniform float ring_width : hint_range(0.01, 0.3, 0.01) = 0.08;

void fragment() {
	// Pixelate the UV coordinates
	vec2 pixel_uv = floor(UV * pixel_size) / pixel_size;

	// Center the coordinates
	vec2 centered = pixel_uv - vec2(0.5);
	float distance_from_center = length(centered) * 2.0;

	// ---------------------------------
	// RIPPLE ANIMATION
	// ---------------------------------

	float time = fract(TIME * ripple_speed);

	// Three expanding ripples
	float ripple_1 = fract(time);
	float ripple_2 = fract(time + 0.33);
	float ripple_3 = fract(time + 0.66);

	// Convert each ripple into a radius
	float radius_1 = ripple_1 * 0.95;
	float radius_2 = ripple_2 * 0.95;
	float radius_3 = ripple_3 * 0.95;

	// Create the rings
	float ring_1 =
		step(radius_1 - ring_width, distance_from_center) *
		step(distance_from_center, radius_1);

	float ring_2 =
		step(radius_2 - ring_width, distance_from_center) *
		step(distance_from_center, radius_2);

	float ring_3 =
		step(radius_3 - ring_width, distance_from_center) *
		step(distance_from_center, radius_3);

	// Combine ripples
	float ripples = ring_1 + ring_2 + ring_3;

	// ---------------------------------
	// FADE RIPPLE AS IT EXPANDS
	// ---------------------------------

	float fade_1 = 1.0 - ripple_1;
	float fade_2 = 1.0 - ripple_2;
	float fade_3 = 1.0 - ripple_3;

	float ripple_alpha =
		(ring_1 * fade_1) +
		(ring_2 * fade_2) +
		(ring_3 * fade_3);

	ripple_alpha = clamp(ripple_alpha, 0.0, 1.0);

	// ---------------------------------
	// CENTER TARGET
	// ---------------------------------

	float center_radius = 0.12;

	float center =
		1.0 - step(center_radius, distance_from_center);

	// Make the center slightly stronger
	float final_alpha = max(ripple_alpha, center);

	// ---------------------------------
	// FINAL COLOR
	// ---------------------------------

	ALBEDO = target_color.rgb;
	EMISSION = target_color.rgb;
	ALPHA = final_alpha;
}