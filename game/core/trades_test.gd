extends SceneTree

const Book = preload("catalog.gd")
const Trades = preload("trades.gd")
const Art = preload("../art/equipment.gd")

func _init() -> void:
	var jobs := {Trades.WATCH:true,Trades.BOW:true,"Scout":true,"Geologist":true}
	for kind in Book.NAMES:
		var list := Trades.workshop(kind).duplicate()
		if kind not in Book.HOMES and kind not in Book.GARRISONS and kind not in Book.CIVIC and kind not in ["hall","light","store","harbour"]:
			assert(not list.is_empty(),kind)
		if kind!="hall":
			list.append_array(Trades.builders(kind))
		for job in list:
			if job not in Trades.HELPERS: jobs[job] = true
	assert(jobs.size()==Trades.KIT.size() and Trades.KIT.has_all(jobs.keys()))
	var tools := Trades.tools()
	assert(Art.KEYS.size()==tools.size() and tools.has_all(Art.KEYS))
	assert(Trades.LABELS.keys()==Art.KEYS)
	assert(Trades.builders("citadel").count("Roofer")==2 and tools.mallet>=2)
	for role in ["Clay digger","Sand digger","Striker","Coiner","Presser"]:
		for builder in Trades.BUILD:
			assert(Trades.KIT[role]!=Trades.KIT[builder])
	assert(Trades.HELPERS.all(func(job):return not Trades.KIT.has(job)) and not Trades.KIT.has(Trades.CARRIER))
	print("PASS %d specialist professions across construction, work and defence have %d named tools" % [jobs.size(),tools.size()])
	quit()
