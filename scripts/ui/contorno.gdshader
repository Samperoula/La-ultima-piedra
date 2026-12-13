shader_type canvas_item;
render_mode unshaded;
// Contorno claro alrededor de Cantuña para que se vea en los niveles oscuros.
uniform vec4 color : source_color = vec4(0.95, 0.85, 0.65, 1.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	float a = texture(TEXTURE, UV + vec2(px.x, 0.0)).a;
	a = max(a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a);
	a = max(a, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
	a = max(a, texture(TEXTURE, UV - vec2(0.0, px.y )).a);
	if (c.a < 0.1 && a > 0.1) {
		COLOR = color;
	} else {
		COLOR = c;
	}
}
