shader_type canvas_item;
// Par-dessus l'image : coins assombris, alerte rouge, tempête de sable
uniform float rouge = 0.0;
uniform float tempete = 0.0;
uniform float temps = 0.0;
uniform vec2 taille = vec2(1600.0, 900.0);
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float bruit(vec2 p) { vec2 i = floor(p), f = fract(p); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = floor(UV * taille / 6.0) * 6.0;
	float d = length((UV - 0.5) * vec2(1.05, 1.0));
	vec4 c = vec4(0.11, 0.05, 0.03, smoothstep(0.42, 0.85, d) * 0.55);
	c = mix(c, vec4(0.85, 0.10, 0.04, 1.0), smoothstep(0.25, 0.8, d) * rouge);
	// rafales : longues traînées de blocs
	float l = floor(p.y / 6.0), v = 260.0 + 700.0 * h1(vec2(l, 3.0));
	float t = bruit(vec2((p.x - temps * v * (0.4 + tempete)) / 210.0, l * 7.7));
	c = mix(c, vec4(1.0, 0.87, 0.68, 1.0), smoothstep(0.86, 0.9, t) * (0.07 + 0.24 * tempete));
	float nu = bruit((p - vec2(temps * 620.0, -temps * 30.0)) / vec2(330.0, 170.0)) * 0.6 + bruit((p - vec2(temps * 980.0, 0.0)) / vec2(140.0, 80.0)) * 0.4;
	c = mix(c, vec4(0.84, 0.56, 0.31, 1.0), tempete * (0.24 + 0.42 * floor(nu * 6.0) / 6.0));
	COLOR = c;
}
