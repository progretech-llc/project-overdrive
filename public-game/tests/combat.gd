extends SceneTree
const Arena = preload("res://arena.gd")
const Fighter = preload("res://fighter.gd")
const DT := 1.0/60
var failures := 0

func _initialize():
	run.call_deferred()

func check(condition: bool, note: String):
	if not condition:
		failures += 1
		push_error(note)

func run():
	if OS.get_environment("OVERDRIVE_TEST")!="1" or OS.get_environment("OD_TEST_ROOT").is_empty():
		printerr("Use the isolated test command in public-game/README.md.")
		quit(2)
		return
	var game := Arena.new()
	root.add_child(game)
	game.set_physics_process(false)
	game.audio.muted = true
	var p = game.units[0]
	var bot = game.units[1]
	var seen := {}
	for row in game.roster:
		check(not seen.has(row.id),"duplicate chassis")
		seen[row.id] = true
		for field in ["attack","defense","speed","agility","energy"]:
			check(row[field]>=1 and row[field]<=100,"stat range")
	check(seen.size()==6,"roster size")
	p.tick(DT,Fighter.UP,bot)
	check(p.vy>0 and p.alt>0,"jump")
	for frame in 90:
		p.tick(DT,0,bot)
	check(p.alt==0,"landing")
	p.tick(DT,Fighter.DASH,bot)
	check(p.dash>0 and p.vx>9,"dash")
	for frame in 30:
		p.tick(DT,0,bot)
	p.tick(DT,Fighter.BLOCK,bot)
	check(p.receive(bot,"heavy") and p.hp>95 and p.stun==0,"guard")
	p.tick(DT,0,bot)
	check(not p.receive(bot,"heavy") and p.hp<90 and p.stun>0,"unguarded")
	for i in game.roster.size():
		game.selected = i
		game.paint = Color(game.roster[i].color)
		game.stage = 0
		game.start_match()
		p = game.units[0]
		bot = game.units[1]
		game.cpu_timer = 99.0
		p.x = -1.16
		bot.x = 1.16 if i!=3 else 5.0
		p.power = 100
		if i==5:
			game.cpu_keys = Fighter.BLOCK
		for frame in 51:
			game.simulate(DT,Fighter.SPECIAL if frame==0 else 0)
		check(p.power<55 and bot.hp<86,"special hit "+p.spec.id)
		check(bot.hp>64,"one special per activation")
		await process_frame
	game.selected = 0
	game.stage = 0
	game.wins = 0
	game.crowns = 0
	game.paint = Color("1258ab")
	game.start_match()
	var opponents := {}
	for level in 5:
		p = game.units[0]
		bot = game.units[1]
		opponents[bot.spec.id] = true
		p.x = -1.18
		bot.x = 1.18
		bot.hp = 1
		for frame in 100:
			game.simulate(DT,Fighter.JAB)
			if game.state == "result":
				break
		check(game.state=="result" and game.victor==0 and game.wins==level+1,"KO and win "+str(level))
		game.navigate(Arena.ACCEPT)
		await process_frame
	check(game.stage==0 and game.crowns==1 and opponents.size()==5,"complete ladder")
	game.wins = 0
	game.crowns = 0
	game.load_profile()
	check(game.wins==5 and game.crowns==1 and game.paint.to_html(false)=="1258ab","native save round trip")
	game.remaining = 0.001
	game.units[0].hp = 7
	game.simulate(DT,0)
	check(game.victor==1 and game.wins==5 and game.stage==0,"time-out loss")
	for frame in 80:
		game.simulate(DT,0)
	game.navigate(Arena.ACCEPT)
	check(game.state=="battle" and game.remaining==75,"rematch")
	game.navigate(Arena.PAUSE)
	game.navigate(Fighter.DOWN)
	game.navigate(Arena.ACCEPT)
	check(game.state=="select","workshop from pause")
	game.navigate(Fighter.RIGHT)
	game.navigate(Fighter.DOWN)
	game.navigate(Fighter.RIGHT)
	game.navigate(Arena.ACCEPT)
	check(game.state=="battle" and game.units[0].spec.id=="bulwark" and game.paint==Color(Arena.SWATCHES[0]),"apply paint and chassis")
	game.navigate(Arena.CREDITS)
	check(game.state=="credits","credits")
	game.navigate(Arena.ACCEPT)
	check(game.state=="battle","return from credits")
	seed(47)
	for frame in 4500:
		game.simulate(DT,0)
		if game.state=="result":
			break
	check(game.victor==1 and game.units[0].hp<=0,"CPU goes on offense")
	print("Overdrive combat checks complete, failures = ",failures)
	quit(1 if failures else 0)
