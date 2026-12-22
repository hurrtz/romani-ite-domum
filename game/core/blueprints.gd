extends RefCounted

# Volume in building sections, followed by the fit-out difficulty.
# These measure assembly and the crew, independent of decorative roof
# height or style. The plot size is the Settlers II one listed below.
const Book=preload("catalog.gd")
const G=preload("grid.gd")
const PLANS := {
	"cistern":[9,6],
	"forum":[10,7],
	"suncourt":[9,6],
	"indigo":[10,7],
	"tidehall":[9,6],
	"keelhouse":[10,7],
	"archive":[10,7],
	"granaries":[9,6],
	"stonecircle":[9,6],
	"grove":[9,6],
	"shieldmaker":[3,2], "swordsmith":[4,3], "armourer":[5,4],
	"cordwainer":[2,2], "bowyer":[2,2], "toolwright":[3,2],
	"reedbed":[2,1], "papermill":[5,3], "inkworks":[3,2], "printer":[4,4],
	"bindery":[3,3], "dyeplot":[2,1], "dyer":[4,2], "tailor":[3,2],
	"loft":[4,2], "copperpit":[4,3], "smeltery":[5,3], "compassmaker":[4,4],
	"chartroom":[6,4], "pastryshop":[3,2], "pavilion":[7,5],
	"stall":[3,1],
	"factor":[5,3],
	"store":[4,2], "harbour":[6,3],
	"quartermaster":[5,3],
	"court":[4,2], "terrace":[6,4],
	"joiner":[4,2], "saddler":[3,2],
	"sandpit":[2,0], "olive":[3,1], "oil":[4,3], "glassworks":[5,3],
	"fitter":[4,3],
	"butcher":[3,2],
	"house":[3,1], "well":[1,0], "wharf":[5,2], "market":[4,2], "light":[7,5], "yard":[6,3],
	"forester":[2,0], "hunter":[2,1], "lodge":[2,0], "saw":[3,2], "quarry":[2,1], "fold":[3,0], "loom":[3,2],
	"claypit":[2,0], "potter":[3,2], "farm":[3,1], "mill":[4,3], "oven":[3,2],
	"pier":[2,1], "apiary":[2,0], "pantry":[3,2], "brew":[4,2], "inn":[5,2],
	"ranch":[4,1], "tanner":[3,2], "stable":[4,2], "kiln":[2,1], "mine":[4,2], "coalpit":[4,2], "goldpit":[4,2], "granitepit":[4,2],
	"foundry":[5,3], "smith":[3,3], "pan":[2,1], "mint":[4,4], "saltern":[3,1],
	"dairy":[4,1], "cheese":[4,2], "orchard":[3,0], "press":[3,2], "kitchen":[4,2],
	"lookout":[3,2], "picket":[2,1], "post":[3,1], "barracks":[5,2], "fort":[6,3], "citadel":[8,6], "catapult":[3,2]
}

enum Size { NONE, SMALL, MEDIUM, LARGE, SPECIAL }
const SIZES := ["Occupied", "Small", "Medium", "Large", "Special"]

# Settlers II building sizes (RttR gameData/BuildingConsts.h:22-33, in the
# order of gameTypes/BuildingType.h): Hut = Small, House = Medium,
# Castle = Large, mines on a mountain point = Small. Each kind takes the
# size of its Settlers II counterpart; kinds without one follow the
# nearest: gatherers Hut, indoor workshops and gardens House, livestock
# and other large compounds Castle. Civic landmarks and the Hall keep
# Special (Castle plus a fourth shoulder). Homes are left as they were.
const SMALL_KINDS := [
	"picket","post","lookout",                                  # barracks, guardhouse, lookout tower
	"lodge","forester","quarry","pier","hunter","well",          # woodcutter, forester, quarry, fishery, hunter, well
	"sandpit","claypit","reedbed","dyeplot","apiary","pan",
	"mine","coalpit","goldpit","granitepit","copperpit","house"]
