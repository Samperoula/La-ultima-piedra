extends "res://scripts/nivel.gd"
## Nivel 2 · Las calles de Quito (10 p. m., después del toque de ánimas) · sigilo y suspenso.
## Cantuña cruza la ciudad desde su taller hasta el convento de San Francisco.
## - La RONDA (alguaciles con farol) patrulla: si te ven, te devuelven al último punto (−10 Vida).
## - Una PROCESIÓN de cucuruchos cruza la calle… y no son vivos. Escóndete en los zaguanes.
## - El hombre elegante se asoma en las esquinas y desaparece cuando te acercas.
## - Vecinos que cuentan la leyenda: el bando del convento, las comadres, la viuda, el ciego.
## Mapa: '#' pared · P inicio · B bando · M comadres · a g b ronda · d e asomos del diablo
##       H pila · V viuda · x cruz · L altar · f pasos · n procesión · q cucuruchos · C ciego
##       S puerta de San Francisco · T entrada a la plaza · v farol · k velas

const MAPA := [
	"##############################################",
	"##############################################",
	"##############################################",
	"##############################################",
	"##############################################",
	"##############################################",
	"##############################################",
	"##############################################",
	"##############################################",
	"##############################################",
	"##############################################",
	"##############################################",
	"##############################################",
	"##############################################",
	"##############.v............................v#",
	"##############........k......S......k........#",
	"##############...........................T...#",
	"##############...............................#",
	"########################################....##",
	"#############.##.##.###########.............##",
	"#..v.B....M.........v..########v............##",
	"#.P.........a..........########...g.........##",
	"#......................########.............##",
	"########.######.##.#...#################v...##",
	"####################..v#################.b..##",
	"####################....################....##",
	"###################....#################....##",
	"####################...#################....##",
	"####################.d.#################....##",
	"##############..............x.v#########....##",
	"##############..H..........V...#########....##",
	"##############.f..L..........n.#########....##",
	"##############v................##.##.###..e.##",
	"########################.v...............C.###",
	"########################..................q###",
	"########################............v......###",
	"##########################.###.###.###.#######",
	"##############################################",
	"##############################################",
]

## Rutas de la ronda (en baldosas, relativas al inicio)
const RUTAS := {
	"a": [Vector2(0, 0), Vector2(8, 0), Vector2(8, -1), Vector2(0, -1)],
	"g": [Vector2(0, 0), Vector2(9, 0), Vector2(9, 1), Vector2(-2, 1)],
	"b": [Vector2(0, 0), Vector2(0, 9)],
}

var _marcas := {}
var _procesion_activa := false
var _t_procesion := 0.0
var _cucuruchos: Array[Node2D] = []
var _fin_procesion := 0.0
var _pasos_activos := false
var _t_pasos := 0.0
var _atrapado := false


