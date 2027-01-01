@tool
class_name Hub
extends Terrain
## Le hub : un petit désert fermé où habitent les gens. Tout est dans hub/hub.json, qu'on change avec l'éditeur du hub.
##   sol : une ligne de lettres par rangée de carrés (voir SORTES)        objets : id du modèle, place, cap en degrés (0 = tourné vers nous), et t s'il est agrandi (2 = deux fois plus grand)
##   Objets spéciaux : « depart » (le camion au tout début), « reprise » (où il revient ensuite), « sortie » (la porte vers la grande carte), « controle » (là où les drones de la Reine arrêtent le camion), « planches » (à casser avec le boost),
##   les personnages, et tout ce qui vit (voir vie.gd).

const FICHIER := "res://hub/hub.json"
const CARRE := 24.0            # côté d'un carré de sol peint
const MAXI := 250              # carrés par côté, au plus
const SORTES := {".": "Sable", "r": "Goudron", "b": "Bande blanche", "#": "Falaise", "n": "Dune", "g": "Givre", "a": "Acide"}
const VOIX := 230.0            # à cette distance, on peut parler
const RSORTIE := 105.0
const MECANO := "mecano"
const REPERES := ["depart", "reprise", "sortie", "controle"]
## L'ordre dans lequel on propose d'aller voir les gens, du plus près au plus loin.
const ORDRE := ["fla", "azo", "sci", "tes", "gaz", "aci", "dro", "bar"]
const PETIT := 0.3             # tailles permises
const GRAND := 4.0
const ECART := 2               # carrés sur lesquels falaises et dunes s'adoucissent

var fichier := FICHIER
var largeur := 60
var hauteur := 40
var cases := PackedByteArray()           # la lettre de chaque carré
var objets: Array = []                   # [{id, x, y, a}]
var roche := PackedFloat32Array()        # falaises adoucies
var dune := PackedFloat32Array()
var ondule := FastNoiseLite.new()
var tuiles := {}                         # tuile de la partie -> objets du jeu
var gens := {}                           # wagon donné -> {p, a, gens : modèle}
var depart := Vector3.ZERO               # x, y, cap
var sortie := Vector2.INF
var reprise := Vector3.INF
var porte := Vector3.ZERO                # la grande porte : x, y, taille. Taille 0 : il n'y en a pas
var controle := Vector2.INF
var barres := {}                         # barrières de planches : clé -> {p, a, l : ronds solides, cassee}
var vie: Vie
var vus := {}                            # les lieux déjà annoncés
var rmax := 0.0                          # le plus gros rond solide
var tmax := 1.0                          # le plus grand agrandissement


func _init(chemin := FICHIER) -> void:
	super(1)
	murs = true
	fichier = chemin
	ondule.seed = 3
	ondule.frequency = 0.011
	ondule.fractal_octaves = 2
	charge()


func charge() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(fichier))
	if not d is Dictionary: d = {}
	var l: Array = d.get("sol", [])
	largeur = clampi(int(d.get("largeur", 60)), 20, MAXI)
	hauteur = clampi(int(d.get("hauteur", 40)), 20, MAXI)
	cases.resize(largeur * hauteur)
	cases.fill(".".unicode_at(0))
	for j in mini(hauteur, l.size()):
		for i in mini(largeur, str(l[j]).length()):
			if SORTES.has(l[j][i]): cases[i + j * largeur] = l[j].unicode_at(i)
	objets = []
	for o in d.get("objets", []):
		if o is Dictionary and o.has("id"): 
			objets.append({"id": str(o.id), "x": float(o.get("x", 0)), "y": float(o.get("y", 0)), "a": float(o.get("a", 0))})
			if o.has("t"): objets[-1].t = clampf(float(o.t), PETIT, GRAND)
	adoucit(Rect2i(0, 0, largeur, hauteur))
	range_objets()


