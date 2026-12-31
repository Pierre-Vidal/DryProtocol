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
	P.encaisse(P.rem[0], 500)
	ok(P.missions.gens == 15, "un wagon en panne : 5 passagers sautent")
	var z := P.missions.zone()
	va(Vector2(z.x, z.y))
	P.ici = Carte.case_de(P.cab.p)
	P.missions.maj(0.1)
	P.cab.v = 0
	await images(30)
	await photo("port_sec")
	P.missions.maj(1.3)
	ok(P.missions.etat == Missions.A_RENDRE and j.garage.faite and not P.rem.any(func(s): return s.special), "arrivés à Port-Sec : mission réussie, les wagons sont vides")
	ok(P.missions.trouves.has("port_sec"), "Port-Sec est découvert")
	P.m.dmg += 0.24
	P.rem[0].lv = 3
	var arme: String = P.rem[0].id
	va((P.terrain as Carte).portes[Carte.DEPART] + Vector2(0, 600), -PI / 2.0)
	P.ens.clear()
	await images(5)
	va((P.terrain as Carte).portes[Carte.DEPART] + Vector2(0, 140), -PI / 2.0)
	P.attente = 0
	await images(8)
	ok(j.P.hub != null and j.P.rem.is_empty() and j.P.gares.size() == 1 and j.P.gares[0].lv == 3, "de retour au hub : le camion est seul, son wagon l'attend à la porte")
	va(j.P.hub.gens.fla.p + Vector2(0, 120))
	await images(6)
	await touche(KEY_E)
	await images(30)
	ok(j.garage.acquis.has("fla") and j.garage.mission == "" and j.ui.parole.phrases == j.texte.arme, "Chalumeau donne le lance-flammes")
	await photo("recompense")
	j._ferme()
	ok(j.P.gares.size() == 2 and j.P.gares[1].id == "fla", "le nouveau wagon rejoint l'autre")
	var brume: int = j.garage.monde.brume.size()
	va(j.P.hub.sortie + Vector2(0, -60), PI / 2.0)
	await images(8)
	P = j.P
	ok(P.aventure and P.mode == "jeu" and P.rem.size() == 2 and P.rem[0].id == arme and P.rem[0].lv == 3 and absf(P.m.dmg - 1.24) < 0.01, "on repart avec le même convoi et ses améliorations")
	ok(P.brume.size() >= brume and P.missions.trouves.has("port_sec"), "la carte déjà découverte est retenue")
	P.cab.hp = 1
	P.sh = 0
	P.encaisse(P.cab, 50)
	await passe(6.0)
	ok(P.mode == "fin" and j.garage.convoi.is_empty() and j.garage.acquis.has("fla"), "convoi détruit : les wagons sont perdus, les armes gagnées restent")
	await images(5)
	await photo("fin")


func _lieux() -> void:
	pret()
	j.garage.convoi = {"wagons": [["gat", 3], ["can", 2], ["fla", 3]]}
	for id in o.get("ids", ",".join(Lieux.ENDROITS.keys())).split(","):
		for m in Lieux.TOUS:
			if Lieux.TOUS[m].ou == id: j.garage.mission = m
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


func _ia() -> void:
	pret()
	j.garage.convoi = {"wagons": [["gat", 3], ["can", 2]], "m": {"dmg": 0.2}}
	j._pars()
	await images(10)
	var P: Partie = j.P
	var k: Carte = P.terrain
	var c: Vector2 = k.portes[Lieux.BOUTS[k.ia]]
	va(c + Vector2(0, 470), -PI / 2.0)
	P.ici = Carte.case_de(P.cab.p)
	await images(30)
	ok(P.missions.trouves.has("bout%d" % k.ia), "au bout de la bonne route, on découvre la porte de l'IA")
	await photo("porte_ia")
	va(c + Vector2(0, 170), -PI / 2.0)
	await images(6)
	ok(j.P.mode == "sortie" and j.ui.ecrans.sortie.visible, "devant la porte, on nous demande si on est prêt")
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
	P = j.P
	ok(P.ia and P.rem.size() == 2 and absf(P.m.dmg - 1.2) < 0.01, "le combat commence avec notre convoi")
	for i in 90:
		P.cab.hp = P.cab.maxi
		await passe(0.1)
		if P.mode == "choix": j._prend(0)
		if not P.boss.is_empty(): break
	ok(not P.boss.is_empty(), "le Léviathan arrive")
	for i in 25:
		P.cab.hp = P.cab.maxi
		await passe(0.1)
		if P.mode == "choix": j._prend(0)
	await photo("combat")
	for i in 10:
		if P.boss.is_empty(): break
		for s in P.boss.segs.duplicate(): if not s.mort: P.blesse(s, 99999, "gun")
		if not P.boss.is_empty(): P.blesse(P.boss.head, 99999, "gun")
	ok(P.gagne, "il est détruit")
	P.attente = 0
	for i in 60:
		await passe(0.2)
		if P.mode == "choix": P.attente = 0; P.coffre = 0; P.mode = "jeu"
		if P.mode == "fin": break
	await images(5)
	ok(P.mode == "fin" and not j.garage.convoi.is_empty(), "écran de victoire")
	await photo("victoire")
	# une route coupée
	j._pars()
	await images(3)
	k = j.P.terrain
	c = k.portes[Lieux.BOUTS[(k.ia + 1) % 3]]
	va(c + Vector2(0, 430), -PI / 2.0)
	j.P.ici = Carte.case_de(j.P.cab.p)
	await images(30)
	ok(j.P.gems.filter(func(g): return g.k == "caisse").size() + j.P.coffre > 0, "un cul-de-sac a quand même deux caisses")
	await photo("cul_de_sac")
