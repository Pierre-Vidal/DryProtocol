@tool
class_name Dialogues
extends RefCounted
## Ce que disent les gens. Un fichier de texte par personnage, dans hub/dialogues : on peut l'écrire dans l'éditeur du hub ou dans n'importe quel éditeur de texte.
##   nom: Frigo                    son nom
##   lieu: La maison givrée        l'endroit où il habite
##   == bonjour                    ses premiers mots, une bulle par ligne
##   == Une question ?             ce qu'on peut lui demander, puis sa réponse (autant de questions qu'on veut)
##   == mission                    ce qu'il demande
##   == rappel                     quand on revient sans avoir fini
##   == arme                       quand on a réussi : il donne son wagon
##   == boost                      le mécano seulement : quand il donne le boost
##   == au revoir                  quand on s'en va

const DOSSIER := "res://hub/dialogues/"
const FIXES := ["bonjour", "mission", "rappel", "arme", "boost", "au revoir"]


static func chemin(qui: String) -> String:
	return DOSSIER + qui + ".txt"


static func brut(qui: String) -> String:
	return FileAccess.get_file_as_string(chemin(qui)) if FileAccess.file_exists(chemin(qui)) else ""


## {nom, lieu, bonjour : [phrases], arme, "au revoir", questions : [[question, [phrases]]]}
static func lis(texte: String, qui := "") -> Dictionary:
	var d := {"nom": qui.capitalize(), "lieu": "", "bonjour": [], "mission": [], "rappel": [], "arme": [], "boost": [], "au revoir": [], "questions": []}
	var ici: Array = []
	for l in texte.replace("\r", "").split("\n"):
		l = l.strip_edges()
		if l == "": continue
		if l.begins_with("=="):
			var t := l.lstrip("= ").strip_edges()
			ici = []
			if t.to_lower() in FIXES: d[t.to_lower()] = ici
			elif t != "": d.questions.append([t, ici])
		elif l.begins_with("nom:"): d.nom = l.substr(4).strip_edges()
		elif l.begins_with("lieu:"): d.lieu = l.substr(5).strip_edges()
		else: ici.append(l)
	if d.bonjour.is_empty(): d.bonjour = ["…"]
	return d


static func de(qui: String) -> Dictionary:
	return lis(brut(qui), qui)
