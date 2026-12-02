shader_type canvas_item;
// M019 selective-colour noir: the world drawn so far (lit by the game's own
// lights) is drained of its colour towards a cold near-monochrome, except
// where the mask says otherwise:
//   mask.r  artificial light (the game's own lights, drawn with their own
//           textures, falloff and energy): colour comes back with the light;
//   mask.b  people and cars: a measured share of their colour, everywhere;
//   mask.g  blood: always its own red, whatever the light.
// `base_sat` is the colour left away from the light (low at night, nearly
// all of it by day); `intensity` 0 is the original rendering.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D mask_tex : filter_linear;
uniform float base_sat = 0.1;
uniform float intensity = 1.0;
uniform float light_gain = 1.6;
uniform vec3 cold = vec3(0.93, 0.98, 1.08);
// At night the ambient light is dim: what shines far brighter than it - lit
// windows, neon, the marquee's bulbs - is a light itself and keeps its colour
// (0 by day, when everything is bright).
uniform float emissive = 1.0;

void fragment() {
	vec3 c = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	vec4 m = texture(mask_tex, SCREEN_UV);
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	float lit = clamp(m.r * light_gain, 0.0, 1.0);
	float sat = mix(base_sat, 1.0, lit * lit * (3.0 - 2.0 * lit));
	sat = max(sat, clamp(m.b, 0.0, 1.0));
	float vmax = max(c.r, max(c.g, c.b));
	sat = max(sat, smoothstep(0.42, 0.78, vmax) * emissive);
	float blood = clamp(m.g, 0.0, 1.0);
	sat = max(sat, blood);
	vec3 grey = vec3(lum) * mix(cold, vec3(1.0), sat);
	vec3 graded = mix(grey, c, sat);
	// blood stays red: a touch more of its red where the night's blue would bury it
	graded = mix(graded, graded * vec3(1.45, 0.88, 0.88), blood * (1.0 - base_sat) * 0.8);
	COLOR = vec4(mix(c, graded, intensity), 1.0);
}
