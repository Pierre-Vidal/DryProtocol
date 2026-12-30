class_name Chemin
extends RefCounted
## Le sens de l'orientation des ennemis. Une grille autour du camion garde la distance à parcourir pour le rejoindre
## en contournant les falaises. Un ennemi qui ne voit pas son but descend cette grille au lieu de foncer tout droit.

const PAS := 60.0              # côté d'une case de la grille
const N := 57                  # cases par côté, le camion au milieu
const LOT := 280               # cases calculées par pas de jeu, pour ne pas faire d'à-coup
const VOISINS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]

const COINS := [Vector2(20, 20), Vector2(-20, 20), Vector2(20, -20), Vector2(-20, -20)]

var terrain: Terrain
var murs := {}                 # case du monde -> vrai si c'est de la roche
var o := Vector2i.ZERO         # coin de la grille en service
var dist := PackedFloat32Array()
# la grille en préparation
var o2 := Vector2i.ZERO
var dist2 := PackedFloat32Array()
var file := PackedInt32Array()
var tete := 0


func _init(t: Terrain, p: Vector2) -> void:
	terrain = t
	_commence(p)
	while not _avance(): pass


static func case_de(p: Vector2) -> Vector2i:
	return Vector2i((p / PAS).floor())


func mur(c: Vector2i) -> bool:
	if murs.has(c): return murs[c]
	var p := (Vector2(c) + Vector2(0.5, 0.5)) * PAS
	if not terrain.pret(p): return false
	var m := terrain.falaise(p.x, p.y) > 0.0
	if not m:                  # une pointe de roche peut passer à côté du milieu
		for q in COINS:
			if terrain.falaise(p.x + q.x, p.y + q.y) > 0.06:
				m = true
				break
	murs[c] = m
	return m


func maj(p: Vector2) -> void:
	if _avance(): _commence(p)


func _commence(p: Vector2) -> void:
	var c := case_de(p)
	o2 = c - Vector2i(N / 2, N / 2)
	dist2 = PackedFloat32Array()
	dist2.resize(N * N)
	dist2.fill(INF)
	var i := N / 2 * (N + 1)
	dist2[i] = 0.0
	file = PackedInt32Array([i])
	tete = 0
	if murs.size() > 16000: murs.clear()


## Un bout du calcul. Rend vrai quand la grille est finie et mise en service.
func _avance() -> bool:
	var fin := mini(file.size(), tete + LOT)
	while tete < fin:
		var i := file[tete]
		tete += 1
		var x := i % N
		var y := i / N
		var d := dist2[i]
		var serre := 0.0               # passer au ras de la roche coûte plus cher
		for q in 4:
			if mur(o2 + Vector2i(x, y) + VOISINS[q]): serre = 1.2
		for q in 8:
			var v: Vector2i = VOISINS[q]
			var a := x + v.x
			var b := y + v.y
			if a < 0 or b < 0 or a >= N or b >= N: continue
			var j := a + b * N
			var e := d + serre + (1.0 if q < 4 else 1.414)
			if e >= dist2[j] - 0.01: continue
			if mur(o2 + Vector2i(a, b)): continue
			if q >= 4 and (mur(o2 + Vector2i(a, y)) or mur(o2 + Vector2i(x, b))): continue
			dist2[j] = e
			file.append(j)
	if tete < file.size(): return false
	o = o2
	dist = dist2
	return true


## Longueur du chemin jusqu'au camion, en cases. INF : pas de chemin connu.
func loin(p: Vector2) -> float:
	var c := case_de(p) - o
	return INF if c.x < 0 or c.y < 0 or c.x >= N or c.y >= N else dist[c.x + c.y * N]


## Peut-on aller tout droit de a à b sans toucher la roche ?
func voit(a: Vector2, b: Vector2) -> bool:
	if not terrain.murs: return true
	var n := ceili(a.distance_to(b) / (PAS * 0.6))
	for i in range(1, n + 1):
		if mur(case_de(a.lerp(b, i / float(n)))): return false
	return true


## Le point le plus loin sur le chemin du camion qu'on peut rejoindre tout droit.
func etape(p: Vector2) -> Vector2:
	var c := case_de(p) - o
	if c.x < 0 or c.y < 0 or c.x >= N or c.y >= N: return Vector2.INF
	var d := dist[c.x + c.y * N]
	var bon := Vector2.INF
	for i in 14:
		var m := c
		for v: Vector2i in VOISINS:
			var q := c + v
			if q.x < 0 or q.y < 0 or q.x >= N or q.y >= N: continue
			if v.x != 0 and v.y != 0 and (mur(o + Vector2i(q.x, c.y)) or mur(o + Vector2i(c.x, q.y))): continue      # pas à travers un coin de roche
			if dist[q.x + q.y * N] < d:
				d = dist[q.x + q.y * N]
				m = q
		if m == c: break
		c = m
		var w := (Vector2(c + o) + Vector2(0.5, 0.5)) * PAS
		if i > 1 and not voit(p, w): break
		bon = w
	return bon