func texte() -> String:
	var l := PackedStringArray()
	for j in hauteur: l.append('"%s"' % cases.slice(j * largeur, (j + 1) * largeur).get_string_from_ascii())
	var o := PackedStringArray()
	for q in objets: o.append('{"id": "%s", "x": %d, "y": %d, "a": %d%s}' % [q.id, roundi(q.x), roundi(q.y), posmod(roundi(q.a), 360), ', "t": %s' % snappedf(q.t, 0.01) if q.get("t", 1.0) != 1.0 else ""])
	return '{\n"largeur": %d,\n"hauteur": %d,\n"sol": [\n%s\n],\n"objets": [\n%s\n]\n}\n' % [largeur, hauteur, ",\n".join(l), ",\n".join(o)]


func taille() -> Vector2:
	return Vector2(largeur, hauteur) * CARRE


## Refait les pentes des falaises et des dunes dans cette zone de carrés.
func adoucit(z: Rect2i) -> void:
	if roche.size() != cases.size():
		roche.resize(cases.size())
		dune.resize(cases.size())
	z = z.grow(ECART).intersection(Rect2i(0, 0, largeur, hauteur))
	var R := "#".unicode_at(0)
	var N := "n".unicode_at(0)
	var large := z.grow_individual(0, ECART, 0, ECART).intersection(Rect2i(0, 0, largeur, hauteur))
	var a := {}                          # sommes en largeur, puis en hauteur
	for j in range(large.position.y, large.end.y):
		for i in range(z.position.x, z.end.x):
			var s := Vector2.ZERO
			for k in range(-ECART, ECART + 1):
				var c := cases[clampi(i + k, 0, largeur - 1) + j * largeur]
				if c == R: s.x += 1.0
				elif c == N: s.y += 1.0
			if s != Vector2.ZERO: a[i + j * largeur] = s
	const T := (ECART * 2 + 1) * (ECART * 2 + 1)
	for j in range(z.position.y, z.end.y):
		for i in range(z.position.x, z.end.x):
			var s := Vector2.ZERO
			for k in range(-ECART, ECART + 1): s += a.get(i + clampi(j + k, 0, hauteur - 1) * largeur, Vector2.ZERO)
			roche[i + j * largeur] = s.x / T
			dune[i + j * largeur] = s.y / T


func _lisse(t: PackedFloat32Array, x: float, y: float) -> float:
	x = clampf(x / CARRE - 0.5, 0.0, largeur - 1.001)
	y = clampf(y / CARRE - 0.5, 0.0, hauteur - 1.001)
	var i := int(x)
	var j := int(y)
	var k := i + j * largeur
	return lerpf(lerpf(t[k], t[k + 1], x - i), lerpf(t[k + largeur], t[k + largeur + 1], x - i), y - j)


func _roche(x: float, y: float) -> float:
	var r := _roche_nue(x, y)
	return r if r <= 0.0 or porte.z == 0.0 else r * _hors_couloir(x, y)


## Derrière la grande porte, un couloir est creusé dans la falaise. 0 : on est dedans.
func _hors_couloir(x: float, y: float) -> float:
	var q := Vector2(x - porte.x, y - porte.y)
	if q.y < -60.0 or q.y > 620.0: return 1.0
	return maxf(smoothstep(39.0 * porte.z, 64.0 * porte.z, absf(q.x)), smoothstep(520.0, 620.0, q.y))


func _roche_nue(x: float, y: float) -> float:
	return clampf((_lisse(roche, x + ondule.get_noise_2d(x, y) * 34.0, y + ondule.get_noise_2d(y + 500.0, x) * 34.0) - 0.3) / 0.6, 0.0, 1.0)


## Le bord de la carte arrête aussi le camion.
func falaise(x: float, y: float) -> float:
	var bord := minf(minf(x, y), minf(largeur * CARRE - x, hauteur * CARRE - y))
	return maxf(_roche(x, y), clampf((100.0 - bord) / 70.0, 0.0, 1.0))


func carre(p: Vector2) -> Vector2i:
	return Vector2i((p / CARRE).floor())


