extends CanvasLayer
## Reproducción y presentación de conversaciones. Los niveles deciden sus consecuencias.

signal avanzar

const VELOCIDAD := 37.0  ## Letras por segundo (más bajo = más lento)
const RETRATOS := {
	"Cantuña": [preload("res://resources/Export/Ui/dialogo/Cantuña perfil.png"), Rect2(6, 6, 52, 52)],
	"Fraile": [preload("res://resources/Export/Ui/dialogo/Fraile perfil.png"), Rect2(6, 6, 52, 52)],
	"Hombre elegante": [preload("res://resources/Export/Ui/dialogo/Diablo perfil.png"), Rect2(6, 6, 52, 52)],
	"Diablo": [preload("res://resources/Export/Ui/dialogo/Diablo perfil.png"), Rect2(6, 6, 52, 52)],
	"Lucifer": [preload("res://resources/Export/Ui/dialogo/Diablo perfil.png"), Rect2(6, 6, 52, 52)],
	"Carta": [preload("res://resources/letter.png"), Rect2(0, 0, 16, 16)],
	"Contrato": [preload("res://resources/letter.png"), Rect2(0, 0, 16, 16)],
	"Obrero": [preload("res://resources/personajes/obrero.png"), Rect2(0, 0, 16, 16)],
	"Capataz": [preload("res://resources/Export/Enemigo con latigo y cabeza/Enemigo con látigo y cabeza.png"), Rect2(0, 0, 16, 17)],
	"Alma en pena": [preload("res://resources/personajes/alma.png"), Rect2(0, 0, 16, 16)],
	"Escribano": [preload("res://resources/personajes/escribano.png"), Rect2(0, 0, 16, 16)],
}

var panel := Panel.new()
var retrato := ColorRect.new()	
var inicial := Label.new()
var cara := TextureRect.new()
var nombre := Label.new()
var texto := Label.new()
var indicador := Label.new()
var opciones_caja := VBoxContainer.new()
var _botones: Array[Button] = []
var _activo := false
var _escribiendo := false
var _seleccion := 0


func _ready() -> void:
	layer = 60
	hide()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.055, 0.043, 0.041, 0.97)
	estilo.border_color = Color(0.66, 0.53, 0.32)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", estilo)
	add_child(panel)

	retrato.position = Vector2(12, 14)
	retrato.size = Vector2(46, 46)
	retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(retrato)
	retrato.add_child(inicial)
	inicial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inicial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inicial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inicial.add_theme_font_size_override("font_size", 18)
	retrato.add_child(cara)
	cara.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cara.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cara.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cara.mouse_filter = Control.MOUSE_FILTER_IGNORE

	nombre.add_theme_font_size_override("font_size", 18)
	nombre.add_theme_color_override("font_color", Color(0.95, 0.77, 0.46))
	panel.add_child(nombre)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.add_theme_font_size_override("font_size", 18)
	panel.add_child(texto)

	opciones_caja.add_theme_constant_override("separation", 1)
	panel.add_child(opciones_caja)

	indicador.text = "E  »"
	indicador.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	indicador.add_theme_font_size_override("font_size", 18)
	indicador.add_theme_color_override("font_color", Color(0.8, 0.7, 0.52))
	panel.add_child(indicador)


func mostrar(lineas: Array) -> void:
	await _abrir(0)
	for linea in lineas:
		var datos := _linea(linea)
		await _escribir(datos.hablante, datos.texto)
		await avanzar
	cerrar()


func preguntar(quien: String, contenido: String, opciones: Array) -> int:
	await _abrir(opciones.size())
	await _escribir(quien, contenido)
	_seleccion = 0
	for i in opciones.size():
		var boton := Button.new()
		boton.text = str(opciones[i])
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		boton.focus_mode = Control.FOCUS_NONE
		boton.flat = true
		boton.add_theme_font_size_override("font_size", 18)
		boton.mouse_entered.connect(_seleccionar.bind(i))
		boton.pressed.connect(_elegir.bind(i))
		opciones_caja.add_child(boton)
		_botones.append(boton)
	_seleccionar(0)
	indicador.hide()
	await avanzar
	var elegida := _seleccion
	cerrar()
	return elegida


