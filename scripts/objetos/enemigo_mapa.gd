class_name EnemigoMapa
extends CharacterBody2D

signal vencido

enum Fase { PATRULLA, AVISO, GOLPE, RECUPERACION, ATURDIDO }

@export var perfil: PerfilEnemigo = preload("res://resources/combate/cargador.tres")
@export var ruta: PackedVector2Array
@export var recorrido := Vector2(64, 0)
@export var velocidad := 30.0
@export var invisible := false
@export var congelado := false
@export var vision_dirigida := false
@export var primer_aviso_lento := false
@export var oferta_disponible := true
@export var seguir_objetivo := true
@export var escala_sprite := 1.0

@onready var sprite: Sprite2D = $Sprite
var fase := Fase.PATRULLA
var voluntad: int
var alerta := false
var mirando := Vector2.RIGHT
var etapa := 0
var jugador: CharacterBody2D
var _origen: Vector2
var _objetivo := 0
var _indice := 0
var _tiempo := 0.0
var _revelado := 0.0
var _advertencia: AtaqueMapa
var _centro: Vector2
var _direccion: Vector2
var _clave: String
var _poses := {}
var _cono := PackedVector2Array()


func _ready() -> void:
	_clave = Juego.escena_actual + ":" + str(name)
	if _clave in Estado.enemigos_derrotados:
		queue_free()
		return
	add_to_group("enemigo_mapa")
	_origen = global_position
	if ruta.is_empty():
		ruta = PackedVector2Array([Vector2.ZERO, recorrido])
	voluntad = perfil.voluntad
	_poses = {
		Fase.PATRULLA: Aspecto.textura(perfil.id, perfil.textura),
		Fase.AVISO: Aspecto.textura(perfil.id + "_aviso", perfil.textura_aviso),
		Fase.GOLPE: Aspecto.textura(perfil.id + "_golpe", perfil.textura_golpe),
		Fase.ATURDIDO: Aspecto.textura(perfil.id + "_aturdido", perfil.textura_aturdido),
	}
	sprite.scale = Vector2.ONE * escala_sprite
	_actualizar_pose()
	_actualizar_visibilidad()


func _physics_process(delta: float) -> void:
	if congelado or Juego.mundo_en_pausa():
		return
	if not is_instance_valid(jugador):
		jugador = get_tree().get_first_node_in_group("jugador") as CharacterBody2D
	if jugador == null:
		return
	_revelado = maxf(0.0, _revelado - delta)
	_actualizar_visibilidad()
	_tiempo -= delta
	match fase:
		Fase.PATRULLA:
			_patrullar()
		Fase.AVISO:
			if _tiempo <= 0:
				_impactar()
		Fase.GOLPE:
			if _tiempo <= 0:
				_cambiar_fase(Fase.RECUPERACION, perfil.recuperacion)
		Fase.RECUPERACION, Fase.ATURDIDO:
			if _tiempo <= 0:
				_cambiar_fase(Fase.PATRULLA)
	if vision_dirigida and fase == Fase.PATRULLA:
		_calcular_cono()
	queue_redraw()


func _patrullar() -> void:
	var dif := jugador.global_position - global_position
	if not alerta and dif.length() <= perfil.deteccion and (
		not vision_dirigida or absf(mirando.angle_to(dif)) < deg_to_rad(36.0)
	) and Juego.linea_libre(global_position, jugador.global_position, jugador):
		alerta = true
		if vision_dirigida and perfil.id == "alma":
			Estado.sospecha += 4
			if Juego.revisar_final():
				return
	var libre := Juego.linea_libre(global_position, jugador.global_position, jugador)
	if alerta and dif.length() <= perfil.distancia_ataque and libre:
		_preparar(dif)
		return
	if alerta and seguir_objetivo and libre:
		_mover(dif)
		return
	if not seguir_objetivo:
		alerta = false
	var destino := _origen + ruta[_objetivo] - global_position
	if destino.length() < 2.0 or get_slide_collision_count() > 0:
		_objetivo = (_objetivo + 1) % ruta.size()
	_mover(_origen + ruta[_objetivo] - global_position)


func _mover(direccion: Vector2) -> void:
	if direccion.length_squared() < 1.0:
		velocity = Vector2.ZERO
		return
	mirando = direccion.normalized()
	sprite.flip_h = mirando.x < 0
	velocity = mirando * velocidad * (1.4 if Estado.nivel_alma() == 2 else 1.0)
	move_and_slide()


