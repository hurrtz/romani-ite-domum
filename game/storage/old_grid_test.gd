extends SceneTree

const Old=preload("old_grid.gd")
const G=Old.G

func _init() -> void:
	var plots:={}
	for y in range(-18,19):
		for x in range(-18,19):
			var address:=684+x+37*y
			var n:=Old.plot(address)
			assert(n==G.at(x,y) and not plots.has(n))
			assert(G.seed_key(n)==address)
			plots[n]=address
			if x<18:assert(Old.link(address*1369+address+1)==G.edge(n,n+1))
			if y<18:assert(Old.link(address*1369+address+37)==G.edge(n,n+G.SIDE))
	var edge:=684*1369+721
	var hall:=G.HOME
	var flag:=G.at(0,1)
	var end:=G.at(1,1)
	var road:=G.edge(hall,flag)
	var s:={"sites":{684:{"facing":37},722:{"facing":-1,"tending":{"tree":723,"trail":[722,723]}}},
		"markers":{721:true},"wear":{edge:17.5},"links":{edge:true},"fortified":{edge:true},
		"plots":{723:722},"shift":{0:722},"turns":{2:684},"last_supplier":722,
		"landmarks":{722:{}},"report":{"cell":722},"mission":{"cell":722,"post":684,"route":[684,721,722],"crew":[684]},
		"fair":{"site":722,"path":[684,721,722],"edge":1},
		"people":{684:{"site":722,"home":684,"path":[684,721,722],"outing":{"trail":[722,723]},"position":1.4}},
		"carriers":[{"line":[684,721],"trip":[684,721,722],"staff":[684],"post":721,"position":.31,"job":722}],
		"freight":{722:{"from":684,"to":722,"cursor":1,"path":[684,721,722]}},
		"wildlife":[{"home":723,"from":723,"cell":722,"hunter":684}],"mules":[{"home":684,"site":-1}],
		"guards":[{"station":722,"path":[684,721,722]}],"returning":[{"route":[684,721]}]}
	var legacy:=s.duplicate(true)
	s.opponent=legacy.duplicate(true)
	assert(Old.upgrade(s))
	var other:Dictionary=s.opponent
	s.erase("opponent")
	assert(other==s)
	assert(s.sites[hall].facing==G.SIDE and s.sites[end].facing==-1)
	assert(s.sites[end].tending.tree==end+1 and s.sites[end].tending.trail==[end,end+1])
	assert(s.wear[road]==17.5 and s.links[road] and s.fortified[road])
	assert(s.plots[end+1]==end and s.shift[0]==end and s.turns[2]==hall and s.last_supplier==end)
	assert(s.report.cell==end and s.landmarks.has(end) and s.mission.post==hall and s.mission.cell==end and s.mission.crew==[684])
	assert(s.mission.route==[hall,flag,end] and s.fair.path==s.mission.route and s.fair.site==end and s.fair.edge==1)
	assert(s.people[684].site==end and s.people[684].home==hall and s.people[684].path==s.mission.route and s.people[684].position==1.4)
	assert(s.people[684].outing.trail==[end,end+1])
	assert(s.carriers[0]=={"line":[hall,flag],"trip":[hall,flag,end],"staff":[684],"post":flag,"position":.31,"job":722})
	assert(s.freight[722]=={"from":hall,"to":end,"cursor":1,"path":[hall,flag,end]})
	assert(s.wildlife[0]=={"home":end+1,"from":end+1,"cell":end,"hunter":hall})
	assert(s.mules[0]=={"home":hall,"site":-1} and s.guards[0].station==end and s.guards[0].path==s.mission.route)
	assert(s.returning[0].route==[hall,flag])
	for bad in [-1,1369,true,684.0,null,{}]:
		var broken:=legacy.duplicate(true)
		broken.people[684].path[0]=bad
		assert(not Old.upgrade(broken))
	for change in [{"sites":[]},{"wear":{1.5:1}},{"links":{721*1369+684:true}},{"plots":{722:"684"}},{"guards":[null]},{"mules":5}]:
		var broken:=legacy.duplicate(true)
		broken.merge(change,true)
		assert(not Old.upgrade(broken))
	print("PASS 1369 original addresses, link encoding, both islands, journeys, historic reports and non-spatial ids")
	quit()
