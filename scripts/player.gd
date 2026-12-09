extends CharacterBody2D

const GUARDIA := 0.5
const PARRY := 0.15
const CONTRAATAQUE := 1.2
const PULSACION_LARGA := 0.45
const COMBO := [10, 10, 14]

@export_group("Movimiento del ZIP")
@export var velocidad_maxima := 100.0
@export var aceleracion := 1500.0
@export var friccion := 4000.0
@export var habilitar_dash := false
@export var velocidad_dash := 280.0
@export var duracion_dash := 0.10
@export var pausa_dash := 0.45
@export var friccion_dash := 500.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var detector: Area2D = $Detector
@onready var camara: Camera2D = $Camera2D
@onready var luz: PointLight2D = $Luz

var mirando := Vector2.DOWN
var _guardia := 0.0
var _defensa_cooldown := 0.0
var _contraataque := 0.0
var _ataque := 0.0
var _combo_tiempo := 0.0
var _combo := 0
var _carga := -1.0
var _dash := 0.0
var _dash_cooldown := 0.0
var _recupera_dash := false
var _reaccion := 0.0
var _retroceso := Vector2.ZERO
var _pose := ""
var _pose_tiempo := 0.0
var _paso := 0.0
var _revivir_pendiente := false


func _ready() -> void:
	add_to_group("jugador")
	_cargar_animaciones()
	anim.play("idle")


func _physics_process(delta: float) -> void:
	if _revivir_pendiente and Juego.jugador_puede_moverse():
		_revivir_pendiente = false
		get_parent().revivir_en_mapa()
	if not Juego.jugador_puede_moverse():
		velocity = Vector2.ZERO
		_dash = 0
		_carga = -1.0
		return
	_guardia = maxf(0, _guardia - delta)
	_defensa_cooldown = maxf(0, _defensa_cooldown - delta)
	_contraataque = maxf(0, _contraataque - delta)
	_ataque = maxf(0, _ataque - delta)
	_combo_tiempo = maxf(0, _combo_tiempo - delta)
	_dash_cooldown = maxf(0, _dash_cooldown - delta)
	_reaccion = maxf(0, _reaccion - delta)
	_pose_tiempo = maxf(0, _pose_tiempo - delta)

	var direccion := Input.get_vector("izquierda", "derecha", "arriba", "abajo")
	if _dash <= 0 and not direccion.is_zero_approx():
		mirando = direccion.normalized()
	if Juego.impacto_pendiente > 0.0:
		_leer_combate(delta)
		return
	if habilitar_dash and Input.is_action_just_pressed("dash") and _dash_cooldown == 0 and _dash <= 0:
		_dash = duracion_dash
		_recupera_dash = false
	if _dash > 0:
		velocity = mirando * velocidad_dash
		_dash -= delta
		if move_and_slide() or _dash <= 0:
			_dash = 0
			_dash_cooldown = pausa_dash
			_recupera_dash = true
		_animar(true)
		return

	_leer_combate(delta)
	if _reaccion > 0:
		velocity = _retroceso
	elif direccion.is_zero_approx():
		velocity = velocity.move_toward(Vector2.ZERO, delta * (friccion_dash if _recupera_dash else friccion))
	else:
		_recupera_dash = false
		var factor := 0.45 if _guardia > 0 else (0.8 if _ataque > 0 else 1.0)
		velocity = velocity.move_toward(direccion * velocidad_maxima * factor, aceleracion * delta)
	move_and_slide()
	_paso = _paso + delta if velocity.length() > 45.0 else 0.0
	_animar(velocity.length_squared() > 1)
	queue_redraw()


func _leer_combate(delta: float) -> void:
	if Input.is_action_just_pressed("aceptar") and _interactuar():
		return
	if not Estado.tiene_herramientas:
		return
	if Input.is_action_just_pressed("defender") and _defensa_cooldown == 0 and _guardia == 0:
		_guardia = GUARDIA
		_pose = "guardia"
		_pose_tiempo = GUARDIA
	if Input.is_action_just_pressed("atacar") and _ataque == 0:
		_orar()
	if Input.is_action_just_pressed("habilidad"):
		_carga = 0.0
	if _carga >= 0 and Input.is_action_pressed("habilidad"):
		_carga += delta
		if _carga >= PULSACION_LARGA:
			_habilidad(true)
			_carga = -1.0
	if _carga >= 0 and Input.is_action_just_released("habilidad"):
		_habilidad(false)
		_carga = -1.0


func _orar() -> void:
	_combo = 0 if _combo_tiempo == 0 else _combo
	var dano: int = COMBO[_combo]
	if _contraataque > 0:
		dano *= 2
		_contraataque = 0
	_combo = (_combo + 1) % COMBO.size()
	_combo_tiempo = 0.65
	_ataque = 0.23
	_pose = "ataque"
	_pose_tiempo = _ataque
	Sonido.tocar("seleccion")
	for enemigo in _enemigos_cerca(25.0):
		var diferencia: Vector2 = enemigo.global_position - global_position
		if diferencia.length_squared() < 25 or mirando.dot(diferencia.normalized()) >= 0.28:
			enemigo.recibir_oracion(dano)


func _habilidad(agua: bool) -> void:
	if agua and Estado.agua_bendita > 0:
		Estado.agua_bendita -= 1
		for enemigo in _enemigos_cerca(46.0):
			enemigo.aturdir(1.4)
			enemigo.recibir_oracion(50)
		Sonido.tocar("trueno")
		Juego.fade.destello(Color(0.62, 0.8, 1.0), 1)
	elif not agua and Estado.aceite > 0:
		Estado.aceite -= 1
		for enemigo in _enemigos_cerca(68.0):
			enemigo.aturdir(2.0)
		Sonido.tocar("seleccion")
		Juego.fade.destello(Color(1.0, 0.72, 0.24), 1)


