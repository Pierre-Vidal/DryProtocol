class_name Garage
extends RefCounted
## Ce qui reste d'une partie à l'autre : l'argent, et les améliorations du camion de base.

const FICHIER := "user://garage.json"
# id : nom, effet d'un niveau, modèle montré, niveaux, premier prix, hausse du prix à chaque niveau
const LISTE := {
	"bli": ["Blindage", "Cabine +15 PV", "i_bli", 8, 80, 1.45],
	"v8": ["Moteur", "Vitesse et direction +4 %", "i_v8", 5, 100, 1.6],
	"nit": ["Boost", "Réserve et recharge +15 %", "i_nit", 5, 80, 1.5],
	"gun": ["Canon de toit", "Dégâts du canon +25 %", "i_gun", 6, 90, 1.5],
	"buf": ["Pare-buffle", "Percuter : dégâts +20 %", "i_buf", 5, 70, 1.5],
	"rep": ["Outils", "Répare 0,3 PV par seconde", "i_rep", 5, 110, 1.6],
	"deg": ["Munitions", "Tous les dégâts +5 %", "i_deg", 5, 150, 1.6],
	"mag": ["Aimant", "Ramasse 25 % plus loin", "aim", 4, 60, 1.6],
	"rel": ["Coup de chance", "Une relance de plus", "caisse", 3, 150, 2.0],
	"lv": ["Attelage renforcé", "La première remorque gagne un niveau", "xp5", 2, 300, 2.5],
}

var argent := 0
var niveaux := {}
var acquis := {}               # wagons gagnés en aventure : disponibles dès le départ des parties suivantes
var remorque := ""             # hub : le wagon accroché au camion
var boost := false             # le mécano a posé le boost
var cassees := []              # hub : les barrières de planches déjà cassées
var intro := false             # on a déjà vu l'arrivée dans la tempête
var mission := ""              # la mission prise au hub
var connus := {}               # tout ce qu'on a découvert un jour dans le désert : endroits, trouvailles, "ia"
var survie := 0.0              # le plus long voyage, en secondes
var victoires := 0             # combien de Léviathans on a abattus en tout : le premier donne la carte suivante
var garde := true              # faux dans les essais : rien n'est écrit


func charge() -> void:
	if not FileAccess.file_exists(FICHIER): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(FICHIER))
	if d is Dictionary:
		argent = int(d.get("argent", 0))
		if Reglages.REM.has(d.get("remorque", "")): remorque = d.remorque
		boost = bool(d.get("boost", false))
		cassees = Array(d.get("planches", []))
		intro = bool(d.get("intro", false))
		if Lieux.TOUS.has(d.get("mission", "")): mission = d.mission
		survie = float(d.get("survie", 0.0))
		victoires = int(d.get("victoires", 0))
		for id in Array(d.get("connus", d.monde.get("trouves", []) if d.get("monde") is Dictionary else [])):
			if tout().has(id): connus[id] = true
		for id in d.get("wagons", []):
			if Lieux.TOUS.has(id): acquis[id] = true
		if bool(d.get("faite", false)) and mission != "":      # ancienne sauvegarde : la récompense attendait au hub
			acquis[mission] = true
			mission = ""
		for id in d.get("niveaux", {}):
			if LISTE.has(id): niveaux[id] = clampi(int(d.niveaux[id]), 0, LISTE[id][3])


func ecrit() -> void:
	if not garde: return
	var f := FileAccess.open(FICHIER, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"argent": argent, "niveaux": niveaux, "wagons": acquis.keys(), "remorque": remorque, "boost": boost, "planches": cassees, "intro": intro, "mission": mission, "connus": connus.keys(), "survie": survie, "victoires": victoires}))


## Tout recommencer : plus d'argent, plus d'améliorations, plus de wagons, plus de boost.
func recommence() -> void:
	argent = 0
	niveaux = {}
	acquis = {}
	remorque = ""
	boost = false
	cassees = []
	intro = false
	mission = ""
	connus = {}
	survie = 0.0
	victoires = 0
	ecrit()


func niveau(id: String) -> int:
	return niveaux.get(id, 0)


## Prix du prochain niveau, ou -1 si tout est acheté.
func prix(id: String) -> int:
	var q: Array = LISTE[id]
	return -1 if niveau(id) >= q[3] else roundi(q[4] * pow(q[5], niveau(id)) / 10.0) * 10


func achete(id: String) -> bool:
	var p := prix(id)
	if p < 0 or p > argent: return false
	argent -= p
	niveaux[id] = niveau(id) + 1
	ecrit()
	return true


func gagne(v: int) -> void:
	if v <= 0: return
	argent += v
	ecrit()


func debloque(id: String) -> void:
	acquis[id] = true
	ecrit()


## Tout ce qu'on peut découvrir dans le désert.
static func tout() -> Array:
	return Lieux.ENDROITS.keys() + Trouvailles.SORTES.keys() + ["ia"]


## Un Léviathan est tombé. Vrai si c'est le tout premier.
func bat_boss() -> bool:
	victoires += 1
	ecrit()
	return victoires == 1


## Fin du voyage : garde le record. Vrai s'il est battu.
func retient(P: Partie) -> bool:
	var mieux := P.t > survie
	survie = maxf(P.t, survie)
	ecrit()
	return mieux


## Le wagon choisi au hub, qui attend à la grande porte.
func wagons_gares() -> Array:
	return [[remorque, 1]] if remorque != "" else []


## Prépare le camion d'une nouvelle partie.
func equipe(P: Partie) -> void:
	var m := P.m
	if P.neuf.is_empty(): P.neuf = m.duplicate()
	m.merge(P.neuf, true)          # on repart du camion sans amélioration : on peut acheter pendant la partie
	P.acquis = acquis.duplicate()
	P.cab.maxi = 120.0 + 15.0 * niveau("bli")
	P.cab.hp = P.cab.maxi
	m.spd += 0.04 * niveau("v8")
	m.turn += 0.04 * niveau("v8")
	m.nitro += 0.15 * niveau("nit")
	m.gun += 0.25 * niveau("gun")
	m.ram += 0.2 * niveau("buf")
	m.soin += 0.3 * niveau("rep")
	m.dmg += 0.05 * niveau("deg")
	m.mag += 26.0 * niveau("mag")
	m.lv = 1 + niveau("lv")
	P.relances = 3 + niveau("rel")
	P.base = m.duplicate()
	P.base_maxi = P.cab.maxi
