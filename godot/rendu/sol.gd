@tool
class_name Sol
extends Node3D
## Le sol en blocs, fabriqué par morceaux autour de la caméra, dans des fils séparés pour ne pas ralentir le jeu.
## Les hauteurs sont aussi gardées dans une texture qui se répète tous les 256 blocs : les marques au sol s'en servent.

const M := 32                  # blocs par côté dans un morceau
const COTE := M * Terrain.BLOC
const V := 0.1

var terrain: Terrain
var matiere: ShaderMaterial
var morceaux := {}             # Vector2i -> MeshInstance3D
var taches := {}               # Vector2i -> {n : numéro, r : résultat}
var n := 256                   # blocs par côté dans la texture (plus grand dans l'éditeur du hub, qui montre toute la carte)
var image: Image
var texture: ImageTexture


func _init(blocs := 256) -> void:
	n = blocs
	image = Image.create(n, n, false, Image.FORMAT_RGF)
	texture = ImageTexture.create_from_image(image)
	if n == 256: Figurine.relief.resize(n * n)


## Nouvelle partie, nouveau terrain : tout le sol visible est fait tout de suite.
func change(t: Terrain, centre: Vector2, rayon: float, tout := Vector2.ZERO) -> void:      # tout : la demi-taille d'une carte à montrer en entier
	for c in taches: WorkerThreadPool.wait_for_task_completion(taches[c].n)
	taches.clear()
	for m in morceaux.values(): m.queue_free()
	morceaux.clear()
	terrain = t
	if tout == Vector2.ZERO: _demande(centre, Vector2(rayon, rayon), 99)
	else: _demande(centre, tout, 9999)
	for c in taches: WorkerThreadPool.wait_for_task_completion(taches[c].n)
	for c in taches: _pose(c, taches[c].r)
	taches.clear()
	texture.update(image)


## Le terrain a changé ici : on refait ces morceaux tout de suite (éditeur du hub).
func refait(zone: Rect2) -> void:
	for x in range(floori(zone.position.x / COTE), floori(zone.end.x / COTE) + 1):
		for y in range(floori(zone.position.y / COTE), floori(zone.end.y / COTE) + 1):
			var c := Vector2i(x, y)
			if not morceaux.has(c): continue
			var r := {}
			calcule(terrain, c, r)
			morceaux[c].queue_free()
			_pose(c, r)
	texture.update(image)


func suit(centre: Vector2, rayon: float) -> void:
	for c in morceaux.keys():
		var d := ((Vector2(c) + Vector2(0.5, 0.5)) * COTE - centre).abs()
		if maxf(d.x, d.y) > rayon + COTE * 0.9:
			morceaux[c].queue_free()
			morceaux.erase(c)
	for c in taches.keys():
		if WorkerThreadPool.is_task_completed(taches[c].n):
			WorkerThreadPool.wait_for_task_completion(taches[c].n)
			_pose(c, taches[c].r)
			taches.erase(c)
			texture.update(image)
			break                                      # un seul par image
	_demande(centre, Vector2(rayon, rayon), 3)


func _demande(centre: Vector2, rayon: Vector2, maxi_: int) -> void:
	var a := Vector2i(((centre - rayon) / COTE).floor())
	var b := Vector2i(((centre + rayon) / COTE).floor())
	var l := []
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			var c := Vector2i(x, y)
			if not morceaux.has(c) and not taches.has(c): l.append(c)
	if l.is_empty() or taches.size() >= maxi_: return
	l.sort_custom(func(u, v): return ((Vector2(u) + Vector2(0.5, 0.5)) * COTE).distance_squared_to(centre) < ((Vector2(v) + Vector2(0.5, 0.5)) * COTE).distance_squared_to(centre))
	for c: Vector2i in l:
		if taches.size() >= maxi_: return
		terrain.prepare(Rect2(Vector2(c) * COTE, Vector2(COTE, COTE)).grow(Terrain.BLOC * 2))
		var r := {}
		taches[c] = {"r": r, "n": WorkerThreadPool.add_task(calcule.bind(terrain, c, r))}


