class_name Efectos
extends RefCounted
## Efectos visuales cortos para el combate: textos flotantes, humo, sacudidas y cámara lenta.
## Se usan así: Efectos.texto(self, global_position, "¡-10!", Color.RED)


## Material que ignora la oscuridad del nivel (para que los efectos siempre se vean).
static func sin_sombra() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return m


## Texto que sube y se desvanece (daño, avisos cortos).
static func texto(desde: Node, pos: Vector2, contenido: String, color := Color.WHITE, tamano := 9) -> void:
	var nivel := _nivel(desde)
	if nivel == null:
		return
	var l := Label.new()
	l.text = contenido
	l.material = sin_sombra()
	l.z_index = 50
	# La fuente pixel solo se ve nítida en múltiplos de 9
	l.add_theme_font_size_override("font_size", maxi(9, roundi(tamano / 9.0) * 9))
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(160, 14)
	l.position = (pos - Vector2(80, 22)).round()
	nivel.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 14, 0.7).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.35)
	t.tween_callback(l.queue_free)


## Nubecita de humo (cuando un enemigo desaparece o algo explota).
static func humo(desde: Node, pos: Vector2, color := Color(0.25, 0.2, 0.25), cantidad := 8) -> void:
	var nivel := _nivel(desde)
	if nivel == null:
		return
	for i in cantidad:
		var p := Polygon2D.new()
		var r := randf_range(2.0, 4.5)
		p.polygon = PackedVector2Array([Vector2(-r, -r), Vector2(r, -r), Vector2(r, r), Vector2(-r, r)])
		p.color = color
		p.material = sin_sombra()
		p.position = pos
		p.z_index = 40
		nivel.add_child(p)
		var dir := Vector2.RIGHT.rotated(randf() * TAU) * randf_range(8, 22)
		var t := p.create_tween()
		t.tween_property(p, "position", pos + dir + Vector2(0, -6), 0.5).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(p, "modulate:a", 0.0, 0.5)
		t.tween_callback(p.queue_free)


## Sacude la cámara de Cantuña.
static func sacudir(desde: Node, fuerza := 3.0, duracion := 0.2) -> void:
	var j := desde.get_tree().get_first_node_in_group("jugador")
	if j == null or not j.has_node("Camera2D"):
		return
	var cam: Camera2D = j.get_node("Camera2D")
	var t := cam.create_tween()
	var pasos := int(duracion / 0.04)
	for i in pasos:
		t.tween_property(cam, "offset", Vector2(randf_range(-fuerza, fuerza), randf_range(-fuerza, fuerza)), 0.04)
	t.tween_property(cam, "offset", Vector2.ZERO, 0.04)


## Cámara lenta un momento (esquiva perfecta, golpe final).
static func camara_lenta(desde: Node, escala := 0.35, duracion := 0.35) -> void:
	Engine.time_scale = escala
	await desde.get_tree().create_timer(duracion, true, false, true).timeout
	Engine.time_scale = 1.0


static func _nivel(desde: Node) -> Node:
	if not is_instance_valid(desde) or not desde.is_inside_tree():
		return null
	# El nivel es el hijo del contenedor de escenas de Juego
	if Juego.contenedor and Juego.contenedor.get_child_count() > 0:
		return Juego.contenedor.get_child(0)
	return desde.get_tree().current_scene
