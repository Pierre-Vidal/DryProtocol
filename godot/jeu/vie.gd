@tool
class_name Vie
extends RefCounted
## La vie du hub : les passants, les bêtes, les motards, les vautours. On les pose dans l'éditeur (famille « Vie ») et chacun se promène autour de sa place.
## Personne ne se fait écraser : tout le monde saute de côté quand le camion arrive. Ce qu'ils disent est dans hub/passants.txt.

## v : vitesse      r : jusqu'où il s'éloigne de sa place      genre : à pied, en vol, à moto, ou le chien qui suit le camion
const SORTES := {
	"passant": {"v": 27.0, "r": 150.0}, "voyageur": {"v": 24.0, "r": 170.0}, "passante": {"v": 28.0, "r": 150.0}, "ouvrier": {"v": 32.0, "r": 120.0}, "frileux": {"v": 34.0, "r": 110.0},
	"chevre": {"v": 22.0, "r": 130.0}, "poule": {"v": 36.0, "r": 70.0}, "chien": {"v": 215.0, "r": 60.0, "genre": "chien"},
	"vautour": {"v": 105.0, "r": 190.0, "genre": "vol"}, "motard": {"v": 165.0, "r": 250.0, "genre": "moto"},
}
const TEXTES := "res://hub/passants.txt"

var etres: Array[Dictionary] = []        # {id, p, chez, a, but, pause, t : taille, z, roulis, saut, fuite}
var roules: Array[Dictionary] = []       # les virevoltants poussés par le vent
var phrases := {}                        # sorte -> [phrases]
var silence := 2.0
var tic := 0.0


func _lis() -> void:
	phrases["…"] = []
	for q in Dialogues.lis(FileAccess.get_file_as_string(TEXTES) if FileAccess.file_exists(TEXTES) else "").questions: phrases[q[0]] = q[1]


func pose(q: Dictionary) -> void:
	var p := Vector2(q.x, q.y)
	etres.append({"id": q.id, "p": p, "chez": p, "a": Hub.cap(q.a), "but": p, "pause": randf() * 3.0, "t": q.get("t", 1.0), "z": 0.0, "roulis": 0.0, "saut": 0.0, "fuite": Vector2.ZERO, "ph": randf() * TAU, "muet": randf() * 6.0})


func maj(P: Partie, dt: float) -> void:
	if phrases.is_empty(): _lis()
	silence -= dt
	for e in etres:
		var s: Dictionary = SORTES[e.id]
		if e.chez.distance_to(P.cam) > P.vue_r + s.r * maxf(1.0, e.t) + 300.0: continue
		match s.get("genre", ""):
			"vol": _vole(e, s, P)
			"moto": _roule(e, s, P, dt)
			"chien":
				_chien(e, s, P, dt)
				_glisse(e, P)
			_:
				_marche(e, s, P, dt)
				_glisse(e, P)
	_vent(P, dt)


## Peut-on se tenir ici ?
func libre(P: Partie, p: Vector2, r := 12.0) -> bool:
	var H := P.hub
	if H.falaise(p.x, p.y) > 0.0: return false
	if H.lettre(H.carre(p)) == "a": return false
	for o in P.objets(p, r + H.rmax):
		if o.r > 0.0 and o.p.distance_to(p) < o.r + r: return false
	for id in H.gens:
		if H.gens[id].p.distance_to(p) < 34.0: return false
	return true


func _avance(e: Dictionary, P: Partie, pas: Vector2) -> bool:
	if not libre(P, e.p + pas): return false
	e.p += pas
	return true


func _marche(e: Dictionary, s: Dictionary, P: Partie, dt: float) -> void:
	e.muet -= dt
	if _peur(e, P, dt): return
	var d: Vector2 = e.but - e.p
	var pres := P.cab.p.distance_to(e.p) < 190.0
	if e.pause > 0.0:
		e.pause -= dt
		e.roulis = lerpf(e.roulis, 0.0, minf(1.0, 8.0 * dt))
		e.z = 0.0
		if pres and not e.id in ["chevre", "poule"]: e.a = Outil.tourne(e.a, (P.cab.p - e.p).angle(), 5.0 * dt)
		elif e.id == "poule": e.z = 1.5 * absf(sin(P.rt * 9.0 + e.ph))
		if e.pause <= 0.0:
			for i in 6:
				e.but = e.chez + Outil.cap(randf() * TAU) * s.r * sqrt(randf())
				if libre(P, e.but): break
	elif d.length() < 5.0 or not _avance(e, P, d.normalized() * s.v * dt):
		e.pause = randf_range(1.0, 5.0)
	else:
		e.a = Outil.tourne(e.a, d.angle(), 6.0 * dt)
		var k: float = P.rt * s.v * 0.33 + e.ph
		e.z = absf(sin(k)) * 2.2
		e.roulis = sin(k) * 0.09
	_parle(e, P, pres)


## Le camion arrive : on saute sur le côté.
func _peur(e: Dictionary, P: Partie, dt: float) -> bool:
	var c := P.cab
	var d: Vector2 = e.p - c.p
	var l := d.length()
	if e.saut <= 0.0 and l < 44.0 + c.v * 0.28 and c.v > 30.0 and (l < 46.0 or c.dir().dot(d / maxf(l, 1.0)) > 0.55):
		var cote := signf(c.dir().cross(d))
		e.fuite = c.dir().rotated((cote if cote != 0.0 else 1.0) * PI / 2.0)
		if not libre(P, e.p + e.fuite * 50.0): e.fuite = d.normalized()
		e.saut = 0.4
		if randf() < 0.5: _dit(e, P, "peur")
	if e.saut > 0.0:
		e.saut -= dt
		_avance(e, P, e.fuite * (170.0 + c.v * 0.5) * dt)
		e.a = Outil.tourne(e.a, e.fuite.angle(), 14.0 * dt)
		e.z = sin(PI * clampf(e.saut / 0.4, 0.0, 1.0)) * 16.0
		if e.saut <= 0.0: e.pause = 1.2
		return true
	return false


