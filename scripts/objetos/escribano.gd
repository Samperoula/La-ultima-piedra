@tool
extends Node2D
## El Escribano del Diablo: cuenta piedras en un libro gigante y reacciona al SONIDO.
## Si Cantuña camina normal dentro de "oido", lo atrapa. Hay que pasar con pasos cortos.

signal atrapado

@export var oido := 56.0:
	set(v):
		oido = v
		queue_redraw()
@export var sordo := false

var _alerta := 0.0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	queue_redraw()
	if sordo or not Juego.jugador_puede_moverse():
		_alerta = 0.0
		return
	var j := get_tree().get_first_node_in_group("jugador")
	if j == null:
		return
	var cerca: bool = j.global_position.distance_to(global_position) < oido
	if cerca and j.haciendo_ruido():
		_alerta += delta * (4.5 if Estado.nivel_alma() == 2 else 3.0)
	else:
		_alerta = maxf(_alerta - delta, 0.0)
	if _alerta >= 1.0:
		_alerta = 0.0
		atrapado.emit()


func _draw() -> void:
	# zona de oído (solo un aro tenue)
	var c := Color(0.8, 0.6, 1.0, 0.10 + _alerta * 0.3) if not sordo else Color(0.5, 0.5, 0.5, 0.05)
	draw_arc(Vector2.ZERO, oido, 0, TAU, 32, c, 1.0)
	var textura := Aspecto.textura("escribano", preload("res://resources/personajes/escribano.png"))
	draw_texture(textura, Vector2(-8, -26), Color(1, 0.85, 0.4) if _alerta > 0.3 else Color.WHITE)
