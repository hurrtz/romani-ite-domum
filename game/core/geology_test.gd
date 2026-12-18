extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Geology=preload("geology.gd")

func _init() -> void:
	var sim:=Town.new()
	var options:=Town.Options.STANDARD.duplicate()
	for region in 5:
		G.Options.choose_coast(options,region)
		for scale in 3:
			options["size"]=scale
			for i in 12:
				sim.begin(i*201+144,"village",0,options)
				for n in sim.veins:
					assert(sim.s.land[n]!="tree",str([sim.s.seed,G.offset(n)]))
				assert(not sim.gathering_routes(G.at(-3,0),"lodge").is_empty(),str([region,scale,sim.s.seed]))
				var found:={}
				for p in sim.open_land:
					if sim.veins.has(p) and sim.can_build(p,"well")=="":
						assert(sim.s.rise[p]>=12)
						found[sim.veins[p]]=true
				assert(found.has_all(Geology.MINES),str([region,scale,sim.s.seed]))
				var before:=sim.veins.duplicate()
				sim.s.land.clear()
				assert(Geology.formations(sim.s)==before)
	print("PASS accessible iron and copper on 180 islands, stable seams after clearance")
	quit()
