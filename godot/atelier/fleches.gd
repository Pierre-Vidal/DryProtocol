@tool
extends Node3D
## Les poignées de la pièce choisie : trois flèches à tirer (0 côté, 1 avant/arrière, 2 hauteur) et trois arcs à cliquer (3, 4, 5 : un quart de tour).
## Toujours de la même taille à l'écran, et toujours devant.

const COULEURS := [Color("ff5a4a"), Color("7ddc4a"), Color("4aa8ff")]
const NOMS := ["Côté", "Avant/arrière", "Hauteur"]
const DIR := [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)]          # axes des pièces, vus par Godot
const RAYON := 0.62

var survol := -1
var _mats: Array[StandardMaterial3D] = []
var _noeuds: Array[MeshInstance3D] = []


func _init() -> void:
	visible = false
	for k in 6:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.no_depth_test = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.render_priority = 20 if k < 3 else 19
		m.disable_fog = true
		_mats.append(m)
		var n := MeshInstance3D.new()
		n.mesh = _fleche(DIR[k]) if k < 3 else _arc(k - 3)
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		_noeuds.append(n)
	allume(-1)


## Tige et pointe d'une seule pièce.
static func _fleche(d: Vector3) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := d.cross(Vector3(0.3, 0.5, 0.8)).normalized()
	var v := d.cross(u)
	var profil := [[0.16, 0.0], [0.16, 0.016], [0.84, 0.016], [0.84, 0.062], [1.08, 0.0]]
	for i in 14:
		var a := (u * cos(TAU * i / 14) + v * sin(TAU * i / 14))
		var b := (u * cos(TAU * (i + 1) / 14) + v * sin(TAU * (i + 1) / 14))
		for j in profil.size() - 1:
			var p: Array = profil[j]
			var q: Array = profil[j + 1]
			for x: Vector3 in [d * p[0] + a * p[1], d * q[0] + a * q[1], d * q[0] + b * q[1], d * p[0] + a * p[1], d * q[0] + b * q[1], d * p[0] + b * p[1]]:
				s.add_vertex(x)
	return s.commit()


static func _arc(k: int) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := _points(k)
	for i in p.size() - 1:
		var a := p[i] * 0.965
		var b := p[i] * 1.035
		var c := p[i + 1] * 0.965
		var d := p[i + 1] * 1.035
		for x: Vector3 in [a, b, c, b, d, c]:
			s.add_vertex(x)
	return s.commit()


static func _points(k: int) -> PackedVector3Array:
	var u: Vector3 = DIR[(k + 1) % 3]
	var v: Vector3 = DIR[(k + 2) % 3]
	var r := PackedVector3Array()
	for i in 13:
		var a := lerpf(0.22, PI / 2 - 0.22, i / 12.0)
		r.append((u * cos(a) + v * sin(a)) * RAYON)
	return r


func allume(k: int) -> void:
	survol = k
	for i in 6:
		var c: Color = COULEURS[i % 3]
		if i == k:
			c = Color("ffe45a")
		elif i >= 3:
			c.a = 0.75
		_mats[i].albedo_color = c


## À rappeler dès que la vue bouge.
func regle(cam: Camera3D, dist: float) -> void:
	var loin := dist if cam.projection == Camera3D.PROJECTION_ORTHOGONAL else maxf((position - cam.position).dot(-cam.basis.z), 5)
	scale = Vector3.ONE * loin * 0.105
	for k in 3:                                            # une flèche vue de bout, ou un arc vu par la tranche, ne se tire pas
		var face := absf(DIR[k].dot((position - cam.position).normalized() if cam.projection == Camera3D.PROJECTION_PERSPECTIVE else -cam.basis.z))
		_noeuds[k].visible = face < 0.97
		_noeuds[k + 3].visible = face > 0.12


## La poignée sous la souris, ou -1. ecran : point 3D -> point de la vue.
func sous(p: Vector2, ecran: Callable) -> int:
	if not visible:
		return -1
	var mieux := 9.0
	var r := -1
	for k in 6:
		if not _noeuds[k].visible:
			continue
		var l := PackedVector3Array([DIR[k] * 0.26, DIR[k] * 1.08]) if k < 3 else _points(k - 3)
		for i in l.size() - 1:
			var a: Vector2 = ecran.call(position + l[i] * scale.x)
			var b: Vector2 = ecran.call(position + l[i + 1] * scale.x)
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) + (2.0 if k >= 3 else 0.0)
			if d < mieux:
				mieux = d
				r = k
	return r


## Où en est la souris (rayon o, d) le long de l'axe k qui passe par centre, en voxels.
static func avance(k: int, centre: Vector3, o: Vector3, d: Vector3) -> float:
	var u: Vector3 = DIR[k]
	var w := centre - o
	var b := u.dot(d)
	return (b * d.dot(w) - u.dot(w)) / maxf(1 - b * b, 0.0001)
