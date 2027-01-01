shader_type spatial;
// Matière commune à tous les modèles voxel. COLOR.a = ombre des creux, UV.x = lumineux, UV.y = métal.
instance uniform vec4 teinte : source_color = vec4(1.0, 1.0, 1.0, 0.0);   // rgb = couleur, a = force (gelé, acide, pétrole)
instance uniform float eclat = 0.0;                                       // éclair blanc quand l'engin est touché
instance uniform float lueur = 1.0;                                       // 0 = lampes éteintes (remorque en panne)

instance uniform vec4 sang = vec4(0.0);                                   // projections : devant, derrière, gauche, droite

varying float force_lum;
varying vec3 ici;
varying vec3 face;

float hasard(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }

// des taches de la taille d'un voxel, regroupées en paquets
float paquet(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hasard(i), hasard(i + vec3(1, 0, 0)), f.x), mix(hasard(i + vec3(0, 1, 0)), hasard(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hasard(i + vec3(0, 0, 1)), hasard(i + vec3(1, 0, 1)), f.x), mix(hasard(i + vec3(0, 1, 1)), hasard(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	force_lum = lueur;
	ici = VERTEX;
	face = NORMAL;
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
}

void fragment() {
	vec3 c = COLOR.rgb * mix(0.42, 1.0, COLOR.a);
	float eteint = 1.0;
	if (dot(sang, vec4(1.0)) > 0.02) {
		float a = sang.x * smoothstep(-0.6, 2.6, -ici.z) + sang.y * smoothstep(-0.6, 2.6, ici.z) + sang.z * smoothstep(-0.4, 1.3, -ici.x) + sang.w * smoothstep(-0.4, 1.3, ici.x);
		a = min(a, 1.0) * (1.0 - 0.55 * smoothstep(1.2, 4.2, ici.y));
		vec3 v = floor((ici - face * 0.05) * 10.0 + 0.001);
		float n = paquet(v * vec3(0.27, 0.15, 0.27) + 7.0) * 0.78 + hasard(v + 91.0) * 0.22;      // étiré vers le bas : ça coule
		if (n < a * 0.62 + 0.02) {
			c = mix(vec3(0.13, 0.004, 0.003), vec3(0.34, 0.012, 0.008), hasard(v + 13.0)) * mix(0.6, 1.0, COLOR.a);
			eteint = 0.25;
		}
	}
	c = mix(c, teinte.rgb, teinte.a);
	ALBEDO = mix(c, vec3(1.0, 0.98, 0.92), eclat * 0.8);
	AO = mix(0.5, 1.0, COLOR.a);
	METALLIC = UV.y * 0.45;
	ROUGHNESS = mix(0.86, 0.42, UV.y);
	SPECULAR = 0.35;
	EMISSION = COLOR.rgb * UV.x * 1.25 * force_lum * eteint * (1.0 - teinte.a) + vec3(1.0, 0.95, 0.85) * eclat * 0.55;
}
