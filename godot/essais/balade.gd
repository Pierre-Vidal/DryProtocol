extends Node
## Se promène dans le hub et prend des photos : godot --path godot res://essais/balade.tscn -- sortie=DOSSIER [neuf] nom:x:y[:cap en degrés] ...
## neuf : le camion du tout début, sans boost.

func _ready() -> void:
	var o := {"sortie": "user://"}
	var l := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("sortie="): o.sortie = a.substr(7)
		elif a == "neuf": o.neuf = true
		else: l.append(a.split(":"))
	get_window().size = Vector2i(1600, 900)
	get_window().position = Vector2i(-4000, 0)
	var j = load("res://principal.tscn").instantiate()
	j.essai = true
	j.garage.garde = false
	add_child(j)
	await get_tree().process_frame
	j.garage.acquis = {}
	j.garage.remorque = ""
	j.garage.boost = not o.has("neuf")
	j.garage.cassees = []
	j._action("hub")
	for q in l:
		j.P.pose_camion(Vector3(float(q[1]), float(q[2]), deg_to_rad(float(q[3])) if q.size() > 3 else 0.0))
		j.P.cam = j.P.cab.p
		j.rendu.branche(j.P)
		for i in 75:
			await get_tree().process_frame
			if j.P.mode == "sortie": j._ferme()
			j.P.cmd_vise = j.P.cab.p
			j.P.cab.p = Vector2(float(q[1]), float(q[2]))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/b_%s.png" % [o.sortie, q[0]])
		print(q[0], "  ", Engine.get_frames_per_second(), " images/s")
	get_tree().quit()
