extends "../tests/workbench.gd"

func completed(kind:String,units:int,sounds:Array) -> void:
	if kind=="curer":
		assert(units==3 and sounds==["slice","slice","sift","stitch","cloth","stitch","cloth","stitch","cloth"])
	if kind=="butcher":
		assert(units==2 and sounds==["chop","chop","scrape","stitch","cloth","stitch","cloth","stitch","cloth"],str([units,sounds]))
	if kind=="saddler":
		var unit:=["scrape","stitch","stitch","stitch","stitch","coins","cloth"]
		assert(units==2 and sounds==unit+unit)
	if kind=="joiner":
		var unit:=["saw","saw","scrape","scrape","hammer","hammer","hammer","planks"]
		assert(units==2 and sounds==unit+unit)
	if kind=="cooper":
		var unit:=["scrape","scrape","hoop","hoop","hoop","hoop","hoop","hoop","hoop","hoop","hammer","hammer","planks"]
		assert(units==2 and sounds==unit+unit)
	if kind=="fitter":
		assert(units==3 and sounds.size()==18)
		for i in 3:assert(sounds.slice(i*6,i*6+6)==["fire","anvil","anvil","anvil","sizzle","coins"])
	if kind=="pantry":assert(sounds==["fire","sizzle","honey","sizzle","slice","slice","cloth"])
	if kind=="apiary":assert(sounds==["bees","cloth","honey","honey","ceramic"])
	if kind=="stable":assert(sounds==["water","sift","cloth","coins","hooves","hooves","hooves"])
	if kind=="ranch":assert(sounds==["water","sift","cow","cloth"])
	if kind=="brew":assert(sounds==["water","brew","brew","brew","brew","brew","flag"])
	if kind=="tanner":assert(sounds==["water","scrape","scrape","scrape","scrape","scrape","scrape","scrape","cloth"])
	if kind=="loom":assert(sounds.size()==7 and sounds.count("cloth")==7)
	if kind=="mill":assert(sounds==["mill","mill","mill"])
	if kind=="well":assert(sounds==["water","water","water"])
	if kind=="oven":assert(sounds==["fire","scrape","scrape","scrape"])

func run() -> void:
	await compare(["oven","well","mill","loom","brew","tanner","ranch","stable","apiary","pantry","fitter","joiner","cooper","saddler","curer","butcher"])
