extends RefCounted

const Fleet=preload("fleet.gd")
const Load=Fleet.Activity.Load
const Pen=Fleet.Pen
const INK:=Color("362437")
const GOLD:=Color("ffdc8c")
const TAR:=Color("6b3530")
const LIGHT:=Color("ffc363")
const BROWN:=Color("bb6638")

# A covered order is one marked chest per commodity. Ship's timbers
# and rolls of canvas instead travel in open slings to the frame.
static func delivery(b:Dictionary,ratio:float,cargo:Array) -> Dictionary:
	if b.kind!="yard" or (b.stage>=2 and not b.has("skiff_for")):
		return {"lot":cargo,"phase":ratio,"supply":-1}
	var runs:=Load.trips(b)
	var lap:=mini(runs-1,floori(ratio*runs))
	var material:int=0 if lap==0 else (1 if b.has("skiff_for") else b.stage+1)
	var kind:String=["log","board","cloth"][material]
	return {"lot":[kind,kind],"phase":ratio*runs-lap,"supply":material}

static func stack(p:Vector2,size:int,i:int) -> Vector2:
	return p-Vector2(0,13+(size-1-i)*13)

static func mount(pier:Dictionary) -> Vector2:
	return pier.places[-1]+Vector2(pier.axis.x*18,0)

static func end(pier:Dictionary,vessel:Array,i:int,t:float,supply:int) -> Vector2:
	if supply<0:return Fleet.deck(vessel,i,t)
	var along:Vector2=pier.axis
	var depth:float=[-10.,-14.,-26.][supply]
	return pier.berth+along*(i*24-12)+Vector2(0,depth)

# The raised boom turns around a vertical post. Angular foreshortening
# changes the projected height of the block as it swings out.
static func top(base:Vector2,x:float) -> Vector2:
	var span:=sqrt(maxf(0.,60.*60.-(x-base.x)**2))
	return Vector2(x,base.y-78.+.34*(span-60.))

static func swing(a:Vector2,b:Vector2,pivot:Vector2,u:float,rise:float,slew:float,drop:float,land:float) -> Vector2:
	var x:=lerpf(a.x,b.x,smoothstep(slew,drop,u))
	var suspended:=top(pivot,x).y+23.
	if u<slew:return Vector2(x,lerpf(a.y,suspended,smoothstep(rise,slew,u)))
	return Vector2(x,lerpf(suspended,b.y,smoothstep(drop,land,u)))

static func motion(pier:Dictionary,vessel:Array,t:float,run:Dictionary) -> Dictionary:
	var count:int=run.lot.size()
	var phase:float=run.phase
	var state:=Load.holds(phase,count)
	var i:int=state.slot
	var beat:float=state.beat
	var planks:PackedVector2Array=pier.planks
	var stop:=planks[1]
	var start:=planks[0]
	var wagon:=start.lerp(stop,Load.travel(phase))
	var root:=mount(pier)
	var rest:=top(root,stop.x)+Vector2(0,22)
	var source:=stack(stop,count,i)
	var target:=end(pier,vessel,i,t,run.supply)
	var hook:Vector2
	if phase<Load.ARRIVE:
		hook=rest.lerp(source,smoothstep(Load.ARRIVE*.43,Load.ARRIVE,phase))
	elif beat<Load.UNHOOK:
		hook=swing(source,target,root,beat,Load.LIFT,Load.SWING,Load.LOWER,Load.LAND)
	else:
		var next:=rest if i+1==count else stack(stop,count,i+1)
		hook=swing(target,next,root,beat,Load.UNHOOK,.82,.944,1.)
	state.merge({"goods":run.lot,"items":run.supply,"wagon":wagon,
		"roll":floori(wagon.distance_to(start)*1.3)%8,
		"visible":smoothstep(.0,.045,minf(phase,1.-phase)),
		"tip":top(root,hook.x),"hook":hook,"target":target})
	return state

