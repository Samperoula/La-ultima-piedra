extends CanvasLayer
## Caja de diálogo con retrato, efecto máquina de escribir y opciones.
## Uso (desde cualquier script):
##   await Juego.decir([["Fraile", "Mañana vence el plazo."], ["Cantuña", "..."]])
##   var i = await Juego.preguntar("Diablo", "¿Firmas?", ["Firmar", "Dudar"])

signal avanzar

const VELOCIDAD := 45.0  ## letras por segundo

var panel := Panel.new()
var retrato := ColorRect.new()
var inicial := Label.new()
var cara := TextureRect.new()  ## Retrato (cabeza del sprite del personaje, ampliada)

## Retratos: personaje → [sprite, región de la cabeza]. Arte puede poner aquí retratos dibujados.
const RETRATOS := {
	"Cantuña": [preload("res://resources/referencia/dialogo_cantuna.png"), Rect2(4, 4, 68, 63)],
	"Fraile": [preload("res://resources/referencia/fraile.png"), Rect2(4, 4, 68, 63)],
	"Hombre elegante": [preload("res://resources/personajes/elegante.png"), Rect2(0, 0, 16, 16)],
	"Diablo": [preload("res://resources/personajes/elegante.png"), Rect2(0, 0, 16, 16)],
	"Lucifer": [preload("res://resources/personajes/elegante.png"), Rect2(0, 0, 16, 16)],
	"Obrero": [preload("res://resources/personajes/obrero.png"), Rect2(0, 0, 16, 16)],
	"Capataz": [preload("res://resources/personajes/capataz.png"), Rect2(0, 0, 24, 24)],
	"Alma en pena": [preload("res://resources/personajes/alma.png"), Rect2(0, 0, 16, 16)],
	"Escribano": [preload("res://resources/personajes/escribano.png"), Rect2(0, 0, 16, 16)],
}
var nombre := Label.new()
var texto := Label.new()
var indicador := Label.new()
var opciones_caja := VBoxContainer.new()

var _activo := false
var _escribiendo := false
var _opciones: Array = []
var _seleccion := 0
var _rechazo := -1


func _ready() -> void:
	layer = 60  # por encima del fundido (50): los diálogos se leen aunque la pantalla esté negra
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS

	panel.position = Vector2(8, 266)
	panel.size = Vector2(624, 88)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.05, 0.03, 0.04, 0.94)
	estilo.border_color = Color(0.75, 0.6, 0.35)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", estilo)
	add_child(panel)

	retrato.position = Vector2(10, 12)
	retrato.size = Vector2(64, 64)
	panel.add_child(retrato)
	inicial.set_anchors_preset(Control.PRESET_FULL_RECT)
	inicial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inicial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inicial.add_theme_font_size_override("font_size", 32)
	retrato.add_child(inicial)
	cara.set_anchors_preset(Control.PRESET_FULL_RECT)
	cara.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cara.stretch_mode = TextureRect.STRETCH_SCALE
	cara.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	retrato.add_child(cara)

	nombre.position = Vector2(86, 6)
	nombre.add_theme_font_size_override("font_size", 12)
	nombre.add_theme_color_override("font_color", Color(0.95, 0.75, 0.4))
	panel.add_child(nombre)

	texto.position = Vector2(86, 24)
	texto.size = Vector2(526, 58)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.add_theme_font_size_override("font_size", 12)
	panel.add_child(texto)

	opciones_caja.position = Vector2(400, 6)
	opciones_caja.add_theme_constant_override("separation", 0)
	panel.add_child(opciones_caja)

	indicador.text = "»"
	indicador.position = Vector2(604, 68)
	indicador.add_theme_font_size_override("font_size", 10)
	panel.add_child(indicador)


func mostrar(lineas: Array) -> void:
	await _abrir()
	for linea in lineas:
		var quien := ""
		var contenido := ""
		if linea is Array:
			quien = linea[0]
			contenido = linea[1]
		else:
			contenido = str(linea)
		await _escribir(quien, contenido)
		await avanzar
	cerrar()


