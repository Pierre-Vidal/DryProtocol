class_name Plan
extends Control
## La carte dessinée, comme sur du papier. Elle se découvre petit à petit autour du camion.
## Deux versions : la grande (touche Tab) et la petite, en haut à droite, centrée sur le camion.

const SABLE := Color("d9a866")
const CACHE := Color("a97b49")
const ROCHE := Color("6e3a22")
const ROUTE := Color("3b3431")
const PAPIER := Color("ecd9b0")
const ENCRE := Color("2a160d")
const TRACE := Color("e2321b")

var P: Partie
var police: Font
var mini := false
var t := 0.0
var o := Vector2.ZERO          # coin de la carte, en pixels
var c := 1.0                   # côté d'une case, en pixels
var e := 1.0                   # pixels par unité de jeu


func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	t += dt
	queue_redraw()


func _la(p: Vector2) -> Vector2:
	return o + (p - Carte.ORIGINE) * e


func _vu(p: Vector2) -> bool:
	return P.brume.has(Carte.sous_case(p))


func _draw() -> void:
	if P == null or not P.aventure: return
	var k: Carte = P.terrain
	const B := 38.0
	var tout := Vector2(Carte.COLS, Carte.LIGNES)
	if mini:
		c = size.x / 2.3
		e = c / Carte.CASE
		o = size / 2.0 - (P.cab.p - Carte.ORIGINE) * e
		draw_rect(Rect2(Vector2.ZERO, size), CACHE.darkened(0.25))
		draw_rect(Rect2(o, tout * c), CACHE)
	else:
		c = minf((size.x - 2 * B) / tout.x, (size.y - 2 * B) / tout.y)
		e = c / Carte.CASE
		o = (size - tout * c) / 2.0
		draw_rect(Rect2(o - Vector2(B, B), tout * c + Vector2(B, B) * 2), PAPIER)
		draw_rect(Rect2(o, tout * c), CACHE)
		for x in Carte.COLS:
			for y in [o.y - 10, o.y + Carte.LIGNES * c + 24]:
				draw_string(police, Vector2(o.x + x * c, y), str(x + 1), HORIZONTAL_ALIGNMENT_CENTER, c, 18, ENCRE)
		for y in Carte.LIGNES:
			for x in [o.x - B, o.x + Carte.COLS * c]:
				draw_string(police, Vector2(x, o.y + (y + 0.5) * c + 7), "ABCDEFGHIJ"[y], HORIZONTAL_ALIGNMENT_CENTER, B, 20, ENCRE)
	var cadre := Rect2(Vector2.ZERO, size).grow(c)
	var s := c / Carte.SUB
	for q: Vector2i in P.brume:    # ce qu'on a découvert
		var r := Rect2(o + Vector2(q) * s, Vector2(s + 0.6, s + 0.6))
		if cadre.intersects(r): draw_rect(r, SABLE)
	for x in Carte.COLS:
		for y in Carte.LIGNES:
			if cadre.has_point(o + (Vector2(x, y) + Vector2(0.5, 0.5)) * c): draw_rect(Rect2(o + Vector2(x, y) * c, Vector2(c, c)), Color(ENCRE, 0.13), false, 1.0)
	for q: Vector2i in k.route:
		if not cadre.has_point(o + (Vector2(q) + Vector2(0.5, 0.5)) * c): continue
		for l in k.route[q]:
			var r: PackedVector2Array = l[0]
			for i in range(1, r.size()):
				if _vu((r[i] + r[i - 1]) / 2.0): draw_line(_la(r[i - 1]), _la(r[i]), ROUTE, 5.0)
	for x in Carte.COLS:
		for y in Carte.LIGNES:
			if not cadre.has_point(o + (Vector2(x, y) + Vector2(0.5, 0.5)) * c): continue
			for v: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]: _paroi(k, Vector2i(x, y), v)
			if x == 0: _paroi(k, Vector2i(x, y), Vector2i.LEFT)
			if y == 0: _paroi(k, Vector2i(x, y), Vector2i.UP)
	_trace(k)
	_lieux(k)
	# le camion
	draw_set_transform(_la(P.cab.p), P.cab.a, Vector2.ONE * (1.0 + 0.12 * sin(t * 6.0)) * (0.75 if mini else 0.9))
	for z in [[1.0, ENCRE], [0.68, Color("fff3da")]]:
		draw_colored_polygon(PackedVector2Array([Vector2(17, 0) * z[0], Vector2(-10, -12) * z[0], Vector2(-10, 12) * z[0]]), z[1])
	draw_set_transform(Vector2.ZERO)
	if mini: draw_rect(Rect2(Vector2.ZERO, size), ENCRE, false, 8.0)


