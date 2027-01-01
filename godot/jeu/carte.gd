class_name Carte
extends Terrain
## La grande carte de l'aventure : 9 cases sur 6, de A1 à F9, séparées par des falaises.
## Les endroits sont toujours à la même place (voir lieux.gd). Tout le reste est tiré au sort à chaque départ :
## les routes, les passages, la forme des falaises, les dunes et le décor. Trois routes de goudron partent de la porte du hub, chacune vers un endroit.

const COLS := 9
const LIGNES := 6
const CASE := 2640.0
const ORIGINE := Vector2(-COLS, -LIGNES) * CASE / 2.0
const DEPART := Vector2i(0, 3)         # D1 : la porte du hub
const SUB := 4                         # la carte se découvre par petits carrés : 4 sur 4 dans chaque case
const LARGEUR := 250.0                 # demi-largeur d'un passage
const PAS_GRILLE := 60.0
const NG := 45                         # points par côté dans la grille des pistes d'une case
const LOIN := 300.0
const PORTE := 215.0           # demi-largeur du creux où est une porte

var est := {}                  # case -> places des passages vers la case de droite
var sud := {}                  # case -> places des passages vers la case du dessous
var noeuds := {}               # case -> milieu, où se rejoignent les chemins
var chemins: Array[Array] = []           # les cases que traverse chaque route, dans l'ordre
var route := {}                # case -> [[tracé, longueur de route avant cette case]]
var portes := {}               # case -> la porte creusée dans la falaise du haut
var pose := Vector2.ZERO       # où le camion arrive, devant la porte du hub
var cap_depart := PI / 2.0
var pistes := []               # par case : [distance au chemin libre le plus proche, distance à la route], sur une grille
var avance := {}               # case en cours de préparation
var lieux := {}                # case -> identifiant du lieu
var milieux := {}              # case -> milieu de son bâtiment
var rigoles := PackedVector2Array()      # début et fin de chaque rigole d'acide (copie sûre pour les autres fils)
var rigoles_l := PackedFloat32Array()    # leur demi-largeur
var trajets := {}              # case -> {case : nombre de cases à traverser pour y aller}
var courbe := FastNoiseLite.new()
var rochers := FastNoiseLite.new()


func _init(g := 0) -> void:
	super(g)
	murs = true
	for q in [[courbe, 0.0016, 1], [rochers, 0.00085, 2]]:
		q[0].seed = g + q[2]
		q[0].frequency = q[1]
		q[0].fractal_octaves = 2
	pistes.resize(COLS * LIGNES)
	for id in Lieux.ENDROITS:
		lieux[Lieux.ENDROITS[id].case] = id
		milieux[Lieux.ENDROITS[id].case] = Lieux.centre(id)
	portes[DEPART] = coin(DEPART) + Vector2(0.5 * CASE, 430.0)
	milieux[DEPART] = portes[DEPART] + Vector2(0, 330.0)
	pose = portes[DEPART] + Vector2(0, 330.0)
	for t in Lieux.RIGOLES:
		rigoles.append_array([t[0], t[1]])
		rigoles_l.append(t[2])
	_tire_passages()
	_tire_route()


# ---------------- les cases ----------------
static func case_de(p: Vector2) -> Vector2i:
	return Vector2i(((p - ORIGINE) / CASE).floor())


