extends RefCounted

# Recipes and descriptions are shared by production, inspections and placement.
const GOODS := {
	"log": "Logs", "board": "Planks", "stone": "Stone", "grain": "Grain",
	"flour": "Flour", "bread": "Bread", "fish": "Fish", "wool": "Wool", "cloth": "Cloth"
}
const NAMES := {
	"hall": "Harbour hall", "lodge": "Woodcutters", "saw": "Sawmill",
	"quarry": "Stonecutters", "house": "Cottage", "farm": "Wheat farm",
	"mill": "Windmill", "oven": "Bakery", "pier": "Fishing hut", "fold": "Sheepfold",
	"loom": "Weavery", "wharf": "Trading quay", "post": "Wayhouse", "light": "Lighthouse",
	"yard": "Shipyard"
}
const GROUPS := {
	"Village": ["house", "post", "wharf", "light", "yard"],
	"Craft": ["lodge", "saw", "quarry", "fold", "loom"],
	"Food": ["farm", "mill", "oven", "pier"]
}
const DESCRIPTIONS := {
	"hall": "Main store. Carriers collect surplus goods here.",
	"lodge": "Harvests and replants a nearby grove.",
	"quarry": "Cuts stone from a nearby granite outcrop.",
	"saw": "Saws each log into two planks.",
	"house": "Supports three more deliveries. Supper speeds up carriers.",
	"farm": "Grows grain for the windmill.",
	"mill": "Grinds grain into sacks of flour.",
	"oven": "Bakes a pair of loaves from one sack of flour.",
	"pier": "Lands fresh fish for homes and trade.",
	"fold": "Raises island sheep for their wool.",
	"loom": "Weaves two fleeces into a bolt of cloth.",
	"wharf": "Fills orders from visiting merchants.",
	"post": "Extends your boundary by five plots.",
	"light": "Lights the way home for the island fleet.",
	"yard": "Builds the Skylark on a distant stretch of coast."
}
const COST := {
	"hall": {}, "lodge": {}, "quarry": {"log": 2}, "saw": {"log": 2, "stone": 1},
	"house": {"board": 2, "stone": 1}, "farm": {"board": 2, "stone": 1},
	"mill": {"board": 3, "stone": 2}, "oven": {"board": 2, "stone": 3},
	"pier": {"board": 3}, "fold": {"board": 3, "stone": 1},
	"loom": {"board": 3, "stone": 2}, "wharf": {"board": 5, "stone": 4},
	"post": {"board": 3, "stone": 2}, "light": {"board": 8, "stone": 12, "cloth": 4},
	"yard": {"board": 6, "stone": 4}
}
const RECIPES := {
	"lodge": {"needs": {}, "out": "log", "units": 1, "seconds": 9},
	"quarry": {"needs": {}, "out": "stone", "units": 1, "seconds": 13},
	"saw": {"needs": {"log": 1}, "out": "board", "units": 2, "seconds": 7},
	"farm": {"needs": {}, "out": "grain", "units": 2, "seconds": 15},
	"mill": {"needs": {"grain": 1}, "out": "flour", "units": 1, "seconds": 6},
	"oven": {"needs": {"flour": 1}, "out": "bread", "units": 2, "seconds": 7},
	"pier": {"needs": {}, "out": "fish", "units": 2, "seconds": 18},
	"fold": {"needs": {}, "out": "wool", "units": 2, "seconds": 17},
	"loom": {"needs": {"wool": 2}, "out": "cloth", "units": 1, "seconds": 10}
}
const STAGES := [
	{"name":"Lay the keel", "needs":{"board":18, "log":6}, "seconds":24},
	{"name":"Rig the sails", "needs":{"cloth":8, "log":4}, "seconds":20},
	{"name":"Load provisions", "needs":{"bread":12, "fish":8}, "seconds":16}
]
const LAUNCH_REWARD := 60
const COASTAL := ["pier", "wharf", "light", "yard"]
const RESOURCE := {"lodge": "tree", "quarry": "rock"}
const CURRENCY := "Shells"
const ORDERS := [
	{"name": "The ferry crew", "cargo": {"bread": 4, "fish": 3}, "pay": 10},
	{"name": "Repairs at Northbank", "cargo": {"board": 6, "stone": 4}, "pay": 14},
	{"name": "Sails for the fleet", "cargo": {"cloth": 4, "bread": 3}, "pay": 22},
	{"name": "The winter fair", "cargo": {"cloth": 3, "fish": 5, "bread": 6}, "pay": 25},
]
const PRICES := {"log": 2, "stone": 3, "board": 4, "grain": 2, "flour": 3, "bread": 3, "fish": 3, "wool": 3, "cloth": 6}

static func label(goods: Dictionary) -> String:
	var words := PackedStringArray()
	for good in goods:
		words.append("%d %s" % [goods[good], GOODS[good].to_lower()])
	return "  ·  ".join(words) if words.size() > 0 else "No materials"
