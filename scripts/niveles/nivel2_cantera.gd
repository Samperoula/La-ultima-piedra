extends "res://scripts/nivel.gd"
## Nivel 2 · La cantera subterránea (medianoche) · Parte A (bajar a la cantera).
## Demonios cargadores en el mapa, decisión del obrero, altar 1 y oferta 1 del diablo.
## Parte B: el jefe El Capataz (arena a la derecha) custodia la piedra marcada.


@onready var capataz: EnemigoMapa = $Capataz
var _cuerdas: Array[Area2D] = []
var _piedras := 0


func iniciar() -> void:
	aplicar_tema($Paredes, Aspecto.textura("cantera_pared_arriba", preload("res://resources/arte/cantera_pared_arriba.png")), Aspecto.textura("cantera_pared", preload("res://resources/arte/cantera_pared.png")))
	aplicar_tema($Obstaculos, Aspecto.textura("cantera_pared_arriba", preload("res://resources/arte/cantera_pared_arriba.png")), Aspecto.textura("cantera_pared", preload("res://resources/arte/cantera_pared.png")))
	$Piso.texture = Aspecto.textura("cantera_piso", preload("res://resources/arte/cantera_piso.png"))
	$Piso.self_modulate = Color.WHITE
	for p in [Vector2(120, 150), Vector2(410, 152), Vector2(600, 150), Vector2(700, 150)]:
		decorar("calaveras", p)
	_mas_peligros()
	$Obrero/Hablar.interactuado.connect(_on_obrero)
	if Estado.flag("obrero_ayudado") or Estado.flag("obrero_diablo"):
		_liberar_obrero_visual()
	if not Estado.flag("oferta1_resuelta"):
		crear_zona(Rect2(560, 40, 16, 130), _oferta_diablo)
	if Estado.flag("piedra_marcada"):
		capataz.queue_free()
		$Piedras.queue_free()
	else:
		_preparar_arena()
		crear_zona(Rect2(648, 40, 12, 130), _arena_capataz)
	if not Estado.flag("cantera_intro"):
		Estado.poner_flag("cantera_intro")
		_entrada()


func _entrada() -> void:
	Juego.en_cinematica = true
	await get_tree().create_timer(0.5).timeout
	await Juego.hablar("cantera.entrada.1")
	Juego.en_cinematica = false


func _on_obrero(_id: String) -> void:
	if Estado.flag("obrero_resuelto"):
		if Estado.flag("obrero_ayudado"):
			await Juego.hablar("cantera.on_obrero.1")
		return
	await Juego.hablar("cantera.on_obrero.2")
	var r := await Juego.elegir("cantera.on_obrero.3")
	match r:
		0:
			await Juego.hablar("cantera.on_obrero.4")
			Estado.poner_flag("obrero_ayudado")
			Estado.clausulas.append(Datos.PISTA_OBRERO)
		1:
			await Juego.hablar("cantera.on_obrero.5")
		2:
			Estado.alma -= 10
			Estado.poner_flag("obrero_diablo")
			await Juego.hablar("cantera.on_obrero.6")
			if Juego.revisar_final():
				return
	Estado.poner_flag("obrero_resuelto")
	if r != 1:
		_liberar_obrero_visual()


func _liberar_obrero_visual() -> void:
	if $Obrero.has_node("PiedraEncima"):
		$Obrero/PiedraEncima.queue_free()


func _oferta_diablo() -> void:
	Juego.en_cinematica = true
	await Juego.hablar("cantera.oferta_diablo.1")
	var r := await Juego.elegir("cantera.oferta_diablo.2")
	Estado.poner_flag("oferta1_resuelta")
	if r == 1:
		Estado.alma -= 30
		Estado.sospecha += 20
		Estado.poner_flag("capataz_saltado")
		await Juego.hablar("cantera.oferta_diablo.3")
		if Juego.revisar_final():
			return
	else:
		await Juego.hablar("cantera.oferta_diablo.4")
	Juego.en_cinematica = false


func _arena_capataz() -> void:
	guardar_checkpoint(Vector2(600, 80))
	Juego.en_cinematica = true
	if Estado.flag("capataz_saltado"):
		await Juego.hablar("cantera.arena_capataz.1")
		Juego.en_cinematica = false
		capataz.derrotar()
		return
	Sonido.tocar("descubierto")
	await Juego.hablar("cantera.arena_capataz.2")
	Juego.en_cinematica = false
	Sonido.ambiente("batalla")
	capataz.congelado = false
	capataz.alerta = true


