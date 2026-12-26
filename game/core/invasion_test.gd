extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const War=Town.Invasion
const Disk=preload("../storage/saves.gd")

func copy(town):
	var disk:=Disk.new()
	var record:={"version":Disk.VERSION,"state":town.s,"center":Vector2.ZERO,"zoom":1.0}
	var data:Dictionary=bytes_to_var(var_to_bytes(Disk.Battle.pack(record)))
	assert(Disk.Battle.unpack(data.state) and disk.valid(data),"Invalid battle at %d"%town.s.tick)
	var restored:=Town.new()
	restored.restore(data.state)
	return restored

func _init() -> void:
	var town:=Town.new()
	town.begin_free(144,"battle",0,Town.Options.STANDARD,[{"level":2,"culture":2}])
	var enemy=town.rivals[0]
	var land:int=enemy.territory.size()
	assert(War.send(town,enemy,enemy.s.home,1)!="")
	# Almost nobody is at home.
	for g in town.s.guards.slice(3):War.Clash.slay(town,g)
	for i in 6000:
		town.advance()
		if enemy.s.has("marches"):break
	var m:Dictionary=enemy.s.marches[0]
	assert(m.stage=="out" and m.cell==G.HOME and not town.s.has("under_attack"))
	assert(enemy.territory.size()>land and enemy.s.made.log>0 and enemy.s.made.board>0 and enemy.s.made.stone>0)
	assert(town.s.made.is_empty() and town.s.sites[G.HOME].stock.board==44)
	for n in m.columns:
		assert(enemy.Garrison.present(enemy.s,n).size()<enemy.Garrison.roster(enemy.s,n).size())
		assert(m.columns[n].route[1]==enemy.front(n))
	var twin=copy(town)
	var bad:Dictionary=twin.s.duplicate(true)
	bad.foes[0].marches[0].crew.append(-1)
	assert(not Disk.new().valid({"version":Disk.VERSION,"state":bad,"center":Vector2.ZERO,"zoom":1.0}))
	var met:=0
	for i in 6000:
		town.advance()
		twin.advance()
		if town.s.has("lost"):break
		if town.s.has("under_attack") and i%50==0:
			met+=1
			assert(town.s.under_attack=={G.HOME:true})
			assert(town.s.guards==twin.s.guards and enemy.s.guards==twin.rivals[0].s.guards)
			twin=copy(twin)
	assert(met and town.s.lost and twin.s.lost and twin.s.tick==town.s.tick)
	assert(town.rivals[0].s.guards==twin.rivals[0].s.guards and town.s.graves==twin.s.graves)
	assert(town.winner()=="Your Hall fell" and town.s.sites[G.HOME].ruined and town.s.sites[G.HOME].taken and enemy.s.landings==[G.HOME])
	assert(copy(town).s.lost)
	print("PASS autonomous construction, expansion, production, attacks, replay and defeat at ",town.s.tick)
	quit()
