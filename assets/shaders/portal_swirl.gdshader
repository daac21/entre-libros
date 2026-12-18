shader_type canvas_item;
// Transición 2D -> 3D: la imagen se retuerce hacia el libro y se llena de luz.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec2 center = vec2(0.5, 0.5);
uniform float aspect = 1.78;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - center;
	d.x *= aspect;
	float r = length(d);
	float falloff = smoothstep(1.3, 0.0, r);
	float ang = amount * 9.0 * falloff * falloff;
	float s = sin(ang);
	float c = cos(ang);
	vec2 rd = vec2(d.x * c - d.y * s, d.x * s + d.y * c);
	rd *= (1.0 - 0.55 * amount * falloff);
	rd.x /= aspect;
	vec2 suv = center + rd;
	float ca = 0.012 * amount * falloff;
	vec3 col;
	col.r = textureLod(screen_tex, suv + vec2(ca, 0.0), 0.0).r;
	col.g = textureLod(screen_tex, suv, 0.0).g;
	col.b = textureLod(screen_tex, suv - vec2(ca, 0.0), 0.0).b;
	float glow = smoothstep(0.6, 0.0, r) * amount;
	col = mix(col, vec3(1.0, 0.95, 0.85), clamp(glow * glow * 1.3, 0.0, 1.0));
	COLOR = vec4(col, 1.0);
}
