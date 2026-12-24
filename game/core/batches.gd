extends RefCounted

# A finished good leaves at once, as in Settlers II: the worker makes one
# piece and carries it out before starting on the next (RttR
# figures/nofWorkman.cpp:52-66). The drawings show whole batches with the
# pieces laid aside on a rack. DONE is the point of a drawing at which
# the last piece is finished and still in the worker's hands; nothing
# after it is shown. Trades in PIECES finish several pieces one by one.
# Every piece plays the same first cycle, so that no rack ever fills.
const Book=preload("catalog.gd")
const Calendar=preload("calendar.gd")

# Seconds set aside in a recipe for one walk to the flag and back.
const ERRAND:=1.

const DONE:={
	"shieldmaker":.99,"swordsmith":.99,"armourer":.99,"cordwainer":.99,"bowyer":.99,
	"mint":.997,"joiner":.985,"saddler":.985,"glassworks":.997,"fitter":.997,
	"well":.997,"butcher":.985,"quartermaster":.985,
	"toolwright":.99,"pan":.997,"smith":.997,"foundry":.997,"kiln":.997,"pantry":.985,"apiary":.9,
	"stable":.827,"ranch":.947,"loom":.985,"mill":.985,"oven":.997,
	"sandpit":.985,"olive":.985,"oil":.985,"saw":.99,"brew":.985,"tanner":.985,
	"claypit":.99,"potter":.99,"saltern":.99,"dairy":.99,"cheese":.99,"orchard":.99,"press":.99,"kitchen":.99,
	"fold":.99,"mine":.997,"coalpit":.997,"goldpit":.997,"granitepit":.997
}
# Number of pieces and where in the drawing the second and later ones
# begin: the butcher takes the hide off first and then ties the meat.
const PIECES:={
	"armourer":[2,0.],"cordwainer":[3,0.],"bowyer":[3,0.],
	"joiner":[2,0.],"saddler":[2,0.],"glassworks":[3,0.],"fitter":[3,0.],
	"butcher":[2,.6579],"quartermaster":[2,0.]
}

static func pieces(kind:String) -> int:
	return PIECES[kind][0] if PIECES.has(kind) else 1

# What one piece of a batch adds to the workshop's stock.
static func goods(kind:String,index:int) -> Dictionary:
	var count:=pieces(kind)
	var all:=Book.products(kind)
	if count==1:return all
	if kind=="butcher":return [{"hide":1},{"meat":1}][index]
	var part:={}
	for good in all:part[good]=all[good]/count
	return part

static func units(kind:String) -> int:
	if Book.RECIPES[kind].has("tool"):return 1
	var n:=0
	for amount in Book.products(kind).values():n+=amount
	return n

# The recipe's time counts everything until the last good is at the flag.
static func seconds(kind:String,long:=1.) -> float:
	return Book.RECIPES[kind].seconds*long-ERRAND*units(kind)

# In a mine that is worked out a load takes four times as long (research.gd):
# the miners swing their picks as fast as ever, only more often.
const DEEP:=4.
static func long(b:Dictionary) -> float:
	return DEEP if b.has("deep") else 1.

# The share of the working time at which a piece is finished.
static func mark(kind:String,index:int) -> float:
	var count:=pieces(kind)
	if count==1 or index>=count-1:return 1.
	var first:float=DONE[kind]
	var next:float=first-PIECES[kind][1]
	return (first+index*next)/(first+(count-1)*next)

# A picture belongs on the screen for a ninth of a second, whatever the
# recipe takes. Settlers II lets a smith hammer for as long as the piece
# needs; until 2026-12-23 the few drawn strokes were stretched instead, down
# to one picture a second. LOOPS names how many pictures a drawing has and
# which stretches of it (first and last picture) may be played again: a round
# of blows, a turn of the mill, a stir of the pot. The last picture of such a
# stretch leads back to its first.
const RATE:=9.
const LOOPS:={
	"fold":[288,[[66,77],[100,111],[136,147],[236,245]]],
	"armourer":[208,[[22,33],[56,67],[90,101],[146,155],[168,177]]],
	"swordsmith":[256,[[8,19],[36,45],[56,65],[80,91],[108,117],[128,137],[160,171],[198,205]]],
	"shieldmaker":[288,[[44,51],[64,75],[94,103],[128,137],[186,193],[224,231],[232,239]]],
	"toolwright":[256,[[48,57],[76,87],[107,118],[144,151],[189,198]]],
	"mint":[208,[[2,53],[54,105],[106,157]]],
	"smith":[320,[[17,32],[87,100],[148,163],[203,216]]],
	"pan":[272,[[42,65],[96,119],[150,173]]],
	"mine":[256,[[5,24],[109,132],[181,204]]],
	"coalpit":[256,[[5,24],[109,132],[181,204]]],
	"goldpit":[256,[[5,24],[109,132],[181,204]]],
	"granitepit":[256,[[5,24],[109,132],[181,204]]],
	"pantry":[256,[[63,90]]],
	"apiary":[240,[[19,35],[66,81],[114,148],[165,185]]],
	"olive":[240,[[108,131],[132,155],[156,179]]],
	"sandpit":[192,[[34,61],[62,89],[90,117]]],
	"foundry":[320,[[97,128],[185,198],[241,254]]],
	"tanner":[224,[[15,28],[164,177]]],
	"stable":[352,[[113,136],[152,175]]],
	"well":[144,[[3,141]]],
	"brew":[240,[[80,107],[108,135],[136,163]]],
	"oil":[272,[[160,173],[174,187],[188,201]]],
	"claypit":[288,[[68,85],[182,187],[252,257]]],
	"potter":[224,[[36,71],[167,175]]],
	"saltern":[304,[[57,72],[125,135],[217,227]]],
	"dairy":[256,[[64,79],[144,159]]],
	"cheese":[272,[[21,34],[93,104],[236,245]]],
	"orchard":[272,[[47,60],[109,122]]],
	"press":[288,[[92,105],[134,147],[198,211],[226,239]]],
	"kitchen":[304,[[60,89],[200,229]]]
}

