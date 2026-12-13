extends Node
## Música y efectos. TODO es original y sin derechos de autor de terceros:
##  - La música (sonidos/musica/*.ogg) la compone y sintetiza herramientas/generar_musica.py
##    (quena, rondador, charango, bombo legüero; escalas andinas pentatónicas).
##  - Los efectos se generan aquí mismo por código.
## ARCHIVOS: si existe un archivo para un nombre, se usa ese en lugar del generado.
##   Sonido.tocar("golpe")        efectos
##   Sonido.ambiente("criptas")   fondo en bucle ("" para silencio)

const MEZCLA := 16000
const ARCHIVOS := {
	"amb_intro": "res://sonidos/musica/intro.ogg",
	"amb_taller": "res://sonidos/musica/taller.ogg",
	"amb_cueva": "res://sonidos/musica/cueva.ogg",
	"amb_criptas": "res://sonidos/musica/criptas.ogg",
	"amb_atrio": "res://sonidos/musica/atrio.ogg",
	"amb_batalla": "res://sonidos/musica/batalla.ogg",
	"amb_lucifer": "res://sonidos/musica/lucifer.ogg",
	"amb_amanecer": "res://sonidos/musica/amanecer.ogg",
	# Capas pesadas: la MISMA pista con bajo sucio, latido, voces graves y churo.
	# Suenan en sincronía y su volumen sube cuando el diablo está cerca (ver pedir_tension).
	"amb_taller_pesada": "res://sonidos/musica/taller_pesada.ogg",
	"amb_cueva_pesada": "res://sonidos/musica/cueva_pesada.ogg",
	"amb_criptas_pesada": "res://sonidos/musica/criptas_pesada.ogg",
	"amb_atrio_pesada": "res://sonidos/musica/atrio_pesada.ogg",
	"amb_lucifer_pesada": "res://sonidos/musica/lucifer_pesada.ogg",
}

var _cache := {}
var _sfx: Array[AudioStreamPlayer] = []
var _amb := AudioStreamPlayer.new()
var _amb_actual := ""
var _capa := AudioStreamPlayer.new()
var tension := 0.0            ## 0 = pista normal · 1 = versión pesada al máximo
var _pedida := 0.0
var tension_base := 0.0       ## mínimo del nivel (p. ej. el laberinto de las criptas)
var diablo_hablando := false
var volumen := 40.0:  ## La perilla ajusta una ganancia lineal del 0 al 100.
	set(valor):
		volumen = clampf(valor, 0.0, 100.0)
		aplicar_volumen()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_amb)
	_amb.volume_db = -5
	add_child(_capa)
	_capa.volume_db = -80
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx.append(p)
	aplicar_volumen()
	# Sintetiza ya los sonidos de combate más usados (evita un tirón la primera vez)
	(func(): _stream("oracion"); _stream("rodar")).call_deferred()


func aplicar_volumen() -> void:
	if volumen > 0.0:
		AudioServer.set_bus_volume_linear(0, volumen / 100.0)
	AudioServer.set_bus_mute(0, volumen == 0.0)


func tocar(nombre: String, tono := 1.0) -> void:
	var s := _stream(nombre)
	if s == null:
		return
	for p in _sfx:
		if not p.playing:
			p.stream = s
			p.pitch_scale = tono
			p.play()
			return
	_sfx[0].stream = s
	_sfx[0].play()


func ambiente(nombre: String) -> void:
	if nombre == _amb_actual:
		return
	_amb_actual = nombre
	tension_base = 0.0
	_capa.stop()
	if nombre == "":
		_amb.stop()
		return
	_amb.stream = _stream("amb_" + nombre)
	_amb.play()
	if ARCHIVOS.has("amb_%s_pesada" % nombre):
		_capa.stream = _stream("amb_%s_pesada" % nombre)
		_capa.volume_db = -80
		_capa.play()


## Cualquier cosa diabólica llama esto cada cuadro con qué tan cerca está (0..1).
func pedir_tension(valor: float) -> void:
	_pedida = maxf(_pedida, valor)


