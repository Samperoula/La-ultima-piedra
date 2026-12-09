class_name AtaqueMapa
extends Resource

enum Forma { ARCO, LINEA, ANILLO, CONO }

@export var nombre: String
@export var forma := Forma.ARCO
@export var aviso := 0.55
@export var vida := 0
@export var alma := 0
@export var sospecha := 0
@export var alcance := 26.0
@export var ancho := 14.0
@export var apertura := 100.0
@export var parreable := true
@export var exige_frente := false
@export var reflejo_sospecha := 0
@export var centrado_en_objetivo := false
@export var desplaza := false
@export var sonido := "descubierto"

func contiene(desplazamiento: Vector2, direccion: Vector2) -> bool:
	if forma == Forma.LINEA:
		var distancia := desplazamiento.dot(direccion)
		return distancia >= -3.0 and distancia <= alcance and absf(desplazamiento.cross(direccion)) <= ancho / 2.0
	return desplazamiento.length() <= alcance and (
		forma == Forma.ANILLO or desplazamiento.is_zero_approx()
		or absf(direccion.angle_to(desplazamiento)) <= deg_to_rad(apertura / 2.0)
	)

func contorno(direccion: Vector2) -> PackedVector2Array:
	if forma == Forma.LINEA:
		var lateral := direccion.orthogonal() * ancho / 2.0
		return PackedVector2Array([-lateral, lateral, direccion * alcance + lateral, direccion * alcance - lateral])
	var puntos := PackedVector2Array()
	var circulo := forma == Forma.ANILLO
	if not circulo:
		puntos.append(Vector2.ZERO)
	var angulo := TAU if circulo else deg_to_rad(apertura)
	for i in (32 if circulo else 33):
		puntos.append(direccion.rotated(angulo * (i / 32.0 - 0.5)) * alcance)
	return puntos
