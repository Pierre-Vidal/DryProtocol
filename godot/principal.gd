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
var manette := Manette.new()
var verse := 0                 # argent de cette partie déjà mis de côté
var aventure := false
var qui := ""                  # le personnage qui nous parle
var texte := {}                # ce qu'il dit (hub)
var posees := []               # les questions déjà posées
var suites: Array[Callable] = []         # ce que fait chaque réponse
var appel := ""                # la personne qui va nous appeler par radio, et dans combien de temps
var appel_t := 0.0
var film := {}                 # l'arrivée dans la tempête : {l : points à suivre, i, t, dit}
@export var au_hub := false    # commence tout de suite dans le hub (bouton « Essayer » de l'éditeur)
var record := {"t": 0.0, "k": 0, "b": false}


func _ready() -> void:
	randomize()
	get_window().title = "Dry Protocol"
	add_child(rendu)
	add_child(ui)
	add_child(sons)
	manette.ui = ui
	manette.appui.connect(_bouton)
	manette.change.connect(func(): ui.touches(P))
	manette.perdue.connect(func(): pause(true))
	add_child(manette)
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


func _nouvelle(mode: String, carte_hub := Hub.FICHIER) -> void:
	_met_de_cote()
	if P: P.libere()
	film = {}
	var grande := aventure and mode == "jeu"
	P = Partie.new(mode if mode != "hub" else "jeu", physique and mode != "hub", grande, mode == "hub", -1, carte_hub)
	verse = 0
	appel = ""
	P.decouvertes = garage.connus
	ui.survie_max = garage.survie
	if grande:
		P.boss_abattu.connect(_boss_abattu)
		P.missions.reussie.connect(_gagne_arme)
	if P.hub:
		P.boost = garage.boost
		P.hub.ouvre(garage.cassees)
		if garage.cassees.has("ouvert") and P.hub.barriere() != "": P.hub.casse(P.hub.barriere())      # la carte a changé depuis
		P.mission = garage.mission
		P.pose_camion(P.hub.reprise if garage.boost and P.hub.reprise != Vector3.INF else P.hub.depart)
		P.barre_cassee.connect(_barre_cassee)
	if mode != "menu": garage.equipe(P)
	P.son.connect(func(n, v): if P.mode != "menu": sons.joue(n, v))
	P.banniere.connect(func(t: String, s: String) -> void: ui.annonce(t, s, P.hub != null))
	P.choix_a_faire.connect(ouvre_choix)
	P.finie.connect(_finie)
	P.sort_du_hub.connect(_porte)
	if P.essaim: P.essaim.lamine.connect(hub, CONNECT_DEFERRED)
	rendu.branche(P)
	ui.dessus.P = P
	ui.plan.P = P
	ui.petit.P = P
	ui.cle_convoi = ""


func menu() -> void:
	_nouvelle("menu")
	ui.montre("menu")
	ui.txt.phys.text = "Physique : " + ("oui" if physique else "non")
	ui.txt.recom.text = "Recommencer à zéro"
	ui.txt.record.text = "%d pièces" % garage.argent + ("      Survie : %s, %d découvertes sur %d" % [Outil.duree(garage.survie), garage.connus.size(), Garage.tout().size()] if garage.survie > 0.0 else "") + ("      Partie rapide : %s, %d épaves%s" % [Outil.duree(record.t), record.k, ", Léviathan abattu" if record.b else ""] if record.t > 0 else "")


## Le hub : le petit désert où habitent les gens. Le camion y roule toujours seul, ses wagons attendent à la grande porte.
func hub() -> void:
	aventure = false
	if not garage.intro:
		_arrivee()
		return
	_nouvelle("hub")
	P.paye = false
	_gare_wagons()
	ui.dessus.noms.clear()
	for id in P.hub.gens: ui.dessus.noms[id] = Dialogues.de(P.hub.gens[id].gens).nom
	clic = false
	ui.montre("")
	if garage.boost: ui.annonce("Le hub", "Arrête-toi près des gens pour leur parler")
	else: ui.annonce("En panne ou presque", "Suis la route : il y a un garage pas loin")


