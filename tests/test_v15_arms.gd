extends GutTest
## 1.5 : épées et armures fabriquées et portées, canon (plus fort, plus loin que la catapulte), chariot.

var sim: GameSim
var w: VoxelWorld


func before_each() -> void:
	GameClock.configure()
	GameClock.reset(true)
	Rng.set_seed(151)
	GameSetup.reset_defaults()
	w = VoxelWorld.new(Vector3i(128, 24, 128))
	for x in 128:
		for z in 128:
			w.set_raw(Vector3i(x, 0, z), w.types.num("stone"))
			w.set_raw(Vector3i(x, 1, z), w.types.num("grass"))
	sim = GameSim.new(w)
	sim.colony.spawn_start(Vector3i(20, 2, 20), 6)


func test_epees_et_armures_fabriquees() -> void:
	for out: String in ["short_sword", "long_sword", "cloth_armor", "leather_armor", "chainmail", "iron_armor"]:
		var found := false
		for r: Dictionary in DataRegistry.get_table("recipes")["recipes"]:
			if r["out"].has(out):
				found = true
		assert_true(found, "recette pour %s" % out)
		assert_false(Stockpile._resource(out).is_empty(), "%s est une ressource" % out)


func test_meilleure_arme_et_armure() -> void:
	var st := sim.colony.stock
	for k: String in st.items.keys():
		if k in ["flintlock", "spear"]:
			st.take(k, 999)
	st.add("short_sword", 1)
	st.add("long_sword", 1)
	st.add("leather_armor", 1)
	st.add("chainmail", 1)
	var l := sim.colony.lutins[0]
	sim.combat.equip(l)
	assert_eq(l.weapon, "long_sword", "l'épée longue avant l'épée courte")
	assert_eq(l.armor, "chainmail", "la cotte de mailles avant le cuir")
	var long := DataRegistry.find("equipment", "weapons", "long_sword")
	var short := DataRegistry.find("equipment", "weapons", "short_sword")
	assert_gt(float(long["attack"]), float(short["attack"]))


func test_canon_plus_fort_et_plus_loin() -> void:
	var cat := sim.catapults
	var cannon_cfg := Catapults.cfg_of("cannon")
	var cata_cfg := Catapults.cfg_of("catapult")
	assert_gt(float(cannon_cfg["damage"]), float(cata_cfg["damage"]))
	assert_gt(int(cannon_cfg["range"][1]), int(cata_cfg["range"][1]))
	var id := sim.structures.add("cannon", Vector3i(20, 2, 100), true, {"yaw": 0.0})
	var s: Dictionary = sim.structures.items[id]
	assert_true(cat.load(s).begins_with("Il faut"), "il faut un boulet et de la poudre")
	sim.colony.stock.add("cannonball", 2)
	sim.colony.stock.add("gunpowder", 2)
	assert_eq(cat.load(s), "Canon chargé.")
	var target := Vector3i(20, 2, 30)  # 70 blocs devant (−Z) : trop loin pour une catapulte
	for x in range(18, 23):
		for z in range(28, 33):
			w.set_block(Vector3i(x, 2, z), w.types.num("plank_block"))
	var orc := sim.fauna.spawn("orc", Vector3i(20, 2, 31))
	assert_eq(cat.fire(s, target), "Tir !")
	for i in 40:
		cat.tick()
	assert_true(sim.fauna.find(int(orc["id"])).is_empty(), "l'orc est abattu")
	assert_eq(w.get_block(Vector3i(22, 2, 30)), 0, "rayon de 2 blocs détruit")
	var cid := sim.structures.add("catapult", Vector3i(40, 2, 100), true, {"yaw": 0.0, "loaded": true})
	assert_true(cat.fire(sim.structures.items[cid], Vector3i(40, 2, 30)).begins_with("Hors de portée"))


func test_chariot_charger_dechargement() -> void:
	sim.colony.stock.add("bread", 50)
	sim.colony.stock.add("log", 200)
	var id := sim.structures.add("wagon", Vector3i(30, 2, 30), true)
	var s: Dictionary = sim.structures.items[id]
	var before := sim.colony.stock.count("log")
	Wagons.load_from_stock(sim.colony.stock, s, "wood")
	assert_eq(Wagons.load_of(s), Wagons.capacity(), "plein (bois)")
	assert_eq(sim.colony.stock.count("log"), before - int(s["cargo"]["log"]))
	assert_eq(Wagons.load_from_stock(sim.colony.stock, s, "food"), "Le chariot est plein.")
	# déchargé près d'un camp : dans son coffre
	var ids := []
	for l: Lutin in sim.colony.lutins:
		ids.append(l.id)
	var uid := sim.units.create("Éclaireurs", ids[0], ids.slice(1, 4))
	sim.units.command(uid, "camp", Vector3i(34, 2, 34))
	var msg := Wagons.unload(sim, s)
	assert_true(msg.contains("coffre du camp"), msg)
	assert_gt(int(sim.units.units[uid]["fcamp"]["chest"].get("log", 0)), 0)
	assert_eq(Wagons.load_of(s), 0)
	# loin de tout : à la réserve
	Wagons.load_from_stock(sim.colony.stock, s, "food")
	s["cell"] = Vector3i(100, 2, 100)
	var bread := sim.colony.stock.count("bread")
	Wagons.unload(sim, s)
	assert_gt(sim.colony.stock.count("bread"), bread)


func test_chariot_pousse_par_deux_lutins() -> void:
	var id := sim.structures.add("wagon", Vector3i(24, 2, 24), true)
	var msg := Wagons.move(sim, sim.structures.items[id], Vector3i(28, 2, 24))
	assert_true(msg.contains("poussent le chariot"), msg)
	for i in 60 * GameClock.ticks_per_second():
		GameClock.step()
		sim.tick()
	assert_eq(sim.structures.items[id]["cell"], Vector3i(28, 2, 24), "arrivé")
