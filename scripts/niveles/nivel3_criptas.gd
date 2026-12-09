extends "res://scripts/nivel.gd"
## Nivel 3 · Las criptas (3 a. m.) · sigilo.
## Cruzar el laberinto sin ser visto y esconder la piedra marcada detrás de una calavera.
## - Almas en pena (cono de visión) → lamento en el mapa o diálogo con Interactuar.
## - El Escribano oye los pasos: pasar con pasos cortos o con el stick inclinado. Si te oye, el diablo te revive (−25 Alma).
## - 3 páginas del contrato (cláusulas para la pelea final).
## - Fraile falso (decisión) y oferta 2 del diablo.
##
## Para cambiar el laberinto, edita MAPA: '#' pared · '.' piso · P inicio · L altar
## 1 2 3 páginas · F fraile · E escribano · N nicho (fin) · O oferta del diablo · a b c almas

const MAPA := [
	"########################################",
	"#P....#..v.r.v..#a..v.r.v..#....1.v.r.v#",
	"#..L..#.........#..........#...........#",
	"#.....#...##....#....##....#....####...#",
	"#.....O...#..........#.........#.......#",
	"###..##...#...####...#...####..#...#####",
	"#v...v#...#...#..#...#...#.....#..v.r.v#",
	"#..2..#####...#..#...#####.....###.....#",
	"#.....#.....k.#..#b......x.....#.c.....#",
	"#...k.#...#####..#######...#...#...##..#",
	"##.####...#.....E......#...#...#...#...#",
	"#v.r.v#...#...######...#...#####...#...#",
	"#..F..#.......#....#.......#.....x.#...#",
	"#.....#####...#.v3.#####...#...##..#...#",
	"#.x...........#...v#....k......#.......#",
	"#######...#####....#...#########...##..#",
	"#........k...................k.....#.N.#",
	"########################################",
]

# Rutas de las almas (en baldosas, relativas a su punto de inicio a/b/c)
const RUTAS := {
	"a": [Vector2(0, 0), Vector2(8, 0), Vector2(8, 1), Vector2(0, 1)],
	"b": [Vector2(0, 0), Vector2(10, 0)],
	"c": [Vector2(0, 0), Vector2(0, 6)],
}

const FRAGMENTOS := {
	"1": ["«El pacto será cumplido…»", ""],
	"2": ["«…si y solo si TODA piedra ocupa su lugar…»", Datos.CLAUSULA_SI_Y_SOLO_SI],
	"3": ["«…al primer rayo del sol.»", Datos.CLAUSULA_PRIMER_RAYO],
}

var almas: Array[Node2D] = []
var escribano: Node2D
var _nicho_pos: Vector2


func iniciar() -> void:
	var m := construir_mapa(PackedStringArray(MAPA), Color(0.36, 0.32, 0.38), Color(0.1, 0.09, 0.11), Color.GRAY, {
		"arriba": Aspecto.textura("cripta_pared_arriba", preload("res://resources/arte/cripta_pared_arriba.png")),
		"frente": Aspecto.textura("cripta_pared", preload("res://resources/arte/cripta_pared.png")),
		"piso": Aspecto.textura("cripta_piso", preload("res://resources/arte/cripta_piso.png")),
		"piso2": Aspecto.textura("cripta_piso_lapida", preload("res://resources/arte/cripta_piso_lapida.png")),
	})
	for p in m.get("r", []):
		decorar("retablo", p)
	for p in m.get("v", []):
		decorar("vela", p)
	for p in m.get("k", []):
		decorar("calaveras", p)
	for p in m.get("x", []):
		decorar("cruz", p)
	if Estado.checkpoint.escena != Juego.escena_actual:
		jugador.global_position = m["P"][0]
		jugador.camara.reset_smoothing()
	var inicio := Marker2D.new()
	inicio.name = "Inicio"
	inicio.position = m["P"][0]
	add_child(inicio)

	# Altar 2
	var altar := preload("res://scripts/objetos/altar.gd").new()
	altar.id = "altar2"
	altar.radio = 18
	altar.position = m["L"][0]
	add_child(altar)

	# Páginas del contrato
	for id in ["1", "2", "3"]:
		if Estado.flag("pagina_" + id):
			continue
		var pg := preload("res://scripts/objetos/interactuable.gd").new()
		pg.id = id
		pg.radio = 14
		pg.position = m[id][0]
		pg.add_child(Aspecto.sprite("pagina_" + id, preload("res://resources/referencia/letter.png")))
		pg.interactuado.connect(_on_pagina.bind(pg))
		add_child(pg)

	# Fraile falso
	if not Estado.flag("fraile_resuelto"):
		var fraile := preload("res://scripts/objetos/figura.gd").new()
		fraile.name = "FraileFalso"
		fraile.id_textura = "fraile_falso"
		fraile.textura = preload("res://resources/personajes/fraile.png")
		fraile.position = m["F"][0] + Vector2(0, 6)
		var sombra := Aspecto.sprite("sombra_fraile", preload("res://resources/personajes/capataz.png"))
		sombra.position.y = 6
		sombra.modulate = Color(0.13, 0.08, 0.15, 0.7)
		fraile.add_child(sombra)
		var hablar := preload("res://scripts/objetos/interactuable.gd").new()
		hablar.position = Vector2(0, -8)
		hablar.radio = 18
		hablar.interactuado.connect(_on_fraile.bind(fraile))
		fraile.add_child(hablar)
		add_child(fraile)

	# Escribano
	escribano = preload("res://scripts/objetos/escribano.gd").new()
	escribano.position = m["E"][0] + Vector2(0, 4)
	escribano.sordo = Estado.flag("oferta2_aceptada")
	escribano.atrapado.connect(_on_escribano)
	add_child(escribano)

	# Almas en pena
	for id in ["a", "b", "c"]:
		if not m.has(id):
			continue
		var ruta := PackedVector2Array()
		for p in RUTAS[id]:
			ruta.append(p * TAM)
		var alma := agregar_alma("alma_" + id, m[id][0], ruta)
		alma.congelado = Estado.flag("oferta2_aceptada")
		almas.append(alma)

	# Nicho final
	var nicho := preload("res://scripts/objetos/interactuable.gd").new()
	nicho.position = m["N"][0]
	_nicho_pos = nicho.position
	nicho.radio = 16
	nicho.aviso = "Esconder piedra"
	nicho.add_child(Aspecto.sprite("nicho", Aspecto.textura("cripta_nicho", preload("res://resources/arte/cripta_nicho.png"))))
	nicho.interactuado.connect(_on_nicho)
	add_child(nicho)

	if not Estado.flag("oferta2_resuelta"):
		crear_zona(Rect2(m["O"][0] - Vector2(8, 40), Vector2(16, 64)), _oferta_diablo)

	if not Estado.flag("criptas_intro"):
		Estado.poner_flag("criptas_intro")
		_entrada()


