shader_type spatial;
render_mode specular_disabled;
// Sable en terrasses de blocs, et la route ensablée. 1 unité de jeu = 0,1 m.
uniform vec3 sable1 : source_color = vec3(0.835, 0.525, 0.275);
uniform vec3 sable2 : source_color = vec3(0.790, 0.480, 0.245);
uniform vec3 sable3 : source_color = vec3(0.875, 0.580, 0.320);
uniform vec3 asphalte : source_color = vec3(0.420, 0.290, 0.205);
uniform vec3 bande : source_color = vec3(0.900, 0.760, 0.520);
uniform float bloc = 6.0;
varying vec3 monde;

float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float bruit(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
float niveau(vec2 c) {
	return floor((bruit(c * 0.022 + 7.0) * 0.62 + bruit(c * vec2(0.03, 0.075) + 40.0) * 0.38) * 9.0);
}
float route(float x) { return 420.0 * sin(x / 1300.0) + 160.0 * sin(x / 470.0); }

void vertex() { monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 10.0; }

void fragment() {
	vec2 c = floor(monde.xz / bloc);
	float n = niveau(c), g = h1(c);
	float k = mod(n, 3.0);
	vec3 col = mix(sable1, mix(sable3, sable2, step(1.5, k)), step(0.5, k));
	float nord = niveau(c + vec2(-1, -1)), sud = niveau(c + vec2(1, 1));
	col *= n > nord ? 1.13 : 1.0;                 // arête au soleil
	col *= sud < n ? 0.80 : 1.0;                  // face à l'ombre
	col *= 0.965 + 0.07 * g;
	col *= g > 0.9945 ? 0.62 : 1.0;               // cailloux
	// la route
	float q = abs(c.y * bloc - route(c.x * bloc)) + (bruit(c * 0.16) - 0.5) * 22.0;
	float usure = bruit(c * 0.09 + 90.0);
	float r = q < 60.0 ? 1.0 : (q < 74.0 ? 0.45 : 0.0);
	col = mix(col, asphalte * (0.92 + 0.16 * g), r * mix(0.62, 0.95, step(0.36, usure)));
	float m = abs(monde.z - route(c.x * bloc));
	col = mix(col, bande, step(m, 4.0) * step(mod(c.x * bloc, 78.0), 36.0) * step(0.42, usure) * 0.75);
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
