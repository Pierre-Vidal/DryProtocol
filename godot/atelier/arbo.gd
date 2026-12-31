@tool
extends RefCounted
## Où ranger chaque modèle dans l'arbre de l'atelier, et sous quel nom l'afficher.

const ORDRE := ["Mes modèles", "Convoi", "Ennemis", "Léviathan", "Zombies", "Lieux", "Personnages", "Vie du hub", "Campement", "Décor", "Objets", "Icônes"]
const RANGS := {"camion": ["Convoi", "Camion"], "ennemis": ["Ennemis"], "boss": ["Léviathan"], "zombies": ["Zombies"], "aventure": ["Campement"], "lieux": ["Lieux"], "gens": ["Personnages"], "vie": ["Vie du hub"],
	"decor": ["Décor"], "objets": ["Objets"], "icones": ["Icônes"]}
const NOMS := {"base": "Base de tous les wagons", "_niveau3": "Blindage niveau 3", "_niveau5": "Blindage niveau 5",
	"cab": "Camion", "tgun": "Canon de toit", "tjeep": "Mitrailleuse de jeep", "kami": "Kamikaze", "mort": "Mortier", "elite": "Élite",
	"bosst": "Tête", "tboss": "Tourelle", "_base": "Base de ses wagons", "bosswg": "Wagon de tir", "bosswm": "Wagon mortier", "bosswf": "Wagon citerne", "bosswn": "Wagon hangar à motos",
	"ruche": "La Ruche", "givree": "Maison givrée", "bombardier": "Bombardier", "cargo_avant": "Cargo, avant", "cargo_arriere": "Cargo, arrière", "petrolier_avant": "Pétrolier, avant", "petrolier_arriere": "Pétrolier, arrière",
	"tour_volt": "Tour électrique", "chateau_d_eau": "Château d'eau", "manche_a_air": "Manche à air", "tole": "Tôles", "etendard": "Étendard", "punk": "Crête, le punk", "soudeur": "Chalumeau, le soudeur", "docteur": "Docteur Fiole", "baron": "Le Baron", "aviateur": "Capitaine Moustache",
	"mecano": "Le Mécano", "garage": "Garage du mécano", "planches": "Planches à casser au boost", "cab0": "Camion du début", "moulin": "Éolienne", "fleche_droite": "Panneau, flèche à droite", "fleche_haut": "Panneau, flèche en haut", "etal": "Étal", "chevre": "Chèvre", "pales": "Pales d'éolienne", "virevoltant": "Boule d'herbe",
	"os": "Ossements", "fut": "Tonneau qui roule", "baril": "Tonneau explosif", "xp1": "Écrou", "xp5": "Gros écrou", "balle_e": "Balle ennemie",
	"i_v8": "Moteur V8", "i_bli": "Blindage", "i_cad": "Explosif", "i_deg": "Obus", "i_por": "Longue-vue", "i_buf": "Bélier", "i_nit": "Boost", "i_cri": "Cible", "i_las": "Lasso",
	"i_pou": "Poussière", "i_gun": "Mitrailleuse", "i_rep": "Soins"}
const ACCENTS := {"a": "à", "chassis": "châssis", "reservoir": "réservoir", "reservoirs": "réservoirs", "cheminee": "cheminée", "cheminees": "cheminées", "lateral": "latéral", "vehicules": "véhicules", "pieces": "pièces",
	"leviathan": "Léviathan", "affut": "affût", "arbalete": "arbalète", "generateur": "générateur", "electronique": "électronique", "energie": "énergie", "desert": "désert", "icones": "icônes",
	"lumieres": "lumières", "details": "détails", "crane": "crâne", "chaine": "chaîne", "pylone": "pylône", "arriere": "arrière", "decor": "décor", "ecrou": "écrou", "epave": "épave",
	"doree": "dorée", "cable": "câble", "tete": "tête", "belier": "bélier", "blindee": "blindée", "elite": "élite", "poussiere": "poussière", "meche": "mèche", "gonfle": "gonflé", "tire": "tiré", "crete": "crête"}


static func joli(n: String) -> String:
	var mots := PackedStringArray()
	for m in n.get_file().trim_prefix("_").split("_", false):
		mots.append(ACCENTS.get(m, m))
	var t := " ".join(mots)
	return t.left(1).to_upper() + t.substr(1)


## [dossiers..., nom] : wagons/fla1 -> ["Convoi", "Wagons armés", "Incendie", "Wagon niveau 1"]
static func chemin(n: String, rec: Dictionary) -> Array:
	var d := n.get_base_dir()
	var t := n.get_file()
	if rec.get(n, {}).get("libre", false):
		return ["Mes modèles", joli(d), rec[n].get("titre", joli(t))]
	if d in ["wagons", "tourelles"]:
		var id := t.left(-1).trim_prefix("t") if d == "tourelles" else t.left(-1)
		if not Reglages.REM.has(id):
			return ["Convoi", "Commun à tous les wagons", NOMS.get(t, joli(t))]
		return ["Convoi", "Wagons armés" if rec.has("tourelles/t" + id + "1") else "Wagons de soutien", Reglages.REM[id].nom, ("Tourelle niveau " if d == "tourelles" else "Wagon niveau ") + t.right(1)]
	var r: Array = RANGS.get(d, [joli(d)]).duplicate()
	if t.begins_with("roc") and t.substr(3).is_valid_int():
		return r + ["Rochers", "Rocher " + str(t.substr(3).to_int() + 1)]
	if not NOMS.has(t) and t.right(1) in ["a", "b", "c"] and (rec.has(d + "/" + t.left(-1) + "b") and rec.has(d + "/" + t.left(-1) + "a")):
		return r + [joli(t.left(-1)) + " " + t.right(1).to_upper()]
	return r + [NOMS.get(t, joli(t))]


## Nom complet, quand il est montré hors de l'arbre.
static func titre(n: String, rec: Dictionary) -> String:
	var c := chemin(n, rec)
	if n.get_base_dir() in ["wagons", "tourelles"] and c.size() == 4:
		return c[2] + ", " + c[3].to_lower()
	return c[-1] + (" du Léviathan" if c[0] == "Léviathan" else "")