func iniciar() -> void:
	var m := construir_mapa(PackedStringArray(MAPA), Color(0.78, 0.75, 0.7), Color(0.32, 0.3, 0.3), Color.GRAY, {
		"arriba": preload("res://resources/arte/calle_pared_arriba.png"),
		"frente": preload("res://resources/arte/calle_pared.png"),
		"piso": preload("res://resources/arte/calle_piso.png"),
		"piso2": preload("res://resources/arte/calle_piso2.png"),
	})
	_marcas = m
	for p in m.get("v", []):
		decorar("vela", p)
	for p in m.get("k", []):
		var velas: Sprite2D = decorar("vela", p)
		velas.texture = preload("res://resources/arte/velas_encendidas.png")
	for p in m.get("x", []):
		var cruz: Sprite2D = decorar("cruz", p)
		cruz.texture = preload("res://resources/arte/cruz_madera.png")
	if not volviendo_de_batalla and Estado.checkpoint.escena != Juego.escena_actual:
		jugador.global_position = m["P"][0]
		jugador.camara.reset_smoothing()

	# La fachada de San Francisco (arte del equipo) domina la plaza de arriba
	var fachada := Sprite2D.new()
	fachada.texture = preload("res://resources/arte/san_francisco.png")
	fachada.centered = false
	fachada.position = Vector2(m["S"][0].x - 240.0, 14 * TAM - 212.0)
	fachada.z_index = 2
	var luna := CanvasItemMaterial.new()
	luna.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED  # la luna la ilumina aunque la calle esté oscura
	fachada.material = luna
	fachada.modulate = Color(0.62, 0.64, 0.8)
	fachada.name = "Fachada"
	add_child(fachada)

	_interactuable(m["B"][0], "Leer el bando", preload("res://resources/arte/bando.png"), _on_bando, Vector2(0, -8))
	_interactuable(m["H"][0], "Pila de la plaza", preload("res://resources/arte/pila.png"), _on_pila, Vector2(0, -4))
	_persona(m["V"][0], preload("res://resources/arte/viuda.png"), "Hablar", _on_viuda)
	_persona(m["C"][0], preload("res://resources/arte/ciego.png"), "Hablar", _on_ciego)

	var altar := preload("res://scripts/objetos/altar.gd").new()
	altar.id = "altar_calles"
	altar.radio = 18
	altar.position = m["L"][0]
	add_child(altar)

	# La ronda
	for id in ["a", "g", "b"]:
		var v := preload("res://escenas/objetos/vigia.tscn").instantiate()
		v.estilo = "vivo"
		v.position = m[id][0]
		var ruta := PackedVector2Array()
		for p in RUTAS[id]:
			ruta.append(p * TAM)
		v.puntos = ruta
		v.alcance = 62
		v.angulo = 56
		v.velocidad = 24
		v.pausa = 1.4
		v.color_cono = Color(1.0, 0.85, 0.45, 0.2)
		v.detectado.connect(_on_ronda)
		add_child(v)
		v.animacion.sprite_frames = _frames(preload("res://resources/arte/alguacil.png"))
		v.animacion.position.y = -12
		var farol := Vela.new()
		farol.energia = 0.7
		farol.position = Vector2(6, -10)
		v.add_child(farol)

	# Asomos del diablo
	for p in m.get("d", []) + m.get("e", []):
		var asomo := Asomo.new()
		asomo.position = p + Vector2(0, 6)
		add_child(asomo)

	crear_zona(Rect2(m["M"][0] - Vector2(24, 16), Vector2(48, 48)), _on_comadres)
	crear_zona(Rect2(m["f"][0] - Vector2(8, 24), Vector2(16, 56)), _on_pasos)
	crear_zona(Rect2(m["n"][0] - Vector2(8, 40), Vector2(16, 64)), _on_procesion)
	crear_zona(Rect2(Vector2(40 * TAM, 17 * TAM), Vector2(4 * TAM, 2 * TAM)), _on_plaza)
	_fin_procesion = 24 * TAM + 4

	if not Estado.flag("calles_intro"):
		Estado.poner_flag("calles_intro")
		_entrada()
	elif Estado.flag("procesion_vista"):
		_procesion_activa = true


func _entrada() -> void:
	Juego.en_cinematica = true
	await Juego.ambiente.capitulo("II · Las calles de Quito", "Diez de la noche · después del toque de ánimas")
	Sonido.tocar("campana", 0.8)
	await Juego.decir([
		["", "Las campanas de San Francisco tocan a ánimas. Desde ahora nadie debe andar por la calle: ni los vivos… ni los otros."],
		["Cantuña", "La cantera está bajo los cimientos del convento, al otro lado de la ciudad. Tengo que llegar sin que me vean."],
		["", "La RONDA de alguaciles vigila con faroles. Escóndete en los ZAGUANES (los huecos de las puertas) y camina con SHIFT."],
	])
	Juego.en_cinematica = false


# ---------------- La leyenda, contada por la ciudad ----------------

func _on_bando() -> void:
	Sonido.tocar("pagina")
	await Juego.decir([
		["Bando", "SE HACE SABER: el indio Francisco Cantuña recibió del convento oro y plata para levantar el atrio de San Francisco."],
		["Bando", "Si al alba del domingo la obra no estuviere acabada, será llevado a la cárcel de la Real Audiencia por deudor. — El padre guardián."],
		["Cantuña", "Ya lo pregonan en las paredes… Toda la ciudad sabe que mañana me llevan preso."],
	])