## Coincé contre un mur : il se glisse quand même à côté du camion.
func _glisse(e: Dictionary, P: Partie) -> void:
	var d: Vector2 = e.p - P.cab.p
	var l := d.length()
	if l < 34.0: e.p = P.cab.p + (d / l if l > 0.5 else P.cab.cote_droit()) * 34.0


func _parle(e: Dictionary, P: Partie, pres: bool) -> void:
	if not pres or silence > 0.0 or e.muet > 0.0 or P.cab.v > 150.0: return
	e.muet = randf_range(14.0, 24.0)
	silence = 3.2
	_dit(e, P, e.id)


func _dit(e: Dictionary, P: Partie, sorte: String) -> void:
	var l: Array = phrases.get(sorte, [])
	if e.id in ["chevre", "poule", "chien"]: l = phrases.get(e.id, [])
	if l.is_empty(): return
	P.texte(e.p, l.pick_random(), "fff3da", 19, 2.6)
	P.txt[-1].monte = 9.0


## Le chien du garage : il court à côté du camion, puis il rentre.
func _chien(e: Dictionary, s: Dictionary, P: Partie, dt: float) -> void:
	e.muet -= dt
	var c := P.cab
	var suit: bool = c.p.distance_to(e.chez) < 760.0 and c.p.distance_to(e.p) < 420.0 and c.v > 25.0
	var but: Vector2 = c.p - c.dir() * 22.0 + c.cote_droit() * 62.0 if suit else e.chez
	var d: Vector2 = but - e.p
	var v := clampf(d.length() * 2.6, 0.0, s.v * (1.5 if suit else 0.7))
	if d.length() > 8.0:
		var pas := d.normalized() * v * dt
		if not _avance(e, P, pas) and not _avance(e, P, pas.rotated(1.1)): _avance(e, P, pas.rotated(-1.1))
		e.a = Outil.tourne(e.a, c.a if suit and d.length() < 40.0 else d.angle(), 9.0 * dt)
		e.z = absf(sin(P.rt * 13.0)) * 4.0
	else: e.z = 0.0
	var l: float = e.p.distance_to(c.p)
	if l < 36.0: e.p = c.p + ((e.p - c.p) / l if l > 0.5 else c.cote_droit()) * 36.0
	if suit and e.muet <= 0.0:
		e.muet = randf_range(4.0, 9.0)
		_dit(e, P, "chien")


func _vole(e: Dictionary, s: Dictionary, P: Partie) -> void:
	var w: float = s.v / s.r
	var a: float = P.rt * w + e.ph
	e.p = e.chez + Vector2(cos(a), sin(a) * 0.8) * s.r
	e.a = a + PI / 2.0
	e.z = 215.0 + 22.0 * sin(P.rt * 0.5 + e.ph)
	e.roulis = 0.32 + 0.12 * sin(P.rt * 2.0 + e.ph)


## Un motard tourne autour de sa place. Sa taille règle la grandeur du tour. Il ralentit derrière le camion.
func _roule(e: Dictionary, s: Dictionary, P: Partie, dt: float) -> void:
	if not e.has("tour"): e.merge({"tour": e.ph, "vm": s.v})
	var r: float = s.r * e.t
	var d := P.cab.p - e.p as Vector2
	var gene := d.length() < 130.0 and Outil.cap(e.a).dot(d.normalized()) > 0.2
	e.vm = move_toward(e.vm, 0.0 if gene else s.v, (420.0 if gene else 130.0) * dt)
	e.tour += e.vm / r * dt
	e.p = e.chez + Vector2(cos(e.tour), sin(e.tour) * 0.72) * r
	e.a = Vector2(-sin(e.tour), cos(e.tour) * 0.72).angle()
	e.roulis = -0.22 * e.vm / s.v
	e.z = absf(sin(P.rt * 16.0 + e.ph)) * 0.8
	if d.length() < 38.0: P.cab.p = e.p + d.normalized() * 38.0
	e.muet -= dt
	if e.vm > 60.0 and randf() < dt * 14.0: P.poussiere(e.p - Outil.cap(e.a) * 14.0, e.a, 0.7)
	if gene and e.muet <= 0.0:
		e.muet = 6.0
		_dit(e, P, "motard")


## Des boules d'herbe sèche traversent l'écran avec le vent.
func _vent(P: Partie, dt: float) -> void:
	tic -= dt
	if tic <= 0.0 and roules.size() < 4:
		tic = randf_range(2.0, 6.0)
		var p := P.cam + Vector2(-P.vue_r * 0.8, randf_range(-420.0, 420.0))
		if libre(P, p, 16.0): roules.append({"p": p, "v": randf_range(75.0, 130.0), "ph": randf() * TAU, "t": randf_range(0.8, 1.5), "rot": 0.0, "z": 0.0})
	for q in roules:
		var pas := Vector2(q.v, -q.v * 0.2 + 30.0 * sin(P.rt * 0.7 + q.ph)) * dt
		if not libre(P, q.p + pas, 14.0): pas = pas.rotated(1.4 if sin(q.ph) > 0.0 else -1.4)      # il contourne
		q.p += pas
		q.rot += q.v * dt / (11.0 * q.t)
		q.z = absf(sin(P.rt * 2.4 + q.ph)) * 15.0
	roules = roules.filter(func(q): return q.p.x < P.cam.x + P.vue_r and libre(P, q.p, 4.0))
