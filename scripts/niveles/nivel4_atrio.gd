extends "res://scripts/nivel.gd"
## Nivel 4 · El atrio, en la superficie (amanecer).
## Parte A: el diablo busca entre las columnas con su mirada roja (si te ve: −40 Vida).
##          Hay que acercarse al hueco sin ser visto y sacar la piedra falsa.
##          Oferta 3: "Dime dónde está la piedra" (aceptar = Condenación).
## Parte B: combate final en el atrio contra Lucifer (aguantar 6 campanadas).
##
## MAPA: '#' pared · 'o' columna · P inicio · L altar · H hueco · D diablo (inicio de ruta)

const MAPA := [
	"########################################",
	"########################################",
	"########################################",
	"#x....................................x#",
	"#..o...o...o...o...o...o...o...o...o...#",
	"#.............D........................#",
	"#......................................#",
	"#..o...o...o...o...o...o...o...o...o...#",
	"#..................H...................#",
	"#......................................#",
	"#..o...o...o...o...o...o...o...o...o...#",
	"#......................................#",
	"#......................................#",
	"#..o...o...o...o...o...o...o...o...o...#",
	"#......................................#",
	"#...............v.L.P.v................#",
	"########################################",
]

const RUTA_DIABLO := [Vector2(0, 0), Vector2(10, 0), Vector2(10, 7), Vector2(0, 7)]
const SEGUNDOS_ENTRE_CAMPANADAS := 20.0
const TOTAL_CAMPANADAS := 6

var diablo: EnemigoMapa
var lucifer: EnemigoMapa
var _campanadas := 0
var _tiempo := 0.0
var _resistiendo := false
var _argumento := ""
var _losas: Dictionary = {}
var hueco: Node2D
var piedra_falsa: Sprite2D


func iniciar() -> void:
	var m := construir_mapa(PackedStringArray(MAPA), Color(0.4, 0.36, 0.33), Color(0.5, 0.46, 0.42), Color(0.62, 0.58, 0.52), {
		"arriba": Aspecto.textura("atrio_pared_arriba", preload("res://resources/arte/atrio_pared_arriba.png")),
		"frente": Aspecto.textura("atrio_pared", preload("res://resources/arte/atrio_pared.png")),
		"piso": Aspecto.textura("atrio_piso", preload("res://resources/arte/atrio_piso.png")),
		"columna": Aspecto.textura("atrio_columna", preload("res://resources/arte/columna.png")),
	})
	for p in m.get("v", []):
		decorar("vela", p)
	for p in m.get("x", []):
		decorar("cruz", p)
	if Estado.checkpoint.escena != Juego.escena_actual:
		jugador.global_position = m["P"][0]
		jugador.camara.reset_smoothing()
	if has_node("Inicio") == false:
		var ini := Marker2D.new()
		ini.name = "Inicio"
		ini.position = m["P"][0]
		add_child(ini)

	var fachada := Sprite2D.new()
	fachada.texture = Aspecto.textura("fachada", preload("res://resources/arte/fachada.png"))
	fachada.centered = false
	fachada.z_index = 2
	add_child(fachada)

	var altar := preload("res://scripts/objetos/altar.gd").new()
	altar.id = "altar3"
	altar.radio = 18
	altar.position = m["L"][0]
	add_child(altar)

	# Hueco con la piedra falsa
	hueco = preload("res://scripts/objetos/interactuable.gd").new()
	hueco.position = m["H"][0]
	hueco.radio = 16
	hueco.aviso = "Sacar piedra falsa"
	var agujero := Aspecto.sprite("hueco_atrio", Aspecto.textura("atrio_piso", preload("res://resources/arte/atrio_piso.png")))
	agujero.modulate = Color(0.25, 0.22, 0.18)
	hueco.add_child(agujero)
	piedra_falsa = Aspecto.sprite("piedra_falsa", preload("res://resources/arte/cantera_pared_arriba.png"))
	piedra_falsa.modulate = Color(1.0, 0.62, 0.58)
	piedra_falsa.visible = false
	hueco.add_child(piedra_falsa)
	hueco.activo = false
	hueco.interactuado.connect(_on_hueco)
	add_child(hueco)

	# El diablo y su mirada
	var ruta := PackedVector2Array()
	for paso in RUTA_DIABLO:
		ruta.append(paso * TAM)
	diablo = enemigo_mapa("MiradaLucifer", m["D"][0], preload("res://resources/combate/mirada.tres"), ruta)
	diablo.vision_dirigida = true
	diablo.seguir_objetivo = false
	diablo.oferta_disponible = false
	diablo.congelado = true
	diablo.velocidad = 34
	add_child(diablo)
	_preparar_losas(hueco.position)

	if Estado.flag("piedra_falsa_colocada"):
		piedra_falsa.visible = true
		hueco.activo = true
		diablo.congelado = false
	else:
		_entrada()


