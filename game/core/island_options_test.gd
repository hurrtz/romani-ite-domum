extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Options = Sim.Options

func _init() -> void:
	var samples := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 93404
	for trial in 80:
		var number := 144 if trial==0 else rng.randi_range(0,999999)
		var smaller := 0
		for size in 3:
			var less := Vector3i.ZERO
			for resources in 3:
				var supplies := trial%3
				var options := {"size":size,"resources":resources,"supplies":supplies}
				var sim := Sim.new()
				sim.begin(number,"village",trial%4,options)
				var s := sim.s
				assert(s.options==options and not is_same(s.options,options))
				# Established openings keep the quarry and authored road clearances.
				var raw:=G.generate(number,options,false,false)
				if size==1 and resources==1:
					assert(raw==G.generate(number,Options.STANDARD,false,false))
				for n in sim.veins:
					if raw[n]=="tree":raw[n]=""
				assert(s.land==raw)
				assert(s.land.size()>smaller)
				assert(s.landmarks.size()==6 and Sim.Landmarks.valid(s))
				assert(sim.open_land.size()>=30)
				assert(G.coast(s.land,G.at(4,0)) and G.coast(s.land,G.at(4,-1)))
				assert(s.land[G.at(-3,-1)]=="tree" and s.land[G.at(0,-4)]=="rock")
				assert(s.sites[G.HOME].stock==Options.VILLAGE[supplies].goods)
				var counts := Vector3i(0,0,s.wildlife.size())
				for cell in s.land:
					var p := G.offset(cell)
					assert(absf(p.x)<G.CENTER and absf(p.y)<G.CENTER)
					assert(G.elevation(p,number,size)>.35,str([number,p,size]))
					if s.land[cell]=="rock": counts.x+=1
					if s.land[cell]=="tree": counts.y+=1
				assert(counts.x>=less.x and counts.y>less.y and counts.z>less.z,str([number,options,less,counts]))
				less=counts
				if trial==0:
					print("Size %d, resources %d, %d plots, %s rocks, trees and animals" % [size,resources,s.land.size(),counts])
				if resources==2:
					smaller=s.land.size()
				samples+=1
	# Opening with no stock must still support the first industry.
	var town := Sim.new()
	for tier in 3:
		var options := {"size":tier,"resources":tier,"supplies":tier}
		town.begin(144,"shore",tier,options)
		assert(town.s.roads.size()==4 and town.s.sites.size()==2)
		assert(town.s.people.size()==20 and town.s.serial==0 and town.households(true)==0)
		assert(town.s.sites[G.HOME].stock==Options.SHORE[tier].goods)
		assert(not town.s.has("shells"))
		for entry in [[-3,0,"lodge"],[0,-3,"quarry"],[-2,1,"saw"],[-4,1,"forester"]]:
			assert(town.build(G.at(entry[0],entry[1]),entry[2])=="")
		for n in 3600: town.advance()
		assert(town.s.chapter>0 and town.s.made.board>=6)
	print("PASS %d island choices preserve resources, outcrops, coast, independent stocks and six discoveries" % samples)
	quit()
