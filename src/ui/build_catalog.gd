class_name BuildCatalog
extends RefCounted
## Construire : catégories du menu et rangement des objets par catégorie (listes d'identifiants de data/).

const CATEGORIES := [
	["blocks", "Blocs"],
	["ground", "Sols et routes"],
	["furniture", "Meubles"],
	["rooms", "Pièces"],
	["decor", "Décoration"],
	["light", "Lumières"],
	["leisure", "Loisirs"],
	["workshops", "Ateliers"],
	["buildings", "Bâtiments"],
	["defense", "Défense"],
	["stable", "Écurie"],
	["farm", "Ferme"],
	["windows", "Fenêtres"],
	["religion", "Religion"],
	["naval", "Port"],
	["walldecor", "Décor mural"],
	["facade", "Façade"],
	["roofdecor", "Déco de toit"],
]
## Familles de blocs (1.6, champ « group » de data/blocks.json).
const BLOCK_GROUPS := [
	["wood", "Bois"],
	["frame", "Charpente"],
	["masonry", "Maçonnerie"],
	["roof", "Toiture"],
	["floor", "Sols intérieurs"],
	["earth", "Terre et divers"]
]
# gdformat: off
const FURNITURE := [
	"bed",
	"wood_bed",
	"double_bed",
	"table",
	"chair",
	"bench",
	"stool",
	"armchair",
	"chest",
	"wardrobe",
	"cupboard",
	"shelf",
	"bookshelf",
	"nightstand",
	"door",
	"iron_door",
	"double_door",
	"barrel",
	"crate",
	"throne",
	"wood_cage",
	"iron_cage"
]
const LIGHT := [
	"torch", "wall_torch", "standing_torch", "brazier_stone", "brazier_iron", "lantern", "candelabra", "fireplace"
]
const LEISURE := ["dice_table", "chess_table", "card_table", "bar_counter", "brewery", "wine_press"]
const STABLE := ["water_trough", "feeder", "straw_floor"]
const FARM := ["fence", "fence_gate", "hay_rack", "pig_trough", "dairy", "butcher_block"]
const GROUND := ["road_dirt", "road_stone", "dirt_block", "training_ground"]
const DEFENSE := [
	"crenel",
	"rampart",
	"rampart_plain",
	"pillar",
	"bridge_deck",
	"portcullis",
	"drawbridge",
	"catapult",
	"cannon",
	"wagon",
	"watchtower",
	"claim_post",
	"village_post",
	"weapon_rack"
]
const NAVAL := ["pontoon", "shipyard", "chart_table", "captain_desk", "sail_loft", "ropewalk", "bollard", "dock_crane"]
const WINDOW_FRAMES := ["plank_block", "wood_block", "stone_block", "cut_stone_block", "brick_block"]
const RELIGION := ["pew", "lectern", "small_altar", "altar", "church_bell"]
# gdformat: on


static func category_of(b: Dictionary) -> String:
	var tags: Array = b.get("tags", [])
	if tags.has("facade"):
		return "facade"  # 1.6 : détails de façade et échelles
	if tags.has("roof_decor"):
		return "roofdecor"  # 1.6 : épi de faîtage, girouette, nid de cigogne…
	if tags.has("wall_decor"):
		return "walldecor"  # 1.6 : boucliers, tableaux
	if NAVAL.has(b["id"]):
		return "naval"
	if RELIGION.has(b["id"]):
		return "religion"
	if LIGHT.has(b["id"]):
		return "light"
	if LEISURE.has(b["id"]):
		return "leisure"
	if STABLE.has(b["id"]):
		return "stable"
	if FARM.has(b["id"]):
		return "farm"
	if DEFENSE.has(b["id"]):
		return "defense"
	if FURNITURE.has(b["id"]):
		return "furniture"
	if b.get("object", false):
		return "decor"
	if b.has("station"):
		return "workshops"
	return "buildings"


## Nom affiché d'une catégorie du menu Construire.
static func category_name(id: String) -> String:
	for c: Array in CATEGORIES:
		if c[0] == id:
			return str(c[1])
	return id