func _on_comadres() -> void:
	await Juego.decir([
		["Voz tras una ventana", "Psst… comadre, ¿ya supiste? Dicen que el Cantuña tiene oro escondido."],
		["Otra voz", "Dicen que su taita ayudó a enterrar el tesoro de Rumiñahui cuando llegaron los españoles."],
		["Voz tras una ventana", "Entonces, ¿por qué no le alcanza para pagar a los mitayos? Se lo llevan preso, pobrecito…"],
		["Otra voz", "Mi marido lo vio esta tarde en la quebrada, hablando solo con un caballero de capa roja que no hacía sombra."],
		["Voz tras una ventana", "…Calla, comadre. Alguien camina allá abajo. Cierra la ventana."],
	])
	Sonido.tocar("golpe", 1.4)


func _on_viuda(_id: String) -> void:
	if Estado.flag("viuda"):
		await Juego.decir([["Viuda", "Que Taita Dios te acompañe, Cantuña. Y no mires atrás."]])
		return
	Estado.poner_flag("viuda")
	await Juego.decir([
		["Viuda", "Mi Tomás cargaba piedra para San Francisco. Una se le vino encima en la cantera. Los frailes dijeron que fue la voluntad de Dios."],
		["Viuda", "Pero esa tarde yo vi a un caballero de capa roja rondando la obra. Sonreía mientras sacaban a mi Tomás."],
		["Viuda", "Si bajas a la cantera, no mires a los ojos al capataz. Dicen que ya no es un hombre."],
		["Viuda", "Toma, el aceite de mi lamparita. Allá abajo la oscuridad se come a los vivos."],
		["", "Obtienes +2 de aceite para el farol."],
	])
	Estado.aceite += 2


func _on_ciego(_id: String) -> void:
	if Estado.flag("ciego"):
		await Juego.decir([["Ciego", "Cada palabra, Cantuña. Él escribe para que leas lo que quieres leer."]])
		return
	Estado.poner_flag("ciego")
	await Juego.decir([
		["Ciego", "Ese paso lo conozco… ¿Cantuña? Esta noche Quito huele a azufre, hijo. Los ciegos vemos lo que ustedes no."],
		["Ciego", "Hace años un caballero me ofreció devolverme la vista. Solo tenía que firmar."],
		["Ciego", "No firmé. Pero aprendí una cosa: él NUNCA miente en lo que escribe. Escribe para que tú leas lo que quieres leer."],
		["Ciego", "…Ya firmaste, ¿verdad? Lo huelo en tu mano. Entonces lee cada palabra, Cantuña. Cada una."],
		["Cantuña", "«TODA piedra estará en su lugar.» Toda…"],
	])


func _on_pila() -> void:
	if Estado.flag("pila"):
		await Juego.decir([["", "El agua de la pila tiembla, aunque no hay viento."]])
		return
	Estado.poner_flag("pila")
	Sonido.tocar("altar")
	Estado.agua_bendita += 1
	await Juego.decir([
		["", "La pila de la plaza. El padre la bendijo esta mañana."],
		["", "Rezas un avemaría y llenas el frasco. (+1 Agua bendita)"],
	])


# ---------------- Sustos ----------------

func _on_pasos() -> void:
	_pasos_activos = true
	await get_tree().create_timer(6.0, false).timeout
	_pasos_activos = false
	if not is_inside_tree():
		return
	Juego.en_cinematica = true
	jugador.velocity = Vector2.ZERO
	await Juego.decir([["Cantuña", "…¿Quién anda ahí? ¡Muéstrate!"]])
	await get_tree().create_timer(0.8, false).timeout
	Sonido.tocar("golpe", 0.55)
	await get_tree().create_timer(0.5, false).timeout
	Juego.ambiente.apagon(1.0)
	await get_tree().create_timer(1.2, false).timeout
	await Juego.decir([["", "Nadie. Solo el eco de unos pasos que ya no son los tuyos."]])
	Juego.en_cinematica = false


func _on_procesion() -> void:
	Estado.poner_flag("procesion_vista")
	Juego.en_cinematica = true
	Sonido.tocar("campana", 0.6)
	await Juego.decir([
		["", "Se oye una matraca al fondo de la calle. Luces de velas avanzan despacio."],
		["Cantuña", "¿Una procesión? ¿A esta hora? Los cucuruchos solo salen en Semana Santa…"],
		["Cantuña", "Taita Dios… no caminan. Flotan. Esas son almas que todavía pagan sus pecados."],
		["", "Que no te vean. Métete en un ZAGUÁN cuando pasen y espera a que se alejen."],
	])
	Juego.en_cinematica = false
	_procesion_activa = true
	_t_procesion = 0.0


