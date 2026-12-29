shader_type spatial;
render_mode depth_draw_never, depth_test_disabled, specular_disabled, shadows_disabled, cull_front;
// Marques au sol, dessinées en pixels calés sur la grille du monde. Chaque marque est une boîte : on retrouve le point du sol
// derrière chaque pixel, pour que la marque suive les marches. Les véhicules, plus hauts que le sol, ne sont pas peints.
// INSTANCE_CUSTOM : x = forme (0 disque, 1 anneau, 2 rectangle, 3 flaque), y = réglage, z = lumière, w = instant de création (traces)
uniform sampler2D profondeur : hint_depth_texture, filter_nearest;
uniform sampler2D relief : filter_nearest, repeat_enable;
uniform float grain = 2.5;
uniform float temps = 0.0;
uniform float duree = 0.0;      // 0 : pas d'effacement
varying flat vec2 centre;
varying flat vec2 ax;
varying flat vec2 az;
varying flat vec4 regl;

float sol(vec2 p) { return texelFetch(relief, ivec2(mod(floor(p / 12.0), 256.0)), 0).r; }

void vertex() {
	centre = MODEL_MATRIX[3].xz * 10.0;
	ax = MODEL_MATRIX[0].xz * 10.0;
	az = MODEL_MATRIX[2].xz * 10.0;
	regl = INSTANCE_CUSTOM;
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
}

void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(profondeur, SCREEN_UV).r, 1.0);
	vec3 monde = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz * 10.0;
	if (monde.y > max(sol(monde.xz + 0.7), sol(monde.xz - 0.7)) + 1.4) discard;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec2 p = (floor(monde.xz / grain) + 0.5) * grain;
	vec2 d = p - centre;
	vec2 uv = vec2(dot(d, ax) / dot(ax, ax), dot(d, az) / dot(az, az)) * 2.0;
	float l = length(uv), a = COLOR.a, forme = regl.x;
	vec3 c = COLOR.rgb;
	if (forme < 0.5) {
		if (l > 1.0) discard;
		a *= mix(1.0, 1.0 - l * l, regl.y);
	} else if (forme < 1.5) {
		if (l > 1.0 || l < 1.0 - regl.y) discard;
	} else if (forme < 2.5) {
		if (abs(uv.x) > 1.0 || abs(uv.y) > 1.0) discard;
	} else {
		float an = atan(uv.y, uv.x);
		float bord = 0.80 + 0.10 * sin(an * 3.0 + regl.y) + 0.07 * sin(an * 5.0 - regl.y * 2.3) + 0.04 * sin(an * 9.0 + regl.y * 5.1);
		if (l > bord) discard;
		c = l > bord - 0.12 ? c * 1.5 + 0.02 : c;                      // liseré
		vec2 q = uv - vec2(-0.28, -0.30);
		c += (length(q * vec2(1.0, 1.7)) < 0.17 ? 0.22 : 0.0) * (0.4 + c);   // reflet
	}
	if (duree > 0.0) a *= clamp(1.0 - (temps - regl.w) / duree, 0.0, 1.0);
	ALBEDO = c;
	EMISSION = c * regl.z;
	ALPHA = a;
	ROUGHNESS = 1.0;
}
