@tool
class_name Figurine
extends Node3D
## Un véhicule à l'écran : sa caisse, sa tourelle, ses lames.

const VOX := 0.1
static var _cache := {}
static var relief := PackedFloat32Array()      # hauteurs du sol autour de la caméra, remplies par Sol

var corps := MeshInstance3D.new()
var tour: MeshInstance3D
var lames: Array[MeshInstance3D] = []
var cle := ""
var vu := 0
var pente := Vector2.ZERO
var _etat := []                # ce qui a déjà été donné à la carte graphique
var _sang := Vector4.ZERO


static func modele(id: String) -> Mesh:
	if not _cache.has(id):
		_cache[id] = null
		if id.contains("/"): _cache[id] = load("res://modeles/%s.vox" % id) if ResourceLoader.exists("res://modeles/%s.vox" % id) else null      # un de « mes modèles »
		for d in ["camion", "wagons", "tourelles", "ennemis", "boss", "decor", "objets", "icones", "zombies", "aventure", "lieux", "gens", "vie"]:
			var f := "res://modeles/%s/%s.vox" % [d, id]
			if _cache[id] == null and ResourceLoader.exists(f):
				_cache[id] = load(f)
				break
		if _cache[id] == null and not id.contains("/"):
			push_error("Modèle introuvable : " + id)
	return _cache[id]


## Les modèles changent d'allure aux niveaux 3 et 5.
static func etage(lv: int) -> String:
	return "1" if lv < 3 else "3" if lv < 5 else "5"


## Hauteur du sol sous ce point, adoucie entre les marches.
static func sol(p: Vector2) -> float:
	if relief.is_empty(): return 0.0
	var x := p.x / Terrain.BLOC - 0.5
	var y := p.y / Terrain.BLOC - 0.5
	var i := floori(x)
	var j := floori(y)
	var a := i & 255
	var b := (i + 1) & 255
	var u := (j & 255) << 8
	var v := ((j + 1) & 255) << 8
	x -= i
	return lerpf(lerpf(relief[a | u], relief[b | u], x), lerpf(relief[a | v], relief[b | v], x), y - j)


## Point de la partie -> 3D. z : hauteur au-dessus du sol.
static func m3(p: Vector2, z := 0.0) -> Vector3:
	return Vector3(p.x * VOX, (z + sol(p)) * VOX, p.y * VOX)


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
	# l'engin se penche avec la pente
	var d := Vector2(cos(a), sin(a))
	var c := Vector2(-d.y, d.x)
	var av := sol(p + d * 22.0)
	var ar := sol(p - d * 22.0)
	var g := sol(p - c * 13.0)
	var r := sol(p + c * 13.0)
	pente = pente.lerp(Vector2(atan2(av - ar, 44.0), atan2(r - g, 26.0)), 0.25)
	position = Vector3(p.x * VOX, (z + (av + ar + g + r) * 0.25) * VOX, p.y * VOX)
	rotation = Vector3(pente.x, -a - PI / 2.0, pente.y)
	if tour:
		tour.rotation.y = -(ta - a)


## Les projections de sang sur la tôle : devant, derrière, gauche, droite.
func rougit(s: Vector4) -> void:
	if s.distance_squared_to(_sang) < 0.0004: return
	_sang = s
	corps.set_instance_shader_parameter("sang", s)
	if tour: tour.set_instance_shader_parameter("sang", s * 0.8)


func etat(teinte: Color, eclat: float, lueur := 1.0) -> void:
	var q := [teinte, eclat, lueur, tour]
	if q == _etat: return
	_etat = q
	corps.set_instance_shader_parameter("teinte", teinte)
	corps.set_instance_shader_parameter("eclat", eclat)
	corps.set_instance_shader_parameter("lueur", lueur)
	if tour:
		tour.set_instance_shader_parameter("teinte", teinte)
		tour.set_instance_shader_parameter("eclat", eclat)
		tour.set_instance_shader_parameter("lueur", lueur)
