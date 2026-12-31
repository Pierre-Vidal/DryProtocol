@tool
class_name Lieux
extends RefCounted
## L'aventure : ce que demandent les gens du hub (TOUS), et les endroits de la grande carte (ENDROITS).

## Les missions. La clé est le wagon gagné. Ce que dit la personne est dans hub/dialogues (« == mission », « == rappel », « == arme »).
##   gens : modèle du personnage      genre : la sorte de mission (voir missions.gd)      ou : l'endroit où ça se passe
##   n : combien il en faut (ou combien de secondes)      but : ce qui est écrit en haut de l'écran      wagons : ce qu'on doit transporter
const TOUS := {
	"fla": {"gens": "soudeur", "nom": "Chalumeau", "genre": "escorte", "ou": "port_sec", "n": 20, "wagons": ["passagers", "passagers"], "but": "Emmène les familles jusqu'à Port-Sec"},
	"azo": {"gens": "frigo", "nom": "Frigo", "genre": "voleurs", "ou": "usine", "n": 3, "but": "Détruis les voleurs et récupère les bonbonnes"},
	"dro": {"gens": "la_reine", "nom": "La Reine", "genre": "antenne", "ou": "antenne", "n": 35, "but": "Reste près de la grande antenne et protège-la"},
	"sci": {"gens": "punk", "nom": "Crête", "genre": "course", "ou": "arene", "n": 10, "chrono": 35.0, "but": "Passe tous les fanions de l'arène"},
	"tes": {"gens": "volt", "nom": "Volt", "genre": "batterie", "ou": "centrale", "n": 20, "wagons": ["batterie"], "but": "Recharge le wagon batterie à la centrale"},
	"gaz": {"gens": "aviateur", "nom": "Capitaine Moustache", "genre": "pieces", "ou": "cimetiere", "n": 5, "but": "Récupère les hélices dans le cimetière d'avions"},
	"aci": {"gens": "docteur", "nom": "Docteur Fiole", "genre": "cobayes", "ou": "lac", "n": 60, "but": "Détruis des pillards autour du lac d'acide"},
	"bar": {"gens": "baron", "nom": "Le Baron", "genre": "contrat", "ou": "fort", "n": 1, "but": "Trouve le Porte-crânes et détruis-le"},
}