## Le premier voyage : une tempête, deux collines, et le hub derrière.
func _arrivee() -> void:
	_nouvelle("hub", "res://hub/arrivee.json")
	P.paye = false
	P.boost = false
	P.film = true
	P.m.spd *= 1.4
	P.tempete = 999.0
	P.temp_v = 1.0
	P.cab.v = 120.0
	film = {"l": [[700, 900], [1500, 1000], [2200, 880], [2900, 850], [3500, 880], [4600, 870]], "i": 0, "t": 0.0, "dit": 0}
	clic = false
	ui.montre("film")


const REPLIQUES := [[0.6, "Trois jours. Trois jours que la tempête ne s'arrête pas."], [5.0, "Le camion tousse. Le réservoir est presque vide."], [9.5, "Là-bas ! Des lampes… Il y a quelqu'un."], [14.0, "Deux collines. Si on passe entre les deux, on est à l'abri."], [18.5, "Tiens bon, vieux camion. Encore un peu."]]


func _film(dt: float) -> void:
	film.t += dt
	if film.has("scene"):
		_scene(dt)
		return
	var l: Array = film.l
	while film.i < l.size() - 1 and P.cab.p.distance_to(Vector2(l[film.i][0], l[film.i][1])) < 220.0: film.i += 1
	P.cmd_tourne = 0.0
	P.cmd_frein = false
	P.cmd_nitro = false
	P.cmd_vise = Vector2(l[film.i][0], l[film.i][1] + 45.0 * sin(film.t * 1.3))
	if film.dit < REPLIQUES.size() and film.t > REPLIQUES[film.dit][0]:
		ui.sous_titre(REPLIQUES[film.dit][1])
		film.dit += 1
	var f := smoothstep(3650.0, 4150.0, P.cab.p.x)      # le sable cache tout, puis on est au hub
	ui.sable.color.a = maxf(f, 1.0 - film.t / 1.4)
	if f >= 1.0 or film.t > 45.0: _fin_film()


func _fin_film() -> void:
	if film.is_empty(): return
	if film.has("scene"):
		_fin_scene()
		return
	garage.intro = true
	garage.ecrit()
	ui.sable.color.a = 1.0
	hub()
	P.temp_v = 1.0


# ---------------- le passage de la grande porte ----------------
## Au hub : les wagons s'accrochent, la porte s'ouvre, et le convoi s'en va dans le couloir.
func _sors() -> void:
	if P.hub == null or P.portail.is_empty():      # un hub sans grande porte : on part tout de suite
		_pars(true)
		return
	sons.joue("choix")
	for s in P.gares:
		P.poussiere(s.p, s.a, 2.0)
		P.ajoute_special(s.id)
	P.gares.clear()
	P.mode = "jeu"
	P.film = true
	P.fantome = true
	P.ouvre_but = 1.0
	film = {"scene": "sortie", "t": 0.0, "dit": 0}
	clic = false
	ui.montre("film")


const PAROLES := {"sortie": [[0.1, "« Ouvrez la porte ! »"], [2.4, "Derrière, plus personne ne viendra t'aider."]], "arrivee": [[0.5, "Le grand désert."], [2.2, "Ce que tu trouves, tu le gardes. Ce que tu perds…"]]}


