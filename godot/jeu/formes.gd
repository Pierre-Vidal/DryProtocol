@tool
class_name Formes
extends RefCounted
## Ce qui arrête le camion autour de chaque modèle posé dans le hub.
## Les places sont dans le repère du modèle, tourné vers nous : x vers la droite, y vers le bas de l'écran.

## Un seul rond au milieu : [rayon, dureté]. 0 : s'écrase, 1 : se casse, 2 : solide.
const RONDS := {"baril": [11, 0], "cactus": [0, 0], "arbre": [0, 0], "os": [0, 0], "panneau": [0, 0], "fanion": [0, 0], "tole": [0, 0], "manche_a_air": [8, 2], "epave": [22, 1], "moto": [10, 1],
	"tente": [24, 2], "maisona": [46, 2], "maisonb": [46, 2], "cuve": [38, 2], "derrick": [30, 2], "mirador": [26, 2], "chateau_d_eau": [20, 2], "chapiteau": [46, 2], "feu_de_camp": [14, 2], "etendard": [6, 0], "antenne": [18, 2], "relais": [14, 2], "lampadaire": [5, 0], "moulin": [17, 2], "fleche_droite": [0, 0], "fleche_haut": [0, 0], "etal": [16, 2], "pneus": [16, 2], "borne": [12, 2]}
## Plusieurs ronds solides : [x, y, rayon].
const MURS := {
	"garage": [[-46, 10, 20], [-46, 34, 14], [-14, 18, 26], [18, 10, 20], [18, 34, 14], [-14, 36, 14], [-60, 14, 10], [-58, -8, 9], [-80, -4, 16], [-94, 2, 8], [-66, -2, 8], [42, 14, 9], [51, 28, 10], [52, 46, 11], [72, 0, 16], [72, -22, 24], [58, 6, 10], [88, 6, 10], [94, -22, 10]],
	"grande_porte": [[-51, 0, 21], [-40, 11, 10], [-40, -11, 10], [-62, 11, 10], [-62, -11, 10], [51, 0, 21], [40, 11, 10], [40, -11, 10], [62, 11, 10], [62, -11, 10]],
	"rempart": [[-15, 0, 8], [-5, 0, 8], [5, 0, 8], [15, 0, 8]],
	"planches": [[-54, 0, 8], [-42, 0, 8], [-30, 0, 8], [-18, 0, 8], [-6, 0, 8], [6, 0, 8], [18, 0, 8], [30, 0, 8], [42, 0, 8], [54, 0, 8]],
	"fanions": [[-59, 0, 3], [59, 0, 3]],
	"givree": [[-24, -10, 32], [24, -10, 32], [-62, -8, 14], [62, -8, 14], [6, 46, 15], [24, 46, 15], [42, 46, 15]],
	"ruche": [[-36, -8, 32], [0, -14, 32], [36, -10, 32], [-66, -8, 16], [66, -12, 16], [0, 32, 16]],
	"piscine": [[-52, -26, 34], [4, -26, 34], [-52, 16, 34], [4, 16, 34], [-24, -5, 40], [62, -32, 28], [62, 4, 28], [14, 60, 13], [46, 46, 16], [66, 30, 14]],
	"tour_volt": [[0, 0, 36], [46, 20, 15], [46, -14, 15], [-46, -16, 15], [0, 34, 16]],
	"bombardier": [[0, 68, 16], [0, 40, 18], [0, 10, 18], [0, -20, 16], [0, -50, 12], [0, -76, 10], [-38, 14, 10], [38, 14, 10], [-16, 32, 14], [16, 32, 14], [-98, 40, 12], [98, 40, 12]],
	"cargo_avant": [[0, 84, 18], [0, 64, 32], [0, 36, 42], [0, 0, 45], [0, -36, 45], [0, -72, 45]],
	"cargo_arriere": [[0, 72, 45], [0, 36, 45], [0, 0, 45], [0, -36, 43], [0, -66, 34], [0, -84, 26], [60, 52, 16], [60, 72, 14]],
	"petrolier_avant": [[0, 84, 18], [0, 64, 32], [0, 36, 42], [0, 0, 45], [0, -36, 45], [0, -72, 45]],
	"petrolier_arriere": [[0, 72, 45], [0, 36, 45], [0, 0, 45], [0, -36, 43], [0, -66, 34], [0, -84, 26], [-52, 40, 14], [-52, 64, 14]],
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