## Más demonios, almas y rocas en el camino (dificultad de la cantera).
func _mas_peligros() -> void:
	var Pared := preload("res://scripts/objetos/pared.gd")
	var arriba := Aspecto.textura("cantera_pared_arriba", preload("res://resources/arte/cantera_pared_arriba.png"))
	var frente := Aspecto.textura("cantera_pared", preload("res://resources/arte/cantera_pared.png"))
	for r in [Rect2(110, 40, 16, 30), Rect2(250, 128, 20, 40), Rect2(350, 40, 16, 32), Rect2(420, 122, 24, 46), Rect2(560, 40, 14, 26)]:
		var roca := Pared.new()
		roca.position = r.position
		roca.tamano = r.size
		roca.cara_frontal = 8.0
		roca.textura_arriba = arriba
		roca.textura_frente = frente
		$Obstaculos.add_child(roca)
	var perfil := preload("res://resources/combate/cargador.tres")
	for datos in [
		["Cargador3", Vector2(84, 60), Vector2(0, 96), 31.0],
		["Cargador4", Vector2(388, 96), Vector2(0, 64), 34.0],
		["Cargador5", Vector2(560, 142), Vector2(64, 0), 36.0],
	]:
		var en := enemigo_mapa(datos[0], datos[1], perfil, PackedVector2Array([Vector2.ZERO, datos[2]]))
		en.velocidad = datos[3]
		en.invisible = true
		en.primer_aviso_lento = datos[0] == "Cargador3"
		add_child(en)


func _preparar_arena() -> void:
	capataz.vencido.connect(_dejar_piedra_marcada)
	for marca in $Piedras.get_children():
		var suelo := Aspecto.sprite("marca_piedra", Aspecto.textura("cantera_piso", preload("res://resources/arte/cantera_piso.png")))
		suelo.modulate = Color(1.0, 0.72, 0.45)
		marca.add_child(suelo)
		var roca := Aspecto.sprite("piedra_colgante", Aspecto.textura("cantera_pared_arriba", preload("res://resources/arte/cantera_pared_arriba.png")))
		roca.position.y = -24
		marca.add_child(roca)
		var hilo := Aspecto.sprite("cuerda")
		hilo.position.y = -34
		marca.add_child(hilo)
		var cuerda := crear_interaccion(marca.global_position, "Cortar cuerda", _cortar_cuerda.bind(marca, roca, hilo), 12)
		cuerda.activo = false
		_cuerdas.append(cuerda)


func _process(_delta: float) -> void:
	if not is_instance_valid(capataz) or capataz.congelado:
		return
	for cuerda in _cuerdas:
		if is_instance_valid(cuerda):
			cuerda.activo = capataz.fase == EnemigoMapa.Fase.ATURDIDO and capataz.global_position.distance_to(cuerda.global_position) <= 19.0


func _cortar_cuerda(marca: Marker2D, roca: Sprite2D, hilo: Sprite2D) -> void:
	if not is_instance_valid(capataz) or capataz.fase != EnemigoMapa.Fase.ATURDIDO or capataz.global_position.distance_to(marca.global_position) > 19.0:
		jugador.recibir_dano(20)
		return
	var indice := marca.get_index()
	var cuerda := _cuerdas[indice]
	_cuerdas[indice] = null
	cuerda.queue_free()
	roca.create_tween().tween_property(roca, "position:y", 0.0, 0.14)
	hilo.hide()
	Sonido.tocar("piedra")
	_piedras += 1
	capataz.etapa = _piedras
	Juego.hud.avisar("%d / 3 piedras" % _piedras)
	if _piedras == 3:
		capataz.derrotar()
	else:
		capataz.interrumpir()


func _dejar_piedra_marcada() -> void:
	Sonido.ambiente(ambiente)
	for cuerda in _cuerdas:
		if is_instance_valid(cuerda):
			cuerda.queue_free()
	_cuerdas.clear()
	var piedra := crear_interaccion(Vector2(770, 78), "Recoger piedra marcada", _recoger_piedra)
	piedra.add_child(Aspecto.sprite("piedra_marcada", Aspecto.textura("cantera_pared_arriba", preload("res://resources/arte/cantera_pared_arriba.png"))))
	piedra.interactuado.connect(func(_id): piedra.queue_free())


func _recoger_piedra() -> void:
	if Estado.flag("piedra_marcada"):
		return
	Estado.poner_flag("piedra_marcada")
	Estado.sospecha += 10
	if not Juego.revisar_final():
		await Juego.hablar("cantera.piedra_recogida")
