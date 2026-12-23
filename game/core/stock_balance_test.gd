extends SceneTree

const Village=preload("voyage.gd")
const Orders=Village.ToolOrders
const Kit=Orders.Equipment

func _init() -> void:
	var sim:=Village.new()
	sim.begin_free(144,"village")
	var s:=sim.s
	for kit in s.equipment:s.equipment[kit]=2
	var bench:={"kind":"smith","stock":{}}
	s.sites[1]=bench
	# Two weavers' shears and one awl are missing: trades of our own.
	for site in [2,3,4]:
		s.sites[site]={"kind":"fold" if site<4 else "tanner","stock":{},"lacking":"x","ready":true,"paused":false,"closing":false}
	var need:=Orders.demand(s)
	var own:=need.keys().filter(func(kit):return Kit.shop(kit)=="smith" and not Orders.START.has(kit))
	for kit in need:s.equipment[kit]=0
	own.sort_custom(func(a,b):return need[a]>need[b])
	assert(Orders.next(s,"smith")==own[0] and need[own[0]]==2)
	Orders.start(s,1)
	assert(bench.making==own[0])
	bench.erase("making")
	bench.stock["kit/axe"]=1
	s.freight={0:{"good":"kit/axe","aboard":false}}
	assert(Orders.supply(s).axe==3)
	s.freight[0].aboard=true
	bench.stock.clear()
	assert(Orders.supply(s).axe==3)
	s.tool_orders=["die"]
	assert(Orders.next(s,"smith")=="die")
	s.erase("tool_orders")
	s.freight.clear()
	# Once nobody waits, the tools of Settlers II are drawn by priority.
	for i in [2,3,4]:s.sites.erase(i)
	assert(Orders.START.values().reduce(func(a,b):return a+b)==30)
	for kind in ["toolwright","smith"]:
		var kits:=Orders.START.keys().filter(func(kit):return Kit.shop(kit)==kind)
		var tickets:int=kits.reduce(func(sum,kit):return sum+Orders.START[kit],0)
		var drawn:={}
		for draw in tickets:
			var kit:=Orders.next(s,kind,{},draw)
			drawn[kit]=drawn.get(kit,0)+1
		assert(kits.all(func(kit):return drawn.get(kit)==Orders.START[kit]) and drawn.size()==kits.size(),str(drawn))
	# The player's own priorities, and none at all.
	for kit in Orders.START:
		if Kit.shop(kit)=="smith" and kit!="bow":assert(Orders.change(s,kit,0)=="")
	for draw in 5:assert(Orders.next(s,"smith",{},draw)=="bow")
	assert(Orders.valid(s))
	assert(Orders.change(s,"bow",0)=="" and Orders.next(s,"smith",{},4)!="")
	assert(Orders.change(s,"bow",11)!="" and Orders.change(s,"harp",1)!="")
	for kit in Orders.START:Orders.change(s,kit,Orders.START[kit])
	assert(not s.has("toolkit"))
	for bad in [{},{"axe":2},{"axe":11},{"harp":3},{"axe":true},[]]:
		s.toolkit=bad
		assert(not Orders.valid(s))
	s.erase("toolkit")
	# A computer player orders what its people wait for.
	s.sites[2]={"kind":"lodge","stock":{},"lacking":"axe","ready":true,"paused":false,"closing":false}
	s.equipment.axe=0
	Orders.restock(sim)
	assert(s.tool_orders==["axe"])
	print("PASS orders, tools of our own trades, tools drawn by priority, the player's settings and the computer player's orders")
	quit()