func _process(delta: float) -> void:
	var objetivo := maxf(_pedida, tension_base)
	if diablo_hablando:
		objetivo = maxf(objetivo, 0.85)
	_pedida = 0.0
	# sube rápido (susto) y baja lento (alivio)
	var vel := 2.5 if objetivo > tension else 0.45
	tension = move_toward(tension, objetivo, vel * delta)
	if _capa.playing:
		_capa.volume_db = linear_to_db(maxf(tension, 0.0001)) - 3.0
		# la pista normal se aleja un poco cuando entra la pesada
		_amb.volume_db = -5.0 - tension * 4.0
		if _amb.playing and absf(_capa.get_playback_position() - _amb.get_playback_position()) > 0.08:
			_capa.seek(_amb.get_playback_position())


func pausar(pausa: bool) -> void:
	if _amb.playing:
		_amb.stream_paused = pausa
	if _capa.playing:
		_capa.stream_paused = pausa
	for efecto in _sfx:
		if efecto.playing:
			efecto.stream_paused = pausa


# ---------------- Síntesis ----------------

func _stream(nombre: String) -> AudioStream:
	if _cache.has(nombre):
		return _cache[nombre]
	var s: AudioStream = null
	if ARCHIVOS.has(nombre) and ResourceLoader.exists(ARCHIVOS[nombre]):
		s = load(ARCHIVOS[nombre])
		if nombre.begins_with("amb_") and "loop" in s:
			s.loop = true
	else:
		s = _generar(nombre)
	_cache[nombre] = s
	return s


func _generar(nombre: String) -> AudioStreamWAV:
	var d := PackedFloat32Array()
	var bucle := false
	match nombre:
		"texto":
			d = _tono(880.0, 0.025, 0.12, "cuadrada")
		"seleccion":
			d = _tono(660.0, 0.04, 0.15, "cuadrada")
		"golpe":
			d = _ruido(0.18, 0.6, 0.15)
			_mezclar(d, _tono(90.0, 0.18, 0.6, "seno", 6.0))
		"dano":
			d = _tono(70.0, 0.3, 0.8, "seno", 5.0)
			_mezclar(d, _ruido(0.25, 0.4, 0.3))
		"campana":
			d = _campana(196.0, 3.0)
		"altar":
			d = _tono(523.0, 0.5, 0.25, "seno", 3.0)
			_mezclar(d, _desfasar(_tono(659.0, 0.5, 0.2, "seno", 3.0), 0.1))
			_mezclar(d, _desfasar(_tono(784.0, 0.6, 0.2, "seno", 3.0), 0.2))
		"descubierto":
			d = _tono(110.0, 0.7, 0.5, "sierra", 2.0)
			_mezclar(d, _tono(116.5, 0.7, 0.5, "sierra", 2.0))
		"susurro":
			d = _ruido(1.2, 0.35, 0.05, true)
		"oracion":
			d = _oracion_susurrada(0.8)
		"rodar":
			d = _whoosh(0.3)
		"victoria":
			d = _tono(392.0, 0.25, 0.3, "cuadrada", 4.0)
			_mezclar(d, _desfasar(_tono(523.0, 0.25, 0.3, "cuadrada", 4.0), 0.15))
			_mezclar(d, _desfasar(_tono(659.0, 0.5, 0.3, "cuadrada", 3.0), 0.3))
		"trueno":
			d = _ruido(1.5, 0.8, 0.02)
			_mezclar(d, _tono(45.0, 1.5, 0.6, "seno", 1.5))
		"encendido":
			d = _tono(15000.0 / 4.0, 0.25, 0.1, "seno", 8.0)
			_mezclar(d, _ruido(0.4, 0.25, 0.5))
		"piedra":
			d = _ruido(0.5, 0.9, 0.05)
			_mezclar(d, _tono(55.0, 0.5, 0.9, "seno", 3.0))
		"pagina":
			d = _ruido(0.2, 0.3, 0.8)
		"amb_cueva":
			bucle = true
			d = _dron(55.0, 4.0, 0.25)
			for i in 3:
				_mezclar(d, _desfasar(_tono(1200.0 + i * 300, 0.08, 0.08, "seno", 30.0), 0.7 + i * 1.1))
		"amb_taller":
			bucle = true
			d = _ruido(4.0, 0.06, 0.6, false, true)
			_mezclar(d, _dron(82.0, 4.0, 0.08))
		"amb_lluvia":
			bucle = true
			d = _ruido(4.0, 0.3, 0.9, false, true)
		"amb_criptas":
			bucle = true
			d = _dron(41.0, 4.0, 0.3)
			_mezclar(d, _ruido(4.0, 0.08, 0.02, true, true))
		"amb_atrio":
			bucle = true
			d = _ruido(4.0, 0.15, 0.03, true, true)
			_mezclar(d, _dron(73.0, 4.0, 0.12))
		"amb_batalla":
			bucle = true
			d = _pulso(65.0, 4.0, 2.0, 0.45)
		"amb_lucifer":
			bucle = true
			d = _pulso(49.0, 4.0, 3.0, 0.55)
			_mezclar(d, _dron(98.0, 4.0, 0.15))
		_:
			return null
	return _a_wav(d, bucle)


