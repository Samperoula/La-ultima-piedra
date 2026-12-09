class_name PerfilEnemigo
extends Resource

@export var id: String
@export var textura: Texture2D
@export var textura_aviso: Texture2D
@export var textura_golpe: Texture2D
@export var textura_aturdido: Texture2D
@export var voluntad := 40
@export var deteccion := 65.0
@export var distancia_ataque := 23.0
@export var recuperacion := 0.65
@export var resistente := false
@export var ataques: Array[AtaqueMapa]
