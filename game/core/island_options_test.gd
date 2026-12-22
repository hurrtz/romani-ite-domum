extends SceneTree

const Sim = preload("voyage.gd")
const Modest = preload("../tests/modest.gd")
const G = Sim.G
const Options = Sim.Options

func nearest(town,spot:int,kind:String) -> int:
	var around:=G.near(spot,4.)
	around.sort_custom(func(a,b):
		var da:=G.distance_squared(a,spot)
		var db:=G.distance_squared(b,spot)
		return da<db or (da==db and a<b))
	for cell in around:
		if town.can_build(cell,kind)=="":return cell
	return -1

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
				# Trees stand on meadow only, granite off lava, snow and swamp.
				Sim.Geology.Terrain.settle(s,raw)
				# The prepared district clears its plots, doors, open ground
				# behind large buildings and its streets.
				for part in Sim.DISTRICT+Sim.HOMES:
					var plot:=G.at(part[1],part[2])
					for n in [plot,plot+part[3]]+Sim.Lots.wings(plot,Sim.Blueprint.size_of(part[0]),part[3]):
						if raw.has(n):raw[n]=""
				for street in Sim.STREETS+Sim.HOME_STREETS:
					for p in street:raw[G.at(p[0],p[1])]=""
				# No trees grow on a harbour point.
				for cell in s.harbours:
					for d in [0]+G.FAN+G.RING:
						if raw.get(cell+d)=="tree":raw[cell+d]=""
				assert(s.land==raw)
				assert(s.land.size()>smaller)
				assert(s.landmarks.size()==6 and Sim.Landmarks.valid(s))
				assert(sim.open_land.size()>=30)
				# The coast gained a ring of points; the landing bank is one further out.
				assert(G.coast(s.land,G.at(5,0)) and G.coast(s.land,G.at(5,-1)))
				assert(s.land[G.at(-3,-1)]=="tree" and s.land[G.at(0,-5)]=="rock")
				var opening:Dictionary=Options.HEADQUARTERS[supplies].goods
				for good in opening:assert(s.sites[G.HOME].stock[good]==opening[good])
				for good in Options.VILLAGE[supplies].goods:assert(s.sites[G.HOME].stock.has(good))
				var counts := Vector3i(0,0,s.wildlife.size())
				for cell in s.land:
					var p := G.offset(cell)
					assert(absf(p.x)<G.CENTER and absf(p.y)<G.CENTER)
					# A point is land when any of its six triangles is dry.
					assert(G.land_faces(p,number,size,PackedVector4Array())>0,str([number,p,size]))
					if s.land[cell]=="rock": counts.x+=1
					if s.land[cell]=="tree": counts.y+=1
				# Mountains cost a small island a few boulders more or less.
				assert(counts.x>=less.x-3 and counts.y>=less.y and counts.z>less.z,str([number,options,less,counts]))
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
		Modest.shrink(town,true)
		town.s.sites[G.HOME].stock=Options.SHORE[tier].goods.duplicate()
		# Settlers II: a Hall with its street, no homes.
		assert(town.s.roads.size()==5 and town.s.sites.size()==1 and town.s.serial==0)
		assert(town.s.sites[G.HOME].stock==Options.SHORE[tier].goods)
		assert(not town.s.has("shells"))
		# Settlers II site rules decide the exact plots: take the legal plot
		# nearest to each traditional spot.
		for entry in [[-3,0,"lodge"],[0,-3,"quarry"],[-2,1,"saw"],[-4,1,"forester"]]:
			var plot:=nearest(town,G.at(entry[0],entry[1]),entry[2])
			assert(plot>=0 and town.build(plot,entry[2])=="",str([tier,entry]))
		for n in 3600: town.advance()
		assert(town.s.chapter>0 and town.s.made.board>=6)
	print("PASS %d island choices preserve resources, outcrops, coast, independent stocks and six discoveries" % samples)
	quit()
