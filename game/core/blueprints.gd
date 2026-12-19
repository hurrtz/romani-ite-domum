extends RefCounted

# Volume in building sections, followed by the fit-out difficulty.
# These measure construction, independent of decorative roof height or style.
const Book=preload("catalog.gd")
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
	"store":[4,2],
	"quartermaster":[5,3],
	"court":[4,2], "terrace":[6,4],
	"joiner":[4,2], "cooper":[3,2], "saddler":[3,2],
	"sandpit":[2,0], "olive":[3,1], "oil":[4,3], "glassworks":[5,3],
	"fitter":[4,3],
	"curer":[3,1],
	"house":[3,1], "well":[1,0], "wharf":[5,2], "market":[4,2], "light":[7,5], "yard":[6,3],
	"forester":[2,0], "hunter":[2,1], "lodge":[2,0], "saw":[3,2], "quarry":[2,1], "fold":[3,0], "loom":[3,2],
	"claypit":[2,0], "potter":[3,2], "farm":[3,1], "mill":[4,3], "oven":[3,2],
	"pier":[2,1], "apiary":[2,0], "pantry":[3,2], "brew":[4,2], "inn":[5,2],
	"ranch":[4,1], "tanner":[3,2], "stable":[4,2], "kiln":[2,1], "mine":[4,2],
	"foundry":[5,3], "smith":[3,3], "pan":[2,1], "mint":[4,4], "saltern":[3,1],
	"dairy":[4,1], "cheese":[4,2], "orchard":[3,0], "press":[3,2], "kitchen":[4,2],
	"lookout":[3,2], "picket":[2,1], "post":[3,1], "barracks":[5,2], "fort":[6,3], "citadel":[8,6]
}

enum Size { NONE, SMALL, MEDIUM, LARGE, SPECIAL }
const SIZES := ["Occupied", "Small", "Medium", "Large", "Special"]

# Costly to raise, yet each stands on its own plot: a tower, a slip
# and two halls no wider than a workshop. Measured on their pictures.
const COMPACT := ["light","yard","pavilion","chartroom"]

# Foundation area and construction effort are separate. A family cottage
# fits a narrow lot. A mine's working levels extend down into the ridge.
static func size_of(kind:String) -> int:
	if kind in Book.CIVIC:return Size.SPECIAL
	if kind=="hall":return Size.LARGE
	if kind in ["house","mine","copperpit"]:return Size.SMALL
	# Landings and other markers on the map take no more than their plot.
	if not PLANS.has(kind):return Size.SMALL
	if kind in COMPACT:return Size.MEDIUM
	var volume:int=PLANS[kind][0]
	if volume>=6:return Size.LARGE
	return Size.MEDIUM if volume>=3 else Size.SMALL

static func grade(kind: String) -> int:
	return 2+PLANS[kind][0]

static func crew(kind: String) -> int:
	var size: int = PLANS[kind][0]
	return 3+int(size>=3)+int(size>=5)+int(size>=7)

static func assembly(kind: String) -> int:
	var size: int = PLANS[kind][0]
	var complexity: int = PLANS[kind][1]
	return ceili(1.0+1.6*size+complexity*(.85*size+1.25))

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
