extends CanvasLayer
## Puzzle 1 (Nivel 1): ordenar las 4 piezas de los planos rotos del atrio.
## Flechas para mover el cursor, E para tomar una pieza y E otra vez para intercambiar.
## Uso: var p = preload(...).new(); add_child(p); await p.resuelto

signal resuelto

const PIEZA := Vector2i(100, 48)
const ESCALA := 1.5

var orden := [0, 1, 2, 3]   ## orden[posicion] = pieza que está ahí
var cursor := 0
var tomada := -1
var texturas: Array[Texture2D] = []
var celdas: Array[TextureRect] = []
var marcos: Array[Panel] = []
var _activo := false


func _ready() -> void:
	layer = 25
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.75)
	fondo.size = Vector2(640, 360)
	add_child(fondo)

	var titulo := Label.new()
	titulo.text = "Los planos del atrio están rotos. Ordena las piezas."
	titulo.size = Vector2(640, 20)
	titulo.position.y = 22
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 13)
	add_child(titulo)

	var ayuda := Label.new()
	ayuda.text = "Flechas: mover   ·   E: tomar / intercambiar"
	ayuda.size = Vector2(640, 20)
	ayuda.position.y = 326
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ayuda.add_theme_font_size_override("font_size", 10)
	ayuda.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	add_child(ayuda)

	_crear_texturas()
	while orden == [0, 1, 2, 3]:
		orden.shuffle()

	var tam := Vector2(PIEZA) * ESCALA
	var origen := Vector2(320, 185) - tam
	for i in 4:
		var pos := origen + Vector2(i % 2, i / 2) * (tam + Vector2(4, 4))
		var marco := Panel.new()
		marco.position = pos - Vector2(3, 3)
		marco.size = tam + Vector2(6, 6)
		add_child(marco)
		marcos.append(marco)
		var celda := TextureRect.new()
		celda.position = pos
		celda.size = tam
		celda.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		celda.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		add_child(celda)
		celdas.append(celda)
	_dibujar()
	await get_tree().process_frame
	_activo = true


func _crear_texturas() -> void:
	var plano := Aspecto.textura("planos_atrio", preload("res://resources/arte/fachada.png"))
	var mitad := plano.get_size() / 2.0
	for i in 4:
		var textura := AtlasTexture.new()
		textura.atlas = plano
		textura.region = Rect2(Vector2(i % 2, floori(i / 2.0)) * mitad, mitad)
		texturas.append(textura)


func _dibujar() -> void:
	for i in 4:
		celdas[i].texture = texturas[orden[i]]
		var e := StyleBoxFlat.new()
		e.bg_color = Color(0, 0, 0, 0)
		if i == tomada:
			e.border_color = Color(1, 0.5, 0.1)
		elif i == cursor:
			e.border_color = Color(1, 0.9, 0.4)
		else:
			e.border_color = Color(0.3, 0.25, 0.2)
		e.set_border_width_all(3)
		marcos[i].add_theme_stylebox_override("panel", e)


func _process(_delta: float) -> void:
	if not _activo:
		return
	var x := cursor % 2
	var y := cursor / 2
	if Input.is_action_just_pressed("izquierda"): x = 0
	elif Input.is_action_just_pressed("derecha"): x = 1
	elif Input.is_action_just_pressed("arriba"): y = 0
	elif Input.is_action_just_pressed("abajo"): y = 1
	cursor = y * 2 + x
	if Input.is_action_just_pressed("aceptar"):
		if tomada == -1:
			tomada = cursor
		else:
			var tmp = orden[tomada]
			orden[tomada] = orden[cursor]
			orden[cursor] = tmp
			tomada = -1
			if orden == [0, 1, 2, 3]:
				_activo = false
				_dibujar()
				await get_tree().create_timer(0.6).timeout
				resuelto.emit()
				queue_free()
				return
	_dibujar()