func _a_wav(d: PackedFloat32Array, bucle: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(d.size() * 2)
	for i in d.size():
		bytes.encode_s16(i * 2, int(clampf(d[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = MEZCLA
	w.stereo = false
	w.data = bytes
	if bucle:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = d.size()
	return w


func _tono(f: float, dur: float, vol: float, forma := "seno", caida := 0.0) -> PackedFloat32Array:
	var n := int(dur * MEZCLA)
	var d := PackedFloat32Array()
	d.resize(n)
	for i in n:
		var t := float(i) / MEZCLA
		var fase := fmod(t * f, 1.0)
		var v := 0.0
		match forma:
			"seno": v = sin(TAU * fase)
			"cuadrada": v = 1.0 if fase < 0.5 else -1.0
			"sierra": v = fase * 2.0 - 1.0
		var env := exp(-caida * t) if caida > 0.0 else 1.0
		env *= minf(1.0, (n - i) / (MEZCLA * 0.01))  # sin clics al final
		d[i] = v * vol * env
	return d


func _ruido(dur: float, vol: float, suavizado: float, oleaje := false, bucle := false) -> PackedFloat32Array:
	var n := int(dur * MEZCLA)
	var d := PackedFloat32Array()
	d.resize(n)
	var prev := 0.0
	for i in n:
		var t := float(i) / MEZCLA
		prev = lerpf(prev, randf_range(-1, 1), suavizado)
		var env := 1.0
		if oleaje:
			env = 0.5 + 0.5 * sin(TAU * t / dur * (2.0 if bucle else 1.0) - PI / 2.0)
		elif not bucle:
			env = exp(-3.0 * t / dur)
		d[i] = prev * vol * env * (3.0 if suavizado < 0.1 else 1.0)
	return d


func _dron(f: float, dur: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * MEZCLA)
	var d := PackedFloat32Array()
	d.resize(n)
	for i in n:
		var t := float(i) / MEZCLA
		var lfo := 0.75 + 0.25 * sin(TAU * t / dur)
		d[i] = (sin(TAU * f * t) + 0.5 * sin(TAU * f * 1.5 * t) + 0.3 * sin(TAU * f * 2.01 * t)) * vol * 0.5 * lfo
	return d


func _pulso(f: float, dur: float, golpes_por_seg: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * MEZCLA)
	var d := PackedFloat32Array()
	d.resize(n)
	var periodo := 1.0 / golpes_por_seg
	for i in n:
		var t := float(i) / MEZCLA
		var tl := fmod(t, periodo)
		d[i] = sin(TAU * f * t) * exp(-8.0 * tl) * vol + sin(TAU * f * 0.5 * t) * 0.08
	return d


func _campana(f: float, dur: float) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	var parciales := [[1.0, 0.5], [2.0, 0.3], [2.4, 0.25], [3.0, 0.15], [4.2, 0.1]]
	for p in parciales:
		var c := _tono(f * p[0], dur, p[1], "seno", 1.2 + p[0] * 0.5)
		if d.is_empty():
			d = c
		else:
			_mezclar(d, c)
	return d


# ---------------- Síntesis: oración susurrada y "whoosh" ----------------

## Coeficientes de un filtro pasa-banda (biquad RBJ, ganancia 0 dB en el pico).
func _coef_banda(f: float, q: float) -> Array:
	var w0 := TAU * clampf(f, 40.0, MEZCLA * 0.45) / MEZCLA
	var alfa := sin(w0) / (2.0 * q)
	var a0 := 1.0 + alfa
	return [alfa / a0, -alfa / a0, -2.0 * cos(w0) / a0, (1.0 - alfa) / a0]  # b0, b2, a1, a2


## Varias voces que rezan en susurros: ruido filtrado por las formantes de las vocales
## (a, e, i, o, u), cortado en sílabas, con alguna "s" sibilante. Suena a rezo en voz baja.
func _oracion_susurrada(dur: float) -> PackedFloat32Array:
	const VOCALES := [[700.0, 1150.0], [450.0, 1900.0], [300.0, 2250.0], [480.0, 860.0], [330.0, 780.0]]
	var n := int(dur * MEZCLA)
	var total := PackedFloat32Array()
	total.resize(n)
	for voz in 3:
		var t := voz * 0.045 + randf() * 0.02
		var desplazar := 1.0 + voz * 0.07  # cada voz un poco más aguda
		while t < dur - 0.08:
			var largo := randf_range(0.07, 0.13)
			var inicio := int(t * MEZCLA)
			# sibilante "s" antes de algunas sílabas
			if randf() < 0.35:
				var cs := _coef_banda(4200.0, 1.5)
				var x1 := 0.0; var x2 := 0.0; var y1 := 0.0; var y2 := 0.0
				var ns := int(0.035 * MEZCLA)
				for i in ns:
					if inicio + i >= n: break
					var x := randf_range(-1, 1)
					var y: float = cs[0] * x + cs[1] * x2 - cs[2] * y1 - cs[3] * y2
					x2 = x1; x1 = x; y2 = y1; y1 = y
					total[inicio + i] += y * 0.35 * sin(PI * i / ns)
				inicio += int(ns * 0.7)
			var v: Array = VOCALES.pick_random()
			var c1 := _coef_banda(v[0] * desplazar, 5.0)
			var c2 := _coef_banda(v[1] * desplazar, 8.0)
			var a1 := [0.0, 0.0, 0.0, 0.0]
			var a2 := [0.0, 0.0, 0.0, 0.0]
			var ns2 := int(largo * MEZCLA)
			for i in ns2:
				if inicio + i >= n: break
				var x := randf_range(-1, 1)
				var y1v: float = c1[0] * x + c1[1] * a1[1] - c1[2] * a1[2] - c1[3] * a1[3]
				a1[1] = a1[0]; a1[0] = x; a1[3] = a1[2]; a1[2] = y1v
				var y2v: float = c2[0] * x + c2[1] * a2[1] - c2[2] * a2[2] - c2[3] * a2[3]
				a2[1] = a2[0]; a2[0] = x; a2[3] = a2[2]; a2[2] = y2v
				var tt := float(i) / ns2
				var env := minf(tt / 0.15, 1.0) * minf((1.0 - tt) / 0.35, 1.0)
				total[inicio + i] += (y1v + y2v * 0.6) * env * 0.9
			t += largo + randf_range(0.012, 0.04)
	# fundido general y volumen
	var pico := 0.0
	for i in n:
		pico = maxf(pico, absf(total[i]))
	for i in n:
		var tt := float(i) / n
		total[i] = total[i] / maxf(pico, 0.001) * 0.5 * minf(tt / 0.06, 1.0) * minf((1.0 - tt) / 0.25, 1.0)
	return total


## "Whoooosh": ruido de aire cuyo filtro sube y baja rápido, como algo que pasa volando.
func _whoosh(dur: float) -> PackedFloat32Array:
	var n := int(dur * MEZCLA)
	var d := PackedFloat32Array()
	d.resize(n)
	var x1 := 0.0; var x2 := 0.0; var y1 := 0.0; var y2 := 0.0
	var grave := 0.0
	for i in n:
		var tt := float(i) / n
		var f := 350.0 + 2600.0 * sin(PI * pow(tt, 0.7))   # barrido: sube y vuelve a bajar
		var c := _coef_banda(f, 1.3)
		var x := randf_range(-1, 1)
		var y: float = c[0] * x + c[1] * x2 - c[2] * y1 - c[3] * y2
		x2 = x1; x1 = x; y2 = y1; y1 = y
		grave = lerpf(grave, x, 0.04)                    # cuerpo de aire grave
		var env := pow(sin(PI * minf(tt * 1.15, 1.0)), 1.6)
		d[i] = (y * 1.1 + grave * 1.4) * env * 0.6
	return d


func _mezclar(a: PackedFloat32Array, b: PackedFloat32Array) -> void:
	if b.size() > a.size():
		var viejo := a.size()
		a.resize(b.size())
		for i in range(viejo, a.size()):
			a[i] = 0.0
	for i in b.size():
		a[i] += b[i]


func _desfasar(d: PackedFloat32Array, seg: float) -> PackedFloat32Array:
	var n := int(seg * MEZCLA)
	var r := PackedFloat32Array()
	r.resize(n + d.size())
	for i in d.size():
		r[n + i] = d[i]
	return r