func _scene(_dt: float) -> void:
	var p: Vector2 = P.portail.p
	var sort: bool = film.scene == "sortie"
	P.cmd_tourne = 0.0
	P.cmd_nitro = false
	P.cmd_frein = false
	P.cmd_vise = p + Vector2(0, 900)
	if sort and P.cab.p.y < p.y - 40.0: P.cmd_vise = p      # il s'aligne sur la porte
	if sort and film.t < 1.0: P.cab.v = minf(P.cab.v, 60.0 * film.t)
	var l: Array = PAROLES[film.scene]
	if film.dit < l.size() and film.t > l[film.dit][0]:
		ui.sous_titre(l[film.dit][1])
		film.dit += 1
	var f := smoothstep(p.y + 170.0, p.y + 400.0, P.cab.p.y)
	ui.sable.color.a = f if sort else 1.0 - film.t / 1.1
	if not sort:                             # la caméra reste devant la porte, pour la voir claquer derrière le dernier wagon
		P.cam = P.cam.lerp(Vector2(p.x, clampf(P.cab.p.y - 60.0, p.y - 60.0, p.y + 190.0)), 0.5)
		if not P.dehors and P.cab.p.y > p.y + 75.0 + (P.rem.size() + 1) * Partie.ECART:      # la place du wagon qu'on va choisir
			P.dehors = true
			P.missions.ferme()
	if film.t > 8.0 or (f >= 1.0 if sort else P.dehors and P.ouvre == 0.0 and P.shake < 3.0): _fin_scene()


func _fin_scene() -> void:
	var fin: Callable = film.get("fin", Callable())
	var sort: bool = film.scene == "sortie"
	film = {}
	P.film = false
	P.fantome = false
	if sort:
		_pars(true)
		return
	if not P.dehors:                           # on a passé la scène : le convoi est déjà dehors
		_place(P.portail.p + Vector2(0, 250.0))
		P.dehors = true
		P.missions.ferme()
	ui.sable.color.a = 0.0
	ui.montre("")
	fin.call()


func _place(p: Vector2) -> void:
	P.pose_camion(Vector3(p.x, p.y, PI / 2.0))
	for s in P.rem:
		s.p = P.pos(s.d)
		s.a = PI / 2.0


## Les wagons de la mission attendent près de la grande porte.
func _gare_wagons() -> void:
	P.gares.clear()
	var l: Array = Lieux.TOUS[garage.mission].get("wagons", []) if garage.mission != "" else []
	var H := P.hub
	if H.sortie == Vector2.INF: return
	for q in l:
		for i in range(1, 400):             # en rangs, de chaque côté de la route
			var p := H.sortie + Vector2((150.0 + 62.0 * ((i - 1) / 2 % 4)) * (1.0 if i % 2 else -1.0), -120.0 - 100.0 * ((i - 1) / 8))
			var libre := P.gares.all(func(s): return s.p.distance_to(p) > 55.0) and P.objets(p, 60.0 + H.rmax).all(func(o): return o.r <= 0.0 or o.p.distance_to(p) > o.r + 34.0)
			for k in 8:
				var u := p + Outil.cap(k * PI / 4.0) * 40.0
				if H.falaise(u.x, u.y) > 0.0: libre = false
			if not libre: continue
			var s := Engin.new()
			s.id = q
			s.p = p
			s.a = PI / 2.0
			s.ta = s.a
			s.special = true
			P.gares.append(s)
			break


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
	elif not P.acquis.has(qui):
		if garage.mission == qui:
			r.append("C'était quoi, ma mission ?")
			suites.append(func(): _dit(texte.rappel if not texte.rappel.is_empty() else texte.mission))
		else:
			r.append("Tu me donnes ton arme ? " + Reglages.REM[qui].nom)
			suites.append(_demande_mission)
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
	_dit(texte.boost.map(func(l): return l.replace("la barre Espace", "la gâchette " + Manette.touche("boost")) if Manette.active else l), "i_nit", "Tu reçois")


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


## Il veut bien donner son arme, mais il faut d'abord lui rendre un service.
func _demande_mission() -> void:
	var l: Array = texte.mission.duplicate()
	if l.is_empty(): l = [Lieux.TOUS[qui].but + "."]
	if garage.mission != "": l.append("(Tu laisseras tomber la mission de %s.)" % Lieux.TOUS[garage.mission].nom)
	suites = [_prend_mission, func(): _dit(["Comme tu veux. Tu sais où me trouver."])]
	ui.parole.parle(l, ["J'accepte la mission", "Plus tard"], qui, "Ta récompense")


