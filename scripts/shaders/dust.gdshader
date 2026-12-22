// Specks of dust (air.gd): every speck is a square that faces the camera and wanders by itself.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

void vertex() {
	float t = TIME * 0.16 + NORMAL.x * 40.0;
	vec3 p = VERTEX + vec3(sin(t * 1.3) * 0.35, sin(t * 0.7 + 1.7) * 0.25, cos(t * 0.9 + 0.6) * 0.35);
	vec4 view = MODELVIEW_MATRIX * vec4(p, 1.0);
	// About a pixel wide however far off it is
	float wide = max(0.006, -view.z * 0.0021);
	view.xy += UV * wide;
	POSITION = PROJECTION_MATRIX * view;
	COLOR.a *= 0.55 + 0.45 * sin(t * 2.1 + NORMAL.x * 90.0);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(COLOR.a, 0.0, 1.0);
}
