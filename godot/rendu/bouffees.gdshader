shader_type spatial;
render_mode specular_disabled, skip_vertex_transform, shadows_disabled;
// Poussière, fumée, feu… en cubes. Chaque cube est écrit une seule fois, à sa naissance : tout son mouvement est calculé ici, par la carte graphique.
// La matrice de l'instance ne sert pas de matrice, elle range les valeurs de départ :
//   colonne 0 : vitesse (x, y, hauteur)      colonne 1 : rayon, croissance, durée de vie
//   colonne 2 : hasard, instant de naissance, sorte      origine : le point de départ
// INSTANCE_CUSTOM : x = numéro dans la grappe (-1 : cube seul), y = force (poussière), z = hauteur de départ au-dessus du sol
uniform float temps = 0.0;
uniform float vent = 13.2;
const float V = 0.1;
const vec3 SABLE[4] = { vec3(0.851, 0.604, 0.345), vec3(0.812, 0.545, 0.286), vec3(0.886, 0.659, 0.408), vec3(0.769, 0.498, 0.259) };
const vec3 FEU[5] = { vec3(1.0, 0.965, 0.812), vec3(1.0, 0.831, 0.353), vec3(1.0, 0.604, 0.180), vec3(0.941, 0.337, 0.102), vec3(0.659, 0.157, 0.059) };
const vec3 FUMEE[3] = { vec3(0.420, 0.341, 0.294), vec3(0.341, 0.275, 0.239), vec3(0.502, 0.416, 0.353) };
const vec3 GIVRE[3] = { vec3(0.894, 0.980, 1.0), vec3(0.706, 0.925, 1.0), vec3(0.518, 0.831, 0.957) };
const vec3 ACIDE[3] = { vec3(0.847, 1.0, 0.353), vec3(0.651, 0.878, 0.180), vec3(0.486, 0.722, 0.122) };
const vec3 VIOLET[3] = { vec3(0.690, 0.416, 0.847), vec3(0.541, 0.298, 0.706), vec3(0.427, 0.329, 0.475) };
varying flat float lum;
varying flat vec3 teint;

void vertex() {
	vec3 vit = MODEL_MATRIX[0].xyz, b = MODEL_MATRIX[1].xyz, d = MODEL_MATRIX[2].xyz, o = MODEL_MATRIX[3].xyz;
	float h = d.x, age = temps - d.y, f = age / max(b.z, 0.001), t = 0.0;
	int sorte = int(d.z + 0.5), k = int(h * 7.0);
	float r = b.x + b.y * age;
	lum = 0.0;
	teint = vec3(0.090, 0.063, 0.051);
	if (sorte == 0) { t = min(r, 24.0) * 0.55 * min(1.0, f * 8.0 + 0.3) * (1.0 - f) * (0.6 + INSTANCE_CUSTOM.y); teint = SABLE[k % 4]; }
	else if (sorte == 1) { t = min(r, 42.0) * 0.8 * (1.0 - f * f); teint = FEU[clamp(int(f * 5.0 + fract(h)), 0, 4)]; lum = 1.1 * (1.0 - f); }
	else if (sorte == 2) { t = min(r, 30.0) * 0.62 * min(1.0, f * 6.0 + 0.4) * (1.0 - f); teint = FUMEE[k % 3]; }
	else if (sorte == 3) { t = r * 1.7; teint = FEU[f < 0.5 ? 0 : 1]; lum = 2.5; }
	else if (sorte == 4) { t = r * 0.7 * (1.0 - f); teint = GIVRE[k % 3]; lum = 0.4; }
	else if (sorte == 5) { t = r * 0.75 * (1.0 - f); teint = ACIDE[k % 3]; lum = 0.5; }
	else if (sorte == 6) { t = r * 0.8 * (1.0 - f); teint = VIOLET[k % 3]; lum = 0.25; }
	else if (sorte == 7) { t = r * 0.7 * (1.0 - f); teint = ACIDE[1 + k % 2] * 0.8; }
	else t = r * 0.8 * (1.0 - f);
	float e = (1.0 - exp(-1.8 * age)) / 1.8;            // l'air freine, puis le vent emporte
	vec2 p = vec2(vent * age + (vit.x - vent) * e, vit.y * e);
	float z = INSTANCE_CUSTOM.z + vit.z * age, i = INSTANCE_CUSTOM.x;
	if (i > -0.5) {                                      // une grosse bouffée : une grappe de trois cubes
		h += i * 2.1;
		p += vec2(cos(h), sin(h)) * r * 0.35;
		z += i * r * 0.18;
		t *= 0.75 - i * 0.12;
		if (i < 0.5) teint = mix(teint, vec3(1.0), 0.12);
	}
	if (age < 0.0 || f >= 1.0 || t < 0.3) t = 0.0;
	teint = mix(teint / 12.92, pow((teint + 0.055) / 1.055, vec3(2.4)), step(0.04045, teint));
	mat3 m = mat3(vec3(cos(h), 0.0, -sin(h)), vec3(0.0, 1.0, 0.0), vec3(sin(h), 0.0, cos(h)));
	vec3 monde = o + vec3(p.x, max(z, t * 0.5), p.y) * V + m * VERTEX * t * V;
	VERTEX = (VIEW_MATRIX * vec4(monde, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(m * NORMAL, 0.0)).xyz;
}

void fragment() {
	ALBEDO = teint;
	EMISSION = teint * lum;
	ROUGHNESS = 1.0;
}
