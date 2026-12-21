extends SceneTree

const Relief=preload("relief.gd")
const Plans=Relief.Plans
const G=Relief.G

# The RttR leveller (figures/nofPlaner.cpp): out one edge, the five
# points beside the site that are not the flag, back to the site.
func _init() -> void:
	assert(Plans.LEVEL_SECONDS==13 and Relief.strikes().size()==5)
	var edge:=G.pos(G.HOME+1).distance_to(G.pos(G.HOME))
	var high:=0.
	for facing in G.FAN:
		for turn in 4:
			var ring:=Plans.ring(facing)
			assert(ring.size()==5 and facing not in ring)
			var before:=Relief.MEETING
			var visited:=[]
			var held:=false
			var count:=Plans.LEVEL_SECONDS*60
			for i in count+1:
				var pose:=Relief.surveyor(i/60.,facing,turn)
				var advance:=before.distance_to(pose.foot)
				assert(advance<=edge/Relief.WALK/60.+.0001)
				high=maxf(high,advance)
				if pose.frame>=0 and i<count:
					if not held:visited.append(pose.foot)
					held=true
				else:
					held=false
				before=pose.foot
			assert(before.distance_to(Relief.MEETING)<.01 and visited.size()==5)
			for k in 5:
				var spot:=G.pos(G.HOME+ring[k],turn)-G.pos(G.HOME,turn)
				assert(visited[k].is_equal_approx(spot))
				assert(not spot.is_equal_approx(G.pos(G.HOME+facing,turn)-G.pos(G.HOME,turn)))
	# Each point takes the site's height when its spade work ends.
	var s:={"land":{},"rise":PackedByteArray(),"sites":{},"earth":{}}
	s.rise.resize(G.COUNT)
	var site:=G.at(10,10)
	for n in G.near(site,4.):
		s.land[n]=""
		s.rise[n]=20
	s.rise[site]=10
	var facing:int=G.FAN[2]
	var steps:=Relief.circuit(facing)
	var done:=0
	var t:=0.
	while t<Plans.LEVEL_SECONDS:
		var after:=snappedf(t+.1,.1)
		done+=Relief.level(s,site,facing,t,after).size()
		t=after
		var expected:=0
		for step in steps:
			if step.has("point") and step.finish<=t:expected+=1
		assert(done==expected)
	assert(done==5 and s.levelled.size()==5 and s.rise[site+facing]==20 and s.earth[site]==Relief.flat())
	for n in Plans.ring(facing):assert(s.rise[site+n]==10 and s.levelled[site+n]==10)
	print("PASS leveller visits the five points beside the site in all bearings, never the flag, maximum %.2f pixels per frame at 60 Hz"%high)
	quit()
