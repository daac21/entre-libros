shader_type canvas_item;
// Convierte la parte "no escrita" del mundo en un boceto a lápiz.
// sketch_start: coordenada X del mundo donde empieza el boceto.
// strength: 1.0 = boceto completo, 0.0 = todo a color (se animará al recuperar páginas).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float sketch_start = 2850.0;
uniform float blend_width = 220.0;
uniform float cam_x = 0.0;
uniform float view_w = 1280.0;
uniform float strength = 1.0;

float lum(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec4 c = textureLod(screen_tex, uv, 0.0);
	float world_x = cam_x + (uv.x - 0.5) * view_w;
	float t = smoothstep(sketch_start - blend_width, sketch_start + blend_width, world_x) * strength;
	if (t <= 0.001) {
		COLOR = c;
	} else {
		vec2 px = SCREEN_PIXEL_SIZE * 1.5;
		float l = lum(c.rgb);
		float lu = lum(textureLod(screen_tex, uv + vec2(0.0, -px.y), 0.0).rgb);
		float ld = lum(textureLod(screen_tex, uv + vec2(0.0, px.y), 0.0).rgb);
		float ll = lum(textureLod(screen_tex, uv + vec2(-px.x, 0.0), 0.0).rgb);
		float lr = lum(textureLod(screen_tex, uv + vec2(px.x, 0.0), 0.0).rgb);
		float edge = abs(lu - ld) + abs(ll - lr);
		float line = smoothstep(0.05, 0.18, edge);
		vec3 paper = mix(vec3(0.62, 0.58, 0.52), vec3(0.97, 0.94, 0.86), clamp(l * 1.8, 0.0, 1.0));
		vec3 sk = mix(paper, vec3(0.16, 0.15, 0.18), line);
		COLOR = vec4(mix(c.rgb, sk, t), 1.0);
	}
}
