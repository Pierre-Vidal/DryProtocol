@tool
class_name Lieux
extends RefCounted
## Les gens de l'aventure : où ils habitent, ce qu'ils demandent, et le wagon qu'ils donnent en échange.
## La clé est le wagon gagné. Les places sont en unités de jeu autour du bâtiment : x vers la droite, y vers le bas de l'écran.
##   case : sur la carte (A1 = 0, 0)        gens : modèle du personnage        place : où il attend
##   decor : [modèle, x, y, cap en quarts de tour (1 = face à nous), rayon, dur]     murs : ronds solides [x, y, rayon]
##   genre : la sorte de mission (voir missions.gd)        n : combien il en faut (ou combien de secondes)

const TOUS := {
	"azo": {
		"case": Vector2i(0, 2), "gens": "frigo", "nom": "Frigo", "lieu": "La maison givrée", "place": Vector2(0, 118),
		"genre": "voleurs", "n": 3, "but": "Reprends les bonbonnes aux voleurs, puis rapporte-les à Frigo",
		"bonjour": "Il fait trop chaud… Ma maison, je la refroidis à l'azote. Et ce matin, des motards m'ont volé mes bonbonnes !",
		"demande": "Retrouve les trois voleurs et rapporte-moi mes bonbonnes.",
		"merci": "Aaah… de l'air frais. Tiens, prends mon canon à azote. L'azote ? Il sort d'un tuyau sous la maison. Je n'ai jamais cherché plus loin.",
		"decor": [["givree", 0, 0, 1, 0, 2], ["bonbonne", -78, 78, 1, 7, 2], ["bonbonne", -96, 86, 1, 7, 2], ["epave", 190, 60, 0.6, 22, 1], ["cactus", -170, -80, 0, 0, 0]],
		"murs": [[-24, -10, 32], [24, -10, 32], [-62, -8, 14], [62, -8, 14], [6, 46, 15], [24, 46, 15], [42, 46, 15]],
	},
	"dro": {
		"case": Vector2i(0, 0), "gens": "la_reine", "nom": "La Reine", "lieu": "La Ruche", "place": Vector2(78, 126),
		"genre": "antenne", "n": 35, "but": "Tourne autour de l'antenne et protège-la",
		"bonjour": "Chut… tu les entends ? Mes abeilles. Je les ai construites une par une, et quelqu'un d'autre les commande.",
		"demande": "Reste près de mon antenne pendant 35 secondes, le temps que je les reprenne.",
		"merci": "Elles m'écoutent de nouveau ! Emporte une ruche avec toi : elles te suivront partout.",
		"decor": [["ruche", 0, 0, 1, 0, 2], ["antenne", 330, 170, 1, 18, 2], ["cactus", -230, 90, 0, 0, 0], ["epave", -210, -120, 1.3, 22, 1]],
		"murs": [[-36, -8, 32], [0, -14, 32], [36, -10, 32], [-66, -8, 16], [66, -12, 16], [0, 32, 16]],
	},
	"gaz": {
		"case": Vector2i(4, 0), "gens": "aviateur", "nom": "Capitaine Moustache", "lieu": "L'aérodrome", "place": Vector2(-250, 62),
		"genre": "epaves", "n": 10, "but": "Fonce dans les épaves pour dégager la piste",
		"bonjour": "Mes hommages ! Tu as devant toi le dernier bombardier du désert. Il est plein de gaz, il ronronne… et il ne décolle pas.",
		"demande": "Ma piste est couverte d'épaves. Percute les dix carcasses avec ton camion !",
		"merci": "Magnifique ! Voilà de quoi enfumer tes ennemis. Et garde ta fenêtre fermée, ce violet tache la moustache.",
		"decor": [["bombardier", -430, 230, 4, 0, 2], ["hangar", -120, -70, 1, 0, 2], ["hangar", 40, -70, 1, 0, 2], ["mirador", 250, -90, 1, 26, 2], ["manche_a_air", 420, 50, 1, 8, 2], ["baril", 150, 0, 0, 11, 0], ["baril", 172, 12, 0, 11, 0]],
		"murs": [[-362, 230, 16], [-390, 230, 18], [-420, 230, 18], [-450, 230, 16], [-480, 230, 12], [-506, 230, 10], [-416, 268, 10], [-416, 192, 10], [-398, 246, 14], [-398, 214, 14], [-390, 328, 12], [-390, 132, 12], [-120, -70, 52], [40, -70, 52]],
	},
	"fla": {
		"case": Vector2i(1, 3), "gens": "soudeur", "nom": "Chalumeau", "lieu": "Le cargo échoué", "place": Vector2(20, 112),
		"genre": "toles", "n": 6, "but": "Ramasse les tôles, puis rapporte-les à Chalumeau",
		"bonjour": "Bienvenue à bord ! On est quarante à vivre dans ce cargo. Il rouille plus vite que je ne soude.",
		"demande": "Trouve-moi six paquets de tôles autour d'ici, et je m'occupe de ton convoi.",
		"merci": "Avec ça, on tiendra encore un hiver. Mon lance-flammes est à toi. Vise loin de la barbe !",
		"decor": [["cargo_avant", -95, 0, 2, 0, 2], ["cargo_arriere", 95, 0, 2, 0, 2], ["maisona", -190, 160, 1, 46, 2], ["maisonb", 200, 150, 1, 46, 2], ["tente", 110, 190, 1.2, 24, 2], ["chateau_d_eau", 285, 60, 1, 20, 2], ["epave", -290, 40, 0.4, 22, 1]],
		"murs": [[-179, 0, 18], [-159, 0, 32], [-131, 0, 42], [-95, 0, 45], [-59, 0, 45], [-23, 0, 45], [23, 0, 45], [59, 0, 45], [95, 0, 45], [131, 0, 43], [161, 0, 34], [179, 0, 26], [43, 60, 16], [23, 60, 14]],
	},
	"sci": {
		"case": Vector2i(2, 0), "gens": "punk", "nom": "Crête", "lieu": "Le camp des punks", "place": Vector2(62, 96),
		"genre": "course", "n": 10, "chrono": 35.0, "but": "Passe les fanions avant la fin du chrono",
		"bonjour": "T'as du cran de venir ici. Chez nous, on respecte que ceux qui roulent vite.",
		"demande": "Fais le tour du camp : dix fanions, 35 secondes. Après, on parlera.",
		"merci": "Ha ! Pas mal pour un camion. Prends mes scies. Celui qui te colle de trop près va le regretter.",
		"decor": [["chapiteau", 0, -30, 1, 46, 2], ["tente", -165, -60, 0.6, 24, 2], ["tente", 165, -50, 1.4, 24, 2], ["tente", -190, 70, 0.8, 24, 2], ["tente", 205, 70, 1.2, 24, 2], ["chapiteau", -90, -190, 1, 46, 2], ["chapiteau", 100, -185, 1, 46, 2],
			["feu_de_camp", 0, 96, 1, 14, 2], ["etendard", -72, 40, 1, 6, 2], ["etendard", 72, 40, 1, 6, 2], ["mirador", -270, -170, 1, 24, 2], ["mirador", 270, -170, 1, 24, 2], ["moto", -100, 104, 1.5, 10, 2], ["moto", -74, 122, 1.2, 10, 2], ["moto", 120, 110, 0.7, 10, 2]],
		"murs": [],
	},
	"aci": {
		"case": Vector2i(3, 3), "gens": "docteur", "nom": "Docteur Fiole", "lieu": "La piscine municipale", "place": Vector2(0, 122),
		"genre": "cobayes", "n": 60, "but": "Détruis des ennemis autour de la piscine",
		"bonjour": "Un visiteur ! Entre, entre ! La baignade est interdite, mais regarde comme elle brille !",
		"demande": "Il me faut des cobayes. Attire les pillards ici et détruis-en soixante. Mes rigoles d'acide vont t'aider.",
		"merci": "Quelles données ! Quelle odeur ! Prends mon pulvérisateur, et ne le nettoie jamais avec le doigt.",
		"decor": [["piscine", 0, 0, 1, 0, 2], ["chateau_d_eau", -185, -70, 1, 20, 2], ["mur", -190, 60, 1, 28, 2], ["baril", 140, 80, 0, 11, 0], ["baril", 158, 66, 0, 11, 0], ["baril", 160, 90, 0, 11, 0], ["epave", 230, -90, 0.3, 22, 1]],
		"murs": [[-52, -26, 34], [4, -26, 34], [-52, 16, 34], [4, 16, 34], [-24, -5, 40], [62, -32, 28], [62, 4, 28], [14, 60, 13], [46, 46, 16], [66, 30, 14]],
	},
	"tes": {
		"case": Vector2i(5, 0), "gens": "volt", "nom": "Volt", "lieu": "La tour électrique", "place": Vector2(20, 122),
		"genre": "relais", "n": 3, "but": "Encercle chaque relais avec ta trace",
		"bonjour": "Bzz… pardon. J'habite là-haut, et mes relais sont éteints. Sans courant, moi aussi je m'éteins.",
		"demande": "Trouve mes trois relais et fais une boucle complète autour de chacun, comme une bobine.",
		"merci": "Je me sens… électrique ! Branche cette bobine sur ton convoi, et évite de la toucher.",
		"decor": [["tour_volt", 0, 0, 1, 0, 2], ["cactus", 200, 60, 0, 0, 0], ["epave", -190, 80, 1.6, 22, 1]],
		"murs": [[0, 0, 36], [46, 20, 15], [46, -14, 15], [-46, -16, 15], [0, 34, 16]],
	},
	"bar": {
		"case": Vector2i(5, 3), "gens": "baron", "nom": "Le Baron", "lieu": "Le pétrolier", "place": Vector2(-20, 116),
		"genre": "contrat", "n": 1, "but": "Trouve le Porte-crânes et détruis-le",
		"bonjour": "Tout le pétrole du désert passe par mon navire. Tout… sauf ce qu'un certain Porte-crânes me vole.",
		"demande": "Trouve ce Porte-crânes et détruis-le. Ne me raconte pas comment.",
		"merci": "Les affaires sont les affaires. Un lance-barils, première qualité. Le pétrole est offert par la maison.",
		"decor": [["petrolier_avant", 95, 0, 4, 0, 2], ["petrolier_arriere", -95, 0, 4, 0, 2], ["derrick", -290, -110, 1, 30, 2], ["derrick", 290, -120, 1, 30, 2], ["cuve", 250, 110, 1, 38, 2], ["tente", -190, 150, 1, 24, 2], ["baril", 60, 150, 0, 11, 0], ["baril", 78, 160, 0, 11, 0]],
		"murs": [[179, 0, 18], [159, 0, 32], [131, 0, 42], [95, 0, 45], [59, 0, 45], [23, 0, 45], [-23, 0, 45], [-59, 0, 45], [-95, 0, 45], [-131, 0, 43], [-161, 0, 34], [-179, 0, 26], [-55, 52, 14], [-31, 52, 14]],
	},
}

## La piste d'atterrissage : milieu et demi-tailles, autour du bâtiment de l'aérodrome.
const PISTE := Rect2(-600, 120, 1200, 220)
## Les rigoles d'acide de la piscine : [début, fin, demi-largeur].
const RIGOLES := [[Vector2(-330, 215), Vector2(-60, 175), 20.0], [Vector2(60, 185), Vector2(340, 235), 22.0], [Vector2(130, 10), Vector2(300, -20), 18.0], [Vector2(-150, -160), Vector2(-20, -190), 18.0]]


static func centre(id: String) -> Vector2:
	return Carte.coin(TOUS[id].case) + Vector2(0.5, 0.44) * Carte.CASE


static func place(id: String) -> Vector2:
	return centre(id) + TOUS[id].place


## Le lieu de cette case, ou "" s'il n'y en a pas.
static func dans(c: Vector2i) -> String:
	for id in TOUS:
		if TOUS[id].case == c: return id
	return ""