static func dedans(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < COLS and c.y < LIGNES


static func nom(c: Vector2i) -> String:
	return "ABCDEFGHIJ"[clampi(c.y, 0, LIGNES - 1)] + str(clampi(c.x, 0, COLS - 1) + 1)


static func coin(c: Vector2i) -> Vector2:
	return ORIGINE + Vector2(c) * CASE


## Le petit carré de la carte où se trouve ce point.
static func sous_case(p: Vector2) -> Vector2i:
	return Vector2i(((p - ORIGINE) / CASE * SUB).floor())


## Pas de passage dans la falaise où une porte est creusée.
func _fermee(a: Vector2i, b: Vector2i) -> bool:
	return a.x == b.x and portes.has(Vector2i(a.x, maxi(a.y, b.y)))


func _tire_passages() -> void:
	var al := RandomNumberGenerator.new()
	al.seed = graine
	for x in COLS:
		for y in LIGNES:
			var c := Vector2i(x, y)
			est[c] = []
			sud[c] = []
			noeuds[c] = coin(c) + (Vector2(al.randf_range(0.36, 0.64), al.randf_range(0.36, 0.64)) if not lieux.has(c) else Vector2(0.5, 0.585)) * CASE
	# d'abord un chemin qui passe par toutes les cases, pour qu'aucune ne soit fermée
	var vues := {DEPART: true}
	var pile := [DEPART]
	while not pile.is_empty():
		var c: Vector2i = pile[-1]
		var l := []
		for v: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			if dedans(c + v) and not vues.has(c + v) and not _fermee(c, c + v): l.append(c + v)
		if l.is_empty():
			pile.pop_back()
			continue
		var d: Vector2i = l[al.randi() % l.size()]
		vues[d] = true
		pile.append(d)
		_cote(c, d).append(al.randf_range(0.27, 0.73) * CASE)
	_tire_etapes(al)
	for t in chemins:
		for i in t.size() - 1:
			var l := _cote(t[i], t[i + 1])
			if i == t.size() - 2 and t[i].y == t[i + 1].y:      # elle arrive par le bas de l'endroit, pas à travers ses bâtiments
				l.clear()
				l.append(al.randf_range(0.62, 0.7) * CASE)
			if l.is_empty(): l.append(al.randf_range(0.3, 0.7) * CASE)
	# chaque maison a au moins un passage vers le milieu de la carte
	for c: Vector2i in lieux:
		var d := c + (Vector2i.DOWN if c.y * 2 < LIGNES else Vector2i.UP)
		var l := _cote(c, d)
		if l.is_empty() and not _fermee(c, d): l.append(al.randf_range(0.3, 0.7) * CASE)
	# puis d'autres passages au hasard, pour avoir le choix
	for x in COLS:
		for y in LIGNES:
			var c := Vector2i(x, y)
			for v: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				if not dedans(c + v) or _fermee(c, c + v): continue
				var l := _cote(c, c + v)
				if al.randf() < (0.62 if l.is_empty() else 0.2):
					var q := al.randf_range(0.27, 0.73) * CASE
					if l.is_empty() or absf(l[0] - q) > LARGEUR * 4.0: l.append(q)


## Les cases des trois routes, au hasard : de la porte du hub jusqu'à trois endroits, sans en traverser d'autres. Elles partent ensemble, puis se séparent.
func _tire_etapes(al: RandomNumberGenerator) -> void:
	var cout := {}
	for x in COLS:
		for y in LIGNES:
			if not lieux.has(Vector2i(x, y)): cout[Vector2i(x, y)] = 0.15 + 6.0 * pow(al.randf(), 2.0)
	for id: String in Lieux.ROUTES:
		var bout: Vector2i = Lieux.ENDROITS[id].case
		var d := {DEPART: 0.0}
		var de := {}
		var f := [DEPART]
		while not f.is_empty():
			f.sort_custom(func(a, b): return d[a] < d[b])
			var c: Vector2i = f.pop_front()
			if c == bout: break
			for v: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
				var n := c + v
				if (not cout.has(n) and (n != bout or v == Vector2i.DOWN)) or _fermee(c, n) or d.get(n, INF) <= d[c] + cout.get(n, 1.0): continue
				d[n] = d[c] + cout.get(n, 1.0)
				de[n] = c
				if not f.has(n): f.append(n)
		var t := [bout]
		while t[0] != DEPART: t.push_front(de[t[0]])
		chemins.append(t)
		for c in t: if cout.has(c): cout[c] = minf(cout[c], 0.8)


## Les routes de goudron : elles sortent de la porte du hub et finissent chacune au milieu d'un endroit.
func _tire_route() -> void:
	var faits := {}
	var haut := PackedVector2Array()         # le couloir, derrière la porte
	for k in 11: haut.append(portes[DEPART] + Vector2(0, -430.0 + 43.0 * k))
	route[DEPART] = [[haut, 0.0]]
	for l in chemins:
		var s := 430.0
		for i in l.size():
			var c: Vector2i = l[i]
			# d'un passage à l'autre en une seule courbe, bien droite dans les passages
			var a := {"p": portes[DEPART], "n": Vector2.DOWN}
			if i > 0: a = passages(c).filter(func(q): return q.vers == l[i - 1])[0]
			var b := {"p": noeuds[c], "n": -a.n}
			if i < l.size() - 1: b = passages(c).filter(func(q): return q.vers == l[i + 1])[0]
			var L := 950.0 if i < l.size() - 1 else 500.0
			var r := PackedVector2Array()
			for k in 41:
				r.append((a.p as Vector2).bezier_interpolate(a.p + a.n * L, b.p + b.n * L, b.p, k / 40.0))
			var cle := [a.p, b.p]
			if not faits.has(cle):
				faits[cle] = true
				if not route.has(c): route[c] = []
				route[c].append([r, s])
			for k in 40: s += r[k].distance_to(r[k + 1])


## Au ras de la route : x, distance à son milieu ; y, longueur depuis le début (pour les bandes).
func _goudron(p: Vector2) -> Vector2:
	var c := case_de(p)
	var out := Vector2(LOIN, 0)
	for t in route.get(c, []):
		var r: PackedVector2Array = t[0]
		var s: float = t[1]
		for i in r.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, r[i], r[i + 1])
			var d := p.distance_to(q)
			if d < out.x: out = Vector2(d, s + q.distance_to(r[i]))
			s += r[i].distance_to(r[i + 1])
	return out