func _physics_process(delta: float) -> void:
	if _pasos_activos and jugador.velocity.length() > 10:
		_t_pasos -= delta
		if _t_pasos <= 0:
			_t_pasos = 0.42
			Sonido.tocar("golpe", 1.7 + randf() * 0.1)
			Sonido.pedir_tension(0.6)
	if not _procesion_activa:
		return
	_t_procesion -= delta
	if _t_procesion <= 0 and Juego.jugador_puede_moverse():
		_t_procesion = 15.0
		_lanzar_procesion()
	for c in _cucuruchos.duplicate():
		if not is_instance_valid(c):
			_cucuruchos.erase(c)
		elif c.position.x <= _fin_procesion + 2:
			_cucuruchos.erase(c)
			var t := create_tween()
			t.tween_property(c, "modulate:a", 0.0, 0.6)
			t.tween_callback(c.queue_free)


func _lanzar_procesion() -> void:
	Sonido.tocar("susurro", 0.7)
	var inicio: Vector2 = _marcas["q"][0]
	for i in 4:
		var c := preload("res://escenas/objetos/vigia.tscn").instantiate()
		c.position = inicio + Vector2(i * 22, 0)
		c.puntos = PackedVector2Array([Vector2.ZERO, Vector2(_fin_procesion - c.position.x, 0)])
		c.velocidad = 17
		c.pausa = 0.0
		c.alcance = 52
		c.angulo = 70
		c.color_cono = Color(0.75, 0.55, 1.0, 0.16)
		c.detectado.connect(_on_cucurucho)
		add_child(c)
		c.animacion.sprite_frames = _frames(preload("res://resources/arte/cucurucho.png"))
		var vela := Vela.new()
		vela.energia = 0.45
		vela.position = Vector2(-5, -8)
		c.add_child(vela)
		_cucuruchos.append(c)


func _on_ronda(_vigia: Node2D) -> void:
	if _atrapado:
		return
	_atrapado = true
	Sonido.tocar("descubierto")
	Juego.en_cinematica = true
	await Juego.decir([
		["Alguacil", "¡Alto! ¿Quién anda en la calle después del toque de ánimas?"],
		["Alguacil", "¡Ah, el indio Cantuña! El de la deuda. ¡A tu casa, o mañana amaneces en la cárcel!"],
		["", "El alguacil te empuja con la vara de vuelta por donde viniste. (−10 Vida)"],
	])
	Estado.vida -= 10
	await Juego.fade.oscurecer(0.4)
	volver_al_checkpoint()
	await Juego.fade.aclarar(0.3)
	Juego.en_cinematica = false
	_atrapado = false
	if Estado.vida <= 0:
		await revivir_en_mapa()


func _on_cucurucho(_vigia: Node2D) -> void:
	if _atrapado:
		return
	_atrapado = true
	Sonido.tocar("descubierto")
	Juego.en_cinematica = true
	await Juego.ambiente.susto()
	await Juego.decir([
		["", "Los cucuruchos se giran a la vez. Bajo las capuchas no hay rostro: solo oscuridad que te mira."],
		["Voces", "Reza por nosotros, Cantuña… que pronto rezarán por ti."],
		["", "Sientes que algo se queda con un pedazo de ti. (−10 Alma)"],
	])
	Estado.alma -= 10
	await Juego.fade.oscurecer(0.4)
	volver_al_checkpoint()
	await Juego.fade.aclarar(0.3)
	Juego.en_cinematica = false
	_atrapado = false
	Juego.revisar_final()


# ---------------- Llegada a San Francisco ----------------

