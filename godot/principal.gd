extends Node3D
## Écran principal : relie la partie, l'affichage, l'interface, le son et les commandes.

const RECORD := "user://record.json"

var P: Partie
var rendu := Rendu.new()
var ui := Interface.new()
var sons := Sons.new()
var cartes: Array[Dictionary] = []
var physique := false
var souris := false
var clic := false
var essai := false              # vrai dans les essais : ne touche pas au record
var garage := Garage.new()
var verse := 0                 # argent de cette partie déjà mis de côté
var aventure := false
var qui := ""                  # le personnage qui nous parle
var texte := {}                # ce qu'il dit (hub)
var posees := []               # les questions déjà posées
var suites: Array[Callable] = []         # ce que fait chaque réponse
@export var au_hub := false    # commence tout de suite dans le hub (bouton « Essayer » de l'éditeur)
var record := {"t": 0.0, "k": 0, "b": false}


func _ready() -> void:
	randomize()
	add_child(rendu)
	add_child(ui)
	add_child(sons)
	ui.demande.connect(_action)
	ui.carte_prise.connect(_prend)
	ui.dessus.R = rendu
	if FileAccess.file_exists(RECORD):
		var r = JSON.parse_string(FileAccess.get_file_as_string(RECORD))
		if r is Dictionary: record.merge(r, true)
	ui.parole.choisi.connect(_reponse)
	garage.charge()
	if au_hub: hub()
	else: menu()


## Met de côté l'argent gagné, même si on abandonne.
func _met_de_cote() -> void:
	if P == null: return
	garage.gagne(int(P.argent) - verse)
	verse = int(P.argent)


func _nouvelle(mode: String) -> void:
	_met_de_cote()
	if P: P.libere()
	P = Partie.new(mode if mode != "hub" else "jeu", physique and mode != "hub", aventure and mode == "jeu", mode == "hub")
	verse = 0
	if P.hub:
		P.boost = garage.boost
		P.hub.ouvre(garage.cassees)
		P.pose_camion(P.hub.reprise if garage.boost and P.hub.reprise != Vector3.INF else P.hub.depart)
		P.barre_cassee.connect(_barre_cassee)
	if mode != "menu": garage.equipe(P)
	P.son.connect(func(n, v): if P.mode != "menu": sons.joue(n, v))
	P.banniere.connect(func(t: String, s: String) -> void: ui.annonce(t, s, P.hub != null))
	P.choix_a_faire.connect(ouvre_choix)
	P.finie.connect(_finie)
	P.rencontre.connect(_rencontre)
	P.sort_du_hub.connect(_porte)
	rendu.branche(P)
	ui.dessus.P = P
	ui.plan.P = P
	ui.cle_convoi = ""


func menu() -> void:
	_nouvelle("menu")
	ui.montre("menu")
	ui.txt.phys.text = "Physique : " + ("oui" if physique else "non")
	ui.txt.recom.text = "Recommencer à zéro"
	ui.txt.record.text = "%d pièces" % garage.argent + ("      Record : %s, %d épaves%s" % [Outil.duree(record.t), record.k, ", Léviathan abattu" if record.b else ""] if record.t > 0 else "")


## Le hub : le petit désert où habitent les gens.
func hub() -> void:
	aventure = false
	_nouvelle("hub")
	P.paye = false
	if garage.remorque != "": P.ajoute(garage.remorque, P.m.lv, true)
	ui.dessus.noms.clear()
	for id in P.hub.gens: ui.dessus.noms[id] = Dialogues.de(P.hub.gens[id].gens).nom
	clic = false
	ui.montre("")
	if garage.boost: ui.annonce("Le hub", "Arrête-toi près des gens pour leur parler")
	else: ui.annonce("En panne ou presque", "Suis la route : il y a un garage pas loin")


## Les planches ont cédé : on s'en souvient.
func _barre_cassee(cle: String) -> void:
	var etait_la := P.hub.barriere() == "" and not garage.cassees.has("ouvert")
	garage.cassees.append(cle)
	if etait_la:
		garage.cassees.append("ouvert")
		ui.annonce("La voie est libre !", "Va voir les gens, ou file vers la grande porte")
	garage.ecrit()


## Parler à quelqu'un du hub.
func _aborde(id: String) -> void:
	if P.hub == null or P.mode != "jeu" or id == "": return
	qui = id
	posees = []
	P.mode = "parle"
	P.cab.v = 0.0
	sons.joue("choix")
	texte = Dialogues.de(P.hub.gens[id].gens)
	ui.parole.ouvre(P.hub.gens[id].gens, texte.nom, texte.lieu)
	ui.montre("parle")
	_dit(texte.bonjour)


