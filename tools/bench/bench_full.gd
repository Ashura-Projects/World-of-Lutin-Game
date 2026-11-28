extends Node
## Mesure du tick complet (GameSim.tick + bilan quotidien) avec N lutins, système par système.
## Usage : godot --headless res://tools/bench/bench_full.tscn -- 30   (nombre de lutins)

var _done := false


func _process(_d: float) -> void:
	if _done:
		return
	_done = true
	var n_lutins := 30
	for a: String in OS.get_cmdline_user_args():
		if a.is_valid_int():
			n_lutins = int(a)
	GameSetup.map_size = "medium"
	GameClock.configure()
	GameClock.reset(true)
	Rng.set_seed(1234)
	var w := VoxelWorld.new(GameSetup.map_dims())
	var gen := WorldGenerator.new(w, 1234)
	gen.layout = OS.get_environment("LAYOUT") if OS.get_environment("LAYOUT") != "" else "normal"
	var tg := Time.get_ticks_msec()
	gen.generate()
	print("GEN %d ms dims=%s" % [Time.get_ticks_msec() - tg, str(GameSetup.map_dims())])
	var sim := GameSim.new(w)
	var c := GameSetup.map_dims() / 2
	var start := Pathfinder.snap(w, Vector3i(c.x, w.surface_y(c.x, c.z), c.z))
	sim.new_game(gen, start, mini(n_lutins, 10))
	for i in maxi(0, n_lutins - 10):
		sim.colony.spawn_start(start, 1)
	sim.colony.stock.add("axe", 10)
	sim.colony.auto_assign_jobs()
	sim.board.order_circle("cut", start, 20)
	sim.board.order_circle("gather", start, 20)
	for i in 3:
		Pirates.spawn(sim.ships, i == 2)
	var steps := {
		"colony": func() -> void: sim.colony.tick(),
		"hauling": func() -> void: Hauling.tick(sim),
		"combat": func() -> void: sim.combat.tick(),
		"orcs": func() -> void: sim.orcs.tick(),
		"water": func() -> void: sim.water.tick(),
		"ships": func() -> void: _ships(sim),
		"horses": func() -> void: Horses.tick(sim),
		"catapults": func() -> void: sim.catapults.tick(),
		"npc": func() -> void: _every(2, func() -> void: NpcCombat.tick(sim.fauna, 0.5)),
		"fauna": func() -> void: _fauna(sim),
		"second": func() -> void: _every(1, func() -> void: _second(sim)),
		"five": func() -> void: _every(5, func() -> void: _five(sim)),
	}
	var parts := {}
	for k: String in steps:
		parts[k] = 0
	var worst := 0
	var total := 0
	var n := 1200
	var tpd := GameClock.ticks_per_day()
	for i in n:
		GameClock.step()
		var tt := Time.get_ticks_usec()
		for k: String in steps:
			var t0 := Time.get_ticks_usec()
			steps[k].call()
			parts[k] += Time.get_ticks_usec() - t0
		if GameClock.tick_index % tpd == 0:
			var td := Time.get_ticks_usec()
			sim.daily()
			print("DAILY %.1f ms" % ((Time.get_ticks_usec() - td) / 1000.0))
		var dt := Time.get_ticks_usec() - tt
		total += dt
		worst = maxi(worst, dt)
	print("PART dont_recherches %.3f ms" % (sim.colony.prof_search / 1000.0 / n))
	for k: String in parts:
		print("PART %s %.3f ms" % [k, parts[k] / 1000.0 / n])
	print(
		(
			"BENCHFULL lutins=%d animaux=%d tick_moyen=%.2fms tick_pire=%.2fms"
			% [sim.colony.lutins.size(), sim.fauna.animals.size(), total / 1000.0 / n, worst / 1000.0]
		)
	)
	get_tree().quit()


func _every(per_s: float, f: Callable) -> void:
	var t := int(GameClock.ticks_per_second() / per_s) if per_s >= 1 else 1
	if per_s == 2:
		t = GameClock.ticks_per_second() / 2
	elif per_s == 5:
		t = GameClock.ticks_per_second() * 5
	if GameClock.tick_index % t == 0:
		f.call()


func _ships(sim: GameSim) -> void:
	sim.ships.tick()
	if GameClock.tick_index % GameClock.ticks_per_second() == 0:
		sim.ships.tick_second()
		sim.ports.tick_second()


func _fauna(sim: GameSim) -> void:
	if GameClock.tick_index % 2 == 0:
		var cells := []
		for l in sim.colony.lutins:
			cells.append(l.cell)
		sim.fauna.tick(cells)


func _second(sim: GameSim) -> void:
	sim.religion.tick_second()
	sim.production.plan()
	UnitCamp.tick_second(sim.units)
	sim.bandits.tick_second()


func _five(sim: GameSim) -> void:
	sim.village.check()
	sim.rivals.check_conquest()
	for l in sim.colony.lutins:
		sim.territory.explore(l.cell, 2)
	sim.rivals.check_meetings()
	sim.orcs.check_discovery(sim.territory)
