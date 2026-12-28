shader_type spatial;
// Matière commune à tous les modèles voxel. COLOR.a = ombre des creux, UV.x = lumineux, UV.y = métal.
instance uniform vec4 teinte : source_color = vec4(1.0, 1.0, 1.0, 0.0);   // rgb = couleur, a = force (gelé, acide, pétrole)
instance uniform float eclat = 0.0;                                       // éclair blanc quand l'engin est touché
instance uniform float lueur = 1.0;                                       // 0 = lampes éteintes (remorque en panne)

varying float force_lum;

void vertex() {
	force_lum = lueur;
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
}

void fragment() {
	vec3 c = COLOR.rgb * mix(0.42, 1.0, COLOR.a);
	c = mix(c, teinte.rgb, teinte.a);
	ALBEDO = mix(c, vec3(1.0, 0.98, 0.92), eclat * 0.8);
	AO = mix(0.5, 1.0, COLOR.a);
	METALLIC = UV.y * 0.45;
	ROUGHNESS = mix(0.86, 0.42, UV.y);
	SPECULAR = 0.35;
	EMISSION = COLOR.rgb * UV.x * 1.25 * force_lum * (1.0 - teinte.a) + vec3(1.0, 0.95, 0.85) * eclat * 0.55;
}
