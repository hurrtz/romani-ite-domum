extends RefCounted

# A single coordinate system for the workers, changing product and apparatus.
# The idle frame shows only the tools. Each row has sixteen measured poses.
const YARDS := {
	"quartermaster":preload("../art/expeditions.png"),
	"factor":preload("../art/weighing.png"),
	"sandpit":preload("../art/sifting.png"),
	"olive":preload("../art/gathering.png"),
	"oil":preload("../art/oilpress.png"),
	"curer":preload("../art/salting.png"),
	"saddler":preload("../art/saddles.png"),
	"glassworks":preload("../art/molten.png"),
	"fitter":preload("../art/fittings.png"),
	"joiner":preload("../art/chairs.png"),
	"cooper":preload("../art/casks.png"),
	"saw":preload("../art/sawing.png"),
	"brew":preload("../art/brewing.png"),
	"tanner":preload("../art/tanning.png")
}
const SIZE := Vector2(128,72)
const PIVOT := Vector2(64,53)

static func source(kind: String, culture: int, phase: float) -> Rect2:
	var image: Texture2D = YARDS[kind]
	var count := roundi(image.get_height()/SIZE.y)*4
	var index := 0 if phase<=0 else 1+roundi(clampf(phase,0,1)*(count-2))
	index += count*culture
	return Rect2(Vector2(index%16,floori(index/16.0))*SIZE,SIZE)

static func draw(on: Node2D, kind: String, base: Vector2, phase: float) -> void:
	var region := source(kind,on.model.s.culture,phase)
	on.draw_texture_rect_region(YARDS[kind],Rect2((base+Vector2(1,20)-PIVOT).round(),SIZE),region)
