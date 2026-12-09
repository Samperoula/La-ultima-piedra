extends Control
## Intro: lluvia, la frase de la leyenda y el título. E para empezar.

var muestra_hud := false

var texto := Label.new()
var titulo := Label.new()
var subtitulo := Label.new()
var pulsa := Label.new()
var _listo := false
var _tween: Tween


func _ready() -> void:
	size = Vector2(640, 360)
	var fondo := ColorRect.new()
	fondo.color = Color(0.01, 0.01, 0.03)
	fondo.size = size
	add_child(fondo)

	var lluvia := CPUParticles2D.new()
	lluvia.position = Vector2(340, -10)
	lluvia.amount = 220
	lluvia.lifetime = 0.9
	lluvia.preprocess = 1.0
	lluvia.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	lluvia.emission_rect_extents = Vector2(380, 1)
	lluvia.direction = Vector2(-0.15, 1)
	lluvia.spread = 0
	lluvia.gravity = Vector2.ZERO
	lluvia.initial_velocity_min = 380
	lluvia.initial_velocity_max = 460
	lluvia.scale_amount_min = 1
	lluvia.scale_amount_max = 1
	lluvia.color = Color(0.5, 0.55, 0.7, 0.45)
	var gota := GradientTexture2D.new()
	gota.width = 1
	gota.height = 7
	lluvia.texture = gota
	add_child(lluvia)

	for l in [texto, titulo, subtitulo, pulsa]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(640, 40)
		l.modulate.a = 0
		add_child(l)
	texto.position.y = 150
	texto.size.y = 60
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.add_theme_font_size_override("font_size", 14)
	texto.add_theme_color_override("font_color", Color(0.8, 0.78, 0.72))
	texto.text = "Quito, 1574.\nDicen que el atrio de San Francisco no lo construyeron manos humanas…"

	titulo.position.y = 120
	titulo.text = "LA ÚLTIMA PIEDRA"
	titulo.add_theme_font_size_override("font_size", 40)
	titulo.add_theme_color_override("font_color", Color(0.85, 0.15, 0.1))
	titulo.add_theme_color_override("font_outline_color", Color.BLACK)
	titulo.add_theme_constant_override("outline_size", 6)

	subtitulo.position.y = 172
	subtitulo.text = "La leyenda de Cantuña"
	subtitulo.add_theme_font_size_override("font_size", 14)
	subtitulo.add_theme_color_override("font_color", Color(0.8, 0.7, 0.55))

	pulsa.position.y = 270
	pulsa.text = "Presiona E para comenzar"
	pulsa.add_theme_font_size_override("font_size", 12)
	_secuencia()
	Sonido.ambiente("intro")
	get_tree().create_timer(1.5).timeout.connect(func(): Sonido.tocar("trueno"))


func _secuencia() -> void:
	_tween = create_tween()
	var t := _tween
	t.tween_property(texto, "modulate:a", 1.0, 1.2)
	t.tween_interval(17.5)
	t.tween_property(texto, "modulate:a", 0.0, 0.8)
	t.tween_property(titulo, "modulate:a", 1.0, 1.0)
	t.parallel().tween_property(subtitulo, "modulate:a", 1.0, 1.5)
	t.tween_interval(8.0)
	t.tween_callback(func(): _listo = true)
	t.tween_property(pulsa, "modulate:a", 1.0, 0.5)


func _process(_delta: float) -> void:
	if _listo:
		pulsa.modulate.a = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 250.0)
	if Input.is_action_just_pressed("aceptar") and not Juego.en_transicion:
		if _listo:
			Juego.cambiar_escena(Datos.NIVEL_1)
		else:
			# saltar la intro
			_tween.kill()
			texto.modulate.a = 0
			titulo.modulate.a = 1
			subtitulo.modulate.a = 1
			pulsa.modulate.a = 1
			_listo = true
