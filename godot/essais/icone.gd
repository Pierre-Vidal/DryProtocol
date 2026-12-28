extends Node
## Fabrique icone.png à partir du modèle du camion :  godot --path godot res://essais/icone.tscn
func _ready() -> void:
	var p := Portrait.neuf("cab", 0, Vector2i(256, 256), false)
	add_child(p)
	p.pied.rotation.y = 0.75 + PI
	p.vue.get_child(0).position *= 1.16
	p.vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var camion := p.vue.get_texture().get_image()
	camion.convert(Image.FORMAT_RGBA8)
	var fond := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	fond.fill_rect(Rect2i(8, 8, 240, 240), Color("8a3a1c"))
	fond.fill_rect(Rect2i(8, 8, 240, 226), Color("e0a05c"))
	fond.blend_rect(camion, Rect2i(0, 0, 256, 256), Vector2i.ZERO)
	fond.save_png("res://icone.png")
	get_tree().quit()
