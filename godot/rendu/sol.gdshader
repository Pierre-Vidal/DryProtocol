shader_type spatial;
render_mode specular_disabled;
// Sable en blocs, roche des falaises, et route de goudron. 1 unité de jeu = 0,1 m.
uniform vec3 sable1 : source_color = vec3(0.835, 0.525, 0.275);
uniform vec3 sable2 : source_color = vec3(0.790, 0.480, 0.245);
uniform vec3 sable3 : source_color = vec3(0.875, 0.580, 0.320);
uniform vec3 roche1 : source_color = vec3(0.530, 0.235, 0.130);
uniform vec3 roche2 : source_color = vec3(0.430, 0.175, 0.100);
uniform vec3 roche3 : source_color = vec3(0.635, 0.315, 0.175);
uniform vec3 asphalte : source_color = vec3(0.125, 0.112, 0.110);
uniform vec3 bande : source_color = vec3(0.900, 0.760, 0.520);
uniform vec3 acide : source_color = vec3(0.560, 0.860, 0.100);
uniform vec3 givre : source_color = vec3(0.800, 0.900, 0.950);
uniform sampler2D relief : filter_nearest, repeat_enable;
uniform float bloc = 6.0;
uniform float blocs = 256.0;                   // blocs par côté dans la texture du relief
uniform bool grande_route = true;
varying vec3 monde;
varying vec3 face;

float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float bruit(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
float route(float x) { return 420.0 * sin(x / 1300.0) + 160.0 * sin(x / 470.0); }

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 10.0;
	face = NORMAL;
}

void fragment() {
	vec3 q = monde - face * 0.6;                   // un peu à l'intérieur du bloc
	vec2 c = floor(q.xz / bloc);
	float g = h1(c), haut = step(0.5, face.y);
	float sorte = texelFetch(relief, ivec2(mod(floor(q.xz / 12.0), blocs)), 0).g;
	// le sable : grandes taches, et un ton par marche
	float n = floor((bruit(c * 0.022 + 7.0) * 0.62 + bruit(c * vec2(0.03, 0.075) + 40.0) * 0.38) * 9.0);
	float k = mod(n, 3.0);
	vec3 col = mix(sable1, mix(sable3, sable2, step(1.5, k)), step(0.5, k));
	float etage = floor(monde.y / 6.0 + 0.01);
	col *= 1.0 + clamp(etage, -8.0, 12.0) * 0.018;
	col *= mix(0.86, 1.0, haut);
	// la roche : des couches de couleurs, comme un canyon
	float couche = mod(floor(q.y / 6.0) + floor(bruit(c * 0.05) * 2.0), 5.0);
	vec3 r3 = couche < 1.0 ? roche2 : (couche < 3.0 ? roche1 : (couche < 4.0 ? roche3 : roche1 * 0.9));
	col = mix(col, mix(r3, mix(roche1, roche3, 0.35 + 0.65 * step(0.45, bruit(c * 0.11))), haut * 0.8), step(1.5, sorte) * step(sorte, 2.5));
	// autour des maisons : les rigoles d'acide et le givre
	float ac = step(2.5, sorte) * step(sorte, 3.5);
	col = mix(col, acide * (0.85 + 0.35 * step(0.55, bruit(c * 0.13 + vec2(TIME * 0.5, 0.0)))), ac);
	col = mix(col, givre, step(3.5, sorte) * (0.55 + 0.4 * step(0.4, bruit(c * 0.2))));
	EMISSION = acide * 0.45 * ac;
	// le goudron, usé et un peu ensablé
	float usure = bruit(c * 0.09 + 90.0);
	float dessus = mix(0.80, 0.97, step(0.24, usure));
	float r2 = sorte > 1.5 ? 0.0 : step(0.25 + 0.5 * bruit(c * 0.35), sorte);
	col = mix(col, asphalte * (0.92 + 0.16 * bruit(c * 0.4 + 11.0)), r2 * dessus);
	col = mix(col, bande, step(1.2, sorte) * step(sorte, 1.5) * step(0.36, usure) * 0.8);
	col *= 0.965 + 0.07 * g;
	col *= g > 0.9945 ? 0.62 : 1.0;               // cailloux
	if (grande_route) {
		float e = abs(c.y * bloc - route(c.x * bloc)) + (bruit(c * 0.16) - 0.5) * 22.0;
		float r = e < 60.0 ? 1.0 : (e < 74.0 ? 0.45 : 0.0);
		col = mix(col, asphalte * (0.92 + 0.16 * g), r * dessus);
		float m = abs(monde.z - route(c.x * bloc));
		col = mix(col, bande, step(m, 4.0) * step(mod(c.x * bloc, 78.0), 36.0) * step(0.42, usure) * 0.75);
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
