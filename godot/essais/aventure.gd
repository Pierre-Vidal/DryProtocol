extends "res://essais/hub.gd"
## Joue l'aventure du début à la fin : l'arrivée dans la tempête, les drones de la Reine, la grande carte, une mission, la porte de l'IA.
##   godot --path godot res://essais/aventure.tscn -- quoi=film|drones|carte|lieux|ia [sortie=DOSSIER]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.split("=")
		o[q[0]] = q[1] if q.size() > 1 else "1"
	get_window().size = Vector2i(1600, 900)
	get_window().position = Vector2i(-4000, 0)
	j = load("res://principal.tscn").instantiate()
	j.essai = true
	j.garage.garde = false
	add_child(j)
	j.sons.muet = true
	await images(4)
	j.garage.recommence()
	seed(4)
	await call("_" + o.get("quoi", "film"))
	print("%d échec(s)" % rates)
	get_tree().quit(rates)


## Avance le jeu plus vite que le temps réel.
func passe(s: float, pas := 1.0 / 30.0) -> void:
	var n := 0
	while s > 0.0:
		j.avance(pas)
		s -= pas
		n += 1
		if n % 20 == 0: await images(1)


func pret() -> void:                      # comme si on avait déjà vu le début
	j.garage.intro = true
	j.garage.boost = true
	j.garage.cassees = ["ouvert"]


func _film() -> void:
	j._action("aventure")
	await images(2)
	ok(j.P.film and j.ui.ecrans.film.visible and not j.P.boost, "la première fois, on arrive dans la tempête")
	var n := 0
	while j.P.film and n < 14:
		await passe(2.5)
		n += 1
		if j.P.film: await photo("film%02d" % n)
	ok(not j.P.film and j.P.hub != null and j.garage.intro, "le camion passe entre les collines et arrive au hub (%d s)" % int(n * 2.5))
	ok(j.P.rem.is_empty() and j.P.cab.p.distance_to(Vector2(j.P.hub.depart.x, j.P.hub.depart.y)) < 200.0, "il est au départ du hub, sans wagon")
	await images(12)
	await photo("arrivee")
	await images(60)
	await photo("arrivee2")
	j._action("aventure")
	await images(3)
	ok(not j.P.film, "la deuxième fois, on va directement au hub")
	j.garage.intro = false
	j._action("aventure")
	await images(20)
	await touche(KEY_ENTER)
	await images(3)
	ok(not j.P.film and j.garage.intro, "Entrée passe le film")


func _drones() -> void:
	pret()
	j._action("aventure")
	await images(3)
	var P: Partie = j.P
	var E := P.essaim
	ok(E != null and P.hub.controle.distance_to(P.hub.gens.dro.p) > 900.0, "le contrôle est loin avant la Reine")
	ok(P.hub.barriere() == "", "les planches cassées avant le changement de carte restent cassées")
	va(E.c + Vector2(330, 480), -2.1)
	P.bot = false
	var f := func(s: float, frein: bool) -> void:
		while s > 0.0:
			P.cmd_tourne = 0.0
			P.cmd_frein = frein
			P.cmd_vise = Vector2.INF if frein else E.c + Vector2(0, -80)
			P.cmd_nitro = false
			P.maj(1.0 / 30.0)
			s -= 1.0 / 30.0
	f.call(1.2, false)
	await images(2)
	ok(E.etat == Essaim.ALERTE, "en approchant, les drones sortent et demandent de s'arrêter")
	await photo("stop")
	f.call(2.2, true)
	await images(2)
	ok(E.etat == Essaim.ANALYSE, "à l'arrêt, ils nous analysent")
	await photo("analyse")
	f.call(3.2, true)
	await images(2)
	ok(E.etat == Essaim.LIBRE and not P.cab.mort, "puis ils nous laissent passer")
	await photo("libre")
	va(P.hub.gens.dro.p + Vector2(-40, 170))
	f.call(1.0, true)
	await images(40)
	await photo("reine")
	j._action("hub")
	await images(3)
	P = j.P
	E = P.essaim
	va(E.c + Vector2(330, 480), -2.1)
	P.bot = false
	f = func(s: float, _b: bool) -> void:
		while s > 0.0:
			P.cmd_tourne = 0.0
			P.cmd_frein = false
			P.cmd_vise = E.c + Outil.cap(P.rt * 1.4) * 170.0
			P.cmd_nitro = false
			P.maj(1.0 / 30.0)
			s -= 1.0 / 30.0
	f.call(6.6, false)
	await images(1)
	ok(E.etat == Essaim.ATTAQUE, "si on ne s'arrête pas, ils attaquent")
	await photo("attaque")
	f.call(1.7, false)
	ok(P.cab.mort, "et le camion est détruit")
	await photo("lamine")
	f.call(2.0, false)
	await images(4)
	ok(j.P != P and j.P.hub != null and not j.P.cab.mort, "on repart de l'entrée du hub")


