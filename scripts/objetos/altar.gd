@tool
extends "res://scripts/objetos/interactuable.gd"

func _ready() -> void:
	aviso = "Rezar en el altar"
	super._ready()
	var imagen := Aspecto.sprite("altar", preload("res://resources/arte/retablo.png"))
	imagen.position.y = -8
	imagen.scale = Vector2(0.55, 0.55)
	add_child(imagen)


func interactuar() -> void:
	var clave := Juego.escena_actual + ":" + id
	var anterior := Estado.vida
	if Estado.usar_altar(clave, global_position + Vector2(0, 12)):
		Sonido.tocar("altar")
		Juego.hud.avisar("+%d Vida · Punto de control" % (Estado.vida - anterior))
	else:
		Juego.hud.avisar("Punto de control guardado")
