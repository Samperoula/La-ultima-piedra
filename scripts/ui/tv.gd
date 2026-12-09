extends TextureRect

var led_encendido := false:
	set(valor):
		led_encendido = valor
		$LED.modulate = Color(0.52, 1.0, 0.58) if valor else Color(0.72, 0.36, 0.3)

var perilla_volumen := 2:
	set(valor):
		perilla_volumen = valor
		$IndicadorVolumen.text = "Volumen %d / 3" % valor


func _ready() -> void:
	texture = Aspecto.textura("televisor", texture)
