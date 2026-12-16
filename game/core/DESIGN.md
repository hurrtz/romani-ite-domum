# Island simulation — Design

## Space

`grid.gd` maps signed offsets from the Hall to row-major keys on a 37 × 37 square. Land is inset from the perimeter so neighbor offsets cannot wrap. The renderer and simulation share `elevation` and the projection pair. A cell is land when its center is at least 0.36 above the waterline.

## Routing

Use breadth-first search in a fixed cardinal order for shortest paths and connectivity. `path` accepts a destination or a set of goals. Only the endpoints may be outside the supplied walkable set. A missing path is an empty array, while a zero-length journey contains its single endpoint.

**Decision · 2026-12-16.** Uniform road travel cost keeps route selection predictable. There is no diagonal corner cutting.
## Topology

`village.gd` owns the mutable save dictionary `s`. `reindex` rebuilds the reachable road set, claims and open cells, forgets cached routes and advances a revision for presentation caches. Site placement and previews share validation. Rejected edits leave the board intact.
