class_name Essaim
extends RefCounted
## Le contrôle des drones de la Reine. Sur la route de la Ruche, une quinzaine de drones entourent le camion et lui demandent de s'arrêter.
## Il s'arrête : ils l'analysent, puis le laissent avancer. Il continue : ils le détruisent. L'endroit est l'objet « controle » de la carte du hub.

signal lamine                  # le camion est détruit
signal passe                   # la Reine nous laisse passer

enum {CACHE, ALERTE, ANALYSE, ATTAQUE, LIBRE}

const NOMBRE := 15
const RAYON := 520.0           # à cette distance, ils sortent
const DELAI := 5.0             # secondes pour s'arrêter
const SCAN := 3.6
const SEMER := 1500.0

var P: Partie
var c := Vector2.INF
var etat := CACHE
var t := 0.0
var drones: Array[Dictionary] = []       # {p, z, a, nid}
var rayons: Array[Dictionary] = []       # {a, b : Vector3 en voxels, c : couleur, w}
var fini := 0.0
var bip := 0.0


func _init(partie: Partie, centre: Vector2) -> void:
	P = partie
	c = centre
	for i in NOMBRE:
		var nid := c + Outil.cap(i * TAU / NOMBRE) * (70.0 + 25.0 * (i % 3))
		drones.append({"p": nid, "z": 6.0, "a": 0.0, "nid": nid, "ph": randf() * TAU})


func maj(dt: float) -> void:
	rayons.clear()
	var d := P.cab.p.distance_to(c)
	t += dt
	bip -= dt
	match etat:
		CACHE:
			if d < RAYON and not P.cab.mort: _passe_a(ALERTE, "Arrête-toi !", "Les drones de la Reine t'encerclent")
		ALERTE:
			if d > SEMER: etat = CACHE
			elif P.cab.v < 18.0 and t > 0.8: _passe_a(ANALYSE, "Analyse en cours…", "Ne bouge plus")
			elif t > DELAI:
				_passe_a(ATTAQUE, "Intrus !", "")
				P.son.emit("klaxon", 1.0)
			elif bip <= 0.0:
				bip = 0.5 if t > DELAI * 0.6 else 1.0
				P.texte(P.cab.p + Vector2(0, -40), "STOP !", "ff5a3a", 34, 0.7)
				P.son.emit("touche", 1.0)
		ANALYSE:
			_scanne()
			if P.cab.v > 45.0:
				_passe_a(ALERTE, "J'ai dit : arrête-toi !", "")
				t = DELAI * 0.45
			elif t > SCAN:
				_passe_a(LIBRE, "Tu peux avancer", "La Reine t'attend au bout du défilé")
				P.son.emit("niveau", 1.0)
				P.anneau(P.cab.p, 20, 190, 0.7, "58f0e2")
				passe.emit()
		ATTAQUE: _tire(dt)
	for i in NOMBRE: _vole(drones[i], i, dt)


func _passe_a(e: int, titre: String, sous: String) -> void:
	etat = e
	t = 0.0
	bip = 0.0
	P.banniere.emit(titre, sous)


## Ce qu'on écrit en haut de l'écran, ou [] quand il ne se passe rien.
func panneau() -> Array:
	match etat:
		ALERTE: return ["Contrôle des drones", "Arrête-toi avec S : il te reste %d s" % ceili(maxf(0.0, DELAI - t)), 1.0 - t / DELAI]
		ANALYSE: return ["Analyse en cours", "Ne bouge plus.", t / SCAN]
		ATTAQUE: return ["Intrus détecté", "Les drones attaquent !", 0.0]
	return []


func _vole(e: Dictionary, i: int, dt: float) -> void:
	var but: Vector2 = e.nid
	var z := 8.0 + 3.0 * sin(P.rt * 2.0 + e.ph)
	if etat in [ALERTE, ANALYSE, ATTAQUE]:         # deux cercles qui tournent autour du camion
		var dehors := i % 3 != 0
		var a: float = i * TAU / NOMBRE + P.rt * (0.9 if dehors else -1.3) * (0.35 if etat == ANALYSE else 1.0)
		but = P.cab.p + P.cab.dir() * P.cab.v * 0.25 + Vector2(cos(a), sin(a) * 0.9) * (150.0 if dehors else 92.0)
		z = (58.0 if dehors else 92.0) + 7.0 * sin(P.rt * 3.0 + e.ph)
	elif etat == LIBRE:                            # ils l'accompagnent un moment, puis rentrent
		if t < 9.0 and i < 6:
			var cote := P.cab.cote_droit() * (75.0 if i % 2 else -75.0)
			but = P.cab.p + cote + P.cab.dir() * (60.0 - 55.0 * (i / 2))
			z = 62.0 + 5.0 * sin(P.rt * 3.0 + e.ph)
	var v := but - e.p as Vector2
	e.p += v * minf(1.0, 4.2 * dt)
	e.z = lerpf(e.z, z, minf(1.0, 3.0 * dt))
	var vise: float = (P.cab.p - e.p as Vector2).angle() if etat in [ALERTE, ANALYSE, ATTAQUE] else v.angle() if v.length() > 12.0 else e.a
	e.a = Outil.tourne(e.a, vise, 6.0 * dt)


## Des rayons bleus balaient le camion.
func _scanne() -> void:
	for i in range(0, NOMBRE, 2):
		var e := drones[i]
		var w: float = sin(P.rt * 3.0 + i)
		var q := P.cab.p + P.cab.dir() * 34.0 * w + P.cab.cote_droit() * 14.0 * sin(P.rt * 2.2 + i * 2.0)
		rayons.append({"a": Vector3(e.p.x, e.p.y, e.z), "b": Vector3(q.x, q.y, 14.0 + 12.0 * absf(w)), "c": Color(0.35, 0.94, 0.89, 0.85), "w": 1.6})
	if bip <= 0.0:
		bip = 0.6
		P.anneau(P.cab.p, 26, 60, 0.5, "58f0e2")
		P.son.emit("touche", 0.6)


func _tire(dt: float) -> void:
	if fini > 0.0:
		fini -= dt
		if fini <= 0.0: lamine.emit()
		return
	if t < 0.5: return
	for i in NOMBRE:
		if randf() > dt * 16.0: continue
		var e := drones[i]
		var q := P.cab.p + Outil.hasard(20.0)
		for k in 2: P.arcs.append({"pts": [Vector3(e.p.x, e.p.y, e.z), Vector3(q.x, q.y, 16.0)], "t": 0.1, "rouge": true})
		P.etincelles(q, 3)
		P.cab.hp -= P.cab.maxi * 0.04
		P.cab.fl = 0.08
		P.secoue(3)
		P.son.emit("aie", 0.4)
	if P.cab.hp > 0.0 or P.cab.mort: return
	P.cab.hp = 0.0
	P.cab.mort = true
	P.boum(P.cab.p, 170)
	P.debris(P.cab.p, 40, ["b2371c", "3a2a22", "8b8680"], 1.5)
	P.secoue(20)
	P.son.emit("boum", 1.0)
	P.banniere.emit("Laminé !", "Quand la Reine dit stop, on s'arrête")
	fini = 2.6
