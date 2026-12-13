extends "res://scripts/nivel.gd"
## Nivel 4 · El atrio, en la superficie (amanecer).
## Parte A: el diablo busca entre las columnas con su mirada roja (si te ve: −40 Vida).
##          Hay que acercarse al hueco sin ser visto y sacar la piedra falsa.
##          Oferta 3: "Dime dónde está la piedra" (aceptar = Condenación).
## Parte B: JEFE FINAL en tiempo real (scripts/combate/lucifer.gd): aguantar ocho campanadas.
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
const DANO_MIRADA := 40

var diablo: Node2D
var hueco: Node2D
var piedra_falsa: Sprite2D
var lucifer: Node2D
var _marcas: Dictionary
const CIELO_NOCHE := Color(0.5, 0.42, 0.6)
const CIELO_DIA := Color(1.0, 0.93, 0.82)


func iniciar() -> void:
	var m := construir_mapa(PackedStringArray(MAPA), Color(0.4, 0.36, 0.33), Color(0.5, 0.46, 0.42), Color(0.62, 0.58, 0.52), {
		"arriba": preload("res://resources/arte/atrio_pared_arriba.png"),
		"frente": preload("res://resources/arte/atrio_pared.png"),
		"piso": preload("res://resources/arte/atrio_piso.png"),
		"columna": preload("res://resources/arte/columna.png"),
	})
	_marcas = m
	for p in m.get("v", []):
		decorar("vela", p)
	for p in m.get("x", []):
		decorar("cruz", p)
	if not volviendo_de_batalla and Estado.checkpoint.escena != Juego.escena_actual:
		jugador.global_position = m["P"][0]
		jugador.camara.reset_smoothing()
	if has_node("Inicio") == false:
		var ini := Marker2D.new()
		ini.name = "Inicio"
		ini.position = m["P"][0]
		add_child(ini)

	var fachada := Sprite2D.new()
	fachada.texture = preload("res://resources/arte/fachada.png")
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
	var agujero := Polygon2D.new()
	agujero.polygon = PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	agujero.color = Color(0.08, 0.06, 0.05)
	hueco.add_child(agujero)
	piedra_falsa = crear_item()
	piedra_falsa.modulate = Color(0.85, 0.56, 0.53)
	hueco.pista = "Sacar piedra"
	piedra_falsa.visible = false
	hueco.add_child(piedra_falsa)
	hueco.activo = false
	hueco.interactuado.connect(_on_hueco)
	add_child(hueco)

	# El diablo y su mirada
	diablo = preload("res://escenas/objetos/vigia.tscn").instantiate()
	diablo.estilo = "diablo"
	diablo.position = m["D"][0]
	var ruta := PackedVector2Array()
	for p in RUTA_DIABLO:
		ruta.append(p * TAM)
	diablo.puntos = ruta
	diablo.alcance = 70 if Estado.flag("rastro_falso") else 92  # el rastro falso lo distrae
	diablo.angulo = 70
	diablo.velocidad = 34
	diablo.pausa = 0.8
	diablo.color_cono = Color(1, 0.1, 0.05, 0.22)
	diablo.detectado.connect(_on_visto)
	add_child(diablo)

	if Estado.flag("piedra_falsa_colocada"):
		piedra_falsa.visible = true
		hueco.activo = true
	else:
		_entrada()


func _entrada() -> void:
	Juego.en_cinematica = true
	diablo.congelado = true
	Sonido.tocar("campana")
	await Juego.ambiente.capitulo("V · El atrio", "Antes del primer rayo de sol")
	await Juego.decir([
		["", "Está por amanecer. Las campanas de San Francisco empiezan a sonar solas."],
		["Cantuña", "Inti ya casi sale… (el sol) Aguanta, Cantuña. Solo un poco más."],
		["", "El atrio está terminado… salvo por un hueco en el suelo."],
		["Diablo", "FALTA UNA. ¿DÓNDE ESTÁ, CANTUÑA?"],
	])
	await Juego.decir(VozDiablo.entrada_atrio())
	Sonido.tocar("trueno")
	await Juego.fade.destello(Color(0.8, 0.1, 0.05), 2)
	piedra_falsa.visible = true
	piedra_falsa.scale = Vector2(0.1, 0.1)
	var t := create_tween()
	t.tween_property(piedra_falsa, "scale", Vector2.ONE, 0.5)
	await t.finished
	await Juego.decir([
		["Diablo", "No importa. Traje otra. Cuando salga el sol, mi obra estará completa… y tú serás mío."],
		["Cantuña", "Una piedra falsa… Si se queda en el hueco, el pacto se cumple."],
		["", "Escóndete entre las columnas. Acércate al hueco sin que su mirada roja te toque y saca la piedra falsa."],
	])
	Estado.poner_flag("piedra_falsa_colocada")
	hueco.activo = true
	diablo.congelado = false
	Juego.en_cinematica = false


func _on_visto(_v: Node2D) -> void:
	Sonido.tocar("descubierto")
	Juego.en_cinematica = true
	await Juego.fade.destello(Color(1, 0.1, 0.05), 2)
	var r := Estado.danar(DANO_MIRADA)
	await Juego.decir([["Diablo", "¡TE VEO, CANTUÑA!"], ["", "Su mirada te quema. (−%d Vida)" % DANO_MIRADA]])
	if r == "revive":
		await revivir_en_mapa()
		return
	if r == "rosario":
		await Juego.decir([["", "¡El rosario se rompe y te salva!"]])
	await Juego.fade.oscurecer(0.3)
	volver_al_checkpoint()
	await Juego.fade.aclarar(0.3)
	Juego.en_cinematica = false