func cerrar() -> void:
	Sonido.diablo_hablando = false
	_activo = false
	_escribiendo = false
	for boton in _botones:
		opciones_caja.remove_child(boton)
		boton.queue_free()
	_botones.clear()
	hide()


func _abrir(cantidad_opciones: int) -> void:
	var pantalla := get_viewport().get_visible_rect().size
	var ancho := pantalla.x - 36.0
	var alto := 114.0
	if cantidad_opciones > 0:
		alto = 82.0 + 24.0 * cantidad_opciones
	panel.size = Vector2(ancho, alto)
	panel.position = Vector2(18, pantalla.y - alto - 18)
	indicador.position = Vector2(ancho - 62.0, alto - 24.0)
	indicador.size.x = 50.0
	opciones_caja.position = Vector2(72.0, 77.0)
	opciones_caja.size.x = ancho - 88.0
	show()
	await get_tree().process_frame
	_activo = true


func _linea(datos: Variant) -> Dictionary:
	if datos is Dictionary:
		return {"hablante": str(datos.get("hablante", "")), "texto": str(datos.get("texto", ""))}
	if datos is Array and datos.size() >= 2:
		return {"hablante": str(datos[0]), "texto": str(datos[1])}
	return {"hablante": "", "texto": str(datos)}


func _escribir(quien: String, contenido: String) -> void:
	nombre.text = quien
	var personaje := quien.split("  ·  ", true, 1)[0] if not quien.is_empty() else ""
	Sonido.diablo_hablando = personaje in ["Diablo", "Lucifer", "Contrato"]
	retrato.color = Datos.PERSONAJES.get(personaje, Datos.PERSONAJES[""])
	retrato.visible = quien != ""
	cara.visible = RETRATOS.has(personaje)
	if cara.visible:
		var atlas := AtlasTexture.new()
		atlas.atlas = RETRATOS[personaje][0]
		atlas.region = RETRATOS[personaje][1]
		cara.texture = atlas
		cara.modulate = Color(1, 0.75, 0.75) if quien == "Lucifer" else Color.WHITE
	inicial.text = quien.substr(0, 1) if not cara.visible else ""
	var x := 72.0 if quien != "" else 14.0
	nombre.position = Vector2(x, 9)
	texto.position = Vector2(x, 32 if quien != "" else 13)
	texto.size.x = panel.size.x - x - 16.0
	texto.text = contenido
	texto.visible_ratio = 0.0
	indicador.hide()
	_escribiendo = true
	var t := create_tween()
	t.tween_property(texto, "visible_ratio", 1.0, maxf(contenido.length() / VELOCIDAD, 0.05))
	var ultimo := 0
	while _escribiendo and texto.visible_ratio < 1.0:
		if texto.visible_characters - ultimo >= 3:
			ultimo = texto.visible_characters
			Sonido.tocar("texto", 0.75 if personaje in ["Diablo", "Lucifer", "Capataz"] else 1.0)
		await get_tree().process_frame
	t.kill()
	texto.visible_ratio = 1.0
	_escribiendo = false
	indicador.show()


func _seleccionar(indice: int) -> void:
	_seleccion = indice
	for i in _botones.size():
		var color := Color(1, 0.85, 0.48) if i == indice else Color(0.83, 0.79, 0.72)
		_botones[i].add_theme_color_override("font_color", color)
		_botones[i].add_theme_color_override("font_hover_color", color)


func _elegir(indice: int) -> void:
	_seleccion = indice
	avanzar.emit()


func _process(_delta: float) -> void:
	if not _activo:
		return
	if not _botones.is_empty():
		if Input.is_action_just_pressed("move_up"):
			_seleccionar(wrapi(_seleccion - 1, 0, _botones.size()))
		elif Input.is_action_just_pressed("move_down"):
			_seleccionar(wrapi(_seleccion + 1, 0, _botones.size()))
	if Input.is_action_just_pressed("aceptar"):
		if _escribiendo:
			_escribiendo = false
		else:
			avanzar.emit()
