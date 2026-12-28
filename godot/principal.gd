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
    menu()


func _nouvelle(mode: String) -> void:
    if P: P.libere()
    P = Partie.new(mode, physique)
    P.son.connect(func(n, v): if P.mode != "menu": sons.joue(n, v))
    P.banniere.connect(ui.annonce)
    P.choix_a_faire.connect(ouvre_choix)
    P.finie.connect(_finie)
    rendu.branche(P)
    ui.dessus.P = P
    ui.cle_convoi = ""


func menu() -> void:
    _nouvelle("menu")
    ui.montre("menu")
    ui.txt.phys.text = "Physique : " + ("oui" if physique else "non")
    ui.txt.record.text = "   Record : %s, %d épaves%s" % [Outil.duree(record.t), record.k, ", Léviathan abattu" if record.b else ""] if record.t > 0 else ""


func lance(vers_boss := false) -> void:
    _nouvelle("jeu")
    if vers_boss:
        P.t = Reglages.TBOSS - 6
        P.hostiles.evt = 6
        P.lvl = 12
        P.attente = 11
        P.m.dmg = 1.15
        P.cab.hp = 160
        P.cab.maxi = 160
        P.direct = true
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


func _finie() -> void:
    var mieux: bool = P.t > record.t or (P.gagne and not record.b)
    if mieux and not essai:
        record = {"t": maxf(P.t, record.t), "k": maxi(P.kills, record.k), "b": P.gagne or record.b}
        var f := FileAccess.open(RECORD, FileAccess.WRITE)
        if f: f.store_string(JSON.stringify(record))
    ui.ouvre_fin(P, mieux)


func pause(v: bool) -> void:
    if v and P.mode == "jeu" and not P.fin:
        P.mode = "pause"
        ui.montre("pause")
    elif not v and P.mode == "pause":
        P.mode = "jeu"
        ui.montre("")


func _action(a: String) -> void:
    match a:
        "jouer": lance()
        "boss": lance(true)
        "menu": menu()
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
    if P: P.libere()


func _notification(q: int) -> void:
    if q == NOTIFICATION_APPLICATION_FOCUS_OUT and P:
        clic = false
        pause(true)


func _unhandled_input(e: InputEvent) -> void:
    if e is InputEventMouseMotion and e.relative.length() > 1.5:
        souris = true
    elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
        clic = e.pressed and P.mode == "jeu"
    elif e is InputEventKey and e.pressed and not e.echo:
        match e.physical_keycode:
            KEY_ESCAPE, KEY_P: pause(P.mode != "pause")
            KEY_F11: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
            KEY_1, KEY_KP_1: _prend(0)
            KEY_2, KEY_KP_2: _prend(1)
            KEY_3, KEY_KP_3: _prend(2)
        if e.keycode == KEY_M: _action("son")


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