const MEDIUM_KINDS := [
	"fort","catapult",                                          # watchtower, catapult
	"saw","mill","oven","brew","foundry","smith","mint","tanner","store","yard",
	"swordsmith","armourer","shieldmaker","cordwainer","bowyer","toolwright","fitter",
	"smeltery","pantry","butcher","loom","potter","cheese","press","kitchen","pastryshop",
	"papermill","inkworks","printer","bindery","dyer","tailor","loft","compassmaker","chartroom",
	"joiner","saddler","oil","glassworks","barracks","quartermaster",
	"factor","stall","market","inn","wharf","light","pavilion","court",
	"orchard","olive","saltern"]                                # gardens and pans as broad as a workshop
const LARGE_KINDS := [
	"citadel",                                                  # fortress
	"harbour",                                                  # harbour building (castle beside the sea)
	"farm","ranch","stable","kiln",                             # farm, pig farm, donkey breeder, charburner
	"dairy","fold","terrace"]

static func size_of(kind:String) -> int:
	if kind=="hall" or kind in Book.CIVIC:return Size.SPECIAL
	if kind in LARGE_KINDS:return Size.LARGE
	if kind in MEDIUM_KINDS:return Size.MEDIUM
	# Landings and other markers on the map take no more than their plot.
	return Size.SMALL

# RttR levels only House, Castle and Harbour sites, and only when one of
# the five points beside the site that is not its flag lies at another
# height (buildings/noBuildingSite.cpp:27-44). The leveller walks out one
# edge, works each of those five points for 130 GF (JobConsts.cpp:39),
# steps on round the ring and back: 5 x 130 + 6 x 20 GF = 770 GF, about
# 13 game seconds here (1 game second = 60 GF).
const LEVEL_SECONDS := 13

static func levels(kind:String) -> bool:
	return size_of(kind)>=Size.MEDIUM

# The points the leveller works, clockwise from the flag.
static func ring(facing:int) -> Array:
	var i:=G.FAN.find(facing)
	if i<0:i=0
	var points:=[]
	for k in range(1,6):points.append(G.FAN[(i+k)%6])
	return points

static func uneven(s:Dictionary,cell:int,kind:String,facing:int) -> bool:
	if not levels(kind) or not s.has("rise"):return false
	for d in ring(facing):
		if s.land.has(cell+d) and s.rise[cell+d]!=s.rise[cell]:return true
	return false

# Levelling time of a site that needs it. A flat site starts with its
# clock at this mark, so only assembly remains.
static func grade(kind: String) -> int:
	return LEVEL_SECONDS if levels(kind) else 0

static func crew(kind: String) -> int:
	var size: int = PLANS[kind][0]
	return 3+int(size>=3)+int(size>=5)+int(size>=7)

static func assembly(kind: String) -> int:
	var size: int = PLANS[kind][0]
	var complexity: int = PLANS[kind][1]
	return ceili(1.0+1.6*size+complexity*(.85*size+1.25))

# Started walls burn if the site is given up; groundwork leaves nothing.
static func raised(b: Dictionary) -> bool:
	return b.ready or b.progress>grade(b.kind)+.0001

static func seconds(kind: String) -> int:
	return grade(kind)+assembly(kind)

static func grading(b: Dictionary) -> bool:
	return not b.ready and b.progress+.0001<grade(b.kind)

static func built(kind: String, time: float) -> float:
	return clampf((time-grade(kind))/assembly(kind),0.0,1.0)

static func label(b: Dictionary) -> String:
	if grading(b):
		return "Levelling the ground"
	var ratio := built(b.kind,b.progress)
	if ratio<.16:
		return "Setting the foundations"
	if ratio<.44:
		return "Raising the frame"
	if ratio<.8:
		return "Building the walls"
	return "Finishing the roof"

static func upgrade(s: Dictionary) -> void:
	# Active sites in earlier games had all materials before the clock began.
	# Preserve the fraction of frame construction already earned.
	for b in s.sites.values():
		if not b.ready and b.progress>0.0:
			var former := 18.0 if b.kind=="light" else 4.0
			b.progress = grade(b.kind)+clampf(b.progress/former,0.0,1.0)*assembly(b.kind)
