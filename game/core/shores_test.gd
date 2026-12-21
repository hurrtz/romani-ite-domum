extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Shores = G.Shores
const Options = Sim.Options

func _init() -> void:
	var settings:=Options.STANDARD.duplicate()
	for invalid in [0,-1,false,3.0,"3",5,null]:
		settings.landscape=invalid
		assert(not Options.valid(settings))
	Options.choose_coast(settings,2)
	assert(Options.valid(settings))
	var extra:=settings.duplicate()
	extra.altitude=2
	assert(not Options.valid(extra))
	Options.choose_coast(settings,0)
	assert(Options.valid(settings) and settings==Options.STANDARD)
	assert(Shores.profile(144,settings).is_empty())
	var rng:=RandomNumberGenerator.new()
	rng.seed=1234
	var cases:=0
	var low:=G.COUNT
	var high:=0
	for r in range(1,Shores.NAMES.size()):
		Options.choose_coast(settings,r)
		for trial in 40:
			var number:int=[144,960,1145,2132,2151,552153,268022,399955][trial] if trial<8 else rng.randi_range(0,999999)
			var last:=0
			for i in 3:
				settings["size"]=i
				settings.resources=trial%3
				settings.supplies=(trial+i)%3
				var shape:=Shores.profile(number,settings)
				assert(shape.size()<=Shores.LIMIT and not shape.is_empty())
				var town:=Sim.new()
				town.begin(number,"village",trial%4,settings)
				var s:=town.s
				assert(s.options==settings)
				assert(G.connected(s.land).size()==s.land.size())
				assert(s.land.size()>last and s.land.size()>=200,str([number,settings,last,s.land.size()]))
				assert(s.landmarks.size()==6 and Sim.Landmarks.valid(s))
				assert(town.open_land.size()>=45)
				# The open beach north of the pier at (5,1).
				for plot in [G.at(5,0),G.at(5,-1)]:assert(G.coast(s.land,plot) and s.land[plot]=="")
				for point in s.land:
					var v:=G.offset(point)
					assert(absf(v.x)<G.CENTER and absf(v.y)<G.CENTER)
					# A point is land when any of its six triangles is dry.
					assert(G.land_faces(v,number,i,shape)>0,str([v,settings,number]))
				last=s.land.size()
				low=mini(low,last)
				high=maxi(high,last)
				cases+=1
	print("PASS %d island landscapes, %d–%d connected plots with a landing, six discoveries and room for the first district"%[cases,low,high])
	quit()