static func idle(pier:Dictionary) -> Dictionary:
	var tip:=top(mount(pier),pier.planks[1].x)
	return {"tip":tip,"hook":tip+Vector2(0,22),"beat":0.,"visible":0.,"items":-1,"held":false}

static func cord(on,a:Vector2,b:Vector2,colour:=GOLD) -> void:
	on.draw_line(a,b,Color(INK,colour.a),1.8)
	on.draw_line(a,b,colour,.83)

static func timber(on,a:Vector2,b:Vector2,width:float) -> void:
	var v:=(b-a).orthogonal().normalized()
	if v.dot(Vector2(-.5,-1))<0.:v=-v
	on.draw_line(a,b,INK,width+1.6)
	on.draw_line(a,b,TAR,width)
	on.draw_line(a+v*.45,b+v*.45,BROWN,width-.88)
	v*=(width-1.6)*.5
	on.draw_line(a+v,b+v,LIGHT,.84)

static func derrick(on,pier:Dictionary,m:Dictionary) -> void:
	var base:=mount(pier)
	var head:=base-Vector2(0,88)
	var heel:=base-Vector2(0,47)
	var upper:Vector2=m.tip
	var sign_x:float=pier.axis.x
	var winch:Vector2=pier.places[-1]+Vector2(18*sign_x,-22)
	var stay:=base+Vector2(sign_x*8,0)
	# Two feet on the boards with a shrouded post between them.
	timber(on,stay,base-Vector2(0,20),3.7)
	timber(on,base,head-Vector2(0,2),5.6)
	for z in [3.,8.,42.,52.,68.,75.]:
		on.draw_rect(Rect2(base-Vector2(4,z+1),Vector2(8,3)),INK)
		on.draw_rect(Rect2(base-Vector2(3,z),Vector2(6,1)),Color("aa9780"))
	timber(on,heel,upper,3.8)
	cord(on,heel,upper-Vector2(0,4))
	cord(on,head,upper-Vector2(0,4))
	cord(on,winch,head+Vector2(-sign_x*3,0))
	cord(on,head,upper)
	var block:Vector2=m.hook-Vector2(0,13)
	cord(on,upper,block)
	cord(on,upper+Vector2(2,0),block+Vector2(2,0),Color("b17b51"))
	for p in [heel,head,upper,block]:Pen.Frames.draw(on,Fleet.GEAR,3,p)
	if m.held or (m.beat>=Load.LAND and m.beat<Load.UNHOOK):
		for d in [-1,1]:cord(on,block,m.hook+Vector2(d*6,-1))
	else:
		on.draw_arc(block+Vector2(1,6),2.,-.3,PI*1.6,8,INK,1.6)

static func lot(on,m:Dictionary,i:int,p:Vector2,opacity:float) -> void:
	if m.items<0:Fleet.crate(on,m.goods[i],p,opacity)
	else:Pen.Frames.draw(on,Fleet.GEAR,5+m.items,p,1.,Color(Color.WHITE,opacity))

static func trolley(on,pier:Dictionary,m:Dictionary) -> void:
	if m.visible<=0.:return
	var p:Vector2=m.wagon
	var tint:=Color(Color.WHITE,m.visible)
	cord(on,p-Vector2(0,6),pier.places[-1]-Vector2(0,9),Color(GOLD,m.visible))
	Pen.Frames.draw(on,Fleet.GEAR,8+m.roll,p,1.,tint)
	for i in range(m.cart,m.goods.size()):
		lot(on,m,i,stack(p,m.goods.size(),i),m.visible)

static func suspended(on,m:Dictionary) -> void:
	if m.held:lot(on,m,m.slot,m.hook,1.)
	elif m.items>=0 and m.beat>=Load.LAND:
		# The open sling is taken below the rail as the tackle returns.
		var lower:=smoothstep(.82,.99,m.beat)
		lot(on,m,m.slot,m.target+Vector2(0,lower*4),1.-lower)
