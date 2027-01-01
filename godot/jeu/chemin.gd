class_name Chemin
extends RefCounted
## Le sens de l'orientation des ennemis : une grille autour du camion garde la distance à parcourir pour le rejoindre, en contournant les falaises et les bâtiments.
## La règle est celle du camion : là où son centre peut passer, la case est libre. Et là où il est vraiment passé, elle le reste pour toujours.
## Le calcul se fait dans un autre fil, pour ne pas ralentir le jeu.

const PAS := 30.0              # côté d'une case de la grille
const N := 115                 # cases par côté, le camion au milieu
const BLOC := 32               # la roche est gardée par blocs de 32 cases
const CADENCE := 14            # une grille neuve tous les 14 pas de jeu environ
const MARGE := 19.0            # le camion ne s'approche pas plus d'un mur
enum {LIBRE, ROCHE, OBJET, PASSE}

var P: Partie
var terrain: Terrain
var blocs := {}                # bloc -> sorte de chaque case (LIBRE, ROCHE ou PASSE)
# la grille en service
var o := Vector2i.ZERO
var murs := PackedByteArray()
var champs: Array = []         # [distances, case suivante] : vers le camion, puis vers l'autre côté quand il tourne en rond
# le calcul en cours
var tache := -1
var boite := {}
var age := 0


func _init(partie: Partie, p: Vector2) -> void:
	P = partie
	terrain = P.terrain
	terrain.prepare(Rect2(p - Vector2(1, 1) * N * PAS / 2.0, Vector2(1, 1) * N * PAS))
	_commence(p, Vector2.INF, [])
	_finit()


static func case_de(p: Vector2) -> Vector2i:
	return Vector2i((p / PAS).floor())


static func milieu(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * PAS


## autre : un deuxième endroit à rejoindre, pour prendre le camion en tenaille.
func maj(p: Vector2, autre := Vector2.INF) -> void:
	_passe(p)
	age += 1
	if tache >= 0:
		if WorkerThreadPool.is_task_completed(tache) or age > CADENCE * 2: _finit()
	elif age >= CADENCE: _commence(p, autre, P.objets(p, 1250.0))


## Le camion passe ici : la case est libre, quoi qu'en dise la roche.
func _passe(p: Vector2) -> void:
	var c := case_de(p)
	var b := Vector2i(floori(c.x / float(BLOC)), floori(c.y / float(BLOC)))
	if blocs.has(b): blocs[b][c.x - b.x * BLOC + (c.y - b.y * BLOC) * BLOC] = PASSE


## Le camion ne peut plus passer par ici.
func oublie(p: Vector2, r: float) -> void:
	for b: Vector2i in blocs:
		if (Vector2(b) * BLOC + Vector2(BLOC, BLOC) / 2.0).distance_to(p / PAS) > BLOC + r / PAS: continue
		for i in BLOC * BLOC:
			if blocs[b][i] == PASSE and milieu(b * BLOC + Vector2i(i % BLOC, i / BLOC)).distance_to(p) < r: blocs[b][i] = LIBRE


func _commence(p: Vector2, autre: Vector2, objets: Array) -> void:
	age = 0
	var c := case_de(p) - Vector2i(N / 2, N / 2)
	var manque := []
	var la := {}
	for x in range(floori(c.x / float(BLOC)), floori((c.x + N) / float(BLOC)) + 1):
		for y in range(floori(c.y / float(BLOC)), floori((c.y + N) / float(BLOC)) + 1):
			var b := Vector2i(x, y)
			if blocs.has(b): la[b] = blocs[b]
			elif [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)].all(func(q): return terrain.pret(Vector2(b + q) * BLOC * PAS)): manque.append(b)
	var ronds := PackedVector3Array()
	for q: Objet in objets:
		if q.dur == 2 and q.r > 0.0 and not q.mort: ronds.append(Vector3(q.p.x, q.p.y, q.r))
	var buts := [p] if autre == Vector2.INF else [p, autre]
	boite = {"o": c, "la": la, "manque": manque, "ronds": ronds, "buts": buts}
	tache = WorkerThreadPool.add_task(_calcule.bind(boite), true)


## Met en service la grille qu'on vient de calculer.
func _finit() -> void:
	WorkerThreadPool.wait_for_task_completion(tache)
	tache = -1
	for b in boite.neufs: blocs[b] = boite.neufs[b]
	o = boite.o
	murs = boite.murs
	champs = boite.champs
	boite = {}
	if blocs.size() > 160:
		for b in blocs.keys():
			if (Vector2(b) * BLOC - Vector2(o)).length() > 400.0: blocs.erase(b)


func attend() -> void:
	if tache >= 0: _finit()


