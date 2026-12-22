extends "../tests/workbench.gd"

const STEPS:={
	"joiner":["saw","saw","scrape","scrape","hammer","hammer","hammer"],
	"cooper":["scrape","scrape","hoop","hoop","hoop","hoop","hoop","hoop","hoop","hoop","hammer","hammer"],
	"saddler":["scrape","stitch","stitch","stitch","stitch","coins"],
	"fitter":["fire","anvil","anvil","anvil","sizzle"],
	"pantry":["fire","sizzle","honey","sizzle","slice","slice","cloth"],
	"apiary":["bees","cloth","honey","honey","ceramic"],
	"ranch":["water","sift","cow","cloth"],
	"well":["water"],
	"oven":["fire","scrape","scrape","scrape"]
}

func completed(kind:String,pieces:Array) -> void:
	match kind:
		# The meat is cut once and then salted cut by cut.
		"curer":assert(pieces==[["slice","slice","sift","stitch"],["stitch"],["stitch"]],str(pieces))
		"butcher":assert(pieces==[["chop","chop","scrape","stitch"],["stitch"],["stitch"]],str(pieces))
		"brew":assert(pieces[0][0]=="water" and pieces[0][-1]=="flag" and pieces[0].count("brew")>=4,str(pieces))
		"tanner":assert(pieces[0][0]=="water" and pieces[0][-1]=="cloth" and pieces[0].count("scrape")>=6,str(pieces))
		"stable":assert(pieces[0].slice(0,4)==["water","sift","cloth","coins"],str(pieces))
		"loom":assert(pieces[0].size()>=6 and pieces[0].count("cloth")==pieces[0].size(),str(pieces))
		"mill":assert(pieces[0].size()>=2 and pieces[0].count("mill")==pieces[0].size(),str(pieces))
		_:for piece in pieces:assert(piece==STEPS[kind],kind+str(pieces))

func run() -> void:
	await compare(["oven","well","mill","loom","brew","tanner","ranch","stable","apiary","pantry","fitter","joiner","cooper","saddler","curer","butcher"])
