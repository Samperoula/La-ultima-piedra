extends Control
## Escena principal: el televisor. El juego corre dentro de la pantalla (SubViewport 640×360).
## Al presionar INICIAR (botón o E) la TV se enciende y empieza la intro.

@onready var tv: Control = $TV
@onready var escena: Node = $Pantalla/SubViewport/Escena
@onready var hud: CanvasLayer = $Pantalla/SubViewport/HUD
@onready var dialogo: CanvasLayer = $Pantalla/SubViewport/Dialogo
@onready var fade: CanvasLayer = $Pantalla/SubViewport/Fade
@onready var crt: ColorRect = $CRT
@onready var boton: Button = $Iniciar

var encendida := false


func _ready() -> void:
	Juego.registrar(escena, hud, dialogo, fade)
	hud.visible = false
	boton.focus_mode = Control.FOCUS_NONE  # que Enter/Espacio no lo vuelvan a presionar
	boton.pressed.connect(_on_iniciar)
	crt.material.set_shader_parameter("encendido", 0.0)
	crt.material.set_shader_parameter("estatica", 0.0)
	$Volumen.pressed.connect(_on_volumen)


## La perilla de VOLUMEN de la TV: cada clic cambia el volumen (3 niveles y mudo).
func _on_volumen() -> void:
	Sonido.volumen = (Sonido.volumen + 1) % 4
	Sonido.aplicar_volumen()
	tv.perilla_volumen = Sonido.volumen
	Sonido.tocar("seleccion")


func _process(_delta: float) -> void:
	if not encendida and Input.is_action_just_pressed("aceptar"):
		_on_iniciar()
	if Input.is_action_just_pressed("pantalla_completa"):
		var modo := DisplayServer.window_get_mode()
		if modo == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _on_iniciar() -> void:
	if encendida:
		Juego.nueva_partida()  # REINICIAR
		return
	encendida = true
	boton.text = "REINICIAR"
	tv.led_encendido = true
	Sonido.tocar("encendido")
	# Animación de encendido: línea blanca → nieve → imagen
	var m: ShaderMaterial = crt.material
	m.set_shader_parameter("estatica", 1.0)
	var t := create_tween()
	t.tween_method(func(v): m.set_shader_parameter("encendido", v), 0.0, 0.04, 0.15)
	t.tween_method(func(v): m.set_shader_parameter("encendido", v), 0.04, 1.0, 0.35)
	t.tween_interval(0.35)
	t.tween_method(func(v): m.set_shader_parameter("estatica", v), 1.0, 0.0, 0.4)
	Juego.nueva_partida()