func lettre(c: Vector2i) -> String:
	return char(cases[clampi(c.x, 0, largeur - 1) + clampi(c.y, 0, hauteur - 1) * largeur])


func sol(x: float, y: float) -> Vector2:
	var f := _roche(x, y)
	var h := snappedf(_lisse(dune, x, y) * 26.0, MARCHE)
	if f > 0.0: h += 24.0 * smoothstep(0.05, 0.22, f) + 54.0 * smoothstep(0.52, 0.74, f)
	if f > 0.06: return Vector2(h, 2.0)
	if porte.z > 0.0 and y > porte.y - 60.0 and _hors_couloir(x, y) < 1.0: return Vector2(h, 1.0 if absf(x - porte.x) < 29.0 * porte.z else 0.0)
	var l := lettre(carre(Vector2(x, y)))
	if l != "b":               # les bords des taches sont un peu irréguliers, les bandes restent droites
		l = lettre(carre(Vector2(x + ondule.get_noise_2d(x * 2.0, y) * 12.0, y + ondule.get_noise_2d(y, x * 2.0) * 12.0)))
	match l:
		"r", "b": return Vector2(h, 1.0 if l == "r" else 1.4)
		"g": return Vector2(h, 4.0)
		"a": return Vector2(h - 6.0, 3.0)
	return Vector2(h, 0.0)


func ecart_route(_p: Vector2) -> float:
	return 0.0


# ---------------- les objets, pour la partie ----------------
static func cap(degres: float) -> float:
	var a := deg_to_rad(degres + 90.0)
	return a if not is_zero_approx(a) else TAU


## Quelqu'un à qui on peut parler ?
static func personne(modele: String) -> bool:
	return modele == MECANO or wagon_de(modele) != ""


## Le wagon que donne ce personnage, ou "".
static func wagon_de(modele: String) -> String:
	for id in Lieux.TOUS:
		if Lieux.TOUS[id].gens == modele: return id
	return ""


func range_objets() -> void:
	tuiles.clear()
	rmax = 0.0
	tmax = 1.0
	gens.clear()
	barres.clear()
	reprise = Vector3.INF
	vie = Vie.new()
	depart = Vector3(taille().x / 2.0, taille().y / 2.0, 0.0)
	sortie = Vector2.INF
	porte = Vector3.ZERO
	controle = Vector2.INF
	for q in objets:
		var p := Vector2(q.x, q.y)
		var w := wagon_de(q.id)
		if q.id == "depart": depart = Vector3(q.x, q.y, cap(q.a))
		elif q.id == "reprise": reprise = Vector3(q.x, q.y, cap(q.a))
		elif q.id == "sortie": sortie = p
		elif q.id == "controle": controle = p
		elif Vie.SORTES.has(q.id): vie.pose(q)
		elif personne(q.id):
			gens[w if w != "" else MECANO] = {"p": p, "a": cap(q.a), "gens": q.id}
			_ajoute("", p, 0.0, 10.0, 2)
		else:
			var t: float = q.get("t", 1.0)
			var r := Formes.rond(q.id)
			var o := _ajoute(q.id, p, cap(q.a), r[0] * t, r[1])
			o.bar = q.id == "baril"
			o.t = t
			tmax = maxf(tmax, t)
			if q.id == "grande_porte":      # ses battants sont fermés
				porte = Vector3(q.x, q.y, t)
				for x in range(-24, 25, 12): _ajoute("", p + Vector2(x, 0) * t, 0.0, 8.0 * t, 2)
			var cle := ""
			if q.id == "planches":
				cle = "%d,%d" % [roundi(q.x), roundi(q.y)]
				o.barre = cle
				o.r = 8.0 * t
				barres[cle] = {"p": p, "a": deg_to_rad(q.a), "t": t, "l": [o], "cassee": false}
			for m in Formes.murs(q.id):
				var mur := _ajoute("", p + Vector2(m[0], m[1]).rotated(deg_to_rad(q.a)) * t, 0.0, m[2] * t, 2)
				if cle != "":
					mur.barre = cle
					barres[cle].l.append(mur)