# One piece as a list of runs [length in pictures, first point, last point].
static var known:={}
static func runs(kind:String,made:int,long:=1.) -> Array:
	var from:=opening(kind,made)
	var key:=[kind,from,long]
	if known.has(key):return known[key]
	var last:float=DONE.get(kind,1.)
	var list:=[]
	if not LOOPS.has(kind):list.append([1.,from,last])
	else:
		var one:float=1./(LOOPS[kind][0]-2)
		var loops:=[]
		for loop in LOOPS[kind][1]:
			var a:float=(loop[0]-1.5)*one
			var b:float=(loop[1]-.5)*one
			if a>=from-.001 and b<=last+.001:loops.append([a,b,0])
		var share:=mark(kind,made)-(mark(kind,made-1) if made else 0.)
		var left:=share*seconds(kind,long)*Calendar.REAL_SECONDS*RATE-(last-from)/one
		# Every stretch gets the same time, in whole rounds.
		while loops:
			var next:Array=loops[0]
			for loop in loops:
				if loop[2]*(loop[1]-loop[0])<next[2]*(next[1]-next[0]):next=loop
			var length:float=(next[1]-next[0])/one
			if left<length*.5:break
			next[2]+=1
			left-=length
		var at:=from
		for loop in loops:
			list.append([(loop[1]-at)/one,at,loop[1]])
			for i in loop[2]:list.append([(loop[1]-loop[0])/one,loop[0],loop[1]])
			at=loop[1]
		list.append([(last-at)/one,at,last])
	known[key]=list
	return list

static func length(list:Array) -> float:
	return list.reduce(func(sum,run):return sum+run[0],0.)

# The piece in work and how much of it is done.
static func piece(kind:String,ratio:float) -> Vector2:
	var i:=0
	while i<pieces(kind)-1 and ratio>=mark(kind,i):i+=1
	var from:=mark(kind,i-1) if i else 0.
	return Vector2(i,clampf((ratio-from)/(mark(kind,i)-from),0.,1.))

# The working time of a batch as a point in the drawing.
static func sheet(kind:String,ratio:float,long:=1.) -> float:
	if ratio<=0.:return 0.
	if not DONE.has(kind):return ratio
	if ratio>=1.:return DONE[kind]
	var now:=piece(kind,ratio)
	var list:=runs(kind,int(now.x),long)
	var left:=now.y*length(list)
	for run in list:
		if left<=run[0] and run[0]>0.:return lerpf(run[1],run[2],left/run[0])
		left-=run[0]
	return DONE[kind]

# Every stretch of the drawing that was shown between two moments, for the
# sounds that belong to it.
static func shown(kind:String,before:float,now:float,long:=1.) -> Array:
	if not DONE.has(kind):return [Vector2(before,now)]
	var result:=[]
	var a:=piece(kind,clampf(before,0.,1.))
	var b:=piece(kind,clampf(now,0.,1.))
	for i in range(int(a.x),int(b.x)+1):
		var list:=runs(kind,i,long)
		var whole:=length(list)
		var from:=a.y*whole if i==int(a.x) else 0.
		var to:=b.y*whole if i==int(b.x) else whole
		var at:=0.
		for run in list:
			var lo:=maxf(from,at)
			var hi:=minf(to,at+run[0])
			if hi>lo:
				result.append(Vector2(lerpf(run[1],run[2],(lo-at)/run[0]),lerpf(run[1],run[2],(hi-at)/run[0])))
			at+=run[0]
	return result

# Where in the drawing the piece after `made` finished ones begins.
static func opening(kind:String,made:int) -> float:
	return PIECES[kind][1] if made and PIECES.has(kind) else 0.