## Les endroits de la grande carte, toujours à la même place.
##   case : colonne et ligne (A1 = 0, 0)      icone : la lettre dessinée sur la carte      soin : on y répare le convoi
##   decor : [modèle, x, y, cap en degrés (0 = tourné vers nous), taille]     autour du milieu de l'endroit, x vers la droite, y vers le bas
const ENDROITS := {
	"port_sec": {"case": Vector2i(2, 4), "nom": "Port-Sec", "icone": "P", "decor": [["panneau_ville", 0, 175, 0, 1.6], ["cargo_avant", -330, -270, 90, 1.7], ["cargo_arriere", -636, -270, 90, 1.7], ["maisona", -60, -340, 0, 2.0], ["maisonb", 140, -360, 0, 2.0], ["maisona", 330, -330, 0, 2.0], ["immeuble", 560, -300, 0, 1.7], ["maisonb", 640, 20, 40, 1.8], ["chateau_d_eau", 420, -120, 0, 2.0],
		["etal", -190, 40, 0, 1.5], ["etal", -330, 60, 0, 1.5], ["etal", 210, 30, 0, 1.5], ["tente", -520, 110, 20, 1.6], ["feu_de_camp", 330, 120, 0, 1.4], ["fanions", 0, -130, 0, 2.0], ["lampadaire", -110, 120, 0, 1.6], ["lampadaire", 110, 120, 0, 1.6], ["moulin", -640, 20, 0, 2.0]]},
	"usine": {"case": Vector2i(2, 1), "nom": "L'usine d'azote", "icone": "U", "decor": [["cuve", -330, -170, 0, 2.0], ["cuve", -120, -210, 0, 2.0], ["cuve", 90, -170, 0, 2.0], ["petit_immeuble", 340, -200, 0, 2.0], ["chateau_d_eau", 520, -90, 0, 2.0], ["bonbonne", -60, 10, 0, 1.8], ["bonbonne", -20, 25, 20, 1.8], ["bonbonne", 40, 5, 340, 1.8], ["mirador", -540, -60, 0, 2.0], ["epave", 260, 90, 50, 1.0], ["baril", 200, -20, 0, 1.0], ["baril", 225, -5, 0, 1.0]]},
	"antenne": {"case": Vector2i(0, 0), "nom": "La grande antenne", "icone": "A", "decor": [["grande_antenne", 0, -60, 0, 2.2], ["antenne", 330, 20, 0, 1.6], ["antenne", -330, 0, 0, 1.6], ["epave", 240, 160, 100, 1.0], ["cactus", -420, 180, 0, 1.4]]},
	"arene": {"case": Vector2i(4, 3), "nom": "L'arène", "icone": "R", "decor": [["chapiteau", -150, -60, 0, 1.9], ["chapiteau", 150, -60, 0, 1.9], ["feu_de_camp", 0, 90, 0, 1.6], ["etendard", -110, 110, 0, 1.8], ["etendard", 110, 110, 0, 1.8], ["mirador", -300, 30, 30, 1.8], ["mirador", 300, 30, 330, 1.8], ["moto", -60, 150, 100, 1.0], ["moto", 60, 150, 260, 1.0], ["fanions", 0, -190, 0, 2.0], ["pneus", -220, 110, 0, 1.5], ["pneus", 220, 110, 0, 1.5]]},
	"centrale": {"case": Vector2i(5, 0), "nom": "La centrale électrique", "icone": "C", "decor": [["centrale", 0, -120, 0, 2.3], ["relais", -330, 20, 0, 1.6], ["relais", 330, 20, 0, 1.6], ["tour_volt", -480, -190, 0, 1.6], ["epave", 260, 150, 20, 1.0]]},
	"cimetiere": {"case": Vector2i(6, 1), "nom": "Le cimetière d'avions", "icone": "V", "decor": [["avion_casse", -360, -210, 25, 1.7], ["avion_casse", 380, -190, 330, 1.7], ["avion_casse", -180, 330, 100, 1.5], ["avion_casse", 330, 360, 260, 1.5], ["hangar", 0, -290, 0, 1.8], ["manche_a_air", 160, -120, 0, 1.6], ["epave", -90, -90, 70, 1.0]]},
	"lac": {"case": Vector2i(3, 5), "nom": "Le lac d'acide", "icone": "L", "decor": [["cuve", -420, -170, 0, 1.7], ["cuve", 430, -190, 0, 1.7], ["petit_immeuble", 0, -330, 0, 1.8], ["mur", -190, -230, 0, 1.4], ["baril", 230, 30, 0, 1.0], ["baril", 250, 45, 0, 1.0], ["os", -170, 160, 40, 1.8], ["os", 260, 190, 200, 1.6], ["arbre", -330, 130, 0, 1.8]]},
	"fort": {"case": Vector2i(7, 4), "nom": "Le fort des Porte-crânes", "icone": "F", "decor": [["mirador", -330, -260, 20, 2.2], ["mirador", 330, -260, 340, 2.2], ["mur", -200, -300, 0, 2.0], ["mur", -75, -300, 0, 2.0], ["mur", 75, -300, 0, 2.0], ["mur", 200, -300, 0, 2.0], ["chapiteau", 0, -170, 0, 2.0], ["tente", -220, -130, 30, 1.8], ["tente", 220, -130, 330, 1.8], ["etendard", -130, 0, 0, 2.0], ["etendard", 130, 0, 0, 2.0], ["os", -90, 60, 0, 2.0], ["os", 90, 60, 180, 2.0], ["feu_de_camp", 0, 20, 0, 1.8]]},
	"station_ouest": {"case": Vector2i(1, 2), "nom": "La station du Vieux Joe", "icone": "+", "soin": true, "decor": [["station", 0, -90, 0, 2.2], ["epave", -330, 60, 40, 1.0], ["chateau_d_eau", 330, -130, 0, 1.8], ["pneus", 230, 20, 0, 1.4], ["cactus", 420, 90, 0, 1.5]]},
	"station_est": {"case": Vector2i(6, 3), "nom": "La dernière station", "icone": "+", "soin": true, "decor": [["station", 0, -90, 0, 2.2], ["epave", 330, 60, 140, 1.0], ["moulin", -350, -130, 0, 2.0], ["pneus", -230, 20, 0, 1.4], ["os", 420, 120, 0, 1.5]]},
	"ruines": {"case": Vector2i(5, 4), "nom": "La ville morte", "icone": "M", "decor": [["immeuble", -430, -260, 0, 2.2], ["immeuble", -120, -330, 10, 2.4], ["petit_immeuble", 170, -290, 0, 2.2], ["immeuble", 460, -230, 350, 2.2], ["petit_immeuble", -520, 90, 0, 2.0], ["petit_immeuble", 540, 120, 0, 2.0], ["gravats", -230, 70, 0, 1.8], ["gravats", 260, 40, 40, 1.8], ["epave", 60, -60, 30, 1.0], ["epave", -90, 120, 110, 1.0], ["lampadaire", -40, -120, 0, 1.6], ["lampadaire", 330, 170, 0, 1.6]]},
	"eoliennes": {"case": Vector2i(3, 0), "nom": "Le champ d'éoliennes", "icone": "E", "decor": [["moulin", -430, -230, 0, 2.6], ["moulin", -210, -110, 0, 2.6], ["moulin", 20, -240, 0, 2.6], ["moulin", 240, -110, 0, 2.6], ["moulin", 460, -230, 0, 2.6], ["maisona", 0, 30, 0, 1.7]]},
	"puits": {"case": Vector2i(7, 0), "nom": "Les puits secs", "icone": "S", "decor": [["derrick", -330, -170, 0, 2.3], ["derrick", 0, -240, 0, 2.3], ["derrick", 330, -170, 0, 2.3], ["cuve", -160, 10, 0, 1.7], ["cuve", 170, 0, 0, 1.7], ["baril", 30, 40, 0, 1.0], ["baril", 50, 55, 0, 1.0], ["baril", 5, 60, 0, 1.0]]},
	"vieux_port": {"case": Vector2i(0, 5), "nom": "Le port englouti", "icone": "B", "decor": [["petrolier_avant", 250, -200, 90, 2.2], ["petrolier_arriere", -146, -200, 90, 2.2], ["cargo_arriere", 520, 160, 40, 1.7], ["gravats", -330, 90, 0, 1.6], ["os", 60, 90, 60, 2.2], ["epave", -120, 110, 0, 1.0]]},
	"bus": {"case": Vector2i(4, 2), "nom": "La casse", "icone": "K", "decor": [["bus", -330, -130, 20, 1.9], ["bus", -190, -190, 340, 1.9], ["epave", 0, -150, 80, 1.6], ["bus", 170, -190, 15, 1.9], ["epave", 290, -90, 140, 1.6], ["bus", -60, 110, 80, 1.7], ["pneus", -190, -40, 0, 2.0], ["pneus", 60, -50, 0, 2.0], ["pneus", 210, -30, 0, 2.0], ["hangar", 0, -340, 0, 1.9], ["mirador", 400, -190, 0, 1.8]]},
	"nomades": {"case": Vector2i(8, 3), "nom": "Le camp des nomades", "icone": "N", "decor": [["tente", -220, -120, 20, 1.8], ["tente", -70, -190, 0, 1.8], ["tente", 100, -180, 340, 1.8], ["tente", 230, -90, 320, 1.8], ["feu_de_camp", 0, -20, 0, 1.7], ["etal", -130, 60, 0, 1.6], ["fanions", 0, -260, 0, 2.0], ["etendard", 170, 50, 0, 1.8]]},
}
## Là où finissent les trois routes. Une seule mène à l'IA : elle est tirée au sort une fois par aventure.
const BOUTS := [Vector2i(8, 0), Vector2i(8, 2), Vector2i(8, 5)]

