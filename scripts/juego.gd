extends Node
## Controla el flujo del juego dentro de la pantalla del televisor:
## cambiar de nivel, mostrar diálogos y resolver finales.
##
## Importante: el juego corre dentro de un SubViewport (la pantalla de la TV),
## por eso NO usamos get_tree().change_scene_to_file(); eso cambiaría la TV entera.
## Usa siempre Juego.cambiar_escena("res://...").

var contenedor: Node      ## Donde vive la escena actual (dentro del SubViewport)
var hud: CanvasLayer
var dialogo: CanvasLayer
var fade: CanvasLayer

var escena_actual := ""
var bloqueado := false    ## true mientras hay diálogo/cinemática: el jugador no se mueve
var en_transicion := false
var en_cinematica := false  ## Ponlo en true durante escenas guionizadas largas


func jugador_puede_moverse() -> bool:
	return not (bloqueado or en_cinematica or en_transicion)

var final_tipo := ""
var impacto_pendiente := 0.0


func mundo_en_pausa() -> bool:
	return impacto_pendiente > 0.0 or en_transicion or en_cinematica or (is_instance_valid(dialogo) and dialogo.es_del_diablo())


func registrar(p_contenedor: Node, p_hud: CanvasLayer, p_dialogo: CanvasLayer, p_fade: CanvasLayer) -> void:
	contenedor = p_contenedor
	hud = p_hud
	dialogo = p_dialogo
	fade = p_fade


func nueva_partida() -> void:
	if en_transicion or bloqueado or en_cinematica:
		return
	Estado.reiniciar()
	en_cinematica = false
	bloqueado = false
	dialogo.cerrar()
	cambiar_escena(Datos.ESCENA_INTRO)


func cambiar_escena(ruta: String, con_fundido := true) -> void:
	if en_transicion:
		return
	var recurso := load(ruta) as PackedScene
	if not recurso:
		push_error("No se pudo cargar la escena " + ruta)
		return
	en_transicion = true
	bloqueado = true
	if con_fundido:
		await fade.oscurecer()
	for hijo in contenedor.get_children():
		hijo.queue_free()
	await get_tree().process_frame
	var escena := recurso.instantiate()
	escena_actual = ruta
	hud.visible = escena.get("muestra_hud") == true
	hud.actualizar()
	contenedor.add_child(escena)
	bloqueado = false
	en_transicion = false
	if con_fundido:
		await fade.aclarar()


func linea_libre(origen: Vector2, destino: Vector2, jugador: CollisionObject2D) -> bool:
	if origen.is_equal_approx(destino):
		return true
	var consulta := PhysicsRayQueryParameters2D.create(origen, destino, 1, [jugador.get_rid()])
	return jugador.get_world_2d().direct_space_state.intersect_ray(consulta).is_empty()


# ---------- Finales ----------

## Si Alma = 0 o Sospecha = 100, va al final. Devuelve true si terminó el juego.
func revisar_final() -> bool:
	var tipo := Estado.final_pendiente()
	if tipo == "":
		return false
	ir_a_final(tipo)
	return true


func ir_a_final(tipo: String) -> void:
	en_cinematica = false
	final_tipo = tipo
	dialogo.cerrar()
	cambiar_escena(Datos.ESCENA_FINAL)


# ---------- Atajos de diálogo ----------

## await Juego.decir([["Fraile", "Hola"], ["Cantuña", "..."]])
func decir(lineas: Array) -> void:
	bloqueado = true
	await dialogo.mostrar(lineas)
	await _soltar()


## var i = await Juego.preguntar("Diablo", "¿Aceptas?", ["Sí", "No"])
func preguntar(quien: String, texto: String, opciones: Array, rechazo := -1, limite := 0.0) -> int:
	bloqueado = true
	var r: int = await dialogo.preguntar(quien, texto, opciones, rechazo, limite)
	await _soltar()
	return r


## Espera un par de cuadros para que la tecla que cerró el diálogo no active otra cosa.
func _soltar() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	bloqueado = false


## Seguro anti-pantalla-negra: si el fundido se queda oscuro sin motivo, lo aclara.
var _tiempo_negro := 0.0

func _process(delta: float) -> void:
	impacto_pendiente = maxf(0.0, impacto_pendiente - delta)
	if fade == null:
		return
	var oscuro: bool = fade.rect.modulate.a > 0.9
	if oscuro and not en_transicion and not dialogo.visible and not en_cinematica:
		_tiempo_negro += delta
		if _tiempo_negro > 2.5:
			_tiempo_negro = 0.0
			fade.aclarar(0.3)
	else:
		_tiempo_negro = 0.0


const CATALOGOS := ["comun", "taller", "cantera", "criptas", "atrio"]
var _conversaciones: Dictionary = {}


func _ready() -> void:
	for nombre in CATALOGOS:
		var ruta := "res://resources/dialogos/%s.json" % nombre
		var entradas: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
		if entradas is Dictionary:
			_conversaciones.merge(entradas)
		else:
			push_error("Catálogo de diálogos inválido: " + ruta)


func hablar(id: String) -> void:
	await _recorrer_dialogo(id)


func elegir(id: String, limite := 0.0) -> int:
	return await _recorrer_dialogo(id, limite)


func _recorrer_dialogo(id: String, limite := 0.0) -> int:
	var visitados := {}
	var respuesta := -1
	while not id.is_empty():
		if visitados.has(id) or not _conversaciones.has(id):
			push_error("Diálogo inexistente o circular: " + id)
			return respuesta
		visitados[id] = true
		var entrada: Dictionary = _conversaciones[id]
		var lineas: Array = entrada.get("lineas", [])
		if not lineas.is_empty():
			await decir(lineas)
		var opciones: Array = entrada.get("opciones", [])
		var siguiente: String = entrada.get("siguiente", "")
		if not opciones.is_empty():
			var opciones_texto: Array = opciones.map(func(opcion): return opcion["texto"])
			var rechazo: int = entrada.get("rechazo", -1)
			var seleccion := await preguntar(entrada["quien"], entrada["texto"], opciones_texto, rechazo, limite)
			var opcion: Dictionary = opciones[clampi(seleccion, 0, opciones.size() - 1)]
			if respuesta == -1:
				respuesta = int(opcion["valor"])
			siguiente = opcion.get("siguiente", siguiente)
		id = siguiente
		limite = 0.0
	return respuesta
