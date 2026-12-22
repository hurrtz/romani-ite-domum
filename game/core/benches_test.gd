extends SceneTree

const Sim=preload("voyage.gd")
const Places=Sim.Residents.Places
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")

func _init() -> void:
	var trips:=0
	var longest:=0
	var bench:=[]
	var cell:=Sim.G.at(-2,2)
	for culture in 4:
		var s:={"culture":culture,"sites":{cell:{"facing":Sim.G.STEPS[culture]}}}
		for kind in Places.YARDS:
			if kind=="barracks":continue
			s.sites[cell].kind=kind
			s.sites[cell].ready=true
			for i in Sim.Trades.workshop(kind).size():
				var p:={"return_step":0,"kind":kind,"seat":i,"site":cell,"duty":"shop"}
				var path:=Places.reset_path(s,p)
				var ticks:=Places.reset_ticks(s,p)
				var prev:Vector2=path[0]
				for n in ticks:
					p.return_step=n
					for j in 7:
						var at:=Places.place(s,p,j/6.)
						assert(prev.distance_to(at)<=Places.Way.DISTANCE_PER_TICK/6.+.0001)
						prev=at
				assert(prev.is_equal_approx(path[1]))
				trips+=int(ticks>0)
				# Someone who stays behind while a colleague carries.
				if not culture and not bench and ticks>0 and i!=Sim.Doorstep.seat(kind) and kind not in Sim.Book.COASTAL:bench=[kind,i]
				longest=maxi(longest,ticks)
	# One Settlers II pace (G.EDGE_TICKS) crosses a bench in at most two ticks.
	assert(trips>40 and longest>1,str([trips,longest]))
	var sim:=Sim.new()
	sim.begin(144,"village")
	var site:=Shift.fit(sim,bench[0],1)
	var b:Dictionary=sim.s.sites[site]
	for good in b.stock:b.stock[good]*=2
	b.progress=sim.work_seconds(b)-sim.STEP
	sim.advance()
	var p:Dictionary=sim.s.people[b.crew[bench[1]]]
	assert(p.return_step==0 and b.progress==0.)
	var saved:={"version":Disk.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.}
	assert(Disk.new().valid(saved))
	var foot:=Places.place(sim.s,p)
	var tool:String=p.tool
	for bad in [-1,0.,null,12]:
		p.return_step=bad
		assert(not Disk.new().valid(saved))
	p.return_step=0
	b.paused=true
	sim.advance()
	# Settlers II: stopping production keeps everyone inside with their tools;
	# they stand still on the way back from the bench and finish it when
	# work resumes.
	assert(p.phase=="ready" and p.tool==tool and p.id in b.crew and Places.place(sim.s,p)==foot)
	assert(Disk.new().valid(saved),str(b))
	for i in 5:sim.advance()
	assert(p.return_step==0 and Places.place(sim.s,p)==foot)
	b.paused=false
	assert(Shift.until(sim,func():return not p.has("return_step")))
	assert(p.tool==tool and p.id in b.crew and Disk.new().valid(saved))
	print("PASS %d measured bench returns in all cultures, longest %d ticks, paused at the %s"%[trips,longest,sim.Book.NAMES[bench[0]].to_lower()])
	quit()