func _prend_mission() -> void:
	garage.mission = qui
	garage.ecrit()
	P.mission = qui
	_gare_wagons()
	sons.joue("niveau")
	_ferme()
	ui.annonce("Nouvelle mission", "Passe la grande porte. On ne revient pas : prépare-toi !")


## Mission réussie, en plein désert : l'arme rejoint tout de suite le convoi, et elle est à nous pour toujours.
func _gagne_arme(id: String) -> void:
	P.acquis[id] = true
	garage.mission = ""
	garage.debloque(id)
	P.gagne_argent(Missions.PRIME)
	if P.rem.size() < Reglages.MAXREM: P.ajoute(id, 2)
	else: P.coffre += 1
	appel = id
	appel_t = 2.2


## La personne nous appelle par radio pour nous remercier.
func _appelle() -> void:
	qui = appel
	appel = ""
	P.mode = "parle"
	sons.joue("choix")
	texte = Dialogues.de(Lieux.TOUS[qui].gens)
	ui.parole.ouvre(Lieux.TOUS[qui].gens, texte.nom, "Par radio")
	ui.montre("parle")
	suites = [_ferme]
	ui.parole.parle(texte.arme, ["Merci ! Je continue."], qui, "Ton convoi reçoit")


func _ferme() -> void:
	P.mode = "jeu"
	clic = false
	ui.montre("")


func _reponse(i: int) -> void:
	if P.mode != "parle": return
	sons.joue("choix")
	if i < suites.size(): suites[i].call()


## On passe la grande porte. Derrière, un désert tout neuf à chaque fois, et pas de retour.
func _porte() -> void:
	if not film.is_empty(): _fin_film.call_deferred()
	else: _choisit_carte.call_deferred()


## Devant la grande porte : où va-t-on ? La carte suivante n'est pas dans la démo.
func _choisit_carte() -> void:
	P.mode = "sortie"
	P.cab.v = 0.0
	sons.joue("choix")
	ui.ouvre_cartes(garage)


## scene : on voit le convoi sortir de la grande porte.
func _pars(scene := false) -> void:
	sons.joue("choix")
	aventure = true
	_nouvelle("jeu")
	P.boost = garage.boost
	if garage.mission != "": P.missions.commence(garage.mission)
	clic = false
	ui.montre("")
	ui.sable.color.a = 1.0
	var fin := func():                       # à chaque départ : une première arme, parmi trois tirées au hasard
		P.depart = true
		ouvre_choix()
	if not scene:
		fin.call()
		return
	_place(P.portail.p + Vector2(0, -290))
	P.cab.v = 150.0
	P.film = true
	P.fantome = true
	film = {"scene": "arrivee", "t": 0.0, "dit": 0, "fin": fin}
	ui.montre("film")


func _annonce_depart() -> void:
	if garage.mission != "": ui.annonce("Le grand désert", P.missions.resume()[1])
	else: ui.annonce("Le grand désert", "Survis le plus longtemps possible, et découvre ce qui s'y cache")


func _reste() -> void:
	if P.hub: P.cab.a += PI               # il tourne le dos à la porte
	else:
		P.cab.a = PI / 2.0
		P.cab.p.y += 60.0
	_ferme()


func _boss_abattu() -> void:
	if garage.bat_boss(): ui.annonce("Léviathan abattu", "Tu gagnes une nouvelle carte ! Mais ici, le désert se durcit")


func lance(vers_boss := false) -> void:
	aventure = false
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
	P.depart = true
	ouvre_choix()


func ouvre_choix() -> void:
	if P.mode == "jeu" and not P.depart: sons.joue("niveau")
	P.mode = "choix"
	cartes = Choix.propose(P)
	ui.ouvre_choix(P, cartes, P.relances > 0 and (not P.depart or (P.aventure and Choix.departs(P).size() > 3)))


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
	if P.aventure and P.t <= 0.0: _annonce_depart()


