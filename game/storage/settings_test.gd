extends SceneTree

const Sim = preload("../core/voyage.gd")
const G = Sim.G
const Disk = preload("saves.gd")

func envelope(s: Dictionary, version := Disk.VERSION) -> Dictionary:
	return {"version":version,"state":s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}

func _init() -> void:
	var town := Sim.new()
	var restored := Sim.new()
	var disk := Disk.new()
	town.begin(144,"race")
	var hunter := G.at(-2,2)
	assert(town.build(hunter,"hunter")=="")
	for i in 2500:
		town.advance()
		if town.s.sites[hunter].has("hunt"): break
	assert(town.s.sites[hunter].has("hunt"))
	var previous := envelope(town.s,4)
	for s in [previous.state,previous.state.opponent]:
		s.erase("options")
	assert(not disk.valid(previous))
	assert(disk.migrate(previous) and disk.migrate(previous))
	assert(previous.state==town.s)
	restored.restore(previous.state)
	for i in 230:
		restored.advance()
		town.advance()
	assert(town.s==restored.s)
	for i in 3:
		var options := {"size":i,"resources":2-i,"supplies":(i+1)%3}
		town.begin(778811,"race",1,options)
		for k in 418: town.advance()
		var store := envelope(town.s)
		assert(disk.valid(store))
		restored.restore(bytes_to_var(var_to_bytes(store.state)))
		for k in 431:
			town.advance()
			restored.advance()
		assert(town.s==restored.s and restored.s.options==options)
		for key in options:
			var bad := store.duplicate(true)
			bad.state.opponent.options[key] = (options[key]+1)%3
			assert(not disk.valid(bad))
			for invalid in [false,"normal",null,3,-1,INF]:
				bad.state.options[key] = invalid
				bad.state.opponent.options[key] = invalid
				assert(not disk.valid(bad))
		for damaged in [null,{},[],{"size":1},true]:
			store.state.options=damaged
			store.state.opponent.options=damaged
			assert(not disk.valid(store))
	print("PASS version four active hunt and race resume intact, custom options persist and bad settings fail")
	quit()
