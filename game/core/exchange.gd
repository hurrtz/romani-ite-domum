extends RefCounted

const Atlas = preload("landmarks.gd")
const Research = preload("research.gd")

# Each partner cycles through three commissions. The animal is on
# loan to the caravan and always comes home with the return shipment.
const DEALS := [
	[
		{"name":"The winter table","send":{"cheese":2,"cider":2},"bring":{"iron":2}},
		{"name":"Foundry lunch","send":{"meal":3,"salt":2},"bring":{"iron":3}},
		{"name":"Arcade stalls","send":{"pot":3,"cloth":2},"bring":{"ore":4}}
	],
	[
		{"name":"The dyers’ fair","send":{"pot":2,"salt":3},"bring":{"leather":3}},
		{"name":"River festival","send":{"meal":2,"cider":2},"bring":{"coin":2}},
		{"name":"Orchard market","send":{"fruit":4,"cheese":2},"bring":{"gold":2}}
	],
	[
		{"name":"Cured for the crossing","send":{"salt":4,"pot":2},"bring":{"fish":5}},
		{"name":"Carpenters’ supper","send":{"meal":2,"milk":3},"bring":{"board":5}},
		{"name":"The long tide","send":{"cider":2,"bread":3},"bring":{"mule":1}}
	],
	[
		{"name":"Harvest feast","send":{"meal":2,"fruit":2},"bring":{"grain":5}},
		{"name":"Garden gathering","send":{"cheese":2,"cider":1},"bring":{"cloth":3}},
		{"name":"Pots for the pantry","send":{"pot":3,"honey":2},"bring":{"ration":4}}
	],
	[
		{"name":"Cattle fair","send":{"bread":3,"salt":2},"bring":{"leather":3}},
		{"name":"Midsummer fires","send":{"meal":2,"pot":2},"bring":{"stone":5}},
		{"name":"Mead for the chieftain","send":{"honey":2,"cheese":2},"bring":{"milk":4}}
	]
]

static func deal(e: Dictionary) -> Dictionary:
	var offers: Array = DEALS[e.id-Atlas.CULTURE]
	return offers[e.get("trades",0)%offers.size()]

# What the village gives. Whoever runs a caravanserai gets one more of each.
static func brings(s:Dictionary,e:Dictionary) -> Dictionary:
	return more(deal(e).bring) if Research.has(s,"caravan") else deal(e).bring

static func more(goods:Dictionary) -> Dictionary:
	var result:=goods.duplicate()
	for good in result:result[good]+=1
	return result

static func packs(e: Dictionary, home: bool, s:={}) -> Dictionary:
	var goods: Dictionary = (brings(s,e) if home else deal(e).send).duplicate()
	goods.mule = goods.get("mule",0)+1
	return goods

static func uses(good: String) -> bool:
	if good=="mule":
		return true
	for offers in DEALS:
		for contract in offers:
			if contract.send.has(good):
				return true
	return false
