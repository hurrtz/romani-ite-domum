extends SceneTree

const Village = preload("village.gd")
const G = preload("grid.gd")

# The nearest plot that takes this building under the Settlers II rules.
func legal(v,kind:String,auto_road:=true) -> int:
	for plot in G.near(G.HOME,7.5):
		if v.can_build(plot,kind,auto_road)=="":return plot
	return -1

# Several starting villages have no medium plot inside the first border
# (steep ground leaves small plots only). There a small workshop stands
# in for the medium one, under the same road and site checks.
func workshop(v,kind:String,small:String,auto_road:=true) -> Array:
	var plot:=legal(v,kind,auto_road)
	if plot<0:
		kind=small
		plot=legal(v,kind,auto_road)
	assert(plot>=0,"No plot for %s on seed %d"%[kind,v.s.seed])
	return [plot,kind]

func _init() -> void:
	var saws:=0
	var wharves:=0
	for world_seed in range(32):
		var v := Village.new()
		v.start(world_seed)
		for cell in v.s.sites:
			assert(v.connected(cell))
			assert(v.s.land[cell] == "")
			assert(not v.s.roads.has(cell))
		assert(v.linked.has(G.at(-3, 1)))
		# The main street keeps one free point between its flags.
		assert(v.add_flag(G.at(-2,1))=="Leave one point between flags")
		assert(v.build(G.HOME, "post") != "")
		assert(v.build(G.at(-4, 1), "saw") != "")
		var first:=workshop(v,"saw","kiln")
		var saw:int=first[0]
		assert(v.build(saw,first[1])=="")
		assert(v.build(saw,"house")!="")
		# Build without a road, then join the door's own flag to the
		# nearest flag a road can reach. Skip plots whose flag is boxed in.
		var mill:=-1
		for kind in ["mill","well"]:
			for plot in G.near(G.HOME,7.5):
				if v.can_build(plot,kind,false):continue
				var saved:Dictionary=v.s.duplicate(true)
				assert(v.build(plot,kind,false)=="")
				# A door on an existing flag is connected at once.
				if v.connected(plot):
					v.s=saved
					v.reindex()
					continue
				var flags:Array=v.s.markers.keys().filter(func(f):return f!=v.front(plot))
				flags.sort_custom(func(a,b):return G.hops(a,plot)<G.hops(b,plot) or (G.hops(a,plot)==G.hops(b,plot) and a<b))
				for flag in flags:
					if v.pave(plot,flag)=="":
						mill=plot
						break
				if mill>=0:break
				v.s=saved
				v.reindex()
			if mill>=0:break
		assert(mill>=0 and v.connected(mill))
		assert(v.build(G.at(-1, -3), "pier") != "")
		var coasts:=[]
		for plot in G.near(G.HOME,7.5):
			if v.can_build(plot,"wharf")=="":coasts.append(plot)
		if coasts:
			wharves+=1
			assert(v.build(coasts[0], "wharf") == "")
			for plot in coasts.slice(1):assert(v.build(plot, "wharf") != "")
		assert(v.count(first[1]) == 0 and v.count(first[1], false) == 1)
		if first[1]=="saw":saws+=1
	print("medium workshops on %d of 32 seeds, a wharf on %d"%[saws,wharves])
	assert(saws>=16 and wharves>=8)
	var adjacent := Village.new()
	adjacent.start()
	var lodge := G.at(-3,0)
	# Buildings never stand side by side. A well two points from the
	# lodge still reaches it by road, never across the open ground.
	var saw := G.at(-2,-1)
	assert(G.hops(lodge,saw)==2)
	assert(adjacent.build(saw,"well") == "")
	var path := adjacent.route(lodge,saw)
	assert(path.size()>3 and path.front()==lodge and path[1]==G.at(-3,1) and path.back()==saw, "Adjacent workshops must use the road: %s" % [path])
	for cell in path.slice(1,-1):assert(adjacent.s.roads.has(cell))
	assert(adjacent.remove_road(G.at(-3,1))=="")
	assert(not adjacent.connected(lodge) and adjacent.connected(saw))
	assert(adjacent.s.markers.has(adjacent.front(saw)))
	print("PASS site constraints, road editing and 32 starting villages")
	quit()
