extends Node
## Datos fijos del juego: escenas, cláusulas y colores.
## Para balancear el juego, casi todo se ajusta aquí sin tocar la lógica.

# Rutas de escenas (cambiar aquí si se mueven archivos)
const ESCENA_INTRO := "res://escenas/intro.tscn"
const ESCENA_FINAL := "res://escenas/final.tscn"
const NIVEL_1 := "res://escenas/niveles/nivel1_taller.tscn"
const NIVEL_2 := "res://escenas/niveles/nivel2_cantera.tscn"
const NIVEL_3 := "res://escenas/niveles/nivel3_criptas.tscn"
const NIVEL_4 := "res://escenas/niveles/nivel4_atrio.tscn"

# ---------------- Cláusulas del contrato ----------------
# Se usan en la pelea final con "Citar cláusula".
const CLAUSULA_TODA_PIEDRA := "TODA piedra debe estar en su lugar"
const CLAUSULA_PRIMER_RAYO := "…al primer rayo del sol"
const CLAUSULA_SI_Y_SOLO_SI := "Si y solo si se cumple todo"
const PISTA_OBRERO := "El de la capa negra le teme a su propia palabra"

# Frases de Lucifer y la cláusula que las desarma.
const FRASES_LUCIFER := [
	{"frase": "La obra está completa.", "clausula": CLAUSULA_TODA_PIEDRA},
	{"frase": "El plazo ya terminó. Es hora de pagar.", "clausula": CLAUSULA_PRIMER_RAYO},
	{"frase": "Firmaste. Tu alma ya es mía, falte lo que falte.", "clausula": CLAUSULA_SI_Y_SOLO_SI},
	{"frase": "Puedo cambiar el trato cuando se me antoje.", "clausula": PISTA_OBRERO},
	{"frase": "Una piedra más, una menos… nadie lo notará.", "clausula": CLAUSULA_TODA_PIEDRA},
	{"frase": "Mira el cielo. Ya amanece en mi infierno.", "clausula": CLAUSULA_PRIMER_RAYO},
]

# Color del retrato de cada personaje en los diálogos (placeholder hasta tener arte).
const PERSONAJES := {
	"Cantuña": Color(0.75, 0.55, 0.3),
	"Fraile": Color(0.45, 0.35, 0.25),
	"Hombre elegante": Color(0.15, 0.1, 0.12),
	"Diablo": Color(0.6, 0.05, 0.05),
	"Lucifer": Color(0.35, 0.0, 0.02),
	"Obrero": Color(0.5, 0.45, 0.4),
	"Alma en pena": Color(0.55, 0.7, 0.9),
	"Escribano": Color(0.3, 0.25, 0.35),
	"Capataz": Color(0.5, 0.06, 0.05),
	"": Color(0.2, 0.2, 0.25),
}
