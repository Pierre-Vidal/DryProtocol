shader_type spatial;
render_mode specular_disabled, depth_draw_never, shadows_disabled;
// Gros cubes translucides : gaz, bouclier
varying flat float lum;
void vertex() {
	lum = INSTANCE_CUSTOM.x;
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
}
void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * lum;
	ALPHA = COLOR.a;
}
