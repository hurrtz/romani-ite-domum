extends SceneTree

const Sim = preload("voyage.gd")

func _init() -> void:
	var finished := 0
	for region in Sim.G.Shores.NAMES.size():
		for n in (9 if region==0 else 3):
			var size:=n%3
			var tier:=int(n/3.0) if not region else (n+region)%3
			var town := Sim.new()
			var settings := {"size":size,"resources":tier,"supplies":posmod(size-tier,3)}
			Sim.Options.choose_coast(settings,region)
			var seed_value: int=[243719,960,1145,2132,2151][region]
			var number := seed_value+size*101+tier
			town.begin_free(number,"race",finished%4,settings)
			var rival = town.rival
			assert(town.s.sites.keys()==[Sim.G.HOME] and rival.s.sites.keys()==[Sim.G.HOME])
			assert(rival.s.options==settings and town.s.options==settings)
			assert(not is_same(rival.s.options,town.s.options))
			assert(town.s.land==rival.s.land and town.s.landmarks==rival.s.landmarks)
			assert(town.s.wildlife==rival.s.wildlife and town.total_stock()==rival.total_stock())
			for i in 17500:
				town.advance()
				if rival.s.ribbon: break
			print(settings,"  ",rival.s.tick*.1," seconds, ",rival.s.orders," trades")
			assert(rival.s.ribbon and town.winner()=="Gullhaven won",str([number,rival.choose()]))
			assert(town.s.orders==0 and rival.s.orders>=3)
			finished+=1
	print("PASS %d independent economies to the beacon across five landscapes, sizes, starting supplies and resource densities" % finished)
	quit()
