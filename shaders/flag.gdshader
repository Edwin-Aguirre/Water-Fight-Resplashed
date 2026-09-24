shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, blend_mix;
stencil_mode write, 1;

// --- WAVE UNIFORMS ---
group_uniforms Wave;
uniform float Wave_Speed = 5.0;
uniform float Wave_Size = 0.1;
uniform float Wave_Repeat = 5.0;

void vertex() {
	// Calculate wave based on the physical X position (ignoring broken UVs)
	float Wave_Base = sin((VERTEX.x * Wave_Repeat) + (-Wave_Speed * TIME));
	
	// Anchors the flag so the side touching local X=0 stays still
	float Wave_Power = clamp(VERTEX.x, 0.0, 1.0); 
	
	float Sin_Value = Wave_Base * Wave_Size * Wave_Power;
	
	// Displace the geometry along the Z axis
	VERTEX.z += Sin_Value;
}

void fragment() {
	// COLOR contains MagicaVoxel's baked vertex colors
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
}