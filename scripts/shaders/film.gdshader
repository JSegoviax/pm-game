// The last pass over the 3D picture (air.gd): each region's colour, darker corners, and 15-bit
// colour with the PlayStation's own 4x4 dither, one step per game pixel.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform vec3 lift = vec3(0.0);
uniform vec3 gain = vec3(1.0);
uniform float vignette = 0.42;
uniform float hurt = 0.0;     // 0 well, 1 nearly dead: the edges close in, red
uniform float levels = 31.0;

const int BAYER[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float grey = dot(c, vec3(0.3, 0.59, 0.11));
	// Tint the lights by how bright they are, the darks by what's left
	c = c * mix(vec3(1.0), gain, smoothstep(0.02, 0.4, grey)) + lift * (1.0 - smoothstep(0.0, 0.35, grey));
	vec2 q = (SCREEN_UV - 0.5) * vec2(1.0, 0.92);
	float far = smoothstep(0.30, 0.78, length(q));
	float pulse = 0.85 + 0.15 * sin(TIME * 5.0);
	c *= 1.0 - far * (vignette + hurt * 0.35 * pulse);
	c.r += far * hurt * 0.16 * pulse;
	ivec2 p = ivec2(SCREEN_UV / SCREEN_PIXEL_SIZE) % 4;
	float d = (float(BAYER[p.y * 4 + p.x]) + 0.5) / 16.0 - 0.5;
	COLOR = vec4(floor(c * levels + 0.5 + d * 0.9) / levels, 1.0);
}
