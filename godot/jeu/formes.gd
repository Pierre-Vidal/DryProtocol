@tool
class_name Formes
extends RefCounted
## Ce qui arrête le camion autour de chaque modèle posé dans le hub.
## Les places sont dans le repère du modèle, tourné vers nous : x vers la droite, y vers le bas de l'écran.

## Un seul rond au milieu : [rayon, dureté]. 0 : s'écrase, 1 : se casse, 2 : solide.
const RONDS := {"baril": [11, 0], "cactus": [0, 0], "arbre": [0, 0], "os": [0, 0], "panneau": [0, 0], "fanion": [0, 0], "tole": [0, 0], "manche_a_air": [8, 2], "epave": [22, 1], "moto": [10, 1],
	"tente": [24, 2], "maisona": [46, 2], "maisonb": [46, 2], "cuve": [38, 2], "derrick": [30, 2], "mirador": [26, 2], "chateau_d_eau": [20, 2], "chapiteau": [46, 2], "feu_de_camp": [14, 2], "etendard": [6, 2], "antenne": [18, 2], "relais": [14, 2], "borne": [12, 2]}
## Plusieurs ronds solides : [x, y, rayon].
const MURS := {
	"givree": [[-34, -8, 56], [34, -8, 56], [-52, 34, 24], [52, 34, 24]],
	"ruche": [[-32, -6, 48], [32, -6, 48], [0, 40, 30]],
	"piscine": [[-32, -40, 42], [32, -40, 42], [-32, 36, 42], [32, 36, 42], [-72, 30, 18], [72, 30, 18]],
	"tour_volt": [[0, 0, 44], [-40, 32, 16], [40, 32, 16], [-40, -32, 16], [40, -32, 16]],
	"bombardier": [[0, 0, 40], [0, 60, 24], [-80, -10, 30], [80, -10, 30]],
}
static var _calcules := {}


## Les ronds d'un modèle : [[x, y, rayon]]. Vide : un seul rond (voir RONDS).
static func murs(id: String) -> Array:
	if MURS.has(id): return MURS[id]
	if RONDS.has(id) or id.begins_with("roc"): return []
	if not _calcules.has(id): _calcules[id] = _remplit(id)
	return _calcules[id]


static func rond(id: String) -> Array:
	if id.begins_with("roc") and id.substr(3).is_valid_int(): return [[22, 35, 55][id.substr(3).to_int() % 3], 2]
	return RONDS.get(id, [0, 2])


## Un modèle inconnu : on remplit son rectangle de ronds.
static func _remplit(id: String) -> Array:
	var m := Figurine.modele(id)
	if m == null: return []
	var b := m.get_aabb()
	var c := -Vector2(b.get_center().x, b.get_center().z) / Figurine.VOX      # tourné vers nous
	var t := Vector2(b.size.x, b.size.z) / Figurine.VOX
	if b.size.y / Figurine.VOX < 9.0: return []
	var r := clampf(minf(t.x, t.y) / 2.0, 4.0, 45.0)
	var nx := maxi(1, ceili((t.x - 2.0 * r) / (1.2 * r)) + 1)
	var ny := maxi(1, ceili((t.y - 2.0 * r) / (1.2 * r)) + 1)
	var l := []
	for i in nx:
		for j in ny:
			var x := 0.0 if nx == 1 else lerpf(-t.x / 2.0 + r, t.x / 2.0 - r, i / float(nx - 1))
			var y := 0.0 if ny == 1 else lerpf(-t.y / 2.0 + r, t.y / 2.0 - r, j / float(ny - 1))
			l.append([c.x + x, c.y + y, r])
	return l
