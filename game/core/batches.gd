extends RefCounted

# A finished good leaves at once, as in Settlers II: the worker makes one
# piece and carries it out before starting on the next (RttR
# figures/nofWorkman.cpp:52-66). The drawings show whole batches with the
# pieces laid aside on a rack. DONE is the point of a drawing at which
# the last piece is finished and still in the worker's hands; nothing
# after it is shown. Trades in PIECES finish several pieces one by one.
# Every piece plays the same first cycle, so that no rack ever fills.
const Book=preload("catalog.gd")

# Seconds set aside in a recipe for one walk to the flag and back.
const ERRAND:=1.

const DONE:={
	"shieldmaker":.28,"swordsmith":.29,"armourer":.42,"cordwainer":.28,"bowyer":.28,
	"mint":.385,"joiner":.36,"saddler":.355,"glassworks":.255,"fitter":.255,
	"well":.27,"butcher":.505,"quartermaster":.36,
	"toolwright":.86,"pan":.8,"smith":.885,"foundry":.9,"kiln":.93,"pantry":.915,"apiary":.9,
	"stable":.8,"ranch":.94,"loom":.95,"mill":.84,"oven":.96,"pastryshop":.94,"copperpit":.76,
	"smeltery":.88,"compassmaker":.93,"chartroom":.94,"dyeplot":.95,"dyer":.83,"tailor":.83,
	"loft":.66,"reedbed":.89,"papermill":.97,"inkworks":.97,"printer":.9,"bindery":.94,
	"sandpit":.84,"olive":.84,"oil":.86,"saw":.86,"brew":.95,"tanner":.9,
	"claypit":.87,"potter":.87,"saltern":.87,"dairy":.87,"cheese":.87,"orchard":.87,"press":.87,"kitchen":.87,
	"fold":.76,"mine":.49,"coalpit":.49,"goldpit":.49,"granitepit":.49
}
# Number of pieces and where in the drawing the second and later ones
# begin: the butcher takes the hide off first and then ties the meat.
const PIECES:={
	"armourer":[2,0.],"cordwainer":[3,0.],"bowyer":[3,0.],
	"joiner":[2,0.],"saddler":[2,0.],"glassworks":[3,0.],"fitter":[3,0.],
	"butcher":[2,.41],"quartermaster":[2,0.]
}

# How often a drawing repeats its work, whatever the workshop makes today.
const DRAWN:={"shieldmaker":3,"swordsmith":3,"armourer":2,"cordwainer":3,"bowyer":3}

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
static func seconds(kind:String) -> float:
	return Book.RECIPES[kind].seconds-ERRAND*units(kind)

# The share of the working time at which a piece is finished.
static func mark(kind:String,index:int) -> float:
	var count:=pieces(kind)
	if count==1 or index>=count-1:return 1.
	var first:float=DONE[kind]
	var next:float=first-PIECES[kind][1]
	return (first+index*next)/(first+(count-1)*next)

# The working time of a batch as a point in the drawing.
static func sheet(kind:String,ratio:float) -> float:
	var last:float=DONE.get(kind,1.)
	var count:=pieces(kind)
	if ratio<=0. or count==1:return maxf(0.,ratio)*last
	if ratio>=1.:return last
	var next:float=last-PIECES[kind][1]
	var along:float=ratio*(last+(count-1)*next)
	if along<last:return along
	return PIECES[kind][1]+fmod(along-last,next)

# Where in the drawing the piece after `made` finished ones begins.
static func opening(kind:String,made:int) -> float:
	return PIECES[kind][1] if made and PIECES.has(kind) else 0.