func preguntar(quien: String, contenido: String, opciones: Array, rechazo := -1, limite := 0.0) -> int:
	await _abrir()
	_opciones = opciones
	_seleccion = 0 if rechazo < 0 else clampi(rechazo, 0, opciones.size() - 1)
	_rechazo = rechazo
	_dibujar_opciones()
	var reloj: Timer
	if limite > 0:
		_escribir(quien, contenido, true)
		reloj = Timer.new()
		reloj.one_shot = true
		add_child(reloj)
		reloj.timeout.connect(_rechazar)
		reloj.start(limite)
	else:
		await _escribir(quien, contenido)
	indicador.visible = false
	await avanzar
	if is_instance_valid(reloj):
		reloj.queue_free()
	var elegido := _seleccion
	_opciones = []
	_dibujar_opciones()
	cerrar()
	return elegido


func _rechazar() -> void:
	if _rechazo >= 0:
		_seleccion = clampi(_rechazo, 0, _opciones.size() - 1)
	avanzar.emit()


func es_del_diablo() -> bool:
	return visible and nombre.text in ["Diablo", "Lucifer", "Hombre elegante"]


func cerrar() -> void:
	_activo = false
	_escribiendo = false
	_opciones = []
	visible = false


func _abrir() -> void:
	visible = true
	await get_tree().process_frame  # evita que la tecla que abrió el diálogo lo avance
	_activo = true


func _escribir(quien: String, contenido: String, instantaneo := false) -> void:
	nombre.text = quien
	var color: Color = Datos.PERSONAJES.get(quien, Datos.PERSONAJES[""])
	retrato.color = color
	retrato.visible = quien != ""
	cara.visible = RETRATOS.has(quien)
	if cara.visible:
		var atlas := AtlasTexture.new()
		atlas.atlas = RETRATOS[quien][0]
		atlas.region = RETRATOS[quien][1]
		cara.texture = Aspecto.textura("retrato_" + quien.to_lower().replace(" ", "_").replace("ñ", "n"), atlas)
		cara.modulate = Color(1, 0.6, 0.6) if quien in ["Diablo", "Lucifer"] else Color.WHITE
	inicial.text = quien.substr(0, 1) if quien != "" and not cara.visible else ""
	var x := 86 if quien != "" else 14
	nombre.position.x = x
	texto.position.x = x
	texto.size.x = (526 if quien != "" else 598) - (200 if not _opciones.is_empty() else 0)
	texto.text = contenido
	texto.visible_ratio = 1.0 if instantaneo else 0.0
	indicador.visible = false
	if instantaneo:
		return
	_escribiendo = true
	var duracion := maxf(contenido.length() / VELOCIDAD, 0.05)
	var t := create_tween()
	t.tween_property(texto, "visible_ratio", 1.0, duracion)
	var ultimo := 0
	while _escribiendo and texto.visible_ratio < 1.0:
		var n := texto.visible_characters
		if n - ultimo >= 3:
			ultimo = n
			Sonido.tocar("texto", 0.9 if quien == "" else (0.7 if quien in ["Diablo", "Lucifer", "Capataz"] else 1.1))
		await get_tree().process_frame
	t.kill()
	texto.visible_ratio = 1.0
	_escribiendo = false
	indicador.visible = true


func _dibujar_opciones() -> void:
	for hijo in opciones_caja.get_children():
		hijo.queue_free()
	for i in _opciones.size():
		var l := Label.new()
		l.custom_minimum_size.x = 205
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 11)
		if i == _seleccion:
			l.text = "> " + str(_opciones[i])
			l.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
		else:
			l.text = "   " + str(_opciones[i])
		opciones_caja.add_child(l)
	opciones_caja.position = Vector2(624 - 12 - 205, 10)
	if not _opciones.is_empty():
		texto.size.x = 310


func _process(_delta: float) -> void:
	if not _activo:
		return
	if not _opciones.is_empty() and not _escribiendo:
		if Input.is_action_just_pressed("izquierda"):
			_seleccion = wrapi(_seleccion - 1, 0, _opciones.size())
			_dibujar_opciones()
		elif Input.is_action_just_pressed("derecha"):
			_seleccion = wrapi(_seleccion + 1, 0, _opciones.size())
			_dibujar_opciones()
	if Input.is_action_just_pressed("defender") and not _opciones.is_empty() and not _escribiendo:
		_rechazar()
		return
	if Input.is_action_just_pressed("aceptar"):
		if _escribiendo:
			_escribiendo = false  # mostrar todo el texto de golpe
		else:
			avanzar.emit()
