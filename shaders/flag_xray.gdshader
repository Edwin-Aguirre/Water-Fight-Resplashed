shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, depth_test_disabled, blend_mix;
stencil_mode read, compare_not_equal, 1;

uniform vec4 XRay_Color : source_color = vec4(0.129, 0.114, 0.145, 1.0);

void vertex() {
	float Wave_Base = sin((VERTEX.x * 5.0) + (-5.0 * TIME));
	
	float Wave_Power = clamp(VERTEX.x, 0.0, 1.0);
	
	float Sin_Value = Wave_Base * 0.1 * Wave_Power;
	
	VERTEX.z += Sin_Value;
}

void fragment() {
	ALBEDO = XRay_Color.rgb;
	ALPHA = XRay_Color.a;
}