func _entrada() -> void:
	Juego.en_cinematica = true
	await get_tree().create_timer(0.5).timeout
	await Juego.hablar("criptas.entrada.1")
	Juego.en_cinematica = false


func _on_pagina(id: String, nodo: Node) -> void:
	Sonido.tocar("pagina")
	Estado.poner_flag("pagina_" + id)
	Estado.paginas += 1
	var f: Array = FRAGMENTOS[id]
	if f[1] != "":
		Estado.agregar_clausula(f[1])
	nodo.queue_free()
	var lineas := [["", "Encuentras una página del contrato (%d/3):" % Estado.paginas], ["", f[0]]]
	if Estado.paginas == 3:
		lineas.append(["Cantuña", "«El pacto será cumplido si y solo si TODA piedra ocupa su lugar al primer rayo del sol.»"])
		lineas.append(["Cantuña", "Si falta una sola piedra cuando salga el sol… el pacto se rompe."])
	elif f[1] != "":
		lineas.append(["", "Nueva cláusula para discutir con el diablo: «%s»" % f[1]])
	await Juego.decir(lineas)


func _on_fraile(_id: String, fraile: Node2D) -> void:
	await Juego.hablar("criptas.on_fraile.1")
	var r := await Juego.elegir("criptas.on_fraile.2")
	match r:
		0:
			Estado.sospecha += 30
			await Juego.hablar("criptas.on_fraile.3")
			if Juego.revisar_final():
				return
		1:
			await Juego.hablar("criptas.on_fraile.4")
			Estado.poner_flag("fraile_desenmascarado")
		2:
			await Juego.hablar("criptas.on_fraile.5")
			return
	Estado.poner_flag("fraile_resuelto")
	var t := create_tween()
	t.tween_property(fraile, "modulate:a", 0.0, 0.6)
	t.tween_callback(fraile.queue_free)


func _on_escribano() -> void:
	Sonido.tocar("descubierto")
	Juego.en_cinematica = true
	await Juego.hablar("criptas.on_escribano.1")
	Juego.en_cinematica = false
	await revivir_en_mapa()


func _oferta_diablo() -> void:
	Juego.en_cinematica = true
	await Juego.hablar("criptas.oferta_diablo.1")
	var r := await Juego.elegir("criptas.oferta_diablo.2")
	Estado.poner_flag("oferta2_resuelta")
	if r == 1:
		Estado.alma -= 15
		Estado.sospecha += 25
		Estado.poner_flag("oferta2_aceptada")
		for a in almas:
			if is_instance_valid(a):
				a.congelado = true
		escribano.sordo = true
		_iluminar_ruta()
		await Juego.hablar("criptas.oferta_diablo.3")
		if Juego.revisar_final():
			return
	else:
		await Juego.hablar("criptas.oferta_diablo.4")
	Juego.en_cinematica = false


func _on_nicho(_id: String) -> void:
	await Juego.hablar("criptas.on_nicho.1")
	Estado.poner_flag("piedra_escondida")
	Sonido.tocar("susurro", 0.6)
	await Juego.hablar("criptas.on_nicho.2")
	await Juego.hablar("criptas.on_nicho.3")
	Estado.checkpoint = {"escena": "", "pos": Vector2.ZERO}
	Juego.cambiar_escena(Datos.NIVEL_4)


func _iluminar_ruta() -> void:
	var origen: Vector2i = Vector2i(jugador.position / TAM)
	var destino := Vector2i(_nicho_pos / TAM)
	var visitados := {origen: origen}
	var cola: Array[Vector2i] = [origen]
	var indice := 0
	while indice < cola.size() and not visitados.has(destino):
		var actual := cola[indice]
		indice += 1
		for paso in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var siguiente: Vector2i = actual + paso
			if siguiente.y < 0 or siguiente.y >= grid.size() or siguiente.x < 0 or siguiente.x >= grid[siguiente.y].length():
				continue
			if grid[siguiente.y][siguiente.x] != "#" and not visitados.has(siguiente):
				visitados[siguiente] = actual
				cola.append(siguiente)
	var cursor := destino
	var cuenta := 0
	while visitados.has(cursor) and cursor != origen:
		if cuenta % 4 == 0:
			decorar("vela", Vector2(cursor * TAM) + Vector2.ONE * TAM / 2.0)
		cursor = visitados[cursor]
		cuenta += 1