## Il dit ses phrases, puis on peut poser une question, prendre son arme ou partir.
func _dit(l: Array, montre := "", legende := "") -> void:
	var r := []
	suites = []
	for q in texte.questions:
		if q[0] in posees: continue
		r.append(q[0])
		suites.append(func():
			posees.append(q[0])
			_dit(q[1]))
	var fort := r.size()
	if qui == Hub.MECANO:
		r.append("Améliore mon camion" if garage.boost else "Tu peux réparer mon camion ?")
		suites.append(_ouvre_garage if garage.boost else _prend_boost)
	elif garage.remorque != qui:
		r.append(("Je pars avec : " if P.acquis.has(qui) else "Tu me donnes ton arme ? ") + Reglages.REM[qui].nom)
		suites.append(_prend_arme)
	r.append("Au revoir")
	suites.append(func():
		suites = [_ferme]
		if texte["au revoir"].is_empty(): _ferme()
		else: ui.parole.parle(texte["au revoir"], ["Partir"]))
	ui.parole.parle(l, r, montre, legende, fort)


## Le mécano répare le camion et pose le boost.
func _prend_boost() -> void:
	garage.boost = true
	garage.ecrit()
	P.boost = true
	P.nitro = 1.0
	P.anneau(P.cab.p, 20, 150, 0.6, "ffd84a")
	P.etincelles(P.cab.p, 30)
	sons.joue("niveau")
	_dit(texte.boost, "i_nit", "Tu reçois")


## Chez le mécano : on achète des améliorations.
func _ouvre_garage() -> void:
	P.mode = "garage"
	P.cab.v = 0.0
	ui.remplit_garage(garage)
	ui.montre("garage")


func _sors_garage() -> void:
	garage.equipe(P)
	P.etincelles(P.cab.p, 16)
	_ferme()


func _prend_arme() -> void:
	var neuf: bool = not P.acquis.has(qui)
	P.acquis[qui] = true
	garage.remorque = qui
	garage.debloque(qui)
	P.rem.clear()
	P.ajoute(qui, P.m.lv, true)
	sons.joue("niveau")
	_dit(texte.arme if neuf else ["C'est accroché !"], qui, "Tu reçois" if neuf else "Accroché à ton camion")


func _ferme() -> void:
	P.mode = "jeu"
	clic = false
	ui.montre("")


func _reponse(i: int) -> void:
	if P.mode != "parle": return
	if P.hub:
		sons.joue("choix")
		if i < suites.size(): suites[i].call()
	else: _repond(i == 0)


## La porte du hub.
func _porte() -> void:
	P.mode = "sortie"
	sons.joue("choix")
	ui.ouvre_sortie(garage.remorque)


## On reste : le camion fait demi-tour.
func _reste() -> void:
	P.cab.a = (P.hub.taille() / 2.0 - P.cab.p).angle()
	P.cab.v = 0.0
	P.dehors = true
	_ferme()


func lance(vers_boss := false, en_aventure := false, avec := "") -> void:
	aventure = en_aventure
	_nouvelle("jeu")
	if vers_boss:
		P.paye = false
		P.t = Reglages.TBOSS - 6
		P.hostiles.evt = 6
		P.lvl = 12
		P.attente = 11
		P.m.dmg = 1.15
		P.cab.maxi += 40
		P.cab.hp = P.cab.maxi
		P.direct = true
	if avec != "":               # on arrive du hub, le wagon est déjà choisi
		P.ajoute(avec, P.m.lv, true)
		clic = false
		ui.montre("")
		if P.aventure: ui.annonce("Case " + Carte.nom(P.ici), "Suis la flèche bleue : quelqu'un a besoin de toi")
		return
	P.depart = true
	ouvre_choix()


func ouvre_choix() -> void:
	if P.mode == "jeu" and not P.depart: sons.joue("niveau")
	P.mode = "choix"
	cartes = Choix.propose(P)
	ui.ouvre_choix(P, cartes)


func _prend(i: int) -> void:
	if P.mode != "choix" or i >= cartes.size() or Time.get_ticks_msec() - ui.t_ouvert < 220: return   # évite le clic accidentel
	cartes[i].f.call()
	sons.joue("choix")
	if P.depart: P.depart = false
	elif P.attente > 0: P.attente -= 1
	else: P.coffre -= 1
	if P.attente > 0 or P.coffre > 0:
		ouvre_choix()
		return
	P.direct = false
	P.mode = "jeu"
	clic = false
	ui.montre("")
	if P.aventure and P.t <= 0.0: ui.annonce("Case " + Carte.nom(P.ici), "Suis la flèche bleue : quelqu'un a besoin de toi")


func _finie() -> void:
	_met_de_cote()
	var mieux: bool = not P.aventure and (P.t > record.t or (P.gagne and not record.b))
	if mieux and not essai:
		record = {"t": maxf(P.t, record.t), "k": maxi(P.kills, record.k), "b": P.gagne or record.b}
		var f := FileAccess.open(RECORD, FileAccess.WRITE)
		if f: f.store_string(JSON.stringify(record))
	ui.ouvre_fin(P, mieux, garage.argent)


