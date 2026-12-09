extends "res://scripts/nivel.gd"
## Nivel 1 · El taller (9 p. m.) · sin peligro.
## Orden: despertar → hablar con el fraile (carta) → mesa (puzzle de planos)
## → aparece el hombre elegante → firmar el pacto → salir por la puerta.

const Puzzle := preload("res://scripts/ui/puzzle_planos.gd")
const HERRAMIENTAS := {
	"farol": preload("res://resources/arte/vela.png"),
	"rosario": preload("res://resources/arte/cruz.png"),
	"agua_bendita": preload("res://resources/referencia/letter.png"),
}

@onready var fraile: Node2D = $Fraile
@onready var hombre: Node2D = $HombreElegante
@onready var oscuridad: CanvasModulate = $Oscuridad


func iniciar() -> void:
	_preparar_fondo()
	aplicar_tema($Paredes, preload("res://resources/arte/adobe_pared_arriba.png"), preload("res://resources/arte/adobe_pared.png"))
	decorar("cruz", Vector2(160, 14))
	decorar("vela", Vector2(108, 60))
	decorar("vela", Vector2(64, 60))
	hombre.visible = false
	$Mesa.aviso = "Ordenar planos"
	$Mesa.interactuado.connect(_on_mesa)
	$Fraile/Hablar.aviso = "Leer carta"
	$Fraile/Hablar.interactuado.connect(_on_fraile)
	if Estado.flag("carta"):
		fraile.queue_free()
	if Estado.flag("pacto_firmado"):
		oscuridad.color = Color(0.55, 0.5, 0.6)
		if not Estado.tiene_herramientas:
			_entregar_herramientas()
		return
	_despertar()


func _despertar() -> void:
	Juego.en_cinematica = true
	await get_tree().create_timer(0.6).timeout
	await Juego.hablar("taller.despertar.1")
	Juego.en_cinematica = false


func _on_fraile(_id: String) -> void:
	if Estado.flag("carta"):
		return
	await Juego.hablar("taller.on_fraile.1")
	Estado.poner_flag("carta")
	var t := create_tween()
	t.tween_property(fraile, "modulate:a", 0.0, 0.6)
	t.tween_callback(fraile.queue_free)


func _on_mesa(_id: String) -> void:
	if Estado.flag("pacto_firmado"):
		await Juego.hablar("taller.on_mesa.1")
		return
	if not Estado.flag("carta"):
		await Juego.hablar("taller.on_mesa.2")
		return
	Juego.en_cinematica = true
	var puzzle := Puzzle.new()
	add_child(puzzle)
	await puzzle.resuelto
	Estado.poner_flag("planos_resueltos")
	await Juego.hablar("taller.on_mesa.3")
	await _pacto()
	Juego.en_cinematica = false


func _pacto() -> void:
	# Las velas se apagan
	var t := create_tween()
	t.tween_property(oscuridad, "color", Color(0.12, 0.08, 0.12), 1.2)
	await t.finished
	jugador.luz.enabled = true
	hombre.visible = true
	hombre.modulate.a = 0.0
	var t2 := create_tween()
	t2.tween_property(hombre, "modulate:a", 1.0, 1.0)
	await t2.finished
	await Juego.hablar("taller.pacto.1")
	while true:
		var r := await Juego.elegir("taller.pacto.2")
		if r == 0:
			break
		await Juego.hablar("taller.pacto.3")
	await Juego.fade.destello(Color(0.8, 0.1, 0.1), 2)
	await Juego.hablar("taller.pacto.4")
	var t3 := create_tween()
	t3.tween_property(hombre, "modulate:a", 0.0, 0.5)
	await t3.finished
	hombre.visible = false
	Estado.poner_flag("pacto_firmado")
	_entregar_herramientas()
	create_tween().tween_property(oscuridad, "color", Color(0.55, 0.5, 0.6), 1.0)
	await Juego.hablar("taller.pacto.5")

func _preparar_fondo() -> void:
	var fondo := Aspecto.textura("taller_fondo")
	var pared_arriba := preload("res://resources/arte/adobe_pared_arriba.png")
	var pared_frente := preload("res://resources/arte/adobe_pared.png")
	if fondo:
		$Piso.texture = fondo
		$Piso.stretch_mode = TextureRect.STRETCH_SCALE
		$Paredes.hide()
		$Muebles.hide()
		return
	aplicar_tema($Muebles, pared_arriba, pared_frente)
	_poner_mueble($Muebles/MesaTrabajo, "escritorio", preload("res://resources/referencia/escritorio.png"))
	_poner_mueble($Muebles/Petate, "cama", preload("res://resources/referencia/cama.png"))


func _poner_mueble(cuerpo: StaticBody2D, id: String, png: Texture2D) -> void:
	cuerpo.dibujar = false
	var imagen := TextureRect.new()
	imagen.texture = Aspecto.textura(id, png)
	imagen.modulate = Color(0.8, 0.74, 0.63)
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	imagen.size = cuerpo.tamano
	cuerpo.add_child(imagen)



func _entregar_herramientas() -> void:
	var posicion := Vector2(121, 115)
	for clave in HERRAMIENTAS:
		var id: String = clave
		if not Estado.flag("herramienta_" + id):
			var etiqueta := "Recoger " + id.replace("_", " ")
			var zona := crear_interaccion(posicion, etiqueta, _recoger_herramienta.bind(id), 9)
			zona.add_child(Aspecto.sprite(id, HERRAMIENTAS[id]))
			zona.interactuado.connect(func(_id): zona.queue_free())
		posicion.x += 22.0


func _recoger_herramienta(id: String) -> void:
	Estado.poner_flag("herramienta_" + id)
	Juego.hud.avisar("Recogiste " + id.replace("_", " "))
	if Estado.flag("herramienta_farol") and Estado.flag("herramienta_rosario") and Estado.flag("herramienta_agua_bendita"):
		Estado.tiene_herramientas = true
		Estado.poner_flag("herramientas_recogidas")
