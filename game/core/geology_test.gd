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
				# Veins take mines only, once a geologist has named the ore.
				sim.s.assays={}
				for p in sim.veins:sim.s.assays[p]=sim.veins[p]
				for p in sim.open_land:
					if sim.veins.has(p) and sim.can_build(p,sim.veins[p])=="":
						assert(sim.s.rise[p]>=12)
						found[sim.veins[p]]=true
				# Granite beside a point leaves only a flag, as in Settlers II.
				# Where loose boulders cover every seam of one ore, the seam is
				# still within reach once a quarry clears them.
				for ore in Geology.MINES:
					if found.has(ore):continue
					for p in sim.veins:
						if sim.veins[p]!=ore or not sim.territory.has(p) or sim.s.land[p]!="":continue
						var boulders:=G.FAN.map(func(d):return p+d).filter(func(n):return sim.s.land.get(n)=="rock")
						if boulders.is_empty():continue
						for n in boulders:sim.s.land[n]=""
						sim.refresh_land()
						var why:=sim.can_build(p,ore)
						for n in boulders:sim.s.land[n]="rock"
						sim.refresh_land()
						if why=="":
							assert(sim.s.rise[p]>=12)
							found[ore]=true
							break
				assert(found.has_all(Geology.MINES),str([region,scale,sim.s.seed]))
				var before:=sim.veins.duplicate()
				sim.s.land.clear()
				assert(Geology.formations(sim.s)==before)
	print("PASS accessible iron and copper on 180 islands, stable seams after clearance")
	quit()
