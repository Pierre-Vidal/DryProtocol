class_name Engin
extends RefCounted
## Tout ce qui roule : le camion, ses remorques et les ennemis.

var id := ""
var p := Vector2.ZERO          # position
var a := 0.0                   # cap
var v := 0.0                   # vitesse
var hp := 1.0
var maxi := 1.0
var r := 20.0                  # rayon
var ta := 0.0                  # cap de la tourelle
var cd := 0.0                  # délai avant le prochain tir (ou le prochain contact)
var fl := 0.0                  # éclair blanc
var em := 0.0                  # distance depuis la dernière poussière
var tk := 0.0                  # distance depuis la dernière trace de pneu
var trace := Vector2.INF       # dernier point de trace
var trace_n := Vector2.ZERO
var mort := false

# --- camion ---
var cab := false
var vr := 0.0                  # vitesse de rotation
var lift := 0.0                # saute par-dessus sa propre file

# --- remorque ---
var lv := 1
var st := {}                   # valeurs du niveau actuel
var d := 0.0                   # distance derrière le camion
var ko := 0.0                  # secondes de panne restantes
var rot := 0.0                 # lames
var tic := 0.0
var chaud := 0.0               # lames en feu
var salve_n := 0
var salve_t := 0.0
var drones: Array[Dictionary] = []
var explose := false

# --- ennemi ---
var deg := 0.0
var xp := 0
var turn := 0.0
var vm := 0.0
var k := Vector2.ZERO          # recul
var fuite := 0.0
var pense := 0.0               # délai avant de revoir son chemin
var via := Vector2.INF         # étape pour contourner une falaise
var devie := 0.0               # écart pour éviter un obstacle juste devant
var voit := true               # voit le camion
var tir := 0.0
var cote := 1.0
var ph := 0.0
var masse := 1.0
var lourd := false             # morceau du boss
var der := ""                  # dernière arme qui l'a touché
var raf := 0
var ch := 0.0                  # charge
var pre := 0.0                 # prépare sa charge
var salve := 3.0
var cible: Engin = null
var kd := ""                   # type de wagon du boss
var dd := 0.0
var n := 0
var ass := 0.0                 # assaut (option physique)
var proie: Engin = null
var bruit := 0.0
var mission := false            # il fait partie d'une mission de l'aventure
var touche := false            # un mur le gêne
var la := Vector2.ZERO         # où il était au dernier contrôle
var la_t := 0.0
var coups := 0                 # combien de fois de suite il est resté coincé
var rail := 0.0                # il se dégage en suivant le chemin du camion, case par case
var pen := false               # il prend le camion à revers
var sang := Vector4.ZERO       # les projections sur sa tôle : devant, derrière, gauche, droite
var rougi := 0.0               # ses roues laissent des traces rouges
var special := false            # wagon transporté pour une mission : il ne tire pas et ne s'améliore pas

# --- éléments ---
var lent := 0.0
var stun := 0.0
var feu := 0.0
var feu_d := 0.0
var acide := 0.0
var ac_k := 0.0
var ac_d := 0.0
var gel := 0.0
var gel_r := 1.0
var glace := 0.0
var pet := 0.0                 # couvert de pétrole
var fuit := 0.0                # réservoir percé
var fuit_d := 0.0
var fuit_k := 1.0
var poi := 0.0
var poi_d := 0.0
var chauf := 0.0
var saute_t := 0.0
var grille := 0.0
var coupe := 0.0
var carambole := 0.0
var glis := 0.0                # sur la patinoire
var g := Vector2.ZERO
var gs := 0.0
var pou_t := 0.0
var huile := Vector2.INF
var huile_a := 0.0

# --- physique (option) ---
var pv := Vector2.ZERO
var pa := 0.0
var o := Vector2.ZERO
var oa := 0.0


func dir() -> Vector2:
	return Vector2(cos(a), sin(a))


func cote_droit() -> Vector2:
	return Vector2(-sin(a), cos(a))