## Le chemin jusqu'à l'objectif de la mission, en pointillés.
func _trace(k: Carte) -> void:
	var but := P.missions.but()
	if but == Vector2.INF: return
	var l := k.chemin_vers(P.cab.p, but)
	var lisse := PackedVector2Array()
	for i in range(1, l.size()):   # on arrondit les angles
		var a := _la(l[maxi(0, i - 2)])
		var b := _la(l[i - 1])
		var d := _la(l[i])
		var f := _la(l[mini(l.size() - 1, i + 1)])
		for j in 10: lisse.append(b.cubic_interpolate(d, a, f, j / 10.0))
	lisse.append(_la(but))
	var fait := fmod(-t * 22.0, 18.0)
	for i in range(1, lisse.size()):
		var a := lisse[i - 1]
		var u := (lisse[i] - a)
		var n := u.length()
		if n < 0.01: continue
		u /= n
		var x := 0.0
		while x < n:
			var phase := fposmod(fait + x, 18.0)
			var pas := minf(n - x, (11.0 - phase) if phase < 11.0 else 18.0 - phase)
			if phase < 11.0:
				draw_line(a + u * x, a + u * (x + pas), ENCRE, 8.0)
				draw_line(a + u * x, a + u * (x + pas), TRACE, 4.5)
			x += maxf(pas, 0.05)
		fait += n


func _icone(p: Vector2, s: String, col: Color, r: float) -> void:
	draw_rect(Rect2(p - Vector2(r, r), Vector2(r, r) * 2), ENCRE)
	draw_rect(Rect2(p - Vector2(r - 3, r - 3), Vector2(r - 3, r - 3) * 2), col)
	draw_string(police, p + Vector2(-20, r * 0.52), s, HORIZONTAL_ALIGNMENT_CENTER, 40, int(r * 1.45), ENCRE)


func _nom(p: Vector2, s: String) -> void:
	if mini: return
	draw_string_outline(police, p + Vector2(-c, 0), s, HORIZONTAL_ALIGNMENT_CENTER, c * 2, 15, 6, PAPIER)
	draw_string(police, p + Vector2(-c, 0), s, HORIZONTAL_ALIGNMENT_CENTER, c * 2, 15, ENCRE)


## La porte du hub, les endroits trouvés, les bouts de route, puis ce que demande la mission.
func _lieux(k: Carte) -> void:
	var M := P.missions
	var r := 10.0 if mini else 14.0
	for id in Lieux.ENDROITS:
		var p := _la(Lieux.centre(id))
		if M.trouves.has(id):
			_icone(p, Lieux.ENDROITS[id].icone, Color("9ff0a8") if Lieux.ENDROITS[id].has("soin") else Color("f6e4c4"), r)
			_nom(p + Vector2(0, r + 15), Lieux.ENDROITS[id].nom)
		elif P.decouvertes.has(id):      # trouvé pendant un autre voyage
			_icone(p, Lieux.ENDROITS[id].icone, Color("b98f5e"), r - 2.0)
			_nom(p + Vector2(0, r + 13), Lieux.ENDROITS[id].nom)
		elif _vu(Lieux.centre(id)): _icone(p, "?", Color("c9a877"), r)
	for i in Lieux.BOUTS.size():
		var p := _la(k.portes[Lieux.BOUTS[i]])
		if M.trouves.has("bout%d" % i):
			_icone(p, "!" if i == k.ia else "×", Color("ff5a3a") if i == k.ia else Color("8b8680"), r)
			_nom(p + Vector2(0, r + 15), "L'IA" if i == k.ia else "Cul-de-sac")
		elif M.ecartes.has(i): _icone(p, "×", Color("8b8680"), r)
		else: _icone(p, "?", Color("ff8a5c"), r)
	for q in M.petites.liste:
		if q.fait: _icone(_la(q.p), Trouvailles.SORTES[q.id].icone, Color("8b8680"), r - 4.0)
		elif q.vu or _vu(q.p): _icone(_la(q.p), "?" if not P.decouvertes.has(q.id) else Trouvailles.SORTES[q.id].icone, Color("4fe0d4"), r - 3.0)
	var d := _la(k.portes[Carte.DEPART])
	_icone(d, "H", Color("8b8680"), r)
	_nom(d + Vector2(0, r + 15), "Porte fermée")
	for q in M.reperes():
		var p := _la(q[0])
		for z in [[11.0 + 2.0 * sin(t * 5.0), ENCRE], [7.0, q[1]]]:
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -z[0]), p + Vector2(z[0], 0), p + Vector2(0, z[0]), p + Vector2(-z[0], 0)]), z[1])


## Un côté de case : un trait de roche, coupé là où il y a un passage. On ne voit que ce qui est découvert.
func _paroi(k: Carte, q: Vector2i, v: Vector2i) -> void:
	var a := Carte.coin(q) + Vector2(Carte.CASE if v.x > 0 else 0.0, Carte.CASE if v.y > 0 else 0.0)
	var d := Vector2(0, 1) if v.x else Vector2(1, 0)
	var trous: Array = k._cote(q, q + v) if Carte.dedans(q + v) else []
	const N := 24
	for i in N:
		var m := (i + 0.5) * Carte.CASE / N
		if trous.any(func(x: float) -> bool: return absf(x - m) < Carte.LARGEUR): continue
		var p := a + d * m
		if not _vu(p + Vector2(v) * 60.0) and not _vu(p - Vector2(v) * 60.0): continue
		draw_line(_la(a + d * (m - Carte.CASE / N / 2.0)), _la(a + d * (m + Carte.CASE / N / 2.0)), ROCHE, 5.0)
