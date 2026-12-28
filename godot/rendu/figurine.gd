class_name Figurine
extends Node3D
## Un véhicule à l'écran : sa caisse, sa tourelle, ses lames.

const VOX := 0.1
static var _cache := {}

var corps := MeshInstance3D.new()
var tour: MeshInstance3D
var lames: Array[MeshInstance3D] = []
var cle := ""
var vu := 0


static func modele(id: String) -> Mesh:
	if not _cache.has(id):
		_cache[id] = null
		for d in ["camion", "wagons", "tourelles", "ennemis", "boss", "decor", "objets", "icones", "zombies", "aventure"]:
			var f := "res://modeles/%s/%s.vox" % [d, id]
			if ResourceLoader.exists(f):
				_cache[id] = load(f)
				break
		if _cache[id] == null:
			push_error("Modèle introuvable : " + id)
	return _cache[id]


## Les modèles changent d'allure aux niveaux 3 et 5.
static func etage(lv: int) -> String:
	return "1" if lv < 3 else "3" if lv < 5 else "5"


static func m3(p: Vector2, z := 0.0) -> Vector3:
	return Vector3(p.x * VOX, z * VOX, p.y * VOX)


static func cap3(a: float) -> Basis:
	return Basis(Vector3.UP, -a - PI / 2.0)


func _init() -> void:
	add_child(corps)


func habille(c: String, id: String, tourelle := "", avant := 0.0, haut := 0.0, a_lames := false) -> void:
	if cle == c:
		return
	cle = c
	corps.mesh = modele(id)
	if tourelle != "":
		if tour == null:
			tour = MeshInstance3D.new()
			add_child(tour)
		tour.mesh = modele(tourelle)
		tour.position = Vector3(0, haut, -avant) * VOX
	if a_lames and lames.is_empty():
		for i in 2:
			var l := MeshInstance3D.new()
			l.mesh = modele("lame")
			add_child(l)
			lames.append(l)


func place(p: Vector2, z: float, a: float, ta: float) -> void:
	position = m3(p, z)
	rotation.y = -a - PI / 2.0
	if tour:
		tour.rotation.y = -(ta - a)


func etat(teinte: Color, eclat: float, lueur := 1.0) -> void:
	corps.set_instance_shader_parameter("teinte", teinte)
	corps.set_instance_shader_parameter("eclat", eclat)
	corps.set_instance_shader_parameter("lueur", lueur)
	if tour:
		tour.set_instance_shader_parameter("teinte", teinte)
		tour.set_instance_shader_parameter("eclat", eclat)
		tour.set_instance_shader_parameter("lueur", lueur)
