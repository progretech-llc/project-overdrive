extends SceneTree
func _initialize():
	run.call_deferred()
func save(name):
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/"+name+".png")
func run():
	var arena=load("res://arena.gd").new()
	root.add_child(arena)
	arena.set_physics_process(false)
	for i in 2:arena.models[i].pose(arena.units[i],.6,.016)
	arena.hud.queue_redraw()
	await save("combat")
	arena.units[0].attack("heavy")
	arena.units[0].elapsed=.29
	arena.units[0].x=-1.3
	arena.units[1].x=1.3
	arena.units[1].guard=true
	for i in 2:arena.models[i].pose(arena.units[i],.6,.016)
	await save("attack")
	arena.open_workshop()
	for i in 6:
		arena.preview=i
		arena.preview_color=Color(arena.roster[i].color)
		arena.show_preview()
		arena.hud.queue_redraw()
		await save(arena.roster[i].id)
	arena.close_workshop(false)
	arena.start_match()
	arena.visit()
	await save("bedroom")
	arena.show_street()
	arena.street=Vector2(0,-.43)
	arena.stroll(0,.35)
	arena.hud.queue_redraw()
	await save("district")
	arena.navigate(512)
	assert(arena.state=="select")
	arena.navigate(512)
	assert(arena.state=="district")
	arena.street=Vector2(3.1,1.)
	arena.stroll(0,.351)
	arena.navigate(512)
	assert(arena.state=="talk")
	arena.hud.queue_redraw()
	await save("rin")
	arena.navigate(512)
	arena.stroll(0,.68)
	assert(arena.challenge and arena.state=="battle")
	arena.units[1].hp=0
	arena.simulate(.016,0)
	arena.simulate(1.3,0)
	assert(arena.state=="result")
	arena.navigate(512)
	assert(arena.state=="homecoming")
	arena.navigate(512)
	assert(arena.state=="district")
	print("Home > shop > Rin > battle > reward > district passed")
	arena.queue_free()
	await process_frame
	quit()