func _carte() -> void:
	pret()
	j.garage.acquis = {"sci": true}
	j._action("aventure")
	await images(3)
	ok(j.P.rem.is_empty(), "au hub, aucun wagon derrière le camion")
	va(j.P.hub.gens.fla.p + Vector2(0, 120))
	await images(6)
	await touche(KEY_E)
	await _suite()
	await clique(j.ui.parole.reponses.get_child(j.ui.parole.fort))
	ok(j.ui.parole.phrases.slice(0, 3) == j.texte.mission, "Chalumeau demande un service contre son arme")
	await photo("demande")
	await _suite()
	await clique(j.ui.parole.reponses.get_child(0))
	ok(j.garage.mission == "fla" and j.P.mode == "jeu" and not j.garage.acquis.has("fla"), "la mission est acceptée")
	ok(j.P.gares.size() == 2 and j.P.gares[0].id == "passagers", "les deux wagons de passagers attendent à la grande porte")
	va(j.P.hub.sortie + Vector2(0, -260), PI / 2.0)
	await images(40)
	await photo("wagons")
	va(Vector2(3260, 4550))
	await images(60)
	await photo("baie")
	va(j.P.hub.sortie + Vector2(0, -60), PI / 2.0)
	await images(20)
	ok(j.P.hub != null and j.ui.ecrans.cartes.visible, "à la sortie du hub, on choisit la carte")
	await photo("cartes")
	await touche(KEY_ESCAPE)
	await images(3)
	ok(j.P.mode == "jeu" and j.P.hub != null, "Échap : on reste au hub")
	va(j.P.hub.sortie + Vector2(0, -400), PI / 2.0)
	await images(4)
	va(j.P.hub.sortie + Vector2(0, -60), PI / 2.0)
	await images(12)
	await clique(j.ui.ecrans.cartes.find_children("*", "Button", true, false)[0])
	await images(6)
	ok(j.P.aventure and j.P.mode == "choix", "la grande porte mène droit à la grande carte ; sans wagon armé, on en choisit un")
	await get_tree().create_timer(0.3).timeout
	await touche(KEY_1)
	await images(20)
	var P: Partie = j.P
	ok(P.missions.active == "fla" and P.rem.filter(func(s): return s.special).size() == 2, "on part avec les passagers")
	await images(60)
	await photo("depart")
	ok(P.brume.size() < 40, "la carte est presque toute cachée (%d petits carrés)" % P.brume.size())
	await touche(KEY_TAB)
	await images(4)
	await photo("plan")
	await touche(KEY_TAB)
	# la porte se ferme
	var porte: Vector2 = (P.terrain as Carte).portes[Carte.DEPART]
	va(porte + Vector2(0, 760), PI / 2.0)
	await images(4)
	ok(P.dehors, "la porte se ferme derrière nous")
	P.ens.clear()
	va(porte + Vector2(0, 300), -PI / 2.0)
	await images(30)
	await photo("porte_fermee")
	P.bot = false
	for i in 120:
		P.cmd_tourne = 0.0
		P.cmd_vise = porte + Vector2(0, -400)
		P.cmd_nitro = true
		P.cab.hp = P.cab.maxi
		P.maj(1.0 / 30.0)
	ok(P.cab.p.y > porte.y + 20.0 and j.P == P, "impossible de repasser la porte")
	# la mission
	P.encaisse(P.rem[0], 500)
	ok(P.missions.gens == 15, "un wagon en panne : 5 passagers sautent")
	var z := P.missions.zone()
	P.ens.clear()
	va(Vector2(z.x, z.y))
	P.ici = Carte.case_de(P.cab.p)
	P.missions.maj(0.1)
	ok(P.missions.trouves.has("port_sec") and j.garage.connus.has("port_sec"), "Port-Sec est découvert, pour toujours")
	ok(P.gems.any(func(g): return g.k == "caisse"), "un nouvel endroit donne une caisse")
	P.cab.v = 0
	await images(30)
	await photo("port_sec")
	P.gems.clear()
	P.attente = 0
	P.coffre = 0
	P.mode = "jeu"
	j.ui.montre("")
	P.missions.maj(1.3)
	ok(P.missions.active == "" and j.garage.mission == "" and not P.rem.any(func(s): return s.special), "arrivés à Port-Sec : mission réussie, les wagons sont vides")
	ok(P.rem.any(func(s): return s.id == "fla") and j.garage.acquis.has("fla"), "le lance-flammes rejoint tout de suite le convoi, et reste gagné")
	P.gems.clear()
	P.ens.clear()
	for i in 200:
		if P.mode == "choix": P.attente = 0; P.coffre = 0; P.mode = "jeu"; j.ui.montre("")
		if P.mode == "parle": break
		P.cab.hp = P.cab.maxi
		await images(2)
	ok(P.mode == "parle" and j.ui.parole.lieu.text == "Par radio" and j.ui.parole.phrases == j.texte.arme, "Chalumeau appelle par radio")
	await images(50)
	await photo("radio")
	await _suite()
	await clique(j.ui.parole.reponses.get_child(0))
	ok(P.mode == "jeu" and P.missions.resume()[0] == "Survis !", "le voyage continue")
	# les trouvailles
	P.bot = true
	for id in Trouvailles.SORTES:
		var q: Dictionary = P.missions.petites.liste.filter(func(x): return x.id == id)[0]
		P.ens.clear()
		P.gems.clear()
		P.cab.hp = 60.0
		var avant := {"dmg": P.m.dmg, "argent": P.argent, "n": P.rem.size(), "brume": P.brume.size()}
		va(q.p + Vector2(0, 60), -PI / 2.0)
		P.ici = Carte.case_de(P.cab.p)
		q.vu = false
		P.missions.maj(0.01)
		P.cam = P.cab.p
		P.cab.v = 0.0
		await images(3)
		P.cam = P.cab.p
		await images(3)
		P.cam = q.p
		await photo("t_" + id)
		for i in 10: P.missions.petites.maj(0.2)
		var bon: bool = {"cache": P.gems.size() >= 2, "citerne": P.cab.hp == P.cab.maxi, "radio": P.brume.size() > avant.brume and P.missions.ecartes.size() == 1, "convoi": P.rem.size() == avant.n + 1, "autel": P.m.dmg > avant.dmg and P.pacte > 0.0, "tresor": P.argent > avant.argent + 79}[id]
		ok(q.fait and bon and j.garage.connus.has(id), Trouvailles.SORTES[id].nom)
		if P.mode == "choix": P.attente = 0; P.coffre = 0; P.mode = "jeu"; j.ui.montre("")
	P.ens.clear()
	await touche(KEY_TAB)
	await images(4)
	await photo("plan2")
	await touche(KEY_TAB)
	P.cab.hp = 1
	P.sh = 0
	P.t = 200.0
	P.encaisse(P.cab, 50)
	await passe(6.0)
	ok(P.mode == "fin" and absf(j.garage.survie - P.t) < 1.0 and j.garage.acquis.has("fla"), "convoi détruit : le record de survie est noté, les armes gagnées restent")
	await images(5)
	await photo("fin")
	var graine: int = P.terrain.graine
	j._action("repartir")
	await images(4)
	P = j.P
	ok(P.mode == "choix" and P.aventure and P.terrain.graine != graine and P.rem.is_empty() and P.brume.size() < 40, "on repart de zéro, dans un désert tout neuf")
	await get_tree().create_timer(0.3).timeout
	await touche(KEY_1)
	await images(4)
	await touche(KEY_ESCAPE)
	await images(4)
	await photo("pause")
	j._action("hub")
	await images(4)
	ok(j.P.hub != null and j.P.rem.is_empty(), "abandonner ramène au hub, sans wagon")