func _enemigos_cerca(radio: float) -> Array[Node]:
	return get_tree().get_nodes_in_group("enemigo_mapa").filter(func(e: Node) -> bool:
		return is_instance_valid(e) and not e.is_queued_for_deletion() and not e.congelado and (
			global_position.distance_to(e.global_position) <= radio
			and Juego.linea_libre(global_position, e.global_position, self)
		)
	)


func resolver_golpe(ataque: AtaqueMapa, origen: Vector2, bono := 0) -> String:
	if Estado.vida <= 0:
		return "esquiva"
	var hacia_origen := (origen - global_position).normalized()
	var de_frente := not ataque.exige_frente or mirando.dot(hacia_origen) >= 0.0
	if ataque.parreable and de_frente and _guardia > 0:
		var perfecto := GUARDIA - _guardia <= PARRY
		_guardia = 0
		if perfecto:
			_contraataque = CONTRAATAQUE
			_pose = "parry"
			_pose_tiempo = 0.24
			Estado.sospecha -= ataque.reflejo_sospecha
			_feedback("¡Parry!", Color(1.0, 0.82, 0.35), "seleccion")
			return "parry"
		_defensa_cooldown = 0.9
		_retroceso = -hacia_origen * 65.0
		_reaccion = 0.12
		_feedback("Bloqueo", Color(0.46, 0.68, 1.0), "piedra")
		return "bloqueo"
	Estado.alma -= ataque.alma
	Estado.sospecha += ataque.sospecha
	var vida_golpe := ataque.vida + bono
	if vida_golpe > 0:
		recibir_dano(vida_golpe)
	else:
		Juego.revisar_final()
	return "dano"


func recibir_dano(cantidad: int) -> void:
	var resultado := Estado.danar(cantidad)
	_pose = "dano"
	_pose_tiempo = 0.16
	_feedback("El rosario te salvó" if resultado == "rosario" else "−%d Vida" % cantidad,
		Color(1.0, 0.38, 0.32), "descubierto")
	if not Juego.revisar_final() and resultado == "revive":
		_revivir_pendiente = true


func _feedback(texto: String, color: Color, sonido: String) -> void:
	Sonido.tocar(sonido)
	Juego.impacto_pendiente = 0.05
	Juego.hud.avisar(texto)
	var efecto := create_tween()
	anim.modulate = color
	camara.offset = Vector2(2, -1)
	efecto.tween_property(anim, "modulate", Color.WHITE, 0.18)
	efecto.parallel().tween_property(camara, "offset", Vector2.ZERO, 0.14)


func _draw() -> void:
	if _guardia > 0:
		var color := Color.GOLD if GUARDIA - _guardia <= PARRY else Color.CORNFLOWER_BLUE
		draw_arc(Vector2.ZERO, 12.0, mirando.angle() - 1.0, mirando.angle() + 1.0, 16, color, 1.5)


func _animar(moviendo: bool) -> void:
	var lado := "lado"
	if absf(mirando.y) > absf(mirando.x):
		lado = "arriba" if mirando.y < 0 else "abajo"
	var accion := _pose if _pose_tiempo > 0 else ("caminar" if moviendo else "quieto")
	var nombre := accion + "_" + lado
	if not anim.sprite_frames.has_animation(nombre):
		var caminar := "caminar_" + lado
		nombre = caminar if moviendo and anim.sprite_frames.has_animation(caminar) else ("right" if moviendo else "idle")
	elif anim.animation != nombre:
		anim.stop()
	anim.flip_h = mirando.x < 0
	anim.play(nombre)


func _cargar_animaciones() -> void:
	anim.sprite_frames = anim.sprite_frames.duplicate()
	var hojas := {"caminar": 4, "ataque": 3, "guardia": 2, "parry": 2, "dano": 1}
	var direcciones := ["abajo", "lado", "arriba"]
	for accion in hojas:
		var hoja := Aspecto.textura("cantuna_" + accion)
		if not hoja:
			continue
		var columnas: int = hojas[accion]
		var celda := Vector2(hoja.get_width() / float(columnas), hoja.get_height() / 3.0)
		for fila in direcciones.size():
			var nombre: String = accion + "_" + direcciones[fila]
			anim.sprite_frames.add_animation(nombre)
			anim.sprite_frames.set_animation_speed(nombre, 13.0 if accion == "ataque" else 8.0)
			anim.sprite_frames.set_animation_loop(nombre, accion == "caminar")
			for columna in columnas:
				var cuadro := AtlasTexture.new()
				cuadro.atlas = hoja
				cuadro.region = Rect2(Vector2(columna, fila) * celda, celda)
				anim.sprite_frames.add_frame(nombre, cuadro)


func _interactuar() -> bool:
	var mejor: Area2D
	var mejor_dist := INF
	for area in detector.get_overlapping_areas():
		if not area.is_in_group("interactuable") or not area.activo:
			continue
		var d := global_position.distance_squared_to(area.global_position)
		if d < mejor_dist:
			mejor_dist = d
			mejor = area
	if mejor:
		mejor.interactuar()
	return mejor != null


func haciendo_ruido() -> bool:
	# Permite pasar con pasos cortos en teclado o con el stick parcialmente inclinado.
	return _paso > 0.16 or _ataque > 0 or _dash > 0


func poner_limites_camara(r: Rect2) -> void:
	camara.limit_left = int(r.position.x)
	camara.limit_top = int(r.position.y)
	camara.limit_right = int(r.end.x)
	camara.limit_bottom = int(r.end.y)
	camara.reset_smoothing()
