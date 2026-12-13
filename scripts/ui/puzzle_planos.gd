extends CanvasLayer
## Puzzle 1 (Nivel 1): ordenar las 4 piezas de los planos rotos del atrio.
## Flechas para mover el cursor, Enter para tomar una pieza y Enter otra vez para intercambiar.
## Uso: var p = preload(...).new(); add_child(p); await p.resuelto

signal resuelto

const PIEZA := Vector2i(100, 60)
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
	var pantalla := get_viewport().get_visible_rect().size
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.75)
	fondo.size = pantalla
	add_child(fondo)

	var titulo := Label.new()
	titulo.text = "Los planos del atrio están rotos. Ordena las piezas."
	titulo.size = Vector2(pantalla.x - 36, 20)
	titulo.position = Vector2(18, 29)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 16)
	add_child(titulo)

	var ayuda := Label.new()
	ayuda.text = "Flechas: mover   ·   Enter: tomar / intercambiar"
	ayuda.size = Vector2(pantalla.x - 36, 20)
	ayuda.position = Vector2(18, pantalla.y - 52)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ayuda.add_theme_font_size_override("font_size", 14)
	ayuda.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	add_child(ayuda)

	_crear_texturas()
	while orden == [0, 1, 2, 3]:
		orden.shuffle()

	var tam := Vector2(PIEZA) * ESCALA
	var origen := pantalla / 2.0 - tam - Vector2(2, 2)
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
		celda.stretch_mode = TextureRect.STRETCH_SCALE
		add_child(celda)
		celdas.append(celda)
	_dibujar()
	await get_tree().process_frame
	_activo = true


func _crear_texturas() -> void:
	var w := PIEZA.x * 2
	var h := PIEZA.y * 2
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.86, 0.78, 0.6))
	var tinta := Color(0.25, 0.15, 0.1)
	# borde y cuadrícula de piedras del atrio
	_rect(img, Rect2i(8, 40, w - 16, h - 52), tinta)
	for x in range(8, w - 8, 12):
		_linea_v(img, x, 40, h - 12, Color(0.55, 0.45, 0.35))
	for y in range(40, h - 12, 10):
		_linea_h(img, 8, w - 8, y, Color(0.55, 0.45, 0.35))
	# fachada de la iglesia y torres
	_rect(img, Rect2i(60, 6, 80, 34), tinta)
	_rect(img, Rect2i(44, 2, 16, 38), tinta)
	_rect(img, Rect2i(140, 2, 16, 38), tinta)
	_rect(img, Rect2i(92, 20, 16, 20), tinta)
	# escalinata
	for i in 4:
		_linea_h(img, 70 - i * 6, 130 + i * 6, h - 10 + i * 2, tinta)
	# piedra marcada (la que faltará)
	_rect(img, Rect2i(98, 70, 12, 10), Color(0.7, 0.1, 0.1))
	for i in 4:
		var region := Rect2i((i % 2) * PIEZA.x, (i / 2) * PIEZA.y, PIEZA.x, PIEZA.y)
		texturas.append(ImageTexture.create_from_image(img.get_region(region)))


func _rect(img: Image, r: Rect2i, c: Color) -> void:
	_linea_h(img, r.position.x, r.end.x, r.position.y, c)
	_linea_h(img, r.position.x, r.end.x, r.end.y - 1, c)
	_linea_v(img, r.position.x, r.position.y, r.end.y, c)
	_linea_v(img, r.end.x - 1, r.position.y, r.end.y, c)


func _linea_h(img: Image, x0: int, x1: int, y: int, c: Color) -> void:
	for x in range(maxi(x0, 0), mini(x1, img.get_width())):
		if y >= 0 and y < img.get_height():
			img.set_pixel(x, y, c)


func _linea_v(img: Image, x: int, y0: int, y1: int, c: Color) -> void:
	for y in range(maxi(y0, 0), mini(y1, img.get_height())):
		if x >= 0 and x < img.get_width():
			img.set_pixel(x, y, c)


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
	if Input.is_action_just_pressed("move_left"): x = 0
	elif Input.is_action_just_pressed("move_right"): x = 1
	elif Input.is_action_just_pressed("move_up"): y = 0
	elif Input.is_action_just_pressed("move_down"): y = 1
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
				await get_tree().create_timer(0.6, false).timeout
				resuelto.emit()
				queue_free()
				return
	_dibujar()