func _cote(a: Vector2i, b: Vector2i) -> Array:
	var c := Vector2i(mini(a.x, b.x), mini(a.y, b.y))
	return est[c] if a.x != b.x else sud[c]


## Les passages d'une case : [{p : où, n : vers l'intérieur, vers : case voisine}]
func passages(c: Vector2i) -> Array[Dictionary]:
	var l: Array[Dictionary] = []
	for v: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		if not dedans(c) or not dedans(c + v): continue
		for q: float in _cote(c, c + v):
			var p := coin(c)
			if v.x: p += Vector2(CASE if v.x > 0 else 0.0, q)
			else: p += Vector2(q, CASE if v.y > 0 else 0.0)
			l.append({"p": p, "n": -Vector2(v), "vers": c + v})
	return l


## Combien de cases à traverser pour aller de a à b.
func loin_de(a: Vector2i, b: Vector2i) -> int:
	if not trajets.has(b):
		var d := {b: 0}
		var f := [b]
		while not f.is_empty():
			var c: Vector2i = f.pop_front()
			for q in passages(c):
				if not d.has(q.vers):
					d[q.vers] = d[c] + 1
					f.append(q.vers)
		trajets[b] = d
	return trajets[b].get(a, 99)


## Où aller maintenant pour rejoindre ce point : le bon passage de la case, ou le point lui-même s'il est dans la même case.
func vers(p: Vector2, but: Vector2) -> Vector2:
	var a := case_de(p)
	var b := case_de(but)
	if a == b or not dedans(a) or not dedans(b): return but
	var bon := but
	var d := INF
	for q in passages(a):
		var e: float = loin_de(q.vers, b) * 100000.0 + p.distance_to(q.p)
		if e < d:
			d = e
			bon = q.p - q.n * 120.0
	return bon


## Le chemin à suivre jusqu'à ce point, de passage en passage. C'est lui qu'on dessine sur la carte.
func chemin_vers(p: Vector2, but: Vector2) -> PackedVector2Array:
	var l := PackedVector2Array([p])
	var c := case_de(p)
	var fin := case_de(but)
	while c != fin and dedans(c) and dedans(fin) and l.size() < 60:
		var bon := {}
		var d := INF
		for q in passages(c):
			var e: float = loin_de(q.vers, fin) * 100000.0 + l[-1].distance_to(q.p)
			if e < d:
				d = e
				bon = q
		if bon.is_empty(): break
		l.append(bon.p)
		c = bon.vers
		if c != fin: l.append(noeuds[c])
	l.append(but)
	return l


## Distance au bâtiment du lieu de cette case.
func ecart_lieu(p: Vector2) -> float:
	var c := case_de(p)
	return p.distance_to(milieux[c]) if milieux.has(c) else INF


## Ce qui est peint au sol autour des lieux : 1 et 1.4 pour la piste d'atterrissage, 3 pour l'acide, 4 pour le givre. -1 : rien.
func _peint(p: Vector2) -> float:
	var c := case_de(p)
	if not milieux.has(c): return -1.0
	var q: Vector2 = p - milieux[c]
	match lieux.get(c, ""):
		"usine":
			var r := q.length() + courbe.get_noise_2d(p.x * 6.0, p.y * 6.0) * 70.0
			if r < 190.0: return 4.0
		"cimetiere":
			var z := Lieux.PISTE
			if not z.has_point(q): return -1.0
			var m := z.get_center()
			if absf(q.y - m.y) < 7.0 and fmod(q.x - z.position.x, 130.0) < 70.0: return 1.4
			if absf(absf(q.x - m.x) - z.size.x / 2.0 + 70.0) < 36.0 and fmod(absf(q.y - m.y) + 6.0, 36.0) < 13.0 and absf(q.y - m.y) < 92.0: return 1.4
			if absf(absf(q.y - m.y) - z.size.y / 2.0 + 10.0) < 6.5: return 1.4
			return 1.0
		"lac":
			for i in rigoles_l.size():
				if q.distance_to(Geometry2D.get_closest_point_to_segment(q, rigoles[i * 2], rigoles[i * 2 + 1])) < rigoles_l[i] + courbe.get_noise_2d(p.x * 5.0, p.y * 5.0) * 14.0: return 3.0
	return -1.0