func _ajoute(id: String, p: Vector2, a: float, r: float, dur: int) -> Objet:
	var o := Objet.new()
	o.id = id
	o.p = p
	o.a = a
	o.r = r
	rmax = maxf(rmax, r)
	o.dur = dur
	var c := Vector2i((p / Partie.TUILE).floor())
	if not tuiles.has(c): tuiles[c] = []
	tuiles[c].append(o)
	return o


# ---------------- le chemin du joueur ----------------
## Les planches déjà cassées ne reviennent pas.
func ouvre(cassees: Array) -> void:
	for cle in cassees: casse(cle)


func casse(cle: String) -> void:
	if not barres.has(cle): return
	barres[cle].cassee = true
	for o in barres[cle].l: o.mort = true


## La première barrière : la plus proche de l'endroit où le camion revient. "" dès qu'on a cassé des planches, ou s'il n'y en a pas.
func barriere() -> String:
	if not gens.has(MECANO): return ""
	var la: Vector2 = Vector2(reprise.x, reprise.y) if reprise != Vector3.INF else gens[MECANO].p
	var bon := ""
	for c in barres:
		if barres[c].cassee: return ""
		if bon == "" or barres[c].p.distance_to(la) < barres[bon].p.distance_to(la): bon = c
	return bon


## Ce qu'il faut faire maintenant : {etape, qui, p}. mission : celle qu'on a prise.
func suite(boost: bool, acquis: Dictionary, mission := "") -> Dictionary:
	if not boost and gens.has(MECANO): return {"etape": "mecano", "qui": MECANO, "p": gens[MECANO].p}
	var b := barriere()
	if b != "": return {"etape": "planches", "qui": "", "p": barres[b].p}
	if mission != "": return {"etape": "mission", "qui": mission, "p": sortie}
	for id in ORDRE:
		if gens.has(id) and not acquis.has(id): return {"etape": "gens", "qui": id, "p": gens[id].p}
	return {"etape": "partir", "qui": "", "p": sortie}


# ---------------- la vie du hub ----------------
static var tic := 0.0


## Le personnage à qui on peut parler, ou "".
func proche(p: Vector2) -> String:
	var bon := ""
	for id in gens:
		var d: float = gens[id].p.distance_to(p)
		if d < VOIX and (bon == "" or d < gens[bon].p.distance_to(p)): bon = id
	return bon


