extends SceneTree

const Order = preload("assembly.gd")

func _init() -> void:
	var trips:=0
	var pieces:=0
	for kind in Order.Plans.PLANS:
		var bill:Dictionary=Order.Book.COST[kind].duplicate()
		var loads:=Order.batches(kind)
		var total:={}
		var last:=-1
		for load in loads:
			assert(Order.ORDER.find(load.good)>-1 and Order.ORDER.find(load.good)>=last)
			last=Order.ORDER.find(load.good)
			assert(load.count in [1,2,3])
			total[load.good]=total.get(load.good,0)+load.count
			pieces+=load.count
		assert(total==bill)
		if Order.Plans.crew(kind)>=4:
			trips+=loads.size()
		var ground:=bill.duplicate()
		for frame in 1+Order.Plans.assembly(kind)*60:
			var stage:=float(frame)/(Order.Plans.assembly(kind)*60)
			var view:=Order.place(kind,stage,bill)
			var cargo:Dictionary=view.cargo
			if not cargo.is_empty():
				assert(view.rig and view.raised>=0 and view.raised<=1 and cargo==loads[view.index])
				assert(view.time>=Order.LOAD and view.time<Order.LOWER)
			for good in bill:
				assert(view.stock[good]>=0 and view.stock[good]<=ground[good])
				assert(view.stock[good]+(cargo.count if cargo.get("good")==good else 0)<=bill[good])
			ground=view.stock
		assert(bill==Order.Book.COST[kind] and ground.values().all(func(n):return n==0))
		assert(Order.place(kind,0,bill).stock==bill)
	print("PASS %d winch trips and %d materials in order, reserved for the site until completion"%[trips,pieces])
	quit()