func _finie() -> void:
	_met_de_cote()
	var voyage: bool = P.aventure                 # le convoi est perdu, pas les armes, ni la mission, ni les découvertes
	var mieux: bool = garage.retient(P) if voyage else P.t > record.t or (P.gagne and not record.b)
	if mieux and not voyage and not essai:
		record = {"t": maxf(P.t, record.t), "k": maxi(P.kills, record.k), "b": P.gagne or record.b}
		var f := FileAccess.open(RECORD, FileAccess.WRITE)
		if f: f.store_string(JSON.stringify(record))
	ui.ouvre_fin(P, mieux, garage.argent)


func pause(v: bool) -> void:
	if v and P.mode == "jeu" and not P.fin and film.is_empty():
		P.mode = "pause"
		ui.txt.b_hub.text = "Abandonner et rentrer au hub" if P.aventure else "Retour au hub"
		ui.montre("pause")
	elif not v and P.mode == "pause":
		P.mode = "jeu"
		ui.montre("")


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
		"desert": _sors()
		"rester": _reste()
		"repartir":
			if P.aventure: _pars(true)
			else: lance()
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
			if P.mode == "choix" and ui.txt.relance.visible and Time.get_ticks_msec() - ui.t_ouvert >= 220:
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


## Échap, ou B à la manette : quitte ce qui est ouvert. Faux s'il n'y a rien à quitter.
func _retour() -> bool:
	if not film.is_empty(): _fin_film()
	elif P.mode == "parle": _ferme()
	elif P.mode == "sortie": _reste()
	elif P.mode == "garage": _sors_garage()
	elif P.mode == "pause": pause(false)
	else: return false
	return true


## Un bouton de la manette.
func _bouton(b: int) -> void:
	if P.mode == "choix" and cartes.size() <= 3:      # les cartes sont posées comme les boutons
		match b:
			JOY_BUTTON_X: _prend(0)
			JOY_BUTTON_Y: _prend(1)
			JOY_BUTTON_B: _prend(2)
			JOY_BUTTON_A: _action("relancer")
		return
	match b:
		JOY_BUTTON_A:
			if not film.is_empty(): _fin_film()
			elif P.mode == "jeu":
				if P.hub: _aborde(P.proche)
			elif not manette.valide() and P.mode == "parle": ui.parole.avance()
		JOY_BUTTON_B:
			if P.mode != "jeu" or not film.is_empty(): _retour()
		JOY_BUTTON_START:
			if not _retour(): pause(true)
		JOY_BUTTON_BACK: carte()


func _input(e: InputEvent) -> void:
	if (e is InputEventJoypadButton or e is InputEventJoypadMotion) and not essai and not get_window().has_focus(): return
	if manette.prend(e): get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.relative.length() > 1.5:
		souris = true
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		clic = e.pressed and P.mode == "jeu"
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE, KEY_P:
				if not _retour(): pause(true)
			KEY_ENTER, KEY_KP_ENTER, KEY_E:
				if not film.is_empty(): _fin_film()
				elif P.mode == "parle": ui.parole.avance()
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
	if Manette.active:
		var v := manette.direction()
		souris = false
		clic = false
		P.cmd_tourne = 0.0
		P.cmd_vise = P.cab.p + v * 400.0 if v != Vector2.ZERO else P.cab.p if P.hub else Vector2.INF      # au hub, on lâche le stick pour s'arrêter
		P.cmd_frein = manette.frein()
		P.cmd_nitro = manette.boost()
		return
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
	manette.menu(dt, P.mode != "choix" or cartes.size() > 3)


func avance(dt: float) -> void:
	if P.mode == "jeu" or P.mode == "menu":
		if not film.is_empty(): _film(dt)
		elif P.mode == "jeu" and not P.bot: _commandes()
		P.maj(dt)
		if appel != "":
			appel_t -= dt
			if appel_t <= 0.0 and P.mode == "jeu" and not P.fin: _appelle()
	rendu.maj(dt if P.mode in ["jeu", "menu"] else 0.0)
	ui.maj(P, dt)
	sons.suit(P, dt)
