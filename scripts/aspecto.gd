class_name Aspecto
extends RefCounted

const CARPETA := "res://resources/reemplazos/"

static func textura(id: String, respaldo: Texture2D = null) -> Texture2D:
	var ruta := CARPETA + id + ".png"
	return load(ruta) as Texture2D if ResourceLoader.exists(ruta, "Texture2D") else respaldo


static func sprite(id: String, respaldo: Texture2D = null) -> Sprite2D:
	var nodo := Sprite2D.new()
	nodo.texture = textura(id, respaldo)
	return nodo
