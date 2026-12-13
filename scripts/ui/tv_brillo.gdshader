shader_type canvas_item;
// Brillo de la pantalla sobre la carcasa de la TV: un resplandor suave, sin forma definida,
// cuyo color y fuerza dependen de lo que pasa en pantalla (un rayo rojo tiñe la TV de rojo;
// una escena oscura casi no ilumina).

uniform sampler2D pantalla : filter_linear, repeat_disable;   // textura del SubViewport del juego
uniform vec4 rect_pantalla = vec4(0.07, 0.0963, 0.6425, 0.8222); // x, y, ancho, alto (UV de la TV)
uniform vec2 tam_textura = vec2(400.0, 270.0);
uniform float encendido = 0.0;       // 0 = TV apagada, 1 = encendida
uniform float intensidad = 2.2;
uniform float alcance = 60.0;        // en píxeles de la textura
uniform float redondeo = 40.0;       // esquinas muy redondeadas: sin líneas ni diagonales

// Color promedio de una zona grande de la pantalla (muy desenfocado)
vec3 zona(vec2 centro) {
	vec3 suma = vec3(0.0);
	for (int i = -1; i <= 1; i++) {
		for (int k = -1; k <= 1; k++) {
			suma += texture(pantalla, clamp(centro + vec2(float(i), float(k)) * 0.16, 0.02, 0.98)).rgb;
		}
	}
	return suma / 9.0;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	if (base.a < 0.01 || encendido <= 0.001) {
		COLOR = base;
	} else {
		vec2 px = UV * tam_textura;
		vec2 mn = rect_pantalla.xy * tam_textura;
		vec2 tam = rect_pantalla.zw * tam_textura;
		// distancia suave a un rectángulo de esquinas redondeadas (SDF): sin bordes marcados
		vec2 c = mn + tam * 0.5;
		vec2 q = abs(px - c) - (tam * 0.5 - vec2(redondeo));
		float d = max(length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - redondeo, 0.0);
		// color: mezcla suave entre el promedio general y la zona de la pantalla más cercana
		vec2 rel = clamp((px - mn) / tam, 0.0, 1.0);
		rel = mix(vec2(0.5), rel, 0.6);               // tira hacia el centro: aún más difuso
		vec3 luz = mix(zona(vec2(0.5)), zona(rel), 0.5);
		float caida = exp(-d / alcance);
		caida = caida * caida * (3.0 - 2.0 * caida); // curva suave
		COLOR = vec4(base.rgb + luz * base.rgb * 1.3 * caida * intensidad * encendido, base.a);
	}
}