## Le chemin d'un passage jusqu'au milieu de la case, toujours libre de roche.
func trace(c: Vector2i, q: Dictionary, n: int) -> PackedVector2Array:
	var l := PackedVector2Array()
	var fin: Vector2 = noeuds[c]
	for i in n + 1:
		var f := i / float(n)
		l.append((q.p as Vector2).bezier_interpolate(q.p + q.n * 620.0, fin + (q.p - fin) * 0.35, fin, f))
	return l


func _grille() -> Array:
	var g := PackedFloat32Array()
	g.resize(NG * NG)
	g.fill(LOIN)
	return [g, g.duplicate()]


## Prépare d'avance les cases voisines, un petit bout de piste par image, pour ne jamais faire attendre le jeu.
func anticipe(c: Vector2i) -> void:
	if avance.is_empty():
		for x in range(-1, 2):
			for y in range(-1, 2):
				var v := c + Vector2i(x, y)
				if dedans(v) and pistes[v.x + v.y * COLS] == null:
					avance = {"c": v, "g": _grille(), "l": _traits(v)}
					return
		return
	if not avance.l.is_empty():
		avance.g = _dessine_pistes(avance.c, avance.l.slice(-4), avance.g)
		avance.l.resize(maxi(0, avance.l.size() - 4))
	if avance.l.is_empty():
		var n: int = avance.c.x + avance.c.y * COLS
		if pistes[n] == null: pistes[n] = avance.g
		avance = {}


## Tous les bouts de chemin d'une case : [début, fin, est-ce la route ?].
func _traits(c: Vector2i) -> Array:
	var out := []
	for q in passages(c):
		var l := trace(c, q, 26)
		for i in range(1, l.size()): out.append([l[i - 1], l[i], false])
	for t in route.get(c, []):
		var r: PackedVector2Array = t[0]
		for i in range(1, r.size()): out.append([r[i - 1], r[i], true])
	return out


func _dessine_pistes(c: Vector2i, traits: Array, deux: Array) -> Array:
	var g: PackedFloat32Array = deux[0]
	var g2: PackedFloat32Array = deux[1]
	var o := coin(c)
	const R := int(LOIN / PAS_GRILLE)
	for s in traits:
		var a: Vector2 = s[0] - o
		var b: Vector2 = s[1] - o
		var m := Vector2i((b / PAS_GRILLE).round())
		for y in range(maxi(0, m.y - R), mini(NG, m.y + R + 1)):
			for x in range(maxi(0, m.x - R), mini(NG, m.x + R + 1)):
				var p := Vector2(x, y) * PAS_GRILLE
				var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
				if d < g[x + y * NG]: g[x + y * NG] = d
				if s[2] and d < g2[x + y * NG]: g2[x + y * NG] = d
	return [g, g2]


func prepare(zone: Rect2) -> void:
	var a := case_de(zone.position)
	var b := case_de(zone.end)
	for x in range(maxi(0, a.x), mini(COLS - 1, b.x) + 1):
		for y in range(maxi(0, a.y), mini(LIGNES - 1, b.y) + 1):
			if pistes[x + y * COLS] == null:
				pistes[x + y * COLS] = _dessine_pistes(Vector2i(x, y), _traits(Vector2i(x, y)), _grille())


func pret(p: Vector2) -> bool:
	var c := case_de(p)
	return not dedans(c) or pistes[c.x + c.y * COLS] != null


## Distance au chemin libre le plus proche (quoi = 0) ou à la route (quoi = 1).
func _piste(x: float, y: float, quoi: int) -> float:
	var u := (x - ORIGINE.x) / CASE
	var v := (y - ORIGINE.y) / CASE
	var cx := floori(u)
	var cy := floori(v)
	if cx < 0 or cy < 0 or cx >= COLS or cy >= LIGNES: return LOIN
	if pistes[cx + cy * COLS] == null: prepare(Rect2(x, y, 0, 0))
	var g: PackedFloat32Array = pistes[cx + cy * COLS][quoi]
	u = (u - cx) * (NG - 1)
	v = (v - cy) * (NG - 1)
	var i := int(u)
	var j := int(v)
	var k := i + j * NG
	return lerpf(lerpf(g[k], g[k + 1], u - i), lerpf(g[k + NG], g[k + NG + 1], u - i), v - j)


