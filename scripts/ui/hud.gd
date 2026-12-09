extends CanvasLayer
## Las 3 barras (Vida, Alma, Sospecha) y las herramientas.
## Se actualiza sola con la señal Estado.cambio.

var barras := {}
var panel: PanelContainer
var etiqueta_items := Label.new()
var objetivo := Label.new()


func _ready() -> void:
	layer = 10
	panel = PanelContainer.new()
	panel.position = Vector2(16, 12)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0, 0, 0, 0.55)
	estilo.set_corner_radius_all(3)
	estilo.content_margin_left = 6
	estilo.content_margin_right = 6
	estilo.content_margin_top = 4
	estilo.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", estilo)
	add_child(panel)

	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 2)
	panel.add_child(caja)

	_crear_barra(caja, "vida", "VIDA", Color(0.8, 0.15, 0.15))
	_crear_barra(caja, "alma", "ALMA", Color(0.55, 0.75, 1.0))
	_crear_barra(caja, "sospecha", "SOSPECHA", Color(0.95, 0.65, 0.1))

	etiqueta_items.add_theme_font_size_override("font_size", 10)
	etiqueta_items.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7))
	caja.add_child(etiqueta_items)
	objetivo.add_theme_font_size_override("font_size", 10)
	caja.add_child(objetivo)

	Estado.cambio.connect(actualizar)
	actualizar()


func _crear_barra(padre: Node, id: String, texto: String, color: Color) -> void:
	var fila := HBoxContainer.new()
	padre.add_child(fila)
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.custom_minimum_size.x = 58
	etiqueta.add_theme_font_size_override("font_size", 10)
	fila.add_child(etiqueta)

	var barra := ProgressBar.new()
	barra.custom_minimum_size = Vector2(90, 9)
	barra.max_value = 100
	barra.show_percentage = false
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.1, 0.08, 0.08)
	fondo.border_color = Color(0.6, 0.55, 0.5)
	fondo.set_border_width_all(1)
	var relleno := StyleBoxFlat.new()
	relleno.bg_color = color
	barra.add_theme_stylebox_override("background", fondo)
	barra.add_theme_stylebox_override("fill", relleno)
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(barra)

	var numero := Label.new()
	numero.custom_minimum_size.x = 24
	numero.add_theme_font_size_override("font_size", 10)
	fila.add_child(numero)
	barras[id] = {"barra": barra, "numero": numero}


func actualizar() -> void:
	objetivo.text = Estado.objetivo_actual()
	for id in barras:
		var valor: int = Estado.get(id)
		var b: ProgressBar = barras[id].barra
		var anterior := b.value
		create_tween().tween_property(b, "value", float(valor), 0.25)
		barras[id].numero.text = str(valor)
		if valor < anterior and id == "vida":
			_sacudir(b)
	if Estado.tiene_herramientas:
		etiqueta_items.text = "Aceite %d   Agua bendita %d   Rosario %d" % [Estado.aceite, Estado.agua_bendita, Estado.rosario]
	else:
		etiqueta_items.text = ""


func _sacudir(nodo: Control) -> void:
	var base := nodo.position
	var t := create_tween()
	for i in 3:
		t.tween_property(nodo, "position", base + Vector2(2, 0), 0.03)
		t.tween_property(nodo, "position", base - Vector2(2, 0), 0.03)
	t.tween_property(nodo, "position", base, 0.03)


## Si Cantuña camina por detrás de la HUD, la HUD se vuelve transparente.
func _process(_delta: float) -> void:
	if panel == null or not visible:
		return
	var j := get_tree().get_first_node_in_group("jugador") as Node2D
	var objetivo := 1.0
	if j and j.is_inside_tree():
		var p := j.get_global_transform_with_canvas().origin
		if panel.get_rect().grow(16).has_point(p):
			objetivo = 0.25
	panel.modulate.a = move_toward(panel.modulate.a, objetivo, 0.08)

var _aviso: Label
var _aviso_tween: Tween

func avisar(mensaje: String) -> void:
	if _aviso == null:
		_aviso = Label.new()
		_aviso.position = Vector2(190, 18)
		_aviso.size.x = 260
		_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_aviso.add_theme_constant_override("outline_size", 5)
		add_child(_aviso)
	if _aviso_tween:
		_aviso_tween.kill()
	_aviso.text = mensaje
	_aviso.modulate.a = 1
	_aviso_tween = create_tween()
	_aviso_tween.tween_interval(1.1)
	_aviso_tween.tween_property(_aviso, "modulate:a", 0.0, 0.45)
