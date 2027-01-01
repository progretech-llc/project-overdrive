extends SceneTree
const Rig = preload("res://rig.gd")
const Fighter = preload("res://fighter.gd")
const DT := 1.0/60
var failures := 0

func _initialize():
	run.call_deferred()

func check(condition: bool, note: String):
	if not condition:
		failures += 1
		push_error(note)

func reset_fighter(f) -> void:
	f.move = ""
	f.elapsed = 0.0
	f.windup = 0.0
	f.hold = 0.0
	f.recovery = 0.0
	f.guard = false
	f.duck = false
	f.alt = 0.0
	f.vy = 0.0
	f.vx = 0.0
	f.dash = 0.0
	f.stun = 0.0
	f.collapse = 0.0
	f.face = 1
	f.x = -3.66

func snapshot(rig) -> Array:
	var out: Array = []
	for part in rig.parts:
		out.append(part.transform.origin)
	return out

func differs(a: Array, b: Array) -> bool:
	for i in range(a.size()):
		if (a[i] as Vector3).distance_to(b[i]) > 0.02:
			return true
	return false

func run():
	Rig.calm = false
	Rig.quality = 2
	var raw := FileAccess.get_file_as_string("res://roster.json")
	var roster = JSON.parse_string(raw)
	check(roster is Array and (roster as Array).size() == 6, "roster size")
	if not (roster is Array):
		quit(1)
		return
	var seen_styles := {}
	var idle_snaps := {}
	for row in roster:
		var spec: Dictionary = row
		Rig.quality = 2
		var rig = Rig.new()
		root.add_child(rig)
		rig.setup(spec, Color(spec.color))
		check(not rig.active_low and rig.high_parts.size() == 16 and rig.low_parts.size() == 0, "lazy high spawn " + spec.id)
		check(rig.parts[0].name == "Helmet", "standard joint name " + spec.id)
		check(rig.parts.size() == 16, "part count " + spec.id)
		check(not seen_styles.has(rig.style), "duplicate style")
		seen_styles[rig.style] = true
		check(rig.heavy == (spec.id == "bulwark" or spec.id == "titan"), "heavy flag " + spec.id)
		var f = Fighter.new(spec, Color(spec.color), 1)
		reset_fighter(f)
		rig.pose(f, 0.0, DT)
		idle_snaps[spec.id] = snapshot(rig)
		# Windup, strike and recoil for jab and special (lead arm) and heavy (rear arm).
		for kind in ["jab", "heavy", "special"]:
			var windup := 0.12 if kind == "jab" else 0.24
			var hold := 0.085 if kind == "jab" else 0.113
			var recovery := 0.19 if kind == "jab" else 0.34
			reset_fighter(f)
			f.move = kind
			f.windup = windup
			f.hold = hold
			f.recovery = recovery
			f.elapsed = windup * 0.5
			rig.pose(f, 0.1, DT)
			reset_fighter(f)
			f.move = kind
			f.windup = windup
			f.hold = hold
			f.recovery = recovery
			f.elapsed = windup + 0.01
			rig.pose(f, 0.2, DT)
			var strike_snap := snapshot(rig)
			check(differs(idle_snaps[spec.id], strike_snap), "strike differs " + spec.id + " " + kind)
			reset_fighter(f)
			f.move = kind
			f.windup = windup
			f.hold = hold
			f.recovery = recovery
			f.elapsed = windup + hold + recovery * 0.5
			rig.pose(f, 0.3, DT)
		reset_fighter(f)
		f.guard = true
		rig.pose(f, 0.4, DT)
		reset_fighter(f)
		f.duck = true
		rig.pose(f, 0.5, DT)
		reset_fighter(f)
		f.alt = 0.4
		f.vy = -2.0
		rig.pose(f, 0.6, DT)
		reset_fighter(f)
		f.alt = 0.0
		f.vy = 0.0
		rig.pose(f, 0.7, DT)
		check(rig.land > 0.5, "landing detected " + spec.id)
		rig.celebration = 1.0
		reset_fighter(f)
		rig.pose(f, 0.8, DT)
		rig.celebration = 0.0
		Rig.calm = true
		reset_fighter(f)
		rig.pose(f, 0.9, DT)
		Rig.calm = false
		# Quality transition: low must swap mesh set without moving joint origins.
		Rig.quality = 2
		reset_fighter(f)
		rig.land = 0.0
		rig.previous_alt = 0.0
		rig.pose(f, 1.0, 0.0)
		check(not rig.active_low, "high active at quality 2 " + spec.id)
		check(rig.high_parts.size() == 16 and rig.low_parts.size() == 0, "low not cached before switch " + spec.id)
		var high_snap := snapshot(rig)
		check(rig.high_parts[0].name == "Helmet", "standard name retained " + spec.id)
		var high_vis_ok := true
		for p in rig.high_parts: high_vis_ok = high_vis_ok and p.visible
		check(high_vis_ok, "high visibility " + spec.id)
		Rig.quality = 0
		reset_fighter(f)
		rig.land = 0.0
		rig.previous_alt = 0.0
		rig.pose(f, 1.0, 0.0)
		check(rig.active_low, "low active at quality 0 " + spec.id)
		check(rig.low_parts.size() == 16 and rig.built_low, "low cached after switch " + spec.id)
		check(rig.parts[0] == rig.low_parts[0], "parts switched to low " + spec.id)
		check(rig.low_parts[0].name == "Helmet_low", "low name suffix " + spec.id)
		var low_snap := snapshot(rig)
		check(not differs(high_snap, low_snap), "joint origins unchanged on low switch " + spec.id)
		var low_vis_ok := true
		for p in rig.high_parts: low_vis_ok = low_vis_ok and not p.visible
		for p in rig.low_parts: low_vis_ok = low_vis_ok and p.visible
		check(low_vis_ok, "low visibility " + spec.id)
		for q in [1, 2, 3]:
			Rig.quality = q
			reset_fighter(f)
			rig.pose(f, 1.2, DT)
			check(not rig.active_low, "high active at quality %d %s" % [q, spec.id])
		Rig.quality = 0
		reset_fighter(f)
		rig.pose(f, 1.3, DT)
		check(rig.active_low, "low again " + spec.id)
		Rig.quality = 2
		reset_fighter(f)
		rig.pose(f, 1.4, DT)
		check(not rig.active_low and rig.parts[0] == rig.high_parts[0], "high restored " + spec.id)
		Rig.quality = 2
		rig.queue_free()
	# Direct Low spawn and Low-first switch, same timestamp and dt=0.
	Rig.quality = 0
	var low_rig = Rig.new()
	root.add_child(low_rig)
	low_rig.setup(roster[0], Color(roster[0].color))
	check(low_rig.active_low and low_rig.low_parts.size() == 16 and low_rig.high_parts.size() == 0, "direct low spawn")
	var low_f = Fighter.new(roster[0], Color(roster[0].color), 1)
	reset_fighter(low_f)
	low_rig.land = 0.0
	low_rig.previous_alt = 0.0
	low_rig.pose(low_f, 0.0, 0.0)
	var low_first_snap := snapshot(low_rig)
	Rig.quality = 2
	reset_fighter(low_f)
	low_rig.land = 0.0
	low_rig.previous_alt = 0.0
	low_rig.pose(low_f, 0.0, 0.0)
	check(not low_rig.active_low and low_rig.high_parts.size() == 16, "low-first switch to high")
	var high_first_snap := snapshot(low_rig)
	check(not differs(low_first_snap, high_first_snap), "low-first joint origins unchanged")
	Rig.quality = 0
	reset_fighter(low_f)
	low_rig.land = 0.0
	low_rig.previous_alt = 0.0
	low_rig.pose(low_f, 0.0, 0.0)
	check(low_rig.active_low, "low-first return to low")
	low_rig.queue_free()
	Rig.quality = 2
	# Triangle and palette checks.
	for row in roster:
		var id: String = row.id
		var high_data = JSON.parse_string(FileAccess.get_file_as_string("res://figures/" + id + ".json"))
		var low_data = JSON.parse_string(FileAccess.get_file_as_string("res://figures/" + id + "_low.json"))
		check(high_data.parts.size() == 16 and low_data.parts.size() == 16, "16 parts " + id)
		check(high_data.palette == low_data.palette, "palette matches " + id)
		var high_tris := 0
		for part in high_data.parts: high_tris += part[1].size() / 3
		var low_tris := 0
		for part in low_data.parts: low_tris += part[1].size() / 3
		check(low_tris >= 5000 and low_tris <= 9000, "low triangle count " + id)
		check(high_tris > low_tris, "high heavier " + id)
	var ids: Array = idle_snaps.keys()
	for a in range(ids.size()):
		for b in range(a + 1, ids.size()):
			check(differs(idle_snaps[ids[a]], idle_snaps[ids[b]]), "idle distinct %s vs %s" % [ids[a], ids[b]])
	check(seen_styles.size() == 6, "all six styles")
	print("Overdrive pose checks complete, failures = ", failures)
	quit(1 if failures else 0)