func _on_plaza() -> void:
	Juego.en_cinematica = true
	_procesion_activa = false
	jugador.velocity = Vector2.ZERO
	var cam: Camera2D = jugador.camara
	var zoom_antes := cam.zoom
	var limites_antes := Rect2(limites)
	var fachada: Sprite2D = $Fachada
	var centro := fachada.position + Vector2(240, 150)
	# Una cámara aparte sube despacio hasta la fachada
	var grua := Camera2D.new()
	grua.zoom = cam.get_zoom()
	add_child(grua)
	grua.global_position = cam.get_screen_center_position()
	grua.make_current()
	var mirar := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	mirar.tween_property(grua, "zoom", Vector2(1.0, 1.0), 3.0)
	mirar.tween_property(grua, "global_position", centro, 3.0)
	await mirar.finished
	Sonido.tocar("campana", 0.5)
	await Juego.decir([
		["", "La plaza de San Francisco. La iglesia se levanta blanca y enorme bajo la luna."],
		["", "Y frente a ella, donde ayer solo había tierra, se oyen cinceles. Cientos. Sin nadie que los sostenga."],
		["Cantuña", "Ya empezaron… Sus obreros trabajan y yo no veo a ninguno."],
	])
	Sonido.diablo_hablando = true
	await Juego.decir([
		["Diablo", "Bonita iglesia, ¿no, Cantuña? Al amanecer tendrá su atrio. Y yo, lo mío."],
		["Diablo", "Ve, baja a la cantera. Mis obreros no se cansan… pero se aburren. Diviértelos un rato."],
	])
	Sonido.diablo_hablando = false
	await Juego.decir([["Cantuña", "La entrada a la cantera está bajo el convento. Una piedra, solo una. Y la escondo."]])
	var volver := create_tween().set_parallel()
	volver.tween_property(grua, "zoom", zoom_antes, 0.6)
	volver.tween_property(grua, "global_position", jugador.global_position, 0.6)
	await volver.finished
	cam.make_current()
	grua.queue_free()
	limites = limites_antes
	Estado.checkpoint = {"escena": "", "pos": Vector2.ZERO}
	Juego.en_cinematica = false
	Juego.cambiar_escena(Datos.NIVEL_2)


# ---------------- Ayudas ----------------

func _interactuable(pos: Vector2, pista: String, tex: Texture2D, accion: Callable, desfase := Vector2.ZERO) -> void:
	var it := preload("res://scripts/objetos/interactuable.gd").new()
	it.position = pos
	it.radio = 16
	it.pista = pista
	var s := Sprite2D.new()
	s.texture = tex
	s.position = desfase
	it.add_child(s)
	it.interactuado.connect(func(_id): accion.call())
	add_child(it)


func _persona(pos: Vector2, tex: Texture2D, pista: String, accion: Callable) -> void:
	var f := preload("res://scripts/objetos/figura.gd").new()
	f.textura = tex
	f.position = pos + Vector2(0, 6)
	var hablar := preload("res://scripts/objetos/interactuable.gd").new()
	hablar.position = Vector2(0, -8)
	hablar.radio = 18
	hablar.pista = pista
	hablar.interactuado.connect(accion)
	f.add_child(hablar)
	add_child(f)


func _frames(tex: Texture2D) -> SpriteFrames:
	var f := SpriteFrames.new()
	for anim in ["idle", "down", "up", "right"]:
		if not f.has_animation(anim):
			f.add_animation(anim)
		f.set_animation_speed(anim, 2.0)
		f.add_frame(anim, tex)
	return f


## El hombre elegante, quieto al fondo de la calle. Cuando te acercas, ya no está.
class Asomo extends Node2D:
	var _visto := false
	var _sprite := Sprite2D.new()

	func _ready() -> void:
		_sprite.texture = preload("res://resources/personajes/elegante.png")
		_sprite.offset = Vector2(0, -12)
		_sprite.modulate = Color(0.75, 0.6, 0.6, 0.9)
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_sprite.material = m
		add_child(_sprite)
		z_index = 1

	func _process(_delta: float) -> void:
		if _visto:
			return
		var j := get_tree().get_first_node_in_group("jugador") as Node2D
		if j == null:
			return
		var d := global_position.distance_to(j.global_position)
		if d < 170:
			Sonido.pedir_tension(clampf(1.0 - (d - 60.0) / 110.0, 0.2, 1.0))
		if d < 72:
			_visto = true
			Sonido.tocar("susurro", 0.8)
			Efectos.texto(self, global_position + Vector2(0, -30), "Cantuña…", Color(1, 0.5, 0.45), 7)
			var t := create_tween()
			t.tween_property(_sprite, "modulate:a", 0.0, 0.25)
			t.tween_callback(queue_free)
