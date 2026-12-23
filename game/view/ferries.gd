extends RefCounted

const Fleet=preload("fleet.gd")
const Lens=preload("lens.gd")
const Haul=preload("hauling.gd")
const Posts=Haul.Relay.Posts
const Pen=Fleet.Pen
const BOARD:=.84

# The first and last part of the walk is a short plank pier. Keep the
# boat moored at its end while the rower handles parcels at the flag.
static func channel(on,town,line:Array) -> void:
	for pair in [[line[0],line[1]],[line[-1],line[-2]]]:
		var start:=Lens.ground(town.s,pair[0])
		Fleet.span(on,start,start.lerp(Lens.ground(town.s,pair[1]),BOARD-.1),.4)
	for i in range(1,line.size()-1):
		var p:=Lens.ground(town.s,line[i]).round()
		var v:=Lens.pos(line[i+1])-Lens.pos(line[i-1])
		p+=(v*Vector2(1,2)).normalized().orthogonal()*Vector2(23,12)
		on.draw_line(p-Vector2(7,0),p+Vector2(7,0),Color("ccfaff88"),2.)
		for item in [[6,8,"213c46"],[4,6,"ee8443"],[4,2,"ffebbe"]]:
			var size:=Vector2(item[0],item[1])
			on.draw_rect(Rect2(p-Vector2(size.x*.5,4.+size.y*.5),size),Color(item[2]))
		on.draw_line(p-Vector2(0,8),p-Vector2(0,10),Color("ffe189"),2.)

# Return true only while the person is in the boat. On land the same
# porter and load use their ordinary walking and flag transfer poses.
static func place(items:Array,path:Array,u:float,sign_x:int,good:String) -> bool:
	var end:=float(path.size()-1)
	var distance:=clampf(u,BOARD,end-BOARD)
	var aboard:=u>=BOARD and u<=end-BOARD
	var p:=Lens.point(path,distance)
	var i:=floori(distance)
	var axis:=(Lens.pos(path[i+1])-Lens.pos(path[i]))*(-1. if sign_x<0 else 1.)
	items.append([p.y,"ferry",p,axis,aboard,aboard and sign_x!=0,good if aboard else ""])
	return aboard

static func worker(on,items:Array,p:Dictionary,lane:Dictionary) -> bool:
	if p.has("row_to"):
		var u:=Posts.Residents.distance(on.model.s,p,on.fraction)
		if u>=p.row_to:return false
		return place(items,p.path.slice(0,p.row_to+1),u,1,p.get("rescued",[""])[0])
	if not lane.has("boat"):return false
	if p.phase=="post":
		var first:int=lane.line.find(p.path.front())
		var sign_x:=signi(lane.line.find(p.path.back())-first)
		var u:=Posts.Residents.distance(on.model.s,p,on.fraction)
		var at:=first+u*sign_x
		if p.site==Posts.station(lane):
			at=lerpf(at,Posts.middle(lane.line),smoothstep(p.path.size()-2.,p.path.size()-1.,u))
		return place(items,lane.line,at,sign_x,"")
	var at:float=lane.line.find(p.site)
	if p.phase=="ready" and p.site==Posts.station(lane):at=Posts.middle(lane.line)
	return place(items,lane.line,at,0,"")

static func delivery(on,items:Array,lane:Dictionary) -> bool:
	var u:float=Haul.along(lane,on.fraction)*(lane.line.size()-1)
	if place(items,lane.line,u,int(signf(lane.velocity)),Haul.outside(on.model.s,lane)):
		on.carriers[lane.id]=items.back()[2]
		return true
	return false

static func draw(on,item:Array,t:float) -> void:
	var p:Vector2=item[2]
	var axis:Vector2=item[3]
	var rocking:=Vector2(0.,sin(t*2.7+p.x*.018)*.85)
	var phase:=.15+fposmod(t,1.)/72. if item[5] else .15
	var stage:=Fleet.Stage.SKIFF if item[4] else Fleet.Stage.MOORED
	var boat:=[p.y,"skiff",p+rocking,stage,axis,float(item[5]),phase]
	Fleet.water(on,boat,t)
	Fleet.draw(on,boat,t)
	if item[6]:
		var bow:=Vector2(15 if axis.x>=0 else -15,-10 if axis.y>=0 else -15)
		Pen.parcel(on,item[6],p+rocking+bow)
