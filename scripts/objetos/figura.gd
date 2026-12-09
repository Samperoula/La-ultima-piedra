@tool
extends Node2D
## El origen de los sprites es el punto de apoyo al suelo.

@export var id_textura := ""
@export var textura: Texture2D:
	set(valor):
		textura = valor
		queue_redraw()


func _ready() -> void:
	if not id_textura.is_empty():
		textura = Aspecto.textura(id_textura, textura)


func _draw() -> void:
	if textura:
		var tamano := textura.get_size()
		draw_texture(textura, Vector2(-tamano.x / 2.0, -tamano.y + 1))