func _preparar(dif: Vector2) -> void:
	if perfil.ataques.is_empty():
		return
	var primero := _indice == 0
	var variante := posmod(_indice + int(etapa > 0), perfil.ataques.size())
	_advertencia = perfil.ataques[variante]
	_indice += 1
	_direccion = dif.normalized() if not dif.is_zero_approx() else mirando
	_centro = jugador.global_position if _advertencia.centrado_en_objetivo else global_position
	_revelado = maxf(_revelado, 1.0)
	var duracion := _advertencia.aviso * (0.8 if Estado.nivel_alma() == 2 or etapa > 0 else 1.0)
	if primero and primer_aviso_lento:
		duracion *= 1.8
	Sonido.tocar(_advertencia.sonido)
	_cambiar_fase(Fase.AVISO, duracion)


func _impactar() -> void:
	_cambiar_fase(Fase.GOLPE, 0.15)
	var distancia := _advertencia.alcance
	var dif := jugador.global_position - _centro
	var resultado := "esquiva"
	if _advertencia.contiene(dif, _direccion) and Juego.linea_libre(_centro, jugador.global_position, jugador):
		var bono := 10 if etapa >= 2 and _advertencia.desplaza else 0
		resultado = jugador.resolver_golpe(_advertencia, global_position, bono)
		distancia = clampf(dif.dot(_direccion), 0.0, distancia)
	if resultado == "parry":
		aturdir(1.4)
		return
	if _advertencia.desplaza:
		move_and_collide(_direccion * distancia)
	if resultado == "dano" and Estado.vida > 0 and Estado.vida < 30 and oferta_disponible:
		oferta_disponible = false
		_ofrecer_ayuda.call_deferred()


func _ofrecer_ayuda() -> void:
	if not Juego.jugador_puede_moverse():
		return
	var aceptar := await Juego.elegir("combate.oferta", 2.0)
	if aceptar != 1:
		return
	Estado.alma -= 25
	Estado.sospecha += 25
	if not Juego.revisar_final():
		derrotar()


func recibir_oracion(dano: int) -> void:
	alerta = true
	_revelado = maxf(_revelado, 1.5)
	if not perfil.resistente:
		voluntad -= dano
		if voluntad <= 0:
			derrotar()


func aturdir(segundos: float) -> void:
	_revelado = maxf(_revelado, 5.0)
	_cambiar_fase(Fase.ATURDIDO, segundos)


func interrumpir() -> void:
	_cambiar_fase(Fase.RECUPERACION, perfil.recuperacion)


func derrotar() -> void:
	if is_queued_for_deletion():
		return
	Estado.enemigos_derrotados.append(_clave)
	vencido.emit()
	queue_free()


func _cambiar_fase(nueva: Fase, duracion := 0.0) -> void:
	fase = nueva
	_tiempo = duracion
	_actualizar_pose()
	queue_redraw()


func _actualizar_visibilidad() -> void:
	sprite.visible = not invisible or _revelado > 0.0


func _actualizar_pose() -> void:
	match fase:
		Fase.AVISO:
			sprite.modulate = Color(1.0, 0.58, 0.46)
		Fase.GOLPE:
			sprite.modulate = Color(1.3, 0.9, 0.8)
		Fase.ATURDIDO:
			sprite.modulate = Color(0.68, 0.85, 1.5)
		_:
			sprite.modulate = Color.WHITE
	sprite.texture = _poses.get(fase) if _poses.get(fase) else _poses[Fase.PATRULLA]
	sprite.offset.y = -sprite.texture.get_height() / 2.0 if sprite.texture else 0.0


func _calcular_cono() -> void:
	_cono = PackedVector2Array([Vector2.ZERO])
	var espacio := get_world_2d().direct_space_state
	for i in 11:
		var direccion := mirando.rotated(deg_to_rad(-36.0 + i * 7.2))
		var destino := global_position + direccion * perfil.deteccion
		var consulta := PhysicsRayQueryParameters2D.create(global_position, destino, 1, [jugador.get_rid()])
		var choque := espacio.intersect_ray(consulta)
		var extremo: Vector2 = destino if choque.is_empty() else choque.position
		_cono.append(to_local(extremo))


func _draw() -> void:
	if fase == Fase.PATRULLA and not congelado and _cono.size() > 2:
		var color_vision := Color(0.65, 0.76, 1.0, 0.18) if perfil.id == "alma" else Color(1.0, 0.13, 0.12, 0.24)
		draw_colored_polygon(_cono, color_vision)
	if fase != Fase.AVISO or not _advertencia:
		return
	var puntos := _advertencia.contorno(_direccion)
	var desplazamiento := to_local(_centro)
	for i in puntos.size():
		puntos[i] += desplazamiento
	var color := Color(1.0, 0.38, 0.22, 0.33)
	if not _advertencia.parreable:
		color = Color(0.76, 0.52, 1.0, 0.36)
	draw_colored_polygon(puntos, color)
	puntos.append(puntos[0])
	draw_polyline(puntos, Color(color, 0.85), 1.0)
