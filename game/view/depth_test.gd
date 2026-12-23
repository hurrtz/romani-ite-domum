extends SceneTree

const Depth=preload("depth.gd")

# The town changes from picture to picture: people come into view and leave
# it. Two houses in one row must never change places because of that.
func _initialize() -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=17
	var row:=[]
	for i in 40:row.append([float(i/8)*56.,"house",i])
	for shot in 60:
		var items:=row.duplicate()
		for i in rng.randi_range(0,200):items.append([rng.randf_range(-90,330),"person",100+i])
		var drawn:=Depth.sorted(items)
		assert(drawn.size()==items.size())
		var seen:=-1
		for i in drawn.size():
			assert(i==0 or drawn[i-1][0]<=drawn[i][0]+.001)
			if drawn[i][1]!="house":continue
			assert(drawn[i][2]>seen,"Houses of one row changed places")
			seen=drawn[i][2]
		assert(seen==39)
	# Far below the origin and without a place on the ground.
	assert(Depth.sorted([[INF,1],[-300.5,2],[-300.5,3],[-INF,4],[0.,5]]).map(func(o):return o[1])==[4,2,3,5,1])
	assert(Depth.sorted([]).is_empty())
	for file in ["life","duels","onager","watch"]:
		var code:=FileAccess.get_file_as_string("res://view/%s.gd"%file)
		assert("Depth." in code and "sort_custom(func(a,b):return a[0]<b[0])" not in code and "sort_custom(func(a, b): return a[0] < b[0])" not in code)
	print("PASS stable drawing order")
	quit()
