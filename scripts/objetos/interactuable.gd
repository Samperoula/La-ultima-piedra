@tool
extends Area2D
## Algo con lo que Cantuña puede interactuar (presionando Enter/Espacio/Z/E cerca).
## - Si solo debe decir algo, llena "lineas" desde el Inspector ("Quien: texto").
## - Si debe hacer algo especial, conecta la señal "interactuado" en el script del nivel.

signal interactuado(id: String)

@export var id := ""
@export var radio := 14.0:
	set(v):
		radio = v
		queue_redraw()
@export_multiline var lineas: PackedStringArray = []
@export var activo := true
@export var aviso := "Interactuar"

var _jugador_cerca := false
var _marca: Label


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	collision_layer = 2
	collision_mask = 1
	add_to_group("interactuable")
	var forma := CircleShape2D.new()
	forma.radius = radio
	var col := CollisionShape2D.new()
	col.shape = forma
	add_child(col)

	_marca = Label.new()
	_marca.text = aviso
	_marca.add_theme_font_size_override("font_size", 10)
	_marca.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	_marca.add_theme_color_override("font_outline_color", Color.BLACK)
	_marca.add_theme_constant_override("outline_size", 3)
	_marca.position = Vector2(-_marca.get_minimum_size().x / 2, -radio - 14)
	_marca.visible = false
	add_child(_marca)
	body_entered.connect(_al_entrar)
	body_exited.connect(_al_salir)


func _al_entrar(b: Node) -> void:
	if b.is_in_group("jugador"):
		_jugador_cerca = true


func _al_salir(b: Node) -> void:
	if b.is_in_group("jugador"):
		_jugador_cerca = false


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or _marca == null:
		return
	_marca.visible = activo and _jugador_cerca and Juego.jugador_puede_moverse()
	_marca.position.y = -radio - 14 + sin(Time.get_ticks_msec() / 200.0) * 1.5


func interactuar() -> void:
	if not activo:
		return
	if not lineas.is_empty():
		var lista := []
		for l in lineas:
			var partes := l.split(":", true, 1)
			if partes.size() == 2:
				lista.append([partes[0].strip_edges(), partes[1].strip_edges()])
			else:
				lista.append(["", l])
		await Juego.decir(lista)
	interactuado.emit(id)


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_circle(Vector2.ZERO, radio, Color(1, 0.85, 0.2, 0.2))