func ecart_route(p: Vector2) -> float:
	return 0.0 if falaise(p.x, p.y) > 0.0 else _piste(p.x, p.y, 1)


# ---------------- le relief ----------------
func _mur(d: float, le_long: float, ouvert: Array, ep: float) -> float:
	var f := clampf((ep + 36.0 - d) / 72.0, 0.0, 1.0)
	if f > 0.0:
		for o: float in ouvert:
			f *= smoothstep(LARGEUR - 30.0, LARGEUR + 45.0, absf(le_long - o))
	return f


func falaise(x: float, y: float) -> float:
	x -= ORIGINE.x
	y -= ORIGINE.y
	var i := roundi(x / CASE)
	var j := roundi(y / CASE)
	var dx := x - i * CASE
	var dy := y - j * CASE
	var f := 0.0
	if absf(dx) < 420.0 or absf(dy) < 420.0:
		var ond := courbe.get_noise_2d(x, y) * 260.0
		var ep := 100.0 + absf(courbe.get_noise_2d(y + 900.0, x)) * 190.0
		if absf(dx) < 420.0:
			var c := Vector2i(i - 1, floori(y / CASE))
			f = _mur(absf(dx + ond), y - c.y * CASE, est.get(c, []), ep)
		if absf(dy) < 420.0 and f < 1.0:
			var c := Vector2i(floori(x / CASE), j - 1)
			f = maxf(f, _mur(absf(dy + ond), x - c.x * CASE, sud.get(c, []), ep))
	if x < 0.0 or y < 0.0 or x > COLS * CASE or y > LIGNES * CASE:
		return 1.0
	var ici := Vector2i(int(x / CASE), int(y / CASE))
	if portes.has(ici):        # la falaise est bien droite autour d'une porte, avec un creux pour la loger
		var q: Vector2 = Vector2(x, y) + ORIGINE - portes[ici]
		var l := maxf(absf(q.x), absf(q.y + 100.0))
		if l < 700.0:
			var mur := clampf((-q.y + 30.0 + absf(courbe.get_noise_2d(x * 2.0, 40.0)) * 60.0 * smoothstep(PORTE, PORTE + 90.0, absf(q.x))) / 60.0, 0.0, 1.0)
			# derrière la porte, le couloir par où on arrive du hub
			if q.y > -430.0: mur *= maxf(smoothstep(78.0, 128.0, absf(q.x)), smoothstep(-360.0, -430.0, q.y))
			if q.y > -110.0: mur *= smoothstep(PORTE - 30.0, PORTE + 30.0, absf(q.x))
			f = lerpf(f, mur, smoothstep(700.0, 520.0, l))
	if f < 1.0:                # quelques plateaux de roche, loin des pistes
		var n := rochers.get_noise_2d(x, y)
		if n > 0.36:
			f = maxf(f, clampf((n - 0.36) / 0.07, 0.0, 1.0) * smoothstep(200.0, 290.0, _piste(x + ORIGINE.x, y + ORIGINE.y, 0)) * smoothstep(820.0, 940.0, ecart_lieu(Vector2(x, y) + ORIGINE)))
	return f


func sol(x: float, y: float) -> Vector2:
	var f := falaise(x, y)
	var h := bosse(x, y)
	if f > 0.0:
		# deux gradins : un petit au pied, puis la grande paroi
		var haut := 24.0 * smoothstep(0.05, 0.22, f) + 54.0 * smoothstep(0.52, 0.74, f)
		return Vector2(h * (1.0 - f * 0.6) + haut, 2.0 if f > 0.06 else 0.0)
	var p := Vector2(x, y)
	var el := ecart_lieu(p)
	if el < 800.0:             # autour des maisons, le sol est plat
		h *= smoothstep(520.0, 800.0, el)
		var c := _peint(p)
		if c >= 0.0: return Vector2(-6.0 if c == 3.0 else h, c)
	var d := _piste(x, y, 1)
	var sorte := 0.0
	if d < 130.0:
		var g := _goudron(Vector2(x, y))
		d = g.x
		sorte = 1.4 if d < 6.5 and fmod(g.y, 84.0) < 42.0 else 1.0 - smoothstep(56.0, 80.0, d)      # 1.4 : la bande du milieu
	return Vector2(h * lerpf(0.45, 1.0, smoothstep(70.0, 260.0, d)), sorte)
