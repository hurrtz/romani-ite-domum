extends SceneTree

const Sim = preload("voyage.gd")
const Story = Sim.Lanterns
const Disk = preload("../storage/saves.gd")
const G = Sim.G

func _init() -> void:
	var islands := {}
	var disk := Disk.new()
	for i in Story.PORTS.size():
		var entry: Dictionary = Story.PORTS[i]
		var towns := Sim.Communities.NAMES.size() if entry.culture<0 else 1
		assert(not islands.has(entry.seed))
		islands[entry.seed] = true
		for culture in towns:
			var town := Sim.new()
			Story.start(town,i,culture)
			var s := town.s
			assert(s.campaign.port==i and s.campaign.done<0 and Story.outstanding(s)==0)
			assert(s.made.is_empty() and not town.rival and s.seed==entry.seed)
			assert(s.culture==(entry.culture if entry.culture>=0 else culture))
			assert(s.options.get("landscape",0)==i)
			assert(s.stumps.size()==(3 if i==1 else 0))
			assert(s.sites.size()==[6,1,10,14,12][i])
			for cell in s.sites:
				assert(town.connected(cell))
			for animal in s.wildlife:
				assert(town.Wildlife.clear(s,animal.cell))
			var snapshot := {"version":disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}
			assert(disk.valid(snapshot))
			for item in entry.goals:
				assert(Story.count(s,item[0])==0)
				assert(item[4] in ["track","crossing","council","charter"] or Sim.Book.NAMES.has(item[4]))
			for bad in [-1,0,1.3,{},{"port":i,"done":-1}]:
				var copy := snapshot.duplicate(true)
				copy.state.campaign=bad
				assert(not disk.valid(copy))
			for pair in [["port",99],["port","3"],["done",1],["done",0],["found",3],["found","no"],["gate",G.HOME],["gate",-1]]:
				var copy := snapshot.duplicate(true)
				copy.state.campaign[pair[0]]=pair[1]
				assert(not disk.valid(copy))
			for pair in [["seed",9],["mode","race"],["planted",-2],["banquets",false]]:
				var copy := snapshot.duplicate(true)
				copy.state[pair[0]]=pair[1]
				assert(not disk.valid(copy))
			print(Story.ROMAN[i]," ",town.town_name()," ",town.Communities.NAMES[s.culture]," · Sites ",s.sites.size()," · Carriers ",s.carriers.size())
			for n in 600:town.advance()
			assert(disk.valid(snapshot))
			town.begin(entry.seed,entry.mode,s.culture,entry.settings)
			assert(not town.s.has("campaign") and not town.s.stumps)
			assert(not town.s.land.values().has(Story.Gate.LAND))
	assert(Sim.Book.COMMISSIONS[Story.FESTIVAL].name=="Lantern festival")
	print("PASS five different campaign shores, all final crews, no free objectives, save checks and free play")
	quit()
