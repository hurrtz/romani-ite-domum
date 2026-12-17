extends SceneTree

const Sim = preload("voyage.gd")

func _init() -> void:
	var finished := 0
	for size in 3:
		for tier in 3:
			var town := Sim.new()
			var settings := {"size":size,"resources":tier,"supplies":posmod(size-tier,3)}
			var number := 243719+size*101+tier
			town.begin(number,"race",finished%4,settings)
			var rival = town.rival
			assert(rival.s.options==settings and town.s.options==settings)
			assert(not is_same(rival.s.options,town.s.options))
			assert(town.s.land==rival.s.land and town.s.landmarks==rival.s.landmarks)
			assert(town.s.wildlife==rival.s.wildlife and town.total_stock()==rival.total_stock())
			for i in 9500:
				town.advance()
				if rival.s.ribbon: break
			print(settings,"  ",rival.s.tick*.1," seconds, ",rival.s.orders," trades")
			assert(rival.s.ribbon and town.winner()=="Gullhaven won",str([number,rival.choose()]))
			assert(town.s.orders==0 and rival.s.orders>=3)
			finished+=1
	print("PASS %d independent economies to the beacon across sizes, starting supplies and resource densities" % finished)
	quit()