func _pose(c: Vector2i, r: Dictionary) -> void:
	var m := MeshInstance3D.new()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r.maille)
	m.mesh = am
	m.material_override = matiere
	m.position = Vector3(c.x, 0, c.y) * COTE * V
	add_child(m)
	morceaux[c] = m
	image.blit_rect(Image.create_from_data(M, M, false, Image.FORMAT_RGF, r.pixels), Rect2i(0, 0, M, M), Vector2i(posmod(c.x * M, n), posmod(c.y * M, n)))
	if n != 256: return
	var x := posmod(c.x * M, n)
	var y := posmod(c.y * M, n)
	for j in M:
		for i in M:
			Figurine.relief[x + i + (y + j) * n] = r.haut[i + j * (M + 1)]


func _exit_tree() -> void:
	for c in taches: WorkerThreadPool.wait_for_task_completion(taches[c].n)
	taches.clear()


# ---------------- calcul d'un morceau (dans un autre fil) ----------------
static func calcule(t: Terrain, c: Vector2i, r: Dictionary) -> void:
	const L := M + 1
	var h := PackedFloat32Array()
	h.resize(L * L)
	var px := PackedFloat32Array()
	px.resize(M * M * 2)
	var o := Vector2(c) * COTE + Vector2.ONE * Terrain.BLOC * 0.5
	for j in L:
		for i in L:
			var s := t.sol(o.x + i * Terrain.BLOC, o.y + j * Terrain.BLOC)
			var v := snappedf(s.x, Terrain.MARCHE)
			h[i + j * L] = v
			if i < M and j < M:
				px[(i + j * M) * 2] = v
				px[(i + j * M) * 2 + 1] = s.y
	var som := PackedVector3Array()
	var nor := PackedVector3Array()
	const B := Terrain.BLOC * V
	# le dessus, par rangées de même hauteur
	for j in M:
		var i := 0
		while i < M:
			var k := i + 1
			while k < M and h[k + j * L] == h[i + j * L]: k += 1
			var y := h[i + j * L] * V
			_face(som, nor, Vector3(i * B, y, j * B), Vector3(k * B, y, j * B), Vector3(k * B, y, (j + 1) * B), Vector3(i * B, y, (j + 1) * B), Vector3.UP)
			i = k
	# les côtés des marches
	for i in range(1, L):
		var j := 0
		while j < M:
			var a := h[i - 1 + j * L]
			var b := h[i + j * L]
			var k := j + 1
			while k < M and h[i - 1 + k * L] == a and h[i + k * L] == b: k += 1
			if a > b: _face(som, nor, Vector3(i * B, a * V, k * B), Vector3(i * B, a * V, j * B), Vector3(i * B, b * V, j * B), Vector3(i * B, b * V, k * B), Vector3.RIGHT)
			elif b > a: _face(som, nor, Vector3(i * B, b * V, j * B), Vector3(i * B, b * V, k * B), Vector3(i * B, a * V, k * B), Vector3(i * B, a * V, j * B), Vector3.LEFT)
			j = k
	for j in range(1, L):
		var i := 0
		while i < M:
			var a := h[i + (j - 1) * L]
			var b := h[i + j * L]
			var k := i + 1
			while k < M and h[k + (j - 1) * L] == a and h[k + j * L] == b: k += 1
			if a > b: _face(som, nor, Vector3(i * B, a * V, j * B), Vector3(k * B, a * V, j * B), Vector3(k * B, b * V, j * B), Vector3(i * B, b * V, j * B), Vector3.BACK)
			elif b > a: _face(som, nor, Vector3(k * B, b * V, j * B), Vector3(i * B, b * V, j * B), Vector3(i * B, a * V, j * B), Vector3(k * B, a * V, j * B), Vector3.FORWARD)
			i = k
	var m := []
	m.resize(Mesh.ARRAY_MAX)
	m[Mesh.ARRAY_VERTEX] = som
	m[Mesh.ARRAY_NORMAL] = nor
	r.maille = m
	r.haut = h
	r.pixels = px.to_byte_array()


## Quatre coins vus de l'extérieur, dans le sens des aiguilles d'une montre.
static func _face(som: PackedVector3Array, nor: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	for q in [a, b, c, a, c, d]:
		som.append(q)
		nor.append(n)