func pause(v: bool) -> void:
	if v and P.mode == "jeu" and not P.fin:
		P.mode = "pause"
		ui.montre("pause")
	elif not v and P.mode == "pause":
		P.mode = "jeu"
		ui.montre("")


## Quelqu'un veut nous parler : le jeu attend la réponse.
func _rencontre(id: String) -> void:
	qui = id
	P.mode = "parle"
	sons.joue("choix")
	ui.ouvre_parle(P, id)


func _repond(oui: bool) -> void:
	if P.mode != "parle" or Time.get_ticks_msec() - ui.t_ouvert < 220: return
	P.mode = "jeu"
	clic = false
	ui.montre("")
	if P.missions.etat[qui] == Missions.A_RENDRE:
		P.missions.recompense()
		garage.debloque(qui)
		sons.joue("niveau")
	elif oui:
		P.missions.accepte(qui)
		ui.annonce(Lieux.TOUS[qui].nom, Lieux.TOUS[qui].but)
		sons.joue("choix")


## La carte de l'aventure, ouverte et fermée par la même touche.
func carte() -> void:
	if P.mode == "jeu" and P.aventure and not P.fin:
		P.mode = "pause"
		ui.montre("carte")
	elif ui.ecrans.carte.visible: pause(false)


func _action(a: String) -> void:
	if a.begins_with("achat_"):
		if garage.achete(a.substr(6)): sons.joue("niveau")
		ui.remplit_garage(garage)
		return
	match a:
		"jouer": lance()
		"aventure", "hub": hub()
		"parler": _aborde(P.proche)
		"route_hub": lance(false, false, garage.remorque)
		"desert_hub": lance(false, true, garage.remorque)
		"rester": _reste()
		"repartir": lance(false, P.aventure)
		"carte": carte()
		"garage":                      # il est dans le hub, chez le mécano
			hub()
			if garage.boost: _ouvre_garage()
		"sors_garage": _sors_garage()
		"recommence":
			if ui.txt.recom.text.begins_with("Tout"):
				garage.recommence()
				menu()
			else: ui.txt.recom.text = "Tout effacer ? Clique encore"
		"boss": lance(true)
		"menu": menu()
		"editeur": get_tree().change_scene_to_file("res://atelier/editeur_hub.tscn")
		"sortir": get_tree().quit()
		"pause": pause(true)
		"reprendre": pause(false)
		"suite":
			P.continue_sans_fin()
			ui.montre("")
		"relancer":
			if P.relances > 0:
				P.relances -= 1
				ouvre_choix()
		"physique":
			physique = not physique
			ui.txt.phys.text = "Physique : " + ("oui" if physique else "non")
		"son":
			sons.muet = not sons.muet
			ui.txt.son.text = "Son : " + ("non" if sons.muet else "oui")


func _exit_tree() -> void:
	_met_de_cote()
	if P: P.libere()


func _notification(q: int) -> void:
	if q == NOTIFICATION_APPLICATION_FOCUS_OUT and P and not essai:
		clic = false
		pause(true)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.relative.length() > 1.5:
		souris = true
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		clic = e.pressed and P.mode == "jeu"
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE, KEY_P:
				if P.mode == "parle":
					if P.hub: _ferme()
					else: _repond(false)
				elif P.mode == "sortie": _reste()
				elif P.mode == "garage": _sors_garage()
				else: pause(P.mode != "pause")
			KEY_ENTER, KEY_KP_ENTER, KEY_E:
				if P.mode == "parle": ui.parole.avance()
				elif P.hub: _aborde(P.proche)
			KEY_F11: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
			KEY_TAB: carte()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9: _numero(e.physical_keycode - KEY_1)
			KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5: _numero(e.physical_keycode - KEY_KP_1)
		if e.keycode == KEY_M: _action("son")


## Une touche de chiffre : la réponse d'un dialogue, ou une carte.
func _numero(i: int) -> void:
	if P.mode == "parle": ui.parole.repond(i)
	else: _prend(i)


func _touche(l: Array) -> bool:
	return l.any(func(k): return Input.is_physical_key_pressed(k))


func _commandes() -> void:
	var g := _touche([KEY_A, KEY_LEFT])
	var d := _touche([KEY_D, KEY_RIGHT])
	if g or d: souris = false
	P.cmd_tourne = float(d) - float(g)
	P.cmd_vise = rendu.au_sol(get_viewport().get_mouse_position()) if souris else Vector2.INF
	P.cmd_frein = _touche([KEY_S, KEY_DOWN])
	P.cmd_nitro = clic or _touche([KEY_SPACE, KEY_SHIFT, KEY_W, KEY_UP])


func _process(dt: float) -> void:
	dt = minf(dt, 0.033)
	avance(dt)


func avance(dt: float) -> void:
	if P.mode == "jeu" or P.mode == "menu":
		if P.mode == "jeu" and not P.bot: _commandes()
		P.maj(dt)
	rendu.maj(dt if P.mode in ["jeu", "menu"] else 0.0)
	ui.maj(P, dt)
	sons.suit(P, dt)