func _on_hueco(_id: String) -> void:
	if not piedra_falsa.visible:
		return
	Juego.en_cinematica = true
	diablo.congelado = true
	Sonido.tocar("piedra")
	var t := create_tween()
	t.tween_property(piedra_falsa, "position", Vector2(0, 20), 0.4)
	t.parallel().tween_property(piedra_falsa, "modulate:a", 0.0, 0.4)
	await t.finished
	piedra_falsa.visible = false
	await Juego.decir([["", "Cantuña arranca la piedra falsa del hueco y la lanza lejos."]])
	await Juego.ambiente.susto()
	# Oferta 3: la última tentación
	await Juego.decir([["Diablo", "…Estás cansado, Cantuña. Tienes las manos rotas y el alma a medio vender."]])
	var r := await Juego.preguntar("Diablo", "Dime dónde escondiste la piedra y te dejo en paz…",
		["Nunca", "Decirle dónde está"])
	if r == 1:
		await Juego.decir([
			["Cantuña", "Está… en las criptas. Detrás de una calavera."],
			["Diablo", "Gracias, Cantuña. Siempre es más fácil cuando ustedes mismos lo dicen."],
		])
		Estado.sospecha = Estado.SOSPECHA_MAX
		Juego.en_cinematica = false
		Juego.revisar_final()
		return
	await Juego.decir([
		["Cantuña", "Nunca. Shuk rumi illanmi. (Falta una piedra.) Y así se quedará para siempre."],
		["Diablo", "Entonces… se acabaron los juegos."],
	])
	_pelea_lucifer()


# ======================================================================
# JEFE FINAL · Lucifer (tiempo real)
# ======================================================================

func _pelea_lucifer() -> void:
	Juego.en_cinematica = true
	Sonido.ambiente("lucifer")
	Sonido.tocar("trueno")
	await Juego.fade.destello(Color(0.8, 0.1, 0.05), 2)
	if is_instance_valid(diablo):
		diablo.queue_free()
	lucifer = preload("res://scripts/combate/lucifer.gd").new()
	var centro: Vector2 = _marcas["H"][0]
	lucifer.position = centro + Vector2(0, -40)
	lucifer.puntos.assign([centro + Vector2(0, -40), Vector2(152, 200), Vector2(472, 200), Vector2(312, 88)])
	lucifer.suelo_libre = _suelo_libre()
	add_child(lucifer)
	lucifer.amanecio.connect(_amanecer)
	await Juego.decir([
		["Lucifer", "Ocho campanadas, Cantuña. Ocho. Y antes de la última, te arrastro conmigo."],
		["", "A Lucifer no se le vence a golpes. ¡Sobrevive hasta la sexta campanada!"],
		["", "Las columnas te protegen del fuego y de su mirada. Recoge las páginas del contrato que aparezcan: lo harán tambalear."],
	])
	guardar_checkpoint(jugador.global_position)
	# La cámara se aleja para ver el atrio y a Lucifer
	create_tween().tween_property(jugador.camara, "zoom", Vector2(1.4, 1.4), 1.0)
	Juego.en_cinematica = false
	lucifer.empezar()


func _suelo_libre() -> Array[Vector2]:
	var libres: Array[Vector2] = []
	for y in range(4, grid.size() - 2):
		for x in range(2, grid[y].length() - 2):
			if grid[y][x] != "#" and grid[y][x] != "o" and grid[y - 1][x] != "o" and grid[y + 1][x] != "o":
				libres.append(Vector2(x * TAM + TAM / 2.0, y * TAM + TAM / 2.0))
	return libres


func _process(_delta: float) -> void:
	# El cielo se aclara con cada campanada
	if is_instance_valid(lucifer) and has_node("Oscuridad"):
		var k: float = clampf((lucifer.campanada + lucifer._t_campanada / Datos.ENEMIGOS.lucifer.segundos_por_campanada) / 6.0, 0, 1)
		$Oscuridad.color = CIELO_NOCHE.lerp(CIELO_DIA, k)


func _al_morir_jugador() -> void:
	if not is_instance_valid(lucifer):
		await super._al_morir_jugador()
		return
	# En la pelea final el diablo te levanta ahí mismo: te quiere entero al amanecer
	Juego.en_cinematica = true
	await Juego.decir([
		["Lucifer", "Todavía no te mueras. Te quiero entero al amanecer, Cantuña."],
		["", "Lucifer te levanta del suelo. (−25 Alma)"],
	])
	Estado.revivir()
	jugador.invulnerable = 2.0
	Juego.en_cinematica = false
	Juego.revisar_final()


func _amanecer() -> void:
	Juego.en_cinematica = true
	Sonido.ambiente("amanecer")
	var luz := ColorRect.new()
	luz.color = Color(1, 0.85, 0.5, 0)
	luz.size = Vector2(4000, 4000)
	luz.position = Vector2(-1000, -1000)
	luz.z_index = 60
	luz.material = Efectos.sin_sombra()
	add_child(luz)
	var t := create_tween()
	t.tween_property(luz, "color:a", 0.55, 2.0)
	t.parallel().tween_property(lucifer, "position:y", lucifer.position.y + 40, 2.5)
	t.parallel().tween_property(lucifer, "modulate:a", 0.0, 2.5)
	await Juego.decir([["Lucifer", "No… NO… ¡UN INDIO ME ENGAÑÓ CON MI PROPIO CONTRATO!"]])
	await Juego.decir([
		["Cantuña", "¡Inti llukshin! (¡Sale el sol!)"],
		["", "El primer rayo de sol toca las piedras del atrio. Lucifer se hunde en la tierra, aullando."],
		["", "El hueco de la piedra que falta queda vacío… para siempre."],
	])
	Juego.completar_amanecer()