## Les flaques du lac : [début, fin, demi-largeur], autour du milieu de l'endroit.
const RIGOLES := [[Vector2(-200, -60), Vector2(190, -40), 95.0], [Vector2(-60, 20), Vector2(130, 40), 70.0], [Vector2(-420, 60), Vector2(-250, 0), 26.0], [Vector2(210, -60), Vector2(390, -20), 28.0], [Vector2(330, 210), Vector2(470, 260), 34.0]]
## La vieille piste du cimetière d'avions.
const PISTE := Rect2(-640, -20, 1280, 230)


## « du Baron », « de la Reine », « de Volt »
static func du(nom: String) -> String:
	if nom.begins_with("Le "): return "du " + nom.substr(3)
	if nom.begins_with("Docteur") or nom.begins_with("Capitaine"): return "du " + nom
	return "de " + petit(nom)


## « le Baron », « la Reine », « Volt » : le nom au milieu d'une phrase
static func petit(nom: String) -> String:
	if nom.begins_with("Docteur") or nom.begins_with("Capitaine"): return "le " + nom
	return nom.left(1).to_lower() + nom.substr(1) if nom.begins_with("Le ") or nom.begins_with("La ") else nom


static func centre(id: String) -> Vector2:
	return Carte.coin(ENDROITS[id].case) + Vector2(0.5, 0.44) * Carte.CASE


## L'endroit de cette case, ou "" s'il n'y en a pas.
static func dans(c: Vector2i) -> String:
	for id in ENDROITS:
		if ENDROITS[id].case == c: return id
	return ""
