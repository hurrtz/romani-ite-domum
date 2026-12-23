extends SceneTree

const Town=preload("voyage.gd")
const Disk=preload("../storage/saves.gd")
const Frontier=Town.Frontier
const G=Town.G

func _init() -> void:
	var orders:=[{"culture":-1,"level":0},{"culture":4,"level":1},{"culture":-1,"level":2},{"culture":1,"level":1}]
	for bad in [[],orders+orders,[{"level":-1,"culture":0}],[{"level":0,"culture":5}],[{}]]:
		assert(not Frontier.valid(bad))
	var town:=Town.new()
	for i in 5:
		var options:=Town.Options.STANDARD.duplicate()
		options["size"]=i%3
		Town.Options.choose_coast(options,i)
		town.begin_free(144+i*301,"battle",0,options,orders)
		assert(town.s.foes.size()==4 and town.s.camps.size()==4)
		var taken:={}
		var cultures:=[0]
		for t in [town]+town.rivals:
			var n:=G.home(t.s)
			assert(t.s.sites.keys()==[n] and t.s.sites[n].founding)
			assert(t.s.guards.size()==46 and t.s.guards.all(func(g):return g.station==n))
			assert(t.territory.has(n) and t.open_land.size()>12)
			for cell in t.territory:
				assert(not taken.has(cell))
				taken[cell]=true
			if t==town:continue
			assert(t.s.culture not in cultures)
			cultures.append(t.s.culture)
			assert(t.s.level==orders[t.s.seat-1].level)
			assert(is_same(t.s.land,town.s.land) and not is_same(t.s.people,town.s.people))
			assert(G.hops(n,G.HOME)>=16)
		assert(cultures[2]==4 and cultures[4]==1)
		assert(not options.has("opponents"))
	var record:={"version":Disk.VERSION,"state":town.s,"center":Vector2.ZERO,"zoom":1.0}
	var disk:=Disk.new()
	assert(disk.valid(record))
	var copy:Dictionary=bytes_to_var(var_to_bytes(Disk.Battle.pack(record)))
	assert(not copy.state.foes[0].has("land"))
	assert(Disk.Battle.unpack(copy.state) and disk.valid(copy))
	var saved:=Town.new()
	saved.restore(copy.state)
	assert(town.territory==saved.territory)
	assert(is_same(saved.s.land,saved.rivals[2].s.land))
	assert(saved.rivals[0].s.culture==town.rivals[0].s.culture)
	for field in ["level","seat","tick","home","culture"]:
		var corrupt:=copy.duplicate(true)
		corrupt.state.foes[0][field]=999
		assert(not disk.valid(corrupt),field)
	town.begin_free(144,"village",0,town.s.options)
	assert(not town.rivals and not town.s.has("camps") and not town.s.options.has("opponents"))
	print("PASS five coasts, one ground, five separate populations, disjoint borders and compact saves")
	quit()
