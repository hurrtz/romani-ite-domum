extends SceneTree

const Face=preload("heading.gd")
const G=Face.G

func _init() -> void:
	for turn in 4:
		# The eight drawn headings are the axes and diagonals of the ground
		# plane. The lattice is equilateral, so take them on the ground.
		var seen:={}
		for x in [-1,0,1]:
			for y in [-1,0,1]:
				if not x and not y:continue
				var v:=G.project(G.lattice(Vector2(x,y)),turn)
				var d:=Face.of(v)
				assert(not seen.has(d))
				seen[d]=true
				assert(Face.vector(d).normalized().is_equal_approx(v.normalized()))
				assert(Face.rear(d)==(v.y<0))
				assert(Face.of(v*.001)==d)
				for delta in [-.22,.22]:
					assert(Face.of((v/G.HALF).rotated(delta)*G.HALF)==d)
		assert(seen.size()==8)
		# The six edges of a point keep six distinct headings at every bearing.
		var edges:={}
		for step in G.FAN:
			var v:=G.pos(G.HOME+step,turn)-G.pos(G.HOME,turn)
			var d:=Face.of(v)
			assert(not edges.has(d))
			edges[d]=true
			assert(Face.rear(d)==(v.y<-.001))
			for delta in [-.1,.1]:
				assert(Face.of((v/G.HALF).rotated(delta)*G.HALF)==d)
		assert(edges.size()==6)
	assert(Face.of(Vector2.ZERO)==Face.DOWN_RIGHT)
	print("PASS eight travel directions at every bearing with stable headings on small deviations")
	quit()
