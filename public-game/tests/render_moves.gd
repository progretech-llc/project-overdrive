extends SceneTree
const Arena = preload("res://arena.gd")
const Fighter = preload("res://fighter.gd")
const Rig = preload("res://rig.gd")
const DT := 1.0/60
var failures := 0

func _initialize():
	run.call_deferred()

func check(condition: bool, note: String):
	if not condition:
		failures += 1
		push_error(note)

func render_frame(game, t: float) -> void:
	for i in 2:
		game.models[i].pose(game.units[i], t, DT)
	game.hud.queue_redraw()
	await process_frame

func run():
	Rig.quality = 2
	Rig.calm = false
	var game := Arena.new()
	root.add_child(game)
	game.set_physics_process(false)
	game.audio.muted = true
	if game.state != "battle":
		check(false, "initial duel did not start")
		quit(1)
		return
	for i in game.roster.size():
		for kind in ["jab", "heavy", "special"]:
			game.selected = i
			game.paint = Color(game.roster[i].color)
			game.stage = 0
			game.start_match()
			check(game.state == "battle", "match started " + str(i) + " " + kind)
			var p = game.units[0]
			var bot = game.units[1]
			game.cpu_timer = 99.0
			game.cpu_keys = 0
			p.x = -1.16
			p.power = 100.0
			p.hp = 100.0
			bot.hp = 100.0
			bot.x = 5.0 if (kind == "special" and i == 3) else 1.16
			var key := Fighter.JAB if kind == "jab" else (Fighter.HEAVY if kind == "heavy" else Fighter.SPECIAL)
			var saw_vfx := false
			var rendered := false
			for frame in 51:
				game.simulate(DT, key if frame == 0 else 0)
				if (p.active() or not game.bursts.is_empty() or not game.bolts.is_empty()) and not rendered:
					rendered = true
					saw_vfx = true
					await render_frame(game, 0.6)
				if not game.bursts.is_empty() or not game.bolts.is_empty():
					saw_vfx = true
				if bot.hp < 100.0:
					break
			check(rendered, "rendered " + str(p.spec.id) + " " + kind)
			check(saw_vfx, "vfx " + str(p.spec.id) + " " + kind)
			check(bot.hp < 100.0, "hit " + str(p.spec.id) + " " + kind)
			check(bot.hp > 0.0, "no knockout " + str(p.spec.id) + " " + kind)
	# Guarded and unguarded jab hits.
	for i in game.roster.size():
		for guarded in [true, false]:
			game.selected = i
			game.paint = Color(game.roster[i].color)
			game.stage = 0
			game.start_match()
			var p = game.units[0]
			var bot = game.units[1]
			game.cpu_timer = 99.0
			game.cpu_keys = Fighter.BLOCK if guarded else 0
			p.x = -1.16
			p.hp = 100.0
			bot.hp = 100.0
			bot.x = 1.16
			var saw_vfx := false
			for frame in 51:
				game.simulate(DT, Fighter.JAB if frame == 0 else 0)
				if not game.bursts.is_empty() or not game.bolts.is_empty():
					saw_vfx = true
				if bot.hp < 100.0:
					break
			check(saw_vfx, "guard vfx " + str(p.spec.id) + " " + str(guarded))
			if guarded:
				check(bot.stun == 0.0, "guarded stun " + str(p.spec.id))
			else:
				check(bot.stun > 0.0, "unguarded stun " + str(p.spec.id))
			check(bot.hp > 0.0, "guard no knockout " + str(p.spec.id))
	# Calm and quality modes on real HUD.
	game.selected = 0
	game.paint = Color(game.roster[0].color)
	game.stage = 0
	game.start_match()
	check(game.state == "battle", "quality match")
	for q in [0, 1, 2, 3]:
		Rig.quality = q
		Rig.calm = false
		await render_frame(game, 0.6)
		check(Rig.quality == q, "quality set " + str(q))
		if q == 0:
			check(game.models[0].active_low, "low active")
		else:
			check(not game.models[0].active_low, "high active " + str(q))
	for calm in [true, false]:
		Rig.quality = 2
		Rig.calm = calm
		await render_frame(game, 0.6)
		check(Rig.calm == calm, "calm " + str(calm))
	Rig.quality = 2
	Rig.calm = false
	print("Overdrive render moves complete, failures = ", failures)
	quit(1 if failures else 0)
