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
	for site in [2,3,4]:
		s.sites[site]={"kind":"lodge" if site<4 else "mine","stock":{},"lacking":"axe" if site<4 else "pick","ready":true,"paused":false,"closing":false}
	s.equipment.axe=0
	s.equipment.pick=0
	assert(Orders.next(s,"smith")=="axe")
	Orders.start(s,bench)
	assert(bench.making=="axe" and Orders.next(s,"smith")=="pick")
	bench.erase("making")
	bench.stock["kit/axe"]=1
	s.freight={0:{"good":"kit/axe","aboard":false}}
	assert(Orders.supply(s).axe==1)
	s.freight[0].aboard=true
	bench.stock.clear()
	assert(Orders.supply(s).axe==1)
	s.tool_orders=["die"]
	assert(Orders.next(s,"smith")=="die")
	s.erase("tool_orders")
	s.freight.clear()
	for i in [2,3,4]:s.sites.erase(i)
	for kind in ["toolwright","smith"]:
		var eligible:=Kit.LABELS.keys().filter(func(kit):return Kit.shop(kit)==kind)
		for kit in eligible:s.equipment[kit]=1
		s.equipment[eligible.back()]=0
		assert(Orders.next(s,kind)==eligible.back())
		for i in eligible.size()+1:
			var kit:=Orders.next(s,kind)
			s.equipment[kit]+=1
		assert(eligible.all(func(kit):return s.equipment[kit]==2))
	print("PASS largest shortages, outstanding work, pickup accounting, orders and convergence across the full tool chest")
	quit()
