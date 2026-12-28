class_name Sons
extends Node
## Bruitages et musique. La musique s'épaissit avec le danger.

const PAUSE := {"tir": 0.05, "touche": 0.05, "xp": 0.035, "boum": 0.06, "tesla": 0.08, "gel": 0.12, "brise": 0.12, "plouf": 0.12, "choc": 0.07}
var muet := false: set = _muet
var voix: Array[AudioStreamPlayer] = []
var dernier := {}
var pistes := {}
var i := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for q in 20:
		var v := AudioStreamPlayer.new()
		add_child(v)
		voix.append(v)
	for n in ["moteur", "route_tambours", "route_basse", "boss_tambours", "boss_basse"]:
		var w: AudioStreamWAV = load("res://son/%s.wav" % n)
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = w.data.size() / 2
		var v := AudioStreamPlayer.new()
		v.stream = w
		v.volume_db = -80
		add_child(v)
		pistes[n] = v


func _muet(m: bool) -> void:
	muet = m
	AudioServer.set_bus_mute(0, m)


func joue(nom: String, vol := 1.0) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	if t - dernier.get(nom, -1.0) < PAUSE.get(nom, 0.1):
		return
	dernier[nom] = t
	var v := voix[i]
	i = (i + 1) % voix.size()
	v.stream = load("res://son/%s.wav" % nom)
	v.volume_db = linear_to_db(clampf(vol, 0.05, 1.3) * 0.6)
	v.pitch_scale = randf_range(0.93, 1.07) if nom not in ["niveau", "klaxon", "choix"] else 1.0
	v.play()


func suit(P: Partie, dt: float) -> void:
	var jeu := P.mode == "jeu"
	var boss := not P.boss.is_empty()
	var chaud := jeu and P.t > 45
	var but := {"moteur": 0.16 if jeu and not P.cab.mort else 0.0, "route_tambours": 0.5 if jeu and not boss else 0.0, "route_basse": 0.5 if chaud and not boss else 0.0,
		"boss_tambours": 0.55 if jeu and boss else 0.0, "boss_basse": 0.55 if jeu and boss else 0.0}
	# les deux pistes d'un morceau partent ensemble pour rester calées
	for m in ["route", "boss"]:
		if but[m + "_tambours"] > 0 and not pistes[m + "_tambours"].playing:
			pistes[m + "_tambours"].play()
			pistes[m + "_basse"].play()
	if jeu and not pistes.moteur.playing:
		pistes.moteur.play()
	pistes.moteur.pitch_scale = clampf((26 + P.cab.v * 0.15) / 52.0, 0.4, 2.0)
	for n in pistes:
		var v: AudioStreamPlayer = pistes[n]
		v.volume_db = linear_to_db(maxf(0.0001, move_toward(db_to_linear(v.volume_db), but[n], dt * 1.5)))