# ---------------- le calcul, dans un autre fil : il ne touche à rien d'autre que sa boîte ----------------
func _calcule(q: Dictionary) -> void:
	var neufs := {}
	for b: Vector2i in q.manque:
		var t := PackedByteArray()
		t.resize(BLOC * BLOC)
		var i := 0
		for y in BLOC:
			for x in BLOC:
				if terrain.falaise((b.x * BLOC + x + 0.5) * PAS, (b.y * BLOC + y + 0.5) * PAS) >= 0.06: t[i] = ROCHE
				i += 1
		neufs[b] = t
		q.la[b] = t
	q.neufs = neufs
	var m := PackedByteArray()
	m.resize(N * N)
	var c: Vector2i = q.o
	for b: Vector2i in q.la:
		var t: PackedByteArray = q.la[b]
		var dx := b.x * BLOC - c.x
		var dy := b.y * BLOC - c.y
		for y in range(maxi(0, -dy), mini(BLOC, N - dy)):
			var de := y * BLOC
			var vers := (y + dy) * N + dx
			for x in range(maxi(0, -dx), mini(BLOC, N - dx)): m[vers + x] = t[de + x]
	for r: Vector3 in q.ronds:
		var R := r.z + MARGE
		var x0 := r.x / PAS - c.x - 0.5
		var y0 := r.y / PAS - c.y - 0.5
		var k := R / PAS
		for y in range(maxi(0, ceili(y0 - k)), mini(N - 1, floori(y0 + k)) + 1):
			for x in range(maxi(0, ceili(x0 - k)), mini(N - 1, floori(x0 + k)) + 1):
				if m[x + y * N] == LIBRE and (x - x0) * (x - x0) + (y - y0) * (y - y0) < k * k: m[x + y * N] = OBJET
	# longer un mur coûte un peu plus cher, et le tour de la grille est fermé
	var cout := PackedFloat32Array()
	cout.resize(N * N)
	var plein := m.duplicate()
	for i in N * N:
		if plein[i] == PASSE: plein[i] = LIBRE
	for i in N:
		for j in [i, i + N * (N - 1), i * N, i * N + N - 1]: plein[j] = ROCHE
	for y in range(1, N - 1):
		for i in range(y * N + 1, y * N + N - 1):
			if plein[i + 1] or plein[i - 1] or plein[i + N] or plein[i - N]: cout[i] = 0.8
	q.murs = m
	q.champs = []
	for p: Vector2 in q.buts: q.champs.append(_champ(plein, cout, case_de(p) - c))


static func _champ(plein: PackedByteArray, cout: PackedFloat32Array, but: Vector2i) -> Array:
	var dist := PackedFloat32Array()
	dist.resize(N * N)
	dist.fill(INF)
	var suite := PackedInt32Array()
	suite.resize(N * N)
	suite.fill(-1)
	if but.x < 1 or but.y < 1 or but.x > N - 2 or but.y > N - 2: return [dist, suite]
	var i := but.x + but.y * N
	dist[i] = 0.0
	var file := PackedInt32Array([i])
	var tete := 0
	while tete < file.size():
		i = file[tete]
		tete += 1
		var d := dist[i] + cout[i] + 1.0
		var e := plein[i + 1]
		var w := plein[i - 1]
		var s := plein[i + N]
		var n := plein[i - N]
		for q in 4:
			var j: int = i + [1, -1, N, -N][q]
			if plein[j] == 0 and d < dist[j] - 0.01:
				dist[j] = d
				suite[j] = i
				file.append(j)
		d += 0.414
		for q in 4:
			if (e if q < 2 else w) or (s if q % 2 == 0 else n): continue      # pas à travers un coin
			var j: int = i + [N + 1, 1 - N, N - 1, -N - 1][q]
			if plein[j] == 0 and d < dist[j] - 0.01:
				dist[j] = d
				suite[j] = i
				file.append(j)
	return [dist, suite]


# ---------------- les questions des ennemis ----------------
func sorte(p: Vector2) -> int:
	var x := floori(p.x / PAS) - o.x
	var y := floori(p.y / PAS) - o.y
	return LIBRE if x < 0 or y < 0 or x >= N or y >= N else murs[x + y * N]


func mur(p: Vector2) -> bool:
	var s := sorte(p)
	return s == ROCHE or s == OBJET


## La case de ce point, ou la plus proche d'où un chemin est connu. -1 : aucune.
func _ou(p: Vector2, dist: PackedFloat32Array) -> int:
	var x := floori(p.x / PAS) - o.x
	var y := floori(p.y / PAS) - o.y
	if x < 2 or y < 2 or x >= N - 2 or y >= N - 2: return -1
	var i := x + y * N
	if dist[i] < INF: return i
	var bon := -1
	for b in range(-2, 3):
		for a in range(-2, 3):
			var j := i + a + b * N
			if dist[j] < INF and (bon < 0 or dist[j] + absi(a) + absi(b) < dist[bon]): bon = j
	return bon


## Longueur du chemin jusqu'au camion. INF : pas de chemin connu.
func loin(p: Vector2) -> float:
	var i := _ou(p, champs[0][0])
	return INF if i < 0 else champs[0][0][i] * PAS


## Peut-on aller tout droit de a à b ? roche_seule : les bâtiments ne comptent pas.
func voit(a: Vector2, b: Vector2, roche_seule := false) -> bool:
	var n := ceili(a.distance_to(b) / (PAS * 0.7))
	var d := (b - a) / maxf(1.0, n) / PAS
	var q := a / PAS - Vector2(o)
	for i in n:
		q += d
		if q.x < 0.0 or q.y < 0.0 or q.x >= N or q.y >= N: return true
		var s := murs[int(q.x) + int(q.y) * N]
		if s == ROCHE or (s == OBJET and not roche_seule): return false
	return true


## Le point le plus loin sur le chemin qu'on peut rejoindre tout droit. champ : 0 vers le camion, 1 vers l'autre côté.
func etape(p: Vector2, champ := 0) -> Vector2:
	var f: Array = champs[champ if champ < champs.size() else 0]
	var suite: PackedInt32Array = f[1]
	var i := _ou(p, f[0])
	var bon := Vector2.INF
	if i < 0: return bon
	for k in range(1, 25):
		if suite[i] < 0: break
		i = suite[i]
		if k > 2 and k % 3: continue
		var w := milieu(o + Vector2i(i % N, i / N))
		if k > 1 and not voit(p, w): break
		bon = w
	return bon


## Les deux cases d'après sur le chemin du camion : pour se dégager quand on est coincé.
func pas_suivant(p: Vector2) -> Vector2:
	var suite: PackedInt32Array = champs[0][1]
	var i := _ou(p, champs[0][0])
	if i < 0 or suite[i] < 0: return Vector2.INF
	i = suite[i]
	return milieu(o + Vector2i(i % N, i / N))
