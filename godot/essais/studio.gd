extends Node3D
## Photographie des modèles sous un angle choisi : godot --path godot res://essais/studio.tscn -- sortie=DOSSIER [refait] lieux/givree:30:25 ...   (cap, plongée)

func _ready() -> void:
	var o := {"sortie": "user://"}
	var l := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("sortie="): o.sortie = a.substr(7)
		elif a == "refait": o.refait = true
		else: l.append(a)
	get_window().size = Vector2i(900, 760)
	get_window().position = Vector2i(-4000, 0)
	var F = load("res://atelier/fabrique.gd").new()
	var cam := Camera3D.new()
	cam.fov = 28
	cam.far = 900
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("d99a68")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cfd0e4")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 4.0
	e.ssao_enabled = true
	e.ssao_radius = 1.6
	cam.environment = e
	add_child(cam)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-48, -40, 0)
	s.light_energy = 1.25
	s.light_color = Color("fff1d8")
	s.shadow_enabled = true
	s.directional_shadow_max_distance = 300
	add_child(s)
	var sol := MeshInstance3D.new()
	sol.mesh = PlaneMesh.new()
	sol.mesh.size = Vector2(600, 600)
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color("d9a35c")
	sol.material_override = ms
	add_child(sol)
	for q: String in l:
		var t := q.split(":")
		var ps := []
		var boite := AABB()
		var parts := t[0].split("+")          # plusieurs modèles : nom@x,y,cap
		for p in parts:
			var n := p.get_slice("@", 0)
			if o.has("refait") and F.rec.has(n): print(n, " ", F.fabrique(n, true))
			var m := MeshInstance3D.new()
			m.mesh = load("res://addons/vox/maillage.gd").construit(FileAccess.get_file_as_bytes("res://modeles/%s.vox" % n), 0.1)
			m.rotation.y = PI
			if "@" in p:
				var c := p.get_slice("@", 1).split(",")
				m.position = Vector3(float(c[0]), 0, float(c[1])) * 0.1
				m.rotation.y = PI - deg_to_rad(float(c[2]))
			add_child(m)
			ps.append(m)
			var b: AABB = m.transform * m.mesh.get_aabb()
			boite = b if boite.size == Vector3.ZERO else boite.merge(b)
		print(t[0], " ", (boite.size * 10).round())
		var a := deg_to_rad(float(t[1]) if t.size() > 1 else 30.0)
		var i := deg_to_rad(float(t[2]) if t.size() > 2 else 25.0)
		var d := boite.size.length() * (float(t[3]) if t.size() > 3 else 1.75)
		var c := boite.get_center()
		cam.look_at_from_position(c + Vector3(sin(a) * cos(i), sin(i), cos(a) * cos(i)) * d, c)
		for k in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/st_%s_%d.png" % [o.sortie, parts[0].get_slice("@", 0).get_file(), int(t[1]) if t.size() > 1 else 30])
		for m in ps: m.queue_free()
	if o.has("refait"): F.ecrit_journal()
	get_tree().quit()
