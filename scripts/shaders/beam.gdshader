// Lit air (air.gd). The corner colours carry the light's colour and how thick it is there.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float dawn = 0.0;   // 1 on the one morning there is: the moon's beams are the sun's (last_walk.gd)

varying float edge;

void vertex() {
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	edge = dot(to_eye, normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz));
}

void fragment() {
	// Thin where the cone turns away, so it has no outline, and soft at the sides of a shaft
	float soft = pow(abs(edge), 1.6) * smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x);
	ALBEDO = mix(COLOR.rgb, vec3(1.0, 0.70, 0.42), COLOR.b > COLOR.r ? dawn : 0.0);
	ALPHA = COLOR.a * soft * (1.0 + dawn * 0.8);
}
