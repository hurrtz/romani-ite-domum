extends "page.gd"

# How busy each trade is (RttR iwBuildingProductivities).
func title() -> String:
	return "Productivity"

func rows() -> Array:
	var sums:={}
	for b in sim.s.sites.values():
		if not b.ready or b.closing or b.kind not in Book.RECIPES:continue
		if not sums.has(b.kind):sums[b.kind]=[0,0]
		sums[b.kind][0]+=1
		sums[b.kind][1]+=maxi(0,sim.Reports.summary(b).percent)
	var list:=[]
	for group in Book.GROUPS.values():
		for kind in group:
			if sums.has(kind):list.append([kind,sums[kind][0],sums[kind][1]/sums[kind][0]])
	return list

func deep() -> int:
	return maxi(1,ceili(rows().size()/2.)) if rows().size()>8 else maxi(1,rows().size())

func size(_on) -> Vector2:
	return Vector2(592 if rows().size()>8 else 288,deep()*30)

func draw(on) -> void:
	var list:=rows()
	if not list:on.centered("No workshops yet",area(0,0,box.size.x,box.size.y),16,on.DIM,on.normal)
	for i in list.size():
		var x:=floori(i/float(deep()))*304.
		var y:=i%deep()*30.
		on.write(Book.NAMES[list[i][0]]+(" (%d)"%list[i][1] if list[i][1]>1 else ""),at(x,0).x,at(0,y+18).y,15,on.INK)
		on.gauge(area(x+150,y+6,94,14),list[i][2]*.01,on.GOOD if list[i][2]>=50 else on.RED)
		on.write("%d %%"%list[i][2],at(x+244,0).x,at(0,y+18).y,15,on.INK,on.heavy,on.R,44)