func _lieux() -> void:
	pret()
	for id in o.get("ids", ",".join(Lieux.ENDROITS.keys())).split(","):
		for m in Lieux.TOUS:
			if Lieux.TOUS[m].ou == id: j.garage.mission = m
		j.garage.remorque = "gat"
		j._pars()
		await images(3)
		var P: Partie = j.P
		var c: Vector2 = Lieux.centre(id) if Lieux.ENDROITS.has(id) else (P.terrain as Carte).portes[Lieux.BOUTS[int(id)]]
		for x in range(-3, 4):
			for y in range(-3, 4): P.brume[Carte.sous_case(c) + Vector2i(x, y)] = true
		va(c + Vector2(30, 300), -PI / 2.0)
		P.ici = Carte.case_de(P.cab.p)
		P.missions.trouves[id] = true
		await images(4)
		P.cab.v = 0
		P.cam = c + Vector2(0, 60)
		j.rendu.zoom = 0.8
		var fin := Time.get_ticks_msec() + 3600
		while Time.get_ticks_msec() < fin:
			P.cab.hp = P.cab.maxi
			P.ens.clear()
			P.cab.v = 0
			P.cam = c + Vector2(0, 60)
			await images(1)
		await photo("lieu_" + id)
		j.garage.mission = ""


## Ferme les choix d'amélioration, pour voir le jeu.
func _sans_choix() -> void:
	j.P.attente = 0
	j.P.coffre = 0
	j.P.xp = 0
	if j.P.mode == "choix":
		j.P.mode = "jeu"
		j.ui.montre("")


func _abat(P: Partie) -> void:
	for i in 10:
		if P.boss.is_empty(): break
		for s in P.boss.segs.duplicate(): if not s.mort: P.blesse(s, 999999, "gun")
		if not P.boss.is_empty(): P.blesse(P.boss.head, 999999, "gun")


