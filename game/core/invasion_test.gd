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
	for i in 3100:
		town.advance()
		if enemy.s.has("march"):break
	assert(enemy.s.march.stage=="out" and town.s.under_attack==G.HOME)
	assert(enemy.territory.size()>land and enemy.s.made.log>0 and enemy.s.made.board>0 and enemy.s.made.stone>0)
	assert(town.s.made.is_empty() and town.s.sites[G.HOME].stock.board==44)
	assert(enemy.s.march.crew.size()>6)
	for n in enemy.s.march.columns:
		assert(enemy.Garrison.present(enemy.s,n).size()<enemy.Garrison.roster(enemy.s,n).size())
		assert(enemy.s.march.columns[n].route[1]==enemy.front(n))
	var twin=copy(town)
	var bad:Dictionary=twin.s.duplicate(true)
	bad.foes[0].march.crew.append(-1)
	assert(not Disk.new().valid({"version":Disk.VERSION,"state":bad,"center":Vector2.ZERO,"zoom":1.0}))
	for i in 600:
		town.advance()
		twin.advance()
		if town.s.has("lost"):break
		if enemy.s.march.stage=="meet" and enemy.s.march.elapsed==1:twin=copy(twin)
	assert(town.s.lost and twin.s.lost and twin.s.tick==town.s.tick)
	assert(town.rivals[0].s.march.rounds==twin.rivals[0].s.march.rounds)
	assert(copy(town).s.lost)
	print("PASS autonomous construction, expansion, production, multi-post attack, replay and defeat at ",town.s.tick)
	quit()
