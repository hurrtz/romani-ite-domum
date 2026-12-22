extends SceneTree

const Breeze = preload("breeze.gd")

# Trees stand still most of the time. A gust starts and ends without a
# jump, reaches neighbours one after the other and never bends a tree far.
func _init() -> void:
	var still:=0
	var moving:=0
	var gusts:={}
	var top:=0.
	for tree in 6:
		var p:=Vector2(tree*700-1800,tree*190-500)
		var before:=Breeze.lean(144,p,0.,tree,1)
		for i in range(1,30*400):
			var t:=i/30.
			var now:=Breeze.lean(144,p,t,tree,1)
			assert(absf(now)<=Breeze.LEAN)
			# At most half a pixel in a thirtieth of a second at the crown.
			assert(absf(now-before)*90.<.5,str([tree,t,before,now]))
			if now:
				moving+=1
				gusts[floori((t-p.dot(Breeze.TOWARDS)/Breeze.SPEED)/Breeze.EVERY)]=true
			else:still+=1
			top=maxf(top,absf(now))
			before=now
	assert(still>moving*4 and moving>1000,str([still,moving]))
	assert(gusts.size()>=8 and top>Breeze.LEAN*.6,str([gusts.size(),top]))
	# Upwind trees lean first.
	var first:=INF
	var second:=INF
	for i in 30*200:
		if first==INF and Breeze.lean(144,Vector2.ZERO,i/30.,1,1):first=i/30.
		if first<INF and second==INF and Breeze.lean(144,Vector2(520,0),i/30.,1,1):second=i/30.
	assert(second-first>1. and second-first<3.,str([first,second]))
	# A thousand trees in sight cost little.
	var start:=Time.get_ticks_usec()
	for i in 20000:Breeze.lean(144,Vector2(i,i),3.,i,1)
	var cost:=(Time.get_ticks_usec()-start)/20000.
	assert(cost<4.,str(cost))
	print("PASS %d gusts in 400 seconds, trees still %.0f %% of the time, crowns move up to %.1f pixels, %.2f microseconds a tree"%[gusts.size(),100.*still/(still+moving),top*90,cost])
	quit()