func _entrada() -> void:
	Juego.en_cinematica = true
	diablo.congelado = true
	Sonido.tocar("campana")
	await get_tree().create_timer(0.8).timeout
	await Juego.hablar("atrio.entrada.1")
	Sonido.tocar("trueno")
	await Juego.fade.destello(Color(0.8, 0.1, 0.05), 2)
	piedra_falsa.visible = true
	piedra_falsa.scale = Vector2(0.1, 0.1)
	var t := create_tween()
	t.tween_property(piedra_falsa, "scale", Vector2.ONE, 0.5)
	await t.finished
	await Juego.hablar("atrio.entrada.2")
	Estado.poner_flag("piedra_falsa_colocada")
	hueco.activo = true
	diablo.congelado = false
	Juego.en_cinematica = false


func _on_hueco(_id: String) -> void:
	if not piedra_falsa.visible:
		return
	Juego.en_cinematica = true
	diablo.congelado = true
	hueco.activo = false
	Sonido.tocar("piedra")
	var t := create_tween()
	t.tween_property(piedra_falsa, "position", Vector2(0, 20), 0.4)
	t.parallel().tween_property(piedra_falsa, "modulate:a", 0.0, 0.4)
	await t.finished
	piedra_falsa.visible = false
	await Juego.hablar("atrio.on_hueco.1")
	# Oferta 3: la última tentación
	await Juego.hablar("atrio.on_hueco.2")
	var r := await Juego.elegir("atrio.on_hueco.3")
	if r == 1:
		await Juego.hablar("atrio.on_hueco.4")
		Estado.sospecha = Estado.SOSPECHA_MAX
		Juego.en_cinematica = false
		Juego.revisar_final()
		return
	await Juego.hablar("atrio.on_hueco.5")
	Juego.en_cinematica = false
	_empezar_amanecer()


func _preparar_losas(centro: Vector2) -> void:
	var clausulas := [
		Datos.CLAUSULA_TODA_PIEDRA, Datos.CLAUSULA_PRIMER_RAYO,
		Datos.CLAUSULA_SI_Y_SOLO_SI, Datos.PISTA_OBRERO,
	]
	var nombres := ["toda_piedra", "primer_rayo", "si_y_solo_si", "obrero"]
	var posiciones := [Vector2(-64, 0), Vector2(0, 32), Vector2(64, 0), Vector2(0, -32)]
	for i in clausulas.size():
		var clausula: String = clausulas[i]
		if clausula not in Estado.clausulas:
			continue
		var losa := crear_interaccion(centro + posiciones[i], clausula, _citar.bind(clausula), 11)
		losa.add_child(Aspecto.sprite("losa_" + nombres[i], preload("res://resources/arte/cripta_piso_lapida.png")))
		losa.activo = false
		losa.visible = false
		_losas[clausula] = losa


func _empezar_amanecer() -> void:
	diablo.queue_free()
	lucifer = enemigo_mapa("Lucifer", hueco.position + Vector2(0, -40), preload("res://resources/combate/lucifer.tres"), PackedVector2Array())
	lucifer.escala_sprite = 2.2
	lucifer.velocidad = 25.0
	lucifer.alerta = true
	add_child(lucifer)
	Sonido.ambiente("lucifer")
	_resistiendo = true
	Estado.poner_flag("llegar_amanecer")
	_siguiente_declaracion()


func _process(delta: float) -> void:
	if not _resistiendo or not Juego.jugador_puede_moverse():
		return
	_tiempo -= delta
	if _tiempo > 0.0:
		return
	_campanadas += 1
	Sonido.tocar("campana")
	if _campanadas == TOTAL_CAMPANADAS:
		_resistiendo = false
		_activar_losas(false)
		Juego.ir_a_final("verdad_oculta" if Estado.flag("obrero_ayudado") and Estado.flag("fraile_desenmascarado") else "salvacion")
		return
	_siguiente_declaracion()


func _siguiente_declaracion() -> void:
	_tiempo = SEGUNDOS_ENTRE_CAMPANADAS
	var declaracion: Dictionary = Datos.FRASES_LUCIFER[_campanadas]
	_argumento = declaracion.clausula
	if _argumento not in _losas and _argumento == Datos.PISTA_OBRERO:
		declaracion = Datos.FRASES_LUCIFER[2]
		_argumento = declaracion.clausula
	_activar_losas(true)
	Juego.hud.avisar("%d / %d campanadas\nLucifer: %s" % [_campanadas, TOTAL_CAMPANADAS, declaracion.frase])


func _activar_losas(activo: bool) -> void:
	for losa in _losas.values():
		losa.activo = activo
		losa.visible = activo


func _citar(clausula: String) -> void:
	_activar_losas(false)
	var correcta := Estado.aceptar_clausula(clausula, _argumento)
	if Juego.revisar_final():
		return
	if correcta and is_instance_valid(lucifer):
		lucifer.aturdir(2.5)
	Juego.hud.avisar("¡Indio astuto!  −10 Sospecha" if correcta else "Lucifer se ríe.  +10 Sospecha")
