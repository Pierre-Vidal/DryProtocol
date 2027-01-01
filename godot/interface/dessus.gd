class_name Dessus
extends Control
## Ce qui se dessine par-dessus la 3D : barres de vie, chiffres de dégâts, flèches vers ce qui est hors champ.

var P: Partie
var R: Rendu
var police: Font
var noms := {}                 # hub : wagon -> nom de la personne


func _process(_dt: float) -> void:
	queue_redraw()


func _barre(p: Vector2, l: float, h: float, f: float, c: Color) -> void:
	var q := (p - Vector2(l / 2, 0)).round()
	draw_rect(Rect2(q - Vector2(2, 2), Vector2(l + 4, h + 4)), Color("1d0f09"))
	draw_rect(Rect2(q, Vector2(l * clampf(f, 0, 1), h)), c)


func _draw() -> void:
	if P == null or P.mode == "menu": return
	for e in P.ens:
		if e.maxi > 90 and e.id != "bosst" and e.hp < e.maxi and not e.mort:
			_barre(R.a_l_ecran(e.p, 58 if e.id in ["elite", "bossw"] else 42), e.r * 2.2, 5, e.hp / e.maxi, Color("e2321b"))
	for s in P.rem:
		if not s.explose and (s.hp < s.maxi * 0.98 or s.ko > 0):
			_barre(R.a_l_ecran(s.p, 52), 40, 4, 1 - s.ko / 9.0 if s.ko > 0 else s.hp / s.maxi, Color("ffb45e") if s.ko > 0 else Color("4fe0d4"))
	for q in P.txt:
		var f: float = q.vie / q.max
		var t := int(q.t * 1.25 * (1.0 + maxf(0, f - 0.8) * 2))
		var l := police.get_string_size(q.s, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x
		var p := R.a_l_ecran(q.p, 30 + q.z) - Vector2(l / 2, 0)
		var al := minf(1.0, f * 2)
		draw_string_outline(police, p, q.s, HORIZONTAL_ALIGNMENT_LEFT, -1, t, 7, Color(0.11, 0.06, 0.035, al))
		draw_string(police, p, q.s, HORIZONTAL_ALIGNMENT_LEFT, -1, t, Color(q.c, al))
	for q in P.gems:
		if q.k != "xp": _fleche(q.p, Color("4fe0d4"))
	if P.missions and P.mode == "jeu":
		for q in P.missions.reperes():
			var s := R.a_l_ecran(q[0], 62 + 6 * sin(P.rt * 5))
			if P.cab.p.distance_to(q[0]) < P.vue_r and Rect2(Vector2(40, 100), size - Vector2(80, 200)).has_point(s):
				for t in [[1.0, Color("1d0f09")], [0.68, q[1]]]:
					draw_colored_polygon(PackedVector2Array([s + Vector2(0, 15) * t[0], s + Vector2(-17, -13) * t[0], s + Vector2(17, -13) * t[0]]), t[1])
			else: _fleche((P.terrain as Carte).vers(P.cab.p, q[0]), q[1], true)
	if P.hub and P.mode == "jeu":
		for id in P.hub.gens:      # le nom des gens, au-dessus d'eux
			var q: Dictionary = P.hub.gens[id]
			var d := P.cab.p.distance_to(q.p)
			if d > 620.0: continue
			var s := R.a_l_ecran(q.p, 74)
			var al := clampf((620.0 - d) / 160.0, 0, 1)
			draw_string_outline(police, s - Vector2(150, 0), noms.get(id, ""), HORIZONTAL_ALIGNMENT_CENTER, 300, 24, 8, Color(0.11, 0.06, 0.035, al))
			draw_string(police, s - Vector2(150, 0), noms.get(id, ""), HORIZONTAL_ALIGNMENT_CENTER, 300, 24, Color(Color("ffd84a"), al))
		var q: Dictionary = P.hub.suite(P.boost, P.acquis, P.mission)      # une flèche vers ce qu'il faut faire maintenant
		if q.etape in ["mecano", "planches"] or (q.etape == "gens" and P.proche == ""): _fleche(q.p, Color("4fe0d4"))
		if q.etape in ["gens", "partir", "mission"] and P.hub.sortie != Vector2.INF: _fleche(P.hub.sortie, Color("ffb02e"))
	for e in P.ens:
		if e.id == "elite" or e.id == "bosst": _fleche(e.p, Color("ff3a20"))
		elif e.id == "artil" and not e.mort: _fleche(e.p, Color("ff9a2e"))


func _fleche(p: Vector2, c: Color, toujours := false) -> void:
	var s := R.a_l_ecran(p)
	if R.cam.is_position_behind(Figurine.m3(p)): s = size - s
	if Rect2(Vector2(20, 20), size - Vector2(40, 40)).has_point(s):
		if not toujours: return
		# le passage est à l'écran : la flèche flotte dessus
		draw_set_transform(s, (s - R.a_l_ecran(P.cab.p)).angle())
		for t in [[1.0, Color("1d0f09")], [0.72, c]]:
			draw_colored_polygon(PackedVector2Array([Vector2(26, 0) * t[0], Vector2(-14, -20) * t[0], Vector2(-14, 20) * t[0]]), t[1])
		draw_set_transform(Vector2.ZERO)
		return
	var a := (s - size / 2).angle()
	var q := s.clamp(Vector2(46, 90), size - Vector2(46, 70))
	if q.x < 380.0: q.y = clampf(q.y, 150.0, size.y - 180.0)              # pas sous les jauges, ni sous le panneau de mission, ni sous la petite carte
	elif q.x > size.x - 300.0 and P.aventure: q.y = maxf(q.y, 390.0)
	elif absf(q.x - size.x / 2.0) < 330.0: q.y = maxf(q.y, 165.0)
	for t in [[1.0, Color("1d0f09")], [0.72, c]]:
		draw_set_transform(q, a, Vector2.ONE * t[0])
		draw_colored_polygon(PackedVector2Array([Vector2(26, 0), Vector2(-14, -20), Vector2(-14, 20)]), t[1])
	draw_set_transform(Vector2.ZERO)