func _ia() -> void:
	pret()
	j.garage.remorque = "gat"
	j._pars()
	await images(10)
	var P: Partie = j.P
	P.ajoute("can", 2, true)
	P.m.dmg += 0.2
	P.t = 100.0
	var k: Carte = P.terrain
	var c: Vector2 = k.portes[Lieux.BOUTS[k.ia]]
	va(c + Vector2(0, 470), -PI / 2.0)
	P.ici = Carte.case_de(P.cab.p)
	await images(30)
	ok(P.missions.trouves.has("bout%d" % k.ia), "au bout de la bonne route, on découvre la porte de l'IA")
	await photo("porte_ia")
	va(c + Vector2(0, 170), -PI / 2.0)
	await images(6)
	ok(j.P.mode == "sortie" and j.ui.ecrans.sortie.visible, "devant la porte, on peut appeler le Léviathan")
	await photo("ia_question")
	await touche(KEY_ESCAPE)
	await images(3)
	ok(j.P.mode == "jeu" and j.P == P, "Échap : pas encore")
	va(c + Vector2(0, 600), PI / 2.0)
	await images(4)
	va(c + Vector2(0, 170), -PI / 2.0)
	await images(6)
	await clique(j.ui.ecrans.sortie.find_children("*", "Button", true, false)[0])
	await images(4)
	ok(j.P == P and P.rem.size() == 2, "on reste dans le désert, avec notre convoi")
	for i in 60:
		P.cab.hp = P.cab.maxi
		await passe(0.1)
		if P.mode == "choix": j._prend(0)
		if not P.boss.is_empty(): break
	ok(not P.boss.is_empty() and P.boss.segs.size() == 5, "le Léviathan arrive sans attendre")
	# on se met dans un endroit dégagé pour la photo
	for i in 120:
		P.cab.hp = P.cab.maxi
		for s in P.rem: s.hp = s.maxi
		P.attente = 0
		await passe(0.1)
		_sans_choix()
		if P.boss.head.p.distance_to(P.cab.p) < 330.0: break
	_sans_choix()
	await images(3)
	await photo("combat")
	var dur: float = P.durete()
	var t: float = P.t
	_abat(P)
	ok(P.boss.is_empty() and P.cycle == 1 and not P.fin and P.mode != "fin", "il est détruit, et le voyage continue")
	ok(j.garage.victoires == 1 and P.gems.filter(func(g): return g.k == "caisse").size() == 4, "on gagne la carte suivante, et quatre caisses")
	ok(P.durete() > dur * 1.55 and P.foule() > 1.2 and P.force() > 1.3, "les ennemis sont plus nombreux, plus solides et plus forts")
	ok(absf(P.hostiles.boss_t - t - Reglages.BOSS_PAUSE) < 1.0, "un autre Léviathan se prépare")
	_sans_choix()
	P.gems = P.gems.filter(func(g): return g.k == "caisse")
	await images(25)
	await photo("abattu")
	P.gems.clear()
	_sans_choix()
	P.t = P.hostiles.boss_t - 29.9
	await images(20)
	ok(P.hostiles.gronde, "le sol tremble avant son retour")
	await photo("tremble")
	P.t = P.hostiles.boss_t + 0.1
	P.attente = 0
	P.coffre = 0
	if P.mode == "choix": P.mode = "jeu"; j.ui.montre("")
	await passe(0.2)
	ok(not P.boss.is_empty() and P.boss.segs.size() == 6 and P.boss.head.maxi > 2300.0 * 2.8 * 1.8, "il revient avec un wagon de plus, et presque deux fois plus solide")
	await images(10)
	await photo("retour")
	# à la sortie du hub, la carte suivante est fermée
	j.hub()
	await images(5)
	va(j.P.hub.sortie + Vector2(0, -60), PI / 2.0)
	await images(12)
	ok(j.P.mode == "sortie" and j.ui.ecrans.cartes.visible, "la grande porte demande où aller")
	var b: Array = j.ui.ecrans.cartes.find_children("*", "Button", true, false)
	ok(b[1].disabled and b[1].text == "Indisponible dans la démo", "la nouvelle carte est fermée dans la démo")
	await images(20)
	await photo("cartes_gagnee")
	# une route coupée
	j.garage.remorque = "gat"
	j._pars()
	await images(3)
	k = j.P.terrain
	c = k.portes[Lieux.BOUTS[(k.ia + 1) % 3]]
	va(c + Vector2(0, 430), -PI / 2.0)
	j.P.ici = Carte.case_de(j.P.cab.p)
	await images(30)
	ok(j.P.gems.filter(func(g): return g.k == "caisse").size() + j.P.coffre > 0, "un cul-de-sac a quand même deux caisses")
	await photo("cul_de_sac")
