extends SceneTree

const Sim=preload("../core/voyage.gd")
const G=Sim.G
const Disk=preload("saves.gd")
var disk:=Disk.new()
var rejects:=0

func valid(s: Dictionary) -> bool:
	return disk.valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0})

func reject(s: Dictionary, keys: Array, value) -> void:
	var altered: Dictionary=s.duplicate(true)
	var node=altered
	for i in keys.size()-1: node=node[keys[i]]
	node[keys.back()]=value
	assert(not valid(altered),"Bad snapshot accepted for "+str(keys))
	rejects+=1

func _init() -> void:
	var town:=Sim.new()
	town.begin(144,"race")
	# The main street already has flags every two edges, so the player's
	# flag starts a new two-edge road down to the pier street.
	# (4,3) is a wing of the farm since farms take Castle plots.
	var flag:=G.at(5,3)
	assert(town.add_flag(flag)=="")
	assert(town.pave(flag,G.at(4,1))=="")
	assert(town.build(G.at(1,2),"saw")=="")
	assert(town.build(G.at(0,4),"well")=="")
	# Settlers II: everybody lives in the Hall; there are no homes.
	assert(town.build(G.at(-2,3),"house")!="")
	var s:=town.s
	var home:=G.HOME
	# A guard on watch lives in the Hall like everybody else.
	var id: int=s.guards[0].resident
	assert(id in s.sites[home].family)
	var other:int=s.sites[home].family.find(s.sites[home].family.filter(func(n):return n!=id).front())
	assert(valid(s))
	reject(s,["people",id,"home"],G.at(1,2))
	reject(s,["people",id,"trade"],"Smith")
	reject(s,["people",id,"tool"],"axe")
	reject(s,["people",id,"seat"],99)
	reject(s,["people",id,"phase"],"idle")
	reject(s,["people",id,"id"],1.5)
	reject(s,["sites",home,"family",other],id)
	reject(s,["sites",home,"family"],[])
	reject(s,["next_person"],1)
	reject(s,["guards",1,"resident"],id)
	reject(s,["opponent","posts"],{})
	var road:=-1
	var step:=-1
	for index in town.sections.ends[flag]:
		if Sim.Posts.road(s,s.carriers[index]): road=index
	for index in s.carriers.size():
		if not Sim.Posts.road(s,s.carriers[index]): step=index
	assert(road>=0 and step>=0)
	reject(s,["carriers",road,"quota"],4)
	reject(s,["carriers",step,"quota"],2)
	reject(s,["carriers",road,"crew"],[id])
	reject(s,["carriers",road,"crew"],null)
	reject(s,["posts"],{})
	reject(s,["equipment","axe"],-1)
	reject(s,["equipment","spade"],"three")
	reject(s,["equipment"],{})
	reject(s,["mules",0,"tack"],true)
	reject(s,["mules",1,"phase"],"carry")
	reject(s,["mules",1,"home"],G.at(1,2))
	reject(s,["cuts"],{G.HOME:true})
	reject(s,["cuts"],{flag:false})
	reject(s,["cuts"],{})
	var phases:={}
	var captured:={}
	for tick in 2400:
		town.advance()
		if tick%11==0: assert(valid(s),"Frame %d"%s.tick)
		for p in s.people.values():
			if phases.has(p.phase): continue
			phases[p.phase]=true
			assert(valid(s),"Phase "+p.phase)
			match p.phase:
				"fetch","out","post","back":
					reject(s,["people",p.id,"path",1],p.path[0])
					reject(s,["people",p.id,"position"],NAN)
					reject(s,["people",p.id,"position"],float(p.path.size()-1))
					reject(s,["people",p.id,"since"],s.tick+10000)
					if p.phase=="fetch":
						# Every individual edge exists, but a detour back
						# through the Hall is not a street.
						var detour:Array=p.path+[p.path[-2],G.HOME]
						reject(s,["people",p.id,"path"],detour)
				"ready":
					reject(s,["people",p.id,"seat"],9)
				"collect":
					reject(s,["equipment",Sim.Trades.KIT[p.role]],0)
					reject(s,["people",p.id,"role"],"")
					captured=s.duplicate(true)
				"carry":
					var index: int=s.carriers.find_custom(func(c):return c.get("staff",[]).has(p.id))
					reject(s,["carriers",index,"staff"],[p.id,p.id])
					reject(s,["carriers",index,"post"],home)
					reject(s,["people",p.id,"last_lane"],-1)
					reject(s,["carriers",Sim.Posts.of(s,p.id).id,"crew"],[])
		if tick>1200 and phases.size()==8: break
	# Helpers live in the Hall and collect their tool there: no fetch walk.
	assert(phases.has_all(["watch","ready","out","post","back","collect","carry","idle"]),str(phases))
	var replay:=Sim.new()
	replay.restore(bytes_to_var(var_to_bytes(captured)))
	while replay.s.tick<s.tick: replay.advance()
	assert(s==replay.s and valid(s))
	print("PASS registered households, stable roles, nine duty states on two islands, exact replay and %d corrupt assignments rejected"%rejects)
	quit()
