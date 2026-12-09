extends Node
## EstadoJugador: vive siempre (autoload), aunque cambies de escena.
## Aquí están Vida, Alma, Sospecha, herramientas y decisiones del jugador.

signal cambio  ## Se emite cada vez que cambia algo (la HUD se actualiza sola).

const VIDA_MAX := 100
const ALMA_MAX := 100
const SOSPECHA_MAX := 100
const VIDA_AL_REVIVIR := 50
const ALMA_POR_REVIVIR := 25

var vida := VIDA_MAX:
	set(v):
		vida = clampi(v, 0, VIDA_MAX)
		cambio.emit()
var alma := ALMA_MAX:
	set(v):
		alma = clampi(v, 0, ALMA_MAX)
		cambio.emit()
var sospecha := 0:
	set(v):
		sospecha = clampi(v, 0, SOSPECHA_MAX)
		cambio.emit()

var tiene_herramientas := false:
	set(valor):
		tiene_herramientas = valor
		cambio.emit()
var aceite := 6:
	set(v):
		aceite = maxi(v, 0)
		cambio.emit()
var agua_bendita := 2:
	set(v):
		agua_bendita = maxi(v, 0)
		cambio.emit()
var rosario := 1:
	set(v):
		rosario = maxi(v, 0)
		cambio.emit()

var clausulas: Array[String] = []  ## Argumentos del contrato para la pelea final
var flags := {}                    ## Decisiones: "obrero_ayudado", "pacto_firmado", etc.
var enemigos_derrotados: Array[String] = []
var altares_usados: Array[String] = []
var checkpoint := {"escena": "", "pos": Vector2.ZERO}  ## Donde revives (lo marcan los altares)
var paginas := 0  ## Páginas del contrato encontradas en las criptas (0..3)
var tiempo_inicio := 0  ## Para medir la duración de la partida


func reiniciar() -> void:
	vida = VIDA_MAX
	alma = ALMA_MAX
	sospecha = 0
	tiene_herramientas = false
	aceite = 6
	agua_bendita = 2
	rosario = 1
	clausulas.clear()
	flags.clear()
	enemigos_derrotados.clear()
	altares_usados.clear()
	checkpoint = {"escena": "", "pos": Vector2.ZERO}
	paginas = 0
	tiempo_inicio = Time.get_ticks_msec()
	cambio.emit()


func agregar_clausula(c: String) -> void:
	if c not in clausulas:
		clausulas.append(c)
	cambio.emit()


func flag(nombre: String) -> bool:
	return flags.get(nombre, false)


func poner_flag(nombre: String, valor := true) -> void:
	flags[nombre] = valor
	cambio.emit()


## Aplica daño. Devuelve:
##  "ok"      -> recibió el golpe y sigue vivo
##  "rosario" -> el golpe era mortal y el rosario lo salvó (queda con 1)
##  "revive"  -> Vida llegó a 0: el diablo lo revive (quien llama decide qué hacer)
func danar(cantidad: int) -> String:
	if cantidad >= vida and rosario > 0 and tiene_herramientas:
		rosario -= 1
		vida = 1
		return "rosario"
	vida -= cantidad
	if vida <= 0:
		return "revive"
	return "ok"


## El diablo te revive: no hay game over, pero cobra Alma.
func revivir() -> void:
	alma -= ALMA_POR_REVIVIR
	vida = VIDA_AL_REVIVIR


## "" si no hay final; si no, el tipo de condenación.
func final_pendiente() -> String:
	if alma <= 0:
		return "condenacion_alma"
	if sospecha >= SOSPECHA_MAX:
		return "condenacion_sospecha"
	return ""


## Umbral de alma baja (para alucinaciones y enemigos más rápidos).
func nivel_alma() -> int:
	if alma >= 60:
		return 0
	if alma >= 30:
		return 1
	return 2

func aceptar_clausula(clausula: String, esperada: String) -> bool:
	if clausula not in clausulas:
		return false
	var correcta := clausula == esperada
	sospecha += -10 if correcta else 10
	return correcta


func usar_altar(clave: String, pos: Vector2) -> bool:
	checkpoint = {"escena": Juego.escena_actual, "pos": pos}
	if clave in altares_usados or vida == VIDA_MAX:
		return false
	altares_usados.append(clave)
	vida += 15
	return true


func objetivo_actual() -> String:
	if Juego.escena_actual == Datos.NIVEL_1:
		if not flag("carta"):
			return "Lee la carta del fraile."
		if not flag("planos_resueltos"):
			return "Ordena los planos en la mesa."
		if not flag("pacto_firmado"):
			return "Firma el pacto."
		return "Baja a la cantera." if tiene_herramientas else "Recoge las tres herramientas."
	if Juego.escena_actual == Datos.NIVEL_2:
		return "Sube a las criptas." if flag("piedra_marcada") else "Roba la piedra marcada."
	if Juego.escena_actual == Datos.NIVEL_3:
		return "Esconde la piedra detrás de una calavera."
	if Juego.escena_actual == Datos.NIVEL_4:
		return "Resiste hasta el amanecer." if flag("llegar_amanecer") else "Saca la piedra falsa."
	return ""
