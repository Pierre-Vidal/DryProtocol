class_name Plan
extends Control
## La carte dessinée, comme sur du papier. On ne voit que les cases déjà visitées, et un « ? » là où quelqu'un habite.

const SABLE := Color("d9a866")
const CACHE := Color("a97b49")
const ROCHE := Color("6e3a22")
const ROUTE := Color("3b3431")
const PAPIER := Color("ecd9b0")
const ENCRE := Color("2a160d")

var P: Partie
var police: Font
var t := 0.0


func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	t += dt
	queue_redraw()


func _draw() -> void:
	if P == null or not P.aventure: return
	var k: Carte = P.terrain
	const B := 38.0
	var c := minf((size.x - 2 * B) / Carte.COLS, (size.y - 2 * B) / Carte.LIGNES)
	var o := (size - Vector2(Carte.COLS, Carte.LIGNES) * c) / 2.0
	var e := c / Carte.CASE
	draw_rect(Rect2(o - Vector2(B, B), Vector2(Carte.COLS, Carte.LIGNES) * c + Vector2(B, B) * 2), PAPIER)
	for x in Carte.COLS:
		for y in [o.y - 10, o.y + Carte.LIGNES * c + 24]:
			draw_string(police, Vector2(o.x + x * c, y), str(x + 1), HORIZONTAL_ALIGNMENT_CENTER, c, 18, ENCRE)
	for y in Carte.LIGNES:
		for x in [o.x - B, o.x + Carte.COLS * c]:
			draw_string(police, Vector2(x, o.y + (y + 0.5) * c + 7), "ABCDEFGHIJ"[y], HORIZONTAL_ALIGNMENT_CENTER, B, 20, ENCRE)
	for x in Carte.COLS:
		for y in Carte.LIGNES:
			var q := Vector2i(x, y)
			var vue: bool = P.vues.has(q)
			draw_rect(Rect2(o + Vector2(q) * c, Vector2(c, c)), SABLE if vue else CACHE)
			draw_rect(Rect2(o + Vector2(q) * c, Vector2(c, c)), Color(ENCRE, 0.22), false, 1.0)
	for q: Vector2i in P.vues:
		if not k.route.has(q): continue
		var l: PackedVector2Array = k.route[q].duplicate()
		for i in l.size(): l[i] = o + (l[i] - Carte.ORIGINE) * e
		draw_polyline(l, ROUTE, 5.0)
	for q: Vector2i in P.vues:
		for v: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			_paroi(k, q, v, o, c, e)
	_lieux(o, c, e)
	var d: Vector2 = o + (k.noeuds[Carte.DEPART] - Carte.ORIGINE) * e
	draw_rect(Rect2(d - Vector2(5, 5), Vector2(10, 10)), ENCRE)
	draw_rect(Rect2(d - Vector2(3, 3), Vector2(6, 6)), Color("4fe0d4"))
	# le camion
	draw_set_transform(o + (P.cab.p - Carte.ORIGINE) * e, P.cab.a, Vector2.ONE * (1.0 + 0.12 * sin(t * 6.0)))
	for z in [[1.0, ENCRE], [0.68, Color("e2321b")]]:
		draw_colored_polygon(PackedVector2Array([Vector2(17, 0) * z[0], Vector2(-10, -12) * z[0], Vector2(-10, 12) * z[0]]), z[1])
	draw_set_transform(Vector2.ZERO)


## Les maisons et leurs habitants, puis ce que demande la mission en cours.
func _lieux(o: Vector2, c: float, e: float) -> void:
	var M := P.missions
	for id in Lieux.TOUS:
		var l: Dictionary = Lieux.TOUS[id]
		var p := o + (Lieux.centre(id) - Carte.ORIGINE) * e
		var n: int = M.etat[id]
		var connu: bool = P.vues.has(l.case)
		var col: Color = {Missions.A_FAIRE: Color("4fe0d4"), Missions.EN_COURS: Color("ffd84a"), Missions.A_RENDRE: Color("ff6a3a"), Missions.FINIE: Color("8fbf2a")}[n]
		var r := 17.0 + (3.0 * sin(t * 5.0) if id == M.active else 0.0)
		draw_rect(Rect2(p - Vector2(r, r), Vector2(r, r) * 2), ENCRE)
		draw_rect(Rect2(p - Vector2(r - 4, r - 4), Vector2(r - 4, r - 4) * 2), col)
		var s := "?" if not connu else "✓" if n == Missions.FINIE else "!"
		draw_string(police, p + Vector2(-20, 9), s, HORIZONTAL_ALIGNMENT_CENTER, 40, 25, ENCRE)
		if connu:
			draw_string_outline(police, p + Vector2(-c, 36), l.nom, HORIZONTAL_ALIGNMENT_CENTER, c * 2, 17, 6, PAPIER)
			draw_string(police, p + Vector2(-c, 36), l.nom, HORIZONTAL_ALIGNMENT_CENTER, c * 2, 17, ENCRE)
	if M.active == "" or M.etat[M.active] != Missions.EN_COURS: return
	for q in M.reperes():
		var p: Vector2 = o + (q[0] - Carte.ORIGINE) * e
		for z in [[11.0 + 2.0 * sin(t * 5.0), ENCRE], [7.0, q[1]]]:
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -z[0]), p + Vector2(z[0], 0), p + Vector2(0, z[0]), p + Vector2(-z[0], 0)]), z[1])


## Un côté de case : un trait de roche, coupé là où il y a un passage.
func _paroi(k: Carte, q: Vector2i, v: Vector2i, o: Vector2, c: float, e: float) -> void:
	var a := o + Vector2(q) * c + Vector2(c if v.x > 0 else 0.0, c if v.y > 0 else 0.0)
	var d := Vector2(0, 1) if v.x else Vector2(1, 0)
	var trous: Array = k._cote(q, q + v).duplicate() if Carte.dedans(q + v) else []
	trous.sort()
	var de := 0.0
	for s: float in trous + [INF]:
		var fin := minf(c, (s - Carte.LARGEUR) * e)
		draw_line(a + d * de, a + d * fin, ROCHE, 5.0)
		de = (s + Carte.LARGEUR) * e