## Fumées, flammes et éclairs des bâtiments, au hub comme sur la grande carte.
static func fume(P: Partie, objets: Array, dt: float) -> void:
	tic -= dt
	if tic > 0.0: return
	tic = 0.1
	for q in objets:
		var c := Vector2(q.x, q.y)
		var t: float = q.get("t", 1.0)
		if c.distance_to(P.cab.p) > P.vue_r + 420.0 * t: continue
		var la := func(x: float, y: float) -> Vector2: return c + Vector2(x, y).rotated(deg_to_rad(q.a)) * t
		match q.id:
			"givree":
				P.puff("givre", la.call([4, 40, -28].pick_random(), randf_range(-14, 4)), 11 * t, 1.6, {"z": 100.0 * t, "vz": 22.0, "gr": 8.0 * t, "v": Vector2(18, 0)})
				P.puff("givre", c + Outil.hasard(1.0) * Vector2(230, 170) * t * 0.6, randf_range(3, 6), 2.6, {"z": randf_range(90, 170), "vz": -48.0, "v": Vector2(16, 0)})
				P.puff("givre", la.call(randf_range(-6, 54), randf_range(44, 60)), 8 * t, 1.0, {"z": 12.0 * t, "gr": 6.0 * t})
			"ruche":
				if randf() < 0.4: P.puff("fum", la.call(-56, -30), 7 * t, 1.8, {"z": 92.0 * t, "vz": 22.0, "gr": 6.0 * t, "v": Vector2(16, 0)})
			"garage":
				if randf() < 0.4: P.puff("fum", la.call(16, -30), 5 * t, 1.6, {"z": 74.0 * t, "vz": 24.0, "gr": 5.0 * t, "v": Vector2(14, 0)})
				if fmod(P.rt, 3.0) < 1.1: P.etincelles(la.call(randf_range(10, 14), -6), 3)
			"bombardier":
				for x in [-14.0, 14.0, -98.0, 98.0]:
					if randf() < 0.6: P.puff("vio", la.call(x, 58 if absf(x) < 50 else 16) + Outil.hasard(8), 11 * t, 1.8, {"z": (10.0 if absf(x) < 50 else 20.0) * t, "vz": 8.0, "gr": 12.0 * t, "v": Outil.cap(deg_to_rad(q.a) + (PI / 2.0 if absf(x) < 50 else -PI / 2.0)) * 40.0})
			"cargo_arriere":
				if randf() < 0.4: P.puff("fum", la.call(0, -62), 12 * t, 2.0, {"z": 150.0 * t, "vz": 26.0, "gr": 9.0 * t, "v": Vector2(20, 0)})
			"cargo_avant":
				if fmod(P.rt + 1.0, 4.0) < 1.6:                   # quelqu'un soude la coque
					for i in 3: P.puff("eti", la.call(47, 20), randf_range(2, 4), randf_range(0.15, 0.4), {"z": 26.0 * t, "v": Vector2(randf_range(-60, 60), randf_range(10, 90)), "vz": randf_range(-60, 60), "a": 1.0})
				if randf() < 0.3: P.puff("fum", la.call(8, -60), 7 * t, 1.8, {"z": 165.0 * t, "vz": 22.0, "gr": 6.0 * t, "v": Vector2(16, 0)})
			"petrolier_arriere":
				P.puff("fum", la.call(0, -62), 15 * t, 2.4, {"z": 156.0 * t, "vz": 28.0, "gr": 12.0 * t, "v": Vector2(20, 0)})
				P.puff("feu", la.call(-28, -80), 8 * t, 0.5, {"z": 122.0 * t, "vz": 36.0, "gr": 5.0 * t, "a": 1.0})
			"piscine": P.puff("acide", la.call(-24 + [-12, 0, 12, 34, -34].pick_random(), randf_range(-50, 30)), 11 * t, 1.6, {"z": 66.0 * t, "vz": 24.0, "gr": 8.0 * t, "v": Vector2(14, 0)})
			"centrale":
				var x: float = [-58, 58].pick_random()
				var a := la.call(x, -14) as Vector2
				var b := la.call(x + randf_range(-40, 40), randf_range(-50, 30)) as Vector2
				if randf() < 0.5: P.arcs.append({"pts": [Vector3(a.x, a.y, 88.0 * t), Vector3(b.x, b.y, randf_range(40, 100) * t)], "t": 0.12})
			"grande_porte":
				for x in [-51.0, 51.0]:
					P.puff("feu", la.call(x, 0) + Outil.hasard(5), 9 * t, 0.55, {"z": 88.0 * t, "vz": 52.0, "gr": 4.0 * t, "a": 1.0})
					if randf() < 0.25: P.puff("fum", la.call(x, 0), 6 * t, 1.6, {"z": 100.0 * t, "vz": 34.0, "gr": 6.0 * t, "v": Vector2(18, 0)})
			"feu_de_camp": P.puff("feu", c, 8 * t, 0.5, {"z": 8.0 * t, "vz": 30.0, "gr": 4.0 * t, "a": 1.0})
			"tour_volt":
				var a := la.call([-22, 22].pick_random(), 8) as Vector2
				var b := la.call([-36, 36].pick_random(), [-14, 12].pick_random()) as Vector2
				if randf() < 0.6: P.arcs.append({"pts": [Vector3(a.x, a.y, 211.0 * t), Vector3((a.x + b.x) / 2.0, (a.y + b.y) / 2.0, (212.0 + randf_range(-6, 12)) * t), Vector3(b.x, b.y, 199.0 * t)], "t": 0.12})
